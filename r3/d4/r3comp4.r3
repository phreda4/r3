| r3 compiler 4 ir - plain.r3 to assembler text (fasm)
| r3comp + rax first (r3vstk3), !+ @+ over labels, SYS with r12 (no stack slot for rsp)
| PHREDA 2026
|---------------------------------------------------------------
| the base words are made by r3vstk (virtual stack + descriptors) and r3opt1 (rbp folding)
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
^r3/d4/r3ir.r3

#filename "mem/plain.r3"
#osnames "WIN" "LIN" "MAC" "RPI"

|---------------------------------------------------------------
| FRAGMENTS of the system words (names as in r3base)
|---------------------------------------------------------------
#fragwin
"LOADLIB" "cinvoke64 LoadLibraryA,rax"
"GETPROC" "cinvoke64 GetProcAddress,qword[rbp],rax;sub rbp,8"
"SYS0" "mov r12,rsp;and rsp,-16;sub RSP,$20;CALL ^;mov rsp,r12"
"SYS1" "mov r12,rsp;and rsp,-16;sub RSP,$20;mov rcx,[rbp];call ^;sub rbp,8;mov rsp,r12"
"SYS2" "mov r12,rsp;and rsp,-16;sub RSP,$20;mov rdx,[rbp];mov rcx,[rbp-1*8];call ^;sub rbp,8*2;mov rsp,r12"
"SYS3" "mov r12,rsp;and rsp,-16;sub RSP,$20;mov r8,[rbp];mov rdx,[rbp-1*8];mov rcx,[rbp-2*8];call ^;sub rbp,8*3;mov rsp,r12"
"SYS4" "mov r12,rsp;and rsp,-16;sub RSP,$20;mov r9,[rbp];mov r8,[rbp-1*8];mov rdx,[rbp-2*8];mov rcx,[rbp-3*8];call ^;sub rbp,8*4;mov rsp,r12"
"SYS5" "mov r12,rsp;and rsp,-16;sub RSP,$30;mov rcx,[rbp];mov [rsp+$20],rcx;mov r9,[rbp-1*8];mov r8,[rbp-2*8];mov rdx,[rbp-3*8];mov rcx,[rbp-4*8];call ^;sub rbp,8*5;mov rsp,r12"
"SYS6" "mov r12,rsp;and rsp,-16;sub RSP,$30;mov rdx,[rbp];mov [rsp+$28],rdx;mov rcx,[rbp-1*8];mov [rsp+$20],rcx;mov r9,[rbp-2*8];mov r8,[rbp-3*8];mov rdx,[rbp-4*8];mov rcx,[rbp-5*8];call ^;sub rbp,8*6;mov rsp,r12"
"SYS7" "mov r12,rsp;and rsp,-16;sub RSP,$40;mov rcx,[rbp];mov [rsp+$30],rcx;mov rcx,[rbp-1*8];mov [rsp+$28],rcx;mov rcx,[rbp-2*8];mov [rsp+$20],rcx;mov r9,[rbp-3*8];mov r8,[rbp-4*8];mov rdx,[rbp-5*8];mov rcx,[rbp-6*8];call ^;sub rbp,8*7;mov rsp,r12"
"SYS8" "mov r12,rsp;and rsp,-16;sub RSP,$40;mov rcx,[rbp];mov [rsp+$38],rcx;mov rcx,[rbp-1*8];mov [rsp+$30],rcx;mov rcx,[rbp-2*8];mov [rsp+$28],rcx;mov rcx,[rbp-3*8];mov [rsp+$20],rcx;mov r9,[rbp-4*8];mov r8,[rbp-5*8];mov rdx,[rbp-6*8];mov rcx,[rbp-7*8];call ^;sub rbp,8*8;mov rsp,r12"
"SYS9" "mov r12,rsp;and rsp,-16;sub RSP,$50;mov rcx,[rbp];mov [rsp+$40],rcx;mov rcx,[rbp-1*8];mov [rsp+$38],rcx;mov rcx,[rbp-2*8];mov [rsp+$30],rcx;mov rcx,[rbp-3*8];mov [rsp+$28],rcx;mov rcx,[rbp-4*8];mov [rsp+$20],rcx;mov r9,[rbp-5*8];mov r8,[rbp-6*8];mov rdx,[rbp-7*8];mov rcx,[rbp-8*8];call ^;sub rbp,8*9;mov rsp,r12"
"SYS10" "mov r12,rsp;and rsp,-16;sub RSP,$50;mov rcx,[rbp];mov [rsp+$48],rcx;mov rcx,[rbp-1*8];mov [rsp+$40],rcx;mov rcx,[rbp-2*8];mov [rsp+$38],rcx;mov rcx,[rbp-3*8];mov [rsp+$30],rcx;mov rcx,[rbp-4*8];mov [rsp+$28],rcx;mov rcx,[rbp-5*8];mov [rsp+$20],rcx;mov r9,[rbp-6*8];mov r8,[rbp-7*8];mov rdx,[rbp-8*8];mov rcx,[rbp-9*8];call ^;sub rbp,8*10;mov rsp,r12"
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

