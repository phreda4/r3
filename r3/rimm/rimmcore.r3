| RIMM core: layout, ids, mouse/keyboard state, zones
| Based on immcore.r3 (PHREDA 2025), same words, plus:
|   uiRowH   height of a row (px), independent of the font: 0 = follow the font
|   uiCols   flow in columns: widgets fill cell by cell, line by line, by themselves
|   uiColsW  same with proportions ('wts n)
|   uiSpan   next widget takes n cells
| The font height is no longer used to place anything: rh is the row height.
| A backend (rimmsdl.r3 or rimmgl.r3) must be included before this file.
|
| to compile the lib alone (metabuild, metahelp): the line |META| is active only for them
|META|^r3/rimm/rimmsdl.r3
^r3/lib/math.r3
^r3/lib/sdl2.r3

|--- Layout
##fx ##fy ##fw ##fh | frame (layout area)
##flpadx 0 ##flpady 0
##flcols 1 ##flrows 1 #flcur 0
##flcolm	1 ##flrowm 1
##cx | x of the cursor box (the current widget) in pixels
##cy | y of the cursor box
##cw | width of the cursor box
##ch | height of the cursor box

|--- row height
##rowh 0	| px, 0 = the height of the font

::rh | -- h ; height of a row (uiRowH, or the font if it is 0)
	rowh 0? ( drop txh ) ;

::uiRowH | h -- ; set the row height in pixels (0 = follow the font)
	'rowh ! ;

|--- columns (flow mode)
#colN 1		| number of columns, 1 = no flow
#colI 0		| current column
#colSpan 1	| cells of the next widget
#linh 0		| height of the current line (the highest widget)
#colx * 64	| 16 x int32: x of each column from the content area
#colw * 64	| 16 x int32: width of each column
#ones 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1 1
#cwts #cn #cfix #cprop #crest

:f2c
	1 'colN !
	flpadx fw over 2* - 'cw ! fx + 'cx !
	flpady fh over 2* - 'ch ! fy + 'cy ! ;

:cell | -- ; cursor box of the current column (and span) of the line
	colN 1 <=? ( drop ; ) drop
	colI 2 << 'colx + d@
	dup flpadx + fx + 'cx !
	colSpan colI + 1- 2 << dup 'colx + d@ swap 'colw + d@ + swap - 'cw !
	rh 'ch ! ;

:newline | -- ; next line of the columns
	linh flpady + 'cy +! 0 'linh ! 0 'colI ! 1 'colSpan ! cell ;

::uiLnEnd | -- ; end the line of columns if it has something
	colN 1 <=? ( drop ; ) drop
	colI 0? ( drop ; ) drop
	newline ;

:advcol | h -- ; next cell
	linh max 'linh !
	colSpan 'colI +! 1 'colSpan !
	colI colN <? ( drop cell ; ) drop
	newline ;

::uiAdvH | h -- ; the widget is done: next cell (columns) or down h pixels plus the padding
	colN 1 >? ( drop advcol ; ) drop
	flpady + 'cy +! ;

:wacc | w -- ; fixed (negative: pixels) or proportional weight
	-? ( neg 'cfix +! ; )
	'cprop +! ;

:colcalc | i -- w
	cwts over 3 << + @
	-? ( nip neg ; )
	crest * cprop 1 max / nip ;

::uiColsW | 'wts n -- ; n columns, a weight each: positive = proportion, negative = pixels
	uiLnEnd
	16 min 1 max 'cn ! 'cwts !
	cn 1 <=? ( drop 1 'colN ! 
		fx flpadx + 'cx ! fw flpadx 2* - 'cw ! ; ) drop
	0 'cfix ! 0 'cprop !
	0 ( cn <? cwts over 3 << + @ wacc 1+ ) drop
	fw flpadx 2* - cn 1- flpadx * - cfix - clamp0 'crest !
	0 0 ( cn <?				| x i
		dup colcalc				| x i w
		pick2 pick2 2 << 'colx + d!		| colx[i] = x
		dup pick2 2 << 'colw + d!		| colw[i] = w
		rot + flpadx + swap 1+ ) 2drop
	cn 'colN ! 0 'colI ! 1 'colSpan ! 0 'linh !
	cell ;

::uiCols | n -- ; n equal columns (1 = back to one column)
	'ones swap uiColsW ;

::uiSpan | n -- ; the next widget takes n cells
	colN colI - min 1 max 'colSpan ! cell ;

::uiCol# | -- n ; number of columns now
	colN ;

|--- percentages
::%cw | frac -- px ; fixed point fraction (1.0 = all) of the width of the current frame in pixels
	fw 16 *>> ;
::%ch | frac -- px ; fixed point fraction (1.0 = all) of the height of the current frame in pixels
	fh 16 *>> ;

::uiPad | x y -- ; set the horizontal and vertical padding inside the frame (pixels) and recompute the cursor box
	'flpady ! 'flpadx ! f2c ;

#flstack * 128 | 16 levels
#flstack> 'flstack

:fl>now | v --
	w@+ 'fx ! w@+ 'fy ! w@+ 'fw ! w@ 'fh ! ;

:xywh>fl | x y w h -- v
	$ffff and 16 <<
	swap $ffff and or 16 <<
	swap $ffff and or 16 <<
	swap $ffff and or ; | hhwwyyxx

::uiBox | x y w h -- ; set the current frame (layout area) and push it on the layout stack; the cursor box is the frame minus the padding
	2over 'fy ! 'fx ! 2dup 'fh ! 'fw !
	xywh>fl 'flstack !+ 'flstack> !
	f2c ;

::uiWinBox | -- x y w h ; the current frame
	fx fy fw fh ;

::uiLn | -- ; end of a row: back to the left of the frame and down one line
	colN 1 >? ( drop uiLnEnd ; ) drop
	fx flpadx + 'cx !
	fw flpadx 2* - 'cw !
	rh flpady + 'cy +! ;

::uiFull | -- ; the frame is the whole screen
	0 0 sw sh uiBox ;

:flx+! flstack> 8 - dup w@ rot + clamp0 swap w! ;
:fly+! flstack> 8 - 2 + dup w@ rot + clamp0 swap w! ;
:flw+! flstack> 8 - 4 + dup w@ rot + clamp0 swap w! ;
:flh+! flstack> 8 - 6 + dup w@ rot + clamp0 swap w! ;

::uiPush | -- ; push the current frame on the layout stack (16 levels, the last ones are ignored)
	flstack> 'flstack 128 + >=? ( drop ; ) drop
	fh fw fy fx flstack> w!+ w!+ w!+ w!+ 'flstack> ! ;
::uiPop | -- ; pop the layout stack and make that frame the current one
	flstack> 'flstack <=? ( drop ; ) drop
	-8 'flstack> +! flstack> fl>now f2c ;

:uiGet		flstack> 8 - fl>now ;
::uiRest | -- ; make the frame at the top of the layout stack (what uiN uiS uiE uiO leave) the current one
	uiGet f2c ;

| N=^ S=v E=> O=<
| - is full minus the number
::uiN | lines -- ; take a strip of that height (pixels) from the top of the current frame and make it current; the rest stays on the stack (a negative value is the whole height minus it)
	-? ( fh + ) uiGet dup fly+! dup neg flh+!	'fh ! f2c ;
::uiS | lines -- ; like uiN taking the strip from the bottom of the frame
	-? ( fh + ) uiGet dup neg flh+! fh fy + over - 'fy ! 'fh ! f2c ;
::uiE | cols -- ; like uiN taking a strip of that width (pixels) from the right of the frame
	-? ( fw + ) uiGet dup neg flw+! fw fx + over - 'fx ! 'fw ! f2c ;
::uiO | cols -- ; like uiN taking a strip of that width (pixels) from the left of the frame
	-? ( fw + ) uiGet dup flx+! dup neg flw+! 'fw ! f2c ;

::uiAt | x y -- ; move the cursor box to the grid cell x y
	flrowm dup flpady 2* - 'ch !
	* fy + flpady + 'cy !
	flcolm dup flpadx 2* - 'cw !
	* fx + flpadx + 'cx ! ;

::uiTo | w h -- ; set the size of the cursor box to w x h grid cells
	flrowm * flpady 2* - 'ch !
	flcolm * flpadx 2* - 'cw ! ;

::uiGrid | c r -- ; divide the frame in c columns by r rows (adjusted to fit) and put the cursor at the cell 0 0
	2dup 'flrows ! 'flcols ! 0 'flcur !
	fh swap /mod dup 2/ 'fy +! neg 'fh +! 'flrowm !
	fw swap /mod dup 2/ 'fx +! neg 'fw +! 'flcolm !
	0 0 uiAt ;

::uiNext | -- ; move the cursor to the next grid cell going along the rows (it goes back to the first one at the end)
	flcur 1+
	flrows flcols * >? ( 0 nip )
	dup 'flcur !
	flcols /mod swap uiAt ;

::uiNextV | -- ; move the cursor to the next grid cell going down the columns
	flcur 1+
	flrows flcols * >? ( 0 nip )
	dup 'flcur !
	flcols /mod uiAt ;

|---- IMMGUI
#id	#idh #ida 	| now hot active
#idf ##idfh #idfa -1 | focus
##mdrag | number of the place (uiPlace) under the mouse while dragging, -1 if none
#mdragh	
#idfl		| idf last

##uistate
##keymd | key modifiers: bit 0 is set while a shift key is down
##btnMouse | mouse button mask (sdlb) of the last press on a widget

##chx

|--- pop-up area: the widgets under an open pop-up do not get the mouse
#uilastwidget 0
#ppx #ppy #ppw #pph	| area of the pop-up (its first zone), ppw=0 unknown
#pox #poy #pow #poh	| widget that opened it
#popin 0		| 1 while the pop-up is being drawn
#poprec 0		| 1 until the area of the pop-up is recorded
#popb 0			| mouse buttons of the previous check of uiPopClose
#modal 0		| 1: the focus can not leave the pop-up
#defer 0 #overlay 0	| executed once by uiEnd: before the pop-up / over everything
#btnow 0
#pdepth 0		| pop-ups below the current one
#pstk * 448		| their state: 4 levels of 14 cells
#newpop 0		| a pop-up was just opened: it takes the focus
#under 0		| 1 while a pop-up below the current one is drawn
#mcon 0 #mcx #mcy #mcw #mch	| mouse clip (scroll panels)
##uioff 0		| 1: the widgets take no mouse and no focus
#tabdir 1
#nkey 0 #curkey 0 #fkey 0 #fseen 0 #fink 0	| stable focus (uiKey)

::uiKey | 'key -- ; name the next widget: its focus follows it if widgets appear or go before it
	'nkey ! ;
::uiMClip | x y w h -- ; only that rectangle gets the mouse (until uiMClip0)
	'mch ! 'mcw ! 'mcy ! 'mcx ! 1 'mcon ! ;
::uiMClip0 | -- ; no mouse clip
	0 'mcon ! ;
##uibtnprev		| mouse buttons of the previous frame
##uilx ##uily ##uilw ##uilh	| interaction area of the last widget

::uiDefer | 'v -- ; execute 'v in uiEnd, before the pop-up (to open one after all the widgets)
	'defer ! ;
::uiOverlay | 'v -- ; execute 'v in uiEnd, drawn over everything (tooltips)
	'overlay ! ;
::uiModal | -- ; call it after uiSaveLast: the focus stays in the pop-up
	1 'modal ! ;

::uiEx! | -- ; mark the last widget as activated (uiEx? is true)
	uistate $100 or 'uistate ! ;
::uiEx? | -- flag ; not 0 if the last widget was activated (clicked or Enter pressed)
	uistate $100 and ;

::uiDrag | 'v -- ; execute 'v while the widget is active, also with the mouse out of its zone
	uiState $f and 3 <? ( 2drop ; ) 4 >? ( 2drop ; ) drop ex ;
::uiOvr | 'v -- ; execute 'v while the mouse is over the widget
	uiState $f and 1 <>? ( 2drop ; ) drop ex ;
::uiDwn | 'v -- ; execute 'v on the frame the button is pressed on the widget
	uiState $f and 2 <>? ( 2drop ; ) drop ex ;
::uiSel | 'v -- ; execute 'v while the widget is active (button held with the mouse over it)
	uiState $f and 3 <>? ( 2drop ; ) drop ex ;
::uiClk | 'v -- ; execute 'v when the widget is clicked (released over it)
	uiState $f and 6 <>? ( 2drop ; ) drop ex ;
::uiUp | 'v -- ; execute 'v when the mouse button is released or the mouse goes out after being pressed
	uiState $f and 5 <? ( 2drop ; ) drop ex ;

::uiFocusIn | 'v -- ; execute 'v on the frame the widget gets the keyboard focus
	uiState $10 nand? ( 2drop ; ) drop ex ;
::uiFocus | 'v -- ; execute 'v while the widget keeps the keyboard focus (after the first frame)
	uiState $20 nand? ( 2drop ; ) drop ex ;

| sdlkeys.r3 names the keypad codes for these: the dedicated keys are translated
:navkeys | --
	sdlkey
	$404a =? ( <home> 'sdlkey ! )
	$404d =? ( <end> 'sdlkey ! )
	$404b =? ( <pgup> 'sdlkey ! )
	$404e =? ( <pgdn> 'sdlkey ! )
	$4049 =? ( <ins> 'sdlkey ! )
	drop ;

::uiStart | -- ; start of a gui frame, once per frame before the widgets: frame = whole screen, ids and drag reset, shift key tracked
	uiFull
	btnow 'uibtnprev ! sdlb 'btnow !
	0 'uioff ! 0 'mcon !
	fseen 0? ( 0 'fkey ! ) drop 0 'fseen !
	idfh -? ( id nip ) id >? ( 0 nip ) dup 'idf ! 'idfh !
	idh 'ida ! -1 'id !
	mdragh 'mdrag ! -1 'mdragh ! 
	navkeys
	sdlkey
	<shift> =? ( keymd 1 or 'keymd ! ) 
	>shift< =? ( keymd 1 nand 'keymd ! ) 
	<ctrl> =? ( keymd 2 or 'keymd ! )
	>ctrl< =? ( keymd 2 nand 'keymd ! )
	drop ;

::uiPopup? | -- flag ; not 0 while a pop-up (combo list, color picker, file dialog) is open
	uilastwidget ;
#uilastpos 0 
#uilaststy 0 0 0 0
#uiLastfont 0

:isavepos | x y w h -- 
	'uilastpos w!+ w!+ w!+ w! ;
	
:iloadpos | --
	'uilastpos w@+ 'ch ! w@+ 'cw ! w@+ 'cy ! w@ 'cx ! ;
	

|------- LAST WIDGET
##idfs

|--- stack of pop-ups
:psave | n --
	112 * 'pstk + >a
	uilastwidget a!+ uilastpos a!+
	ppx a!+ ppy a!+ ppw a!+ pph a!+ pox a!+ poy a!+ pow a!+ poh a!+
	popb a!+ modal a!+ idfs a!+ uiLastfont a! ;
:pload | n --
	112 * 'pstk + >a
	a@+ 'uilastwidget ! a@+ 'uilastpos !
	a@+ 'ppx ! a@+ 'ppy ! a@+ 'ppw ! a@+ 'pph ! a@+ 'pox ! a@+ 'poy ! a@+ 'pow ! a@+ 'poh !
	a@+ 'popb ! a@+ 'modal ! a@+ 'idfs ! a@ 'uiLastfont ! ;

:ppush | -- ; a pop-up opened from a pop-up keeps the one below
	popin 0? ( drop 0 'pdepth ! ; ) drop
	uilastwidget 0? ( drop ; ) drop
	pdepth 3 >=? ( drop ; )
	ab[ dup psave ]ba
	1+ 'pdepth ! ;

::uiExitWidget | -- ; close the pending last widget (the open combo list)
	idfs dup 'idfh ! 'idfa !
	pdepth 0? ( drop 0 'uilastwidget ! 0 'modal ! ; )
	1- dup 'pdepth ! ab[ pload ]ba ;

::uiSaveLast | x y w h 'vector -- ; save a widget (its box and font) to be executed by uiEnd after the others (used for pop-ups)
	ppush
	1 'newpop ! 0 'fkey !
	'uiLastWidget !	| save vector
	0 'modal !
	isavepos
	cx 'pox ! cy 'poy ! cw 'pow ! chx 'poh !
	'uilastpos w@+ 'pph ! w@+ 'ppw ! w@+ 'ppy ! w@ 'ppx !
	sdlb 'popb !
	| save style
|	'cx dims>64 'uilastpos !
|	'uilaststy 'cifil 3 move	|dsc style

	txfont@ 'uiLastfont !		| save font
	
	idfa 'idfs !
	;
	
:uiBacklast |--
	iloadpos
	| pos style font
|	'cifil 'uilaststy 3 move 
	uiLastfont txfont
	;
	
:popdraw | --
	txfont@ >r uiBacklast uilastwidget ex r> txfont ;

:drawunder | -- ; the pop-ups below: drawn without mouse nor keys
	ab[ pdepth psave ]ba
	sdlkey sdlchar sdlw
	0 'sdlkey ! 0 'sdlchar ! 0 'sdlw !
	1 'under !
	0 ( pdepth <?
		dup >r ab[ pload ]ba popdraw r> dup ab[ psave ]ba 1+ ) drop
	0 'under !
	'sdlw ! 'sdlchar ! 'sdlkey !
	pdepth ab[ pload ]ba ;

:popend | --
	defer 1? ( 0 'defer ! dup ex ) drop
	uilastWidget 0? ( drop ; ) drop
	pdepth 1? ( drawunder ) drop
	id 1+ 'idfl !
	newpop 1? ( idfl 'idfh ! idfl 'idfa ! 0 'newpop ! ) drop
	modal 1? ( idfh idfl <? ( idfl 'idfh ! ) drop
		idfa idfl <? ( idfl 'idfa ! ) drop ) drop
	idfa idfl <? ( drop uiExitWidget ; ) drop
	1 'popin ! 1 'poprec !
	popdraw
	0 'popin ! 0 'poprec ! ;

::uiEnd | -- ; end of a gui frame: executes the pending last widget (the open combo list), drawn over the others
	id 1+ 'idfl !
	popend
	overlay 0? ( drop ; ) 0 'overlay ! ex ;

	
| 0 = normal
| 1 = over (not all sytems)
| 2 = in
| 3 = active
| 4 = active(outside)
| 5 = out
| 6 = click

:inrect? | x y w h -- 0/-1 ; the mouse is inside
	>r >r sdly swap - swap sdlx swap - $ffffffff and	| dy dx
	r> >=? ( r> 3drop 0 ; ) drop
	$ffffffff and r> >=? ( drop 0 ; ) drop -1 ;

:poprec! | --
	poprec 0? ( drop ; ) drop
	0 'poprec !
	chx pph <=? ( drop ; ) drop	| the list of the combo is higher than the saved box
	cx 'ppx ! cy 'ppy ! cw 'ppw ! chx 'pph ! ;

:underrect? | -- flag ; the mouse is over a pop-up below the current one
	0 ( pdepth <?
		dup 112 * 'pstk + 16 +
		dup @ swap 8 + dup @ swap 8 + dup @ swap 8 + @
		inrect? 1? ( 2drop -1 ; ) drop
		1+ ) drop 0 ;

:covered? | -- flag ; the mouse can not reach this widget
	under 1? ( drop -1 ; ) drop
	mcon 1? ( drop mcx mcy mcw mch inrect? 0? ( drop -1 ; ) ) drop
	uioff 1? ( drop -1 ; ) drop
	uilastwidget 0? ( ; ) drop
	popin 1? ( drop 0 ; ) drop
	ppx ppy ppw pph inrect? 1? ( ; ) drop
	underrect? ;

:uIn? | x y -- 0/-1
	poprec!
	covered? 1? ( drop 0 ; ) drop
	sdlx cx - $ffff and cw >? ( drop 0 ; ) drop
	sdly cy - $ffff and chx >? ( drop 0 ; ) drop 
	-1 ;

::uiHover? | -- flag ; the mouse is over the last widget (and no pop-up covers it)
	covered? 1? ( drop 0 ; ) drop
	uilx uily uilw uilh inrect? ;

::uiMouseIn? | x y w h -- flag ; the mouse is inside that rectangle and can reach it
	inrect? 0? ( ; ) drop covered? 1? ( drop 0 ; ) drop -1 ;

#popout			| 1: the button was pressed outside (uiClickOut?)

::uiClickOut? | -- flag ; a click outside the current frame, true on release (so it does not reach what is below)
	uibtnprev 0? ( sdlb 1? ( fx fy fw fh uiMouseIn? 0? ( 1 'popout ! ) drop ) drop ) drop
	sdlb 1? ( drop 0 ; ) drop
	popout 0 'popout ! ;

::uiPopClose | -- ; call it inside a pop-up: ESC or a press out of the pop-up and of its widget closes it
	under 1? ( drop ; ) drop
	sdlkey >esc< =? ( drop uiExitWidget ; ) drop
	popb sdlb dup 'popb !
	0? ( 2drop ; ) drop
	1? ( drop ; ) drop
	ppw 0? ( drop ; ) drop
	ppx ppy ppw pph inrect? 1? ( drop ; ) drop
	pox poy pow poh inrect? 1? ( drop ; ) drop
	uiExitWidget ;

:stMouse | -- state
	cx 'uilx ! cy 'uily ! cw 'uilw ! chx 'uilh !
	nkey 'curkey ! 0 'nkey !
|	0 'uistate !	
	1 'id +! 
	ida -1 =? ( drop 			| no active
		uIn? 0? ( ; ) drop		| out->0
		sdlb 0? ( drop 1 ; ) |drop	| over->1
		'BtnMouse !
|		id dup 'idh ! 'idfh ! -1 'idfx ! 1 ; )	| in->2(prev)
		id dup 'idh ! 'idfh ! curkey 'fkey ! 1 'fseen ! 2 ; )	| in->2(prev)
	id <>? ( drop 0 ; ) 	|	 active no this->0
|	idfx <>? ( 'idfx ! 2 ; ) | in->2
	drop
	uIn? 0? ( drop
		sdlb 1? ( drop 4 ; ) drop	| active out->4
		-1 'idh ! 5 ; ) drop		| out up->5
	sdlb 1? ( drop 3 ; ) drop 		| active->3
	-1 'idh ! 6 ; 					| click->6		

| 0 - No
| 1 - Start focus
| 2 - In focus
:fkeep | -- ; the focus follows the keyed widget
	fkey 0? ( 'fink ! ; )
	curkey <>? ( drop id idf =? ( -1 'idf ! ) drop ; ) drop
	1 'fseen !
	id dup 'idf ! 'idfh !
	curkey fink =? ( drop id 'idfa ! ; )	| already in
	'fink ! -1 'idfa ! ;

:stFocus | -- flag
	uioff 1? ( drop id idf =? ( tabdir 'idfh +! ) drop 0 ; ) drop
	fkeep
	id idf =? ( idfh =? ( curkey 'fkey ! 1 'fseen ! ) ) drop	| not if the focus is leaving
	id 
	idf <>? ( drop 0 ; )
	idfa <>? ( 'idfa ! $10 ; ) | in 
	drop $20 ; | stay

|-- interactive box
::uiZone | -- ; define the interaction area of the widget (cursor box, one text line high) and compute its mouse and focus state; read it with uiOvr uiClk uiFocus...
	rh 'chx !
	stMouse stFocus or 'uistate ! ;

::uiZoneL | nlines -- ; like uiZone with an area of nlines text lines
	rh * 'chx !
	stMouse stFocus or 'uistate ! ;

::uiZoneW | -- ; like uiZone with the whole cursor box height
	ch 'chx !
	stMouse stFocus or 'uistate ! ;
	
#auxbox
::uiZoneBox | x y w h -- ; set the cursor box to x y w h (the old one is kept for uiBackBox) and use it as the interaction area
	cx cy cw ch 'auxbox w!+ w!+ w!+ w!
	dup 'ch ! 'chx ! 'cw ! 'cy ! 'cx !
	stMouse stFocus or 'uistate ! ;
	
::uiBackBox | -- ; restore the cursor box saved by uiZoneBox
	'auxbox w@+ 'ch ! w@+ 'cw ! w@+ 'cy ! w@ 'cx ! ;
	
	
|--- mouse zone (camera and the like): same words as glimm.r3 / immzone.r3
##wix ##wiy ##wiw ##wih

::immBox | x y w h -- ; zone of immMouse and immZone
	'wih ! 'wiw ! 'wiy ! 'wix ! ;

::immFull | -- ; the zone is the whole screen
	0 0 sw sh immBox ;

::immMouse | -- state ; mouse state (0-6) of the zone, the cursor box is not changed
	wix wiy wiw wih uiZoneBox uistate $f and uiBackBox ;

::immZone | -- ; the zone as interaction area (read it with uiClk uiFocus...), the cursor box is not changed
	wix wiy wiw wih uiZoneBox uiBackBox ;

|-- place to go in drag (index n)	
::uiPlace | n -- ; (drag and drop) the cursor box is the place number n: if the mouse is over it mdrag gets n
	ch 'chx !
	uIn? 0? ( 2drop ; ) drop 'mdragh ! ;


::uiRefocus | -- ; clear the keyboard focus (the first widget takes it)
	-1 'idfa ! ;
::uiFocus>> | -- ; move the keyboard focus to the next widget
	1 'tabdir ! 0 'fkey ! 1 'idfh +! ;
::uiFocus<< | -- ; move the keyboard focus to the previous widget
	-1 'tabdir ! 0 'fkey ! -1 'idfh +! ;

::tabfocus | -- ; action of the Tab key: next widget, or the previous one if shift is down
	keymd 1 and? ( drop uiFocus<< ; ) drop uiFocus>> ;

