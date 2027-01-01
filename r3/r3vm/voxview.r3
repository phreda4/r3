| voxview.r3 - scene, cube camera, axes, autosave and help of arena-vox and vox-build
| PHREDA 2026
^r3/lib/mem.r3
^r3/lib/str.r3
^r3/lib/gui/rimmgl.r3
^r3/lib/gui/rimmwid.r3
^r3/lib/gui/rimmedit.r3
^r3/r3dv/renderlib.r3
^r3/r3dv/ss3d.r3
^r3/r3dv/ssmulti.r3
^r3/r3dv/ss3dshadow.r3
^r3/r3vm/voxvm.r3

##xp ##yp
##cam_yaw 0.0			| turn of the cubes (the mouse moves it)
##cam_pit -0.05			| tilt of the cubes (<0 = the top is seen)
##cdist 3.2
##tgt 0.0 0.0 0.0		| pan
##camsx 0				| scene offset in pixels (leaves room for the panel)
##camEye 0 0 0
##camTo 0 0 0
##camUp 0.0 1.0 0.0
##rotX 0 0 0				| rows of the rotation of the cubes (for axes and numbers)
##rotY 0 0 0
##rotZ 0 0 0
##qcube					| the same rotation as quaternion (for ss3d)
##qsa ##qca ##qsb ##qcb
::turncubes | --			; q = qx(-pit) * qy(yaw + 1/4)
	cam_pit -0.24 max 0.12 min neg 2/ sincos 'qca ! 'qsa !
	cam_yaw 0.25 + 2/ sincos 'qcb ! 'qsb !
	qsa qcb *. qca qsb *. qsa qsb *. qca qcb *. packq 'qcube !
	cam_yaw sincos cam_pit -0.24 max 0.12 min sincos	| sy cy sp cp
	'rotZ >a
	pick2 neg over *. a!+
	over neg a!+
	pick3 neg over *. a!
	'rotX >a
	pick3 neg a!+
	0 a!+
	pick2 a!
	'rotY >a
	pick2 pick2 *. neg a!+
	dup a!+
	pick3 pick2 *. neg a!
	4drop ;
::makecam
	turncubes
	tgt camsx 0.0014 * cdist *. -		| x
	dup 'camTo ! 'camEye !
	'tgt 8 + @ dup 'camTo 8 + ! 'camEye 8 + !
	'tgt 16 + @ dup 'camTo 16 + ! cdist + 'camEye 16 + !
	'camEye 'camTo 'camUp rl_camera ;
::orbitmouse		| the cubes follow the mouse: drag right = turn to the right, drag down = see more of the top
	sdlx dup xp - 0.0015 * 'cam_yaw +! 'xp !
	sdly dup yp - -0.0015 * cam_pit + -0.24 max 0.12 min 'cam_pit ! 'yp ! ;
::panmouse
	sdlx dup xp - 0.0015 * cdist *. neg 'tgt +! 'xp !
	sdly dup yp - 0.0015 * cdist *. 'tgt 8 + +! 'yp ! ;
::zoomk | f --
	cdist swap *. 1.0 max 12.0 min 'cdist ! ;
::wheelcam
	SDLw 0? ( drop ; ) 0.1 * 1.0 swap - zoomk ;
::dnmouse sdlx 'xp ! sdly 'yp ! ;
::setsun | from the upper left of the view: the shadow of a cube never falls on the other
	-0.45 0.55 0.70
	1.0 1.0 1.0 1.0 ss3dsun ;
::light
	0.2
	1.0 1.0 1.0
	'camEye >a
	a@+ a@+ 1.0 + a@
	rl_point_light ;
##oscl 3.0
::vox 0.01 oscl *. ;
##gnx ##gny ##gnz					| size of the grid of the puzzle that is played
##bx0 ##bx1 ##by0 ##by1 ##bz0 ##bz1	| the grid in voxels of the sprite (inclusive); its center is the voxel 16
##lscale 1.0						| scale of the cubes: 32 / the biggest side of the grid (fixed point)
::setgridn | nx ny nz --			; a grid of n goes from -(n-1)/2 to n/2 (n = 7: -3..3, n = 8: -3..4)
	'gnz ! 'gny ! 'gnx !
	16 gnx 1 - 2/ - 'bx0 ! bx0 gnx + 1 - 'bx1 !
	16 gny 1 - 2/ - 'by0 ! by0 gny + 1 - 'by1 !
	16 gnz 1 - 2/ - 'bz0 ! bz0 gnz + 1 - 'bz1 !
	gnx gny max gnz max 1 max 32 16 << swap / 10.0 min 'lscale ! ;		| ss3d: the scale must stay below 32
