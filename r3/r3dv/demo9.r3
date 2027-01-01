|MEM 64
| demo9 r3dv - multi3dsprite (ssmodel.r3): jerarquias de 3dsprites con poses y clips
| PHREDA 2026
|
| A: cubo de 64x64x64 = 8 sprites de 32^3 (globe) pegados, bajo un nodo raiz; clip "explotar"
| B: brazo articulado (huesos sin voxeles + sprites cilindro/cubo/piramide); clip "saludo"
| C: dado (cubo solido con puntos) que avanza por el piso girando sobre una arista, cara por cara,
|    sin rebotar: recorre un cuadrado de 8 x 8 giros alrededor de A y B
| Los modelos se guardan/cargan como .ssm (si no existen se arman por programa y se guardan).
| mouse: arrastrar = rotar camara, rueda = zoom | ESPACIO = pausa | R = reiniciar | C = seguir al dado
| F1 = sombras | F2 = SSAO

^./renderlib.r3
^./ss3d.r3
^./ss3dshadow.r3
^./ssmodel.r3
^./rlgrid.r3
^r3/lib/gui/rimmgl.r3
^r3/lib/gui/rimmwid.r3

|----------------------------------
| camara orbital (gira alrededor de camTo)
#cam_yaw  -0.785398
#cam_pit   0.1
#cam_dist  7.5

#camEye 0 0 0
#camTo  0.0 0.5 0.0
#camUp  0.0 1.0 0.0

#follow 0		| 1 = la camara sigue al dado

:calcam
	'camTo >b
	'camEye >a
	cam_yaw cos cam_pit cos *. cam_dist *. b@+ + a!+
	cam_pit sin cam_dist *. b@+ + a!+
	cam_yaw sin cam_pit cos *. cam_dist *. b@ + a!
	'camEye 'camTo 'camUp rl_camera ;

#xp #yp
:movecam
	sdlx dup xp - 0.002 * 'cam_yaw +! 'xp !
	sdly dup yp - neg 0.002 *
	cam_pit + 0.4 min -0.02 max 'cam_pit !
	'yp ! ;

:wheelcam
	SDLw 0? ( drop ; ) neg
	0.6 * cam_dist + 2.0 max 20.0 min 'cam_dist ! ;

:lerpt | 'v meta --		; acerca la variable a la meta
	over @ - 0.06 *. swap +! ;

#rpx 0 #rpy 0 #rpz 0		| centro del dado en el mundo (lo calcula updroll)

:camgoal | -- gx gz
	follow 0? ( drop 0 0 ; ) drop
	rpx rpz ;

:followcam
	camgoal
	'camTo 16 + swap lerpt
	'camTo swap lerpt ;

|----------------------------------
| sol con sombras + luces puntuales
#sun_az 0.625
#sun_el 0.237
#shadowon 1

:setsun
	sun_el cos sun_az cos *.
	sun_el sin
	sun_el cos sun_az sin *.
	1.0 1.0 1.0 1.0 ss3dsun ;

:luz
	1.4
	0.2 0.2 1.0
	msec 3 <<
	dup cos -3 * over sin -3 * 1.0 +
	rot sin 2.5 *.
	rl_point_light
	1.2
	1.0 0.2 0.2
	msec 3 <<
	dup cos 3 * over sin 3 * 1.0 +
	rot 0.5 + sin 2.5 *.
	rl_point_light ;

|----------------------------------
| el sprite 0 del vox.ssv es un cubo hueco (solo aristas): se rellena en la GPU (ss3dupcols)
| para tener un cubo solido; la tira de color uniforme del cubo se conserva
#solid * 2048
:solidcube
	'solid >a
	256 ( 1? 1- $ffff da!+ $01000001 da!+ ) drop
	0 2048 'solid ss3dupcols ;

|----------------------------------
| modelo A: cubo 64^3 = raiz + 8 globos (sprite 3, 32^3)
:h16 | k bit -- +-16 voxeles
	and 0? ( drop -16.0 ; ) drop 16.0 ;

#ci #kk #pp
:mkcubo
	9 2 1 3 ssmo_new drop
	"vox.ssv" ssmo_ssv!
	-1 -1 ssmo_node drop
	"cubo64" 0 ssmo_nname
	0 ( 8 <?
		3 0 ssmo_node 'ci !
		dup 1 h16 over 2 h16 pick2 4 h16 ci ssmo_npos
		1+ ) drop
	ssmo_pose drop
	ssmo_pose 'pp !				| pose 1: cada globo se aleja un 60%
	0 ( 8 <? dup 'kk !
		kk 1 h16 1.6 *. kk 2 h16 1.6 *. kk 4 h16 1.6 *.
		0 0 0 1.0 1.0 pp kk 1+ ssmo_pnode ssmo_t!
		1+ ) drop
	"explotar" 1 ssmo_clip drop
	0 0 ssmo_key 1 800 ssmo_key 0 1600 ssmo_key ;

