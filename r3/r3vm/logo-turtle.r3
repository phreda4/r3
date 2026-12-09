| logo-turtle: motor de r3logo
| tortuga + canvas persistente + palabras para la rcodevm
| PHREDA 2026
|
| uso (ver r3logo.r3):
|   lg.ini ( font -- )         canvas y palabras (despues de SDLinit)
|   lg.compile ( "prog" "cmd" -- err )   arma programa + : cmd ; y lo compila
|   lg.update ( -- )          una tajada de la vm (una vez por cuadro)
|   lg.draw ( x y -- )        fondo + canvas + tortuga en x y (lgwid x lghei)
|   lg.stop lg.clear lg.reset lg.say
|
| valores de la vm: enteros de 32 bits; angulos en grados; coordenadas en pixeles,
| centro del canvas = 0 0, y hacia arriba; rumbo 0 = arriba, sentido horario
|-------------------------
^r3/lib/str.r3
^r3/lib/mem.r3
^r3/lib/math.r3
^r3/lib/rand.r3
^r3/lib/sdl2gfx.r3
^r3/util/txfont.r3
^./rcodevm.r3

::lgwid 640 ;
::lghei 480 ;

|------------------- estado de la tortuga (x y en 16.16)
##lgx 0 ##lgy 0
##lgh 0				| rumbo: angulo binario (1.0 = vuelta)
##lgpen 1			| lapiz abajo
##lgcol $ffffff ##lgsiz 1 ##lgbg $000000
##lgshow 1			| tortuga visible
##lgspeed 10			| comandos visibles por cuadro (0 = sin limite)

##lgtex 0			| canvas (transparente)
#lgfont 0			| fuente de rotulo
#lgwait 0			| msec en que sigue la espera

#lgpal $000000 $0000ff $00ff00 $00ffff $ff0000 $ff00ff $ffff00 $ffffff
$9b603b $c58812 $64a240 $78bbbb $ff9577 $9071d0 $ffa300 $b7b7b7

|------------------- log de salida (print)
##lglog * 4096

:lgcap | -- ; si el log se llena descarta la primera mitad
	'lglog count nip 3500 <? ( drop ; ) drop
	'lglog 1500 + >>cr 1+ 'lglog strcpy ;

::lg.say | "str" -- ; adds a line to the log. Uses A, B
	lgcap
	ab[ >b 'lglog count + >a		| B reads the text, A writes at the end of the log
	( cb@+ 1? ca!+ ) drop
	13 ca!+ 0 ca!
	]ba ;

::lg.sayclr | --
	0 'lglog c! ;

|------------------- dibujo en el canvas
:lgsx | x -- px		; 16.16 a pixel del canvas
	$8000 + int. lgwid 2/ + ;
:lgsy | y -- py
	neg $8000 + int. lghei 2/ + ;

:half | v -- o ; v * size / len / 2 rounded to the nearest (len in B). Uses B. 16.16 keeps the
	| precision: truncating first made some diagonal lines at size 2 vanish
	lgsiz * 65536 b> */ 1 >> $8000 + 16 >> ;

:perp | dx dy -- ox oy ; half width normal of the vector: (-dy dx) * size / len / 2. Uses B
	2dup dup * swap dup * + sqrt		| dx dy len
	0? ( drop ; )				| zero length: dx dy are 0 0, they are the offsets
	>b neg half swap half ;

| A = ox and B = oy while the quad is drawn. polyop and polyline use A without
| saving it, so each call is protected with ab[ ]ba.
:vp | x y -- x+ox y+oy ; uses A, B
	b> + swap a> + swap ;
:vm | x y -- x-ox y-oy ; uses A, B
	b> - swap a> - swap ;
:pop | x y --
	ab[ polyop ]ba ;
:pln | x y --
	ab[ polyline ]ba ;

:cap | x y -- x y ; round cap of radius size/2 (keeps the point)
	2dup lgsiz 2/ -rot fcircle ;

:caps | x1 y1 x2 y2 -- x1 y1 x2 y2 ; uses A, B
	lgsiz 3 >=? ( drop cap 2swap cap 2swap ; ) drop
	a> b> or 1? ( drop ; ) drop		| normal quad: no caps
	cap 2swap cap 2swap ;			| zero length: a dot

:thick | x1 y1 x2 y2 -- ; line with width: a quad (fan of two triangles) and round caps
	ab[
	over pick4 - over pick4 - perp		| x1 y1 x2 y2 ox oy
	>b >a
	caps 2swap
	2dup vp pop vm pln			| A+o A-o
	2dup vm pln vp pln			| B-o B+o
	]ba ;

:seg | x1 y1 x2 y2 --
	lgcol color
	lgsiz 1 >? ( drop thick ; ) drop
	line ;