::upvox
	'ss3dupcols 'ss3duppal 'ss3dupspr ssm_sync ;
::settgt | x y z --
	'tgt 16 + ! 'tgt 8 + ! 'tgt ! ;
##fmono ##fmain ##ftitle
##pw 540		| width of the code panel
##showaxes 1
##showhelp 0
::ttxt | "text" x y color --
	'fcolor ! txat txwrite ;
::bg | color --
	'fcolor ! uiWinBox frect $ffffffff 'fcolor ! ;
##pjx ##pjy ##pjz ##pjd ##pjr ##pju ##ppu
::dotv | 'v -- f		; dot product of (pjx pjy pjz) with the vector at 'v
	dup @ pjx *. over 8 + @ pjy *. + swap 16 + @ pjz *. + ;
::projpt | x y z -- sx sy		; the camera looks along -z
	'camEye 16 + @ swap - 'pjd !
	'camEye 8 + @ - 'pju !
	'camEye @ - 'pjr !
	sh 2/ 16 << camFov /. pjd /. 'ppu !		| pixels per unit at that depth
	sw 2/ pjr ppu *. 16 >> +
	sh 2/ pju ppu *. 16 >> - ;
##lt ##lw ##lsx ##lsy ##lcol
::cubelabel | "text" cx cy cz color --	; a label at the left of the cube whose center is cx cy cz
	'lcol !
	rot 0.9 - -rot			| left of the cube
	projpt 'lsy ! 'lsx !
	dup 'lt ! txw nip 'lw !
	$b0101418 'fcolor !
	6 lsx lw - 24 - lsy 15 - lw 16 + 30 fround
	lcol 'fcolor !
	lsx lw - 16 - lsy 11 - txat lt txwrite
	$ffffffff 'fcolor ! ;
##pcx ##pcy ##pcz			| center of the cube that is being drawn
##adx ##ady ##adz ##acol ##aname
##alo ##ahi ##astep ##axlen ##numok ##tc
##lx1 ##ly1 ##lx2 ##ly2
##stx ##sty ##stc
##ndx ##ndy
::vsz | -- fixed			; size of a voxel of the current cube
	vox lscale *. ;
::vpt | wx wy wz -- sx sy		; coordinates in half voxels (2 = a voxel) of the sprite to the screen
	32 - vsz * 2/ 'pjz !
	32 - vsz * 2/ 'pjy !
	32 - vsz * 2/ 'pjx !
	'rotX dotv pcx +		| turned with the cube
	'rotY dotv pcy +
	'rotZ dotv pcz +
	projpt ;
::axpt | t -- sx sy		; point at t (half voxels) of the current axis, on the edge of the grid
	dup bx0 2* - adx * bx0 2* +
	over by0 2* - ady * by0 2* +
	rot bz0 2* - adz * bz0 2* +
	vpt ;
::shtxt | "text" x y color --	; text with a dark shadow
	'stc ! 'sty ! 'stx !
	dup stx 1 + sty 1 + $ff000000 ttxt
	stx sty stc ttxt ;
::tickshow | -- 0/1		; this coordinate gets a number: the high end, and the multiples of the step if there is room
	tc ahi 16 - =? ( drop 1 ; ) drop
	tc abs astep mod 0? ( drop numok ; ) drop
	0 ;
::tickpt | u --			; voxel u of the current axis: a mark and the number of its coordinate
	dup 16 - 'tc !
	tickshow 0? ( 2drop ; ) drop
	2* 1 + axpt 'ly1 ! 'lx1 !
	acol 'fcolor ! lx1 3 - ly1 3 - 6 6 frect
	tc "%d" sprint lx1 7 + ly1 17 - acol shtxt ;
::axisline
	alo 2* axpt 'ly1 ! 'lx1 !
	ahi 1 + 2* axpt 'ly2 ! 'lx2 !
	lx2 lx1 - dup * ly2 ly1 - dup * + sqrt 'axlen !
	acol 'fcolor !
	lx1 ly1 lx2 ly2 line
	lx1 1 + ly1 lx2 1 + ly2 line
	lx1 ly1 1 + lx2 ly2 1 + line ;