|----------------------------------
| modelo B: brazo articulado (huesos: 0 raiz, 2 hombro, 4 codo, 6 muneca)
:prot | turnos pose nodo --	; rotacion en Z del hueso dentro de la pose
	ab[ ssmo_pnode >a
	>r 0 0 1.0 r> ssmo_qaxis
	a> 24 + d! a> 20 + d! a> 16 + d! a> 12 + d! ]ba ;

:mkbrazo
	8 3 1 4 ssmo_new drop
	"vox.ssv" ssmo_ssv!
	-1 -1 ssmo_node drop		| 0 raiz
	0 0 ssmo_node drop			| 1 base (cubo)
	-1 0 ssmo_node drop			| 2 hombro
	1 2 ssmo_node drop			| 3 brazo (cilindro)
	-1 2 ssmo_node drop			| 4 codo
	1 4 ssmo_node drop			| 5 antebrazo
	-1 4 ssmo_node drop			| 6 muneca
	5 6 ssmo_node drop			| 7 mano (piramide)
	0 8.0 0 2 ssmo_npos
	0 8.0 0 3 ssmo_npos
	0 16.0 0 4 ssmo_npos
	0 6.4 0 5 ssmo_npos 0.8 5 ssmo_nscale
	0 12.8 0 6 ssmo_npos
	0 6.0 0 7 ssmo_npos 0.75 7 ssmo_nscale
	"hombro" 2 ssmo_nname "codo" 4 ssmo_nname "muneca" 6 ssmo_nname
	ssmo_pose drop
	ssmo_pose 'pp !
	0.12 pp 2 prot -0.25 pp 4 prot 0.1 pp 6 prot
	ssmo_pose 'pp !
	-0.12 pp 2 prot 0.25 pp 4 prot -0.1 pp 6 prot
	"saludo" 1 ssmo_clip drop
	1 0 ssmo_key 2 700 ssmo_key 1 1400 ssmo_key ;

|----------------------------------
| modelo C: dado = cubo (sprite 0, 16 voxeles de arista) + 21 puntos (globos chicos de 3 voxeles)
| caras opuestas suman 7: +Y 1, -Y 6, +X 2, -X 5, +Z 3, -Z 4
#fmap
:mTop 8.0 swap ;		| u v -- x y z	(cara +Y)
:mBot -8.0 swap ;		| cara -Y
:mPX  8.0 -rot ;		| cara +X
:mNX  -8.0 -rot ;		| cara -X
:mPZ  8.0 ;				| cara +Z
:mNZ  -8.0 ;			| cara -Z

:pipat | x y z --
	3 0 ssmo_node 'ci !
	ci ssmo_npos
	0.09375 ci ssmo_nscale		| 3/32: 3 voxeles de diametro
	$20202000 ci ssmo_ncol ;

:pu | u v --			; un punto en la cara actual
	fmap ex pipat ;
:p1 0 0 pu ;
:p2 -4.0 -4.0 pu 4.0 4.0 pu ;
:p3 p2 0 0 pu ;
:p4 p2 -4.0 4.0 pu 4.0 -4.0 pu ;
:p5 p4 0 0 pu ;
:p6 p4 -4.0 0 pu 4.0 0 pu ;

:mkdado
	24 1 1 2 ssmo_new drop
	"vox.ssv" ssmo_ssv!
	0 -1 ssmo_node drop			| 0 cubo
	"dado" 0 ssmo_nname
	$f0e8d800 0 ssmo_ncol
	'mTop 'fmap ! p1  'mBot 'fmap ! p6
	'mPX 'fmap ! p2  'mNX 'fmap ! p5
	'mPZ 'fmap ! p3  'mNZ 'fmap ! p4 ;

#anim 1
#tm 0
#tlast 0
#dt

|----------------------------------
| movimiento del dado: gira 90 grados sobre la arista de apoyo y queda apoyado en la cara siguiente
| (sin rebote); recorre un cuadrado: 8 giros +X, 8 +Z, 8 -X, 8 -Z
#dsc 4.0				| escala de la raiz (voxel = 0.01 * escala)
#dE 0 #hE 0				| arista y media arista en el mundo
#rtime 760				| ms de cada giro
#rperiod 920			| ms entre inicios de giro (con una pausa de 160 ms apoyado)

#rn 0					| giros ya completados
#rdx 0 #rdz 0			| direccion del giro actual
#cx 0 #cz 0				| centro del dado apoyado (mundo)
#qb0 0 #qb1 0 #qb2 0 #qb3 1.0	| orientacion del dado apoyado
#roff 0 #ry 0

:smooth | t -- p		; arranque y llegada suaves (llega con velocidad 0)
	dup dup *. swap 2* 3.0 swap - *. ;

:rdir | n -- dx dz
	32 mod 3 >>
	0? ( drop 1 0 ; ) 1 =? ( drop 0 1 ; ) 2 =? ( drop -1 0 ; ) drop 0 -1 ;

:qsn1 | c -- c'			; las componentes de las 24 orientaciones del cubo
	0.25 <? ( drop 0 ; )
	0.6036 <? ( drop 0.5 ; )
	0.8536 <? ( drop 0.7071 ; )
	drop 1.0 ;
:qsn | c -- c'
	-? ( neg qsn1 neg ; ) qsn1 ;

