| RIMM: menu, context menu, dialogs, tooltip, switch, knobs, time and date-time
^r3/lib/gui/rimmsdl.r3
^r3/lib/gui/rimmmenu.r3
^r3/lib/gui/rimmdlg.r3
^r3/lib/gui/rimmdate.r3

#sw1 1 #sw2 0
#vol 0.6
#num 30
#tm 0
#dtm 0
#msg * 64

:say | "text" --
	'msg strcpy ;

:bye "Salir" say exit ;
:ask 'bye 0 "Salir" "Se cierra el programa, continuar?" uiConfirm ;
:about 0 "Acerca de" "Demo de los componentes nuevos de RIMM" uiMsgBox ;

:mfile
	[ "Nuevo" say ; ] "Nuevo" uiMItem
	uiMSep
	'ask "Salir" uiMItem ;
:mhelp
	'about "Acerca de..." uiMItem ;
:mctx
	[ "Copiar" say ; ] "Copiar" uiMItem
	[ "Pegar" say ; ] "Pegar" uiMItem
	uiMSep
	'about "Acerca de..." uiMItem ;

:gui
	0 cls
	uiStart
	4 4 uiPad
	uiMenuBar
	'mfile "Archivo" uiMenu
	'mhelp "Ayuda" uiMenu
	uiMenuEnd
	2 uiCols
	'sw1 "Sonido" uiSwitch "Activa el sonido" uiTooltip
	'sw2 "Pantalla completa" uiSwitch
	rh 5 * 'ch ! 0.0 1.0 'vol uiKnobf "Volumen" uiTooltip
	rh 5 * 'ch ! 0 100 'num uiKnobi
	rh 4 * 'ch ! "MASTER" 0.0 1.0 'vol uiKnobSf
	rh 4 * 'ch ! "NIVEL" 0 100 'num uiKnobSi
	"Hora" uiLabel 'tm uiTime
	"Fecha y hora" uiLabel 'dtm uiDateTime
	'ask "Confirmar" uiBtn
	'about "Mensaje" uiBtn
	1 uiCols
	'msg uiLabel
	'mctx uiContext
	uiEnd
	SDLredraw ;

:main
	"RIMM extras" 640 480 SDLinit
	"media/ttf/Roboto-Medium.ttf" 18 txload txfont
	"click derecho: menu contextual" say
	'gui SDLshow
	SDLquit ;

: main ;
