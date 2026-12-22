| vtin.r3 - terminal input shared by the posix backends (lin, mac, hai): VT/xterm byte stream -> keys and mouse
| The backend of the system (lin-term, mac-term, hai-term) is included here and defines only:
|   type | str cnt -- ; write to stdout
|   .reterm .free | -- ; raw mode on / restore the terminal
|   kbhit | -- n ; > 0 if there is input to read
|   os.read | buf n -- len ; read up to n raw bytes from stdin (no wait)
|   os.size | -- rows cols ; size of the terminal, 0 if it cannot be read
| Provides: rows cols .getterminfo inkey inevt getevt evtkey evtmx evtmy evtmb evtmw evtmxy
|   .onresize .enable-mouse .disable-mouse, and for tests: vt.feed vt.clear
|
| Every key is returned as the bytes of its sequence, first byte in the low byte
| ($415b1b = ESC [ A), same codes as [UP] [HOME] [F1] ... in console.r3.
| Alternative sequences of other terminals (ESC O A, ESC [ 1 ~, ESC [ 11 ~, linux console ...)
| are translated to those codes with the table vtmap.
| Several keys in one read (key repeat, paste) are returned one by one.
| A lone ESC and an unfinished sequence (ESC [ 1, half of a UTF-8 char) wait for
| the rest; after 100 ms they are returned byte by byte (a lone ESC is the ESC key).
|LIN| ^r3/lib/posix/lin-term.r3
|MAC| ^r3/lib/mac/mac-term.r3
|HAI| ^r3/lib/posix/hai-term.r3
| to compile the lib alone (metabuild, metahelp) on Windows, where no |LIN| |MAC| |HAI| line is active
|META| ^r3/lib/posix/lin-term.r3
^r3/lib/core.r3
^r3/lib/parse.r3

#vtb * 264		| input bytes not yet parsed (vtp..vte); 8 bytes slack
#vtp 0			| offset of the next byte to parse
#vte 0			| offset after the last byte
#vtt 0			| msec since there is an unfinished sequence (0 = none)
#evtk 0			| last key

|--- alias -> code of console.r3 (pairs, ends with 0)
#vtmap
	$414f1b $415b1b		| ESC O A  up
	$424f1b $425b1b		| ESC O B  down
	$434f1b $435b1b		| ESC O C  right
	$444f1b $445b1b		| ESC O D  left
	$484f1b $485b1b		| ESC O H  home
	$464f1b $465b1b		| ESC O F  end
	$7e315b1b $485b1b	| ESC [ 1 ~  home
	$7e375b1b $485b1b	| ESC [ 7 ~  home (rxvt)
	$7e345b1b $465b1b	| ESC [ 4 ~  end
	$7e385b1b $465b1b	| ESC [ 8 ~  end (rxvt)
	$7e31315b1b $504f1b	| ESC [ 11 ~  F1 -> ESC O P
	$7e32315b1b $514f1b	| ESC [ 12 ~  F2
	$7e33315b1b $524f1b	| ESC [ 13 ~  F3
	$7e34315b1b $534f1b	| ESC [ 14 ~  F4
	$415b5b1b $504f1b	| ESC [ [ A  F1 (linux console)
	$425b5b1b $514f1b	| ESC [ [ B  F2
	$435b5b1b $524f1b	| ESC [ [ C  F3
	$445b5b1b $534f1b	| ESC [ [ D  F4
	$455b5b1b $7e35315b1b	| ESC [ [ E  F5
	$615b1b $41323b315b1b	| ESC [ a  shift up (rxvt)
	$625b1b $42323b315b1b	| ESC [ b  shift down
	$635b1b $43323b315b1b	| ESC [ c  shift right
	$645b1b $44323b315b1b	| ESC [ d  shift left
	0

|--- bytes in the buffer
:vt.have | -- n
	vte vtp - ;

:vt.b | n -- byte ; byte n of the pending input, 0 if there is none
	vtp + vte <? ( 'vtb + c@ $ff and ; ) drop 0 ;	| c@ has sign

:vt.compact | -- ; pending bytes to the start of the buffer
	vt.have
	'vtb dup vtp + pick2 cmove
	vte vtp - 'vte ! 0 'vtp ! drop ;

:vt.eat | n -- ; consume n bytes
	vtp + 'vtp !
	vtp vte =? ( drop 0 'vtp ! 0 'vte ! ; ) drop ;

::vt.clear | -- ; discard the pending input
	0 'vtp ! 0 'vte ! 0 'vtt ! ;

::vt.feed | addr n -- ; add bytes to the pending input (tests, or other readers)
	vtp 1? ( vt.compact ) drop
	256 vte - min
	dup >r 'vtb vte + -rot cmove r> 'vte +! ;

:vt.fill | -- ; read what is waiting in stdin
	kbhit 0? ( drop ; ) drop
	vtp 1? ( vt.compact ) drop
	256 vte - 0? ( drop ; )
	'vtb vte + swap os.read
	0 >? ( 'vte +! ; ) drop ;

|--- length of the next token (0 = unfinished)
:vt.csi | -- n ; ESC [ ... final byte ($40..$7e)
	2 vt.b $5b =? ( drop vt.have 4 <? ( drop 0 ; ) drop 4 ; ) drop	| ESC [ [ A
	2 ( vt.have <?
		dup vt.b $40 $7e in? ( drop 1+ ; ) drop
		1+ ) drop 0 ;

:vt.esclen | -- n
	vt.have 2 <? ( drop 0 ; ) drop	| lone ESC: it may be the start of a sequence
	1 vt.b
	$5b =? ( drop vt.csi ; )
	$4f =? ( drop vt.have 3 <? ( drop 0 ; ) drop 3 ; )	| ESC O P
	$1b =? ( drop 1 ; )
	drop 2 ;						| Alt+key

:vt.u8len | lead -- n
	$c2 <? ( drop 1 ; )
	$e0 <? ( drop 2 ; )
	$f0 <? ( drop 3 ; )
	$f5 <? ( drop 4 ; )
	drop 1 ;

:vt.len0 | -- n
	0 vt.b
	$1b =? ( drop vt.esclen ; )
	vt.u8len
	vt.have over <? ( 2drop 0 ; ) drop ;

:vt.stale | -- 0/1 ; 1 after 100 ms with an unfinished sequence
	vtt 0? ( drop msec 'vtt ! 0 ; )
	msec swap - 100 >? ( drop 1 ; ) drop 0 ;

:vt.len | -- n
	vt.len0 1? ( 0 'vtt ! ; ) drop
	vt.stale 0? ( ; ) drop
	0 'vtt ! 1 ;

|--- mouse, mode 1006 | SGR button 0,1,2 = left,middle,right -> evtmb bits 0,2,1 (as win-term)
##evtmx ##evtmy
##evtmb
##evtmw
::evtmxy evtmx evtmy ;

:btnmap | bits -- bits'
	dup 1 and over 2 and 1 << or swap 4 and 1 >> or ;

:dnbtn
 	$40 and? ( $1 and 2* 1- neg 'evtmw ! ; ) 
	$20 and? ( $3 and 3 =? ( 0 'evtmb ! ) drop ; ) | motion: only hover clears
	$3 and 1 swap << btnmap
 	evtmb or 'evtmb ! ;
 	
:upbtn
 	$40 and? ( $1 and 2* 1- 'evtmw ! ; ) 
	$3 and 1 swap << btnmap not
 	evtmb and 'evtmb ! ;

:vt.mouse? | -- 0/1 ; ESC [ <
	0 vt.b $1b <>? ( drop 0 ; ) drop
	1 vt.b $5b <>? ( drop 0 ; ) drop
	2 vt.b $3c =? ( drop 1 ; ) drop 0 ;

:vt.mouse | -- ; ESC [ < button ; x ; y M|m
	0 'evtmw !
	'vtb vtp + 3 +
	getnro swap 1+
	getnro 'evtmx ! 1+
	getnro 'evtmy !
	c@ | m 6d M 4d
	$20 nand? ( drop dnbtn ; ) 
	drop upbtn ;

|--- tokens
:vt.pack | n -- key ; the n bytes, first one in the low byte
	0 swap
	( 1? 1- swap 8 << over vt.b or swap )
	drop ;

:vt.norm | key -- key'
	'vtmap
	( @+ 1?
		pick2 =? ( drop @ nip ; )
		drop 8 + )
	2drop ;

::vt.step | -- type ; parse one token: 0 = none, 1 = key (evtkey), 2 = mouse
	vt.have 0? ( ; ) drop
	vt.len 0? ( ; )
	vt.mouse? 1? ( drop vt.mouse vt.eat 2 ; ) drop
	8 >? ( vt.eat vt.step ; )			| unknown long sequence
	dup vt.pack vt.norm 'evtk ! vt.eat 1 ;

|--- size and resize
##rows ##cols

::.getterminfo | -- ; update rows cols (80x24 if the terminal does not tell)
	os.size 'cols ! 'rows !
	cols 0? ( 80 'cols ! ) drop
	rows 0? ( 24 'rows ! ) drop ;

#on-resize 0
#prevrc 0
:.getrc rows 16 << cols or ;

:.checksize | -- evt
	on-resize 0? ( ; )
	.getterminfo
	.getrc prevrc =? ( 2drop 0 ; ) 'prevrc !
	ex 4 ; |#EVT_RESIZE 4

::.onresize | 'callback --
	'on-resize !
	.getterminfo .getrc 'prevrc ! ;

|--- events
::inevt | -- type | 0 if no event
	vt.step 0? ( drop vt.fill vt.step 0? ( drop .checksize ; ) ) ;

::getevt | -- type | wait for event
	( inevt 0? drop 10 ms ) ;

::evtkey | -- key
	evtk ;

::inkey | -- key | 0 if no key
	inevt
	1 =? ( drop evtk ; )
	2 =? ( drop inkey ; )	| mouse: only updates evtmx evtmy evtmb evtmw
	drop 0 ;

#enable_sgr ( $1B $5B $3F $31 $30 $30 $36 $68 )
#enable_1002 ( $1B $5B $3F $31 $30 $30 $33 $68 ) |>>3
#disable_sgr ( $1B $5B $3F $31 $30 $30 $36 $6C )
#disable_1002 ( $1B $5B $3F $31 $30 $30 $33 $6C ) |>>3

#mouseon 0	| 1 = mouse reporting requested (.free turns it off)

::.enable-mouse | -- ; ask the terminal for mouse events (once)
	mouseon 1? ( drop ; ) drop
	'enable_1002 8 type
	'enable_sgr 8 type 
	1 'mouseon ! ;

::.disable-mouse | -- ; stop the mouse events (only if they were enabled)
	mouseon 0? ( drop ; ) drop
	'disable_sgr 8 type
	'disable_1002 8 type
	0 'mouseon ! ;