:lgto | nx ny -- ; mueve la tortuga, dibuja si el lapiz esta abajo
	lgpen 0? ( drop 'lgy ! 'lgx ! ; ) drop
	lgx lgsx lgy lgsy 2swap			| x1 y1 nx ny
	2dup 'lgy ! 'lgx !
	lgsy swap lgsx swap seg ;

:lgclr | -- ; borra el canvas (el destino ya es el canvas)
	SDLrenderer 0 0 0 0 SDL_SetRenderDrawColor
	SDLrenderer SDL_RenderClear ;

::lg.clear | --
	SDLrenderer lgtex SDL_SetRenderTarget
	lgclr
	SDLrenderer 0 SDL_SetRenderTarget ;

::lg.reset | --
	0 'lgx ! 0 'lgy ! 0 'lgh ! 1 'lgpen ! $ffffff 'lgcol ! 1 'lgsiz ! $000000 'lgbg ! 1 'lgshow ! ;

|------------------- vm: entrada y salida de valores
:vp | -- n ; entero desde la pila de la vm
	vmpop 32 >> ;
:vk | n -- ; entero a la pila de la vm
	32 << vmpush ;

#cyc #cmds

:cost | -- ; un comando visible: al agotar los del cuadro termina la tajada
	-1 'cmds +! cmds 1 <? ( 0 'cyc ! ) drop ;

:deg>b | grados -- bangle
	16 << 360 / $ffff and ;
:b>deg | bangle -- grados
	360 * $8000 + 16 >> 360 mod ;

|------------------- palabras de la tortuga
:lgmove | dist --
	lgh swap fix. polar lgy + swap lgx + swap lgto ;

:ifd vp lgmove cost ;
:ibk vp neg lgmove cost ;
:irt vp deg>b lgh + $ffff and 'lgh ! cost ;
:ilt vp deg>b neg lgh + $ffff and 'lgh ! cost ;
:ihome 0 0 lgto 0 'lgh ! cost ;
:isetpos vp fix. vp fix. swap lgto cost ;
:isetx vp fix. lgy lgto cost ;
:isety lgx vp fix. lgto cost ;
:iseth vp deg>b 'lgh ! cost ;
:ixcor lgx $8000 + int. vk ;
:iycor lgy $8000 + int. vk ;
:iheading lgh b>deg vk ;
:itowards | x y -- deg
	vp lgy int. - vp lgx int. - atan2 $ffff and b>deg vk ;

:ipu 0 'lgpen ! ;
:ipd 1 'lgpen ! ;
:icolor vp $ffffff and 'lgcol ! ;
:ipc vp $f and 3 << 'lgpal + @ 'lgcol ! ;
:irgb | r g b --
	vp $ff and vp $ff and 8 << or vp $ff and 16 << or 'lgcol ! ;
:isize vp 1 max 64 min 'lgsiz ! ;
:ibg vp $ffffff and 'lgbg ! ;

:ics lgclr 0 'lgx ! 0 'lgy ! 0 'lgh ! cost ;
:iclean lgclr cost ;
:iht 0 'lgshow ! ;
:ist 1 'lgshow ! ;

|--- circle with width: polygon of 48 sides, the radius lives in B
:cpt | i -- sx sy ; point i of the circle (i/48 of a turn), radius in B. Uses B
	16 << 48 / b> fix. polar
	lgy + lgsy swap lgx + lgsx swap ;

:ring | r --
	ab[ >b
	0 ( 48 <?
		dup cpt pick2 1 + cpt seg
		1 + ) drop
	]ba ;

:icircle
	vp lgsiz 1 >? ( drop ring cost ; ) drop		| r
	lgcol color lgx lgsx lgy lgsy circle cost ;

:idisc
	lgcol color vp lgx lgsx lgy lgsy fcircle cost ;

:idot
	lgcol color
	lgsiz 1 >? ( drop lgsiz 2/ lgx lgsx lgy lgsy fcircle cost ; ) drop
	lgx lgsx lgy lgsy point cost ;

:ilabel | "texto" --
	vp data + txfont@ swap
	lgfont txfont
	lgcol txrgb
	lgx lgsx lgy lgsy txh 2/ - txat
	txwrite txfont cost ;

:iprint vp data + lg.say ;
:iprintn vp .d lg.say ;
:iwait vp msec + 'lgwait ! 0 'cyc ! ;
:irand vp 1 max randmax vk ;
:isin vp deg>b sin vk ;
:icos vp deg>b cos vk ;
:i*. vp vp *. vk ;
:i/. vp vp swap 0? ( 2drop 0 vk ; ) /. vk ;
:ifix. vp fix. vk ;
:iint. vp int. vk ;

|------------------- interfaz con la vm
#wordt * 1024
#words
	"fd" "bk" "rt" "lt" "home" "setpos" "setx" "sety"
	"seth" "xcor" "ycor" "heading" "towards" "pu" "pd" "color"
	"pc" "rgb" "size" "bg" "cs" "clean" "ht" "st"
	"circle" "disc" "dot" "label" "print" "printn" "wait" "rand"
	"sin" "cos" "*." "/." "fix." "int."
	0
