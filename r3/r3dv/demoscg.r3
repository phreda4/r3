|MEM 64
| demoscg -- ciudad estatica con culling por grilla (scgrid.r3), base demofwd
|  flechas: mover   espacio: saltar
|  A/Z (o RePag/AvPag): acercar / alejar la camara
|  F3: culling si/no   F4: distancia de dibujo   F6: sombras   ESC: salir
|-----
^r3/lib/rand.r3

^./renderlib.r3
^r3/util/glgfx.r3
^./ss3d.r3
^./scgrid.r3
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
:ticks sys-perfcnt sys0 ;

|----- ciudad: un piso es el sprite BLOQUE escalado para medir c_bw de lado
:CITYN   64 ;
:CELLSZ  16.0 ;
:STREET  4 ;
:CITYHALF CITYN CELLSZ * 2/ ;
:BLOQUE 6 ;			| sprite del bloque en media/ssv/city.ssv

#c_bx #c_bz #c_bw #c_bf #c_bsx #c_bcol #c_cx #c_cz #c_maxh
#nbld
:c_x | i -- x		| centro de la celda i (en x o en z)
	CELLSZ * CITYHALF neg + CELLSZ 2/ + ;

#c_bx #c_bz #c_bw #c_bf #c_bsx #c_bcol #c_maxh #c_cx #c_cz #c_i
:c_color | -- color	| tinte pastel
	$a0 $ff randminmax 24 <<
	$a0 $ff randminmax 16 << or
	$a0 $ff randminmax 8 << or ;
:c_floor | k --
	c_bx
	c_bw pick2 * c_bsx BLOQUE ss3dfloor +
	c_bz
	0 rxyz>q16
	c_bsx BLOQUE c_bcol
	c_bw dup *. 3 * 4 / sqrt.
	sc_add drop ;
:c_bld | x z --		| un edificio de 1 a 6 pisos
	'c_bz ! 'c_bx !
	3.8 5.0 randminmax 'c_bw !
	1 7 randminmax 'c_bf !
	c_bw 100 * BLOQUE ss3dLX / 'c_bsx !
	c_color 'c_bcol !
	0 ( c_bf <? dup c_floor 1+ ) drop
	1 'nbld +! ;
:c_bldo | dx dz --		| edificio en el centro de la manzana + (dx dz) con algo de variacion
	-0.5 0.5 randminmax + c_cz + swap
	-0.5 0.5 randminmax + c_cx + swap
	c_bld ;
:c_block | c --			| manzana de 2x2 edificios
	dup CITYN mod c_x 'c_cx !
	CITYN / c_x 'c_cz !
	-3.7 -3.7 c_bldo 3.7 -3.7 c_bldo -3.7 3.7 c_bldo 3.7 3.7 c_bldo ;
:c_block? | c -- flag	| no es calle
	dup CITYN mod STREET mod 0? ( 2drop 0 ; ) drop
	CITYN / STREET mod 0? ( drop 0 ; ) drop 1 ;

:c_build
	0 'nbld !
	20 sc_size			| celdas de 16.0, como la ciudad
	sc_reset
	0 ( CITYN CITYN * <?
		dup c_block? 1? ( over c_block ) drop
		1+ ) drop
	sc_build ;

|----- jugador y camara
#vd #vr #vpz
#pxp #pyp #pzp
#prot

#camEye -4.0 3.0 0.0
#camTo  0.0 0.0  0.0
#camUp  0.0 1.0  0.0
#camEyeD 0 0 0
#camDist 8.0
#camRot
#vzoom

:camera
	camDist vzoom + 2.0 max 80.0 min 'camDist !
	pyp pzp 1.5 + pxp 'camTo !+ !+ !
	prot 0.5 + neg camrot - 0.02 *. 'camrot +!
	'camEyeD >a
	camrot sincos
	camDist *. pxp + a!+
	camDist 1.1 *. 1.0 + a!+
	camDist *. pyp + a!+
	'camEye >a 'camEyeD >b
	a@ b@+ over - 0.05 *. + a!+
	a@ b@+ over - 0.05 *. + a!+
	a@ b@+ over - 0.05 *. + a!+
	'camEye 'camTo 'camUp rl_camera ;

#walk ( 2 2 2 2 )