#bn
:setfrag | i --
	dup basename 'bn !
	bn osfrag findfrag
	swap 3 << 'ftab + ! ;

:buildtab
	0 ( dup basename c@ 1? drop dup setfrag 1+ ) 2drop ;

|---------------------------------------------------------------
| OUTPUT
|---------------------------------------------------------------
#tcur	| address of the current token
#lbl	| 1 byte for each token, 1 if it is a jump target , 2 = start of an anonymous word
#lpe	| for each token: index of the ) that jumps back to it ( loop head )
#lk2
#hc
#wst * 65536	| 0 white 1 gray 2 black ( call graph )
#wrc * 65536	| 1 = recursive
#wtk * 65536	| 1 = its address is taken
#wor * 524288	| order of generation ( callees first )
#won 0
#dstk * 524288
#dsp 0
#dfsx 0
#hsv3 0
#hl 0
#wur * 65536	| 1 = unreliable stack effect ( ex , or it calls such a word )
#gu 0
#gff 0 #gfn 0 #gfo 0 #gmv 0 #hsv 0 #mc 0 #mcd 0

:,lf 10 ,c ;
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

:,ins ,asm ;

:,num | n -- ; decimal if it is an int32, else hex
	dup 32 << 32 >> <>? ( "$" ,s ,h ; ) ,d ;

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

:marktok | tok --
	dup $ff and
	9 =? ( drop dup tkv 0? ( 2drop ; ) drop jtarget dup lblset tkidx swap 3 << lpe + ! ; )
	10 =? ( drop jtarget lblset ; )
	11 =? ( drop tkv lblset2 ; )
	13 25 in? ( drop jtarget lblset ; )
	2drop ;

:markword | nro --
	nro>dic toklen
	( 1? 1- swap
		dup 'tcur ! @+ marktok
		swap ) 2drop ;

|--- push
:,push "add rbp,8;mov [rbp],rax" ,ins ;
:,movax ib "mov rax," ,s ;
:,iend ie opt.ins ;
:gk2 ib "call " ,s tkv ,wlab ,iend ;		| word
:gk11 | tok --  ] push address of the anonymous
	,push ,movax "l_" ,s tkv ,h ,iend ;

:gfrag | n --
	7 - 3 << 'ftab + @
	0? ( drop "; ERROR: no fragment" ,ins ; )
	,ins ;

