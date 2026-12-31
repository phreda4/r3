| exegen/x64enc.r3 - codificacion x86-64 ( sintaxis fasm )
| PHREDA 2026
^./asmcore.r3

|------------- operandos
#rn "rax" "rcx" "rdx" "rbx" "rsp" "rbp" "rsi" "rdi" "r8" "r9" "r10" "r11" "r12" "r13" "r14" "r15"
	"eax" "ecx" "edx" "ebx" "esp" "ebp" "esi" "edi" "r8d" "r9d" "r10d" "r11d" "r12d" "r13d" "r14d" "r15d"
	"ax" "cx" "dx" "bx" "sp" "bp" "si" "di" "r8w" "r9w" "r10w" "r11w" "r12w" "r13w" "r14w" "r15w"
	"al" "cl" "dl" "bl" "spl" "bpl" "sil" "dil" "r8b" "r9b" "r10b" "r11b" "r12b" "r13b" "r14b" "r15b"

:reg? | -- n ; -1 si el token no es un registro
	tl 4 >? ( drop -1 ; ) drop
	'rn 0 ( 64 <? over is? 1? ( drop nip ; ) drop swap >>0 swap 1+ ) 2drop -1 ;

| operandos: tipo(1 reg 2 mem 3 imm) tamano base indice escala valor
#o1 0 0 0 0 0 0
#o2 0 0 0 0 0 0
#o3 0 0 0 0 0 0
#cur		| operando en lectura
:o! | v campo --
	cur + ! ;
:o@ | campo -- v
	cur + @ ;

#sg
##msz
:regterm | reg -- ; registro dentro de [ ]
	42 eat? 1? ( drop 24 o! ident num 32 o! ; ) drop
	16 o@ -? ( drop 16 o! ; ) drop
	24 o! 1 32 o! ;
:numterm | -- v
	tk c@ $39 <=? ( drop num ; ) drop val ;
:memitem
	ws ch 36 =? ( drop p+ ident tk hexnum sg * 40 o@ + 40 o! ; ) drop
	ident reg? +? ( 15 and regterm ; ) drop
	numterm sg * 40 o@ + 40 o! a.size 'msz ! ;
