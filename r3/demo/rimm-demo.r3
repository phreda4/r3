| RIMM: demo of all the widgets
^r3/lib/gui/rimmsdl.r3
^r3/lib/gui/rimmmenu.r3
^r3/lib/gui/rimmdlg.r3
^r3/lib/gui/rimmtable.r3
^r3/lib/gui/rimmcolor.r3
^r3/lib/gui/rimmdate.r3
^r3/lib/gui/rimmfile.r3
^r3/lib/gui/rimmedit.r3

#font #mono
#msg * 128
#page 0
#pages "Basics" "Values" "Text" "Lists" "Panels" 0

#sw 1 #tg 0 #chk 1 #rad 0
#chks "One" "Two" "Three" 0
#rads "Red" "Green" "Blue" 0
#cmb 0 0
#lst "Ana" "Beto" "Carla" "Dario" "Elena" "Fito" "Gabi" "Hugo" "Ines" "Juan" "Kari" "Luis" 0
#vf 0.6
#vi 30
#vv 0.3
#col $3080ff #cola $80ff8000 #colm $c0904000
#dt 0 #tm 0 #dtm 0
#name * 64 #note * 1024 #code * 2048 #file * 256
#ls 0 0
#tr 0 0
#tree ( $a0 ) "Fruit" ( $01 ) "Apple" ( $01 ) "Pear" ( $20 ) "Vegetables" ( $01 ) "Potato" ( $01 ) "Chard" ( 0 )
#tb 0 0
#wts 0.6 -60 0.4
#heads "Name" "Age" "City" 0
#cities "Blue" "Tandil" "Necochea" "La Plata"
#spw 220
#sc 0 0
#extra 0
#off 0

:say | "text" --
	'msg strcpy ;

|--- menus and dialogs
:about 0 "About" "Demo of all the RIMM widgets" uiMsgBox ;
:ask 'exit 0 "Exit" "The program will close, continue?" uiConfirm ;

:dlgfoot 'uiDialogClose "Close" uiBtn ;

:dlgbody
	0.35 uiProps
	"Name" uiLabel 'name 63 uiInputLine
	"Option" uiLabel 'cmb 'rads uiCombo
	"Color" uiLabel 'col uiColorH
	1 uiCols
	'dlgfoot uiDialogFoot ;
:opts 'dlgbody "Options" 380 0 uiDialog ;

:mfile
	'opts "Options..." uiMItem
	uiMSep
	'ask "Exit" uiMItem ;
:mtheme
	[ 0 uiTheme ; ] "Dark" uiMItem
	[ 1 uiTheme ; ] "Light" uiMItem
	[ 2 uiTheme ; ] "Blender" uiMItem
	[ 3 uiTheme ; ] "Godot" uiMItem
	[ 4 uiTheme ; ] "Magica" uiMItem ;
:mhelp
	'about "About..." uiMItem ;
:mctx
	[ "Copy" say ; ] "Copy" uiMItem
	[ "Paste" say ; ] "Paste" uiMItem
	uiMSep
	'opts "Options..." uiMItem ;

|--- pages
:pbasic
	4 uiCols
	[ "Button" say ; ] "Button" uiBtn
	stSucc [ "Round" say ; ] "Round" uiRBtn
	stWarn [ "Capsule" say ; ] "Capsule" uiCBtn
	stDang [ "Icon" say ; ] ICPLUS uiIBtn
	stTheme
	'sw "Switch" uiSwitch "A switch with a tooltip" uiTooltip
	'tg "Toggle" uiToggle
	'about "Message" uiBtn
	'ask "Confirm" uiBtn
	3 uiCols
	"Checks" uiLabel "Options" uiLabel "Combo" uiLabel
	1 uiCols
	3 uiCols
	'chk 'chks uiCheck
	1 uiCols
	3 uiCols
	'rad 'rads uiRadio
	1 uiCols
	'cmb 'rads uiCombo
	ui--
	0.25 uiProps
	"Decimal" uiLabel 0.0 1.0 'vf uiSliderf
	"Integer" uiLabel 0 100 'vi uiSlideri
	"Bar" uiLabel 0.0 1.0 'vf uiBarf
	1 uiCols
	"With name" 0 100 'vi uiSlideriL
	;