:gbase | tok n --
	7 =? ( 2drop "ret" ,ins 1 vs.dead ; )
	8 =? ( 2drop ; )
	9 =? ( drop dup tkv 0? ( 2drop ; ) drop jtarget 'jt ! "jmp ~" ,ins 1 vs.dead ; )
	10 =? ( drop jtarget 'jt ! "jmp ~" ,ins 1 vs.dead ; )
	11 =? ( drop gk11 ; )
	swap drop gfrag ;

:gnorm | tok -- tok ; the state before the code of the token
	dup $ff and
	7 =? ( drop vs.ret ; )
	9 =? ( drop dup jtarget vs.exitto ; ) drop
	vs.norm ;

:gclob | tok -- tok ; the code of the token can write any register
	dup $ff and dup 2 =? ( $fff vs.clob ) drop 11 >? ( $fff vs.clob ) drop ;

:gentoken | tok --
	dup $ff and 13 25 in? ( over jtarget 'jt ! ) drop
	dup vs.tok 1? ( 2drop ; ) drop
	gnorm gclob
	dup $ff and
	6 >? ( gbase ; )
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
	dup $ff and 2 =? ( drop tkv vs.isfast 0? ( drop 1 ; ) drop 0 ; )
	12 =? ( 2drop 1 ; )
	127 >? ( drop vs.sysok 0? ( drop 1 ; ) drop 0 ; )
	2drop 0 ;

:hascall | idx -- f ; a call inside the loop that starts here
	dup 3 << lpe + @ 0? ( nip ; )
	0 'hc !
	swap ( over <=? dup 3 << tok + @ callty? 1? ( 1 'hc ! ) drop 1+ ) 2drop
	hc ;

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
	dup markword
	dup nro>dic toklen
	( 1? 1- swap
		dup 'tcur !
		tkidx lbl + c@ 1? ( tkidx lblkind 'lk2 ! tkidx lk2 vs.lpre
			ib tkidx ,lab ":" ,s ie opt.label tkidx lk2 vs.lpost ) drop
		@+ gentoken
		swap ) 2drop
	vs.norm drop ;

:tk1 | tok -- ; 'word : the address of the word is taken
	dup $ff and 3 <>? ( 2drop ; ) drop
	tkv 'wtk + 1 swap c! ;

:scantaken | --
	0 ( cnttok <? dup 3 << tok + @ tk1 1+ ) drop ;

:markcyc | c -- ; every word of the stack from c to the top is recursive
	'mc ! 0 'mcd !
	dsp ( 1? 1- mcd 0? ( over 3 << 'dstk + @ dup 'wrc + 1 swap c! mc =? ( 1 'mcd ! ) drop ) drop ) drop ;

:dfsc | c --
	dup 'wst + c@
	1 =? ( drop markcyc ; )
	2 =? ( 2drop ; )
	drop dfsx ex ;

:callee | tok --
	dup $ff and 2 <>? ( 2drop ; ) drop
	tkv dfsc ;

:dfs | w --
	dup 'wst + 1 swap c!
	dup dsp 3 << 'dstk + ! 1 'dsp +!
	dup nro>dic toklen ( 1? 1- swap @+ callee swap ) 2drop
	-1 'dsp +!
	dup 'wst + 2 swap c!
	won 3 << 'wor + ! 1 'won +! ;

:dfs0 | w --
	dup nro>dic @ 1 and? ( 2drop ; ) drop
	dup 'wst + c@ 0? ( drop dfs ; ) 2drop ;

:hasanon? | w -- f
	0 'hc !
	nro>dic toklen ( 1? 1- swap @+ $ff and 10 =? ( 1 'hc ! ) drop swap ) 2drop
	hc ;

:fastw? | w -- f ; a word with its inputs and outputs in registers ( sets gfn gfo gfl )
	dup 'wtk + c@ 1? ( 2drop 0 ; ) drop
	dup 'wrc + c@ 1? ( 2drop 0 ; ) drop
	dup cntdef 1- =? ( 2drop 0 ; ) drop
	dup hasanon? 1? ( 2drop 0 ; ) drop
	dup nro>dic 8 + @ 'gmv !
	gmv $ff and 'gfn !
	gmv 48 << 56 >> gfn + 'gfo !
	gfo -? ( 2drop 0 ; ) drop
	gfn 6 >? ( 2drop 0 ; ) drop
	gfo 6 >? ( 2drop 0 ; ) drop
	drop 1 ;

:clrst | nro -- ; forget the states of the labels of the word
	nro>dic toklen swap tok - 3 >> swap
	( 1? 1- over 3 << lstate + 0 swap ! swap 1+ swap ) 2drop ;

:hasloop1 | idx --
	dup 3 << lpe + @ 0? ( 2drop ; ) drop
	lblkind 1 =? ( 1 'hl ! ) drop ;

:hasloop? | w -- f ; a loop whose head has a window state
	0 'hl !
	nro>dic toklen swap tok - 3 >> swap
	( 1? 1- over hasloop1 swap 1+ swap ) 2drop hl ;

:preset1 | idx -- ; the head of the loop takes the state that its closing has naturally
	dup 3 << lpe + @ 0? ( 2drop ; ) drop
	dup lblkind 1 <>? ( 2drop ; ) drop
	dup 3 << bkst + @ 0? ( 2drop ; )
	over 3 << lstate + ! drop ;

:presetheads | nro --
	nro>dic toklen swap tok - 3 >> swap
	( 1? 1- over preset1 swap 1+ swap ) 2drop ;

:genloops | w -- ; a word with loops is generated twice: the second time the heads have the state of the closings
	dup markword
	dup hasloop? 0? ( drop genword ; ) drop
	opt.flush here 'hsv3 !
	1 'lpass !
	dup genword
	0 'lpass !
	hsv3 'here ! opt.reset
	dup clrst dup presetheads
	genword ;

:gen.fast | w --
	1 'gff !
	opt.flush here 'hsv !
	dup genloops
	vs.fbad 1? ( drop
		hsv 'here ! opt.reset
		dup clrst
		0 'gff ! genloops ; ) drop
	dup gfn gfo vs.wmask vs.sigset
	1 'irfw +! drop ;

:ur1 | tok -- ; an ex or a call to an unreliable word
	dup $ff and
	12 =? ( 2drop 1 'hc ! ; )
	2 =? ( drop tkv 'wur + c@ 1? ( 1 'hc ! ) drop ; )
	2drop ;

:unr? | w -- f
	0 'hc ! nro>dic toklen ( 1? 1- swap @+ ur1 swap ) 2drop hc ;

:genw2 | w --
	dup unr? 'gu !
	gu over 'wur + c!
	gu 1? ( drop 0 'gff ! genloops ; ) drop
	dup fastw? 1? ( drop gen.fast ; ) drop
	0 'gff ! genloops ;

:gencode | --
	'dfs 'dfsx ! scantaken
	0 'won ! 0 ( cntdef <? dup dfs0 1+ ) drop
	0 ( won <? dup 3 << 'wor + @ genw2 1+ ) drop ;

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
	dup $ff and 6 <>? ( 2drop ; ) drop
	dup tkv 3 << strsrc + dup @ 1? ( 3drop ; ) drop
	swap ssrc swap ! ;

:mapstrw | nro --
	nro>dic toklen
	( 1? 1- swap @+ mapstr1 swap ) 2drop ;

:mapstr1w | nro --
	dup nro>dic @ 1 and? ( 2drop ; ) drop mapstrw ;

:mapstrs
	here dup 'strsrc ! strm> strm - 3 << + 'here !
	strsrc 0 strm> strm - fill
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
	0 =? ( drop 40 >>> src + str>anro nip ditemn ; )
	1 =? ( drop tks ditemn ; )
	3 =? ( drop tkv ditemw ; )
	5 =? ( drop tkv ditemw ; )
	6 =? ( drop ssrc ditems ; )
	8 =? ( 2drop 1 'dsz ! ; )
	9 =? ( 2drop 8 'dsz ! ; )
	10 =? ( 2drop 4 'dsz ! ; )
	11 =? ( 2drop 8 'dsz ! ; )
	51 =? ( 2drop 0 'dsz ! ; )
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
:savefile | "file" --
	savemem empty ;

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

:fileset
	mark
	"; r3 simple compiler - settings" ,s ,lf
	switchmem 20 << "MEMSIZE equ 0x%h" ,print ,lf
	"VEROPT equ 1" ,s ,lf
	"asm/set.asm" savefile ;

|---------------------------------------------------------------
| the target is in the header of plain.r3 ( | target LIN )
:targetplain
	src "| target " findstr 0? ( drop ; )
	9 + 0
	( 4 <?
		over over 2 << 'osnames + =pre
		1? ( pick2 'osgen ! ) 2drop
		1+ ) 2drop ;

:selos | -- adr
	osgen 0? ( drop 'fragwin ; ) drop 'fraglin ;

:checktab
	5 ( dup basename c@ 1? drop
		dup 3 << 'ftab + @ 0?
			( over vs.handled? 0? ( pick2 basename "no handler or fragment: %s" .println ) drop )
		drop
		1+ ) 2drop ;

:compiling..
	targetplain
	selos 'osfrag ! buildtab
	checktab
	here dup 'lbl ! cnttok + 'here !
	lbl 0 cnttok cfill
	here dup 'lpe ! cnttok 3 << + 'here ! lpe 0 cnttok 3 << cfill
	here dup 'lstate ! cnttok 3 << + 'here ! lstate 0 cnttok 3 << cfill
	here dup 'wsigs ! cntdef 3 << + 'here ! wsigs 0 cntdef 3 << cfill
	here dup 'bkst ! cnttok 3 << + 'here ! bkst 0 cnttok 3 << cfill
	mapstrs
	filecode
	filedata
	fileset
	cnttok cntdef "words:%d tokens:%d" .println
	nout nins "instructions: %d -> %d" .println
	irfail irok "blocks: %d in registers, %d trivial" .println
	irwin irlab "label states: %d defined, %d with a window of registers" .println
	ircall irfw "fast words: %d , calls in registers: %d" .println ;

:
	.reset
	"r3 compiler 4 ir" .println
	'osnames osgen $3 and 2 << + "target: %s" .println
	'filename r3load
	error 1? ( .println drop ; ) drop
	compiling..
	
|WIN|	"asm\compile.bat" sys "r3fasm.exe" sys	
|LIN|	"./asm/compilelin.sh" sys "./r3forth" sys
	;
