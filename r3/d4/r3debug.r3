| DEBUGER
| PHREDA 2026

^r3/util/tui.r3
^r3/util/tuiedit.r3

^r3/lib/memshare.r3
^./infodebug.r3


#topline * 512
#statusline * 512

#errorst 0

:ackw | -- ; wait for the vm to read the last command (200 ms max)
	40 *>wait drop ;

|--- for show in code
#codenow -1

#helppage 0

:hl | "text" "key" -- ; one line: the key in color and its text
	fPr .write fTx fx 10 + .col .write fcr ;

:help0
	"run until it stops (any key stops it)" "R" hl
	"step" "S" hl
	"step over (next)" "N" hl
	"step out" "O" hl
	"run to the cursor" "C" hl
	"run N steps" "U" hl
	"restart the program (data memory too)" "X" hl
	"quit" "Q" hl ;

:help1
	"add / remove a breakpoint at the cursor" "B" hl
	"enable / disable it" "D" hl
	"go to the next breakpoint" "." hl
	"go to the definition of the word" "F" hl
	"back (where F was pressed)" "< BS" hl
	"walk the return stack (call sites)" "T" hl
	"execution history (last 256 steps)" "H" hl
	"move the cursor" "arrows" hl ;

:help2
	"variables panel" "V" hl
	"select the variable" "[ ]" hl
	"edit its value" "E" hl
	"watch it (side panel)" "W" hl
	"main file / all variables" "A" hl
	"show it in the memory panel" "G" hl
	"memory panel" "M" hl
	"bytes words dwords qwords strings" "Enter" hl
	"go to an address / variable" "J" hl
	"follow the pointer" "P" hl
	"back in the memory panel" "," hl
	"scroll the memory" "Shift+arrows" hl
	"number format of the stacks" "Ctrl+F" hl ;

:helptitle | -- str
	helppage 1 =? ( drop "Help 2/3: code and breakpoints" ; )
	2 =? ( drop "Help 3/3: data" ; )
	drop "Help 1/3: run" ;

:helpbody
	helppage 1 =? ( drop help1 ; )
	2 =? ( drop help2 ; )
	drop help0 ;

:helpmove | d --
	helppage + 0 max 2 min 'helppage ! tuR! ;

:helpdlg
	helptitle 62 18 tuDlg
		fcr
		helpbody
		fcr fDi "left / right: page      Esc: close" .write
	tuDlgEnd
	uikey
	[RI] =? ( 1 helpmove )
	[LE] =? ( -1 helpmove )
	[esc] =? ( tuiexit )
	drop ;

:helpkey
	0 'helppage !
	'helpdlg onTui
	tuR! ;

|-------------------------------------
:showcode | n --
	codenow =? ( drop ; ) dup 'codenow !
	inc2src TuLoadMemC

	.cl fMu
	codenow cntinc <? (
		strinc over n>>0 .write
		"  >  " .write
		) drop
	fTx 'filename .write
	'topline strcpybuf ;

|------------- BREAKPOINTS: master list (kept in mem/dbg.bp), the vm gets the enabled ones
| entry = token | (enabled<<24)
#bpm * 1024
#nbpm 0
#bph 0			| hash of the main file name

:bpm@ | i -- e
	2 << 'bpm + d@ ;
:bpm! | e i --
	2 << 'bpm + d! ;

:bpfind | tok -- tok i|-1
	0 ( nbpm <?
		dup bpm@ $ffffff and pick2 =? ( drop ; ) drop
		1+ ) drop -1 ;

