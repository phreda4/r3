| demo1 r3dv
| PHREDA 2026
^r3/lib/rand.r3
^r3/lib/gui/rimmgl.r3
^r3/lib/gui/rimmwid.r3

^r3/lib/svox/rl3dtile.r3
^r3/lib/svox/rlgrid.r3
^r3/lib/svox/rlshapes.r3

| Camera controls
#cam_yaw  0  
#cam_pit  0

#camEye -10.0 2.0 2.0
#camTo  0.0 0.0  0.0
#camUp  0.0 1.0  0.0
#camViewUp 0 0 0
#camFor 0 0 0 | forward
#camRig 0 0 0 | right

#cp #sp #cy #sy 

:makecam
	cam_yaw sincos 'cy ! 'sy !
	cam_pit -0.24 max 0.24 min 
	sincos 'cp ! 'sp !
	'camTo >a 'camEye >b
	b@+ cy cp *. + a!+
	b@+ sp + a!+
	b@+ sy cp *. + a!
	'camFor >a
	cy neg cp *. a!+
	sp neg a!+
	sy neg cp *. a!
	'camFor v3Nor
	'camRig >a
	sy a!+
	0 a!+
	cy neg a!+
	'camRig v3Nor
    'camViewUp >a
    cy sp *. neg a!+    | x = -cy*sp
    cp a!+              | y = cp
    sy sp *. neg a!     | z = -sy*sp
	'camEye 'camTo 'camUp rl_camera | 'eye 'to 'up --	
	;

#glevel 0
#gaxis 0

#camForMouse 0 0 0
#v3hit 0 0 0
#v3cursor 0 0 0

#xdir 
#ydir

:AdvMouse
	sdlx 2* fix. sw / 1.0 -
	camAsp *. camFov *. 'xdir !
	
	sdly 2* fix. sh / 1.0 -
	camFov *. 'ydir !
	
	'camForMouse >a
	'camFor @      'camRig @      xdir *. + 'camViewUp @      ydir *. + a!+
	'camFor 8 + @  'camRig 8 + @  xdir *. + 'camViewUp 8 + @  ydir *. + a!+
	'camFor 16 + @ 'camRig 16 + @ xdir *. + 'camViewUp 16 + @ ydir *. + a!+

	'camForMouse v3Nor
	;

:hiteye
	AdvMouse
	'camForMouse gaxis 3 << + @ 0? ( ; ) 
	'camEye gaxis 3 << + @ glevel - 
	swap /. | t
	-? ( drop 0 ; ) neg
	'v3hit 'camEye v3=
	'v3hit 'camForMouse rot v3+*
	|-- adjust for 1 plane, not the cube
	'camEye gaxis 3 << + @ glevel - +? ( drop 1 ; ) drop 
	1.0 'v3hit gaxis 3 << + +!
	1 ;
	
:camVelMove | ve 'v3 -- ve
	over 2dup 
	'camEye -rot v3+*
	'camTo  -rot v3+*
	makecam ;
	
|----------------
#xp #yp 
:movecam
	sdlx dup xp - 0.001 * 
	'cam_yaw +! 'xp !
	sdly dup yp - -0.001 * 
	cam_pit + 0.24 min -0.24 max 
	'cam_pit ! 'yp !
	makecam ;
	
:wheelcam
	SDLw 0? ( drop ; ) -0.4 *
	'camFor camVelMove drop ;

:movecursor
	hiteye 0? ( drop ; ) drop
	'v3cursor 'v3hit 3 move
	;
		
|--------------

#laxist "-X-" "-Y-" "-Z-" ( 0 )

|----------------------------------------
#fsun [ 
-2.0 2.0 -2.0 0	| normal
 1.0 1.0 1.0 1.2  ] | color,intensidad

:luces
	'fsun rl_set_sun
	
	2.0 1.0 1.0 1.0
	'camEye @+ swap @+ swap @
	rl_point_light | int cr cg cb x y z --
	;
	
	
#va #vl #vu

#gsx 1.0
#gsy 1.0
#gsz 1.0

:gridplane	| gaxis es la normal: 0=X 1=Y 2=Z
	gaxis 2 + 3 mod glevel rl_grid_plane ;

:changeaxis
	gaxis 1+ 3 mod 'gaxis ! gridplane ;
	
:valax | d --
	'glevel +! gridplane ;
	
:cgsx | d --
	'gsx +! gsx gsy gsz rl_grid_scale ;

:cgsy | d --
	'gsy +! gsx gsy gsz rl_grid_scale ;
	
:cgsz | d --
	'gsz +! gsx gsy gsz rl_grid_scale ;

|---------------------------------------------
#filename "mem/scratch.3dm"

#inifile | adr in here

|-- head 1024
#filepng * 512
#maxtile 8192
#tilex 0 #tiley 0
#tilesw 32 #tilesh 32

