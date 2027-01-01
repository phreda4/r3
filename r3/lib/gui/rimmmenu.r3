| RIMM menus: menu bar and context menu
|
|   uiMenuBar  | --                  start the bar in the current row
|   uiMenu     | 'items "title" --   a title of the bar; a click opens its menu
|   uiMenuEnd  | --                  end of the bar
|   uiContext  | 'items --           right click inside the current frame opens the menu
|
| 'items is a word of yours that lists the menu:
|   :mfile 'new "New" uiMItem uiMSep 'bye "Exit" uiMItem ;
|   uiMItem    | 'click "text" --    'click is executed after the menu is closed
|   uiMSep     | --                  separator
| ESC or a press outside closes the menu.
|
^r3/lib/gui/rimmwid.r3

#mitems		| items of the open menu
#mmeas		| 1: measuring
#mw #mh		| size measured
#my		| y of the next item
#msel		| chosen action
#mskip		| the press closed the menu of this title: do not reopen it
#mbx		| x of the next title

::uiMItem | 'click "text" -- ; item of a menu
	mmeas 1? ( drop txw 24 + mw max 'mw ! 2drop rh 'mh +! ; ) drop
	my 'cy ! rh 'ch !
	uiZone
	uiHover? 1? ( colFillN cx cy cw rh frect ) drop
	colText cx 12 + cy rh txh - 2/ + txat txwrite
	uiState $f and 6 =? ( over 'msel ! ) 2drop
	rh 'my +! ;

::uiMSep | -- ; separator of a menu
	mmeas 1? ( drop rh 2/ 'mh +! ; ) drop
	colBorde cx 4 + my rh 4 / + cw 8 - 1 frect
	rh 2/ 'my +! ;

:mdraw | --
	uiPopClose
	uiPopup? 0? ( drop ; ) drop
	uiZoneW
	skinPanel sk
	colBorde cx cy cw ch rect
	0 'msel ! cy 2 + 'my !
	mitems ex
	msel 0? ( drop ; )
	uiExitWidget ex ;

:mopen | x y 'items -- ; measure and open at x y
	dup 'mitems !
	1 'mmeas ! 0 'mw ! 0 'mh !
	ex
	0 'mmeas !		| x y
	mh 4 + sh over - rot min 0 max	| x h y
	swap >r >r mw sw over - rot min 0 max | w x
	swap r> swap r> 'mdraw uiSaveLast ;

|---- bar
::uiMenuBar | -- ; start of the menu bar, in the current row
	colPan color fx cy fw rh frect
	fx 'mbx ! ;

:mopened? | 'items -- flag
	uiPopup? 'mdraw <>? ( 2drop 0 ; ) drop
	mitems - 0? ( drop 1 ; ) drop 0 ;

::uiMenu | 'items "title" -- ; title of the menu bar
	mbx 'cx ! txw 16 + 'cw ! rh 'ch !
	uiZone
	uiState $f and 2 =? ( 0 'mskip ! pick2 mopened? 'mskip ! ) drop
	uiHover? pick2 mopened? or 1? ( colFillN cx cy cw rh frect ) drop
	colText ttwritec
	cw 'mbx +!
	uiState $f and 6 <>? ( 2drop ; ) drop
	mskip 1? ( 2drop ; ) drop
	>r cx cy rh + r> mopen ;

::uiMenuEnd | -- ; end of the menu bar
	rh uiAdvH
	fx flpadx + 'cx ! fw flpadx 2* - 'cw ! ;

|---- context menu
#cvec

:copen | --
	0 'cw ! 0 'ch ! 0 'chx !
	sdlx sdly cvec mopen ;

::uiContext | 'items -- ; right click inside the current frame opens the menu (call it for the zone you want)
	sdlb 4 nand? ( 2drop ; ) drop
	uibtnprev 4 and? ( 2drop ; ) drop
	sdlx fx - $ffffffff and fw >=? ( 2drop ; ) drop
	sdly fy - $ffffffff and fh >=? ( 2drop ; ) drop
	uiPopup? 1? ( 'mdraw <>? ( 2drop ; ) ) drop
	'cvec ! 'copen uiDefer ;
