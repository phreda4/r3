| r3opt1 - emission layer for r3comp
| PHREDA 2026
|---------------------------------------------------------------
| stack pointer folding
|
| the code of each base word is written for a canonical stack ( [rbp] = NOS,
| rax = TOS ) and moves rbp every time. This layer keeps the movements of rbp
| as a pending displacement (rbd) and fixes the offsets of the next [rbp+k]:
|
|   sub rbp,8 , add rbp,16 , mov rax,[rbp]   ->  mov rax,[rbp+8] , and later  add rbp,8
|   2DROP DROP  one single  sub rbp,24  (when it is needed)
|
| rbp is made real (canonical) before: call word, ret, jmp, jcc, labels
| ( before jcc with lea, the flags must live )
| calls to the system ( call rax , acall , cinvoke64 ) do not touch rbp
|
| 1 line of text for each instruction
|
| peephole window ( the lines are written when the next one is known ):
|   call wN , ret                 ->  jmp wN                  tail call
|   call rcx , ret                ->  jmp rcx                 tail EX
|   jcc A , jmp B , A:            ->  jncc B , A:
|   after jmp / ret until the next label: dead code, not written
|---------------------------------------------------------------
^r3/lib/mem.r3
^r3/lib/str.r3
^r3/lib/parse.r3

##nins 0			| instructions received
##nout 0			| instructions written

#rbd 0				| pending displacement: real rbp + rbd = logical rbp
##opt.dies 0			| registers that die in the op that is written now
#h0k 0				| 1 = a load waits in hold0 , under the held line
#hold0 * 256
#pda 0				| the same for A ( r14 ) : add r14,K not written yet
#pdb 0				| and for B ( r15 )
#ibuf * 256			| rewritten instruction
#lbuf * 256			| text of the instruction in construction
#hsv				| here saved

|---------------------------------------------------------------
| build an instruction with the usual words ( ,s ,d ,h ,c ) :
|   ib  "mov rax," ,s 5 ,d  ie opt.ins
::ib | -- ; the next text goes to lbuf
	here 'hsv ! 'lbuf 'here ! ;
::ie | -- "text" ; end of the text, back to the output
	0 ,c hsv 'here ! 'lbuf ;

|---------------------------------------------------------------
| output
:o.tab 9 ,c ;
:o.nl 10 ,c ;

:,reg32 | adr -- adr' ; the register at adr as r32 , adr' is after the comma
	1+ dup c@ $30 $39 in? ( drop "r" ,s ( c@+ $2c <>? ,c ) drop "d" ,s ; )
	drop "e" ,s ( c@+ $2c <>? ,c ) drop ;

| mov r64 , $80000000..$FFFFFFFF  ->  mov r32 : same value , 4 bytes less
:,ins | "instr" --
	"mov r" =pre 0? ( drop ,s ; ) drop
	dup 4 + ( c@+ $2c <>? drop ) drop
	"0x" =pre 0? ( 2drop ,s ; ) drop
	count 10 >? ( 2drop ,s ; ) 2drop
	"mov " ,s 4 + ,reg32 "," ,s ,s ;

:emit1 | "instr" --
	1 'nout +! o.tab ,ins o.nl ;

:emitl | "label" --
	,s o.nl ;

|---------------------------------------------------------------
| text helpers ( B = destination )
:bput | str --
	( c@+ 1? cb!+ ) 2drop ;

:bnum | n --
	.d bput ;

| offset  [rbp+8] [rbp-1*8] [rbp+8*2] [rbp]
:pk | adr -- adr' k
	str>nro over c@ $2a =? ( drop swap 1+ str>nro rot * ; ) drop ;

:rdk | -- k
	a> c@ $5d =? ( drop 0 ; ) drop
	a> pk swap >a ;

:rbn | k --
	0? ( drop ; )
	+? ( $2b cb!+ ) bnum ;

:rbk | disp prefix -- ; A is after the register
	swap rdk + swap bput rbn $5d cb!+ 1 a+ ;

