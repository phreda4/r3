| r3logo: Logo console on the rcodevm
| RIMM interface (rimmsdl, rimmwid, rimmedit, rimmfile)
| PHREDA 2026
|
|  - code editor (rimmedit) with the program; F5 runs it
|  - command line: runs on top of the program words
|  - canvas with the turtle; adjustable speed
|  - open / save scripts (folder r3/r3vm/logo)
|
| Screen (1280x740)
|   top bar    [Run][Stop][Clear]  speed ...  [New][Save][Help]
|   left       canvas, command line, log
|   right      Open / Save as fields, editor (and the help below it)
|   bottom     status bar: message, file, turtle position
|
| Sections: layout, state, texts, messages, actions, command line, files,
|           log, help, gui, main
|-------------------------
^r3/lib/str.r3
^r3/lib/mem.r3
^r3/lib/gui/rimmsdl.r3
^r3/lib/gui/rimmwid.r3
^r3/lib/gui/rimmfile.r3
^r3/lib/gui/rimmedit.r3
^./logo-turtle.r3

|------------------- layout (window 1280x740)
:winw 1280 ;
:winh 740 ;
:mg 8 ;							| outer margin
:topy 6 ;						| top bar
:toph 30 ;
:cvx mg ;						| canvas corner
:cvy 44 ;
:lcw lgwid ;					| left column = canvas width
:cmdy cvy lghei + 6 + ;			| command line
:cmdh 28 ;
:logy cmdy cmdh + 4 + ;			| log
:staty winh 24 - ;				| status bar
:logh staty 6 - logy - ;
:rcx cvx lcw + 12 + ;			| right column
:rcw winw rcx - mg - ;
:filey cvy ;					| Open / Save as fields
:fileh 60 ;
:edy filey fileh + 8 + ;		| editor (and help) area
:edh staty 4 - edy - ;
:edsplit 290 ;					| editor height while the help is open
:helpy edy edsplit + 6 + ;
:helph edh edsplit - 6 - ;

|------------------- state
#fmono #fmain

#dirlogo "r3/r3vm/logo/"
#fopen * 1024 #fopen0 * 1024	| "Open" field and its previous value
#fsave * 1024 #fsave0 * 1024	| "Save as" field and its previous value
#cmd * 256 #lastcmd * 256		| command line and the previous command
#msg * 192 #msgerr 0			| status message, 1 = error
#prevrun 0						| last state of the run, to see changes
#help 0 #hline 0				| help open, first visible line
#helptxt * 8192 #hn 0			| help text and its number of lines
#lline * 256					| one line of text for a label

|------------------- texts
#template "| r3logo: draw with the turtle
| F5 runs the program. The start word is  : ... ;
| Help: Help button or F1

: $64a240 color 3 size
	36 ( 1? 1 -
		100 fd 170 rt
		) drop
	;
"

#helpsrc "r3logo - drawing words
r3forth syntax: arguments go before the word.

MOVEMENT
fd ( n -- )            move forward n steps
bk ( n -- )            move back n steps
rt ( degrees -- )      turn right
lt ( degrees -- )      turn left
home                   go to the center (heading 0)
setpos ( x y -- )      go to x y
setx sety ( n -- )     set one coordinate
seth ( degrees -- )    set the heading
xcor ycor ( -- n )     position
heading ( -- degrees )
towards ( x y -- degrees )  heading towards x y

PEN AND COLOR
pu pd                  pen up / pen down
color ( $RRGGBB -- )   ex: $ff0000 color
pc ( 0..15 -- )        16 color palette:
   0 black 1 blue 2 green 3 cyan 4 red 5 magenta
   6 yellow 7 white 8 brown 9 tan 10 dark green
   11 aqua 12 salmon 13 purple 14 orange 15 gray
rgb ( r g b -- )       color, 0..255 each
size ( n -- )          pen size
bg ( $RRGGBB -- )      background color

DRAWING
cs                     clear all and go to the center
clean                  clear the drawing
ht st                  hide / show the turtle
circle ( r -- )        circle centered on the turtle
disc ( r -- )          filled circle
dot                    draw a dot
label ( ""text"" -- )      write a text

AUXILIARY
print ( ""text"" -- )      write to the console
printn ( n -- )        write a number
wait ( ms -- )         pause
rand ( n -- r )        random from 0 to n-1
sin cos ( degrees -- fix )  fixed point, 1.0 = 65536
*. /. fix. int.        fixed point math

PROGRAM
Everything else is r3forth: words with : name ... ;
and loops with ( ) :
   4 ( 1? 1 - 100 fd 90 rt ) drop
The program ends with the start word:  : ... ;
Examples in the folder r3/r3vm/logo

COMMAND LINE
Type a command and Enter: it uses the program words.
Ex:  100 fd 90 rt        $ff0000 color 50 circle
Up arrow: repeat the last command.
Clear log empties the console log.

