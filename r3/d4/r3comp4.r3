| r3 compiler 4 ir - plain.r3 to assembler text (fasm)
| r3comp + rax first, !+ @+ over labels, SYS with r12 (no stack slot for rsp)
| PHREDA 2026
|---------------------------------------------------------------
| the base words are made by r3ir (symbolic pass + register allocator) and r3opt1 (peephole)
| fragments here: only the words of the system (LOADLIB GETPROC SYS0..SYS10)
| input : mem/plain.r3 (made by r3plain.r3)
| output: asm/code.asm asm/data.asm asm/set.asm (see asm/r3fasm*.asm)
|
| registers
|   rax = TOS     rbp = data stack pointer, [rbp] = NOS (grows up)
|   rsp = return stack      r14 = A    r15 = B
|   rbx rcx rdx rsi rdi r8-r13 = scratch
|
| fragments: ';' separates instructions, '~' is the jump label
| labels: wN = word or var N (dic index), lN = token N, sN = string at strm+N
|---------------------------------------------------------------
^r3/lib/console.r3
^r3/d4/r3token.r3
^r3/d4/r3opt1.r3
^r3/d4/r3tkp.r3
^r3/d4/r3ir.r3
^r3/d4/r3cbase.r3
^r3/d4/buildopt.r3

|---------------------------------------------------------------
| FRAGMENTS of the system words (names as in r3base)
|---------------------------------------------------------------
#fragwin
"LOADLIB" "cinvoke64 LoadLibraryA,rax"
"GETPROC" "cinvoke64 GetProcAddress,qword[rbp],rax;sub rbp,8"
"SYS0" "mov r12,rsp;and rsp,-16;sub RSP,0x20;CALL ^;mov rsp,r12"
"SYS1" "mov r12,rsp;and rsp,-16;sub RSP,0x20;mov rcx,[rbp];call ^;sub rbp,8;mov rsp,r12"
"SYS2" "mov r12,rsp;and rsp,-16;sub RSP,0x20;mov rdx,[rbp];mov rcx,[rbp-1*8];call ^;sub rbp,8*2;mov rsp,r12"
"SYS3" "mov r12,rsp;and rsp,-16;sub RSP,0x20;mov r8,[rbp];mov rdx,[rbp-1*8];mov rcx,[rbp-2*8];call ^;sub rbp,8*3;mov rsp,r12"
"SYS4" "mov r12,rsp;and rsp,-16;sub RSP,0x20;mov r9,[rbp];mov r8,[rbp-1*8];mov rdx,[rbp-2*8];mov rcx,[rbp-3*8];call ^;sub rbp,8*4;mov rsp,r12"
"SYS5" "mov r12,rsp;and rsp,-16;sub RSP,0x30;mov rcx,[rbp];mov [rsp+0x20],rcx;mov r9,[rbp-1*8];mov r8,[rbp-2*8];mov rdx,[rbp-3*8];mov rcx,[rbp-4*8];call ^;sub rbp,8*5;mov rsp,r12"
"SYS6" "mov r12,rsp;and rsp,-16;sub RSP,0x30;mov rdx,[rbp];mov [rsp+0x28],rdx;mov rcx,[rbp-1*8];mov [rsp+0x20],rcx;mov r9,[rbp-2*8];mov r8,[rbp-3*8];mov rdx,[rbp-4*8];mov rcx,[rbp-5*8];call ^;sub rbp,8*6;mov rsp,r12"
"SYS7" "mov r12,rsp;and rsp,-16;sub RSP,0x40;mov rcx,[rbp];mov [rsp+0x30],rcx;mov rcx,[rbp-1*8];mov [rsp+0x28],rcx;mov rcx,[rbp-2*8];mov [rsp+0x20],rcx;mov r9,[rbp-3*8];mov r8,[rbp-4*8];mov rdx,[rbp-5*8];mov rcx,[rbp-6*8];call ^;sub rbp,8*7;mov rsp,r12"
"SYS8" "mov r12,rsp;and rsp,-16;sub RSP,0x40;mov rcx,[rbp];mov [rsp+0x38],rcx;mov rcx,[rbp-1*8];mov [rsp+0x30],rcx;mov rcx,[rbp-2*8];mov [rsp+0x28],rcx;mov rcx,[rbp-3*8];mov [rsp+0x20],rcx;mov r9,[rbp-4*8];mov r8,[rbp-5*8];mov rdx,[rbp-6*8];mov rcx,[rbp-7*8];call ^;sub rbp,8*8;mov rsp,r12"
"SYS9" "mov r12,rsp;and rsp,-16;sub RSP,0x50;mov rcx,[rbp];mov [rsp+0x40],rcx;mov rcx,[rbp-1*8];mov [rsp+0x38],rcx;mov rcx,[rbp-2*8];mov [rsp+0x30],rcx;mov rcx,[rbp-3*8];mov [rsp+0x28],rcx;mov rcx,[rbp-4*8];mov [rsp+0x20],rcx;mov r9,[rbp-5*8];mov r8,[rbp-6*8];mov rdx,[rbp-7*8];mov rcx,[rbp-8*8];call ^;sub rbp,8*9;mov rsp,r12"
"SYS10" "mov r12,rsp;and rsp,-16;sub RSP,0x50;mov rcx,[rbp];mov [rsp+0x48],rcx;mov rcx,[rbp-1*8];mov [rsp+0x40],rcx;mov rcx,[rbp-2*8];mov [rsp+0x38],rcx;mov rcx,[rbp-3*8];mov [rsp+0x30],rcx;mov rcx,[rbp-4*8];mov [rsp+0x28],rcx;mov rcx,[rbp-5*8];mov [rsp+0x20],rcx;mov r9,[rbp-6*8];mov r8,[rbp-7*8];mov rdx,[rbp-8*8];mov rcx,[rbp-9*8];call ^;sub rbp,8*10;mov rsp,r12"
( 0 )

