| tanques3d.r3 - two player tank duel rendered with r3dv
| from de code od Oscar Tolego G. (https://nanochess.org/tanks_es.html)
| Amber (top):        W A S D move, SPACE fires
| Turquoise (bottom): arrows move, ENTER fires
| R restarts, ESC quits. First to 5 wins.
^./renderlib.r3
^r3/util/glgfx.r3
^./ss3d.r3
^./ss3dshadow.r3
^./ssmulti.r3

| x z angle reload score keys shot_x shot_z shot_a shot_life
#t1 0 0 0 0 0 0 0 0 0 0
#t2 0 0 0 0 0 0 0 0 0 0
#yo 't1 #el 't2
:tx yo ;		:tz yo 8 + ;	:ta yo 16 + ;	:trec yo 24 + ;	:tpts yo 32 + ;
:tk yo 40 + ;	:bx yo 48 + ;	:bz yo 56 + ;	:ba yo 64 + ;	:bv yo 72 + ;

#px #pz #pr

| rocks: x z radius
#rocas 0 0 90  -420 260 60  430 -250 60  -300 -430 45  320 420 45  0 620 70  0 -620 70  -640 0 50  640 0 50

|--- logic
:libre? | x z -- 0/1
	'pz ! 'px !
	px abs 780 >? ( drop 0 ; ) drop
	pz abs 780 >? ( drop 0 ; ) drop
	1 'pr !
	'rocas 9 ( 1? 1- swap
		@+ px - dup * swap @+ pz - dup * rot + swap @+ 25 + dup *
		rot >? ( 0 'pr ! ) drop
		swap ) 2drop pr ;

:avanza | velocidad --
	ta @ sincos | v sin cos
	pick2 *. tz @ + >r *. tx @ + r>		| x z
	over 16 >> over 16 >> libre? 0? ( 3drop ; ) drop
	tz ! tx ! ;

:dispara
	trec @ 1? ( drop ; ) drop
	bv @ 1? ( drop ; ) drop
	45 trec ! 70 bv ! tx @ bx ! tz @ bz ! ta @ ba ! ;

:inicia
	-560 16 << 't1 ! -560 16 << 't1 8 + ! 0.125 't1 16 + !
	560 16 << 't2 ! 560 16 << 't2 8 + ! 0.625 't2 16 + !
	0 't1 72 + ! 0 't2 72 + ! ;
:reinicia inicia 0 't1 32 + ! 0 't2 32 + ! 0 't1 40 + ! 0 't2 40 + ! ;

:bala
	bv @ 0? ( drop ; ) drop -1 bv +!
	ba @ sincos 14 * bz +! 14 * bx +!
	bx @ 16 >> bz @ 16 >> libre? 0? ( drop 0 bv ! ; ) drop
	bx @ el @ - 16 >> dup * bz @ el 8 + @ - 16 >> dup * +
	1225 <? ( 1 tpts +! inicia ) drop ;

:fin? 't1 32 + @ 't2 32 + @ max 5 >=? ( drop 1 ; ) drop 0 ;

:mueve
	trec @ 1? ( -1 trec +! ) drop
	tk @
	1 and? ( 4.0 avanza )
	2 and? ( -3.0 avanza )
	4 and? ( -0.006 ta +! )
	8 and? ( 0.006 ta +! )
	16 and? ( dispara )
	drop bala ;

:turno | 'yo 'el --
	'el ! 'yo ! mueve ;

|--- keys: bit 1 forward 2 back 4 left 8 right 16 fire
:on | 't bit --
	swap 40 + dup @ rot or swap ! ;
:off | 't bit --
	not swap 40 + dup @ rot and swap ! ;

:a1+ 't1 40 + dup @ rot or swap ! ;
:a1- 't1 40 + dup @ rot not and swap ! ;
:a2+ 't2 40 + dup @ rot or swap ! ;
:a2- 't2 40 + dup @ rot not and swap ! ;

:teclas
	SDLkey 0? ( drop ; )
	>esc< =? ( exit )
	<r> =? ( reinicia )
	<w> =? ( 1 a1+ )	>w< =? ( 1 a1- )
	<s> =? ( 2 a1+ )	>s< =? ( 2 a1- )
	<a> =? ( 8 a1+ )	>a< =? ( 8 a1- )
	<d> =? ( 4 a1+ )	>d< =? ( 4 a1- )
	<spc> =? ( 16 a1+ )	>spc< =? ( 16 a1- )
	
	<up> =? ( 1 a2+ )	>up< =? ( 1 a2- )
	<dn> =? ( 2 a2+ )	>dn< =? ( 2 a2- )
	<le> =? ( 8 a2+ )	>le< =? ( 8 a2- )
	<ri> =? ( 4 a2+ )	>ri< =? ( 4 a2- )
	<ret> =? ( 16 a2+ )	>ret< =? ( 16 a2- )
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

#k #qx #qz
:mkfloor
	32 1 32 new 's-floor !
	$6b513800 0 0 0 31 31 0 box
	0 ( 90 <?
		dup 13 * 7 + 31 and 'qx ! dup 29 * 3 + 31 and 'qz !
		$7d624400 qx qz 0 qx 1+ qz 0 box
		1+ ) drop ;

:mkwall
	32 10 4 new 's-wall !
	$8a807800 0 0 1 31 3 9 box
	0 ( 32 <?		| battlements
		dup >r $a89c9000 r@ 0 0 r> 3 + 3 0 box
		8 + ) drop ;

:mkrock | stepped pyramid 32x24x32
	32 24 32 new 's-rock !
	0 ( 12 <?
		dup 'k ! k 14 * 12 / 'qx !
		$96734a00 k 1 and 1? ( swap drop $b0885800 swap ) drop
		qx qx 22 k 2* - 31 qx - 31 qx - 23 k 2* - box
		1+ ) drop ;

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
#qs #qc
#ni #ix #iy #iz #iq #isc #isp
:inst | x y z angle scale sprite --
	'isp ! 'isc !
	2/ dup sin 'qs ! cos 'qc !
	0 qs 0 qc packq 'iq !
	'iz ! 'iy ! 'ix !
	ix iy iz iq isc isp $ffffff00 ni ss3dset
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

#rx #rz #rr
:rock | 'r --
	@+ u 'rx ! @+ u 'rz ! @ 'rr !
	rr 16 << 16 / 'rr !		| scale = radius / 16
	rx rr 0.12 *. rz 0 rr s-rock inst ;

#me #tp #tsp
:tank | 't sprite --
	over me =? ( 3drop ; ) drop
	'tsp ! 'tp !
	tp @ 100 / 0.25 tp 8 + @ 100 / tp 16 + @ 5.0 tsp inst ;

:shot | 't --
	'tp !
	tp 72 + @ 0? ( drop ; ) drop
	tp 48 + @ 100 / 0.35 tp 56 + @ 100 / tp 64 + @ 5.0 s-shot inst ;

:scene
	ss3dreset 0 'ni !
	floor walls
	'rocas 9 ( 1? 1- swap dup rock 24 + swap ) 2drop
	't1 s-ta tank  't2 s-tt tank
	't1 shot 't2 shot ;

:camera | 't --
	dup @ 100 / 'eye ! 0.65 'eye 8 + ! dup 8 + @ 100 / 'eye 16 + !
	16 + @ sincos		| sin cos
	'eye 16 + @ + 'to 16 + !
	'eye @ + 'to !
	0.55 'to 8 + !
	'eye 'to 'up rl_camera ;

#hh
:view | 't --
	dup 'me ! camera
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
	$ffffaa30 'fcolor ! 16 8 fat 't1 32 + @ "A: %d" sprint ftext
	$ff30e0d0 'fcolor ! 16 hh 8 + fat 't2 32 + @ "B: %d" sprint ftext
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
	hh sw rl_resizewin
	reinicia
	'main SDLshow
	ss3dshadowend
	rl_shutdown
	SS3Dshutdown
	GLend ;