::axisname	| the letter goes beyond the end of the axis, in the direction of the axis on the screen
	alo 2* axpt 'ly1 ! 'lx1 !
	ahi 1 + 2* axpt 'ndy ! 'ndx !
	ndx lx1 - ndy ly1 -				| dx dy
	over dup * over dup * + sqrt 4 max		| dx dy len
	>r  40 * r@ / ndy +				| dx y
	swap 40 * r> / ndx +				| y x
	swap 'ly1 ! 'lx1 !
	aname lx1 6 - ly1 11 - acol shtxt ;
::stepfor | n -- step		; a number every step voxels
	9 <=? ( drop 1 ; ) 17 <=? ( drop 2 ; ) drop 4 ;
::calcnumok | --			; are the numbers far enough from each other on the screen?
	axlen astep * ahi alo - 1 + / 20 <? ( drop 0 'numok ! ; ) drop 1 'numok ! ;
::drawaxis | dx dy dz color "name" lo hi --
	'ahi ! 'alo ! 'aname ! 'acol ! 'adz ! 'ady ! 'adx !
	ahi alo - 1 + stepfor 'astep !
	axisline calcnumok
	alo ( ahi <=? dup tickpt 1 + ) drop
	axisname ;
::axes | cx cy cz --			; the three axes of the cube whose center is cx cy cz
	'pcz ! 'pcy ! 'pcx !
	1 0 0 $ffff4040 "X" bx0 bx1 drawaxis
	0 1 0 $ff40ff40 "Y" by0 by1 drawaxis
	0 0 1 $ff5090ff "Z" bz0 bz1 drawaxis
	$ffffffff 'fcolor ! ;
::doaxes 1 showaxes xor 'showaxes ! ;
##lx ##ly
::legend1 | i --
	dup 1 - 44 * pw 24 + + 'lx !
	sh 60 - 'ly !
	dup 2 << 'pal + d@ $ff000000 or 'fcolor !
	lx ly 40 26 frect
	"%d" sprint lx 12 + ly 30 + $ffffffff ttxt ;
::legend
	1 ( 17 <? dup legend1 1 + ) drop ;

|---- palette viewer and render boot shared by both programs
::scene_ini | --	; after ss3dmem
	rl_init
	2048 ss3dshadowini
	1 ss3dshadowauto
	setsun
	0.15 'rl_ao_radius !
	[ sw sh rl_resizewin fixFontResize ; ] SDLeventR
	1 ss3dshadow!
	1 'rl_ao_on ! ;

::scene_end
	ss3dshadowend
	rl_shutdown
	SS3Dshutdown ;

::fonts_ini
	"media/ttf/VictorMono-Bold.ttf" 16 txload 'fmono !
	"media/ttf/Roboto-Medium.ttf" 18 txload 'fmain !
	"media/ttf/Roboto-Medium.ttf" 56 txload 'ftitle !
	fmain txfont ;

|---- autosave: the editor text goes to its file every second if it changed
##asfile * 256
#ashash #astime

::savesrc | "file" --	; writes the editor (CRLF)
	mark
	fuente ( c@+ 1? 13 =? ( ,c 10 ) ,c ) 2drop
	savemem
	empty ;

:ashs | -- h	; hash of the editor text
	5381 fuente ( c@+ 1? rot 33 * + $ffffffff and swap ) 2drop ;

::asflush | --
	'asfile c@ 0? ( drop ; ) drop
	ashs ashash =? ( drop ; ) 'ashash !
	'asfile savesrc ;

::asauto | --
	msec astime - 1000 <? ( drop ; ) drop
	msec 'astime !
	asflush ;

::asopen | "default" "file" --	; loads the saved text, or the default one
	'asfile strcpy
	here 'asfile load 0 swap c!
	here c@ 0? ( drop edloadmem ashs 'ashash ! ; ) drop
	drop here edloadmem ashs 'ashash ! ;

|---- help over the 3d area: a list of strings ended by an empty one
:hline | y str -- y'
	dup pw 24 + pick3 $ffe8e8f0 ttxt drop 22 + ;

::helpdraw | 'list --
	showhelp 0? ( 2drop ; ) drop
	$f0101620 'fcolor ! pw 8 + 50 sw pw - 16 - sh 100 - frect
	62 swap ( dup c@ 1? drop dup >r hline r> >>0 ) drop 2drop
	$ffffffff 'fcolor ! ;

::dohelp
	1 showhelp xor 'showhelp ! ;
