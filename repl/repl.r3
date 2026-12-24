|MEM 128
| r3repl - REPL environment for R3Forth with a text box of several lines  (folder repl/)  TUI version (util/tui.r3)
| The box edits a zone as a whole: a definition (:), a data (#), a block of comments (|) or a line to run.
| What is typed is classified while it is typed: the color of the bar and of the words tells what it is.
|   immediate (blue)  it is run, it goes to the history and not to the code
|   code (violet)     a definition: enter takes it when it is closed ; ctrl+j new line
|   data (green) / comments (gray)
|   redefinition (yellow)  /redef loads a zone in the box, enter puts it back in its place
| The text of the project is a list of zones (replzone.r3), the box is replbox.r3, the formatter replfmt.r3.
| The session, the generation and the model are the libraries of repl.r3 (replcore replgen replchk replmodel).
^r3/util/tui.r3
^repl/replhelp.r3
^repl/replcore.r3
^repl/replgen.r3
^repl/replchk.r3
^repl/replmodel.r3
^repl/replfmt.r3
^repl/replbox.r3

|---------------- variables
#sw 0
#px 0 #py 0 #pw 0 #ptw 40		| prompt frame
#busy 0 #zero 0

|---------------- utilidades de pantalla
:layout | --
	.getterminfo
	0 'sw ! cols 100 >=? ( 34 'sw ! ) drop ;

|---------------- transcript
#tp 0
#tp> 0
#tl * $2000
#ntl 0
#scroll 0

#tlk 0 #tlb 0 #tld 0
:tlmove | i -- i
	dup tlk + 3 << 'tl + @ tld -
	over 3 << 'tl + ! ;

:tlhalf | -- ; drops the older half of the lines
	ntl 1+ 2/ 'tlk !
	tlk ntl >=? ( drop 0 'ntl ! tp 'tp> ! ; ) drop
	tlk 3 << 'tl + @ 8 >> 'tlb !
	tp tlb tp> tlb - cmove
	tlb tp - dup 8 << 'tld ! neg 'tp> +!
	ntl tlk - 'ntl !
	0 ( ntl <? tlmove 1+ ) drop ;

:tlfull? | -- 0/1
	ntl 1000 >=? ( drop 1 ; ) drop
	tp> tp - $1f000 >? ( drop 1 ; ) drop 0 ;

:tl+p | "txt" style -- 'guardado
	( tlfull? 1? drop tlhalf ) drop
	tp> 8 << or
	ntl 3 << 'tl + !
	tp> swap over strcpyl 'tp> !
	1 'ntl +! ;

:tl+ | "txt" style --
	tl+p drop ;

:lnb | --
	"" 0 tl+ ;			| linea en blanco
:lne | "txt" --
	4 tl+ lnb ;		| error + blanco
:lnn | "txt" --
	6 tl+ lnb ;		| nota + blanco

|---------------- stack display format: 0 decimal, 1 hex, 2 fixed point (16.16)
#fmt 0
#fmtn "dec" "hex" "fix" ( 0 )
#ffm "%d " "$%h " "%f " ( 0 )
#sbf "%d    $%h" "$%h    %d" "%f    %d" ( 0 )

:fmtname | -- "name"
	'fmtn fmt n>>0 ;
:fmtstr | -- "fmt "
	'ffm fmt n>>0 ;
:fmtcycle | --
	fmt 1+ 3 =? ( drop 0 ) 'fmt ! ;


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
		dup 7 << 'incs + 4 + bul
		1+ ) 2drop ;

:drawside | --
	bg1 .wfill 2 1 flpad fhome
	fTx .Bold "r3repl" .lw .NBold
	fMu 'pname "project %s" sprint .lw
	sstack sdefs slibs ;

|---------------- autocompletado
#pwd * 128
#pn 0
#psel 0 #poff 0
#nc 0
#ncap 0		| 1 = the list reached ncmax, the rest was not collected
#ncmax 1000
#recs 0
#ppool 0 #ppn 0	| names and effects of the project words (z.name uses a shared buffer)
#cp * 8000
#prw * 1536		| 6 rows of 256: name 0, lib 32, effect 96
#pq 0		| 1 = the word starts with ' : the search skips it, accept keeps it
#pnw 16		| width of the name column
#pv 0 #pold 0	| pv = cp holds all the candidates of pprev
#ppq 0
#pprev * 128
#acc * 160
#plib "project"
#phelp "defined in the project"

| candidato = 4 qwords: kind(0 comando/proyecto: eff = args, 1 palabra: eff = efecto) eff libreria nombre
:cadd | name lib eff kind -- ; chelp = its help (kind 1: the line of mhelp.txt, kind 0: the description)
	nc ncmax >=? ( 1 'ncap ! 4drop drop ; ) drop
	nc 6 << recs + dup nc 3 << 'cp + !
	>a a!+ a!+ a!+ a!+ chelp a!+
	1 'nc +! ;

:q | -- 'str ; the text to search (without the ' of an address)
	'pwd pq + ;

:ctadd | e --
	q =pre 0? ( 2drop ; ) drop
	dup e.desc 'chelp !
	dup e.lib over e.arg 0 cadd ;