TOP BAR
Run, Stop, Clear: run the program, stop it, clear the canvas.
Speed: commands drawn per frame (0 = no limit).
New, Save: new program, save the current file.
Open and Save as (right panel): click a field to pick a file.

KEYS
F5 run   F6 stop   F7 clear   F8 clear log   F2 save   F1 help   Esc quit
"

|------------------- messages
:setmsg | "text" err --
	'msgerr ! 'msg strcpy ;

:markerr | -- ; marks the error in the editor
	clearmark
	lgepos dup 0 <? ( 2drop ; ) lgulen >? ( 2drop ; ) drop
	fuente + 'fuente> !
	fuente> $700ffff addsrcmark ;

:showerr | err --
	lg.errmsg dup "Error: %s" sprint lg.say 1 setmsg markerr ;

:onrun | state --
	1 =? ( drop "Running" 0 setmsg ; )
	2 =? ( drop "Finished" 0 setmsg ; )
	3 =? ( drop lgerr showerr ; )
	drop ;

|------------------- actions (buttons and keys)
:runprog
	clearmark 0 'prevrun !
	fuente "" lg.compile drop ;

:stopprog
	lg.stop clearmark "Stopped" 0 setmsg ;

:clearcv
	lg.clear lg.reset ;

:clearlog
	lg.sayclr ;

:helptg
	help 1 xor 'help ! ;

|------------------- command line
:cmdini | -- ; cursor at the end of the text (pad.reset leaves only the address)
	'cmd 256 pad.reset drop ;

:cmdok | --
	'cmd 'lastcmd strcpy 0 'cmd c! cmdini ;

:cmderr | err --
	3 'prevrun ! lg.errmsg "Error: %s" sprint lg.say ;

:cmdgo | -- ; compiles the command alone
	"" 'cmd lg.compile
	0? ( drop cmdok ; )
	cmderr ;

:runcmd | --
	'cmd c@ 0? ( drop ; ) drop
	'cmd "> %s" sprint lg.say
	fuente 'cmd lg.compile
	0? ( drop cmdok ; )
	drop lgepos lgulen <? ( drop
		"(the editor program has errors: ignored)" lg.say cmdgo ; ) drop
	lgerr cmderr ;

:cmdkeys | -- ; keys while the command line has the focus
	sdlkey
	<ret> =? ( runcmd )
	<up> =? ( 'lastcmd 'cmd strcpy cmdini )
	drop ;

|------------------- files
:curfile | "path" -- ; this is the current file in the editor and in both fields
	dup 'edfilename strcpy
	dup 'fsave0 strcpy dup 'fsave strcpy
	dup 'fopen0 strcpy 'fopen strcpy ;

:savefile | "path" --
	mark
	fuente >a ( ca@+ 1? 13 =? ( ,c 10 ) ,c ) drop
	dup savemem empty
	curfile
	"Saved" 0 setmsg ;

:savecur | --
	'edfilename c@ 0? ( drop 'fsave savefile ; ) drop
	'edfilename savefile ;

:loadfile | --
	lg.stop clearmark
	'fopen edload
	'fopen curfile
	"Loaded" 0 setmsg ;

:newprog | --
	lg.stop clearmark
	'template edloadmem
	'dirlogo 'fopen strcpy "new.r3" 'fopen strcat
	'fopen curfile
	"New program" 0 setmsg ;

:chkfiles | -- ; the file dialog changed a field
	'fopen 'fopen0 cmpstr 1? ( drop loadfile ; ) drop
	'fsave 'fsave0 cmpstr 0? ( drop ; ) drop
	'fsave savefile ;

|------------------- text lines (log and help)
:crlines | adr -- n ; number of lines (a CR ends each one). Uses A
	ab[ >a 0
	( ca@+ 1? 13 =? ( swap 1 + swap ) drop ) drop
	]ba ;

:skipln | n adr -- adr' ; skip n lines
	swap ( 1? 1 - swap >>cr 1 + swap ) drop ;

:cpyline | adr -- ; one line (up to CR, LF or 0) into lline, 255 characters at most
	dup >>cr over - 255 min			| adr len
	0 over 'lline + c!				| the 0 at the end
	'lline -rot cmove ;

:rowsfit | -- n ; whole rows that fit in the cursor box (each one takes rh plus the padding)
	ch flpady + rh flpady + / ;