#__pad * 472 | 512-5*8

|---------------------------------------------
#modepanel 0

#imgatlas
#imgatlash
#imgscale
#imgw #imgh

#arena
#arena>

#texuv [ 0 0 0 0 ]

:makeuv
	'texuv >b
	tilex tiley 12 << or db!+
	tilex tilesw + tiley 12 << or db!+
	tilex tilesw + tiley tilesh + 12 << or db!+
	tilex tiley tilesh + 12 << or db!
	;

:rotauv
	'texuv d@
	'texuv dup 4 + 3 dmove
	'texuv 3 2 << + d! ;
	
#x1 #y1 #z1
#x2 #y2 #z2
#x4 #y4 #z4

#uvr 0

:uvrn
	uvr 4 =? ( randmax ) | 4=random rotation
	( 1? 1- rotauv ) drop ;
	
:arena!
	makeuv uvrn
	
	'texuv >b
	x1 y1 z1 3dt3 
	gaxis 30 << or da!+ db@+ da!+
	
	x2 y2 z2 3dt3  da!+ db@+ da!+
	
	x4 x1 - x2 + y4 y1 - y2 + z4 z1 - z2 +
	3dt3          da!+ db@+ da!+
	
	x4 y4 z4 3dt3 da!+ db@+ da!+
	;
	
:arena!+
	arena> >a arena! a> 'arena> ! ;

| OPT: orderlist and binary search
:searchtile | v -- i/-1
	arena> arena dup >b - 5 >> | 32
	( 1? 1- 
		db@ $ffffffff and pick2 =? ( 3drop b> arena - 5 >> ; ) 
		drop
		32 b+ ) 2drop
	-1 ;

:checktile | -- i/-1
	x1 y1 z1 3dt3 gaxis 30 << or 
	searchtile
	;

:genarena
	arena arena> over - 5 >> swap t3dstatic ;
	

| build patch by axis
#deltaxis (
0 0 0  0 0 1  1 0 1
1 1 0  0 0 0  0 1 0
0 1 0  1 1 0  0 0 0
)

:builcursor
	'deltaxis gaxis 9 * + >a
	'v3cursor
	@+ 16 >> 
	dup ca@+ + 'x1 !
	dup ca@+ + 'x2 !
	ca@+ + 'x4 !
	@+ 16 >> 
	dup ca@+ + 'y1 ! 
	dup ca@+ + 'y2 !
	ca@+ + 'y4 !
	@ 16 >>
	dup ca@+ + 'z1 !
	dup ca@+ + 'z2 !
	ca@ + 'z4 ! ;

:addtile
	arena!+
	genarena ;
	
:modtile | n --
	5 << arena + >a arena!
	genarena ;

:deltile | n --
	5 << arena + dup 32 + arena> over - 3 >> move
	-32 'arena> +!
	genarena ;
	
|-------------
:changemenu
	modepanel $1 xor 'modepanel ! ;
:changemode
	modepanel $2 xor 'modepanel ! ;

:cursortile
	|msec $100 and? ( drop ; ) drop
	$ffffffff 'fcolor !
	uiWinBox 2drop
	tiley 390 imgw */ + 64 + swap | correct aspect
	tilex 390 imgw */ + 5 + swap 
	tilesw 390 imgw */
	tilesh 390 imgw */ | correct aspect
	rect
	;
	
:quant | v q -- v
	dup -rot / * ;
	
:seltile
	sdlx wix - imgw 390 */ tilesw quant
	sdly wiy - imgw 390 */ tilesh quant
	'tiley ! 'tilex !
	;
	
:mousetile |
	uiPush
	immBox immZone
	immMouse
	2 =? ( sdlx 'xp ! sdly 'yp ! )	| in
	3 =? ( seltile )				| active
	drop	
	uiPop
	;
	
:panelinfo
	180 uiO
	$7f0f0fff 'fcolor !
	uiWinBox frect
	$ffffffff 'fcolor !
	gsz gsy gsx "%a %a %a" sprint uiLabelC
	'exit "save" uiBtn
	;

#v3rec1 0 0 0
#v3rec2 0 0 0

#x0 #y0 #z0
#x #y #z
#xd #yd #zd
#xu #yu #zu
#ni #nj

:planox
	0 'xd ! 0 'xu !
	yd y0 - 1+ 'ni ! 1 'yu ! 0 'zu !
	zd z0 - 1+ 'nj ! 0 'yd ! 1 'zd !
	;
	
:planoy
	0 'yd ! 0 'yu !
	xd x0 - 1+ 'ni ! 1 'xu ! 0 'zu !
	zd z0 - 1+ 'nj ! 0 'xd ! 1 'zd !
	;
	