:memsign | -- f
	43 eat? 1? ( drop 1 'sg ! 45 eat? 1? ( -1 'sg ! ) drop 1 ; ) drop
	45 eat? 1? ( drop -1 'sg ! 1 ; ) drop 0 ;
:memory
	2 0 o! 1 'sg ! memitem
	( memsign 1? drop memitem ) drop
	93 eat? drop ;

:sizekw | -- ; prefijo de tamano
	"qword" is? 1? ( drop 8 8 o! ws p ident drop ; ) drop
	"dword" is? 1? ( drop 4 8 o! ws p ident drop ; ) drop ;

:eol? | -- f
	ws ch 0? ( drop 1 ; ) 10 =? ( drop 1 ; ) 59 =? ( drop 1 ; ) drop 0 ;
:xmm? | -- n ; -1 si el token no es xmm0..xmm15
	tl 4 <? ( drop -1 ; ) 5 >? ( drop -1 ; ) drop
	tk c@ $20 or $78 <>? ( drop -1 ; ) drop
	tk 1+ c@ $20 or $6d <>? ( drop -1 ; ) drop
	tk 2 + c@ $20 or $6d <>? ( drop -1 ; ) drop
	tk 3 + c@ $30 - tl 4 =? ( drop ; ) drop
	10 * tk 4 + c@ $30 - + ;

:operand | 'op --
	'cur !
	cur 0 48 cfill
	-1 16 o! -1 24 o!
	eol? 1? ( drop ; ) drop
	ws p ident
	"qword" is? 1? ( 8 8 o! nip ws p swap ident ) drop
	"dword" is? 1? ( 4 8 o! nip ws p swap ident ) drop
	"word" is? 1? ( 2 8 o! nip ws p swap ident ) drop
	"byte" is? 1? ( 1 8 o! nip ws p swap ident ) drop
	91 eat? 1? ( 2drop memory ; ) drop
	xmm? +? ( nip 1 0 o! 16 o! 16 8 o! ; ) drop
	reg? +? ( nip 1 0 o! dup 15 and 16 o! 4 >> 8 swap >> 8 o! ; ) drop
	'p ! 3 0 o! expr 40 o! ;

|------------- codificacion
#fld		| campo reg o extension /n
#rm			| operando r/m
#wsz		| tamano de la operacion
#immn		| bytes del inmediato que sigue
#pfx		| prefijo F3
#frex		| fuerza REX ( spl bpl sil dil como origen )
| una extension /n se pasa como n+16 para no confundirla con un registro

:f@ rm + @ ;

:opcode | opc --
	$ffff >? ( dup 16 >> e1 )
	$ff >? ( dup 8 >> e1 )
	e1 ;

:rexbits | -- v
	wsz 3 >> 3 <<
	fld 8 and 1 >> or ;
:hibit | reg -- 0/1
	-? ( drop 0 ; ) 3 >> 1 and ;
:rexrm | v -- v'
	16 f@ hibit or
	0 f@ 1 =? ( drop ; ) drop
	24 f@ hibit 1 << or ;
:low4 | r -- f
	4 <? ( drop 0 ; ) 7 >? ( drop 0 ; ) drop 1 ;
:need40? | -- f ; spl bpl sil dil
	wsz 1 <>? ( drop 0 ; ) drop
	fld low4 1? ( ; ) drop
	0 f@ 1 <>? ( drop 0 ; ) drop 16 f@ low4 ;

:s8? | v -- f
	-128 127 in? ( drop 1 ; ) drop 0 ;
:s32? | v -- f
	-$80000000 $7fffffff in? ( drop 1 ; ) drop 0 ;

:sclbits | -- n
	32 f@ 2 =? ( drop 1 ; ) 4 =? ( drop 2 ; ) 8 =? ( drop 3 ; ) drop 0 ;
:modbits | -- m
	40 f@ 0? ( 16 f@ 7 and 5 <>? ( 2drop 0 ; ) drop ) s8? 1? ( drop 1 ; ) drop 2 ;
:fbits fld 7 and 3 << ;

:sib | modrm -- ; con registro base
	24 f@ +? ( drop 4 or e1
		24 f@ 7 and 3 << sclbits 6 << or 16 f@ 7 and or e1 ; ) drop
	16 f@ 7 and 4 =? ( drop 4 or e1 $24 e1 ; ) or e1 ;

:modmem
	16 f@ -? ( drop
		24 f@ -? ( drop fbits 5 or e1 40 f@ pc 4 + immn + - e4 ; )
		fbits 4 or e1
		7 and 3 << sclbits 6 << or 5 or e1 40 f@ e4 ; )
	drop
	modbits
	dup 6 << fbits or sib
	1 =? ( drop 40 f@ e1 ; )
	2 =? ( drop 40 f@ e4 ; )
	drop ;

:modrm
	0 f@ 1 =? ( drop fbits 16 f@ 7 and or $c0 or e1 ; ) drop
	modmem ;

:sib2 | -- ; [x*2+d] se codifica como [x+x+d] ( como FASM )
	16 f@ +? ( drop ; ) drop
	32 f@ 2 <>? ( drop ; ) drop
	24 f@ -? ( drop ; ) 16 rm + ! 1 32 rm + ! ;
:swapbi | 16 f@ 24 f@ : base <-> indice
	16 f@ 24 f@ 16 rm + ! 24 rm + ! ;
:swapsib
	32 f@ 1 <>? ( drop ; ) drop
	24 f@ 4 =? ( drop swapbi ; ) drop
	40 f@ 1? ( drop ; ) drop
	16 f@ 5 <>? ( drop ; ) drop
	24 f@ -? ( drop ; ) 5 =? ( drop ; ) drop swapbi ;
:ins | opc --
	0 f@ 2 =? ( sib2 swapsib ) drop
	wsz 2 =? ( $66 e1 ) drop
	pfx 1? ( dup e1 ) drop
	rexbits rexrm
	need40? 6 << or frex or
	1? ( dup $40 or e1 ) drop
	opcode modrm ;

|------------- instrucciones
:t1 'o1 @ ;
:t2 'o2 @ ;
:r1 'o1 16 + @ ;
:r2 'o2 16 + @ ;
:v2 'o2 40 + @ ;
:two 'o1 operand 44 eat? drop 'o2 operand ;
:wsize 'o1 8 + @ 0? ( drop 'o2 8 + @ ) 'wsz ! ;
:go | opc fld 'rm immn --
	'immn ! 'rm ! 'fld ! ins ;
