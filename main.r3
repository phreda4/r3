| start program
| PHREDA 2025
|---------------
^r3/util/tui.r3
^r3/util/tuiedit.r3
^r3/util/filedirs.r3

|^r3/lib/trace.r3

|--------------------------------	
#basepath "r3/"
#fullpath * 1024

#nameaux * 1024

#vfolder 0 0

|---------------------
:loadm
	'nameaux "mem/menu.mem" load
	'nameaux =? ( drop ; )
	'nameaux dup c@ 0? ( 2drop ; ) drop
	dup 'fullpath strcpy
	flOpenFullPath 'vfolder !
	'fullpath 
	".r3" =pos 1? ( drop TuLoadCode ; ) 
	2drop
	tuNewCode ;	

:savem
	'fullpath 1024 "mem/menu.mem" save ;

:reloadir
	empty mark
	'basepath flScanFullDir ;

|---------------------------
:banner
	"[01R[023[03f[04o[05r[06t[07h" .awrite .cr .cr .cr .cr ;
	
:runcheck
	.cls banner .flush
	here dup "error.log" load
	over =? ( 2drop ; ) 
	0 swap c!
	.cr .bred .white " * ERROR * " .write .cr
	.reset .write .cr
	.bblue .white " Any key to continue... " .write .cr
	.flush 
	waitkey 
	"error.log" delete
	;

:runtool | "file" -- ; run it and show its error, if any
	"error.log" delete
	r3run
	.reterm .alsb .flush
	runcheck
	tuR! ;

:filerun
	fuente c@ 0? ( drop ; ) drop
	.cls banner .flush
	savem
	'fullpath runtool ;

:fileedit
	fuente c@ 0? ( drop ; ) drop
	savem
	.masb .flush
	"r3/d4/r3ide.r3" runtool ;

:filedebug
	fuente c@ 0? ( drop ; ) drop
	savem
	.masb .flush
	"r3/d4/r3debug.r3" runtool ;

:fileprof
	fuente c@ 0? ( drop ; ) drop
	savem
	.masb .flush
	"r3/d4/r3prof.r3" runtool ;

:r3repl
	savem
	.masb .flush
	"repl/repl.r3" runtool ;

:remfilename | str --
	count
	swap over + | count 'fnla
	( 1- dup c@ 
		$2f =? ( drop 0 swap c! drop ; )
		drop swap 1- 1?
		swap ) 2drop ;

:addext | str --
	".r3" =pos 1? ( 2drop ; ) drop
	".r3" swap strcat
	;

|===================================
#newsdl "| r3 sdl code
^r3/lib/sdl2gfx.r3
	
:main
	0 cls
	$ff00 color
	10 10 100 100 frect
	SDLredraw
	
	SDLkey 
	>esc< =? ( exit )
	drop ;

:
	""r3sdl"" 800 600 SDLinit
	'main SDLshow
	SDLquit 
;"
|===================================
#newconsole "| r3 console code
^r3/lib/console.r3
	
:main
	.cls
	.cr
	""Hello Word !"" .println
	waitkey
	;

: main ;"
|===================================
		
:filenew
	8 .bc 15 .fc 
	0 rows 1- .at 
	" Name: " .write .eline .input
	'pad trim c@ 0? ( drop ; ) drop
	'fullpath remfilename
	'fullpath c@ 0? ( "r3" 'fullpath strcpy ) drop	| nothing selected yet
	'pad addext
	'pad 'fullpath "%s/%s" sprint 'fullpath strcpy

	'fullpath filexist 1? ( drop 
		15 .fc 1 .bc " ** FILE EXIST **" .write waitkey ; ) drop

	0 rows 1- .at
	" (s)dl  (c)onsole  esc cancels " .write .eline
	getch
	[esc] =? ( drop tuR! ; )
	tolow 'newsdl swap $63 =? ( 2drop 'newconsole 0 ) drop
	mark
	,s
	'fullpath savemem
	empty
	
	32 fuente c! | for enter edit
	fileedit
	reloadir
	loadm
	tuR! ;
	

:filebuild
	fuente c@ 0? ( drop ; ) drop
	savem
	.masb .flush
	"r3/d4/r3build.r3" runtool ;
	
	
:filesearch
	|8 .bc 15 .fc 
	4 .bc 7 .fc
	0 rows 1- .at 
	" ? " .write .eline .input 
	'pad trim
	dup c@ 0? ( 2drop ; ) drop
	flCloseAll
	flOpenSearch 0? ( drop ; ) 
	uiDirs swap flVisibleIndex
	-1 =? ( drop ; ) 'vfolder ! 
	tuR! ;

