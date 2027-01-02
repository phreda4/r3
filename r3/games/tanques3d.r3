| tanques3d.r3 - two player tank duel rendered with r3dv
| from de code of Oscar Tolego G. (https://nanochess.org/tanks_es.html)
| A (top):    W A S D move, SPACE fires
| B (bottom): arrows move, ENTER fires
| R restarts, ESC quits. First to 5 wins.
^r3/util/glgfx.r3
^r3/lib/svox/ss3d.r3
^r3/lib/svox/ssmulti.r3

|--- tank
| x z angle reload score keys shot_x shot_z shot_a shot_life
#t1 0 0 0 0 0 0 0 0 0 0
#t2 0 0 0 0 0 0 0 0 0 0

:.x 0 ncell+ ;		:.z 1 ncell+ ;		:.angle 2 ncell+ ;
:.reload 3 ncell+ ;	:.score 4 ncell+ ;	:.keys 5 ncell+ ;
:.bx 6 ncell+ ;		:.bz 7 ncell+ ;		:.ba 8 ncell+ ;
:.bv 9 ncell+ ;

|--- rocks: x z radius
#rocas 0 0 90  -420 260 60  430 -250 60  -300 -430 45  320 420 45  0 620 70  0 -620 70  -640 0 50  640 0 50

:.rx 0 ncell+ ;		:.rz 1 ncell+ ;		:.rad 2 ncell+ ;
:.next 3 ncell+ ;

|--- vector x y z (camera)
:.vy 1 ncell+ ;		:.vz 2 ncell+ ;

|--- logic
| registro A = tanque que juega

:libre? | x z -- 0/1
	over abs 780 >? ( 3drop 0 ; ) drop
	dup abs 780 >? ( 3drop 0 ; ) drop
	'rocas 9 ( 1? 1- swap			| x z n 'r
		pick3 over .rx @ - dup *	| x z n 'r dx2
		pick3 pick2 .rz @ - dup * +	| x z n 'r dist2
		over .rad @ 25 + dup *
		<? ( 4drop drop 0 ; ) drop
		.next swap ) 4drop 1 ;

:avanza | velocidad --
	a> .angle @ sincos			| v sin cos
	pick2 *. a> .z @ + >r *. a> .x @ + r>	| x z
	over int. over int. libre? 0? ( 3drop ; ) drop
	a> .z ! a> .x ! ;

:dispara
	a> .reload @ 1? ( drop ; ) drop
	a> .bv @ 1? ( drop ; ) drop
	45 a> .reload !
	70 a> .bv !
	a> .x @ a> .bx !
	a> .z @ a> .bz !
	a> .angle @ a> .ba ! ;

:coloca | x z angle 't --
	>r
	r@ .angle !
	16 << r@ .z !
	16 << r@ .x !
	0 r> .bv ! ;

:inicia
	-560 -560 0.125 't1 coloca
	560 560 0.625 't2 coloca ;

:borra | 't --
	>r 0 r@ .score ! 0 r> .keys ! ;

:reinicia
	inicia 't1 borra 't2 borra ;

:bala | 'rival --
	a> .bv @ 0? ( 2drop ; ) drop
	-1 a> .bv +!
	a> .ba @ sincos 14 * a> .bz +! 14 * a> .bx +!
	a> .bx @ int. a> .bz @ int. libre? 0? ( 2drop 0 a> .bv ! ; ) drop
	a> .bx @ over .x @ - int. dup *		| 'rival dx2
	a> .bz @ pick2 .z @ - int. dup * +	| 'rival dist2
	1225 <? ( 1 a> .score +! inicia ) 2drop ;

:fin? | -- 0/1
	't1 .score @ 't2 .score @ max
	5 >=? ( drop 1 ; ) drop 0 ;

:mueve | 'rival --
	a> .reload @ 1? ( -1 a> .reload +! ) drop
	a> .keys @
	1 and? ( 4.0 avanza )
	2 and? ( -3.0 avanza )
	4 and? ( -0.006 a> .angle +! )
	8 and? ( 0.006 a> .angle +! )
	16 and? ( dispara )
	drop bala ;