:jugador
	pxp pzp 0.5 + pyp
	prot 0.25 - $ffff and 16 << rxyz>q16
	5.0
	msec 7 >> $3 and 'walk + c@
	$ffffff00
	0 ss3dset
	1.4 1.0 1.0 1.0
	pxp pzp 2.0 + pyp 1.0 +
	rl_point_light
	prot neg sincos
	vd *. 'pxp +!
	vd *. 'pyp +!
	vr prot + 'prot !
	pzp vpz +
	0 <=? ( drop 0 'pzp ! 0 'vpz ! ; )
	'pzp !
	-0.005 'vpz +! ;

|----- culling y estadisticas
#cullon 1
#ddi 2
#ddl 30.0 60.0 90.0 150.0 400.0
#drawdist 90.0
#nvis #usec #uavg #fps #fcnt #ft0

:nextdd
	ddi 1+ 5 mod 'ddi !
	ddi 3 << 'ddl + @ 'drawdist ! ;

:sccull | -- n
	cullon 1? ( drop 'camEye 'camTo 1 sc_cull ; ) drop
	1 sc_all ;

:cullobjs
	camFov rl_w rl_h 16 <</ *. drawdist sc_lens
	ticks
	sccull 'nvis !
	ticks swap - 1000000 tfrq */ 'usec !
	usec uavg - 3 >> 'uavg +!
	nvis ss3dlen! ;

:fpsupd
	1 'fcnt +!
	msec ft0 - 500 <? ( drop ; )
	fcnt 1000 * over 2/ + swap / 'fps !
	0 'fcnt ! msec 'ft0 ! ;

:hud
	fini
	2 'fscale !
	$ffffffff 'fcolor !
	16 16 fat
	fps sc_n nvis 1 - "enviados: %d de %d   fps: %d" sprint ftext
	16 48 fat
	uavg usec "culling: %d us   promedio: %d us" sprint ftext
	16 80 fat
	nbld nvis 1 - 100 * sc_n 1 max /
	"enviado: %d%% de la ciudad   edificios: %d" sprint ftext
	16 112 fat
	camDist 16 >> drawdist 16 >> cullon "F3 culling: %d   F4 dist: %d   A/Z camara: %d" sprint ftext
	16 144 fat
	ss3dshadow@ "F6 sombras: %d" sprint ftext
	fend ;

:juego
	camera
	rl_frame_begin
	draw_grid
	jugador
	pxp pzp pyp 50.0 ss3dshadowarea
	cullobjs
	SS3Ddraw
	rl_frame_end
	hud
	GLUpdate
	fpsupd
	SDLkey
	>esc< =? ( exit )
	<f3> =? ( 1 cullon - 'cullon ! )
	<f4> =? ( nextdd )
	<f6> =? ( ss3dshadow@ 1 xor ss3dshadow! )
	<a> =? ( -0.25 'vzoom ! ) >a< =? ( 0 'vzoom ! )
	<z> =? ( 0.25 'vzoom ! ) >z< =? ( 0 'vzoom ! )
	<pgup> =? ( -0.25 'vzoom ! ) >pgup< =? ( 0 'vzoom ! )
	<pgdn> =? ( 0.25 'vzoom ! ) >pgdn< =? ( 0 'vzoom ! )
	<up> =? ( 0.1 'vd ! ) >up< =? ( 0 'vd ! )
	<dn> =? ( -0.1 'vd ! ) >dn< =? ( 0 'vd ! )
	<le> =? ( 0.01 'vr ! ) >le< =? ( 0 'vr ! )
	<ri> =? ( -0.01 'vr ! ) >ri< =? ( 0 'vr ! )
	<spc> =? ( vpz 0? ( 0.18 'vpz ! ) drop )
	drop ;

:viewresize
	sw sh rl_resizewin
	fixFontResize ;

:
	"demo scgrid" 1024 768 GLini GLInfo
	glgfx
	"media/img/VGA8x16.png" 8 16 fload txfont
	"media/ssv/city" $ffff ss3dload
	timerini
	rl_init
	1 rl_grid_init
	'viewresize SDLeventR
	2048 ss3dshadowini
	0.25 0.0008 ss3dshadowbias
	-0.5 8.0 -0.5  1.0 1.0 1.0 2.0 ss3dsun
	1 ss3dshadow!
	c_build
	msec 'ft0 !
	'juego SDLShow
	rl_grid_free
	ss3dshadowend
	rl_shutdown
	SS3Dshutdown
	GLend
	;
