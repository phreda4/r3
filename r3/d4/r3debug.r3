| DEBUGER
| PHREDA 2026

^r3/util/tui.r3
^r3/util/tuiedit.r3

^r3/lib/memshare.r3
^./infodebug.r3


#topline * 512
#statusline * 512

#errorst 0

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
	drop ;

:runtimerror
	stoponerror 'errorst !
	.cl fRd "x " .write fTx
	errorst "runtime error %h  " .print fMu .strerr
	'statusline strcpybuf ;

:runtimeend
	.cl fGr "+ " .write fMu "program ended" .write
	'statusline strcpybuf ;

:checkerror
	vmState 
	$fe <? ( drop ; ) 
	|$fe =? ( drop exit ; ) 
	drop
	runtimerror	;
	
:stepout
	vmIP memtokn
	$ff and
	$86 =? ( drop *>stepu ; ) | word; ->jmp
	$23 =? ( drop *>step ; )
	drop
	*>stepo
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
	vmNOS mdatastack - 3 >> ;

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
	mretstack vmRTOS - 3 >> 1- ;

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

| play only in the source
:playmode
	0 'statusline c!
	ftokenIP 48 >> $ff and 'codenow !
	*>play
| wait for play
	( vmState 0? drop ) drop
	
| until stop or error
	( vmState 1 =? drop
		inkey
		1 127 in? ( *>stop ) | any key
		drop
		playshow
		checkerror
		)
	$ff >? (
		ftokenIP
		dup 48 >> $ff and showcode
		24 >> $ffff and fuente + tuipos!
		runtimerror )
	drop
|	*>stop ; land in src
	( ftokenIP 1? | 0=break
		48 >> $ff and codenow <>?
		*>stepo drop ) drop
	tuR! | redraw
	;

:runtocursor
	fuente> fuente - | pos in src
	findtoken
	ftoken>token
	dup addBP
	playmode
	delBP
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
	$4F =? ( *>stepu )		| O step out
	$51 =? ( tuiexit ) 		| Q uit
	$52 =? ( playmode )		| R un
	$53 =? ( *>step )		| S
	drop
	;

|-----------------
:maindb
	teclado
	cls0
	drawscreen
	remakecursor
	tuC! | show user cursor
	showbreakpoint
	| 'IP tokenCursor
	checkerror
	;

:main
	'filename "mem/menu.mem" load drop
	|"r3/d4/test2.r3" 'filename strcpy

	'filename run&loadinfo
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
