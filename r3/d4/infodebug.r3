| make map debug
| PHREDA 2026

|^r3/lib/console.r3
|^r3/lib/trace.r3
 
| the names have room (* 48) to get the session token (see sessnames)
#vshare 0 0 4096 "/debug.mem" * 48	| vm state
#bshare 0 0 1024 "/bp.mem" * 48		| breakpoint (256 ints)
#dshare 0 0 0 "/data.mem" * 48 		| memdata
#cshare 0 0 0 "/code.mem" * 48 		| codedata
#hshare 0 0 1032 "/hist.mem" * 48		| history: count (qword) + ring of 256 ip (d)

|--- PROTOCOL: every word has one writer (see r3d.cpp)
| vmINFO  (only here) : cmd(8) | seq(16)<<8 | arg(24)<<24 | debugger beat(16)<<48
| vmSTATE (only vm)   : mode(8) | error(24)<<8 | vm beat(16)<<32 | ack seq(16)<<48
#cmdseq 0
#cmdbits 0

:putcmd | --
	msec $ffff and 1 or 48 << cmdbits or vshare 8 + ! ;

::*>beat putcmd ;				| I am alive (the vm leaves if this stops)

:cmd! | cmd --
	1 'cmdseq +! cmdseq $ffff and 8 << or 'cmdbits ! putcmd ;

::*>end		$fe cmd! ;
::*>stop	$0 cmd! ;			| also clears the error
::*>play	$1 cmd! ;
::*>step	$2 cmd! ;
::*>stepo	$3 cmd! ; | 4 is the loop
::*>stepu	$5 cmd! ;
::*>restart	$6 cmd! ;		| data memory and vm as at the start
::*>steps	| n -- ; run n steps (1 .. 16777215) and stop
	$ffffff and 24 << $7 or cmd! ;

::vmSTATE	vshare @ $ffffffff and ;	| mode | error<<8
::vmACK		vshare @ 48 >>> ;
::vmBEAT	vshare @ 32 >> $ffff and ;

::*>ack? | -- f ; the vm read the last command
	vmACK cmdseq $ffff and =? ( drop 1 ; ) drop 0 ;

::*>wait | n -- ok ; wait for the ack, n*5 ms
	( 1? 1- *>ack? 1? ( 2drop 1 ; ) drop *>beat 5 ms ) drop 0 ;

#lastvb -1
#lastvt 0
::histcnt | -- n ; steps recorded in the history
	hshare @ ;

::histip | k -- ip ; k=0: the last instruction executed (valid k < histcnt, k < 256)
	hshare dup @ rot - 1- 255 and 2 << swap 8 + + d@ ;

::vmalive? | -- f ; 0 if the vm beat did not change for 2 sec
	vmBEAT lastvb <>? ( 'lastvb ! msec 'lastvt ! 1 ; ) drop
	msec lastvt - 2000 <? ( drop 1 ; ) drop 0 ;

::vmINFO	vshare 1 3 << + @ ;
::vmIP		vshare 2 3 << + @ ;
::vmTOS		vshare 3 3 << + @ ;
::vmNOS		vshare 4 3 << + @ ;
::vmRTOS	vshare 5 3 << + @ ;
::vmREGA	vshare 6 3 << + @ ;
::vmREGB	vshare 7 3 << + @ ;
::vmDS		vshare 8 3 << + ;
::vmRS		vshare 512 3 << + ;


