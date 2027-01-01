| ChipA - strudel sudaca
| PHREDA 2026

^r3/lib/gui/rimmsdl.r3
^r3/lib/gui/rimmedit.r3

^./gamesfx.r3

#font1
#font2

#code * $10000	| texto del editor

|------------
|-----------
:drawbuffer
	$ffffff color
	'outbuffer >a 
	0 ( cw <? 1+
		da@+ 
		over cx +
		over $7fff + 10 >> $3f and cy + point
		over cx +
		swap 16 >> $7fff + 10 >> $3f and cy + 32 + point
		) drop ;	
		
|------------ musica: pista 0 de gamesfx (eval.r3 + smtick/smplayhz, precision de muestra)
#trk 0
:t0 trk sfxtrk ;			| registro de parametros de la pista
|  Play evalua el texto: si ya suena, el patron nuevo entra en el proximo ciclo y sigue el compas
#bpm 120

:play
	'code trim dup c@ 0? ( 2drop ; ) drop
	trk swap bpm sfxtrkplay ;

:stop
	trk sfxtrkstop ;

:restart
	stop play ;

:debug2
	trk sfxtrkcycle "cycle %d" sprint uiLabel
	trk sfxtrkplaying "playing %d" sprint uiLabel
	stack> 'stack - 3 >> "events %d" sprint uiLabel
	voice> 'voice - 6 >> "voices %d" sprint uiLabel ;

|-----------------------------
:ap | --			| aplica los parametros si el ultimo widget cambio
	uiEx? 1? ( trk sfxtrkapply ) drop ;

:kh | -- ; alto de una perilla
	80 'ch ! ;

:gui
	font1 txfont
	uiStart
	4 4 uiPad
	$ffffff color
	
	0.05 %h uiN $004800 color uiWinBox frect
	"r3ChipA - [f1] play/eval [f2] stop [f3] restart [esc] exit" uiLabel
	
	0.02 %h uiS
	
	0.01 %w uiO
	0.6 %w uiO $181818 color uiWinBox frect
	font2 txfont
	'code $10000 uiTextEdit
	
	0.2 %w uiO $484848 color uiWinBox frect
	stLink 
	font1 txfont
	
	"BPM" uiLabelC
	kh 20 300 'bpm uiKnobi
	uiEx? 1? ( trk bpm sfxtrkbpm ) drop
	240.0 bpm / "%fsec" sprint uiLabelC
	
	'play "Play" uiRBtn 
	'stop "Stop" uiRBtn 
	'restart "Restart" uiRBtn 
	stDang 'exit "Exit" uiRBtn 
	stInfo
	
	drawbuffer
	
	uiRest
	$181818 color uiWinBox frect
	
	"* Instrument *" uiLabelC
	"Wave" uiLabel
	t0 tkwave 'sfxtnames uiCombo ap
	2 uiCols
	"Attack" uiLabelC "Decay" uiLabelC
	kh 0.0 1.0 t0 tka uiKnobf ap
	kh 0.0 2.0 t0 tkd uiKnobf ap
	"Sustain" uiLabelC "Release" uiLabelC
	kh 0.0 1.0 t0 tks uiKnobf ap
	kh 0.0 3.0 t0 tkr uiKnobf ap
	"Volume" uiLabelC "Curve" uiLabelC
	kh 0.0 2.0 t0 tkvol uiKnobf ap
	kh 0 3 t0 tkcrv uiKnobi ap
	"Detune" uiLabelC "" uiLabelC
	kh 0.0 0.05 t0 tkdet uiKnobf ap
	1 uiCols
	
	debug2
	
	uiEnd
	;

#ex1 |"< {a b c } {d e f} > a ~ " 
"<[g4@0.75 g4@0.25 a4 g4 c5 b4]
[g4@0.75 g4@0.25 a4 g4 d5 c5]
[g4@0.75 g4@0.25 g5 e5 c5 b4 a4]
[f5@0.75 f5@0.25 e5 c5 d5 c5] ~>"

#ex2
"{<
[e5 [b4 c5] d5 [c5 b4]]
[a4 [a4 c5] e5 [d5 c5]]
[b4 [~ c5] d5 e5]
[c5 a4 a4 ~]
[[~ d5] [~ f5] a5 [g5 f5]]
[e5 [~ c5] e5 [d5 c5]]
[b4 [b4 c5] d5 e5]
[c5 a4 a4 ~]
>
<
[[e2 e3]*4]
[[a2 a3]*4]
[[g#2 g#3]*2 [e2 e3]*2]
[a2 a3 a2 a3 a2 a3 b1 c2]
[[d2 d3]*4]
[[c2 c3]*4]
[[b1 b2]*2 [e2 e3]*2]
[[a1 a2]*4]
>}"
	
#escbusy 0

:escmark | -- ; al apretar ESC: lo usa un combo abierto o la busqueda?
	SDLkey <esc> <>? ( drop ; ) drop
	uiPopup? edfinding or escbusy or 'escbusy ! ;

:escexit | -- ; al soltar ESC: salir solo si nadie lo uso
	escbusy 0 'escbusy !
	1? ( drop ; ) drop exit ;

:main
	$0 cls
	escmark
	gui	
	
	SDLredraw
	SDLkey
	>esc< =? ( escexit )
	<f1> =? ( play )
	<f2> =? ( stop )
	<f3> =? ( restart )
	<f4> =? ( 'ex1 edloadmem )
	<f5> =? ( 'ex2 edloadmem )
	drop 
	sfxupdate
	;

||||||||||||||||||||||||||||||||||||||||||||||||||||||||||
:
	"Chipa" 1024 720 SDLinit
	"media/ttf/Roboto-bold.ttf" 18 txload 'font1 !
	"media/ttf/RobotoMono-Bold.ttf" 22 txload 'font2 !
	
	sfxinit0
	
	'main SDLshow
	SDLquit 
;