:bpput | e --
	nbpm 250 <? ( bpm! 1 'nbpm +! ; ) 2drop ;

:bpadd | tok --
	$1000000 or bpput ;

:bpdel | i --
	1+ ( nbpm <?
		dup bpm@ over 1- bpm! 1+ ) drop
	-1 'nbpm +! ;

:syncbp | -- ; the vm list: enabled breakpoints
	clearbp
	0 ( nbpm <?
		dup bpm@ $1000000 and? ( dup $ffffff and addbp ) drop
		1+ ) drop ;

|--- file: records of 5 qwords = main hash | include hash | line | col | enabled
:hashstr | str -- h
	5381 swap ( c@+ $ff and 1? rot dup 5 << + + swap ) 2drop ;

:incname | inc -- str
	cntinc <? ( strinc swap n>>0 ; ) drop 'filename ;

#rft #rwp #obuf #bpend #lp

:bprec | e -- ; append the record of the entry e at rwp
	dup $ffffff and token>ftoken @ 'rft !
	rwp
	bph swap !+
	rft 48 >> $ff and incname hashstr swap !+
	rft $fff and swap !+
	rft 12 >> $fff and swap !+
	swap 24 >> 1 and swap !+
	'rwp ! ;

:savebps
	here dup "mem/dbg.bp" load 'bpend !
	here 65536 + dup 'rwp ! 'obuf !
	here ( bpend <?				| the records of other programs stay
		dup @ bph <>? ( drop dup rwp swap 5 move 40 'rwp +! 0 ) drop
		40 + ) drop
	0 ( nbpm <?
		dup bpm@ bprec
		1+ ) drop
	obuf rwp obuf - "mem/dbg.bp" save ;

:matchrec | ft -- f ; the token of the record at lp?
	dup $fff and lp 16 + @ <>? ( 2drop 0 ; ) drop
	dup 12 >> $fff and lp 24 + @ <>? ( 2drop 0 ; ) drop
	48 >> $ff and incname hashstr lp 8 + @ =? ( drop 1 ; ) drop 0 ;

:findrec | p -- tok|0
	'lp !
	0 ( codesrc> codesrc - 3 >> <?
		dup 3 << codesrc + @ matchrec 1? ( drop 1+ ; ) drop
		1+ ) drop 0 ;

:loadbps
	0 'nbpm !
	'filename hashstr 'bph !
	here dup "mem/dbg.bp" load 'bpend !
	here ( bpend <?
		dup @ bph =? ( drop dup findrec 1? ( over 32 + @ 24 << or bpput 0 ) )
		drop
		40 + ) drop
	syncbp ;

:bptoggle | tok --
	bpfind 0 <? ( drop bpadd syncbp savebps ; )
	nip bpdel syncbp savebps ;

:bpflip | tok --
	bpfind -? ( 2drop ; )
	nip dup bpm@ $1000000 xor swap bpm! syncbp savebps ;


| ftoken=(inc<<48)|(cnt<<40)|(pos<<24)|(xc<<12)|yc
:showbp1 | e --
	$1000000 and 1? ( drop 1 .bc 7 .fc ; ) drop
	8 .bc 7 .fc ;

:showbreakpoint
	0 ( nbpm <?
		dup bpm@ dup showbp1 $ffffff and token>ftoken @
		dup 48 >>> codenow =? ( over tokenCursor ) 2drop
		1+ ) drop ;

|-------------------------------------
#lastIP -1
#curframe -1		| return stack entry shown in the source (-1 = the IP)

:ftokenIP
	vmIP 0? ( ; ) | check limits CODE
	1- 3 << codesrc + @ ;

:remakecursor
	vmIP 0? ( drop ; ) | check limits CODE
	lastIP =? ( drop ; )
	dup 'lastIP !
	-1 'curframe !
	1- 3 << codesrc + @
	dup 48 >> $ff and showcode
	dup 24 >> $ffff and fuente + tuipos!
	tokenCursor
	;

|------------------------ memory panel
#lmem
#panelMemSize 0
#panelMemBytes 32

:memdn		panelMemBytes 'lmem +! ;
:memup		panelMemBytes neg 'lmem +! ;
:mempgdn	panelMemBytes fh * 'lmem +! ;
:mempgup	panelMemBytes fh * neg 'lmem +! ;

|--- navigation: the addresses of the program are vm addresses, lmem is an address in this process
:inmem? | vmaddr -- f ; it is inside the data memory of the vm
	memdata - -? ( drop 0 ; ) memdsize <? ( drop 1 ; ) drop 0 ;

#mback * 64
#mhead 0
#mdepth 0

:mpush
	lmem 'mback mhead 7 and 3 << + !
	1 'mhead +!
	mdepth 8 <? ( 1 'mdepth +! ) drop ;

:mpop | back to the previous place
	mdepth 0? ( drop ; ) drop
	-1 'mdepth +! -1 'mhead +!
	'mback mhead 7 and 3 << + @ 'lmem ! ;

:gotomem | addr --
	mpush 'lmem !
	panelMemSize 0? ( drop 7 'panelMemSize ! ; ) drop ;

:altcolor | n -- n ; alternate columns
	1 nand? ( fTx ; ) fMu ;

:linebytes
	panelMemBytes ( 1? altcolor 1- swap
		c@+ $ff and .h 2 .r. .write
		swap ) 2drop ;

:lineword
	panelMemBytes 1 >> ( 1? altcolor 1- swap
		w@+ $ffff and .h 4 .r. .write
		swap ) 2drop ;

:linedword
	panelMemBytes 2 >> ( 1? altcolor 1- swap
		d@+ $ffffffff and .h 8 .r. .write
		swap ) 2drop ;

:lineqword
	panelMemBytes 3 >> ( 1? altcolor 1- swap
		@+ .h 16 .r. .write
		swap ) 2drop ;

:asciich | c --
	32 127 in? ( .emit ; ) 
	drop $2e .emit ; 

:linestring | addr -- addr' ; one string per line (up to the width)
	fTx fw 14 - ( 1? 1- swap
		c@+ $ff and 0? ( drop nip ; ) asciich swap ) drop ;

#linesn	'lineqword
#linesnstr "qwords" ( 0 )

:chm! | "" 'dir --
	'linesn ! 'linesnstr strcpy ;
	
:changemem
	linesn
	'lineqword =? ( drop "strings" 'linestring chm! ; )
	'linedword =? ( drop "qwords" 'lineqword chm! ; )
	'lineword  =? ( drop "dwords" 'linedword chm! ; )
	'linestring =? ( drop "bytes" 'linebytes chm! ; )
	drop "words" 'lineword chm! ; 