:gcmd | -- ; the commands (not after ')
	pq 1? ( drop ; ) drop
	'ctab ( dup c@ $ff and 1? drop dup ctadd e.next ) 2drop ;

:m.pre | -- stop
	q wpre 0? ( ; ) drop
	cw cl ce 1 cadd ncap ;

:r.name | rec -- "name"
	24 + @ ;
:r.lib | rec -- "lib"
	16 + @ ;
:r.help | rec -- 'line
	32 + @ ;

|--- text of the help (helptxt.r3: hw.eff hw.desc hw.effab)
:r.effs | rec dst -- ; the effect column: the one of the help, or the computed one
	over @ 0? ( drop swap 8 + @ swap 120 hw.cpy ; ) drop
	0 over c!
	over r.help 1? ( dup pick2 120 hw.eff ) drop
	dup c@ $ff and 1? ( 3drop ; ) drop
	swap 8 + @ hw.effab swap 120 hw.cpy ;

:seldesc | -- 'str ; what the selected word is
	psel 3 << 'cp + @ dup @ 0? ( drop r.help 0? ( drop "" ) ; ) drop
	r.help hw.desc ;

:rcmp | a b -- n ; shorter first (the exact one), then alphabetical
	over count nip over count nip
	- 0? ( drop cmpstr ; ) nip nip ;

:cgt | tmp j -- tmp j 0/1 ; cp[j-1] goes after tmp ?
	dup 0? ( ; ) drop
	dup 1- 3 << 'cp + @ r.name pick2 r.name rcmp
	0? ( drop 0 ; ) +? ( drop 1 ; ) drop 0 ;

:csort | --
	1 ( nc <?
		dup 3 << 'cp + @ over
		( cgt 1? drop
			dup 1- 3 << 'cp + @ over 3 << 'cp + !
			1- )
		drop 3 << 'cp + !
		1+ ) drop ;

:fillrow | k --
	dup 3 << 'cp + @ swap poff - 8 << 'prw +
	over r.name over 31 hw.cpy
	over r.lib over 32 + 63 hw.cpy
	96 + r.effs ;

:peff | kind name -- 'str ; the stack effect of a project word
	swap 2 =? ( 2drop "data" ; ) drop
	m.find -? ( drop "" ; )
	m.eff hw.effab ;

:zadd | i -- ; a definition of the project that starts with the text
	nc ncmax >=? ( 2drop 1 'ncap ! ; ) drop
	dup z.kind 3 >=? ( 2drop ; ) drop
	dup z.name q =pre 0? ( 3drop ; ) drop
	ppn 7 << ppool + swap over strcpy		| i slot
	1 'ppn +!
	over z.kind over peff over 64 + strcpy
	'phelp 'chelp !
	nip dup 'plib swap 64 + 0 cadd ;

:gproj | -- ; the code and data zones of the project
	m.ready z.build 0 'ppn !
	0 ( zn <? dup zadd 1+ ) drop ;

:gather | --
	0 'nc ! 0 'ncap !
	ab[ gcmd gproj 'm.pre scanwords drop ]ba		| cadd uses A: only gather calls it
	csort ;

:hide? | -- 1/0 ; palabras de 1 letra no abren popup (salvo / y .)
	q 1+ c@ $ff and 1? ( drop 0 ; ) drop
	q c@ $ff and $2f =? ( drop 0 ; ) $2e =? ( drop 0 ; ) drop 1 ;

:refill | -- ; llena las filas visibles desde poff
	0 ( pn <? dup poff + fillrow 1+ ) drop ;

:selvis | -- ; mantiene psel dentro de la ventana
	psel poff <? ( psel 'poff ! ) drop
	psel poff pn + >=? ( psel pn - 1+ 'poff ! ) drop
	refill ;

#pwmax 100
:incom? | -- 0/1 ; the cursor is in a comment or in a string
	bxc 0? ( ; ) drop
	bxc 1- 'ba + c@ $ff and
	1 =? ( drop 1 ; ) 2 =? ( drop 1 ; ) drop 0 ;

:namew | -- ; the name column fits the longest name
	10 0 ( nc <? dup 3 << 'cp + @ r.name count nip rot max swap 1+ ) drop
	31 min 'pnw ! ;

:keepone | k rec -- k' ; the record stays if its name has the text; k = records kept
	dup r.name q =pre nip 0? ( 2drop ; ) drop
	over 3 << 'cp + ! 1+ ;

:refilter | -- ; the list of the previous text, only the ones that still match
	0 0 ( nc <? dup 3 << 'cp + @ rot swap keepone swap 1+ ) drop 'nc ! ;

:cached? | -- 0/1 ; the list of the previous text has all the candidates of this one
	pold 0? ( ; ) drop
	ncap 1? ( drop 0 ; ) drop
	ppq pq <>? ( drop 0 ; ) drop
	q 'pprev =pre nip ;

:getlist | --
	cached? 1? ( drop refilter ; ) drop		| filtering keeps the order
	gather ;

:setq | -- ; pq = 1 if the word starts with '
	0 'pq !
	'pwd c@ $ff and $27 =? ( 1 'pq ! ) drop ;

:popup! | --
	pv 'pold ! 0 'pv !
	0 'pn ! 0 'psel ! 0 'poff !
	bx.color incom? 1? ( drop ; ) drop
	bx.word dup bxc swap - pwmax >? ( 2drop ; ) drop
	ab[ 'pwd >a ( bxc <? dup 'bx + c@ ca!+ 1+ ) drop 0 ca! ]ba
	'pwd c@ 0? ( drop ; ) drop
	setq
	q c@ 0? ( drop ; ) drop
	q isNro 1? ( drop ; ) drop
	hide? 1? ( drop ; ) drop
	getlist
	q 'pprev strcpy pq 'ppq ! 1 'pv !
	namew
	nc 6 min py 1- 1 max min 'pn ! refill ;

:accept | --
	pn 0? ( drop ; ) drop
	psel poff - 8 << 'prw +
	pq 0? ( drop bx.accept ; ) drop
	'acc 1+ strcpy $27 'acc c! 'acc bx.accept ;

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

:hint | -- "text" ; the help of the selected word, or what enter does in this mode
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

:drawscr | --
	flx layout
	bg0 fTx .cls
	ntl 0? ( drop draw-home ; ) drop
|:draw-sess	
	1 flxS drawfoot
	cols 2 ptw!
	pl 4 + flxS drawprompt
	sw 1? ( dup 1 1 flPad flxE drawside ) drop
	2 flxN 2 0 flpad drawhead
	flxRest 2 0 flpad drawlines
	drawpopup ;

:frame | -- ; redraw now (during a long operation)
	.cl .hidec tui drawscr .restorec .showc .flush ;

|---------------- guardar el proyecto (core devuelve ok)
:savefail | --
	pro 1? ( drop "not saved: the project file is too big, it was not loaded whole" 4 tl+ ; ) drop
	'ppath "could not save %s  (paths are relative to where r3 runs; mkdir failed?)" sprint 4 tl+ ;

:psave | --
	proj-save 0? ( drop savefail ; ) drop ;

|---------------- evaluacion real
#datsig 0
:tstep | "txt" style --
	tl+ 1 'busy ! frame ;

:tsb | --
	"" 0 tstep ;			| linea en blanco
:tse | "txt" --
	4 tstep tsb ;		| error + blanco
:tsn | "txt" --
	6 tstep tsb ;		| nota + blanco

:stack$ | -- 'str ; stack text in the current format (valid until the next write to here)
	mark
	"[ " ,s
	sn 12 - 0 max ( sn <? dup 3 << 'sstk + @ fmtstr ,print 1+ ) drop
	"]" ,s ,eol
	memsize drop empty ;

:tlx | style -- 0/1 ; the line in lo2 to the transcript if it is not blank
	'lo2 c@ 0? ( nip ; ) drop
	'lo2 swap tl+ 1 ;

:showtxt | adr style max -- n ; lines of the text to the transcript (blank lines are skipped), up to max ; n = lines shown
	-rot swap pick2
	( over c@ $ff and 1? drop
		over lcopy
		pick2 tlx -
		swap nextl swap
		0? ( swap drop 'zero swap ) )
	drop -rot 2drop - ;

:cutbanner | text -- text ; the output of the run without the r3 banner
	dup "r3vm - PHREDA" findstr 1? ( 0 over c! ) drop ;

:showfile | "file" style max -- ; the first lines of a file to the transcript (the memory is only used while it is shown)
	rot mark loadtxt cutbanner
	-rot showtxt drop
	lbig 1? ( lbig "%d bytes: the file is bigger than 1 MB, it is not shown" sprint 4 tl+ ) drop
	empty ;

:outlines | -- ; muestra la salida del programa (mem/repl.log)
	"mem/repl.log" 5 14 showfile ;

:err-where | 'file line -- ; where an error is: your line, a line of the project or another file
	0? ( 2drop ; )
	over "mem/repl.r3" = 0? ( drop swap "in %s  line %d" sprint 6 tstep ; ) drop
	dup inyour? 1? ( nip nip
		gyn 0? ( 2drop "in your line" 6 tstep ; ) drop
		"in your definition  line %d" sprint 6 tstep ; ) drop
	nip 'pname "in project %s  line %d" sprint 6 tstep ;

:show-err | -- ; runtime error (error.log)
	rd-err
	'emsg "error: %s" sprint 4 tstep
	'efile eline err-where ;

:fail | -- 0 ; descarta lo agregado en esta linea
	ninc0 'ninc ! 0 'busy ! tsb 0 ;

:okpaso | -- ; muestra los includes nuevos
	ninc0 ( ninc <?
		dup 7 << 'incs + "include      %s" sprint 3 tstep
		1+ ) drop ;

:prep | -- ok ; kind 1: valida e incluye ; los boots y los includes que faltan los resuelve chk-run con los tokens
	gk
	1 =? ( drop
		ga trim tok drop
		'tk 1+ filexist 0? ( drop "file not found" tse 0 ; ) drop
		'tk inc? 0? ( ninc 31 >=? ( 2drop "include limit reached (31), not added" tse 0 ; ) drop ) drop
		'tk inc+ 1 ; )
	drop 1 ;

|---------------- aviso previo: la linea escribe memoria? (lo calcula replchk con los tokens)
:mw.report | -- ; avisa antes de ejecutar si la linea escribe memoria
	mwflag 0? ( drop ; ) drop
	mark
	"memory      writes: " ,s
	'mwmb ( mwmb> <? dup ,s " " ,s >>0 ) drop
	"(kept between lines)" ,s ,eol
	memsize drop empty
	6 tstep ;

:show-chk | -- ; compile error found by replchk (nothing was run)
	'ckmsg "error: %s" sprint 4 tstep
	'ckfile ckline err-where ;

#mtx * 128
:mdef | i -- 'str ; defined word: its effect and if it writes memory
	dup m.eff effstr over m.name
	"defined      %s  ( %s )" sprint 'mtx strcpy
	m.writes? 1? ( drop 'mtx "%s  (writes memory)" sprint ; ) drop
	'mtx ;

:mredef | i -- ; warns if the name was already defined in the project
	dup m.prev -? ( 2drop ; )
	m.line swap m.name "warning      %s was already defined (line %d)" sprint 6 tstep ;

:trline | i -- ; one exit: word and stack (mem/repl.trc)
	ab[ 80 * 'trbuf 16 + + >a
	mark "exit         " ,s
	a@+ trname ,s
	"  [ " ,s
	a@+ dup 8 >? ( ".. " ,s ) drop 8 min
	( 1? 1- a@+ "%d " ,print ) drop
	"]" ,s ,eol ]ba
	memsize drop empty
	6 tstep ;

:show-trace | -- ; the stack at the exit of each project word of the run
	"mem/repl.trc" filexist 0? ( drop ; ) drop
	'trbuf "mem/repl.trc" load drop
	'trbuf @
	0 ( over 30 min <? dup trline 1+ ) drop
	30 >? ( dup 30 - "...          %d more exits" sprint 3 tstep ) drop
	'trbuf 8 + @ 1? ( dup "...          %d exits not recorded (limit)" sprint 3 tstep ) drop ;

:datacheck | -- ; the data does not survive a change of code
	codesig datsig =? ( drop ; ) 'datsig !
	"mem/repl.dat" fsize 9 <? ( drop ; ) drop	| 8 bytes = rdini alone
	data-clear "data reset   the code changed: variables have their initial value" 6 tstep ;

:full? | -- 0/1 ; the new definition or comment does not fit in the project text
	gk 2 <? ( drop 0 ; ) drop
	ga count nip ga crn 2* + defs> + defs - $1d000 >? ( drop 1 ; ) drop 0 ;

:noresult | -- ; the run did not leave the stack
	tms 19900 >? ( drop "stopped: time limit of 20 s (endless loop?)" 4 tstep ; ) drop
	"r3 did not produce the stack dump (the program crashed)" 4 tstep
	"(big data needs a |MEM n line in the project)" 6 tstep ;

|---------------- an address does not survive to the next line (it is another process)
#sn0 0
:quoted? | adr -- 0/1 ; the line has a string or a 'word (before a comment)
	( c@+ $ff and 1?
		34 =? ( 2drop 1 ; ) 39 =? ( 2drop 1 ; ) 124 =? ( 2drop 0 ; )
		drop ) nip ;

:addr-warn | -- ; heuristic: the line has a string or a 'word and the stack grew
	sn sn0 <=? ( drop ; ) drop
	ga quoted? 0? ( drop ; ) drop
	"warning      an address left on the stack may not be valid on the next line" 6 tstep ;

:real-eval | adr -- ok
	m.ready
	dup 'ga ! lkind 'gk !
	full? 1? ( drop "the project text is full" tse 0 ; ) drop
	gk 3 =? ( drop ga defs+n z.norm drop psave 1 ; ) drop
	ninc 'ninc0 !
	prep 0? ( ; ) drop
	ga gk gen-src
	chk-run
	1 =? ( drop show-chk fail ; )
	2 =? ( drop 'ckmsg "stack underflow: %s" sprint 4 tstep fail ; )
	3 =? ( drop 'ckmsg tse fail ; )
	drop
	gk 0? ( mw.report ) drop
	"mem/repl.trc" delete
	chk-gen 0? ( drop "the program could not be generated from the tokens" tse fail ; ) drop
	datacheck
	sn 'sn0 !
	do-run
	"error.log" filexist 1? ( drop show-err fail ; ) drop
	readdump
	2 =? ( drop noresult outlines fail ; )
	3 =? ( drop "stack underflow: the line consumes more values than available" 4 tstep outlines fail ; )
	4 =? ( drop "stack too large (more than 255 values)" 4 tstep outlines fail ; )
	drop
	okpaso
	gk 0? ( trace 1? ( show-trace ) drop ) drop
	outlines
	gk 2 =? (
		m.count defs-mark ga defs+n m.ready
		( m.count <? dup mdef 3 tstep dup mredef 1+ ) drop
		defs-fmt z.norm drop ) drop
	gk 0 <>? ( psave ) drop
	ninc ninc0 <>? ( psave ) drop
	0 'busy !
	gk 0? ( stack$ 5 tstep addr-warn ) drop
	tsb 1 ;

|---------------- comandos
#cb * 256
:cput | str w -- ; copia str en A y rellena con espacios hasta w
	over count nip - 0 max swap
	a> strcpyl 1- >a
	( 1? 1- 32 ca!+ ) drop ;

:cmdstr | e -- 'str ; columnas alineadas: comando, argumentos, descripcion
	ab[ 'cb >a
	dup 9 cput dup e.arg 15 cput
	e.desc a> strcpy ]ba 'cb ;

:helpline | e --
	cmdstr 8 tl+ ;

:cmd-help | arg --
	drop "Commands" 7 tl+
	'ctab ( dup c@ $ff and 1? drop dup helpline e.next ) 2drop
	lnb ;

#carg 0 #ntk 0

:wline | e --
	cmdstr 8 tstep ;

:wtry | e --
	dup carg findstri 0? ( 2drop ; ) drop
	1 'ntk +!
	ntk 12 >? ( 2drop ; ) drop
	wline ;

:libline | -- 0
	ce effstr cl cw "%s  ^%s  %s" sprint 8 tstep 0 ;

:m.wlib | -- stop
	carg wsub 0? ( ; ) drop
	1 'ntk +!
	ntk 12 >? ( drop 1 ; ) drop
	libline ;

:cmd-words | arg --
	trim 'carg !
	carg c@ 0? ( drop
		"base + mlibs.r3 libraries  -  /lib word  shows the include" 6 tstep
		"/words dup   to search" 6 tstep
		tsb ; ) drop
	0 'ntk !
	'ctab ( dup c@ $ff and 1? drop dup wtry e.next ) 2drop
	'm.wlib scanwords drop
	ntk 0? ( "no results" 6 tstep ) drop
	ntk 12 >? ( "..." 6 tstep ) drop
	tsb ;

:arg1 | arg -- c ; the first word of the arguments goes to 'tk, c = its first char
	trim tok drop 'tk c@ $ff and ;

:m.libline | -- stop
	'tk wis 0? ( ; ) drop
	libline ;

:cmd-lib | arg --
	arg1 0? ( drop "usage: /lib word" 6 tstep ; ) drop
	'tk wfind
	0? ( "not found in base or mlibs.r3" 4 tstep )
	1 =? ( ce effstr 'tk "%s  base  %s  -  no include needed" sprint 8 tstep )
	2 =? ( 'm.libline scanwords drop )
	drop tsb ;

#srcmax 256
:src-all | -- ; all the definitions, up to srcmax lines
	defs 6 srcmax showtxt
	0? ( "(no definitions)" 6 tl+ ) drop
	defl srcmax >? ( defl srcmax - "...  %d more lines" sprint 6 tl+ ) drop
	lnb ;

:zone-show | i -- ; the lines of zone i (the text is cut for a moment at its end)
	dup z.adr swap z.len over +
	dup c@ $ff and >r 0 over c!
	swap 6 srcmax showtxt drop
	r> swap c! lnb ;

|---------------- zones: /list /redef /del /format and the replacement of a zone
#bdl 0		| lines of the project text in the backup

:defs-backup | -- adr ; a copy of the text of the project (the caller does mark before and empty after)
	defl 'bdl ! here defs ,s 0 ,c ;

:defs-restore | adr -- ; the text of the project is the copy again
	dup count 1+ defs -rot cmove
	count nip defs + 'defs> !
	bdl 'defl ! 1 'mdirty ! ;

:zline | l -- i ; last zone that starts at or before the line l of the project text (-1 none)
	zn ( 1? 1- dup z.line pick2 <=? ( drop nip ; ) drop ) 2drop -1 ;

:zerr | -- ; why the model does not accept the project
	m.errmsg "the project would not compile: %s" sprint tse
	m.errline ghead - 1- zline -? ( drop ; )
	dup z.name swap 1+ "in zone %d  %s" sprint 4 tl+ lnb ;

:zok | i -- i/-1
	-? ( drop -1 ; ) zn >=? ( drop -1 ; ) ;

:zlast | -- i ; the last code or data zone
	zn ( 1? 1- dup z.kind 3 <? ( drop ; ) drop ) drop -1 ;

:zarg | -- i ; the zone of the argument in 'tk: a number of /list, a name, nothing = the last one (-1 = none)
	'tk c@ $ff and 0? ( drop zlast ; ) drop
	'tk isNro 1? ( drop 'tk str>nro nip 1- zok ; ) drop
	'tk z.find ;

:kch | kind -- "mark"
	1 =? ( drop ":" ; ) 2 =? ( drop "#" ; ) 3 =? ( drop "|" ; ) drop "-" ;

:zmatch? | i -- 0/1 ; the name has the text of the argument
	'tk c@ $ff and 0? ( 2drop 1 ; ) drop
	z.name 'tk findstr 1? ( drop 1 ; ) drop 0 ;

:zrow | i --
	dup z.nl swap dup z.name swap dup z.kind kch swap 1+
	"%d  %s  %s   (%d)" sprint 6 tl+ ;

:zshow | cnt i -- cnt' i ; one zone of the list: cnt = zones that match so far (only 60 are shown)
	dup zmatch? 0? ( drop ; ) drop
	swap 1+ swap
	over 60 >? ( drop ; ) drop
	dup zrow ;

:cmd-list | arg --
	arg1 drop z.build
	0 0 ( zn <? zshow 1+ ) drop			| cnt
	0? ( "(no zones)" 6 tl+ )
	60 >? ( dup 60 - "...  %d more" sprint 6 tl+ )
	drop lnb ;

:cmd-redef | arg -- ; a zone goes to the box, to replace it when the box is taken
	arg1 drop z.build zarg
	-? ( drop "no such zone  -  see /list" lne ; )
	dup bx.zone
	dup z.name over 1+ "zone %d  %s  is in the box  -  enter takes it, esc cancels" sprint 6 tl+ drop
	lnb ;

:cmd-del | arg --
	arg1 0? ( drop "usage: /del word|n" lne ; ) drop
	z.build zarg
	-? ( drop "no such zone  -  see /list" lne ; )
	dup z.name 'tk strcpy
	proj-bak mark defs-backup swap z.delete drop
	m.ready m.ok 0? ( drop zerr defs-restore empty "not deleted" lne ; ) 2drop
	empty psave
	'tk "deleted  %s" sprint 6 tl+ lnb ;

:cmd-format | arg -- ; the code of the project is formatted and the zones are separated by a blank line
	drop proj-bak mark defs-backup
	defs-fmt-all
	m.ready m.ok 0? ( drop zerr defs-restore empty "not formatted" lne ; ) 2drop
	empty psave
	z.build zn "formatted  %d zones" sprint 6 tl+ lnb ;

:rz-commit | -- ok ; the text of the box replaces the zone bxrz
	z.build bxrz zn >=? ( drop "the zone is not there any more" lne 0 ; ) drop
	proj-bak mark defs-backup
	bxrz bx.out z.replace 0? ( drop defs-restore empty "the text of the project is full" lne 0 ; ) drop
	m.ready m.ok 0? ( drop zerr defs-restore empty 0 ; ) drop
	z.build bxrz fmt-zone z.norm drop
	drop empty psave m.ready
	bxrz z.name m.find -? ( drop "replaced" 6 tl+ lnb 1 ; )
	dup m.eff effstr over m.name "replaced  %s  ( %s )" sprint 6 tl+ drop lnb 1 ;

:cmd-src | arg -- ; /src: the definitions of the project ; /src word: only that one
	arg1 0? ( drop src-all ; ) drop
	z.build 'tk z.find -? ( drop "word not found in the project" lne ; )
	zone-show ;

:cmd-clear | arg --
	drop 0 'ntl ! tp 'tp> ! 0 'scroll ! ;

#rdok 0
:resetdlg | -- ; dialogo de confirmacion (tui.r3: tuDlg + onTui)
	"Reset" 56 8 tuDlg
	fcr
	'pname "Empties stack, data and ALL the code of %s" sprint .cw
	'pname "(a copy is kept in %s.r3.bak)" sprint fMu .cw fTx
	fcr
	1 flxS fhome
	fMu "[ENTER] reset     [ESC] cancel" .cw
	flxRest
	tuDlgEnd
	uikey
	[esc] =? ( tuiexit )
	$d =? ( 1 'rdok ! tuiexit )
	drop ;

:cmd-reset | arg -- ; vacia todo: pila, datos y codigo del proyecto (pide confirmacion)
	drop 0 'rdok ! frame 'resetdlg onTui
	rdok 0? ( drop "reset cancelled" tsn ; ) drop
	proj-bak
	0 'sn ! data-clear proj-clear 0 'ninc0 ! psave
	'pname "stack, data and code cleared  (backup: %s.r3.bak)" sprint tsn ;

|---------------- comandos de proyecto
#ofile * 256

:switched | -- ; despues de cambiar de proyecto
	0 'sn ! data-clear proj-remember ;

:pinfo | --
	m.ready
	m.count ninc 'pname "project %s  -  %d includes, %d definitions" sprint 6 tl+
	m.ok 0? ( drop m.errline m.errmsg "the project does not compile: %s  (line %d)" sprint 4 tl+ 0 ) drop
	m.boots 1? ( dup 0 m.bootline swap "%d boot word(s) ignored when running  (first at line %d)" sprint 6 tl+ ) drop
	lnb ;

:ls-proj | --
|WIN|	"cmd /c ""dir /b repl\proj > mem/repl.ls 2>nul"""
|LIN|	"ls -1 repl/proj > mem/repl.ls 2>/dev/null"
|MAC|	"ls -1 repl/proj > mem/repl.ls 2>/dev/null"
|RPI|	"ls -1 repl/proj > mem/repl.ls 2>/dev/null"
|HAI|	"ls -1 repl/proj > mem/repl.ls 2>/dev/null"
	sys ;

:cmd-proj | arg --
	drop "Projects" 7 tl+
	ls-proj
	"mem/repl.ls" 8 14 showfile
	'pname "current: %s" sprint 6 tl+
	lnb ;

:cmd-save | arg --
	drop proj-save 0? ( drop savefail lnb ; ) drop
	'ppath "saved to %s" sprint 6 tl+
	lnb ;

:proj? | -- 0/1 ; existe el proyecto 'tk
	'tk 'tk 'pdir "%s%s/%s.r3" sprint filexist ;

:cmd-new | arg --
	trim tok drop
	'tk namecheck 0? ( drop "invalid name (a-z 0-9 _ -, up to 30)" lne ; ) drop
	proj? 1? ( drop "already exists: /load name" lne ; ) drop
	'tk setproj mkproj proj-clear psave switched
	pinfo ;

:cmd-load | arg --
	arg1 0? ( drop 0 cmd-proj ; ) drop
	proj? 0? ( drop "no such project (/proj lists them)" lne ; ) drop
	'tk setproj proj-load drop switched
	pinfo ;

:tryf | "fmt" -- 0/1 ; prueba una ruta candidata para 'tk
	'tk swap sprint
	dup filexist 0? ( 2drop 0 ; ) drop
	".r3" =pos 0? ( 2drop 0 ; ) drop
	'ofile strcpy 1 ;

:resolve | arg -- 0/1 ; 'ofile = archivo .r3 encontrado
	arg1 0? ( drop 0 ; ) drop
	"%s" tryf 1? ( ; ) drop
	"r3/%s" tryf 1? ( ; ) drop
	"%s.r3" tryf 1? ( ; ) drop
	"r3/%s.r3" tryf ;

:projbase | -- ; 'tk = nombre del archivo sin ruta ni .r3
	'ofile dup ( c@+ $ff and 1? $2f =? ( rot drop over swap ) $5c =? ( rot drop over swap ) drop ) 2drop
	'tk strcpy
	'tk ".r3" findstr dup 1? ( 0 over c! ) 2drop
	'tk sanit ;

#odir * 256
#onm * 64
#oinc * 256

:dirof | -- ; 'odir = the folder of 'ofile
	'ofile 'odir strcpy
	0 'odir ( c@+ $ff and 1? $2f =? ( rot drop over 1- -rot ) $5c =? ( rot drop over 1- -rot ) drop ) 2drop
	0? ( 'odir + ) 0 swap c! ;

:reinc | i -- ; "^./x" is relative to the folder of the file that is opened
	7 << 'incs +
	dup "^./" =pre nip 0? ( 2drop ; ) drop
	dup 3 + 'odir "^%s/%s" sprint 'oinc strcpy
	'oinc swap strcpy ;

:fixincs | --
	dirof 0 ( ninc <? dup reinc 1+ ) drop ;

:cmd-open | arg --
	resolve 0? ( drop "file not found (/find text)" lne ; ) drop
	projbase
	'tk namecheck 0? ( drop "invalid project name" lne ; ) drop
	proj? 1? ( drop "a project with that name already exists (/load)" lne ; ) drop
	'tk 'onm strcpy
	mark 'ofile loadtxt proj-parse empty
	lbig pro or 1? ( drop proj-load drop "the file is too big for the REPL, not opened" lne ; ) drop
	fixincs
	'onm setproj mkproj
	psave switched
	'ofile "base code: %s" sprint 6 tl+
	pinfo ;

:cmd-find | arg --
	arg1 0? ( drop "usage: /find text" lnn ; ) drop
	'tk findcheck 0? ( drop "only letters, digits, _ - ." lne ; ) drop
	'tk
|WIN|	"cmd /c ""dir /s /b r3\*%s*.r3 > mem/repl.ls 2>nul"""
|LIN|	"find r3 -iname ""*%s*.r3"" | sort > mem/repl.ls 2>/dev/null"
|MAC|	"find r3 -iname ""*%s*.r3"" | sort > mem/repl.ls 2>/dev/null"
|RPI|	"find r3 -iname ""*%s*.r3"" | sort > mem/repl.ls 2>/dev/null"
|HAI|	"find r3 -iname ""*%s*.r3"" | sort > mem/repl.ls 2>/dev/null"
	sprint sys
	"mem/repl.ls" fsize 0? ( drop "no results" lnn ; ) drop
	"mem/repl.ls" 8 14 showfile
	"/open path   opens it as a project" 6 tl+
	lnb ;

:runerr | -- ; muestra error.log como main.r3
	"error.log" filexist 0? ( drop ; ) drop
	.cr .bred .white " * ERROR * " .write .reset .cr
	mark "error.log" loadtxt .write empty .cr
	"error.log" delete ;

:cmd-run | arg --
	drop psave
	.masb .reset .cls .flush
	'ppath r3run
	.reterm
	runerr
	.cr " -- done, press any key --" .write .flush
	waitkey
	.alsb .flush
	"project launched" lnn ;

:cmd-edit | arg --
	drop psave
	'ppath 'menubuf strcpy
	'menubuf 1024 "mem/menu.mem" save
	.masb .flush
	"r3/d4/r3ide.r3" r3run
	.reterm .alsb .flush
	proj-load drop data-clear
	pinfo ;

#hname * 32

:hook-show | --
	z.build 'hname z.find -? ( drop "(none)" 6 tl+ ; )
	zone-show ;

:hook-del | -- ; every definition of the hook, as a whole zone
	( z.build 'hname z.find +? z.delete drop ) drop ;

:hook-check | -- ok ; compiles the project (no hooks, no line) to validate it
	gen-proj
	chk-run 0? ( drop 1 ; ) drop
	show-chk 0 ;

:hook-cmd | arg "name" -- ; /init and /done: one-line hook definition in the project
	'hname strcpy
	trim
	dup c@ 0? ( 2drop hook-show lnb ; ) drop
	"off" over = 1? ( 2drop proj-bak hook-del psave "hook removed" lnn ; ) drop
	ninc 'ninc0 !
	proj-bak mark defs-backup swap
	hook-del
	'hname ":%s %s ;" sprint 'lo2 strcpy
	'lo2 defs+
	hook-check 0? ( drop defs-restore empty ninc0 'ninc ! "hook rejected" lnn ; ) drop
	drop empty psave hook-show lnb ;

:showfmt | --
	fmtname "format: %s" sprint 6 tl+
	stack$ 5 tl+
	lnb ;

:fmtidx | -- i ; the format named in 'tk (dec hex fix), -1 = none
	0 ( 3 <? dup 'fmtn swap n>>0 'tk swap =pre nip 1? ( drop ; ) drop 1+ ) drop -1 ;

:cmd-fmt | arg --
	arg1 0? ( drop fmtcycle showfmt ; ) drop
	fmtidx -? ( drop "usage: /fmt dec|hex|fix" lne ; )
	'fmt ! showfmt ;

:cmd-term | arg -- ; shows the output terminal of the last run (raw, in the normal screen)
	drop mark "mem/repl.log" loadtxt cutbanner
	.masb .reset .cls .flush
	dup c@ 0? ( " (no output yet)" .write ) drop
	lbig 1? ( " (bigger than 1 MB, not shown: mem/repl.log)" .write ) drop
	.write
	.cr .cr " -- end of output, press any key --" .write .flush
	waitkey
	.alsb .flush empty ;

:trace-msg | --
	trace 1? ( drop "trace on   -  stack at the exit of each project word, shown after the run" 5 tstep tsb ; ) drop
	"trace off" 5 tstep tsb ;

:cmd-trace | arg --
	arg1 0? ( drop trace 1 xor 'trace ! trace-msg ; ) drop
	"on" 'tk = 1? ( drop 1 'trace ! trace-msg ; ) drop
	"off" 'tk = 1? ( drop 0 'trace ! trace-msg ; ) drop
	"usage: /trace on|off" lne ;

:cmd-stack | arg --
	drop stack$ 5 tstep tsb ;

:cmd-undo | arg --
	drop proj-undo 0? ( drop "nothing to undo" lne ; ) drop
	"undone  (/undo again redoes it)" lnn ;

:cmd-init | arg --
	"repl-init" hook-cmd ;

:cmd-done | arg --
	"repl-done" hook-cmd ;

:cmd-exit | arg --
	drop tuiexit ;

| name and word together: the order does not matter
#cmdv
"/stack" 'cmd-stack
"/fmt" 'cmd-fmt
"/term" 'cmd-term
"/src" 'cmd-src
"/list" 'cmd-list
"/redef" 'cmd-redef
"/del" 'cmd-del
"/format" 'cmd-format
"/trace" 'cmd-trace
"/clear" 'cmd-clear
"/reset" 'cmd-reset
"/save" 'cmd-save
"/new" 'cmd-new
"/load" 'cmd-load
"/proj" 'cmd-proj
"/open" 'cmd-open
"/find" 'cmd-find
"/edit" 'cmd-edit
"/run" 'cmd-run
"/init" 'cmd-init
"/done" 'cmd-done
"/help" 'cmd-help
"/words" 'cmd-words
"/lib" 'cmd-lib
"/exit" 'cmd-exit
"/undo" 'cmd-undo
( 0 )

:docmd | adr -- ; the command goes to its word with the rest of the line
	'cmdv
	( dup c@ $ff and 1? drop
		dup pick2 = 1? ( drop >>0 @ swap >>sp swap ex ; ) drop
		>>0 8 + )
	3drop "unknown command  -  /help" tse ;

|---------------- historial (no se guarda con el proyecto)
#hist * 8192
#hcnt 0 #hp 0

:hslot | n -- adr
	31 and 8 << 'hist + ;

:hist+ | str --
	hcnt hslot strcpy 1 'hcnt +! 0 'hp ! ;

:hist-save | --
	mark
	hcnt 32 - 0 max ( hcnt <? dup hslot ,s ,nl 1+ ) drop
	"mem/repl.hist" savemem
	empty ;

:hist-load | --
	mark "mem/repl.hist" loadtxt
	( dup c@ $ff and 1? drop
		dup lcopy
		'lo2 255 + 0 swap c!
		'lo2 c@ 1? ( 'lo2 hist+ ) drop
		nextl )
	2drop empty 0 'hp ! ;

:hup | -- ; recorre el historial hacia atras
	hp 1+ dup hcnt >? ( 2drop ; ) drop
	dup 32 >? ( 2drop ; ) drop
	dup 'hp !
	hcnt swap - hslot bx.set popup! ;

:hdn | --
	hp 0? ( drop ; ) drop
	hp 1- dup 'hp !
	0? ( drop bx.clear popup! ; )
	hcnt swap - hslot bx.set popup! ;

:proj-boot | -- ; abre el ultimo proyecto (o scratch)
	'tk mark "mem/repl.last" loadtxt trim copynom empty
	'tk namecheck 0? ( "scratch" 'tk strcpy ) drop
	'tk setproj proj-ensure 0? ( savefail ) drop proj-load drop proj-remember
	hist-load ;

|---------------- entrada de teclado
:fin | --
	0 'busy ! popup! ;

|---------------- the box: enter takes it, ctrl+j new line
:echo-box | -- ; the lines of the box to the transcript
	1 'bx ( dup c@ $ff and 1? drop
		dup lcopy 'lo2 c@ 1? ( 'lo2 pick3 tl+p drop rot drop 9 -rot ) drop
		nextl ) 3drop ;

:hist-box | -- ; the first line goes to the history
	'bx lcopy 'lo2 255 + 0 swap c! 'lo2 hist+ hist-save ;

:lead | s -- n ; spaces at the start of the line s
	0 swap ( dup 'bx + c@ $ff and 32 =? drop swap 1+ swap 1+ ) 2drop ;

:spaces | n --
	( 1? 1- 32 bx.ins ) drop ;

:indent | -- ; the new line has the indentation of the line above (2 spaces under a : line)
	bxc 1- bx.ls
	dup 'bx + c@ $ff and $3a =? ( 2drop 2 spaces ; ) drop
	lead spaces ;

:nlin | -- ; new line
	10 bx.ins indent popup! ;

:take | -- ; the box is a line to run or a new zone
	bx.mode 1 =? ( hist-box ) 5 =? ( hist-box ) drop
	echo-box
	bx.out dup c@ $ff and $2f =? ( drop bx.clear docmd ; ) drop
	real-eval 0? ( bx.mode 1 =? ( bx.clear ) 5 =? ( bx.clear ) drop ) 1? ( bx.clear ) drop ;

:unclosed | -- "msg" ; in a line or a data the compiler would report it in another place
	bx.first c@ $ff and $2f =? ( drop 0 ; ) drop
	bx.mode 1 =? ( drop bx.open ; ) 3 =? ( drop bx.open ; ) drop 0 ;

:submit | --
	bx.mode 0? ( drop ; ) drop
	unclosed 1? ( tse ; ) drop
	0 'scroll !
	bxrz 0 >=? ( drop rz-commit 1? ( bx.clear ) drop fin ; ) drop
	bx.mode 2 =? ( drop bx.complete? 0? ( drop bx.err tse ; ) ) drop
	take fin ;

:kenter | -- ; a line is taken at once, a zone when it is complete and the cursor is at its end
	bx.mode 0? ( drop ; ) 1 =? ( drop submit ; ) 5 =? ( drop submit ; ) drop
	bxc bx.len <? ( drop nlin ; ) drop
	bx.complete? 1? ( drop submit ; ) drop
	'bx bxc + 1- c@ $ff and 10 =? ( drop submit ; ) drop
	nlin ;

:kup | --
	pn 1? ( drop psel 1- 0 max 'psel ! selvis ; ) drop
	bx.up 1? ( drop popup! ; ) drop
	bx.nl 1 =? ( drop bxrz -? ( drop hup ; ) ) drop ;

:kdn | --
	pn 1? ( drop psel 1+ nc 1- min 'psel ! selvis ; ) drop
	bx.down 1? ( drop popup! ; ) drop
	bx.nl 1 =? ( drop bxrz -? ( drop hdn ; ) ) drop ;

:ktab | --
	pn 1? ( drop accept popup! ; ) drop
	32 bx.ins 32 bx.ins popup! ;

:kesc | --
	pn 1? ( drop 0 'pn ! ; ) drop
	bx.len 1? ( drop bxrz 0 >=? ( drop "redefinition canceled" lnn 0 ) drop bx.clear popup! ; ) drop
	tuiexit ;

:clampscroll | --
	scroll ntl rows 7 - pl - - 0 max min 0 max 'scroll ! ;

:onkey | -- ; the key (uiKey) goes to its action
	uiKey
	12 =? ( drop 0 cmd-clear ; )
	6 =? ( drop fmtcycle ; )
	20 =? ( drop 0 cmd-term ; )
	10 =? ( drop nlin ; )
	[enter] =? ( drop kenter ; )
	[back] =? ( drop bx.back popup! ; )
	[del] =? ( drop bx.del popup! ; )
	[le] =? ( drop bx.left popup! ; )
	[ri] =? ( drop bx.right popup! ; )
	[home] =? ( drop bx.home popup! ; )
	[end] =? ( drop bx.end popup! ; )
	[tab] =? ( drop ktab ; )
	[up] =? ( drop kup ; )
	[dn] =? ( drop kdn ; )
	[pgup] =? ( drop 5 'scroll +! clampscroll ; )
	[pgdn] =? ( drop -5 'scroll +! clampscroll ; )
	32 126 in? ( bx.ins popup! ; )
	$3 =? ( 1+ ) $4 =? ( tuiexit ) | ctrl+c +d
	[esc] =? ( drop kesc ; )
	drop ;

|---------------- pantalla (tui): tecla -> dibujo
:replscr | --
	onkey drawscr ;

:initmem | -- ; big buffers (>8192) are reserved in the boot: tp recs ppool
	here
	dup 'tp ! $20000 +
	dup 'recs ! 65536 +
	dup 'ppool ! 131072 +
	'here !
	tp 'tp> ! ;

:main | --
	core-init m.init initmem hw.load drop
	0 'fparen ! bx.clear
	data-clear proj-boot
	.alsb
	'replscr onTui 
	.masb .showc .Reset .flush ;

: main ;