:b- | opc -- opc' ; forma de 8 bits
	wsz 1 =? ( drop 1- ; ) drop ;
:short | opc -- ; prefijos de las formas sin modrm
	wsz 2 =? ( $66 e1 ) 8 =? ( $48 e1 ) drop e1 ;
:immz | v -- ; inmediato de 1, 2 o 4 bytes segun tamano
	wsz 1 =? ( drop e1 ; ) 2 =? ( drop 2 en ; ) drop e4 ;
:sx | v -- v' ; extiende el signo segun el tamano
	wsz 4 =? ( drop 32 << 32 >> ; ) 2 =? ( drop 48 << 48 >> ; ) drop ;
:acc? | -- f ; el primer operando es al ax eax rax
	t1 1 <>? ( drop 0 ; ) drop r1 0? ( drop 1 ; ) drop 0 ;
:immsz | -- n
	wsz 1 =? ( drop 1 ; ) 2 =? ( drop 2 ; ) drop 4 ;

:breg | opc reg -- ; opcode+registro
	8 >=? ( $41 wsz 8 =? ( swap 8 or swap ) drop e1 7 and + e1 ; )
	wsz 8 =? ( $48 e1 ) drop + e1 ;

:breg.x | opc reg -- ; con prefijo 66
	wsz 2 =? ( $66 e1 ) drop breg ;