#worde
	ifd ibk irt ilt ihome isetpos isetx isety iseth ixcor
	iycor iheading itowards ipu ipd icolor ipc irgb isize ibg
	ics iclean iht ist icircle idisc idot ilabel iprint iprintn
	iwait irand isin icos i*. i/. ifix. iint.
#wordd (
	$f1 $f1 $f1 $f1 $00 $e2 $f1 $f1 $f1 $10 $10 $10 $f2 $00 $00 $f1
	$f1 $d3 $f1 $f1 $00 $00 $00 $00 $f1 $f1 $00 $f1 $f1 $f1 $f1 $01
	$01 $01 $f2 $f2 $01 $01
	)

|------------------- mensajes de error (indice = terror - 1)
#lgmsgs "Ok" "Block bad close" "Core word without address" "Address does not exist"
"Word not found" "Stack empty" "Lonely conditional" "Unbalanced stack"
"Division by zero" "No data address" "No code address"
"No start word: : ... ;" "Bad string" "Start word does not end"
"Stack overflow" "Dictionary full" "Error" 0

::lg.errmsg | err -- "texto"
	1- 0 max 16 min 'lgmsgs
	( swap 1? 1 - swap >>0 ) drop ;

|------------------- compilacion y ejecucion
##lgrun 0			| 0 nada | 1 corriendo | 2 termino | 3 error
##lgerr 0			| codigo de error
##lgepos 0			| posicion del error en el texto armado
##lgulen 0			| largo del programa (el comando va despues)
#lgcpu 0
#lgbase 0 #lgmk 0

::lg.stop | --
	0 'lgrun !
	lgmk 0? ( drop ; ) drop
	empty 0 'lgmk ! ;

:addcmd | "cmd" --
	dup c@ 0? ( 2drop ; ) drop
	,cr ": " ,s ,s " ;" ,s ,cr ;

::lg.compile | "prog" "cmd" -- err
	lg.stop
	mark 1 'lgmk !
	here 'lgbase !
	swap ,s here lgbase - 'lgulen !
	addcmd 0 ,c
	0 'lgwait !
	lgbase vmcompile			| 'str terror
	1 >? ( dup 'lgerr ! swap lgbase - 'lgepos !
		empty 0 'lgmk ! 3 'lgrun ! ; )
	2drop vmcpu 'lgcpu ! 1 'lgrun ! 0 ;

:vmtick1 | -- ; one instruction; cyc = 0 ends the slice (finished or error)
	-1 'cyc +!
	ip 0? ( drop 0 'cyc ! ; ) drop
	vmstepip
	terror 1 >? ( 0 'cyc ! ) drop ;

:lgbudgets | -- ; comandos visibles y pasos de vm para este cuadro
	lgspeed 0? ( drop 100000 'cmds ! 200000 'cyc ! ; )
	'cmds ! 20000 'cyc ! ;

::lg.update | -- ; una tajada de la vm
	lgrun 1 <>? ( drop ; ) drop
	msec lgwait <? ( drop ; ) drop
	lgcpu vm@
	SDLrenderer lgtex SDL_SetRenderTarget
	lgbudgets
	0 'terror !
	( cyc 0 >? drop vmtick1 ) drop
	SDLrenderer 0 SDL_SetRenderTarget
	terror 1 >? ( 'lgerr ! ip 8 - vm2src lgbase - 'lgepos ! 3 'lgrun ! ; ) drop
	ip 0? ( drop 2 'lgrun ! ; ) drop
	lgcpu vm! ;

|------------------- dibujo en pantalla
|------------------- drawing on screen
:tp | cx cy ang len -- x y ; point of the turtle on screen
	fix. polar int. neg rot + -rot int. + swap ;

:tpa | cx cy off len -- x y ; relative to the heading
	swap lgh + $ffff and swap tp ;

:turtle | cx cy -- ; the arrow, center at cx cy
	$40e040 color
	2dup $a000 9 tpa 2swap
	2dup $6000 9 tpa 2swap
	0 12 tpa ab[ triangle ]ba ;			| triangle uses A without saving it

::lg.draw | x y -- ; background, canvas and turtle with the corner at x y
	lgbg color 2dup lgwid lghei frect
	2dup lgtex image
	lgshow 0? ( 3drop ; ) drop
	lgy lgsy + swap lgx lgsx + swap turtle ;

::lg.ini | font -- ; despues de SDLinit
	'lgfont !
	SDLrenderer $16462004 2 lgwid lghei SDL_CreateTexture
	dup 'lgtex ! 1 SDL_SetTextureBlendMode
	lg.clear lg.reset 0 'lgrun !
	'wordt 'words vmlistok
	'wordt 'worde 'wordd vmcpuio ;
