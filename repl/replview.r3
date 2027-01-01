| replview - drawing: transcript, sidebar, box, popup, footer ; frame and live messages (tstep)
^repl/replout.r3
^repl/replpop.r3

|---------------- variables
#sw 0

#px 0

#pw 0

#ptw 40		| prompt frame

##busy 0

|---------------- utilidades de pantalla
:layout | --
	.getterminfo
	0 'sw ! cols 100 >=? ( 34 'sw ! ) drop ;

|---------------- dibujo: transcript (frame: x y w h of the zone)
#lt 0 #i0 0 #i1 0 #vis 0

:bar | -- ; marcador de linea (glifo basico; "|" para ASCII puro)
	.rev .sp .nrev ; |"▌" .write ;

:r.user | --
	bg1 fx .col fw .ndel
	fBl bar bg1 fTx .sp fw 5 - lt lwrite ;

:r.cont | --
	bg1 fx .col fw .ndel
	fPr bar bg1 fTx .sp fw 5 - lt lwrite ;

:r.head | --
	fPr "*  " .write fMu fw 4 - lt lwrite ;

:r.ok | --
	fGr "  + " .write fMu fw 6 - lt lwrite ;

:r.err | --
	fRd "  x " .write fw 6 - lt lwrite ;

:r.out | --
	.sp .sp fPu bar bg0 fTx .sp fw 8 - lt lwrite ;

:r.note | --
	fMu "  " .write fw 4 - lt lwrite ;

:r.title | --
	.sp .sp fPr .Bold fw 6 - lt lwrite .NBold ;

:r.cmd | --
	fBl "  " .write
	lt ( c@+ $ff and 32 >? .emit ) drop 1-
	fMu fw 12 - swap lwrite ;

:rowt | i --
	i0 + i1 >=? ( drop ; )
	3 << 'tl + @
	dup $ff and swap 8 >> 'lt !
	bg0
	1 =? ( drop r.user ; )
	2 =? ( drop r.head ; )
	3 =? ( drop r.ok ; )
	4 =? ( drop r.err ; )
	5 =? ( drop r.out ; )
	6 =? ( drop r.note ; )
	7 =? ( drop r.title ; )
	8 =? ( drop r.cmd ; )
	9 =? ( drop r.cont ; )
	drop ;

:drawlines | --
	fh 'vis !
	ntl vis - scroll - 0 max dup 'i0 !
	vis + ntl min 'i1 !
	fhome 'rowt vis .lines ;

:drawhead | --
	fhome bg0 fPr .Bold "# " .write fTx "r3repl" .write .NBold
	fMu "  -  " .write 'pname .write
	fx fw + 19 - .col fMu 18 fmtname sn "stack %d  [%s]" sprint rwrite fcr
	fDi fw 45 .nch ;

|---------------- dibujo: sidebar (frame: right zone)
:sec | "titulo" --
	fcr fPr .Bold .lw .NBold ;

:bul | "txt" --
	fGr "*" .write fMu .sp fw 2 - swap lwrite fcr ;

:sstack | --
	"Stack" sec
	sn 0? ( fDi "(empty)" .lw )
	8 min
	0 ( over <?
		fMu sn 1- over - 3 << 'sstk + @ dup 'sbf fmt n>>0 sprint
		.lw 1+ ) 2drop ;

:sdefs | --
	"Definitions" sec
	m.ready
	m.count 0? ( fDi "(none)" .lw )
	6 min
	0 ( over <?
		fMu dup m.name .sp .lw
		1+ ) 2drop ;

:slibs | --
	"Libraries" sec
	|"base" bul
	ninc 0? ( fDi "  + added as needed" .lw )
	6 min
	0 ( over <?
		dup incnth 4 + bul
		1+ ) 2drop ;

:drawside | --
	bg1 .wfill 2 1 flpad fhome
	fTx .Bold "r3repl" .lw .NBold
	fMu 'pname "project %s" sprint .lw
	sstack sdefs slibs ;

|---------------- dibujo: prompt, popup, footer
#lcls -1

:pl | -- n ; text rows of the box
	bx.nl rows 4 / 3 max 10 min min 1 max ;

:ptw! | width pad -- ; ancho de texto del prompt para un frame y un margen
	2* - 3 - 1 max 'ptw ! ;

:phold | -- "text" ; the box is empty
	"Type an R3Forth expression  (e.g. 2 3 + dup *)" ;

:pbar | -- ; sets the color of the bar of the box: it tells what is being typed
	bxrz 0 >=? ( drop fYe ; ) drop
	bx.mode 0? ( drop fBl ; ) 1 =? ( drop fBl ; ) 2 =? ( drop fPu ; )
	3 =? ( drop fGr ; ) 4 =? ( drop fDi ; ) drop fBl ;

:hint | -- "text" ; the message of the last line, the help of the selected word, or what enter does in this mode
	'bxmsg c@ 1? ( drop bxmsgs 4 =? ( fRd ) 6 =? ( fYe ) drop 'bxmsg ; ) drop
	pn 1? ( seldesc dup c@ $ff and 1? ( drop nip ; ) 2drop ) drop
	bxrz 0 >=? ( drop bxrz 1+ "redefining zone %d  -  enter takes it  -  esc cancels" sprint ; ) drop
	bx.mode
	1 =? ( drop "immediate  -  enter runs it  -  it goes to the history, not to the code" ; )
	2 =? ( drop "code  -  enter takes it when it is closed  -  ctrl+j new line  -  esc clears" ; )
	3 =? ( drop "data  -  enter takes it" ; )
	4 =? ( drop "comments  -  enter takes them  -  ctrl+j new line" ; )
	5 =? ( drop "include  -  enter adds it to the project" ; )
	drop "" ;