#fraglin
"LOADLIB" "mov  rdi, rax;mov  rsi, 2;acall dlopen"
"GETPROC" "mov  rdi, [rbp];mov  rsi, rax;sub  rbp, 8;acall dlsym"
"SYS0" "mov r12,rsp;and rsp,-16;call ^;mov rsp,r12"
"SYS1" "mov r12,rsp;and rsp,-16;mov rdi,[rbp];call ^;sub rbp,8;mov rsp,r12"
"SYS2" "mov r12,rsp;and rsp,-16;mov rsi,[rbp];mov rdi,[rbp-1*8];call ^;sub rbp,8*2;mov rsp,r12"
"SYS3" "mov r12,rsp;and rsp,-16;mov rdx,[rbp];mov rsi,[rbp-1*8];mov rdi,[rbp-2*8];call ^;sub rbp,8*3;mov rsp,r12"
"SYS4" "mov r12,rsp;and rsp,-16;mov rcx,[rbp];mov rdx,[rbp-1*8];mov rsi,[rbp-2*8];mov rdi,[rbp-3*8];call ^;sub rbp,8*4;mov rsp,r12"
"SYS5" "mov r12,rsp;and rsp,-16;mov r8,[rbp];mov rcx,[rbp-1*8];mov rdx,[rbp-2*8];mov rsi,[rbp-3*8];mov rdi,[rbp-4*8];call ^;sub rbp,8*5;mov rsp,r12"
"SYS6" "mov r12,rsp;and rsp,-16;mov r9,[rbp];mov r8,[rbp-1*8];mov rcx,[rbp-2*8];mov rdx,[rbp-3*8];mov rsi,[rbp-4*8];mov rdi,[rbp-5*8];call ^;sub rbp,8*6;mov rsp,r12"
"SYS7" "mov r12,rsp;and rsp,-16;sub rsp,16;mov r10,[rbp];mov [rsp],r10;mov r9,[rbp-1*8];mov r8,[rbp-2*8];mov rcx,[rbp-3*8];mov rdx,[rbp-4*8];mov rsi,[rbp-5*8];mov rdi,[rbp-6*8];call ^;sub rbp,8*7;mov rsp,r12"
"SYS8" "mov r12,rsp;and rsp,-16;sub rsp,16;mov r10,[rbp];mov [rsp+8],r10;mov r10,[rbp-1*8];mov [rsp],r10;mov r9,[rbp-2*8];mov r8,[rbp-3*8];mov rcx,[rbp-4*8];mov rdx,[rbp-5*8];mov rsi,[rbp-6*8];mov rdi,[rbp-7*8];call ^;sub rbp,8*8;mov rsp,r12"
"SYS9" "mov r12,rsp;and rsp,-16;sub rsp,32;mov r10,[rbp];mov [rsp+16],r10;mov r10,[rbp-1*8];mov [rsp+8],r10;mov r10,[rbp-2*8];mov [rsp],r10;mov r9,[rbp-3*8];mov r8,[rbp-4*8];mov rcx,[rbp-5*8];mov rdx,[rbp-6*8];mov rsi,[rbp-7*8];mov rdi,[rbp-8*8];call ^;sub rbp,8*9;mov rsp,r12"
"SYS10" "mov r12,rsp;and rsp,-16;sub rsp,32;mov r10,[rbp];mov [rsp+24],r10;mov r10,[rbp-1*8];mov [rsp+16],r10;mov r10,[rbp-2*8];mov [rsp+8],r10;mov r10,[rbp-3*8];mov [rsp],r10;mov r9,[rbp-4*8];mov r8,[rbp-5*8];mov rcx,[rbp-6*8];mov rdx,[rbp-7*8];mov rsi,[rbp-8*8];mov rdi,[rbp-9*8];call ^;sub rbp,8*10;mov rsp,r12"
( 0 )