:linemem | addr -- addr'
	.sp fBl dup dataini - .h 6 .r. .write
	fDi 2 .nsp
	linesn 'linestring =? ( drop linestring ; ) drop
	dup linesn ex
	2 .nsp fMu 
	panelMemBytes ( 1? 1- swap
		c@+ $ff and asciich
		swap ) drop ;

:panelMem
	bg1 .wfill 
	fhome fw .ndel
	fw 11 - 2 >> 3 >> 3 << 8 max 'panelMemBytes !
	lmem dataini memdsize + fw fh * - min dataini max 'lmem !	| never outside the data memory
	fPr " Memory " .write fTx
	fx 10 + .col fBl lmem dataini - "+%h" sprint .write
	fDi " [" .write 'linesnstr .write "] " .write
	lmem @ dup inmem? 1? ( drop dup memdata - " ->+%h" sprint fMu .write 0 ) drop drop
	fcr
	lmem
	fh 1- clamp0 ( 1? 1- swap
		linemem fcr
		swap ) 2drop ;

|-------------------------------------
| ftoken=(inc<<48)|(cnt<<40)|(pos<<24)|(xc<<12)|yc

:findtoken | pos -- codesrc
	codesrc> ( 8 - dup @ 48 >> $ff and
		codenow >? drop ) drop
	( dup @ 24 >> $ffff and
		pick2 >? drop 8 - ) drop ;

:cursortoken | -- token|0 ; 0 if the cursor is not on a token of this source
	fuente> fuente - | pos in src
	findtoken nip		| findtoken leaves pos under the result
	codesrc <? ( drop 0 ; )
	dup @ 48 >> $ff and codenow <>? ( 2drop 0 ; ) drop
	ftoken>token ;

:breakpoint		| B: add / remove
	cursortoken 0? ( drop ; ) bptoggle ;

:breakpointflip	| D: enable / disable
	cursortoken 0? ( drop ; ) bpflip ;

|---------
:slnormal
	.cl fMu
	fPr " ^B" .write fTx "reakPoint" .write 
	fPr " ^R" .write fTx "un" .write 
	fPr " ^C" .write fTx "ursor run" .write 	
	fPr " ^S" .write fTx "tep" .write 
	fPr " ^N" .write fTx "ext step" .write 
	fPr " ^O" .write fTx "ut step" .write 
	'statusline strcpybuf ;

:.strerr
	errorst
|WIN|	$05 =? ( "Invalid memory (access violation)" .write )
|WIN|	$94 =? ( "Divide by 0" .write )
|WIN|	$1d =? ( "Illegal instruction" .write )
|WIN|	$03 =? ( "Breakpoint" .write )

|LIN|	$4 =? ( "Illegal instruction" .write )
|LIN|	$6 =? ( "Abort" .write )
|LIN|	$7 =? ( "Bus error (invalid memory)" .write )
|LIN|	$8 =? ( "Divide by 0 / FP error" .write )
|LIN|	$b =? ( "Invalid memory (segfault)" .write )
|LIN|	$d =? ( "Broken pipe" .write )

|HAI|	$4 =? ( "Illegal instruction" .write )
|HAI|	$6 =? ( "Abort" .write )
|HAI|	$7 =? ( "Bus error (invalid memory)" .write )
|HAI|	$8 =? ( "Divide by 0 / FP error" .write )
|HAI|	$b =? ( "Invalid memory (segfault)" .write )
|HAI|	$d =? ( "Broken pipe" .write )

|MAC|	$4 =? ( "Illegal instruction" .write )
|MAC|	$6 =? ( "Abort" .write )
|MAC|	$a =? ( "Bus error (invalid memory)" .write )
|MAC|	$8 =? ( "Divide by 0 / FP error" .write )
|MAC|	$b =? ( "Invalid memory (segfault)" .write )
|MAC|	$d =? ( "Broken pipe" .write )
	$100 =? ( "Stack underflow" .write )
	$200 =? ( "Stack overflow" .write )
	$300 =? ( "Return stack overflow" .write )
	$400 =? ( "Return stack underflow" .write )
	drop ;

:runtimerror
	stoponerror 'errorst !
	.cl fRd "x " .write fTx
	errorst "runtime error %h  " .print fMu .strerr
	'statusline strcpybuf ;

:runtimeend
	.cl fGr "+ " .write fMu "program ended" .write
	'statusline strcpybuf ;

#ended 0