:turno | 'yo 'rival --
	swap >a mueve ;

|--- keys: bit 1 forward 2 back 4 left 8 right 16 fire
:key+ | bit 't --
	.keys dup @ rot or swap ! ;
:key- | bit 't --
	.keys dup @ rot nand swap ! ;

:teclas
	SDLkey 0? ( drop ; )
	>esc< =? ( exit )
	<r> =? ( reinicia )
	<w> =? ( 1 't1 key+ )	>w< =? ( 1 't1 key- )
	<s> =? ( 2 't1 key+ )	>s< =? ( 2 't1 key- )
	<a> =? ( 8 't1 key+ )	>a< =? ( 8 't1 key- )
	<d> =? ( 4 't1 key+ )	>d< =? ( 4 't1 key- )
	<spc> =? ( 16 't1 key+ )	>spc< =? ( 16 't1 key- )
	
	<up> =? ( 1 't2 key+ )	>up< =? ( 1 't2 key- )
	<dn> =? ( 2 't2 key+ )	>dn< =? ( 2 't2 key- )
	<le> =? ( 8 't2 key+ )	>le< =? ( 8 't2 key- )
	<ri> =? ( 4 't2 key+ )	>ri< =? ( 4 't2 key- )
	<ret> =? ( 16 't2 key+ )	>ret< =? ( 16 't2 key- )
	drop ;

|--- voxel models. layer 0 is the top. world = units / 100
#eye 0 0 0
#to 0 0 0
#up 0 1.0 0
#s-floor #s-wall #s-rock #s-ta #s-tt #s-shot

:new | sx layers rows -- n
	ssm_add dup ssm_edit ;
:box | color x0 z0 l0 x1 z1 l1 --
	ssm_fill ;

:mancha | i --
	dup 13 * 7 + 31 and
	swap 29 * 3 + 31 and	| x z
	>b >a
	$7d624400 a> b> 0 a> 1+ b> 0 box ;

:mkfloor
	32 1 32 new 's-floor !
	$6b513800 0 0 0 31 31 0 box
	0 ( 90 <? dup mancha 1+ ) drop ;

:mkwall
	32 10 4 new 's-wall !
	$8a807800 0 0 1 31 3 9 box
	0 ( 32 <?		| battlements
		dup >r $a89c9000 r@ 0 0 r> 3 + 3 0 box
		8 + ) drop ;

:escalon | k --
	dup 14 * 12 / >a			| A = borde
	22 over 2* - >b				| B = capa
	1 and $96734a00 swap 1? ( swap drop $b0885800 swap ) drop
	a> a> b> 31 a> - 31 a> - b> 1+ box ;

:mkrock | stepped pyramid 32x24x32
	32 24 32 new 's-rock !
	0 ( 12 <? dup escalon 1+ ) drop ;

:mktank | color dark -- n
	16 10 20 new >r
	$30303000 0 1 7 3 18 9 box		| tracks
	$30303000 12 1 7 15 18 9 box
	over 3 2 5 12 17 8 box			| hull
	dup 5 5 2 10 11 4 box			| turret
	over 7 12 3 8 19 3 box			| gun
	$e0e0e000 6 6 0 6 6 1 box			| antenna
	2drop r> ;

:mkshot
	4 4 8 new 's-shot !
	$ffe06000 0 4 0 3 7 3 box
	$ff602000 1 0 1 2 3 2 box ;

:voxini
	16 65536 ssm_ini
	mkfloor mkwall mkrock
	$ffa02000 $a0601000 mktank 's-ta !
	$20d0c000 $10807800 mktank 's-tt !
	mkshot
	ssm_close
	ssm_image
	128 ss3dmem ;

|--- instances
#ni
:inst | x y z angle scale sprite --
	>r >r				| x y z angle
	2/ 0 over sin 0 pick3 cos packq nip	| x y z quat
	r> r>				| x y z quat scale sprite
	$ffffff00 ni ss3dset
	1 'ni +! ;

