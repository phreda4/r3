| floodit ! 
| PHREDA 2023
^r3/lib/rand.r3
^r3/lib/sdl2gfx.r3
^r3/lib/gui/rimmsdl.r3
^r3/lib/gui/rimmwid.r3

#map * $ffff
#w 8 #h 8 
#turn 0
#state * 32

:]map | x y -- adr
	w * + 'map + ;

:makemap | --
	'map w h * ( 1? 1 - 
		6 randmax rot c!+
		swap ) 2drop ;

:xymap | x y -- x y xs ys
	over 4 << 8 + over 4 << 8 + ;
	
#colors $ff0000 $ff00 $ff $ffff00 $ffff $ff00ff

:drawc	| x y -- x y
	2dup ]map c@ 3 << 'colors + @ color
	xymap 16 dup frect ;
	
:drawmap
	0 ( w <? 0 ( h <? drawc 1 + ) drop 1 + ) drop ;

:mapwin? | -- 0/1
	'map c@+ swap 
	w h * 1 - over + swap 
	( over <? 
		c@+ pick3 <>? ( 4drop 0 ; ) drop
		) 3drop 1 ; 

#colnow
#colold

|----------- fill
#last>

:addcell | x y -- 
	swap 0 <? ( 2drop ; ) w >=? ( 2drop ; ) 
	swap 0 <? ( 2drop ; ) h >=? ( 2drop ; )
	2dup ]map c@ colold <>? ( 3drop ; ) drop
	2dup last> c!+ c!+ 'last> !
	]map colnow swap c! ;
	
:markcell | x y --
	over 1 - over addcell
	over 1 + over addcell
	over over 1 - addcell
	1 + addcell ;

:fillcol | x y --
	2dup ]map c@ colnow =? ( 3drop ; )
	'colold !
	here 'last> !
	addcell
	here ( last> <? 
		c@+ swap c@+ rot markcell
		) drop ;
		
|-----------		
:reset	'h ! 'w ! makemap  0 'turn ! "" 'state strcpy ;
:reset1 10 10 reset ;
:reset2 20 20 reset ;
:reset3 30 30 reset ;

:floodit | color --
	'colnow ! 
	0 0 fillcol 
	1 'turn +!
	mapwin? 1? ( "Win !" 'state strcpy ) 
	drop ;
	
:game
	0 cls
	
	drawmap
	
	uiStart
	8 4 uiPad
	
	
	0.3 %w uiE
	$ffffff txrgb
	ui..
	"Floodit !" uiLabelC
	ui..
	stInfo
	'reset1 "Beginner" uiRbtn
	'reset2 "Intermediate" uiRbtn
	'reset3 "Advance" uiRbtn 
	ui..
	'state uiLabelC	
	turn "turn:%d" sprint uiLabel
	ui..
	stDang
	'exit "Exit" uiRbtn 
	
	0.1 %h uiS
	6 1 uiGrid
	'colors 0 ( 6 <? 
		swap @+ color swap 2 uiRFill
		uiZoneW
		[ dup floodit ; ] uiClk
		uiNext 1+ ) 2drop
	
	uiEnd
	
	SDLredraw
	SDLkey
	>esc< =? ( exit )
	drop ;

:	
	msec time rerand
	"Floodit!" 800 600 SDLinit
	"media/ttf/ProggyClean.ttf" 32 txload txfont
	reset1
	'game SDLshow
	SDLquit 
	;