:applyroll | n --		; el giro n termino: nueva posicion y orientacion
	rdir 'rdz ! 'rdx !
	rdx dE * 'cx +!
	rdz dE * 'cz +!
	rdz 16 << 0 rdx neg 16 << 0.25 ssmo_qaxis
	qb0 qb1 qb2 qb3 ssmo_qmul
	qsn 'qb3 ! qsn 'qb2 ! qsn 'qb1 ! qsn 'qb0 ! ;

:rollreset
	0 'rn !
	dE -4 * 'cx ! dE -4 * 'cz !
	0 'qb0 ! 0 'qb1 ! 0 'qb2 ! 1.0 'qb3 ! ;

:catchup | n --
	( rn >? rn applyroll 1 'rn +! ) drop ;

:rprog | -- p			; avance 0..1.0 del giro actual (1.0 mientras descansa)
	tm rperiod mod
	rtime <? ( 16 << rtime / smooth ; ) drop 1.0 ;

#mA #mB #mC
:updroll
	tm rperiod / catchup
	rn rdir 'rdz ! 'rdx !
	rprog dup >r 2 >> sincos		| s c   (angulo en vueltas: p/4)
	2dup + hE *. 'ry !				| altura del centro: E/2 (sen + cos)
	1.0 swap - + hE *. 'roff !		| avance del centro: E/2 (1 - cos + sen)
	rdx roff * cx + 'rpx !
	ry 'rpy !
	rdz roff * cz + 'rpz !
	rpx rpy rpz mC ssmo_rpos
	rdz 16 << 0 rdx neg 16 << r> 2 >> ssmo_qaxis
	qb0 qb1 qb2 qb3 ssmo_qmul
	mC ssmo_rrot ;

|----------------------------------
#dA #dB #dC

:tick
	msec dup tlast - 100 min 'dt ! 'tlast !
	anim 1? ( dt 'tm +! ) drop ;

:loadmodel | 'mk "file" -- d
	dup ssmo_load 0? ( drop
		swap ex dup ssmo_save ssmo_load ; )
	nip nip ;

:initmodels
	'mkcubo "media/ssv/demo9a.ssm" loadmodel 'dA !
	'mkbrazo "media/ssv/demo9b.ssm" loadmodel 'dB !
	'mkdado "media/ssv/demo9c.ssm" loadmodel 'dC !
	dA ssmo_inst 'mA !
	dB ssmo_inst 'mB !
	dC ssmo_inst 'mC !
	-1.0 0.85 0 mA ssmo_rpos 2.0 mA ssmo_rscale
	1.0 0.16 0 mB ssmo_rpos 2.0 mB ssmo_rscale
	dsc mC ssmo_rscale
	0 ss3dLX 16 << 0.01 *. dsc *. dup 'dE ! 2/ 'hE !
	rollreset ;

:updmodels
	0 tm mA ssmo_play
	0 tm mB ssmo_play
	0 1.0 0 tm 16 << 6000 / ssmo_qaxis mA ssmo_rrot
	updroll ;

:drawmodels
	'ss3dset 0 mA ssmo_draw
	'ss3dset swap mB ssmo_draw
	'ss3dset swap mC ssmo_draw drop ;

:drawscene
	updmodels
	drawmodels
	SS3Ddraw
	draw_grid ;

:render
	rl_frame_begin
	drawscene
	luz
	rl_frame_end ;

:hud
	fini
	uiStart 4 4 uiPad immFull
	1 'fscale ! $ffffffff 'fcolor !
	uiFull txh 8 + uiN
	"SPACE pausa | R reinicia | C sigue al dado | F1 sombras | F2 SSAO | arrastrar = orbitar | rueda = zoom" uiLabel
	uiRest uiWinBox immBox
	immMouse
	1 =? ( wheelcam )
	2 =? ( sdlx 'xp ! sdly 'yp ! )
	3 =? ( movecam )
	drop
	uiEnd
	fend ;

:main
	tick
	followcam
	calcam
	render
	hud
	GLUpdate
	sdlkey
	>esc< =? ( exit )
	<spc> =? ( anim 1 xor 'anim ! )
	<r> =? ( 0 'tm ! rollreset )
	<c> =? ( follow 1 xor 'follow ! )
	<f1> =? ( shadowon 1 xor 'shadowon ! shadowon ss3dshadow! )
	<f2> =? ( rl_ao_on 1 xor 'rl_ao_on ! )
	drop ;

:viewresize
	sw sh rl_resizewin
	fixFontResize ;

: | <<<<< Boot
	"demo9 r3dv multi3dsprite" 1024 768 GLini GLInfo
	glgfx
	"media/ttf/VictorMono-Bold.ttf" 16 txload txfont
	rl_init
	"media/ssv/vox" 64 ss3dload
	solidcube
	initmodels
	1 rl_grid_init
	2048 ss3dshadowini
	1 ss3dshadowauto
	'viewresize SDLeventR
	setsun
	shadowon ss3dshadow!
	msec 'tlast !
	calcam
	'main SDLshow
	rl_grid_free
	ss3dshadowend
	SS3Dshutdown
	rl_shutdown
	GLend ;
