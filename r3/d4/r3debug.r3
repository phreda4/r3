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

:helpdlg
	"r3DBG Help" 50 12 tuDlg
	fcr
	"R run   runto C ursor" .cw
	"S step  N over  O out" .cw
	"B break point / Watch" .cw
	"M viewmem" .cw
	fcr
	"ctrl+K Help   ctrl+Q Quit   " .cw
	fcr
	fcr
	
	tuDlgEnd
	uikey
	[esc] =? ( tuiexit )
	drop ;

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

| ftoken=(inc<<48)|(cnt<<40)|(pos<<24)|(xc<<12)|yc
:showbreakpoint
	1 .bc 7 .fc
	bplist ( d@+ 1? token>ftoken @
		dup 48 >>> codenow =? ( over tokenCursor ) 2drop
		) 2drop ;

|-------------------------------------
#lastIP -1

:ftokenIP
	vmIP 0? ( ; ) | check limits CODE
	1- 3 << codesrc + @ ;

:remakecursor
	vmIP 0? ( drop ; ) | check limits CODE
	lastIP =? ( drop ; )
	dup 'lastIP !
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

#linesn	'lineqword
#linesnstr "qwords" ( 0 )

:chm! | "" 'dir --
	'linesn ! 'linesnstr strcpy ;
	
:changemem
	linesn
	'lineqword =? ( drop "bytes" 'linebytes chm! ; )
	'linedword =? ( drop "qwords" 'lineqword chm! ; )
	'lineword  =? ( drop "dwords" 'linedword chm! ; )
	drop "words" 'lineword chm! ; 

:asciich | c --
	32 127 in? ( .emit ; ) 
	drop $2e .emit ; 

:linemem
	.sp fBl dup $ffff and .h 4 .r. .write
	fDi 2 .nsp
	dup linesn ex
	2 .nsp fMu 
	panelMemBytes ( 1? 1- swap
		c@+ $ff and asciich
		swap ) drop ;

:panelMem
	bg1 .wfill 
	fhome fw .ndel
	fPr " Memory " .write fTx
	fx 10 + .col fBl lmem dup $ffff and swap 16 >> " %h:%h" .print
	fDi " [" .write 'linesnstr .write "] " .write fcr
	fw 10 - 3 / 'panelMemBytes !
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

:breakpoint
	fuente> fuente - | pos in src
	findtoken
	ftoken>token
	inbp? 0? ( drop addBP ; )
	nip delBP ;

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
	swap 40 >> $ff and fw min .type ;

:rstk. | val --
	dup ret>ftoken 1? ( nip fTx .rtok fcr fMu ; ) 
	drop stk. ;

:.retstack
	rstackcnt 0? ( drop fDi "(empty)" .lw ; ) drop
	fMu
	vmRTOS ( mretstack 8 - vmRTOS 64 + min <?
		dup rstackoff + 8 - @
		rstk.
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

:bpsec
	" Breakpoints" sec fcr
	fMu bplist ( d@+ 1?
		"$%h" sprint .lw
		) 2drop
	fcr ;

:watchsec
	" Watch" sec fcr
	fDi "(none)" .lw ;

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
		playshow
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

:runtocursor
	fuente> fuente - | pos in src
	findtoken
	ftoken>token
	inbp? 1? ( 2drop playmode ; ) drop	| already a breakpoint: it stays
	dup addBP
	playmode
	| delBP wants the address in the list (it got the token and the debugger died)
	inbp? 1? ( nip delBP ; ) 2drop
	;
	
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
	$b =? ( 'helpdlg onTui )	|c+K 
	$d =? ( changemem ) 		| c+M
	drop ;

:teclado
	uiKey
	tueKeyMove
	$7f >? ( keyext ; )
	32 <? ( keyctrl ; )
	
	toUpp
	$42 =? ( breakpoint )	| B breakpoint
	$43 =? ( runtocursor )	| C to cursor

	$4C =? ( 'helpdlg onTui ) 
	$4D =? ( panelMemSize 7 xor 'panelMemSize ! )  | M memory panel
	$4E =? ( stepout )		| N step over (next)`
	$4F =? ( *>stepu ackw )	| O step out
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
	
	|dataini
	localdicc ndicc@ 8 >> $ffffff and dataini + | primer dato?
	'lmem !	| panelmem
	
	clearbp			| breakpoints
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