:pvalues
	4 uiCols
	rh 5 * 'ch ! 0.0 1.0 'vf uiKnobf
	rh 5 * 'ch ! 0 100 'vi uiKnobi
	rh 5 * 'ch ! "MASTER" 0.0 1.0 'vf uiKnobSf
	rh 5 * 'ch ! "LEVEL" 0 100 'vi uiKnobSi
	0.3 uiProps
	"Drag integer" uiLabel 0 100 'vi uiDragi
	"Drag decimal" uiLabel 0.0 1.0 'vf uiDragf
	"Color" uiLabel 'col uiColorH
	"Alpha color" uiLabel 'cola uiColorAlphaH
	"Material" uiLabel 'colm uiColorMatH
	"Date" uiLabel 'dt uiDate
	"Time" uiLabel 'tm uiTime
	"Date and time" uiLabel 'dtm uiDateTime
	1 uiCols
	'off "Disable what follows" uiSwitch
	off uiDisable
	3 uiCols
	[ "Active" say ; ] "Button" uiBtn
	'sw "Switch" uiSwitch
	0 100 'vi uiSlideri
	0 uiDisable
	1 uiCols ;

:ptext
	0.2 uiProps
	"Line" uiLabel 'name 63 uiInputLine "Ctrl-A C X V, shift+arrows, drag" uiTooltip
	"File" uiLabel 'file 255 uiFileOpen
	1 uiCols
	"Text" uiLabel
	mono txfont
	'note 1023 rh 4 * uiTextAreaH
	'code 2047 rh 7 * uiCodeEditH
	font txfont ;

:cell | row col -- "text"
	1 =? ( drop 7 * 18 + "%d" sprint ; )
	2 =? ( drop 3 and 'cities swap ( 1? 1- swap >>0 swap ) drop ; )
	drop 12 mod 'lst swap ( 1? 1- swap >>0 swap ) drop ;

:plists
	2 uiCols
	"List" uiLabel "Tree" uiLabel
	'ls 7 'lst uiList
	'tr 7 'tree uiTree
	1 uiCols
	"Table" uiLabel
	'wts 'heads uiTableHead
	'tb 7 40 'cell uiTable ;

:ppanels
	'spw uiSplit
	'sc fh flpady 2* - uiScroll
	"Scroll panel" uiLabel
	0 ( 25 <?
		[ "Panel button" say ; ] over "Button %d" sprint uiBtn
		1+ ) drop
	'cmb 'rads uiCombo
	uiEndScroll
	uiRest
	"Drag the splitter" uiLabel
	"Stable focus (uiKey):" uiLabel
	'extra "Show extra widgets" uiSwitch
	extra 1? (
		"Extra 1" uiLabel
		[ "extra" say ; ] "Extra 2" uiBtn
		) drop
	'name uiKey 'name 63 uiInputLine ;

#pagev 'pbasic 'pvalues 'ptext 'plists 'ppanels

:gui
	0 cls
	uiStart
	uiPanelBg
	4 4 uiPad
	rh 4 + uiN
	uiMenuBar
	'mfile "File" uiMenu
	'mtheme "Theme" uiMenu
	'mhelp "Help" uiMenu
	uiMenuEnd
	uiRest
	rh flpady 2* + uiN
	'page 'pages uiTabs
	uiRest
	rh flpady 2* + uiS
	'msg uiLabel
	uiRest
	uiPanelBg
	'mctx uiContext
	page 3 << 'pagev + @ ex
	uiEnd
	SDLredraw ;

:main
	"RIMM demo" 800 640 SDLinit
	"media/ttf/Roboto-Medium.ttf" 17 txload 'font !
	"media/ttf/RobotoMono-Medium.ttf" 15 txload 'mono !
	font txfont
	"Sample textsecond line" 'note strcpy
	":doble | n -- n*2	2* ;" 'code strcpy
	"right click: context menu" say
	'gui SDLshow
	SDLquit ;

: main ;
