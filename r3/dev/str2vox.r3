| ss3d minimo: modelo construido al ejecutar
| arrastrar: rotar    F1: otra forma    ESC: salir

^r3/util/glgfx.r3
^r3/r3dv/ss3d.r3
^r3/r3dv/ssmulti.r3
^r3/lib/rand.r3

#eye 0 0 0
#to 0 0 0
#up 0 1.0 0
#giro 0.1 #alto 0.08	| angulos de la camara ( vueltas )
#mx #my					| mouse en el cuadro anterior
#forma

|--- formas: capa -- radio   ( capa 0 arriba .. 31 abajo )
:piramide	2/ 1+ ;
:reloj		16 - abs 1 max ;
:rombo		16 - abs 16 swap - 1 max ;
:coso		drop 16 randmax 0 max ;
#formas 'piramide 'reloj 'rombo 'coso

:capa | l -- l
	dup forma 3 << 'formas + @ ex		| l r
	over 3 << 16 << $ff004000 or		| l r color
	16 pick2 - dup pick4				| l r color x0 z0 l
	31 pick3 - dup pick2				| l r color x0 z0 l x1 z1 l
	ssm_fill drop ;

:construir
	0 ssm_edit 0 ssm_clear
	0 ( 32 <? capa 1+ ) drop ;

:siguiente
	forma 1+ 3 and 'forma !
	construir
	'ss3dupcols 'ss3duppal 'ss3dupspr ssm_sync ;

:iniciar
	1 65536 ssm_ini
	32 32 32 ssm_add drop
	construir
	ssm_close ssm_image
	1 ss3dmem
	ss3dreset
	0 0 0 0 0 0 1.0 packq 5.0 0 $ffffff00 0 ss3dset ;

:camara
	alto sincos 4.0 *. swap 4.0 *.			| distancia horizontal y altura
	'eye 8 + !
	giro sincos pick2 *. 'eye 16 + !
	*. 'eye !
	'eye 'to 'up rl_camera ;

:raton
	sdlb 1? (
		sdlx mx - 130 * neg 'giro +!
		sdly my - 130 * alto + -0.2 max 0.2 min 'alto !
		camara
		) drop
	sdlx 'mx ! sdly 'my ! ;

:main
	raton
	rl_frame_begin
	SS3Ddraw
	6.0 1.0 1.0 1.0 
	'eye @+ swap @+ swap @ 
	rl_point_light
	rl_frame_end
	GLUpdate
	SDLkey
	<f1> =? ( siguiente )
	>esc< =? ( exit )
	drop ;

:
	"ss3d minimo" 800 600 GLini
	glgfx
	iniciar
	rl_init
	sw sh rl_resizewin
	camara
	'main SDLshow
	rl_shutdown
	SS3Dshutdown
	GLend ;