#tokenstr
";" "LIT1" "ADR" "CALL" "VAR"
"EX" 
"0?" "1?" "+?" "-?"
"<?" ">?" "=?" ">=?" "<=?" "<>?" "AND?" "NAND?" "IN?"
"DUP" "DROP" "OVER" "PICK2" "PICK3" "PICK4" "SWAP" "NIP" 
"ROT" "-ROT" "2DUP" "2DROP" "3DROP" "4DROP" "2OVER" "2SWAP" 
">R" "R>" "R@" 
"AND" "OR" "XOR" "NAND" 
"+" "-" "*" "/" 
"<<" ">>" ">>>" 
"MOD" "/MOD" "*/" "*>>" "<</" 
"NOT" "NEG" "ABS" "SQRT" "CLZ" 
"CTZ" "MIN" "MAX" "I2FP" "F2FP" "FP2I" "FP2F"
"@" "C@" "W@" "D@" 
"@+" "C@+" "W@+" "D@+" 
"!" "C!" "W!" "D!" 
"!+" "C!+" "W!+" "D!+" 
"+!" "C+!" "W+!" "D+!" 
">A" "A>" "A+" 
"A@" "A!" "A@+" "A!+" 
"CA@" "CA!" "CA@+" "CA!+" 
"DA@" "DA!" "DA@+" "DA!+" 
">B" "B>" "B+" 
"B@" "B!" "B@+" "B!+" 
"CB@" "CB!" "CB@+" "CB!+" 
"DB@" "DB!" "DB@+" "DB!+" 
"AB[" "]BA" 
"MOVE" "MOVE>" "FILL" 
"CMOVE" "CMOVE>" "CFILL" 
"DMOVE" "DMOVE>" "DFILL" 
"MEM" 
"LOADLIB" "GETPROC" 
"SYS0" "SYS1" "SYS2" "SYS3" "SYS4" "SYS5" 
"SYS6" "SYS7" "SYS8" "SYS9" "SYS10"
"JMP" "JMPR" "LIT2" "LIT3" "LITF" 
"AND_L" "OR_L" "XOR_L" "NAND_L" 
"+_L" "-_L" "*_L" "/_L" "<<_L" ">>_L" ">>>_L" 
"MOD_L" "/MOD_L" "* /_L" 
"*>>_L" "<</_L" "*>>16_L" "<<16/_L" "*>>16" "<<16/" 
"MIN_L" "MAX_L"
"<?_L" ">?_L" "=?_L" ">=?_L" "<=?_L" "<>?_L" "AN?_L" "NA?_L" 
"<<>>_" ">>AND_" 
"+@_" "+C@_" "+W@_" "+D@_" 
"+!_" "+!C_" "+!W_" "+!D_" 
"1<<+@" "2<<+@" "3<<+@" 
"1<<+@C" "2<<+@C" "3<<+@C" 
"1<<+@W" "2<<+@W" "3<<+@W" 
"1<<+@D" "2<<+@D" "3<<+@D" 
"1<<+!" "2<<+!" "3<<+!" 
"1<<+!C" "2<<+!C" "3<<+!C" 
"1<<+!W" "2<<+!W" "3<<+!W" 
"1<<+!D" "2<<+!D" "3<<+!D" 
"AA1" "BA1" 
"av@" "avC@" "avW@" "avD@" 
"av@+" "avC@+" "avW@+" "avD@+" 
"av!" "avC!" "avW!" "avD!" 
"av!+" "avC!+" "avW!+" "avD!+" 
"av+!" "avC+!" "avW+!" "avD+!" 
"v@" "vC@" "vW@" "vD@" 
"v@+" "vC@+" "vW@+" "vD@+" 
"v!" "vC!" "vW!" "vD!" 
"v!+" "vC!+" "vW!+" "vD!+" 
"v+!" "vC+!" "vW+!" "vD+!" 
"DROP_L" "DROP_V" "+_V" "0!"

#tokenstra * 512

