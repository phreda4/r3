| RIMM dialogs: modal message, modal confirmation and tooltip
|
|   uiMsgBox  | 'ok "title" "text" --       modal message; 'ok is executed on close (0 = nothing)
|   uiConfirm | 'yes 'no "title" "text" --  modal question: Aceptar / Cancelar (0 = nothing)
|   uiDialog  | 'vec "title" w h --          modal dialog with your widgets; uiDialogClose closes it
|   uiTooltip | "text" --                   call it after a widget: shown when the mouse rests on it
|
| The strings are copied: temporary strings (sprint) can be used.
| Enter accepts, ESC or a press outside cancels (in a message all close it).
| (if the program exits with ESC, it also gets that key)
|
^r3/lib/str.r3
^r3/rimm/rimmwid.r3

#dtit * 1024
#dtxt * 4096
#dyes #dno
#dtwo		| 1: two buttons
#dres		| 0 open, 1 yes, 2 no

:dclose | -- ; close and execute the answer
	dres 0? ( drop ; )
	uiExitWidget
	1 =? ( drop dyes 0? ( drop ; ) ex ; )
	drop dno 0? ( drop ; ) ex ;

:dkeys | -- ; keys with the focus on the dialog
	sdlkey
	<ret> =? ( 1 'dres ! )
	<tab> =? ( uiFocus>> )
	drop ;

#bw2 1.0 1.0

:dbody | w h --
	over sw swap - 2/ over sh swap - 2/	| w h x y
	2swap uiBox
	10 8 uiPad
	uiZoneW
	uiPanelBg
	colBorde fx fy fw fh rect
	'dkeys uiFocus
	sdlkey >esc< =? ( 2 'dres ! ) drop
	uiClickOut? 1? ( 2 'dres ! ) drop
	colFillN fx fy fw rh 8 + frect
	colText 'dtit ttwritec
	rh 12 + 'cy +!
	rh 3 * 'ch !
	'dtxt $11 uiText
	ch 8 + 'cy +!
	rh 'ch !
	dtwo 0? ( drop
		'bw2 1 uiColsW
		[ 1 'dres ! ; ] "Aceptar" uiBtn ; ) drop
	'bw2 2 uiColsW
	[ 1 'dres ! ; ] "Aceptar" uiBtn
	[ 2 'dres ! ; ] "Cancelar" uiBtn ;

:dlg | --
	flpadx flpady
	420 sw 16 - min rh 6 * 44 + dbody
	uiPad
	1 uiCols
	dclose ;

:dopen | "title" "text" --
	'dtxt 1000 utf8ncpy 0 swap c!
	'dtit 250 utf8ncpy 0 swap c!
	0 'dres !
	0 0 sw sh 'dlg uiSaveLast
	uiModal ;

::uiMsgBox | 'ok "title" "text" -- ; modal message
	rot dup 'dyes ! 'dno ! 0 'dtwo ! dopen ;

::uiConfirm | 'yes 'no "title" "text" -- ; modal question
	2swap 'dno ! 'dyes ! 1 'dtwo ! dopen ;

|---- dialog with your own widgets
#uvec #uw #uh
#utit * 1024

:ukeys | --
	sdlkey <tab> =? ( uiFocus>> ) drop ;

:udlg | --
	flpadx flpady
	sw uw - 2/ sh uh - 2/ uw uh uiBox
	10 8 uiPad
	uiZoneW
	uiPanelBg
	colBorde fx fy fw fh rect
	'ukeys uiFocus
	colFillN fx fy fw rh 8 + frect
	colText 'utit ttwritec
	sdlkey >esc< =? ( uiExitWidget ) drop
	fx fy rh 8 + + fw fh rh 8 + - uiBox
	10 8 uiPad
	uvec ex
	1 uiCols
	uiPad ;

::uiDialog | 'vec "title" w h -- ; modal dialog of w x h pixels; 'vec draws its widgets every frame
	sh min 'uh ! sw min 'uw !
	'utit 250 utf8ncpy 0 swap c!
	'uvec !
	0 0 sw sh 'udlg uiSaveLast
	uiModal ;

::uiDialogClose | -- ; close the dialog (call it from its widgets)
	uiExitWidget ;

|---- tooltip
#ttkey #tttime
#tttxt * 1024

:ttx | w -- x ; inside the screen
	sw swap - sdlx 12 + min 0 max ;

:tty | -- y ; below the mouse, above if it does not fit
	sdly 20 + rh sh swap - >? ( drop sdly rh - 4 - ; ) ;

:ttshow | --
	'tttxt txw nip 12 +
	dup ttx tty rot >r			| x y
	colPan color 2dup r> dup >r rh frect
	colBorde 2dup r> rh rect
	colText rh txh - 2/ + swap 6 + swap txat
	'tttxt txwrite ;

:ttid | -- id ; identifies the widget by its place
	uilx 32 << uily $ffffffff and or ;

::uiTooltip | "text" -- ; tooltip of the last widget (after 1/2 second)
	uiHover? 0? ( drop ttid ttkey =? ( 0 'ttkey ! ) 2drop ; ) drop
	sdlb 1? ( 2drop ; ) drop
	ttid ttkey <>? ( 'ttkey ! msec 'tttime ! drop ; ) drop
	msec tttime - 500 <? ( 2drop ; ) drop
	'tttxt 250 utf8ncpy 0 swap c!
	'ttshow uiOverlay ;