:u | units -- world
	16 << 100 / ;

:floor
	-7.0 ( 7.0 <=?
		-7.0 ( 7.0 <=?
			over -0.03 pick2 0 6.25 s-floor inst
			2.0 + ) drop
		2.0 + ) drop ;
:walls
	-7.0 ( 7.0 <=?
		dup 0.31 8.1 0 6.25 s-wall inst
		dup 0.31 -8.1 0 6.25 s-wall inst
		8.1 0.31 pick2 0.25 6.25 s-wall inst
		-8.1 0.31 pick2 0.25 6.25 s-wall inst
		2.0 + ) drop ;

:escala | -- scale ; A = roca, scale = radius / 16
	a> .rad @ 16 << 16 / ;

:rock | 'r --
	>a
	a> .rx @ u  escala 0.12 *.  a> .rz @ u	| x y z
	0 escala s-rock inst ;

:tank | 'me sprite 't -- 'me
	pick2 =? ( 2drop ; )		| no dibuja el tanque propio
	>a >r
	a> .x @ 100 /  0.25  a> .z @ 100 /
	a> .angle @  5.0  r> inst ;

:shot | 't --
	>a
	a> .bv @ 0? ( drop ; ) drop
	a> .bx @ 100 /  0.35  a> .bz @ 100 /
	a> .ba @  5.0  s-shot inst ;

:scene | 'me --
	ss3dreset 0 'ni !
	floor walls
	'rocas 9 ( 1? 1- swap dup rock .next swap ) 2drop
	s-ta 't1 tank
	s-tt 't2 tank
	drop
	't1 shot 't2 shot ;

:camera | 't --
	>a
	a> .x @ 100 / 'eye !
	0.65 'eye .vy !
	a> .z @ 100 / 'eye .vz !
	a> .angle @ sincos		| sin cos
	'eye .vz @ + 'to .vz !
	'eye @ + 'to !
	0.55 'to .vy !
	'eye 'to 'up rl_camera ;

#hh
:view | 't --
	dup camera
	scene
	rl_frame_begin
	SS3Ddraw
	rl_frame_end ;

:hud
	0 0 sw sh glViewport
	fini
	2 'fscale !
	$ffffffff 'fcolor !
	0 hh 1- sw 2 frect
	$ffffaa30 'fcolor ! 16 8 fat 't1 .score @ "A: %d" sprint ftext
	$ff30e0d0 'fcolor ! 16 hh 8 + fat 't2 .score @ "B: %d" sprint ftext
	$ffffffff 'fcolor !
	sw 2/ 8 - hh 2/ 8 - fat "+" ftext
	sw 2/ 8 - hh 2/ hh + 8 - fat "+" ftext
	fin? 1? ( sw 2/ 180 - hh 8 - fat "GAME OVER - R restarts" ftext ) drop
	fend ;

:main
	teclas
	fin? 0? ( 't1 't2 turno 't2 't1 turno ) drop
	't1 view
	| copy the lower half (amber) to the upper half
	GL_READ_FRAMEBUFFER 0 glBindFramebuffer
	GL_DRAW_FRAMEBUFFER 0 glBindFramebuffer
	0 0 sw hh 0 hh sw sh $4000 $2600 glBlitFramebuffer
	't2 view
	hud
	GLUpdate ;

:
	"Tanques3D" 1024 768 GLini
	sh 2/ 'hh !
	glgfx
	"media/img/VGA8x16.png" 8 16 fload txfont
	voxini
	rl_init
	2048 ss3dshadowini
	1 ss3dshadowauto
	1 ss3dshadow!
	0.5 0.8 0.3 1.0 0.95 0.85 1.3 ss3dsun
	sw hh rl_resizewin
	reinicia
	'main SDLshow
	ss3dshadowend
	rl_shutdown
	SS3Dshutdown
	GLend ;
