| RIMM: demo of all the widgets
^r3/rimm/rimmsdl.r3
^r3/rimm/rimmmenu.r3
^r3/rimm/rimmdlg.r3
^r3/rimm/rimmtable.r3
^r3/rimm/rimmcolor.r3
^r3/rimm/rimmdate.r3
^r3/rimm/rimmfile.r3
^r3/rimm/rimmedit.r3

#font #mono
#msg * 128
#page 0
#pages "Basicos" "Valores" "Texto" "Listas" "Paneles" 0

#sw 1 #tg 0 #chk 1 #rad 0
#chks "Uno" "Dos" "Tres" 0
#rads "Rojo" "Verde" "Azul" 0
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
#tree ( $a0 ) "Frutas" ( $01 ) "Manzana" ( $01 ) "Pera" ( $20 ) "Verduras" ( $01 ) "Papa" ( $01 ) "Acelga" ( 0 )
#tb 0 0
#wts 0.6 -60 0.4
#heads "Nombre" "Edad" "Ciudad" 0
#cities "Azul" "Tandil" "Necochea" "La Plata"
#spw 220
#sc 0 0
#extra 0
#off 0

:say | "text" --
	'msg strcpy ;

|--- menus and dialogs
:about 0 "Acerca de" "Demo de todos los componentes de RIMM" uiMsgBox ;
:ask 'exit 0 "Salir" "Se cierra el programa, continuar?" uiConfirm ;

:dlgbody
	0.35 uiProps
	"Nombre" uiLabel 'name 63 uiInputLine
	"Opcion" uiLabel 'cmb 'rads uiCombo
	"Color" uiLabel 'col uiColorH
	1 uiCols
	'uiDialogClose "Cerrar" uiBtn ;
:opts 'dlgbody "Opciones" 380 240 uiDialog ;

:mfile
	'opts "Opciones..." uiMItem
	uiMSep
	'ask "Salir" uiMItem ;
:mtheme
	[ 0 uiTheme ; ] "Oscuro" uiMItem
	[ 1 uiTheme ; ] "Claro" uiMItem
	[ 2 uiTheme ; ] "Blender" uiMItem
	[ 3 uiTheme ; ] "Godot" uiMItem
	[ 4 uiTheme ; ] "Magica" uiMItem ;
:mhelp
	'about "Acerca de..." uiMItem ;
:mctx
	[ "Copiar" say ; ] "Copiar" uiMItem
	[ "Pegar" say ; ] "Pegar" uiMItem
	uiMSep
	'opts "Opciones..." uiMItem ;

|--- pages
:pbasic
	4 uiCols
	[ "Boton" say ; ] "Boton" uiBtn
	stSucc [ "Redondo" say ; ] "Redondo" uiRBtn
	stWarn [ "Capsula" say ; ] "Capsula" uiCBtn
	stDang [ "Icono" say ; ] ICPLUS uiIBtn
	stTheme
	'sw "Switch" uiSwitch "Un switch con ayuda" uiTooltip
	'tg "Toggle" uiToggle
	'about "Mensaje" uiBtn
	'ask "Confirmar" uiBtn
	3 uiCols
	"Casillas" uiLabel "Opciones" uiLabel "Combo" uiLabel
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
	"Entero" uiLabel 0 100 'vi uiSlideri
	"Barra" uiLabel 0.0 1.0 'vf uiBarf
	1 uiCols
	"Con nombre" 0 100 'vi uiSlideriL
	;

:pvalues
	4 uiCols
	rh 5 * 'ch ! 0.0 1.0 'vf uiKnobf
	rh 5 * 'ch ! 0 100 'vi uiKnobi
	rh 5 * 'ch ! "MASTER" 0.0 1.0 'vf uiKnobSf
	rh 5 * 'ch ! "NIVEL" 0 100 'vi uiKnobSi
	0.3 uiProps
	"Arrastrar entero" uiLabel 0 100 'vi uiDragi
	"Arrastrar decimal" uiLabel 0.0 1.0 'vf uiDragf
	"Color" uiLabel 'col uiColorH
	"Color alfa" uiLabel 'cola uiColorAlphaH
	"Material" uiLabel 'colm uiColorMatH
	"Fecha" uiLabel 'dt uiDate
	"Hora" uiLabel 'tm uiTime
	"Fecha y hora" uiLabel 'dtm uiDateTime
	1 uiCols
	'off "Deshabilitar lo que sigue" uiSwitch
	off uiDisable
	3 uiCols
	[ "Activo" say ; ] "Boton" uiBtn
	'sw "Switch" uiSwitch
	0 100 'vi uiSlideri
	0 uiDisable
	1 uiCols ;

:ptext
	0.2 uiProps
	"Linea" uiLabel 'name 63 uiInputLine "Ctrl-A C X V, shift+flechas, arrastrar" uiTooltip
	"Archivo" uiLabel 'file 255 uiFileOpen
	1 uiCols
	"Texto" uiLabel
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
	"Lista" uiLabel "Arbol" uiLabel
	'ls 7 'lst uiList
	'tr 7 'tree uiTree
	1 uiCols
	"Tabla" uiLabel
	'wts 'heads uiTableHead
	'tb 7 40 'cell uiTable ;

:ppanels
	'spw uiSplit
	'sc fh flpady 2* - uiScroll
	"Panel con scroll" uiLabel
	0 ( 25 <?
		[ "Boton del panel" say ; ] over "Boton %d" sprint uiBtn
		1+ ) drop
	'cmb 'rads uiCombo
	uiEndScroll
	uiRest
	"Arrastra la barra divisoria" uiLabel
	"Foco estable (uiKey):" uiLabel
	'extra "Mostrar widgets extra" uiSwitch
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
	'mfile "Archivo" uiMenu
	'mtheme "Tema" uiMenu
	'mhelp "Ayuda" uiMenu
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
	"Texto de ejemplosegunda linea" 'note strcpy
	":doble | n -- n*2	2* ;" 'code strcpy
	"clic derecho: menu contextual" say
	'gui SDLshow
	SDLquit ;

: main ;
