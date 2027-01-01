| RIMM table: header and rows of cells with selection, scroll and keys
|
|   uiTableHead | 'wts "headers" --   header row; the strings end with an empty one;
|                                     'wts as in uiColsW (positive = proportion, negative = pixels)
|   uiTable     | 'var lines nrows 'cell --  body under the header
|     'var   TWO cells: selected row, first row shown
|     'cell  ( row col -- "text" ) gives the text of a cell
|
^r3/lib/gui/rimmwid.r3

#tx * 64 #tw * 64	| x and width of each column (16 x int32)
#tn			| columns
#tvar #tlines #trows #tcell
#thead
#ty			| y of the row being drawn

:count0 | adr -- n ; number of strings of the list
	0 swap ( dup c@ 1? drop >>0 swap 1+ swap ) 2drop ;

::uiTableHead | 'wts "headers" -- ; header of the table
	dup count0 16 min 'tn ! 'thead !
	tn uiColsW
	colFillN fx flpadx + cy fw flpadx 2* - rh frect
	thead 0 ( tn <?
		cx over 2 << 'tx + d!
		cw over 2 << 'tw + d!
		swap dup colText uiLabelC >>0
		swap 1+ ) 2drop
	1 uiCols ;

:row | -- n ; row under the mouse
	sdly cy - rh / tvar 8 + @ + ;

:tsel | n -- ; select the row and scroll to it
	trows 1- min 0 max
	dup tvar !
	tvar 8 + @ over min
	swap tlines - 1+ max
	tvar 8 + ! uiEx! ;

:tkeys | --
	sdlkey
	<up> =? ( tvar @ 1- tsel )
	<dn> =? ( tvar @ 1+ tsel )
	<pgup> =? ( tvar @ tlines - tsel )
	<pgdn> =? ( tvar @ tlines + tsel )
	<tab> =? ( tabfocus )
	drop ;

:tclick | --
	row trows <? ( tsel ; ) drop ;

:twheel | --
	uiState $f and 0? ( drop ; ) drop
	sdlw 0? ( drop ; )
	tvar 8 + @ swap -
	trows tlines - min 0 max tvar 8 + !
	0 'sdlw ! ;

:tcellr | r c -- r c ; one cell of the row r
	dup 2 << 'tx + d@ ty pick2 2 << 'tw + d@ rh gclipPush
	2dup tcell ex			| r c "text"
	over 2 << 'tx + d@ 4 + ty rh txh - 2/ + txat txwrite
	gclipPop ;

:tline | r -- ; draw the row r at ty
	trows >=? ( drop ; )
	tvar @ =? ( colFill cx ty cw rh frect )
	colText
	0 ( tn <? tcellr 1+ ) 2drop ;

::uiTable | 'var lines nrows 'cell -- ; body of the table, under uiTableHead
	'tcell ! 'trows ! 'tlines ! 'tvar !
	tlines uiZoneL
	skinField sk
	'tkeys uiFocus
	'tclick uiClk
	twheel
	cy 'ty !
	0 ( tlines <?
		dup tvar 8 + @ + tline
		rh 'ty +! 1+ ) drop
	chx uiAdvH ;