#osfrag 0	| list of the os (SYS, LOADLIB, GETPROC)
#ftab * 2048	| base word index -> fragment

| name list -- fragment/0
:findfrag
	( dup c@ 1? drop
		over over =s 1? ( drop nip >>0 ; ) drop
		>>0 >>0 )
	3drop 0 ;

:setfrag | i --
	dup basename osfrag findfrag
	swap 3 << 'ftab + ! ;

:buildtab
	0 ( dup basename c@ 1? drop dup setfrag 1+ ) 2drop ;

|---------------------------------------------------------------
| OUTPUT
|---------------------------------------------------------------
#tcur	| address of the current token
#lbl	| 1 byte for each token, 1 if it is a jump target , 2 = start of an anonymous word
#lpe	| for each token: index of the ) that jumps back to it ( loop head )
#wf * 65536		| flags of the word: 1 its address is taken , 2 unreliable stack effect ( ex , or it calls such a word )
#gff 0 #gfn 0 #gfo 0	| the word is fast / its inputs / its outputs

:wf? | w bit -- f
	swap 'wf + c@ and ;
:wf+ | w bit --
	over 'wf + c@ or swap 'wf + c! ;

:zalloc | 'var bytes -- ; a block of zeros at here , its address in var
	here pick2 !
	here 0 pick2 cfill
	'here +! drop ;

:,tab 9 ,c ;
:,wlab "w" ,s ,h ;
:,lab "l_" ,s ,h ;

:,asmc | char --
	$3b =? ( drop ie opt.ins ib ; )		| ;
	$7e =? ( drop "l_" ,s jt ,h ; )		| ~
	$5e =? ( drop ,sysfn ; )			| ^ the function of the SYS
	,c ;

:,asm | "a;b;c" -- ; each instruction goes to the optimizer
	ib ( c@+ 1? ,asmc ) 2drop ie opt.ins ;

|---------------------------------------------------------------
| TOKENS
|---------------------------------------------------------------
:tkv 8 >> $ffffffff and ;		| value
:tks 24 << 32 >> ;				| signed value
:tkidx tcur tok - 3 >> ;		| index of the current token
:jtarget | tok -- idx			| token after the jump
	tks 3 >> tkidx + 1+ ;

:lblset | idx --
	lbl + dup c@ 0? ( drop 1 swap c! ; ) 2drop ;

:lblset2 | idx --
	lbl + 2 swap c! ;

:pickd | tok -- d ; the depth that dup over pick2..pick4 copy , -1 = other token
	$ff and
	t.dup =? ( drop 0 ; ) t.over <? ( drop -1 ; ) t.pick4 <=? ( t.drop - ; )
	drop -1 ;

#cdp		| depth of the source in the stack , -1 = the source is a token that pushes it
#cnd