:precalc
	'v3rec1 @+ 16 >> 'x0 ! @+ 16 >> 'y0 ! @ 16 >> 'z0 ! 
	'v3rec2 @+ 16 >> 'xd ! @+ 16 >> 'yd ! @ 16 >> 'zd ! 

	x0 xd over <? ( swap ) 'xd ! 'x0 !
	y0 yd over <? ( swap ) 'yd ! 'y0 !
	z0 zd over <? ( swap ) 'zd ! 'z0 !

	xd x0 =? ( drop planox ; ) drop
	yd y0 =? ( drop planoy ; ) drop
	0 'zd ! 0 'zu !
	xd x0 - 1+ 'ni ! 1 'xu ! 0 'yu !
	yd y0 - 1+ 'nj ! 0 'xd ! 1 'yd !
	;

:fillvector | 'vec --
	precalc
	ni ( 1? 1-
		x0 'x ! y0 'y ! z0 'z !
		nj ( 1? 1-
			pick2 ex
			xd 'x +! yd 'y +! zd 'z +!
			) drop
		xu 'x0 +! yu 'y0 +! zu 'z0 +! 
		) 2drop
	genarena ;
	
:fillcell
	z 16 << y 16 << x 16 << 'v3cursor !+ !+ !
	builcursor
	checktile +? ( 5 << arena + >a arena! ; ) drop
	arena!+ ;

:fillsel
	'fillcell fillvector ;
	
:erasecell	
	z 16 << y 16 << x 16 << 'v3cursor !+ !+ !
	builcursor
	checktile -? ( drop ; ) 
	5 << arena + dup 32 + arena> over - 3 >> move
	-32 'arena> +!
	;	
	
:erasesel
	'erasecell fillvector ;

#selx1 #sely1 #selx2 #sely2
	
#moded 0

#cachexyza

:btncolor
	uvr =? ( stWarn ; ) stLigt ;
:rotab
	dup 'uvr ! -1 'cachexyza ! ; | clear cache

:panelatlas
	400 uiE
	$3fffffff 'fcolor !
	uiWinBox frect
	$ffffffff 'fcolor !

	0 btncolor 'rotab "1" uiRBtn
	1+ btncolor 'rotab "2" uiRBtn
	1+ btncolor 'rotab "3" uiRBtn
	1+ btncolor 'rotab "4" uiRBtn
	1+ btncolor 'rotab "R" uiRBtn
	drop
	
	moded
	2 =? (
		stInfo
		'fillsel "Fill" UIBtn
		'erasesel "Erase" UIBtn
	
		|'v3rec1 @+ swap @+ swap @ "%f %f %f" sprint uiLabel
		|'v3rec2 @+ swap @+ swap @ "%f %f %f" sprint uiLabel
		) 
	drop
	|gaxis "%d" sprint uiLabelC
|	tiley tilex " %dx%d" sprint uiLabelR	
	
	imgatlas 
	uiWinBox 2drop
	64 + swap 5 + swap 390 imgatlash | x y w h 
	2over 2over mousetile | [ ]
	imgdraw
	cursortile
	;

:hitnew?
	'v3cursor @+ 16 >> swap @+ 16 >> swap @ 16 >>  
	3dt3 gaxis 30 << or 
	cachexyza =? ( drop 0 ; ) 'cachexyza ! 1 ;

:setp 0 'moded ! ;
:sete 1 'moded ! ;
:sets 2 'moded ! ;
	
:paintile 
	hiteye 0? ( drop ; ) drop
	hitnew? 0? ( drop ; ) drop
	builcursor
	checktile +? ( modtile ; ) drop
	addtile ;
	
:erasetile 
	hiteye 0? ( drop ; ) drop
	|hitnew? 0? ( drop ; ) drop
	builcursor
	checktile -? ( drop ; )
	deltile ;

:selectile
	hiteye 0? ( drop ; ) drop
	sdlx 'selx2 ! sdly 'sely2 !
	'v3rec2 'v3hit 3 move
	;
	
#modedlist 'paintile 'erasetile 'selectile

:movemouse
	sdlb 4 =? ( drop movecam ; ) drop
	movecursor
	moded 3 << 'modedlist + @ ex
	;
	
:dnmouse
	sdlx 'xp ! sdly 'yp ! 
	sdlb 4 =? ( drop ; ) drop
	moded 2 <>? ( drop ; ) drop | select
	hiteye 0? ( drop ; ) drop
	sdlx 'selx1 ! sdly 'sely1 !
	'v3rec1 'v3hit 3 move
	;
	
:clickmouse
	sdlb 4 =? ( drop ; ) drop
	moded 2 <>? ( drop ; ) drop | select
	hiteye 0? ( drop ; ) drop	
	;

#grids 1
:gridc
	grids 1 xor 'grids ! ;
	
:btncolor
	moded =? ( drop stWarn ; ) drop stLigt ;