:filedelete
	fuente c@ 0? ( drop ; ) drop	
	15 .fc 1 .bc
	0 rows 1- .at 
	" !! " .write 'filename .write	
	" !! DELETE ? (Y/N) " .write .eline
	getch tolow
	$79 <>? ( drop ; ) drop
	'filename delete | "filename" --
	'filename remfilename
	'filename 'fullpath strcpy
	savem
	reloadir
	loadm
	tuR! ;

:filequit
	tuiexit ;

| the first letter of each line is its key: alone or with ctrl
#keytab
"R  Run     " 'filerun
"E  Edit    " 'fileedit
"D  Debug   " 'filedebug
"P  Profile " 'fileprof
"B  Build   " 'filebuild
"I  Imm     " 'r3repl
"N  New     " 'filenew
"S  Search  " 'filesearch
"X  Delete  " 'filedelete
( 0 )

:helpdlg
	"Help" 50 18 tuDlg
	fcr
	'keytab ( dup c@ 1? drop dup "ctrl+%s" sprint .cw >>0 8 + ) 2drop
	"ctrl+H  Help    " .cw
	"ctrl+Q  Quit    " .cw
	fcr
	fMu "PHREDA - R3Forth" .cw
	tuDlgEnd
	uikey
	[esc] =? ( tuiexit )
	drop ;

:iskey | key row -- key row 0/1
	over toupp over c@ =? ( drop 1 ; ) drop
	dup c@ $1f and pick2 =? ( drop 1 ; ) drop 0 ;

:dokey | key --
	'keytab
	( dup c@ 1? drop
		iskey 1? ( drop nip >>0 @ ex ; ) drop
		>>0 8 + )
	3drop ;

#tpanel	0

|------------ code r3
:paneleditor
	fuente c@ 0? ( drop ; ) drop
	.wbordec
	$1 'fullpath .wtitle
	1 1 flpad 
	tuReadCode
	;
	
|------------ text
:paneltxt
	fuente c@ 0? ( drop ; ) drop
	.wbordec
	$1 'fullpath .wtitle
	1 1 flpad 
	tuReadCodeMono
	;
	
#lpanel 'paneleditor 'paneltxt

|------------
:changefiles
	vfolder flTreePath
	'basepath 'fullpath strcpyl 1- strcpy
	'fullpath c@ 0? ( fuente c! tuNewCode ; ) drop |
	0 'tpanel !
	'fullpath 
	".r3" =pos 1? ( drop TuLoadCode ; ) drop
|	".png" =pos 1? ( drop loadtimg ; ) drop
|	".jpg" =pos 1? ( drop loadtimg ; ) drop
|	".jpeg" =pos 1? ( drop loadtimg ; ) drop	
	".txt" =pos 1? ( drop TuLoadCode 1 'tpanel ! ; ) drop
	drop
	tuNewCode ;
	
:setcolor | str -- str
	"/" =pos 1? ( drop 7 .fc ; ) drop
	".r3" =pos 1? ( drop 11 .fc ; ) drop	
	14 .fc ;
	
:filecolor	
	setcolor lwrite ;
	
:dirpanel
	.reset 
	1 0 flpad 
	'filecolor xwrite!
	'vfolder uiDirs tuTree
	xwrite.reset
	tuX? 1? ( changefiles ) drop
	;

|------------	
:scrmain
	.reset .hidec .bblack .cls
	
	4 flxN |___________
	fhome banner 
	
	1 flxS |___________
	bg3 fhome
	fPr " ^R" .write fTx "un" .write 
	fPr " ^E" .write fTx "dit" .write 
	fPr " ^D" .write fTx "ebug " .write 	
	fPr " ^P" .write fTx "rof" .write 
	fPr " ^B" .write fTx "uild" .write 	
	fPr " ^N" .write fTx "ew |" .write 
	fPr " ^I" .write fTx "mm" .write 	
	fPr " ^H" .write fTx "elp" .write 
	.eline
	
	38 flxO |___________
	dirpanel
	
	flxRest	 |___________
	'lpanel tpanel 3 << + @ ex 
	|paneleditor

	uikey
	[f5] =? ( filerun )
	[f6] =? ( fileedit )
	[ENTER] =? ( filerun )
	$20 =? ( fileedit )		| space
	$2f =? ( filesearch )	| /
	$3 =? ( tuiexit )		| ctrl+c
	$11 =? ( tuiexit )		| ctrl+q
	[esc] =? ( tuiexit )
	$8 =? ( 'helpdlg onTui )	| ctrl+h
	$48 =? ( 'helpdlg onTui )	| H
	$68 =? ( 'helpdlg onTui )	| h
	dokey
	;
	
|-----------------------------------
:main
	mark
	'basepath flScanFullDir
	
	TuNewCode 	|"main.r3" TuLoadCode
	loadm
	'scrmain onTui 
	savem
	;

: .alsb main .masb .free ;