:checkerror
	vmState 
	$fe <? ( drop ; ) 
	$fe =? ( drop			| the program ended (once)
		ended 1? ( drop ; ) drop
		1 'ended ! runtimeend ; )
	drop
	runtimerror	;
	
:stepout
	vmIP memtokn
	$ff and
	$86 =? ( drop *>stepu ackw ; ) | word; ->jmp
	$23 =? ( drop *>step ackw ; )
	drop
	*>stepo ackw
	;

|-------- sidebar (registers, stacks, breakpoints, watch)
#fmt '.h

:chgfmt
	fmt
	'.h =? ( drop '.d 'fmt ! ; )
	'.d =? ( drop '.f 'fmt ! ; )
	'.f =? ( drop '.b 'fmt ! ; )
	drop
	'.h 'fmt ! ;

:fmtname | -- "str"
	fmt
	'.h =? ( drop "hex" ; )
	'.d =? ( drop "dec" ; )
	'.f =? ( drop "fix" ; )
	drop "bin" ;

|------------- VARIABLES (data words of the program)
#panelVarSize 0
#varsel 0
#vartop 0
#varall 0		| 0 = variables of the main file, 1 = all
#nvars 0
#vars * 16384		| dicc index of each shown variable (d)
#pinned * 16384	| 1 = in the watch, one byte per dicc entry
#wn 0

:dmem | n -- off ; data offset of the dicc entry n
	ndicc@ 8 >> $ffffffff and ;

:dnext | n -- off ; where the data of the entry n ends
	1+ ( cntdicc <?
		dup ndicc@ dup $10 and 1? ( drop nip 8 >> $ffffffff and ; ) 2drop
		1+ ) drop memd ;

:dsize | n -- size
	dup dnext swap dmem -
	1 <? ( drop 8 ) ;

:varidx | k -- n
	2 << 'vars + d@ ;

:addvar | n --
	nvars 4096 >=? ( 2drop ; )
	2 << 'vars + d! 1 'nvars +! ;

:varstart | -- n
	varall 1? ( drop 0 ; ) drop localdicc ;

:buildvars
	0 'nvars !
	varstart ( cntdicc <?
		dup ndicc@ $10 and 1? ( drop dup addvar 0 ) drop
		1+ ) drop ;

#pa #pm
:prcnt | addr max -- cnt ; printable chars
	'pm ! 'pa !
	0 ( pm <?
		pa over + c@ $ff and 32 <? ( drop ; ) 126 >? ( drop ; ) drop
		1+ ) ;

:isstr? | addr size -- f
	4 <? ( 2drop 0 ; )
	16 min prcnt 3 <? ( drop 0 ; ) drop 1 ;

:.strprev | addr size --
	16 min 2dup prcnt nip
	$22 .emit .type $22 .emit ;

:rdval | addr size -- val
	8 >=? ( drop @ ; )
	4 >=? ( drop d@ $ffffffff and ; )
	2 >=? ( drop w@ $ffff and ; )
	drop c@ $ff and ;

:.varval | addr size --
	2dup isstr? 1? ( drop .strprev ; ) drop
	2dup rdval fmt ex .write
	8 >? ( fDi " +" .write dup .d .write )
	2drop ;

:varok? | n -- f ; the data is inside the shared memory
	dmem memdsize 16 - <? ( drop 1 ; ) drop 0 ;

:varline | k --
	dup varsel =? ( .rev ) drop
	varidx
	dup ndicc@ dicc>name count 14 min .type
	.nrev
	fx 16 + .col fBl
	dup varok? 0? ( 2drop fDi "?" .write ; ) drop
	dup dsize swap dmem dataini + swap .varval ;

:varmodestr | -- str
	varall 1? ( drop "all" ; ) drop "main" ;

:panelVars
	bg1 .wfill
	fhome fw .ndel
	fPr " Variables " .write fTx
	nvars varsel 1+ "%d/%d " sprint .write
	fDi varmodestr "[%s]" sprint .write fcr
	nvars 0? ( drop fDi " (no variables)" .write ; ) drop
	vartop fh 1- clamp0 ( 1? 1- swap
		nvars <? ( dup varline )
		fcr 1+ swap ) 2drop ;

:varPanel
	panelVarSize 0? ( drop ; ) flxS
	panelVars ;


|------------- DATA STACK
:stk. | val --
	fmt ex .write fcr ;

:dtackcnt | -- cnt
	vmNOS mdatastack - 3 >>
	-? ( drop 0 ; ) 252 >? ( drop 0 ; ) ;

:.datastack
	dtackcnt 0? ( drop fDi "(empty)" .lw ; ) drop
	fTx vmTOS stk. 
	fMu
	dtackcnt 10 min 1- clamp0 | hasta 8 
	vmNOS dstackoff +
	( swap 1? 1- swap
		8 - dup @ stk. 
		) 2drop ;
		
|------------- RETURN STACK
:rstackcnt | -- cnt
	mretstack vmRTOS - 3 >> 1-
	-? ( drop 0 ; ) 252 >? ( drop 0 ; ) ;

| ret>ftoken: valor de la pila R -> ftoken del CALL/EX que lo apilo (0 si no es direccion)
| vmIP es indice de token (1..n); la direccion de retorno apunta al token siguiente al CALL
:ret>ftoken | v -- ftoken|0
	2 <? ( drop 0 ; )
	codesrc> codesrc - 3 >> >? ( drop 0 ; )
	dup 1- memtokn $ff and
	3 =? ( drop 2 - 3 << codesrc + @ ; )	| CALL
	5 =? ( drop 2 - 3 << codesrc + @ ; )	| EX
	2drop 0 ;

| ftoken=(inc<<48)|(cnt<<40)|(pos<<24)|(xc<<12)|yc
:.rtok | ftoken -- ; escribe el texto del token (como tokenCursor)
	dup 24 >> $ffff and
	over 48 >> $ff and inc2src +
	swap 40 >> $ff and 14 min .type ;

:.rframe | ftoken -- ; caller:line callee
	dup tok>dicc -? ( drop .rtok ; )
	ndicc@ dicc>name count 12 min .type
	dup $fff and 1+ ":%d " sprint .write
	.rtok ;

#rk
:rstk. | val --
	dup ret>ftoken 1? ( nip
		rk curframe =? ( .rev ) drop
		fTx .rframe .nrev fcr fMu ; )
	drop stk. ;

:.retstack
	rstackcnt 0? ( drop fDi "(empty)" .lw ; ) drop
	fMu 0 'rk !
	vmRTOS ( mretstack 8 - vmRTOS 64 + min <?
		dup rstackoff + 8 - @
		rstk.
		1 'rk +!
		8 + ) drop ;

:sec | "" -- ; titulo de seccion (sigue en la linea)
	fPr .Bold .write .NBold ;

:datasec
	fPr " A:" .write fTx vmREGA .h .write fcr
	fPr .sp dtackcnt .d .write ") Data " .write
	fDi fmtname "[%s]" sprint .write fcr
	.datastack
	fcr ;

:retsec
	fPr " B:" .write fTx vmREGB .h .write fcr
	fPr .sp rstackcnt .d .write ")Return " .write fcr
	.retstack	
	fcr ;

:bpmark | e -- str
	$1000000 and 1? ( drop "* " ; ) drop "- " ;

:.bprow | i -- ; * word:line token
	bpm@ dup bpmark fPr .write fTx
	$ffffff and token>ftoken @ .rframe fcr ;

:bpsec
	" Breakpoints" sec fcr
	nbpm 0? ( drop fDi "(none)" .lw ; ) drop
	0 ( nbpm <?
		dup .bprow
		1+ ) drop
	fcr ;

:.watchline | n --
	1 'wn +!
	fMu dup ndicc@ dicc>name count 10 min .type
	fx 11 + .col fTx
	dup varok? 0? ( 2drop fDi "?" .write fcr ; ) drop
	dup dsize swap dmem dataini + swap .varval fcr ;

:watchsec
	" Watch" sec fcr
	0 'wn !
	0 ( cntdicc 16384 min <?
		dup 'pinned + c@ 1? ( drop dup .watchline 0 ) drop
		1+ ) drop
	wn 0? ( drop fDi "(none)" .lw ; ) drop ;

:drawside
	bg0
	36 flxE
	flxPush
	 16 flxN
	 flxPush
	  18 flxO
	   fhome datasec
	  flxRest
	   fhome retsec
	 flxPop
	flxRest
	 fhome 
	 bpsec
	 watchsec 
	flxPop
	;

|------ header / footer
:drawhead
	bg3 fhome fw .ndel
	fTx .rev " DEBUG " .write .nrev .sp 'topline .write 
	cols 35 - .col fMu "IP:" .write fTx 8 vmIP .nh
	vmState $fe <? ( vmalive? 0? ( fRd " no response" .write ) drop ) drop
	;

:drawfoot
	bg3 fhome fw .ndel
	'statusline .write ;

:cls0 .reset bg0 fTx .cls ;

:memoryPanel
	panelMemSize 0? ( drop ; ) flxS
	panelMem ;

:drawscreen
	1 flxN
	drawhead

	1 flxS
	drawfoot

	memoryPanel
	varPanel
	drawside
	
	flxRest
	tuReadCode 
	;

:playshow
	ftokenIP
	dup 48 >> $ff and codenow <>? ( 2drop ; ) drop
	24 >> $ffff and fuente + tuiposq!
	.cl 
|	.hidec 
	cls0 tui
	drawscreen
|	.showc
	.flush ;

|--- the vm runs in another process: never wait for it without a limit
:busy? | -- f ; the vm is playing or stepping
	vmState 1 <? ( drop 0 ; ) 5 >? ( drop 0 ; ) drop 1 ;

:idlewait | -- ; until the vm stops (about 0.5 sec)
	100 ( 1? 1-
		busy? 0? ( 2drop ; ) drop
		*>beat 5 ms ) drop ;

:inlib? | -- f ; ip is not in the source we are showing
	ftokenIP 0? ( ; )
	48 >> $ff and codenow <>? ( drop 1 ; ) drop 0 ;

:stepland
	*>stepo ackw idlewait ;

| land in src (limited: the vm can be inside a call that does not return)
:landinsrc
	20 ( 1? 1-
		inlib? 0? ( 2drop ; ) drop
		inkey [esc] =? ( 2drop ; ) drop
		stepland ) drop ;

#stopn 0
#lastdraw 0

:drawdue? | -- f ; at most every 33 ms (30 fps): the vm does the work, not the screen
	msec lastdraw - 33 <? ( drop 0 ; ) drop
	msec 'lastdraw ! 1 ;

:stopreq
	stopn 0? ( *>stop ) drop
	1 'stopn ! ;

| until stop or error, returns the state
:runloop | -- state
	0 'stopn !
	( vmState 1 =? drop
		*>beat
		inkey 1 127 in? ( stopreq ) drop	| any key
		stopn 1? ( 1 'stopn +! ) drop
		drawdue? 1? ( drop playshow 0 ) drop
		checkerror
		stopn 400 >? ( drop 0 ; )	| the vm does not answer the stop: give up
		drop
		10 ms
		) ;

| play only in the source
:playmode
	0 'statusline c!
	ftokenIP 48 >> $ff and 'codenow !
	*>play 100 *>wait drop	| wait the ack, not a state: it can be 1 for a moment only
	runloop
	$ff >? (
		ftokenIP
		dup 48 >> $ff and showcode
		24 >> $ffff and fuente + tuipos!
		runtimerror
		drop tuR! ; )
	drop
	landinsrc
	tuR! | redraw
	;

|------- run N steps (the vm counts them: it stops there, at a breakpoint or at an error)
#stepsbuf * 32
#stepsok 0

:stepsmode | n --
	0 'statusline c!
	ftokenIP 48 >> $ff and 'codenow !
	*>steps 100 *>wait drop
	runloop
	$ff >? (
		ftokenIP
		dup 48 >> $ff and showcode
		24 >> $ffff and fuente + tuipos!
		runtimerror
		drop tuR! ; )
	drop tuR! ;

:stepsdlg
	"Run N steps" 44 5 tuDlg
		1 flxN fhome
		fDi "number of steps (1 .. 16777215)" .lw
		flxRest
		'stepsbuf 20 tuInputLine
	tuDlgEnd
	tuX? 1? ( drop 1 'stepsok ! tuiexit ; ) drop
	uikey [esc] =? ( tuiexit ) drop ;

:stepskey
	busy? 1? ( drop ; ) drop
	0 'stepsbuf c! 0 'stepsok !
	'stepsdlg onTui
	stepsok 1? ( drop
		'stepsbuf c@ 0? ( drop tuR! ; ) drop
		'stepsbuf str>nro nip 1 max $ffffff min stepsmode ; ) drop
	tuR! ;

:runtocursor
	cursortoken 0? ( drop ; )
	inbp? 1? ( 2drop playmode ; ) drop	| already a breakpoint: it stays
	dup addBP
	playmode
	| delBP wants the address in the list (it got the token and the debugger died)
	inbp? 1? ( nip delBP ; ) 2drop
	;
	
|------- variables: keys
:varmove | d --
	nvars 0? ( 2drop ; ) drop
	varsel + 0 max nvars 1- min
	dup 'varsel !
	vartop <? ( dup 'vartop ! )
	vartop 6 + >? ( dup 6 - 'vartop ! )
	drop ;

:varmemgo
	nvars 0? ( drop ; ) drop
	varsel varidx dmem dataini + gotomem ;

:varalltoggle
	varall 1 xor 'varall !
	buildvars 0 'varsel ! 0 'vartop ! ;

:varwatch
	nvars 0? ( drop ; ) drop
	varsel varidx 16384 <? ( dup 'pinned + dup c@ 1 xor swap c! ) drop ;

#editn 0
#editbuf * 64

:varstore | val n --
	dup dsize swap dmem dataini + swap
	8 >=? ( drop ! ; )
	4 >=? ( drop d! ; )
	2 >=? ( drop w! ; )
	drop c! ;

:applyedit
	'editbuf c@ 0? ( drop ; ) drop
	'editbuf str>nro nip editn varstore ;

:editdlg
	"Set value" 44 5 tuDlg
		1 flxN fhome
		editn ndicc@ dicc>name fDi .lw
		flxRest
		'editbuf 60 tuInputLine
	tuDlgEnd
	tuX? 1? ( drop applyedit tuiexit ; ) drop
	uikey [esc] =? ( tuiexit ) drop ;

:varedit
	nvars 0? ( drop ; ) drop
	busy? 1? ( drop ; ) drop		| only with the vm stopped
	varsel varidx dup varok? 0? ( 2drop ; ) drop
	dup dsize over dmem dataini + swap isstr? 1? ( 2drop ; ) drop	| a string is not a number
	dup 'editn !
	dup dsize swap dmem dataini + swap rdval .d 'editbuf strcpy
	'editdlg onTui
	tuR! ;

|------- return stack: walk the frames
:gotopos | ftoken -- ; the position of a definition (it has no token)
	dup 48 >> $ff and showcode
	24 >> $ffff and fuente + tuipos! ;

:gotoftoken | ftoken --
	dup 48 >> $ff and showcode
	dup 24 >> $ffff and fuente + tuipos!
	tokenCursor ;

:retval | k -- v
	3 << vmRTOS + rstackoff + 8 - @ ;

:framenext
	curframe 1+
	( rstackcnt <?
		dup retval ret>ftoken 1? ( swap 'curframe ! gotoftoken ; ) drop
		1+ ) drop
	-1 'curframe ! -1 'lastIP ! ;

|------- breakpoints: go to the next one
#bgb #bga
:bpgo
	nbpm 0? ( drop ; ) drop
	$7fffffff dup 'bga ! 'bgb !
	cursortoken
	0 ( nbpm <?
		dup bpm@ $ffffff and
		dup bga min 'bga !
		pick2 >? ( dup bgb min 'bgb ! )
		drop 1+ ) drop drop
	bgb $7fffffff =? ( drop bga )
	token>ftoken @ gotoftoken ;

|------- restart: data memory and vm as at the start (the world outside the vm is not reset)
:restartvm
	*>restart 100 *>wait drop
	-1 'lastIP ! -1 'curframe ! 0 'ended !
	slnormal tuR! ;

|------- memory: go to / follow a pointer
#jumpbuf * 64

:findvarname | str -- off|-1 ; data offset of the variable with that name
	0 ( cntdicc <?
		dup ndicc@ $10 and 1? ( drop dup ndicc@ dicc>name pick2 =s
			1? ( drop nip dmem ; ) ) drop
		1+ ) 2drop -1 ;

:isnum? | c -- f
	$24 =? ( drop 1 ; ) $25 =? ( drop 1 ; ) $2d =? ( drop 1 ; )
	$30 $39 in? ( drop 1 ; ) drop 0 ;

:jumpgo | off --
	0 max dataini + gotomem ;

:jumpapply
	'jumpbuf c@ 0? ( drop ; ) isnum?
	1? ( drop 'jumpbuf str>nro nip
		dup inmem? 1? ( drop memdata - 0 ) drop
		jumpgo ; ) drop
	'jumpbuf findvarname -? ( drop ; ) jumpgo ;

:jumpdlg
	"Go to" 44 5 tuDlg
		1 flxN fhome
		fDi "variable, $hex, offset or vm address" .lw
		flxRest
		'jumpbuf 60 tuInputLine
	tuDlgEnd
	tuX? 1? ( drop jumpapply tuiexit ; ) drop
	uikey [esc] =? ( tuiexit ) drop ;

:jumpkey
	0 'jumpbuf c!
	'jumpdlg onTui
	tuR! ;

:followptr
	lmem @ dup inmem? 1? ( drop memdata - dataini + gotomem ; ) 2drop ;

|------- execution history (the last 256 instructions)
#hsel 0
#hrows 0

:histrow | k --
	dup hsel =? ( .rev ) drop
	dup 1+ "-%d  " sprint fMu .write fTx
	histip token>ftoken @ .rframe .nrev fcr ;

:histrows
	histcnt 256 min 16 min 'hrows !
	hrows 0? ( drop fDi "(no history)" .lw ; ) drop
	0 ( hrows <? dup histrow 1+ ) drop ;

:histmove | d --
	hsel + 0 max hrows 1- min 'hsel ! tuR! ;

:histgo
	hrows 0? ( drop ; ) drop
	hsel histip token>ftoken @ gotoftoken ;

:histdlg
	"Execution history (newest first)" 54 19 tuDlg
		histrows
	tuDlgEnd
	uikey
	[UP] =? ( -1 histmove )
	[DN] =? ( 1 histmove )
	$d =? ( drop histgo tuiexit ; )
	[esc] =? ( tuiexit )
	drop ;

:histkey
	0 'hsel !
	'histdlg onTui
	tuR! ;

|------- go to the definition of the word under the cursor
#tkname * 64
#tkl #tks
:toklen | -- n ; chars of the token text up to the first space (a word followed by ; is one token)
	0 ( tkl <?
		dup tks + c@ $ff and 33 <? ( drop ; ) drop
		1+ ) ;

:tokname | ftoken -- str ; text of the token (the leading ' is cut)
	dup 40 >> $ff and 62 min 'tkl !
	24 >> $ffff and fuente + 'tks !
	toklen 'tkl !
	0 ( tkl <?
		dup tks + c@ over 'tkname + c!
		1+ ) drop
	0 tkl 'tkname + c!
	'tkname c@ $27 =? ( drop 'tkname 1+ ; ) drop 'tkname ;

#dnstr #dnp
:nameat? | p -- f ; the text at p is exactly the name dnstr (=pre keeps its first argument)
	dnstr =pre 0? ( 2drop 0 ; ) drop
	dnstr count nip + c@ $ff and 33 <? ( drop 1 ; ) drop 0 ;

:ismark? | c -- f
	$3a =? ( drop 1 ; ) $23 =? ( drop 1 ; ) drop 0 ;

:defname? | ft str -- f ; the definition at ft is called str (the text of the source says it)
	'dnstr !
	dup 24 >> $ffff and swap 48 >> $ff and
	3 << codeinc + @ + 'dnp !
	dnp c@ $ff and ismark? 0? ( ; ) drop		| a definition starts with : or # (": " alone is an anonymous word)
	dnp 1+ nameat? 1? ( ; ) drop			| one marker before the name
	dnp 1+ c@ $ff and ismark? 0? ( ; ) drop	| or two: :: ##
	dnp 2 + nameat? ;

:finddef | str n -- n|-1 ; last definition with that name up to the entry n (index of codedicc)
	( 0 >=?
		dup 3 << codedicc + @ pick2 defname? 1? ( drop nip ; ) drop
		1- ) 2drop -1 ;

#jstk * 64
#jn 0
#jd 0
:jpush
	cursortoken 0? ( drop ; ) token>ftoken @
	jn 7 and 3 << 'jstk + !
	1 'jn +!
	jd 8 <? ( 1 'jd +! ) drop ;

:jback | back to where F was pressed
	jd 0? ( drop ; ) drop
	-1 'jd +! -1 'jn +!
	jn 7 and 3 << 'jstk + @ gotoftoken ;

:gotodef
	cursortoken 0? ( drop ; )
	token>ftoken @ dup tokname swap tok>dicc
	-? ( drop cntdicc 1- )
	finddef -? ( drop ; )
	3 << codedicc + @
	jpush
	gotopos ;

|------- keys
:keyext
	[SHIFT+DN] =? ( memdn )
	[SHIFT+UP] =? ( memup )
	[SHIFT+PGDN] =? ( mempgdn )
	[SHIFT+PGUP] =? ( mempgup )
	|[SHIFT+TAB] =? ( changemem )
	drop ;

:keyctrl
	[esc] =? ( tuiexit ) 
	3 =? ( tuiexit )	| CTRL+C
	4 =? ( tuiexit )	| CTRL+D
	6 =? ( chgfmt )	| CTRL+F
	$b =? ( helpkey )		|c+K 
	$d =? ( changemem ) 		| c+M
	drop ;

:teclado
	uiKey
	tueKeyMove
	$7f >? ( keyext ; )
	32 <? ( keyctrl ; )
	$2E =? ( bpgo )			| . next breakpoint (before toUpp: it only works for letters)
	$2C =? ( mpop )			| , back in the memory panel
	$3F =? ( helpkey )		| ? help
	$3C =? ( jback )		| < back from the definition
	[BACK] =? ( jback )		| Backspace too
	
	toUpp
	$42 =? ( breakpoint )	| B breakpoint
	$43 =? ( runtocursor )	| C to cursor

	$4C =? ( helpkey )		| L help
	$4D =? ( panelMemSize 7 xor 'panelMemSize ! )  | M memory panel
	$4E =? ( stepout )		| N step over (next)`
	$4F =? ( *>stepu ackw )	| O step out
	$56 =? ( panelVarSize 8 xor 'panelVarSize ! )	| V variables panel
	$5B =? ( -1 varmove )		| [ previous variable
	$5D =? ( 1 varmove )		| ] next variable
	$47 =? ( varmemgo )		| G variable in the memory panel
	$45 =? ( varedit )		| E edit the variable
	$57 =? ( varwatch )		| W watch
	$41 =? ( varalltoggle )	| A all variables / main file
	$54 =? ( framenext )		| T walk the return stack
	$44 =? ( breakpointflip )	| D enable / disable the breakpoint
	$4A =? ( jumpkey )		| J go to an address / variable
	$50 =? ( followptr )		| P follow the pointer
	$48 =? ( histkey )		| H execution history
	$58 =? ( restartvm )		| X restart
	$55 =? ( stepskey )		| U run N steps
	$46 =? ( gotodef )		| F go to the definition of the word
	$51 =? ( tuiexit ) 		| Q uit
	$52 =? ( playmode )		| R un
	$53 =? ( *>step ackw )	| S
	drop
	;

|-----------------
:maindb
	*>beat
	teclado
	cls0
	drawscreen
	remakecursor
	tuC! | show user cursor
	showbreakpoint
	| 'IP tokenCursor
	checkerror
	;

:failmsg
	cls0
	dbgfail 1 =? ( "compile error:" .println here dup "error.log" load 0 swap c! .println )
	2 =? ( "r3d did not start (timeout or Esc)" .println )
	drop
	"press a key" .println getch drop ;

:main
	'filename "mem/menu.mem" load drop
	|"r3/d4/test2.r3" 'filename strcpy

	'filename run&loadinfo
	dbgfail 1? ( drop failmsg ; ) drop
	'filename makemapdebug
	buildvars
	
	|dataini
	localdicc ndicc@ 8 >> $ffffff and dataini + | primer dato?
	'lmem !	| panelmem
	
	loadbps			| breakpoints (mem/dbg.bp)
	cntinc showcode
	slnormal
	.blockc .flush
	5 tuEditLN!
	'maindb onTuia | << a
	debugend
	
	;

: |------------------------
.alsb
main
.masb .free
;