:csrc? | tok ndrop -- f ; the S of ( drop S ) has one cell less than the one of ( S nip )
	'cnd !
	dup pickd +? ( nip cnd + dup 'cdp ! 0? ( ; ) drop 1 ; ) drop	| dup nip does nothing
	-1 'cdp ! tp.push tk? ;

| tcur is a condition followed by ( S nip ) or ( drop S ) : the offset of the S , or 0
:csel? | -- off
	tcur @ tp.sel tk? 0? ( ; ) drop
	tcur 8 + @ $ff and t.( <>? ( drop 0 ; ) drop
	tcur 32 + @ dup $ff and t.) <>? ( 2drop 0 ; ) drop
	tkv 1? ( drop 0 ; ) drop				| the ) of a loop
	tcur 16 + @ $ff and t.drop =? ( drop tcur 24 + @ 1 csrc? 1? ( drop 24 ; ) ; ) drop
	tcur 24 + @ $ff and t.nip =? ( drop tcur 16 + @ 0 csrc? 1? ( drop 16 ; ) ; ) drop
	0 ;

:marktok | tok --
	dup tp.cond tk? 1? ( drop csel? 1? ( 2drop ; ) drop jtarget lblset ; ) drop
	dup $ff and
	t.) =? ( drop dup tkv 0? ( 2drop ; ) drop jtarget dup lblset tkidx swap 3 << lpe + ! ; )
	t.[ =? ( drop jtarget lblset ; )
	t.] =? ( drop tkv lblset2 ; )
	2drop ;

:markword | nro --
	nro>dic toklen
	( 1? 1- swap
		dup 'tcur ! @+ marktok
		swap ) 2drop ;

|--- push
:,push "add rbp,8;mov [rbp],rax" ,asm ;
:,movax ib "mov rax," ,s ;
:,iend ie opt.ins ;
:gk2 ib "call " ,s tkv ,wlab ,iend ;		| word
:gk11 | tok --  ] push address of the anonymous
	,push ,movax "l_" ,s tkv ,h ,iend ;

:gfrag | n --
	t.; - 3 << 'ftab + @
	0? ( drop "; ERROR: no fragment" ,asm ; )
	,asm ;

:gjmp | tok -- ; ) of a loop , [
	jtarget 'jt ! "jmp ~" ,asm 1 vs.dead ;

:gbase | tok n -- ; only the tokens that vs.tok does not make
	t.; =? ( 2drop "ret" ,asm 1 vs.dead ; )
	t.) =? ( drop gjmp ; )
	t.[ =? ( drop gjmp ; )
	t.] =? ( drop gk11 ; )
	swap drop gfrag ;

:gnorm | tok -- tok ; the state before the code of the token
	dup $ff and
	t.; =? ( drop vs.ret ; )
	t.) =? ( drop dup jtarget vs.exitto ; ) drop
	vs.norm ;

:gclob | tok -- tok ; the code of the token can write any register
	dup $ff and
	t.loadlib >=? ( drop sysclob vs.clob ; )		| a call to C keeps some registers
	t.call =? ( $fff vs.clob ) drop ;

#skip		| tokens already generated

:gctok | tok off -- tok ; the source is a token : it pushes the value
	tcur swap over + 'tcur !	| tok cur
	tcur @ vs.tok drop
	'tcur ! ;