#tokencnt (
0 0 0 0 0
0
0 0 0 0 |"0?" "1?" "+?" "-?"
0 0 0 0 0 0 0 0 0 |"<?" ">?" "=?" ">=?" "<=?" "<>?" "AND?" "NAND?" "IN?"
0 0 0 0 0 0 0 0
0 0 0 0 0 0 0 0
0 0 0
0 0 0 0
0 0 0 0
0 0 0
0 0 0 0 0
0 0 0 0 0
0 0 0 0 0 0 0 |"CTZ" "MIN" "MAX" "I2FP" "F2FP" "FP2I" "FP2F"
0 0 0 0
0 0 0 0
0 0 0 0
0 0 0 0
0 0 0 0
0 0 0
0 0 0 0
0 0 0 0
0 0 0 0
0 0 0
0 0 0 0
0 0 0 0
0 0 0 0
0 0 
0 0 0
0 0 0
0 0 0
0
0 0 
1 1 1 1 1 1 |"SYS0" "SYS1" "SYS2" "SYS3" "SYS4" "SYS5" 
1 1 1 1 1 |"SYS6" "SYS7" "SYS8" "SYS9" "SYS10"
1 -1 -1 -1 1 |"JMP" "JMPR" "LIT2" "LIT3" "LITF" 
1 1 1 1 |"AND_L" "OR_L" "XOR_L" "NAND_L" 
1 1 1 1 |"+_L" "-_L" "*_L" "/_L" 
1 1 1 |"<<_L" ">>_L" ">>>_L" 
1 1 1 |"MOD_L" "/MOD_L" "*/_L" 
1 1 |"*>>_L" "<</_L" 
2 2 |"*>>16_L" "<<16/_L" 
1 1 |"*>>16" "<<16/" 
1 1 |"MIN_L" "MAX_L"
1 1 1 1 1 1 1 1 |"<?_L" ">?_L" "=?_L" ">=?_L" "<=?_L" "<>?_L" "AN?_L" "NA?_L" 
3 3 |"<<>>_" ">>AND_" 
2 2 2 2 |"+@_" "+C@_" "+W@_" "+D@_" 
2 2 2 2 |"+!_" "+!C_" "+!W_" "+!D_" 
3 3 3 |"1<<+@" "2<<+@" "3<<+@" 
3 3 3 |"1<<+@C" "2<<+@C" "3<<+@C" 
3 3 3 |"1<<+@W" "2<<+@W" "3<<+@W" 
3 3 3 |"1<<+@D" "2<<+@D" "3<<+@D" 
3 3 3 |"1<<+!" "2<<+!" "3<<+!" 
3 3 3 |"1<<+!C" "2<<+!C" "3<<+!C" 
3 3 3 |"1<<+!W" "2<<+!W" "3<<+!W" 
3 3 3 |"1<<+!D" "2<<+!D" "3<<+!D" 
1 1 |"AA1" "BA1" 
1 1 1 1 |"av@" "avC@" "avW@" "avD@" 
1 1 1 1 |"av@+" "avC@+" "avW@+" "avD@+" 
1 1 1 1 |"av!" "avC!" "avW!" "avD!" 
1 1 1 1 |"av!+" "avC!+" "avW!+" "avD!+" 
1 1 1 1 |"av+!" "avC+!" "avW+!" "avD+!" 
1 1 1 1 |"av@" "avC@" "avW@" "avD@" 
1 1 1 1 |"av@+" "avC@+" "avW@+" "avD@+" 
1 1 1 1 |"av!" "avC!" "avW!" "avD!" 
1 1 1 1 |"av!+" "avC!+" "avW!+" "avD!+" 
1 1 1 1 |"av+!" "avC+!" "avW+!" "avD+!" 
1 1 1 2 |"DROP_L" "DROP_V" "+_V" "0!"

| make tokenstra for fast resolve names
::buildtokenstr
	'tokenstra
	'tokenstr ( 'tokenstra <?
		dup 'tokenstr - rot w!+ swap >>0 ) 2drop ;
		
::.tokenslow | value -- str
	'tokenstr swap $ff and n>>0 ;

::.token | value -- str
	$ff and 2* 'tokenstra + w@ 'tokenstr + ;
		
::token>cnt | value -- cnt
	$ff and 'tokencnt + c@ ;
	
##cntdicc ##localdicc
#boot
#memc ##memd
##memdsize #memcsize
#memcode ##memdata
##mdatastack ##mretstack
##cntinc ##strinc | includes in order
##realdicc

##codeinc
##codedicc #codedicc>
##codesrc ##codesrc>

	
|----
|DICC
|v=(inc<<56)|(pos<<40)|(dicc[i].mem<<8)|dicc[i].info;