:mov.ri
	wsz 8 =? ( drop v2 s32? 1? ( drop $c7 0 'o1 4 go v2 e4 ; ) drop
		$b8 r1 breg v2 8 en ; )
	2 =? ( $66 e1 )
	1 =? ( drop r1 low4 1? ( $40 e1 ) drop $b0 r1 breg v2 e1 ; )
	$b8 r1 breg v2 swap en ;
:mov.mi
	$c7 b- 0 'o1 immsz go
	wsz 1 =? ( drop v2 e1 ; ) 2 =? ( drop v2 2 en ; ) drop v2 e4 ;
:domov
	wsize
	t2 3 =? ( drop t1 1 =? ( drop mov.ri ; ) drop mov.mi ; )
	1 =? ( drop $89 b- r2 'o1 0 go ; )
	drop $8b b- r1 'o2 0 go ;
:i.mov drop two domov ;

#aop
:alu.b | v --
	acc? 1? ( drop aop 3 << 4 + e1 e1 ; ) drop
	$80 aop 16 or 'o1 1 go e1 ;
:alu.i
	v2 sx		| v
	wsz 1 =? ( drop alu.b ; ) drop
	s8? 1? ( drop $83 aop 'o1 1 go v2 e1 ; ) drop
	acc? 1? ( drop aop 3 << 5 + short v2 immz ; ) drop
	$81 aop 'o1 immsz go v2 immz ;
:i.alu
	'aop ! two wsize
	t2 3 =? ( drop alu.i ; )
	1 =? ( drop aop 3 << 1+ b- r2 'o1 0 go ; )
	drop aop 3 << 3 + b- r1 'o2 0 go ;

:i.test
	drop two wsize
	t2 1 =? ( drop $85 b- r2 'o1 0 go ; ) drop
	acc? 1? ( drop $a9 b- short v2 immz ; ) drop
	$f7 b- 0 'o1 immsz go v2 immz ;
:i.bt	drop two wsize $0fba 4 'o1 1 go v2 e1 ;
:i.un	'aop ! 'o1 operand 'o1 8 + @ 'wsz ! $f7 b- aop 16 or 'o1 0 go ;

:imul3 | 'rm v --
	sx dup s8? 1? ( drop >r >r $6b r1 r> 1 go r> e1 ; )
	drop >r >r $69 r1 r> immsz go r> immz ;
:i.imul
	drop two wsize
	44 eat? 1? ( drop 'o3 operand 'o2 'o3 40 + @ imul3 ; ) drop
	t2 0? ( drop $f7 b- 21 'o1 0 go ; )
	3 =? ( drop 'o1 v2 imul3 ; )
	drop $0faf r1 'o2 0 go ;

:i.shf
	'aop ! two 'o1 8 + @ 'wsz !
	t2 1 =? ( drop $d3 b- aop 16 or 'o1 0 go ; ) drop
	v2 1 =? ( drop $d1 b- aop 16 or 'o1 0 go ; ) drop
	$c1 b- aop 16 or 'o1 1 go v2 e1 ;
:i.shd
	'aop ! two 44 eat? drop 'o3 operand wsize
	'o3 @ 1 =? ( drop aop 1+ r2 'o1 0 go ; ) drop
	aop r2 'o1 1 go 'o3 40 + @ e1 ;

:i.rr	| opc -- ; registro, r/m
	'aop ! two 'o1 8 + @ 'wsz ! aop r1 'o2 0 go ;
:i.pf	$f3 'pfx ! i.rr 0 'pfx ! ;

:i.movsx | opc8 --
	'aop ! two 'o1 8 + @ 'wsz !
	'o2 8 + @ 1 =? ( t2 1 =? ( r2 low4 6 << 'frex ! ) drop ) drop
	aop 'o2 8 + @ 2 =? ( swap 1+ swap ) drop r1 'o2 0 go 0 'frex ! ;
:xshort | -- 0/1 ; forma corta 90+reg si interviene el acumulador
	wsz 1 =? ( drop 0 ; ) drop
	r1 r2 or 0? ( drop wsz 4 =? ( drop 0 ; ) drop $90 short 1 ; ) drop
	r1 0? ( drop $90 r2 breg.x 1 ; ) drop
	r2 0? ( drop $90 r1 breg.x 1 ; ) drop 0 ;
:i.xchg
	drop two wsize
	t1 2 =? ( drop $87 b- r2 'o1 0 go ; ) drop
	t2 2 =? ( drop $87 b- r1 'o2 0 go ; ) drop
	xshort 1? ( drop ; ) drop
	$87 b- r1 'o2 0 go ;
:i.inc	'aop ! 'o1 operand 'o1 8 + @ 'wsz ! $ff b- aop 16 or 'o1 0 go ;
:i.rep
	drop $f3 e1 ident
	"movsb" is? 1? ( drop $a4 e1 ; ) drop
	"movsd" is? 1? ( drop $a5 e1 ; ) drop
	"movsq" is? 1? ( drop $48 e1 $a5 e1 ; ) drop
	"stosb" is? 1? ( drop $aa e1 ; ) drop
	"stosd" is? 1? ( drop $ab e1 ; ) drop
	"stosq" is? 1? ( drop $48 e1 $ab e1 ; ) drop
	a.error ;
:i.push	'aop ! 'o1 operand
	t1 1 <>? ( drop a.error ; ) drop
	'o1 8 + @ 8 <>? ( drop a.error ; ) drop
	r1 8 >=? ( $41 e1 ) 7 and aop + e1 ;

:ffx | ext --
	4 'wsz ! $ff swap 'o1 0 go ;
:rel32 | target --
	pc 4 + - e4 ;
:i.call
	drop 'o1 operand
	t1 3 =? ( drop $e8 e1 'o1 40 + @ rel32 ; ) drop 2 ffx ;

:jrel | target short near --
	jn dup 1+ 'jn ! 'jlong +
	dup c@ 1? ( 2drop nip opcode rel32 ; ) drop
	>r >r >a						| target  R: f near
	dup pc 2 + - s8? 1? ( drop a> e1 pc 1+ - e1 r> drop r> drop ; ) drop
	r> 1 r> c! 1 'chg ! opcode rel32 ;
:i.jmp
	drop 'o1 operand
	t1 3 =? ( drop 'o1 40 + @ $eb $e9 jrel ; ) drop 4 ffx ;
:i.jcc	| cc --
	'o1 operand 'o1 40 + @ swap dup $70 + swap $0f80 + jrel ;

:i.one	| bytes --
	( 1? dup e1 8 >> ) drop ;

:sub | "linea" -- ; ensambla una instruccion fija
	p >r 'p ! ident
	"mov" is? 1? ( drop 0 i.mov r> 'p ! ; ) drop
	"sub" is? 1? ( drop 5 i.alu r> 'p ! ; ) drop
	"add" is? 1? ( drop 0 i.alu r> 'p ! ; ) drop
	4 i.alu r> 'p ! ;

:i.acall
	drop expr
	"mov r11,rsp" sub "sub rsp,8" sub "and rsp,-16" sub "mov [rsp],r11" sub
	$e8 e1 rel32
	"mov rsp,[rsp]" sub ;

:setreg | size reg -- ; o1 = registro
	'o1 0 48 cfill 1 'o1 ! 'o1 16 + ! 'o1 8 + ! ;
:setmem | disp base -- ; o1 = qword[base+disp]
	'o1 0 48 cfill 2 'o1 ! 'o1 16 + ! -1 'o1 24 + ! 'o1 40 + ! 8 'o1 8 + ! ;

#argn * 32
:argreg | i -- reg
	'argn + c@ ;

:argsize | -- n
	'o2 8 + @ 1? ( ; ) drop
	t2 2 =? ( drop msz 0? ( drop 8 ) ; ) drop 8 ;

:inarg | i --
	ws p ident "addr" is? 1? ( 2drop
		8 swap argreg setreg
		expr 'o2 0 48 cfill 2 'o2 ! -1 'o2 16 + ! -1 'o2 24 + ! 'o2 40 + !
		8 'wsz ! $8d r1 'o2 0 go ; ) drop 'p !
	0 'msz ! 'o2 operand
	4 >=? ( 4 - 3 << 32 + 4 setmem domov ; )
	argsize swap argreg 				| size reg
	t2 1 =? ( drop r2 =? ( over 'o2 8 + @ =? ( 3drop ; ) drop ) setreg domov ; ) drop
	setreg domov ;

:cm | n -- n'
	ws ch 0? ( drop ; ) 10 =? ( drop ; ) $3b =? ( drop ; )
	44 =? ( swap 1+ swap ) drop p+ cm ;
:commas | -- n ; argumentos que quedan en la linea
	p >r 0 cm r> 'p ! ;

#space
::i.invoke
	drop $01 'argn c! $02 'argn 1 + c! $08 'argn 2 + c! $09 'argn 3 + c!
	ident val >r
	commas 4 <? ( drop 4 ) 1 and? ( 1+ ) 3 << 'space !
	$48 e1 $83 e1 $ec e1 space e1
	0 ( 44 eat? 1? drop dup >r inarg r> 1+ ) 2drop
	$ff e1 $15 e1 r> rel32
	$48 e1 $83 e1 $c4 e1 space e1 ;

:i.cinvoke
	drop
	"mov rdx,rsp" sub "sub rsp,8" sub "and rsp,-16" sub "mov [rsp],rdx" sub
	0 i.invoke
	"mov rsp,[rsp]" sub ;

|------------- sse ( arg = prefijo<<8 | codigo )
:sse.go | arg fld 'rm immn --
	'immn ! 'rm ! 'fld !
	dup 8 >> 'pfx ! $ff and $0f00 or ins 0 'pfx ! ;
:x1? | -- f ; el primer operando es xmm
	'o1 8 + @ 16 =? ( drop 1 ; ) drop 0 ;

:i.sse	| arg --
	two 4 'wsz ! r1 'o2 0 sse.go ;
:i.cvt	| arg -- ; con registro entero: su tamano decide REX.W
	two 'o1 8 + @ 16 =? ( drop 'o2 8 + @ ) 'wsz ! r1 'o2 0 sse.go ;
:i.sshf	| arg -- ; xmm, xmm/m, imm8
	two 44 eat? drop 'o3 operand 4 'wsz ! r1 'o2 1 sse.go 'o3 40 + @ e1 ;
:i.xmov	| arg -- ; carga y guardado
	two 4 'wsz ! x1? 1? ( drop r1 'o2 0 sse.go ; ) drop
	dup $ff and $6f =? ( drop $10 + r2 'o1 0 sse.go ; ) drop
	1+ r2 'o1 0 sse.go ;
:i.movd	| -- arg
	drop two 4 'wsz !
	x1? 1? ( drop $666e r1 'o2 0 sse.go ; ) drop
	$667e r2 'o1 0 sse.go ;
:i.movq
	drop two 4 'wsz !
	x1? 1? ( drop
		'o2 @ 1 =? ( 'o2 8 + @ 8 =? ( 2drop 8 'wsz ! $666e r1 'o2 0 sse.go ; ) drop ) drop
		$f37e r1 'o2 0 sse.go ; ) drop
	t1 1 =? ( drop 8 'wsz ! $667e r2 'o1 0 sse.go ; ) drop
	$66d6 r2 'o1 0 sse.go ;

|------------- tabla de instrucciones: nombre / palabra / argumento
#mn "mov" "add" "or" "and" "sub" "xor" "cmp" "test" "bt" "not" "neg" "idiv" "imul" "shl" "shr" "sar"
	"shld" "shrd" "cmovc" "cmove" "cmovz" "cmovnz" "cmovs" "cmovg" "cmovge" "cmovl"
	"movsx" "movsxd" "lzcnt" "tzcnt" "bsr" "lea" "push" "pop" "call" "jmp"
	"ja" "je" "jg" "jge" "jl" "jle" "jne" "jns" "jnz" "js" "jz"
	"ret" "cqo" "cld" "std" "rep" "acall" "cinvoke64" "syscall" "invoke" "cinvoke" "cmovne" "cmovns" "cmovle" "cmovnl" "cmovnle" "cmovb" "cmovnc" "cmovae" "cmovbe" "cmova" "cvtdq2ps" "cvtps2dq" "cvttps2dq" "cvtps2pd" "cvtpd2ps" "cvtss2sd" "cvtsd2ss" "cvtdq2pd" "xorps" "pxor" "sqrtps" "sqrtss" "sqrtsd" "addps" "addss" "addsd" "mulps" "mulss" "mulsd" "subps" "subss" "subsd" "minps" "minss" "minsd" "divps" "divss" "divsd" "maxps" "maxss" "maxsd" "cvtsi2ss" "cvtsi2sd" "cvttss2si" "cvttsd2si" "cvtss2si" "cvtsd2si" "shufps" "pshufd" "movups" "movaps" "movdqu" "movdqa" "movss" "movsd" "movd" "movq" "jb" "jbe" "jae" "jnb" "jc" "jnc" "jna" "jo" "jno" "jp" "jnp" "jnl" "jng" "jnle" "jnge" "mul" "div" "inc" "dec" "cdq" "leave" "xchg" "movzx" ""

#mh 'i.mov 'i.alu 'i.alu 'i.alu 'i.alu 'i.alu 'i.alu 'i.test 'i.bt 'i.un 'i.un 'i.un 'i.imul 'i.shf 'i.shf 'i.shf
	'i.shd 'i.shd 'i.rr 'i.rr 'i.rr 'i.rr 'i.rr 'i.rr 'i.rr 'i.rr
	'i.movsx 'i.rr 'i.pf 'i.pf 'i.rr 'i.rr 'i.push 'i.push 'i.call 'i.jmp
	'i.jcc 'i.jcc 'i.jcc 'i.jcc 'i.jcc 'i.jcc 'i.jcc 'i.jcc 'i.jcc 'i.jcc 'i.jcc
	'i.one 'i.one 'i.one 'i.one 'i.rep 'i.acall 'i.cinvoke 'i.one 'i.invoke 'i.invoke
	'i.rr 'i.rr 'i.rr 'i.rr 'i.rr 'i.rr 'i.rr 'i.rr 'i.rr 'i.rr 'i.sse 'i.sse 'i.sse 'i.sse 'i.sse 'i.sse 'i.sse 'i.sse 'i.sse 'i.sse 'i.sse 'i.sse 'i.sse 'i.sse 'i.sse 'i.sse 'i.sse 'i.sse 'i.sse 'i.sse 'i.sse 'i.sse 'i.sse 'i.sse 'i.sse 'i.sse 'i.sse 'i.sse 'i.sse 'i.sse 'i.sse 'i.cvt 'i.cvt 'i.cvt 'i.cvt 'i.cvt 'i.cvt 'i.sshf 'i.sshf 'i.xmov 'i.xmov 'i.xmov 'i.xmov 'i.xmov 'i.xmov 'i.movd 'i.movq 'i.jcc 'i.jcc 'i.jcc 'i.jcc 'i.jcc 'i.jcc 'i.jcc 'i.jcc 'i.jcc 'i.jcc 'i.jcc 'i.jcc 'i.jcc 'i.jcc 'i.jcc 'i.un 'i.un 'i.inc 'i.inc 'i.one 'i.one 'i.xchg 'i.movsx

#ma 0 0 1 4 5 6 7 0 0 2 3 7 0 4 5 7
	$0fa4 $0fac $0f42 $0f44 $0f44 $0f45 $0f48 $0f4f $0f4d $0f4c
	$0fbe $63 $0fbd $0fbc $0fbd $8d $50 $58 0 0
	7 4 15 13 12 14 5 9 5 8 4
	$c3 $9948 $fc $fd 0 0 0 $050f 0 0
	$0f45 $0f49 $0f4e $0f4d $0f4f $0f42 $0f43 $0f43 $0f46 $0f47 $005b $665b $f35b $005a $665a $f35a $f25a $f3e6 $0057 $66ef $0051 $f351 $f251 $0058 $f358 $f258 $0059 $f359 $f259 $005c $f35c $f25c $005d $f35d $f25d $005e $f35e $f25e $005f $f35f $f25f $f32a $f22a $f32c $f22c $f32d $f22d $00c6 $6670 $0010 $0028 $f36f $666f $f310 $f210 0 0 2 6 3 3 2 3 6 0 1 10 11 13 14 15 12 4 6 0 1 $99 $c9 0 $0fb6


:find | -- n
	'mn 0 ( over c@ 1? drop over is? 1? ( drop nip ; ) drop swap >>0 swap 1+ ) 3drop -1 ;

::x64.ins | -- ; instruccion del token actual
	find -? ( drop a.error ; )
	3 << dup 'ma + @ swap 'mh + @ ex
	eol? 0? ( a.error ) drop
	pc 'a.init ! ;
