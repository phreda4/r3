| exegen/a64enc.r3 - codificacion AArch64 ( subconjunto , sintaxis gnu sin '#' obligatorio )
| PHREDA 2026
^./asmcore.r3

| operandos
##sf				| $80000000 si el registro es x
:decn | adr n -- v ; decimal de n digitos
	0 rot rot ( 1? 1- >r c@+ $30 - rot 10 * + swap r> ) 2drop ;
:regnum | -- n
	tk 1+ tl 1- decn ;
:reg | -- n ; -1 si el token no es registro
	"sp" is? 1? ( drop $80000000 'sf ! 31 ; ) drop
	"xzr" is? 1? ( drop $80000000 'sf ! 31 ; ) drop
	"wzr" is? 1? ( drop 31 ; ) drop
	tl 2 <? ( drop -1 ; ) 3 >? ( drop -1 ; ) drop
	tk 1+ c@ $30 <? ( drop -1 ; ) $39 >? ( drop -1 ; ) drop
	tk c@ $20 or
	$78 =? ( drop $80000000 'sf ! regnum ; )
	$77 =? ( drop regnum ; )
	drop -1 ;

:comma 44 eat? drop ;
:r | -- n ; registro obligatorio
	ws ident reg -? ( a.error ) ;
:r, r comma ;
:imm | -- v
	35 eat? drop expr ;
:r? | -- n f ; registro , o 0 y se vuelve atras
	ws p ident reg -? ( drop 'p ! 0 0 ; ) nip 1 ;

:op | opc -- ; emite ajustando el bit de 64 bits
	sf 0? ( drop $7fffffff and e4 ; ) drop e4 ;

|--- mov
:movw | rd opc v hw -- ; una mitad de 16 bits
	21 << swap $ffff and 5 << or or or op ;
:movk | rd v hw -- rd v
	2dup 4 << >> $ffff and 0? ( 2drop ; ) drop
	>r over $F2800000 pick2 r@ 4 << >> r> movw ;
:movbig | rd v --
	over $D2800000 pick2 0 movw
	1 movk 2 movk 3 movk 2drop ;
:i.mov
	drop r, r? 1? ( drop					| rd rm
		31 =? ( 5 << or $91000000 or op ; )		| mov x0,sp
		16 << or $AA0003E0 or op ; ) 2drop
	imm -? ( not $ffff and 5 << or $92800000 or op ; )
	movbig ;

|--- add sub cmp
:arith | rd rn opcreg opcimm --
	>r >r 5 << or						| rd|rn
	r? 1? ( drop 16 << or r> or r> drop op ; ) 2drop
	imm $fff and 10 << or r> drop r> or op ;
:i.ari	| n -- ; 0 add 1 sub 2 adds 3 subs
	>r r, r, r>
	0? ( drop $8B000000 $91000000 arith ; )
	1 =? ( drop $CB000000 $D1000000 arith ; )
	2 =? ( drop $AB000000 $B1000000 arith ; )
	drop $EB000000 $F1000000 arith ;
:i.cmp
	drop 31 r, $EB000000 $F1000000 arith ;

|--- registros
:i.r3 | opc --
	r, r, 5 << or r 16 << or or op ;
:i.msub
	drop r, r, 5 << or r, 16 << or r 10 << or $9B008000 or op ;
:i.neg
	drop r, r 16 << or $CB0003E0 or op ;
:shimm | rd|rn imm n --
	0? ( drop dup neg 63 and 16 << swap 63 swap - 10 << or or $D3400000 or e4 ; )
	1 =? ( drop 16 << or $D340FC00 or e4 ; )
	drop 16 << or $9340FC00 or e4 ;
:i.shf | n -- ; 0 lsl 1 lsr 2 asr
	>r r, r, 5 << or
	r? 1? ( drop 16 << or r> 10 << or $9AC02000 or op ; ) 2drop
	imm r> shimm ;

|--- saltos
:off | target -- palabras
	pc - 2 >> ;
:i.b	| opc --
	expr off $3ffffff and or e4 ;
:i.bcc	| cc --
	$54000000 or expr off $7ffff and 5 << or e4 ;
:i.cbz	| opc --
	r, or expr off $7ffff and 5 << or op ;
:i.br	| opc --
	r 5 << or e4 ;
:i.adr
	drop r, expr pc -
	dup 3 and 29 << swap 2 >> $7ffff and 5 << or or $10000000 or e4 ;
:i.fix	| opc --
	e4 ;
:i.svc
	drop imm 5 << $D4000001 or e4 ;

|--- memoria : [rn] [rn,imm] [rn,imm]! [rn],imm
#msize
:msz! | rt op -- rt op
	dup 1 >> 4 <? ( 'msize ! ; ) drop
	sf 0? ( drop 2 'msize ! ; ) drop 3 'msize ! ;
:memend | base --
	44 eat? 1? ( drop imm $1ff and 12 << or $400 or or e4 ; ) drop	| [rn],imm
	$01000000 or or e4 ;
:i.mem	| op -- ; bit0 = carga , bits1.. = log2 tamano ( 4 = segun registro )
	>r r, r> msz!							| rt op
	1 and 22 << msize 30 << or $38000000 or	| rt opc
	91 eat? drop r 5 << rot or swap			| rt|rn opc
	93 eat? 1? ( drop memend ; ) drop
	comma imm 93 eat? drop					| rtn opc off
	33 eat? 1? ( drop $1ff and 12 << or $C00 or or e4 ; ) drop
	-? ( $1ff and 12 << or or e4 ; )
	msize >> $fff and 10 << or $01000000 or or e4 ;

|--- tabla
#mn "mov" "add" "sub" "adds" "subs" "cmp" "and" "orr" "eor" "mul" "sdiv" "udiv" "msub" "neg" "lsl" "lsr" "asr"
	"b" "bl" "br" "blr" "ret" "nop" "cbz" "cbnz" "adr" "svc" "ldr" "str" "ldrb" "strb" "ldrh" "strh"
	"b.eq" "b.ne" "b.hs" "b.lo" "b.mi" "b.pl" "b.vs" "b.vc" "b.hi" "b.ls" "b.ge" "b.lt" "b.gt" "b.le" ""

#mh 'i.mov 'i.ari 'i.ari 'i.ari 'i.ari 'i.cmp 'i.r3 'i.r3 'i.r3 'i.r3 'i.r3 'i.r3 'i.msub 'i.neg 'i.shf 'i.shf 'i.shf
	'i.b 'i.b 'i.br 'i.br 'i.fix 'i.fix 'i.cbz 'i.cbz 'i.adr 'i.svc 'i.mem 'i.mem 'i.mem 'i.mem 'i.mem 'i.mem
	'i.bcc 'i.bcc 'i.bcc 'i.bcc 'i.bcc 'i.bcc 'i.bcc 'i.bcc 'i.bcc 'i.bcc 'i.bcc 'i.bcc 'i.bcc 'i.bcc

#ma 0 0 1 2 3 0 $8A000000 $AA000000 $CA000000 $9B007C00 $9AC00C00 $9AC00800 0 0 0 1 2
	$14000000 $94000000 $D61F0000 $D63F0000 $D65F03C0 $D503201F $B4000000 $B5000000 0 0
	9 8 1 0 3 2
	0 1 2 3 4 5 6 7 8 9 10 11 12 13

:find | -- n
	'mn 0 ( over c@ 1? drop over is? 1? ( drop nip ; ) drop swap >>0 swap 1+ ) 3drop -1 ;

::a64.ins
	find -? ( drop a.error ; )
	0 'sf !
	3 << dup 'ma + @ swap 'mh + @ ex
	pc 'a.init ! ;
