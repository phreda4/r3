| democol - colisiones entre sprites 3d: 3 metodos y tiempo de calculo
| F1 +100  F2 -100  F3 metodo  SPACE pausa  A/D girar  W/S zoom  F4 sombras
|-----
^r3/lib/rand.r3
^./renderlib.r3
^r3/util/glgfx.r3
^./ss3d.r3
^./ss3dshadow.r3
^./rlgrid.r3

|----- reloj de alta resolucion (SDL)
#sys-perfcnt #sys-perffrq #tfrq 1
:timerini
|WIN|	"dll/SDL2.DLL" loadlib
|LIN|	"libSDL2-2.0.so.0" loadlib
|MAC|	"libSDL2.dylib" loadlib
|HAI|	"libSDL2-2.0.so.0" loadlib
	dup "SDL_GetPerformanceCounter" getproc 'sys-perfcnt !
	"SDL_GetPerformanceFrequency" getproc 'sys-perffrq !
	sys-perffrq sys0 'tfrq ! ;
:ticks | -- t
	sys-perfcnt sys0 ;

|----- objetos: x y z vx vy vz hx hy hz radio (80 bytes)
#MAXOBJ 3000
#cobj * 240000
#cspr * 3000
#chit * 3000
#cbox * 72048		| centinela + registros (min top id) + centinela
#csrt * 48048		| centro y radio ordenado: centinela + (x-r id) + centinela
#cnt 0
#pausa 0
#metodo 0
#hits #tests #usec #uavg
#camang 0.0 #camdist 30.0

:]obj | i -- adr
	80 * 'cobj + ;
:]rec | i -- adr
	24 * 'cbox + 24 + ;

:]srt | i -- adr
	4 << 'csrt + 16 + ;

:newobj | i --
	dup ]obj >a
	-14.0 14.0 randminmax a!+
	1.0 7.0 randminmax a!+
	-14.0 14.0 randminmax a!+
	-0.05 0.05 randminmax a!+
	-0.03 0.03 randminmax a!+
	-0.05 0.05 randminmax a!+
	4 randmax 1+ over 'cspr + c!
	dup 'cspr + c@
	dup ss3dLX 4.0 * 0.005 *. a!+
	dup ss3dLY 4.0 * 0.005 *. a!+
	ss3dLZ 4.0 * 0.005 *. a!+
	a> 24 - @ a> 16 - @ max a> 8 - @ max a!	| radio = semilado mayor
	drop ;

:resetrec
	0 ( cnt <? dup dup ]rec 16 + ! dup dup ]srt 8 + ! 1+ ) drop ;

:setcnt | n --
	0 max MAXOBJ min
	cnt ( over <? dup newobj 1+ ) drop
	'cnt ! resetrec ;

|----- movimiento
:bounce | adr min max --	; adr: posicion, adr+24: velocidad
	pick2 @ pick3 24 + @ +			| adr min max p
	over >? ( drop nip over 24 + dup @ abs neg swap ! swap ! ; )
	nip								| adr min p
	over <? ( drop over 24 + dup @ abs swap ! swap ! ; )
	nip swap ! ;

:moveobj
	0 ( cnt <?
		dup ]obj
		dup -15.0 15.0 bounce
		dup 8 + 1.0 8.0 bounce
		16 + -15.0 15.0 bounce
		1+ ) drop ;

|----- AABB empaquetado: 21 bits por eje, x en 42
:pack | x y z -- v
	swap 21 << or swap 42 << or ;

:buildbox
	0 ( cnt <?
		dup ]rec >a
		a> 16 + @ ]obj >b
		b> @ b> 48 + @ - 32.0 + 4 >>
		b> 8 + @ b> 56 + @ - 32.0 + 4 >>
		b> 16 + @ b> 64 + @ - 32.0 + 4 >>
		pack dup a!+
		b> 48 + @ 3 >> b> 56 + @ 3 >> b> 64 + @ 3 >> pack +
		$4000020000100000 + $40000200001 - a!
		1+ ) drop
	-1 'cbox !
	$7fffffffffffffff cnt ]rec ! ;

:mark | id --
	'chit + 1 swap c! ;

:onbox | a b --
	16 + @ mark 16 + @ mark
	1 'hits +! ;

:pair | a b -- a b
	1 'tests +!
	over 8 + @ over @ -
	pick2 @ pick2 8 + @ swap -
	and $4000020000100000 and
	$4000020000100000 =? ( pick2 pick2 onbox ) drop ;

|----- 1: fuerza bruta
:brute
	0 ]rec ( cnt ]rec <?
		dup 24 + ( cnt ]rec <? pair 24 + ) drop
		24 + ) drop ;

|----- 2: ordenar y barrer
:sink | hueco -- hueco
	( dup 24 - @ pick2 >? drop		| min hueco
		dup dup 24 - 3 move
		24 - ) drop ;

#ktop #kid
:isort
	1 ( cnt <?
		dup ]rec dup 8 + @ 'ktop ! dup 16 + @ 'kid !
		dup @ swap sink				| i min hueco
		swap over !
		ktop over 8 + ! kid swap 16 + !
		1+ ) drop ;

:sweep1 | a -- a
	dup 8 + @ $4000020000100000 - $40000200001 + $3ffffc0000000000 and
	over 24 +					| a xlim b
	( dup @ pick2 <? drop
		pick2 over pair 2drop
		24 + ) drop 2drop ;

:sweep
	isort
	0 ]rec ( cnt ]rec <? sweep1 24 + ) drop ;