| [r14...] is touched only with a pending displacement : then it is [r14] or [r14+k]
:lbr | -- ; A is after "["
	a> "rbp" =pre 1? ( 2drop 3 a+ rbd "[rbp" rbk ; ) drop
	"r14" =pre 1? ( drop pda 1? ( nip 3 a+ "[r14" rbk ; ) ) drop
	"r15" =pre 1? ( drop pdb 1? ( nip 3 a+ "[r15" rbk ; ) ) drop
	drop $5b cb!+ ;

:rwc | ch --
	$5b =? ( drop lbr ; )
	cb!+ ;

:rewrite | s -- 'ibuf ; fix all the [rbp+k] with the displacement
	>a 'ibuf >b
	( ca@+ 1? rwc ) drop
	0 cb!+ 'ibuf ;

|---------------------------------------------------------------
| 8 , 8*3
:parsemul | adr -- n
	str>nro swap dup c@ $2a =? ( drop 1+ str>nro nip * ; ) 2drop ;

|---------------------------------------------------------------
| pending displacement
:flushrbp | --
	rbd 0? ( drop ; )
	+? ( o.tab "add rbp," ,s ,d o.nl 0 'rbd ! ; )
	neg o.tab "sub rbp," ,s ,d o.nl 0 'rbd ! ;

:learbp | --
	rbd 0? ( drop ; )
	+? ( o.tab "lea rbp,[rbp+" ,s ,d "]" ,s o.nl 0 'rbd ! ; )
	neg o.tab "lea rbp,[rbp-" ,s ,d "]" ,s o.nl 0 'rbd ! ;

:flushA | --
	pda 0? ( drop ; )
	1 'nout +!
	+? ( o.tab "add r14," ,s ,d o.nl 0 'pda ! ; )
	neg o.tab "sub r14," ,s ,d o.nl 0 'pda ! ;
:flushB | --
	pdb 0? ( drop ; )
	1 'nout +!
	+? ( o.tab "add r15," ,s ,d o.nl 0 'pdb ! ; )
	neg o.tab "sub r15," ,s ,d o.nl 0 'pdb ! ;
:leaA | --
	pda 0? ( drop ; )
	1 'nout +!
	+? ( o.tab "lea r14,[r14+" ,s ,d "]" ,s o.nl 0 'pda ! ; )
	neg o.tab "lea r14,[r14-" ,s ,d "]" ,s o.nl 0 'pda ! ;
:leaB | --
	pdb 0? ( drop ; )
	1 'nout +!
	+? ( o.tab "lea r15,[r15+" ,s ,d "]" ,s o.nl 0 'pdb ! ; )
	neg o.tab "lea r15,[r15-" ,s ,d "]" ,s o.nl 0 'pdb ! ;

| everything that is pending becomes real
:flushadd | -- ; flushA flushB and rbp
	flushA flushB flushrbp ;
:flushlea | -- ; the same without changing the flags
	leaA leaB learbp ;

|---------------------------------------------------------------
| PEEPHOLE : pending lines
|   pk  0 none  1 call wN  2 jcc  3 jcc,jmp  4 call rcx  6 shl reg,n
|   rbp must be canonical ( rbd = 0 ) to join the lines
|---------------------------------------------------------------
#pend * 256		| first pending line
#pend2 * 256	| second pending line
#pk 0
#pkf 0			| 1 = the pending call is to a word with the arguments in registers ( callf )
#dead 0			| 1 = unreachable code ( after jmp / ret ) until the next label
#tmpl * 256

|---------------------------------------------------------------
| HELD LINE : the last plain instruction waits one step ( hk = 1 ) to join with the next one
|   mov A,B ; add A,n          ->  lea A,[B+n]       ( 1 instruction less )
|   add/sub/and/or/xor/neg A ; test A,A   ->  the test is not needed ( jz jnz js jns )
|   mov [X],B ; mov A,[X]      ->  mov [X],B ; mov A,B  ( not written if A = B )
|   mov A,B ; ... ; mov B,A    ->  the second is not written ( A and B were not written between )
| trk = 1 : the last register copy  tra <- trb  is still valid ( forgotten at calls , jumps , labels )
|---------------------------------------------------------------
#hold * 256
#hk 0
#cur 0
#sop * 16 #sa * 64 #sb * 128		| the new instruction : op , first operand , second
#hop * 16 #ha * 64 #hb * 128		| the held one
#trk 0
#tra * 16 #trb * 16
#cch 0
#xop 0 #xa 0 #xb 0
#regs "rax" "rcx" "rdx" "rbx" "rsi" "rdi" "r8" "r9" "r10" "r11" "r12" "r13" "r14" "r15" ( 0 )
#wops "add" "sub" "and" "or" "xor" "imul" "shl" "sar" "shr" "lea" "movsx" "movsxd" "neg" "not" ( 0 )
#fops "add" "sub" "and" "or" "xor" "neg" ( 0 )


#jh 0				| 1 = a jcc waits in pend0 : the pending call may end as a jmp
#pend0 * 256

:jcout | -- ; the waiting jcc is written
	jh 1? ( 'pend0 emit1 0 'jh ! ) drop ;

:pflush0 | -- ; the held line and the pending lines go to the output as they are
	jcout
	h0k 1? ( 'hold0 emit1 0 'h0k ! ) drop
	hk 1? ( 'hold emit1 0 'hk ! ) drop
	pk 0? ( drop ; )
	'pend emit1
	3 =? ( 'pend2 emit1 ) drop
	0 'pk ! ;

:pflush | -- ; the same , and the register copy that is known is forgotten
	0 'trk ! pflush0 ;

:emitjmp | -- ; the pending call becomes jmp
	jh 1? ( drop						| hold both : cclose may join them
		"jmp " 'pend2 strcpy 'pend 5 + 'pend2 strcat
		'pend0 'pend strcpy 3 'pk ! 0 'jh ! ; ) drop
	o.tab "jmp " ,s 'pend 5 + ,s o.nl
	1 'nout +! 0 'pk ! ;

| jcc -> inverse jcc
#jlist "jz" "jnz" "jnz" "jz" "jge" "jl" "jl" "jge" "jg" "jle" "jle" "jg"
"je" "jne" "jne" "je" "js" "jns" "jns" "js" "ja" "jbe" ( 0 )

:jinv | "jcc ..." -- "jncc"/0
	'jlist ( dup c@ 1?
		drop over over =s 1? ( drop nip >>0 ; ) drop
		>>0 >>0 )
	3drop 0 ;

:tgt1 'pend 32 findchar 1+ ;		| target of the pending jcc
:tgt2 'pend2 4 + ;					| target of the pending jmp

:labmatch | "label:" "target" -- f
	swap 'tmpl strcpy
	'tmpl count + 1- 0 swap c!
	'tmpl swap =s ;

:cclose | "label:" -- ; the label comes after  jcc A , jmp B
	'pend jinv 0? ( drop pflush flushadd emitl ; )
	over tgt1 labmatch 0? ( 2drop pflush flushadd emitl ; ) drop
	o.tab ,s " " ,s tgt2 ,s o.nl
	1 'nout +! 0 'pk !
	emitl ;

|--- each kind of instruction
:tailfix? | -- f ; call of a fast word , drops of the stack , ret
	pk 1 <>? ( drop 0 ; ) drop
	pkf 0? ( ; ) drop
	rbd -? ( drop 1 ; ) drop 0 ;

:i.ret | t --
	tailfix? 1? ( 2drop rbd 1? ( jcout ) drop flushadd emitjmp 1 'dead ! ; ) drop
	pk 1 =? ( rbd 0? ( 3drop emitjmp 1 'dead ! ; ) drop ) drop
	pk 4 =? ( rbd 0? ( 3drop emitjmp 1 'dead ! ; ) drop ) drop
	pflush flushadd emit1 1 'dead ! ;

:i.call | t --
	pk 2 =? ( rbd 0? ( 2drop 'pend 'pend0 strcpy 'pend strcpy 1 'pk ! 0 'pkf ! 0 'trk ! 1 'jh ! ; ) drop ) drop
	pflush flushadd 'pend strcpy 1 'pk ! 0 'pkf ! ;

:i.callf | t -- ; "callf wN" : the same call , the callee does not read the stack
	pk 2 =? ( rbd 0? ( 2drop 'pend 'pend0 strcpy "call w" 'pend strcpy 7 + 'pend strcat 1 'pk ! 1 'pkf ! 0 'trk ! 1 'jh ! ; ) drop ) drop
	pflush flushadd "call w" 'pend strcpy 7 + 'pend strcat 1 'pk ! 1 'pkf ! ;

:i.callx | t --
	pflush flushadd 'pend strcpy 4 'pk ! ;

:i.jcc | t -- ; flags must live, lea
	pflush flushlea 'pend strcpy 2 'pk ! ;

:i.jmpl | t -- ; jmp to a local label
	pk 2 =? ( rbd 0? ( 2drop 'pend2 strcpy 3 'pk ! 1 'dead ! ; ) drop ) drop
	pflush flushadd emit1 1 'dead ! ;

#shp 0 #shn 0

:shl.pre | t -- ; tmpl = "shl reg," of the line , shp = its comma , shn = its length
	dup 44 findchar dup 'shp ! over - 1+ dup 'shn !
	'tmpl -rot cmove
	0 'tmpl shn + c! ;

:putnum | n adr -- ; n 0..99
	over 10 <? ( drop swap $30 + over c! 0 swap 1+ c! ; ) drop
	over 10 / $30 + over c! swap 10 mod $30 + over 1+ c! 0 swap 2 + c! ;

:shl.add? | n -- f ; the pending shift of the same register takes n more
	pk 6 <>? ( 2drop 0 ; ) drop
	'pend 'tmpl =pre 0? ( 3drop 0 ; ) 2drop
	'pend shn + str>nro nip over + nip
	dup 63 >? ( 2drop 0 ; ) drop
	'pend shn + putnum 1 ;

:i.shl | t -- ; shl reg,n  shl reg,m  ->  shl reg,n+m
	dup shl.pre
	shp 1+ str>nro swap c@ 0? ( drop shl.add? 1? ( 2drop ; ) drop pflush 'pend strcpy 6 'pk ! ; )
	2drop pflush emit1 ;

:i.jmp | t -- ; a tail call : jcc A , jmp wX , A: is also inverted
	"jmp w" =pre 1? ( drop i.jmpl ; ) drop
	pflush flushadd emit1 1 'dead ! ;

:seq | a b -- f ; the two strings are equal
	cmpstr 0? ( drop 1 ; ) drop 0 ;

:inlist? | str 'list -- f
	( dup c@ 1? drop
		over over seq 1? ( 3drop 1 ; ) drop
		>>0 ) 3drop 0 ;

:reg? | str -- f ; a register of 64 bits ( no rsp , rbp )
	'regs inlist? ;

:dec? | str -- f ; a decimal number , with sign
	dup c@ $2d =? ( swap 1+ swap ) drop
	dup c@ 0? ( 2drop 0 ; ) drop
	( c@+ 1? $30 <? ( 2drop 0 ; ) $39 >? ( 2drop 0 ; ) drop ) 2drop 1 ;

:cpyto | src dst ch -- src' ; copy to dst until ch ( or the end ) , src' is at ch
	'cch ! >b
	( dup c@ 1? cch <>? drop c@+ cb!+ ) drop
	0 cb!+ ;

:split | str 'op 'a 'b -- ; "op a,b"
	'xb ! 'xa ! 'xop !
	xop 32 cpyto
	dup c@ 1? ( swap 1+ swap ) drop
	xa 44 cpyto
	dup c@ 1? ( swap 1+ swap ) drop
	xb 0 cpyto drop ;

|--- the copy of registers
:tr.set | -- ; the instruction is mov A,B
	'sa 'tra strcpy 'sb 'trb strcpy 1 'trk ! ;

:wreg? | -- f ; the destination is a register of the copy
	trk 0? ( ; ) drop
	'sa 'tra seq 1? ( ; ) drop
	'sa 'trb seq ;

:wclear 0 'trk ! ;

:tr.alu | -- ; the op writes its first operand
	'sop "imul" seq 1? ( 'sb c@ 0? ( 2drop wclear ; ) drop ) drop
	'sa reg? 1? ( drop wreg? 1? ( wclear ) drop ; ) drop
	'sa 91 findchar 0? ( wclear ) drop ;

:tr.upd | -- ; the copy that is valid after the instruction ( sop sa sb )
	'sop "mov" seq 1? ( drop
		'sa reg? 1? ( drop
			'sb reg? 1? ( drop tr.set ; ) drop
			wreg? 1? ( wclear ) drop ; ) drop
		'sa 91 findchar 0? ( wclear ) drop ; ) drop
	'sop "cmp" seq 1? ( drop ; ) drop
	'sop "test" seq 1? ( drop ; ) drop
	'sop 'wops inlist? 1? ( drop tr.alu ; ) drop
	wclear ;

|--- joins of the held line with the new one
:movmov? | -- f ; mov B,A that undoes a mov A,B
	trk 0? ( ; ) drop
	'sop "mov" seq 0? ( ; ) drop
	'sa 'trb seq 0? ( ; ) drop
	'sb 'tra seq ;

:testelim? | -- f ; test A,A after an op that sets the flags of A
	hk 0? ( ; ) drop
	'sop "test" seq 0? ( ; ) drop
	'sa 'sb seq 0? ( ; ) drop
	'sa 'ha seq 0? ( ; ) drop
	'sa reg? 0? ( ; ) drop
	'hop 'fops inlist? ;

:leafuse? | -- f ; mov A,B + add/sub A,n
	hk 0? ( ; ) drop
	'hop "mov" seq 0? ( ; ) drop
	'ha reg? 0? ( ; ) drop
	'hb reg? 0? ( ; ) drop
	'ha 'hb seq 1? ( drop 0 ; ) drop
	'sa 'ha seq 0? ( ; ) drop
	'sb dec? 0? ( ; ) drop
	'sb str>nro nip abs $7ffffff >? ( drop 0 ; ) drop
	'sop "add" seq 1? ( drop 1 ; ) drop
	'sop "sub" seq ;

:,disp | n -- 
	0? ( drop ; )
	+? ( $2b ,c ) ,d ;

:leagen | -- ; the held line becomes lea A,[B+n]
	'sb str>nro nip
	'sop "sub" seq 1? ( swap neg swap ) drop
	ib "lea " ,s 'ha ,s ",[" ,s 'hb ,s ,disp "]" ,s ie
	'hold strcpy
	'hold 'hop 'ha 'hb split ;

:hold.new | "instr" -- ; the held line goes out , this one is held
	dup 'cur ! 'sop 'sa 'sb split
	pflush0 cur 'hold strcpy 1 'hk !
	'hold 'hop 'ha 'hb split
	tr.upd ;

| mov qword[X],B ; mov A,qword[X]  ->  mov qword[X],B ; mov A,B     ( nothing if A = B )
:reload? | -- f ; the new line reads what the held line has just stored
	hk 0? ( ; ) drop
	'hop "mov" seq 0? ( ; ) drop
	'sop "mov" seq 0? ( ; ) drop
	'ha "qword[" =pre nip 0? ( ; ) drop
	'hb reg? 0? ( ; ) drop
	'sa reg? 0? ( ; ) drop
	'sb 'ha seq ;

:reload | --
	'sa 'hb seq 1? ( drop ; ) drop
	ib "mov " ,s 'sa ,s "," ,s 'hb ,s ie hold.new ;

|---------------------------------------------------------------
| a load whose register is used once becomes a memory operand
|   mov r,qword[X] ; op d,r                  ->  op d,qword[X]
|   mov r,qword[X] ; op r,v ; mov qword[X],r ->  op qword[X],v
| r must die there ( opt.dies , set by r3ir )
|---------------------------------------------------------------
#mops "add" "sub" "and" "or" "xor" ( 0 )

:dies? | str -- f ; the value of the register str is not used after this op
	0 'regs ( dup c@ 1? drop
		pick2 over seq 1? ( 2drop nip 1 swap << opt.dies and ; ) drop
		>>0 swap 1+ swap ) 4drop 0 ;

:loadheld? | -- f ; the held line is mov reg,qword[..]
	hk 0? ( ; ) drop
	'hop "mov" seq 0? ( ; ) drop
	'ha reg? 0? ( ; ) drop
	'hb "qword[" =pre nip ;

:loadfold? | -- f
	loadheld? 0? ( ; ) drop
	'sb 'ha seq 0? ( ; ) drop
	'sa reg? 0? ( ; ) drop
	'sa 'ha seq 1? ( drop 0 ; ) drop
	'sop 'mops inlist? 'sop "imul" seq or 'sop "cmp" seq or 0? ( ; ) drop
	'sb dies? ;

:loadfold | --
	ib 'sop ,s " " ,s 'sa ,s "," ,s 'hb ,s ie
	0 'hk ! hold.new ;

| the second case : first keep the load under the operation
:rmw? | -- f ; held = mov r,qword[X] , new = op r,v
	loadheld? 0? ( ; ) drop
	h0k 1? ( drop 0 ; ) drop
	'sop 'mops inlist? 0? ( ; ) drop
	'sa 'ha seq 0? ( ; ) drop
	'sb reg? 'sb dec? or 0? ( ; ) drop
	'sb 'ha seq 1? ( drop 0 ; ) drop
	'hb 'ha findstr 0? ( drop 1 ; ) drop 0 ;

:rmw.keep | --
	'hold 'hold0 strcpy 1 'h0k !
	cur 'hold strcpy 1 'hk !
	'hold 'hop 'ha 'hb split
	tr.upd ;

#r0 * 64 #x0 * 256 #y0 * 64
:rmw.store? | -- f ; held = op r,v over a load , new = mov qword[X],r and r dies
	h0k 0? ( ; ) drop
	hk 0? ( ; ) drop
	'sop "mov" seq 0? ( ; ) drop
	'hold0 'y0 'r0 'x0 split
	'sa 'x0 seq 0? ( ; ) drop
	'sb 'r0 seq 0? ( ; ) drop
	'ha 'r0 seq 0? ( ; ) drop
	'sb dies? ;

:rmw.store | --
	ib 'hop ,s " " ,s 'x0 ,s "," ,s 'hb ,s ie
	0 'hk ! 0 'h0k ! hold.new ;

:hold.in | t -- ; a plain instruction
	dup 'cur ! 'sop 'sa 'sb split
	movmov? 1? ( drop ; ) drop
	testelim? 1? ( drop ; ) drop
	leafuse? 1? ( drop leagen tr.upd ; ) drop
	reload? 1? ( drop reload ; ) drop
	rmw.store? 1? ( drop rmw.store ; ) drop
	loadfold? 1? ( drop loadfold ; ) drop
	rmw? 1? ( drop rmw.keep ; ) drop
	pflush0 cur 'hold strcpy 1 'hk !
	'hold 'hop 'ha 'hb split
	tr.upd ;

:dispatch | t --
	"ret" =pre 1? ( drop i.ret ; ) drop
	"callf w" =pre 1? ( drop i.callf ; ) drop
	"call w" =pre 1? ( drop i.call ; ) drop
	"call rcx" =pre 1? ( drop i.callx ; ) drop
	"jmp l_" =pre 1? ( drop i.jmpl ; ) drop
	"jmp " =pre 1? ( drop i.jmp ; ) drop
	"shl " =pre 1? ( drop i.shl ; ) drop
	dup c@ $6a =? ( drop i.jcc ; ) drop
	hold.in ;

|---------------------------------------------------------------
|---------------------------------------------------------------
| SYS in a row : the frame of a call to the system is
|   mov r12,rsp ; and rsp,-16 ; call ... ; mov rsp,r12
| the restore is held while the next lines do not use the stack ( rsp ) nor r12 ,
| and if the next line starts a new frame it is not written: the stack
| stays aligned and r12 keeps the original rsp
|   rsa  1 = "mov rsp,r12" held , 2 = and "mov r12,rsp" held
|   rsk  1 = inside the body of the fused SYS ( until its call )
|---------------------------------------------------------------
#rsa 0
#rsk 0

|---------------------------------------------------------------
| folding of A and B : add r14,K is kept in pda , [r14] receives it
| Any other use of the register writes it first
|---------------------------------------------------------------
:acc | n 'pd -- ; the register changes , but the line is not written
	pk 1? ( pflush0 ) drop		| a pending call or jump must not absorb it
	0 'trk !
	+! ;

:memform | adr -- f ; adr at "r14" : it is [r14] or [r14+k] or [r14-k]
	dup 1- c@ $5b <>? ( 2drop 0 ; ) drop
	3 + c@+
	$5d =? ( 2drop 1 ; )
	$2b <>? ( $2d <>? ( 2drop 0 ; ) ) drop
	( c@+ $2f >? $3a <? drop )
	$5d =? ( 2drop 1 ; )
	2drop 0 ;

#rreg #rk
:regkind | str reg -- k ; 0 = not used , 1 = only as [reg+k] , 2 = other use
	'rreg ! 0 'rk !
	( rreg findstr 1?
		dup memform 0? ( 2drop 2 ; ) drop
		1 'rk ! 3 + ) drop
	rk ;

:useA | str -- str ; before the line str is written
	pda 0? ( drop ; ) drop
	dup "r14" regkind 2 <? ( drop ; ) drop
	"mov r14," =pre 1? ( drop dup 8 + "r14" findstr 0? ( drop 0 'pda ! ; ) ) drop
	"pop r14" =pre 1? ( drop 0 'pda ! ; ) drop
	pflush0 flushA ;

:useB | str -- str
	pdb 0? ( drop ; ) drop
	dup "r15" regkind 2 <? ( drop ; ) drop
	"mov r15," =pre 1? ( drop dup 8 + "r15" findstr 0? ( drop 0 'pdb ! ; ) ) drop
	"pop r15" =pre 1? ( drop 0 'pdb ! ; ) drop
	pflush0 flushB ;

:sysflush | str -- str ; a call to the system may come back to r3 code
	pda pdb or 0? ( drop ; ) drop
	"call" =pre 1? ( drop pflush0 flushA flushB ; ) drop
	"acall" =pre 1? ( drop pflush0 flushA flushB ; ) drop
	"cinvoke" =pre 1? ( drop pflush0 flushA flushB ; ) drop ;

:zreg? | str -- f ; "r..,0" with a 64 bit register
	dup c@ $72 <>? ( 2drop 0 ; ) drop
	44 findchar 0? ( ; )
	dup 1- c@ $64 =? ( 2drop 0 ; ) $62 =? ( 2drop 0 ; ) $77 =? ( 2drop 0 ; ) drop
	1+ "0" seq ;

:ins1 | "instr" -- ; the normal path
	"sub " =pre 1? ( drop dup 4 + zreg? 1? ( 2drop ; ) ) drop		| add and sub of 0
	"add " =pre 1? ( drop dup 4 + zreg? 1? ( 2drop ; ) ) drop
	"add rbp," =pre 1? ( drop 8 + parsemul 'rbd +! ; ) drop
	"sub rbp," =pre 1? ( drop 8 + parsemul neg 'rbd +! ; ) drop
	"add r14," =pre 1? ( drop dup 8 + dec? 1? ( drop 8 + str>nro nip 'pda acc ; ) ) drop
	"sub r14," =pre 1? ( drop dup 8 + dec? 1? ( drop 8 + str>nro nip neg 'pda acc ; ) ) drop
	"add r15," =pre 1? ( drop dup 8 + dec? 1? ( drop 8 + str>nro nip 'pdb acc ; ) ) drop
	"sub r15," =pre 1? ( drop dup 8 + dec? 1? ( drop 8 + str>nro nip neg 'pdb acc ; ) ) drop
	sysflush useA useB
	rewrite dispatch ;

:rflush | -- ; the held lines are written
	rsa 0? ( drop ; )
	"mov rsp,r12" ins1
	2 =? ( "mov r12,rsp" ins1 ) drop
	0 'rsa ! 0 'rsk ! ;

:simple? | "instr" -- f ; it does not use rsp , r12 , nor the flow
	dup "rsp" findstri 1? ( 2drop 0 ; ) drop
	dup "r12" findstri 1? ( 2drop 0 ; ) drop
	"mov " =pre 1? ( 2drop 1 ; ) drop
	"add " =pre 1? ( 2drop 1 ; ) drop
	"sub " =pre 1? ( 2drop 1 ; ) drop
	"and " =pre 1? ( 2drop 1 ; ) drop
	"or " =pre 1? ( 2drop 1 ; ) drop
	"xor " =pre 1? ( 2drop 1 ; ) drop
	"imul " =pre 1? ( 2drop 1 ; ) drop
	"shl " =pre 1? ( 2drop 1 ; ) drop
	"shr " =pre 1? ( 2drop 1 ; ) drop
	"sar " =pre 1? ( 2drop 1 ; ) drop
	"cmp " =pre 1? ( 2drop 1 ; ) drop
	"test " =pre 1? ( 2drop 1 ; ) drop
	"neg " =pre 1? ( 2drop 1 ; ) drop
	"not " =pre 1? ( 2drop 1 ; ) drop
	"lea " =pre 1? ( 2drop 1 ; ) drop
	"movsx" =pre 1? ( 2drop 1 ; ) drop
	"cqo" =pre 1? ( 2drop 1 ; ) drop
	"idiv " =pre 1? ( 2drop 1 ; ) drop
	"shrd " =pre 1? ( 2drop 1 ; ) drop
	"shld " =pre 1? ( 2drop 1 ; ) drop
	drop 0 ;

:rsa.in | "instr" -- ; a line while the restore is held
	rsa 2 =? ( drop
		dup "and rsp,-16" = 1? ( 2drop 1 'rsa ! 1 'rsk ! ; ) drop
		rflush ins1 ; ) drop
	rsk 1? ( drop				| the body of the SYS ( the arguments ) , the call ends it
		"call qword[" =pre 1? ( drop 0 'rsk ! ins1 ; ) drop
		"call rax" =pre 1? ( drop 0 'rsk ! ins1 ; ) drop
		ins1 ; ) drop
	dup "mov r12,rsp" = 1? ( 2drop 2 'rsa ! ; ) drop
	dup "mov rsp,r12" = 1? ( 2drop ; ) drop		| the held one is enough
	dup simple? 0? ( drop rflush ins1 ; ) drop
	ins1 ;

|---------------------------------------------------------------
| a label that is only reached by jumps ( after ret / jmp ) and that is followed by jmp
| is an alias of the target :  label l_8 at l_5
|---------------------------------------------------------------
##opt.noalias 0		| 1 = the target does not have the alias ( nasm ) : Haiku
#plb 0
#plab * 64

:plb.out | -- ; the held label goes out
	plb 0? ( drop ; ) drop
	'plab emitl 0 'plb ! 0 'dead ! ;

:plb.alias? | t -- t f ; t = "jmp l_X"
	dup 4 + 'plab swap =pre nip 1? ( drop 0 ; ) drop
	'plab count + 1- 0 swap c!
	"label " ,s 'plab ,s " at " ,s dup 4 + ,s o.nl
	0 'plb ! 1 'nout +! 1 ;

::opt.ins | "instr" --
	1 'nins +!
	plb 1? ( drop
		"jmp l_" =pre 1? ( drop plb.alias? 1? ( 2drop ; ) drop ) drop
		plb.out 0 ) drop
	dead 1? ( 2drop ; ) drop
	rsa 0 <>? ( drop rsa.in ; ) drop
	dup "mov rsp,r12" = 1? ( 2drop 1 'rsa ! 0 'rsk ! ; ) drop
	ins1 ;

##opt.align 0		| 1 = the next label is aligned

::opt.label | "label:" --
	0 'trk ! rflush plb.out
	dead 1? ( drop pk 0? ( drop opt.noalias 0? ( drop dup "l_" =pre 1? ( 2drop 'plab strcpy 1 'plb ! ; ) drop ) ) ) drop
	0 'dead !
	pk 3 =? ( drop cclose ; ) drop
	pflush flushadd
	opt.align 1? ( "align 16" emitl ) drop		| head of a loop
	emitl ;

::opt.clear | -- ; the state of the optimizer ( the counters stay )
	0 'jh ! 0 'h0k ! 0 'opt.dies ! 0 'rsa ! 0 'rsk ! 0 'rbd ! 0 'pda ! 0 'pdb ! 0 'pk ! 0 'dead ! 0 'plb ! 0 'hk ! 0 'trk ! ;

::opt.reset | --
	0 'nins ! 0 'nout ! opt.clear ;

::opt.end | --
	plb.out rflush pflush flushadd ;

::opt.flush | -- ; writes the pending lines ( before a comment )
	plb.out rflush pflush flushadd ;