::ndicc@ | n -- entry
	3 << realdicc + @ ;

|---- view dicc
::dicc>name | nd -- str
	40 >> $ffff and realdicc cntdicc 3 << + + ; | name word

|---- token -> definition that contains it
| ftoken=(inc<<48)|(cnt<<40)|(pos<<24)|(xc<<12)|yc
::ftkey | ftoken -- key ; (inc<<16)|pos
	dup 48 >> $ff and 16 << swap 24 >> $ffff and or ;

#tkw
::tok>dicc | ftoken -- n ; dicc index of the definition that has the token (-1 if none)
	ftkey 'tkw !
	-1 0 ( codedicc> codedicc - 3 >> <?
		dup 3 << codedicc + @ ftkey tkw >? ( 2drop ; ) drop
		nip dup 1+ ) drop ;


#xc #yc #state 0 #tokenc
#srcini

:xycur+ | car -- car
	13 =? ( 1 'yc +! 0 'xc ! ; )
	9 =? ( 2 'xc +! ; ) 
	1 'xc +! ;
	
::>>crx | adr -- adr'
	( c@+ 1? 
		13 =? ( drop 1- ; ) 
		xycur+
		drop ) drop 1- ;

::>>spx | adr -- adr'	; next space
	( c@+ $ff and 32 >? xycur+
		drop ) drop 1- ;

:>>str | src -- 'src 
	c@+ xycur+ drop
	( c@+ 1? xycur+
		34 =? ( drop c@+ xycur+
			34 <>? ( drop ; ) 
			) drop 
		) drop ;	

| ftoken=(inc<<48)|(cnt<<40)|(pos<<24)|(xc<<12)|yc
| ii cc pppp xxx yyy
:curposxy | str -- str v
	yc $fff and 
	xc $fff and 12 << or 
	over srcini - $ffff and 24 << or  | str
	over ( c@+ $ff and 32 >? drop ) drop pick2 - 1-
	40 << or
	pick2 $ff and 48 << or | src
	;

:addCharCnt | src ftoken -- src nftoken
	$ff0000000000 nand | remove cnt
	over srcini -
	over 24 >> $ffff and | src ftoken newpos getpos
	- $ff and 40 << or ;
	
:ctoken! | src -- src
	tokenc 1? ( 1- 'tokenc ! 
		>>spx 
		codesrc> 8 - @
		addCharCnt
		codesrc> 8 - !
		; ) drop
	
	curposxy
	da@+ dup token>cnt -? ( 
		3drop | jmpr is )
		codesrc> 8 - @ | TODO: calc ) position
		
		codesrc> !+ 'codesrc> ! ; ) 
	'tokenc !
	drop
	
	codesrc> !+ 'codesrc> !
	dup	w@ 
	$2100 <? ( $ff and
		$5b =? ( 0 'tokenc ! ) | [ JMP (1)->(0)
 		|$5d =? ( ; ) |]
		) drop
	>>spx 
	;

:,token
	state 0? ( drop >>spx ; ) drop
	dup	w@ 
	$2100 <? ( $ff and
		$28 =? ( drop >>spx ; ) | (
		$29 =? ( drop >>spx ; ) | )
		) drop
|	dup "%w=" .print
	ctoken! |"[tok]" .write
	;

:,str 
	state 0? ( drop >>str ; ) drop