|:cls>col | class -- ; color of a class of bx.color
#collist fTx fDi fGr fYe fBl fPr fPu fRd fYe fMu fPr fMu fTx fTx fTx fTx

:cls-set | class --
	lcls =? ( drop ; ) dup 'lcls ! 
	$f and 3 << 'collist + @ ex ;

:draw-line | n -- ; line n of the box from the column bxx
	bx.lineat dup bx.le swap bxx + swap
	over - 0 max ptw min
	-1 'lcls !
	( 1? 1- swap dup 'ba + c@ $ff and cls-set dup 'bx + c@ $ff and .emit 1+ swap ) 2drop ;

:prow-text | r -- ; row r (1..) of the text of the box
	bx.len 0? ( drop 1 =? ( fDi ptw phold lwrite ) drop ; ) drop
	1- bxy + bx.nl <? ( draw-line ; ) drop ;

:drawprompt | -- ; the box (pl rows) with 3 more rows of margin
	fhome
	fx 'px ! fy 'py ! fw 'pw !
	pl ptw bx.scroll bx.color
	0 ( pl 3 + <?
		pbar bg2 bar fw .ndel .sp .sp
		1 pl in? ( dup prow-text )
		dup pl 1+ =? ( fDi ptw hint lwrite ) drop
		fcr 1+ ) drop
	bg0 fx 3 + bx.col bxx - + fy 1+ bx.line bxy - + .at .savec tuC! ;

:pbg | i -- ; fondo segun seleccion
	psel poff - =? ( drop bg3 ; ) drop bg1 ;

:pc | i -- ; color del nombre
	psel poff - =? ( drop fPr ; ) drop fTx ;

#pdef ( 16 0 0 0 26 2 0 0 )	| tabla del popup: nombre, descripcion (ancho segun pw), libreria

:prow | i --
	dup pbg
	fw .nsp fx .col .sp .sp
	dup pc 8 << 'prw +
	dup tcell
	fMu dup 96 + tcell
	fDi 32 + tcell ;

:drawpopup | --
	pn 0? ( drop ; ) drop
	py 1- pn min				| ph = rows of the popup
	1 <? ( drop ; )
	pn <? ( dup 'pn ! selvis )
	px 'fx ! py over - 'fy ! pw 'fw ! dup 'fh !
	pnw pw 2/ min 6 max dup 'pdef c!
	pw 32 - swap - 1 max 255 min 'pdef 2 + c!
	'pdef tcols fhome
	'prow swap .lines ;

:cnfmt | -- "fmt"
	ncap 1? ( drop "  %d/%d+" ; ) drop "  %d/%d" ;

#spin "|" "/" "-" "\" | 2bytes each

#sf 0 

:spindraw | --
	1 'sf +!
	'spin sf $3 and 2* + .write ;
	

:drawfoot | --
	bg0 .wfill fhome .sp
	busy 1? ( fPr spindraw fMu " running r3..." .write  )
	0? ( fDi "~/r3" .write ) drop
	pn 1? ( nc pn >? ( fMu nc psel 1+ cnfmt sprint .write ) drop ) drop
	bxrz 0 >=? ( fYe bxrz 1+ "  redefining zone %d" sprint .write ) drop
	cols 86 >=? ( fDi cols 80 - .col 78 "ctrl+c quit   tab complete   / commands   ctrl+j newline   ^t term   ^l clear" rwrite ) drop ;

|---------------- dibujo: pantallas
:drawlogo | y -- 
	cols 43 - 2/ 1+ swap .at
	"[01R[023[03f[04o[05r[06t[07h" .awrite
	bg0 fTx ;

:homehead | -- ; frame de 9 filas
	fy drawlogo
	fhome 5 ( 1? 1- fcr ) drop
	fMu "interactive R3Forth environment" .cw
	'pname "project: %s" sprint .cw ;

:homehints | --
	fhome fTx "tab" .write fDi " complete     " .write
	fTx "/words" .write fDi " search     " .write
	fTx "/help" .write fDi " commands" .write ;

:bw | -- w ; ancho del bloque de inicio
	cols 6 - 72 min ;

:draw-home | --
	1 flxS drawfoot
	bw 1 ptw!
	flxRest bw 15 pl + flxC flxpush
	9 flxN homehead
	pl 3 + flxN drawprompt
	2 flxN
	flxRest homehints
	drawpopup
	flxpop ;

::drawscr | --
	flx layout
	bg0 fTx .cls
	ntl 0? ( drop draw-home ; ) drop
	1 flxS drawfoot
	cols 2 ptw!
	pl 4 + flxS drawprompt
	sw 1? ( dup 1 1 flPad flxE drawside ) drop
	2 flxN 2 0 flpad drawhead
	flxRest 2 0 flpad drawlines
	drawpopup ;

|--- the normal screen (outside the TUI)
::tout[ | --
	.masb .reset .cls .flush ;
::]tout | "msg" -- ; waits a key and comes back
	.cr .write .flush waitkey .alsb .flush ;

::frame | -- ; redraw now (during a long operation)
	.cl .hidec tui drawscr .restorec .showc .flush ;

::tstep | "txt" style --
	over over bx.note
	tl+ 1 'busy ! frame ;

::tsb | --
	"" 0 tstep ;			| linea en blanco

::tse | "txt" --
	4 tstep tsb ;		| error + blanco

::tsn | "txt" --
	6 tstep tsb ;		| nota + blanco

::clampscroll | --
	scroll ntl rows 7 - pl - - 0 max min 0 max 'scroll ! ;