:interface
	fini
	uiStart 4 4 uiPad immFull
	1 'fscale !
	$ffffffff 'fcolor !
	
	uiFull
	32 uiN
	$7fffffff 'fcolor !
	uiWinBox frect
	stDang
	'exit "Exit" uiNBtn
	stDark
	'changemenu "Menu" uiNBtn
	'changemode "Tiles" uiNBtn
	'gridc "G" uiNBtn
	
	0 btncolor 'setp "PAINT" uiNBtn
	1 btncolor 'sete "ERASE" uiNBtn
	2 btncolor 'sets "SELECT" uiNBtn

	gaxis 2 << 'laxist + uiTlabel
	arena> arena - 5 >> " %d " sprint uiTlabel

	modepanel
	$1 and? ( panelinfo ) 
	$2 and? ( panelatlas ) 
	drop
	
	moded
	2 =? (
		$7f0000ff 'fcolor !
		selx1 selx2 over <? ( swap ) over -
		sely1 sely2 over <? ( swap ) over - 
		rot swap 
		frect ) 
	drop

	|uiFill
	uiRest uiWinBox immBox
	immMouse
	1 =? ( wheelcam )				| over
	2 =? ( dnmouse )	| in
	3 =? ( movemouse )				| active
	6 =? ( clickmouse )				| release
	drop
	
	uiEnd
	fend
	;
	
	
:main
	|--------- render
	rl_frame_begin
	draw3dtiles
	grids 1? ( draw_grid ) drop
	|matini 0.05 $fffffff1 draw_sphere 
	luces
	rl_frame_end
	|--------- HUD
	interface
	GLUpdate
	|---------
	
    sdlkey
	>esc< =? ( exit )
	<w> =? ( -0.1 'va ! ) >w< =? ( 0 'va ! )
	<s> =? ( 0.1 'va ! ) >s< =? ( 0 'va ! )
	<a> =? ( 0.1 'vl ! ) >a< =? ( 0 'vl ! )
	<d> =? ( -0.1 'vl ! ) >d< =? ( 0 'vl ! )
	<q> =? ( 0.1 'vu ! ) >q< =? ( 0 'vu ! )
	<e> =? ( -0.1 'vu ! ) >e< =? ( 0 'vu ! )
	
	<g> =? ( gridc )
	
	<ctrl> =? ( changemode )
	
	<tab> =? ( changeaxis )
	<up> =? ( 1.0 valax )
	<dn> =? ( -1.0 valax )
	<1> =? ( 0 rotab drop )
	<2> =? ( 1 rotab drop )
	<3> =? ( 2 rotab drop )
	<4> =? ( 3 rotab drop )
    drop
	va 1? ( 'camFor camVelMove ) drop
	vl 1? ( 'camRig camVelMove ) drop
	vu 1? ( 'camUp camVelMove ) drop
	;

|---------------------------------------------
|#filename "mem/scratch.3dm"

:adjust	
	pl_atlas_tex fimgtex 'imgatlas !
	imgatlas fimgwh
	2dup 'imgh ! 'imgw !
	390 pick2 */ 'imgatlash !
	390 fix. swap / 'imgscale !
	;

:default3dtile
	"media/img/framesfutbol.png" 'filepng strcpy
	8192 'maxtile !
	'filepng maxtile ini3dtile
	adjust
	|---- filemap
	here dup 'inifile !
	dup 'filepng 1024 cmove 
	1024 + dup 'arena ! 
	$fffff + | 1MB 
	'here ! 
	arena 'arena> !
	;
	
:load3dtile | -- 
	'filename filexist 0? ( drop default3dtile ; ) drop
	here dup 'inifile !
	'filename load drop | here 'last
	'filepng inifile 1024 cmove
	'filepng maxtile ini3dtile | use here but not need
	|-- reload (ini3dtile trash it)
	inifile 'filename load | here 'last
	inifile 1024 + 'arena !
	dup 'arena> !
	$fffff + 'here ! | more place
	adjust
	genarena 
	;
	
:save3dtile 
	inifile arena> over - 'filename save
	arena arena> over - "mem/test.3ta" save
	;
	
|---------------------------------------------
:viewresize 
	sw sh rl_resizewin fixFontResize ;

: | <<<<<< Boot

	"3dtile Editor" 
	|GLiniFull
	1024 768 GLini
	GLInfo
	glgfx
	"media/ttf/VictorMono-Bold.ttf" 16 txload txfont

	rl_init
	IniShapes
	
	0 rl_grid_init rl_grid_editor
	gridplane
	gsx gsy gsz rl_grid_scale
	
	8 'fsun memfloat
	
	'viewresize SDLeventR
	makecam
	
	load3dtile
	
	'main SDLshow

	save3dtile
	
	rl_grid_free
	rl_shutdown
    GLend
	end3dtile
	endShapes
	;