|	"<STR>" .print
	
	|||||ctoken! |"[str]" .write
	tokenc 1? ( 1- 'tokenc ! >>str ; ) drop
	curposxy
		
	da@+ token>cnt -? ( drop 0 ) 'tokenc ! | fused token ("str" d@ -> avD@) eats next words
	
	codesrc> !+ 'codesrc> !

	>>str 1-
	codesrc> 8 - @
	addCharCnt
	codesrc> 8 - !
	1+
	;
	
|--- build show in code
:defvar | str --
|.cr dup "%w " .print
	b@+ | dicc entry
	drop
	curposxy
	codedicc> !+ 'codedicc> !
	0 'state ! 
	;
	
:defwor | str --
|.cr dup "%w " .print
	b@+ | dicc entry
	$8 and? ( drop 
			|da@+ drop |"boot chain...." .println 
			4 a+
			curposxy codesrc> !+ 'codesrc> ! 
			dup ) 
	drop
	curposxy
	codedicc> !+ 'codedicc> !
	1 'state ! 
	;
	
:coment
	drop
|WIN|	"|WIN|" =pre 1? ( drop 5 + ; ) drop | Compila para WINDOWS
|LIN|	"|LIN|" =pre 1? ( drop 5 + ; ) drop | Compila para LINUX
|MAC|	"|MAC|" =pre 1? ( drop 5 + ; ) drop | Compila para MAC
|HAI|	"|HAI|" =pre 1? ( drop 5 + ; ) drop | Compila para HAIKU
	>>crx ;
	
:wrd2token | str -- str'
	( dup c@ $ff and 33 <? xycur+
		0? ( nip ; ) drop 1+ )	| trim0
	$5e =? ( drop >>crx ; )		| $5e ^  Include
	$7c =? ( coment ; )		| $7c |	 Comentario
	$3A =? ( drop defwor >>spx ; )	| $3a :  Definicion
	$23 =? ( drop defvar >>spx ; )	| $23 #  Variable
	$22 =? ( drop ,str ; )		| $22 "	 Cadena
	|$27 =? ( drop ,token ; )	| $27 ' Direccion
	drop
	,token ;

::inc2src
	codeinc swap 3 << + @ ;

:translatecode | n -- n ; B=dicc
	0 'state ! 0 'xc ! 0 'yc ! | reset src
	0 'tokenc !
	dup inc2src | src
	dup 'srcini !
	( wrd2token 1? ) drop
	;

|------------------------------------
#r3path * 512

:realfilename | str -- str
	dup c@ $2e <>? ( drop ; ) drop | "."
	2 + 'r3path "%s/%s" sprint ;

::makemapdebug | 'filename --
| make memory map
	here 
	dup 'codeinc ! 
	cntinc 1+ 3 << +
	dup 'codedicc ! dup 'codedicc> !
	cntdicc 3 << +
	dup 'codesrc ! dup 'codesrc> !
	memc 3 << +
	'here !

	dup 'r3path strpath
| load src includes
	codeinc >a
	strinc 
	0 ( cntinc <? swap
		here dup a!+ 
		over realfilename load 0 swap c! here only13 'here !
		>>0 swap 1+ ) 2drop
	here dup a!+
	swap load 0 swap c! here only13 'here !
	
| every include+main
	realdicc >b | dicc
	cshare 4 + >a | tokencode
	0 ( cntinc <=? 
		translatecode
		1+ ) drop
|	waitkey
	;

|---- aux info 
##dstackoff
##rstackoff
##dataoff
##dataini

::memtokn
	2 << cshare + d@ ;
::memtok
	memtokn .token ;

|LIN|:sysnew
|LIN|	here mark "x-terminal-emulator -e bash -c '" ,s swap ,s "' &" ,s ,eol empty
|LIN|	libc-system drop
|LIN| ;

|HAI|:sysnew
|HAI|	here mark "x-terminal-emulator -e bash -c '" ,s swap ,s "' &" ,s ,eol empty
|HAI|	libc-system drop
|HAI| ;
	
|------------------------------------
##dbgfail 0		| 0 ok | 1 compile error (error.log) | 2 r3d did not start (timeout or Esc)
#sess * 32

| names of the shared objects with the session token: nothing of an old r3d can touch them
:sessnames
	msec $ffffff and "%h" sprint 'sess strcpy
	'sess "/debug.%s.mem" sprint 'vshare 24 + strcpy
	'sess "/bp.%s.mem" sprint 'bshare 24 + strcpy
	'sess "/data.%s.mem" sprint 'dshare 24 + strcpy
	'sess "/code.%s.mem" sprint 'cshare 24 + strcpy
	'sess "/hist.%s.mem" sprint 'hshare 24 + strcpy ;

:waitinfo | -- ok ; r3d writes r3dicc.mem when ready (about 15 sec)
	75 ( 1? 1-
		"mem/r3dicc.mem" filexist 1? ( 2drop 1 ; ) drop
		"error.log" filexist 1? ( 2drop 0 ; ) drop
		inkey [esc] =? ( 2drop 0 ; ) drop
		200 ms ) drop 0 ;

::run&loadinfo | "" --
	0 'dbgfail !
	| ini loockup 
	buildtokenstr
	sessnames
	
	| delete info files
	"mem/r3code.mem" delete
	"mem/r3dicc.mem" delete 
	"error.log" delete
	
	| start debug (the token is argv[2])
	'sess swap		| %s takes the top first: file, then token
|WIN|	"cmd /c r3d ""%s"" %s" sprint
|LIN|	"./r3lind ""%s"" %s" sprint
|MAC|	"./r3macd ""%s"" %s" sprint
|HAI|	"./r3haid ""%s"" %s" sprint
	sysnew 

	| wait info files
	waitinfo 0? ( drop
		"error.log" filexist 1? ( drop 1 'dbgfail ! ; ) drop
		2 'dbgfail ! ; ) drop
	
	here dup "mem/r3code.mem" load 'here !
	w@+ 'cntdicc ! w@+ 'localdicc ! 
	d@+ 'boot !
	d@+ 'memc ! d@+ 'memd !
	d@+ 'memdsize ! d@+ 'memcsize !
	@+ 'memcode ! @+ 'memdata !
	@+ dup 'mdatastack ! 504 3 << + 'mretstack !
	w@+ 'cntinc ! 
	'strinc !
|	cntinc n>>0 'here !
	here dup "mem/r3dicc.mem" load 'here !
	'realdicc !
	|100 ms
	
|---- conect shared memory
	memdsize 'dshare 16 + !		| data mem size
	memcsize 'cshare 16 + !		| code mem size
	
	'vshare inisharev
	'bshare inisharev
	'dshare inisharev
	'cshare inisharev
	'hshare inisharev

	vmDS mdatastack - 8 + 'dstackoff !
	vmRS mretstack - 8 + 'rstackoff !
	dshare memdata - 'dataoff !
	dshare 'dataini !
	;

|------------------------------------
::debugend
|----- end all	
	bshare 0 over d! drop	| no breakpoint stays in the vm (clearbp is defined below)
	*>end 40 *>wait drop

	'hshare endsharev
	'cshare endsharev
	'dshare endsharev
	'bshare endsharev
	'vshare endsharev
	| the names are free (r3d does not remove them, we may be the last one)
	'hshare unlinkshare
	'cshare unlinkshare
	'dshare unlinkshare
	'bshare unlinkshare
	'vshare unlinkshare
	;
	
|------------------------------------
::stoponerror | -- code
	vmState 8 >>
	*>stop 20 *>wait drop	| clears the error in the vm (the vm already moved ip)
	;

|---- BREAKPOINT
#bplist>

::clearbp
	bshare 0 over d! 'bplist> ! ;
	
::addbp | bp --
	bplist> bshare - 2 >> 250 >? ( 2drop ; ) drop	| bp.mem has 256 ints
	bplist> d!+ 0 over d! 'bplist> ! ;
	
::bplist | -- bs
	bshare ;
	
::inbp? | bp -- bp exist?
	bplist ( d@+ 1? 
		pick2 =? ( drop ; ) 
		drop ) nip ;
		
::delbp | adr --
	( dup d@ 1? over 4 - d! 4 + ) swap 4 - d! 
	-4 'bplist> +! ;
	
::ftoken>token
	codesrc - 3 >> 1+ ;
	
::token>ftoken
	1- 3 << codesrc + ;
	
::finddicc | ninc -- lastword
	codedicc> ( 8 - dup @ 48 >> $ff and 
		pick2 >? drop ) drop nip 
	codedicc - 3 >> ;
	