|----- 3: centro y radio (fuerza bruta)
:onsph | a b --
	'cobj - 80 / mark 'cobj - 80 / mark
	1 'hits +! ;

:sph | a b -- a b
	1 'tests +!
	over @ over @ - dup *
	pick2 8 + @ pick2 8 + @ - dup * +
	pick2 16 + @ pick2 16 + @ - dup * +
	pick2 72 + @ pick2 72 + @ + dup *
	<? ( pick2 pick2 onsph ) drop ;

:spheres
	0 ]obj ( cnt ]obj <?
		dup 80 + ( cnt ]obj <? sph 80 + ) drop
		80 + ) drop ;

:buildsrt
	0 ( cnt <?
		dup ]srt dup 8 + @ ]obj
		dup @ swap 72 + @ - swap !
		1+ ) drop
	$8000000000000000 'csrt !
	$7fffffffffffffff cnt ]srt ! ;

:sinks | min hueco -- min hueco
	( dup 16 - @ pick2 >? drop
		dup dup 16 - 2 move
		16 - ) drop ;

:isorts
	1 ( cnt <?
		dup ]srt dup 8 + @ 'kid !
		dup @ swap sinks			| i min hueco
		swap over !
		kid swap 8 + !
		1+ ) drop ;

:sweeps1 | ra -- ra
	dup 8 + @ ]obj				| ra pa
	dup @ over 72 + @ +			| ra pa xlim
	pick2 16 +					| ra pa xlim rb
	( dup @ pick2 <? drop
		pick2 over 8 + @ ]obj sph 2drop
		16 + ) drop 3drop ;

:sweepsph
	buildsrt isorts
	0 ]srt ( cnt ]srt <? sweeps1 16 + ) drop ;

|----- calculo medido
:collide
	'chit 0 MAXOBJ cfill
	0 'hits ! 0 'tests !
	ticks
	metodo
	0 =? ( buildbox brute )
	1 =? ( buildbox sweep )
	2 =? ( spheres )
	3 =? ( sweepsph )
	drop
	ticks swap - 1000000 tfrq */ 'usec !
	uavg 0? ( drop usec 'uavg ! ; )
	usec over - 3 >> + 'uavg ! ;

|----- dibujo
#q0

:objcolor | i -- color
	'chit + c@ 1? ( drop $ff303000 ; ) drop $ffffff00 ;

:drawobj
	0 ( cnt <?
		dup >b
		dup ]obj >a
		a@+ a@+ a@ q0 4.0		| i x y z q escala
		b> 'cspr + c@			| ... spr
		b> objcolor b>			| ... spr color i
		ss3dset
		1+ ) drop ;

:nombre | -- ""
	metodo
	0 =? ( drop "fuerza bruta AABB" ; )
	1 =? ( drop "ordenar y barrer AABB" ; )
	2 =? ( drop "centro y radio (bruta)" ; )
	drop "centro y radio ordenado" ;

#camEye 0.0 0.0 0.0
#camTo 0.0 2.0 0.0
#camUp 0.0 1.0 0.0

:camera
	camang sincos camdist *. 'camEye ! camdist *. 'camEye 16 + !
	camdist 0.5 *. 'camEye 8 + !
	'camEye 'camTo 'camUp rl_camera ;

:hud
	fini
	2 'fscale !
	$ffffffff 'fcolor !
	16 16 fat nombre "F3 metodo: %s" sprint ftext
	16 48 fat cnt "objetos: %d   (F1/F2)" sprint ftext
	16 80 fat uavg usec "tiempo: %d us   promedio: %d us" sprint ftext
	16 112 fat tests hits "colisiones: %d   pares probados: %d" sprint ftext
	16 144 fat pausa "SPACE pausa:%d  A/D W/S camara  F4 sombras" sprint ftext
	fend ;

:cambiar
	metodo 1+ 4 mod 'metodo ! 0 'uavg ! ;

:juego
	pausa 0? ( moveobj ) drop
	collide
	camera
	rl_frame_begin
	draw_grid
	ss3dreset
	drawobj
	SS3Ddraw
	rl_frame_end
	hud
	GLUpdate
	SDLkey
	>esc< =? ( exit )
	<f1> =? ( cnt 100 + setcnt 0 'uavg ! )
	<f2> =? ( cnt 100 - setcnt 0 'uavg ! )
	<f3> =? ( cambiar )
	<f4> =? ( ss3dshadow@ 1 xor ss3dshadow! )
	<spc> =? ( pausa 1 xor 'pausa ! )
	<a> =? ( 0.02 'camang +! )
	<d> =? ( -0.02 'camang +! )
	<w> =? ( -1.0 'camdist +! )
	<s> =? ( 1.0 'camdist +! )
	drop ;

:viewresize
	sw sh rl_resizewin
	fixFontResize ;

:
	"democol - colisiones" 1024 768 GLini GLInfo
	glgfx
	"media/img/VGA8x16.png" 8 16 fload txfont
	timerini
	"media/ssv/dino" 3000 ss3dload
	rl_init
	1 rl_grid_init
	'viewresize SDLeventR
	2048 ss3dshadowini
	1 ss3dshadowauto
	0 3.0 0 24.0 ss3dshadowarea
	-0.5 8.0 -0.5 1.0 1.0 1.0 2.0 ss3dsun
	1 ss3dshadow!
	0 rxyz>q16 'q0 !
	500 setcnt
	'juego SDLShow
	rl_grid_free
	ss3dshadowend
	rl_shutdown
	SS3Dshutdown
	GLend
	;