:gcpick | tok off -- tok ; the source is a cell of the stack
	drop dup tp.two tk? 1? ( 1 'cdp +! ) drop	| the comparand is still on the top
	cdp vs.cpick ;

:gcsrc | tok off -- tok
	cdp -? ( drop gctok ; ) drop gcpick ;

:gencsel | tok off -- ; the condition and its block are one op
	gcsrc
	vs.matall
	$ff and vs.csel
	4 'skip ! ;

:gentoken | tok --
	skip 1? ( drop -1 'skip +! drop ; ) drop
	csel? 1? ( gencsel ; ) drop
	dup tp.cond tk? 1? ( over jtarget 'jt ! ) drop
	dup vs.tok 1? ( 2drop ; ) drop
	gnorm gclob
	dup $ff and
	t.str >? ( gbase ; )
	drop gk2 ;			| only the call of a word is made here

|---------------------------------------------------------------
| CODE
|---------------------------------------------------------------
|--- the comment that plain.r3 has over each word: | :name | stack --
:backcr | adr -- adr'	| the CR before adr
	( 1- dup c@ 13 <>? drop ) drop ;

:,rem | name --			| name = the name of the word in plain.r3
	dup backcr dup backcr 1+		| name end start
	dup c@ $7c <>? ( 3drop "; " ,s ,word ,lf ; ) drop
	59 ,c 1+					| ; instead of |
	( over <? c@+ 92 =? ( drop 47 ) ,c ) 3drop ,lf ;

:callty? | tok -- f ; a call that needs the canonical state ( not a call to a fast word , not a SYS of the tape )
	dup $ff and t.call =? ( drop tkv vs.isfast 0? ( drop 1 ; ) drop 0 ; )
	t.ex =? ( 2drop 1 ; )
	t.loadlib >=? ( drop vs.sysok 0? ( drop 1 ; ) drop 0 ; )
	2drop 0 ;

:hascall | idx -- f ; a call inside the loop that starts here
	dup 3 << lpe + @ 0? ( nip ; )
	swap ( over <=? dup 3 << tok + @ callty? 1? ( 3drop 1 ; ) drop 1+ ) 2drop 0 ;

:lblkind | idx -- k ; 2 = canonical state ( anonymous word , loop with calls ) , 1 = window
	dup lbl + c@ 2 =? ( 2drop 2 ; ) drop
	hascall 1? ( drop 2 ; ) drop 1 ;

:wstart | -- ; entry state of the word
	gff 1? ( drop gfn gfo vs.fast ; ) drop vs.nofast ;


:genword | nro --
	opt.flush dup nro>dic @ dic>name ,rem
	dup cntdef 1- =? ( "INICIO:" opt.label ) drop
	vs.norm ib dup ,wlab ":" ,s ie opt.label
	vs.reset wstart
	dup nro>dic toklen
	( 1? 1- swap
		dup 'tcur !
		tkidx lbl + c@ 1? ( tkidx dup lblkind 2dup vs.lpre
			ib over ,lab ":" ,s ie
			tkidx 3 << lpe + @ 1? ( drop bo.align ) 'opt.align !
			opt.label 0 'opt.align ! vs.lpost ) drop
		@+ gentoken
		swap ) 2drop
	vs.norm drop ;

:tk1 | tok -- ; 'word : the address of the word is taken
	dup $ff and t.adr <>? ( 2drop ; ) drop
	tkv 1 wf+ ;

:scantaken | --
	0 ( cnttok <? dup 3 << tok + @ tk1 1+ ) drop ;

:fastw? | w -- f ; a word with its inputs and outputs in registers ( sets gfn gfo )
	dup 1 wf? 1? ( 2drop 0 ; ) drop
	dup nro>dic @ $60 and 1? ( 2drop 0 ; ) drop		| recursive or with anonymous words
	dup cntdef 1- =? ( 2drop 0 ; ) drop
	dup nro>dic 8 + @
	dup $ff and 'gfn !
	48 << 56 >> gfn + 'gfo !
	gfo -? ( 2drop 0 ; ) drop
	gfn 6 >? ( 2drop 0 ; ) drop
	gfo 6 >? ( 2drop 0 ; ) drop
	drop 1 ;

:widx | w -- idx len ; index of the first token of the word , number of tokens
	nro>dic toklen swap tok - 3 >> swap ;

:clrst | nro -- ; forget the states of the labels of the word
	widx
	( 1? 1- over 3 << lstate + 0 swap ! swap 1+ swap ) 2drop ;

:winloop? | idx -- f ; head of a loop with a window state
	dup 3 << lpe + @ 0? ( nip ; ) drop
	lblkind 1 =? ( drop 1 ; ) drop 0 ;

:hasloop? | w -- f ; a loop whose head has a window state
	widx ( 1? 1- over winloop? 1? ( 3drop 1 ; ) drop swap 1+ swap ) 2drop 0 ;

:preset1 | idx -- ; the head of the loop takes the state that its closing has naturally
	dup 3 << lpe + @ 0? ( 2drop ; ) drop
	dup lblkind 1 <>? ( 2drop ; ) drop
	dup 3 << bkst + @ 0? ( 2drop ; )
	over 3 << lstate + ! drop ;

:presetheads | nro --
	widx
	( 1? 1- over preset1 swap 1+ swap ) 2drop ;

|--- a pass that is thrown away does not count in the statistics
#cvars 'nins 'nout 'irok 'irfail 'irwin 'irlab 'ircall
#csave * 256
#cd 0

:cslot | -- adr ; the saved counters of the current level
	cd 6 << 'csave + ;

:snap | -- here ; position of the output and counters before a pass
	opt.flush
	0 ( 7 <? dup 3 << 'cvars + @ @ over 3 << cslot + ! 1+ ) drop
	1 'cd +! here ;

:rewind | here -- ; the output goes back to the saved position , with its counters
	-1 'cd +!
	0 ( 7 <? dup 3 << cslot + @ over 3 << 'cvars + @ ! 1+ ) drop
	'here ! opt.clear ;

:genloops | w -- ; a word with loops is generated twice: the second time the heads have the state of the closings
	dup markword
	dup hasloop? 0? ( drop genword ; ) drop
	snap
	1 'lpass !
	over genword
	0 'lpass !
	rewind
	dup clrst dup presetheads
	genword ;

:rv.set | w -- w ; the R stack of a word is virtual if it has no anonymous words
	0 'rvirt !
	dup nro>dic @ $40 nand? ( 1 'rvirt ! ) drop ;

:gen.slow | w -- ; a normal word: again with the R stack in x86 if the virtual one does not fit
	0 'gff !
	rvirt 0? ( drop genloops ; ) drop
	snap over genloops
	rfail 0? ( drop -1 'cd +! 2drop ; ) drop
	rewind dup clrst 0 'rvirt ! genloops ;

:gen.fast | w --
	1 'gff !
	snap over genloops
	vs.fbad rfail or 1? ( drop rewind
		dup clrst
		rvirt 1? ( drop 0 'rvirt ! gen.fast ; ) drop
		rv.set gen.slow ; )
	2drop
	-1 'cd +!
	dup gfn gfo vs.wmask vs.sigset
	1 'irfw +! drop ;

:ur1 | tok -- f ; a call to an unreliable word
	dup $ff and
	t.call =? ( drop tkv 2 wf? ; )
	2drop 0 ;

:unr? | w -- f
	dup nro>dic r3nosig? 1? ( 2drop 1 ; ) drop
	dup nro>dic r3unproven? 1? ( 2drop 1 ; ) drop	| an ex of an unknown vector
	nro>dic toklen ( 1? 1- swap @+ ur1 1? ( 3drop 1 ; ) drop swap ) 2drop 0 ;

:genw2 | w --
	rv.set
	dup unr? 1? ( drop
		dup 2 wf+ gen.slow ; ) drop
	dup fastw? 1? ( drop gen.fast ; ) drop
	gen.slow ;

:gencode | --
	scantaken
	0 ( cntdef <? dup nro>dic @ 1 nand? ( over genw2 ) drop 1+ ) drop ;	| the callees are always the earlier words

|---------------------------------------------------------------
| DATA
|---------------------------------------------------------------
#strsrc		| strm offset -> the string in the source ( 0 = unknown )

:ssrc | tok -- adr			| first char of the string in the source ( after the " )
	40 >>> src + 1+ ;

:cpycadsrc | adr --			| the text as in the source, control chars as numbers
	( c@+ 1?
		34 =? ( drop c@+
			34 <>? ( 2drop ; )
			"""," ,s dup ,d "," ,s )
		$ff and 32 <? ( """," ,s ,d "," ,s 34 )
		,c ) 2drop ;

:,srcstr | adr --			| "text",0
	34 ,c cpycadsrc 34 ,c ",0" ,s ,lf ;

:,sbytes | str -- str'		| bytes, only if the source of the string is unknown
	,tab "db " ,s
	( c@+ 1? ,d "," ,s ) drop
	"0" ,s ,lf ;

:,sstr | str -- str'		| string of strm, the text of the source if is known
	dup strm - 3 << strsrc + @
	1? ( ,tab "db " ,s ,srcstr >>0 ; ) drop
	,sbytes ;

:genstrings
	strm ( strm> <?
		dup strm - "s_%h:" ,print ,lf
		,sstr )
	drop ;

|--- the source of each string of the code
:mapstr1 | tok --
	dup $ff and t.str <>? ( 2drop ; ) drop
	dup tkv 3 << strsrc + dup @ 1? ( 3drop ; ) drop
	swap ssrc swap ! ;

:mapstrw | nro --
	nro>dic toklen
	( 1? 1- swap @+ mapstr1 swap ) 2drop ;

:mapstr1w | nro --
	dup nro>dic @ 1 and? ( 2drop ; ) drop mapstrw ;

:mapstrs
	'strsrc strm> strm - 3 << zalloc
	0 ( cntdef <? dup mapstr1w 1+ ) drop ;

#dsz 8	| size of the item 8 4 1, 0 = reserve
#dop -1	| directive of the open line
#dn 0	| items in the open line

:dflush
	dn 1? ( ,lf ) drop
	0 'dn ! -1 'dop ! ;

:dline | size --
	dop =? ( dn 16 <? ( drop drop 1 'dn +! "," ,s ; ) drop )
	dflush
	dup 'dop ! 1 'dn !
	,tab
	1 =? ( "db " ,s drop ; )
	4 =? ( "dd " ,s drop ; )
	"dq " ,s drop ;

:drb | n --
	dflush ,tab "rb " ,s ,d ,lf ;

:ditemn | n --
	dsz 0? ( drop drb ; ) dline ,num ;

:ditemw | idx --
	dsz 4 =? ( dline ,wlab ; ) drop 8 dline ,wlab ;

:ditems | adr --
	dflush ,tab "db " ,s ,srcstr ;

:gdtoken | tok --
	dup $ff and
	t.lits =? ( drop 40 >>> src + str>anro nip ditemn ; )
	t.lit =? ( drop tks ditemn ; )
	t.vadr =? ( drop t.adr )
	t.adr =? ( drop tkv ditemw ; )
	t.str =? ( drop ssrc ditems ; )
	t.( =? ( 2drop 1 'dsz ! ; )
	t.) =? ( 2drop 8 'dsz ! ; )
	t.[ =? ( 2drop 4 'dsz ! ; )
	t.] =? ( 2drop 8 'dsz ! ; )
	t.* =? ( 2drop 0 'dsz ! ; )
	2drop ;

:gendata | nro --
	dup nro>dic @ dic>name ,rem
	dup ,wlab ":" ,s ,lf
	8 'dsz ! dflush
	dup nro>dic toklend
	0? ( 3drop 8 dline "0" ,s dflush ; )
	( 1? 1- swap @+ gdtoken swap ) 2drop
	drop dflush ;

:gendata1 | nro --
	dup nro>dic @ 1 and? ( drop gendata ; ) 2drop ;

:gendatas
	0 ( cntdef <? dup gendata1 1+ ) drop ;

|---------------------------------------------------------------
| FILES
|---------------------------------------------------------------
:filecode
	mark
	"; r3 simple compiler - code" ,s ,lf
	opt.reset vs.reset
	gencode
	opt.end
	"asm/code.asm" savefile ;

:filedata
	mark
	"; r3 simple compiler - data" ,s ,lf
	genstrings
	"; vars" ,s ,lf
	gendatas
	"asm/data.asm" savefile ;

:selos | -- adr
	osgen 0? ( drop 'fragwin ; ) drop 'fraglin ;

:checktab
	5 ( dup basename c@ 1? drop
		dup 3 << 'ftab + @ 0?
			( over vs.handled? 0? ( pick2 basename "no handler or fragment: %s" blog ) drop )
		drop
		1+ ) 2drop ;

:sys.abi | -- ; the registers that a call to C keeps : Windows rbx rsi rdi r13 , Linux rbx r13
	osgen 0? ( drop $7c7 'sysclob ! ; )			| r12 keeps rsp around the call
	1 =? ( drop $7f7 'sysclob ! ; )
	drop $fff 'sysclob ! ;						| not checked : all

:compiling..
	tk.init
	bo.load
	targetplain
	osgen bo.osname "target: %s" blog
	sys.abi
	osgen 4 =? ( 1 'opt.noalias ! ) drop		| Haiku: nasm , without the alias of labels
	selos 'osfrag ! buildtab
	checktab
	'lbl cnttok zalloc
	'lpe cnttok 3 << zalloc
	'lstate cnttok 3 << zalloc
	'wsigs cntdef 3 << zalloc
	'bkst cnttok 3 << zalloc
	mapstrs
	filecode
	filedata
	fileset
	cnttok cntdef "words:%d tokens:%d" blog
	nout nins "instructions: %d -> %d" blog
	irfail irok "blocks: %d in registers, %d failed" blog
	irwin irlab "label states: %d defined, %d with a window of registers" blog
	ircall irfw "fast words: %d , calls in registers: %d" blog
	irfail irok nout nins cntdef "words %d  instructions %d -> %d  blocks in registers %d (%d failed)" blog.sum ;

:
	.reset
	"mem/asm" blog.start
	"r3 compiler 4 ir" blog
	'filename r3load
	error 1? ( "ERROR: %s" blog.sum blog.end ; ) drop
	compiling..
	blog.end ;