:drawlines | adr rows -- ; one label per line, rows lines from adr. Uses A
	ab[ swap >a
	( 1? 1 -
		a> cpyline
		ab[ 'lline uiLabel ]ba		| the widget may use A and B
		a> >>cr 1 + >a
		) drop
	]ba ;

|------------------- log (console output)
:logdraw | --
	uiPanelBg
	uiWinBox gclipPush							| long lines do not leave the panel
	'lglog crlines dup rowsfit 1 max min		| lines rows
	swap over - 'lglog skipln swap drawlines
	gclipPop ;

|------------------- help (own viewer: it does not touch the editor document)
:helpscroll | maxline -- ; mouse wheel over the help
	SDLy helpy <? ( 2drop ; ) drop
	SDLx rcx <? ( 2drop ; ) drop
	hline SDLw 3 * - 0 max min 'hline ! ;

:helpview | --
	fmono txfont
	uiPanelBg
	uiWinBox gclipPush
	hn rowsfit 1 max min						| rows (never more than lines)
	hn over - 0 max helpscroll
	hline 'helptxt skipln swap drawlines
	gclipPop
	fmain txfont ;

|------------------- gui: top bar
#tw -100 -90 -100 -12 -240 1.0 -76 -96 -100
:topbar
	mg topy winw mg 2* - toph uiBox
	'tw 9 uiColsW
	stSucc 'runprog "Run F5" uiBtn
	stDang 'stopprog "Stop F6" uiBtn
	stWarn 'clearcv "Clear F7" uiBtn
	ui..
	stTheme "Speed" 0 60 'lgspeed uiSlideriL
	ui..
	$404050 stColor 'newprog "New" uiBtn
	stSucc 'savecur "Save F2" uiBtn
	stLink 'helptg "Help F1" uiBtn
	stTheme 1 uiCols ;

|------------------- gui: left column
:canvas
	cvx cvy lcw lghei gclipPush				| the turtle can leave the canvas
	cvx cvy lg.draw
	gclipPop ;

:cmdpro | -- ; with the focus: text with cursor and keys
	skFocus
	cx tpad + cy rh txh - 2/ + txat
	'cmd pad.draw
	cmdkeys ;

:cmdfield | -- ; one line field (the cursor restarts with cmdini)
	uiZone
	skinField sk
	'cmdini uiFocusIn
	'cmdpro uiFocus
	'cmd colText ttinl
	ui.. ;

#cw3 -60 1.0 -96
:cmdline
	cvx cmdy lcw cmdh uiBox
	'cw3 3 uiColsW
	"logo>" uiLabel
	cmdfield
	$404050 stColor 'clearlog "Clear log" uiBtn
	stTheme 1 uiCols ;

:logview
	cvx logy lcw logh uiBox
	logdraw ;

|------------------- gui: right column
#fw -80 1.0
:filebar
	rcx filey rcw fileh uiBox
	'fw 2 uiColsW
	"Open" uiLabel 'fopen 1024 uiFileOpen
	"Save as" uiLabel 'fsave 1024 uiFileSave
	stTheme 1 uiCols ;

:editor
	help 1? ( drop
		rcx edy rcw edsplit uiBox fmono txfont uiEdit
		rcx helpy rcw helph uiBox helpview
		fmain txfont ; ) drop
	rcx edy rcw edh uiBox
	fmono txfont uiEdit
	fmain txfont ;

|------------------- gui: status bar
#sw -4 1.0 -280 -300
:statusbar
	mg staty winw mg 2* - winh staty - uiBox	| down to the window edge
	msgerr 1? ( $602020 ) 0? ( $203020 ) color drop
	uiWinBox frect								| fill the whole frame (not only the cursor box)
	flpadx flpady 4 0 uiPad						| no vertical padding: the row is as high as the bar
	'sw 4 uiColsW
	ui..
	'msg uiLabel
	'edfilename uiLabelR
	lgh 360 * 16 >> lgy $8000 + int. lgx $8000 + int.
	"x:%d  y:%d  heading:%d" sprint uiLabelR
	1 uiCols
	uiPad ;										| restore the theme padding

:gui
	fmain txfont
	uiStart
	topbar
	canvas
	cmdline
	logview
	filebar
	editor
	statusbar
	uiEnd ;

|------------------- main
:keys | -- ; function keys
	sdlkey
	<F5> =? ( runprog )
	<F6> =? ( stopprog )
	<F7> =? ( clearcv )
	<F8> =? ( clearlog )
	<F2> =? ( savecur )
	<F1> =? ( helptg )
	<esc> =? ( exit )
	drop ;

:main
	lgrun prevrun <>? ( dup 'prevrun ! dup onrun ) drop
	lg.update
	$181818 cls
	gui
	chkfiles
	SDLredraw
	keys ;

:
	"r3logo" winw winh SDLinit
	SDLblend
	"media/ttf/VictorMono-Bold.ttf" 16 txload 'fmono !
	"media/ttf/VictorMono-Bold.ttf" 18 txload 'fmain !
	fmono lg.ini
	edram
	'helpsrc 'helptxt strcpy 'helptxt only13 drop
	'helptxt crlines 'hn !
	newprog
	'main SDLshow
	SDLquit ;
