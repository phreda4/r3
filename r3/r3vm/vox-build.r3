|MEM 256
| vox-build.r3 - make voxel models with code (arena-vox.r3 is the game)
| PHREDA 2026
|
| Free  : one 32^3 cube, palette colors (0 = empty), tic = time
| Full  : one 32^3 cube, the code leaves $RRGGBBuma (1 = empty), tic = time
| Multi : NX x NY x NZ sprites of 32^3 (10 x 2 x 10 = 320 x 64 x 320), full color
| Words besides the game ones:
|   tic                        time step (from..to, one step every ms)
|   r g b rgb                  color from 0..255 components
|   col rough metal glow mat   material: rough 0..7, metal 0..7, glow 0..3
|   a amp sin / cos            amp * sin(a), a: 256 = one turn
|   x y z size noise           smooth noise 0..255 (size = cell in voxels)
|   cx cy cz r sphere          <=0 inside
|   cx cy cz rx ry rz box      <=0 inside (half sizes)
|   hue sat val hsv            color (Full / Multi), the hue wraps
|   : column ... ;             if defined, runs once per x z column before its voxels (y is 0
|                              there); what it stores in variables is kept for the column
| The code of each mode and the settings are saved by themselves in mem/voxbuild*.
| Load / Save: files in r3/r3vm/voxcode/. "Record" saves one sprite per tic in a .ssv;
| "Export" in Multi saves .ssv + .ssm (one node per non-empty sprite).
|
| F1 run | F2 play | F3 next tic | F4 reset view | F5 axes | F6 full view (Multi) | F7 help
| ESC cancel / close / quit
| mouse: left = turn or orbit | right = move | middle = move (Multi: look around) | wheel = zoom
| full view: W A S D or arrows = fly, Q E = down / up

^r3/r3vm/voxfly.r3
^r3/lib/gui/rimmfile.r3
^r3/lib/svox/ssmodel.r3

#freemode 1	| 1 free, 2 full color, 3 multi
#esclatch 0
#nvx
#sy

:rspr | -- n		; sprite of the single cube
	0 ;
:cenR | -- x y z
	0.0 0.0 0.0 ;

#NPOOL 256
#vfb * 131072
#gbx #gby #gbz		| first voxel of the block
#ppad #ly #ci

:pbase | -- n		; first sprite of the pool
	1 ;

:tocol | value -- color
	vfull 1? ( drop ; ) drop
	0? ( drop 1 ; )
	palc ;

:genfail | -- 0
	errsrc markerr 2 'ustate ! 0 ;

:gencol | x z -- 1/0
	dup gbz + 'vz ! 10 << swap dup gbx + 'vx ! or	| z<<10|x
	orgy 'vy !
	colip 1? ( runcolumn ) drop
	terror 1? ( 2drop 0 ; ) drop
	0 ( 32 <?
		dup gby + 'vy !
		runvox
		terror 1? ( 4drop 0 ; ) drop
		tocol
		pick2 pick2 5 << or 2 << 'vfb + d!
		1 + ) 2drop
	1 ;

:genblk | bx by bz -- 1/0	; block in sprites; 0 = runtime error
	5 << 'gbz ! 5 << 'gby ! 5 << 'gbx !
	0 ( 32 <?
		0 ( 32 <?
			dup pick2 gencol 0? ( 3drop genfail ; ) drop
			1 + ) drop
		1 + ) drop
	1 ;

:pv1 | i --
	dup 2 << 'vfb + d@ $ffffffff and
	1 =? ( 2drop ; )					| i c
	over 5 >> 31 and 31 swap - 'ly !
	over 31 and pick2 10 >> ssm_ci 'ci !
	ci 7 << ly 2 << + ppad + d!			| i
	drop
	1 ly << ci ssm_mask dup d@ rot or swap d!
	1 'nvx +! ;

:putfull | spr --	; copies vfb into the sprite
	dup ssm_clear
	ssm_open <>? ( drop ; ) drop
	ssm_pad 'ppad !
	0 ( 32768 <? dup pv1 1 + ) drop
	ssm_dirty ;

:poolclr | --		; empties the pool, from the last one (nothing to move in the color strip)
	NPOOL ( 1? 1 -
		dup pbase + dup ssm_rlen 1? ( over ssm_clear ) 2drop
		) drop
	ssm_close ssm_clrerr ;

|---- time
#tfrom 0 #tto 31 #tms 150
#playing 0
#tlast 0
#job 0		| 0 none, 1 multi, 2 record
#jk #jn
#msg 0
#msgbuf * 256
#tsave
#recspr -1		| sprite of the pool being shown, -1 = the single cube
#fnvx * 2048	| voxels of each frame of the pool
#cok 0 #cfrom #cto	| frames from cfrom to cto are ready in the pool
#jfile * 1024

:say | "text" --
	'msgbuf strcpy 'msgbuf 'msg ! ;

| frames of the pool: built by Play (or Record), then only swapped
:cacheoff 0 'cok ! -1 'recspr ! ;
:cached? | -- 1/0		; the current tic is ready
	cok 0? ( ; ) drop
	tfrom cfrom <>? ( drop 0 ; ) drop
	tto cto <>? ( drop 0 ; ) drop
	tic tfrom <? ( drop 0 ; ) tto >? ( drop 0 ; ) drop
	1 ;
:nframes | -- n
	tto tfrom - 1 + ;

:regen | --		; single cube modes: runs the compiled code with the current tic
	ustate 1 <>? ( drop ; ) drop
	0 'nvx ! 16 'orgx ! 16 'orgy ! 16 'orgz !
	0 0 0 genblk 0? ( drop 0 'playing ! ; ) drop
	rspr putfull upvox ;

:runsingle
	0 'job ! cok 1? ( poolclr ) drop cacheoff
	compileuser 0? ( drop 0 'playing ! ; ) drop
	findcolumn 'colip !
	1 'ustate ! 0 'msg !
	regen ;

:runmulti
	0 'job ! 0 'playing ! cacheoff
	mnx mny * mnz * NPOOL >? ( drop "Too many sprites (max 256)" say ; ) drop
	compileuser 0? ( drop ; ) drop
	findcolumn 'colip !
	1 'ustate ! 0 'msg !
	poolclr
	mnx 'dnx ! mny 'dny ! mnz 'dnz !
	dnx 4 << 'orgx ! dny 4 << 'orgy ! dnz 4 << 'orgz !
	0 'jk ! dnx dny * dnz * 'jn !
	0 'nvx !
	1 'job ! ;

:runuser
	freemode 3 =? ( drop runmulti ; ) drop
	runsingle ;

:jobmulti1 | --		; one sprite: k = x + z*nx + y*nx*nz
	jk dnx mod
	jk dnx dnz * /
	jk dnx / dnz mod
	genblk 0? ( drop 0 'job ! 0 'dnx ! ; ) drop
	jk pbase + putfull
	1 'jk +!
	jk jn <? ( drop ; ) drop
	0 'job ! ;

:showtic | --		; shows the frame of the current tic
	cached? 1? ( drop tic tfrom - dup pbase + 'recspr ! 3 << 'fnvx + @ 'nvx ! ; ) drop
	-1 'recspr ! regen ;

:recend
	0 'job !
	tsave 'tic !
	showtic ;

:fillend | --		; all the frames from..to are in the pool
	ssm_close
	ssm_err 1? ( drop cacheoff "Out of color memory" say
		job 3 =? ( 1 'playing ! ) drop	| play computing each tic
		recend ; ) drop
	1 'cok ! tfrom 'cfrom ! tto 'cto !
	job 2 =? ( drop
		'jfile pbase jn ssm_saver
		jn "%d frames saved" sprint say
		recend ; ) drop
	0 'job ! tfrom 'tic ! showtic
	msec 'tlast ! 1 'playing ! ;

:jobrec1 | --		; one tic into one sprite of the pool
	tfrom jk + 'tic !
	0 'nvx !
	0 0 0 genblk 0? ( drop 0 'job ! cacheoff tsave 'tic ! ; ) drop
	jk pbase + dup putfull 'recspr !
	nvx jk 3 << 'fnvx + !
	1 'jk +!
	jk jn <? ( drop ; ) drop
	fillend ;

#jt0
:jobstep
	job 0? ( drop ; ) drop
	msec 'jt0 !
	( job 1? drop
		job 1 =? ( jobmulti1 ) 2 =? ( jobrec1 ) 3 =? ( jobrec1 ) drop
		msec jt0 - 60 >? ( drop upvox ; ) drop
		) drop
	upvox ;

:canceljob
	job 2 =? ( drop cacheoff "Recording canceled" say recend ; )
	3 =? ( drop cacheoff "Canceled" say recend ; )
	1 =? ( "Canceled" say )
	drop 0 'job ! ;

:startrec | "file" --
	'jfile strcpy
	ustate 1 <>? ( drop "Run the code first (F1)" say ; ) drop
	tto tfrom - 1 + 'jn !
	jn 1 <? ( drop "'to' must not be lower than 'from'" say ; )
	NPOOL >? ( drop "Max 256 frames" say ; ) drop
	0 'playing ! 0 'msg !
	tic 'tsave ! poolclr cacheoff
	0 'jk ! 0 'nvx ! 2 'job ! ;

:ticset | n --
	'tic !
	freemode 3 =? ( drop ; ) drop
	job 1? ( drop ; ) drop
	showtic ;
:ticnext
	tic 1 + tto >? ( drop tfrom ) ticset ;
:ticprev
	tic 1 - tfrom <? ( drop tto ) ticset ;
:doplay
	freemode 3 =? ( drop ; ) drop
	ustate 1 <>? ( drop ; ) drop
	job 3 =? ( drop canceljob ; ) 1? ( drop ; ) drop
	playing 1? ( drop 0 'playing ! ; ) drop
	msec 'tlast !
	nframes 1 <? ( drop 1 'playing ! ; ) NPOOL >? ( drop 1 'playing ! ; ) drop
	cok 1? ( tfrom cfrom =? ( tto cto =? ( 3drop 1 'playing ! ; ) drop ) drop ) drop
	| prepare the frames first
	0 'msg ! tic 'tsave ! poolclr cacheoff
	nframes 'jn ! 0 'jk ! 0 'nvx ! 3 'job ! ;
:anim
	playing 0? ( drop ; ) drop
	job 1? ( drop ; ) drop
	msec tlast - tms <? ( drop ; ) drop
	msec 'tlast !
	ticnext ;

|----------------------------------
| multi: export .ssv + .ssm
#spath * 1024
#nn

:basename | path -- name
	dup >a ( ca@+ 1? 47 =? ( a> rot drop swap ) drop ) drop ;

:blockpos | b n -- pos	; center of the block in voxels (16.16)
	4 << swap 5 << 16 + swap - 16 << ;

:addblk | k --
	dup pbase + ssm_rlen 0? ( 2drop ; ) drop		| empty sprite: no node
	dup 0 ssmo_node -? ( 2drop ; ) 'nn !			| k
	dup dnx mod dnx blockpos
	over dnx dnz * / dny blockpos
	pick2 dnx / dnz mod dnz blockpos
	nn ssmo_npos drop ;

:exportssm | "file.ssm" --
	dnx 0? ( 2drop "Nothing generated" say ; ) drop
	ssm_close
	jk jn <? ( 2drop "Generation was canceled: press F1 again" say ; ) drop
	ssm_err 1? ( 2drop "Out of color memory: not saved" say ; ) drop
	'jfile strcpy
	'jfile 'spath strcpy
	$76 'spath count + 1 - c!		| .ssm -> .ssv
	'spath pbase dnx dny * dnz * ssm_saver
	mark
	dnx dny * dnz * 1 + 1 1 1 ssmo_new drop
	'spath basename ssmo_ssv!
	-1 -1 ssmo_node drop			| root
	0 ( dnx dny * dnz * <? dup addblk 1 + ) drop
	'jfile ssmo_save
	ssmo_nodes 1 - "Saved .ssv + .ssm (%d nodes)" sprint say
	empty ;

|----------------------------------
| files: codes and exports, with the rimm dialog
#fbuf * 1024
#fpend 0	| 1 load code, 2 save code, 3 record, 4 export
#ppop 0

:ask | path pend mode ext --
	uiFileFilter rot rot 'fpend ! 'fbuf strcpy
	'fbuf 1024 rot uiFileAsk ;
:b_load "r3/r3vm/voxcode/" 1 1 "r3" ask ;
:b_save "r3/r3vm/voxcode/" 2 2 "r3" ask ;
:b_rec "media/ssv/" 3 2 "ssv" ask ;
:b_export
	job 1? ( drop ; ) drop
	"media/ssv/" 4 2 "ssm" ask ;

:ensext | ".ext" --		; fbuf ends with .ext
	'fbuf over =pos nip 1? ( 2drop ; ) drop
	'fbuf strcat ;

:dopend
	fpend 0 'fpend !
	1 =? ( drop 0 'playing ! 0 'job ! 'fbuf edload clearmark 0 'ustate ! cacheoff "Code loaded: F1 to run" say uiRefocus ; )
	2 =? ( drop ".r3" ensext 'fbuf savesrc "Code saved" say ; )
	3 =? ( drop ".ssv" ensext 'fbuf startrec ; )
	4 =? ( drop ".ssm" ensext 'fbuf exportssm ; )
	drop ;

|----------------------------------
| screens

#freecode
"| Free mode: F1 runs. x y z from -16 to 15, y is the height. tic is the time (F2 plays).
| colors: 0 empty, 1..16 or white grey black darkbrown brown pink red orange yellow
| lightgreen green darkblue blue lightblue purple peach
: x dup * y dup * + z dup * +
	tic 12 mod 4 + dup * >? ( drop 0 ; ) drop
	x y z + + 1 and red + ;
"
#fullcode
"| Full color: leave $RRGGBBuma, 1 = empty. r g b rgb, col rough metal glow mat
: x dup * y dup * + z dup * +
	225 >? ( drop 1 ; ) drop
	x 8 * 128 +  y 8 * 128 +  z tic + 8 * 255 and  rgb
	y 6 >? ( drop 1 6 0 mat ; ) drop ;
"
#multicode
"| Multi: x z from -160 to 159, y from -32 to 31 (10 x 2 x 10 sprites). 1 = empty
| column runs once per x z: the height is computed there
#h
:column x 2 * tic 4 * + 12 sin  z 3 * 10 sin +  'h ! ;
: y h >? ( drop 1 ; ) drop
	y -8 <? ( drop blue ; ) drop
	y 12 >? ( drop white ; ) drop
	green ;
"

|----------------------------------
| modes and settings
#cfg * 56

:savecfg
	'cfg freemode swap !+ tfrom swap !+ tto swap !+ tms swap !+ mnx swap !+ mny swap !+ mnz swap !
	'cfg 56 "mem/voxbuild.mem" save ;
:loadcfg
	'cfg 0 56 cfill
	'cfg "mem/voxbuild.mem" load 'cfg - 56 <? ( drop ; ) drop
	'cfg @+ 'freemode ! @+ 'tfrom ! @+ 'tto ! @+ 'tms ! @+ 'mnx ! @+ 'mny ! @ 'mnz ! ;

:resetview
	freemode 3 =? ( drop 270 'camsx ! fullview 1? ( 0 'camsx ! ) drop flyreset ; ) drop
	0.0 0.0 0.0 settgt 3.4 'cdist !
	-0.10 'cam_pit ! 0.12 'cam_yaw ! 206 'camsx ! ;

:dofull
	freemode 3 <>? ( drop ; ) drop
	1 fullview xor 'fullview !
	0 'kf ! 0 'kr ! 0 'ku !
	270 fullview 1? ( nip 0 swap ) drop 'camsx !
	uiRefocus ;
:setvm | mode --
	dup 'freemode !
	2 <? ( drop 0 'vfull ! $1f 'cmask ! 0 'nocol ! ; ) drop
	1 'vfull ! $ffffffff 'cmask ! 1 'nocol ! ;

:modecode | -- "default" "file"
	freemode
	2 =? ( drop 'fullcode "mem/voxbuild-full.r3" ; )
	3 =? ( drop 'multicode "mem/voxbuild-multi.r3" ; )
	drop 'freecode "mem/voxbuild-free.r3" ;

:openmode | mode --
	asflush
	setvm
	0 'playing ! 0 'job ! cacheoff 0 'msg ! 0 'fullview ! 0 'tic ! 0 'ustate ! 0 'dnx !
	modecode asopen
	clearmark
	resetview
	poolclr
	rspr ssm_clear upvox
	uiRefocus
	freemode 3 <? ( runuser ) drop ;

:gofree freemode 1 =? ( drop ; ) drop 1 openmode ;
:gofull freemode 2 =? ( drop ; ) drop 2 openmode ;
:gomulti freemode 3 =? ( drop ; ) drop 3 openmode ;

#ni #k
:blockw | b n -- pos	; center of the block in world units (voxel = 0.01)
	4 << swap 5 << 16 + swap - 0.01 * ;
:placeblk | --
	k pbase + ssm_rlen 0? ( drop ; ) drop
	k dnx mod dnx blockw
	k dnx dnz * / dny blockw
	k dnx / dnz mod dnz blockw
	0 0 0 1.0 packq 1.0 k pbase + $ffffff00 ni ss3dset
	1 'ni +! ;
:placemulti
	0 'ni !
	dnx 1? ( 0 'k ! ( k dnx dny * dnz * <? drop placeblk 1 'k +! ) drop ) drop
	ni ss3dlen! ;
:placeplay
	freemode 3 =? ( drop placemulti ; ) drop
	cenR qcube oscl lscale *. recspr -? ( drop rspr ) $ffffff00 0 ss3dset
	1 ss3dlen! ;

:viewmouse
	ppop 1? ( drop ; ) drop
	freemode 3 =? ( drop
		immMouse
		1 =? ( flywheel )
		2 =? ( dnmouse )
		3 =? ( sdlb 1 =? ( flyorbit ) 2 =? ( flylook ) 4 =? ( flypan ) drop )
		drop ; ) drop
	immMouse
	1 =? ( wheelcam )
	2 =? ( dnmouse )
	3 =? ( sdlb 1 =? ( orbitmouse ) 2 =? ( panmouse ) 4 =? ( panmouse ) drop )
	drop ;
:cubeaxes
	showaxes 0? ( drop ; ) drop
	freemode 3 =? ( drop boxclip ; ) drop
	cenR axes ;

:modestatus | y --
	'sy !
	job 1 =? ( drop jn jk "Generating sprite %d of %d  (ESC cancels)" sprint 16 sy $ffffe040 ttxt ; )
	2 =? ( drop jn jk "Recording frame %d of %d  (ESC cancels)" sprint 16 sy $ffffe040 ttxt ; )
	3 =? ( drop jn jk "Preparing frame %d of %d  (ESC cancels)" sprint 16 sy $ffffe040 ttxt ; )
	drop
	ustate 2 =? ( drop errtxt 16 sy $ffff6060 ttxt "look at the marked word in the editor" 16 sy 22 + $ffa0a0a0 ttxt ; )
	1 =? ( nvx utok "%d tokens   %d voxels" sprint 16 sy $ffffffff ttxt )
	0? ( "Write your code and press F1" 16 sy $ffa0a0a0 ttxt )
	drop
	msg 1? ( dup 16 sy 22 + $ff80ff80 ttxt ) drop ;
:cell | x y w --
	30 uiBox ;
:timeui | y --
	'sy !
	freemode 3 <>? (
		16 sy 90 cell 'doplay "Play F2" playing 1? ( swap drop "Pause F2" swap ) drop uiBtn
		) drop
	112 sy 40 cell 'ticprev "<" uiBtn
	156 sy 40 cell 'ticnext ">" uiBtn
	tic "tic %d" sprint 208 sy 6 + $ffffffff ttxt
	freemode 3 =? ( drop "F1 generates with this tic" 300 sy 6 + $ffa0a0a0 ttxt ; ) drop
	"from" 16 sy 42 + $ffa0a0a0 ttxt
	62 sy 36 + 80 cell 0 9999 'tfrom uiDragi
	"to" 160 sy 42 + $ffa0a0a0 ttxt
	184 sy 36 + 80 cell 0 9999 'tto uiDragi
	"ms" 282 sy 42 + $ffa0a0a0 ttxt
	312 sy 36 + 80 cell 20 2000 'tms uiDragi
	408 sy 36 + 116 cell 'b_rec "Record SSV" uiBtn ;
:multiui | y --
	'sy !
	"sprites  x" 16 sy 6 + $ffa0a0a0 ttxt
	108 sy 60 cell 1 16 'mnx uiDragi
	"y" 180 sy 6 + $ffa0a0a0 ttxt
	198 sy 60 cell 1 8 'mny uiDragi
	"z" 270 sy 6 + $ffa0a0a0 ttxt
	288 sy 60 cell 1 16 'mnz uiDragi
	mnz 5 << mny 5 << mnx 5 << "%d x %d x %d" sprint 362 sy 6 + $ffffffff ttxt
	16 sy 36 + 180 cell 'b_export "Export SSV + SSM" uiBtn ;
:headbtns
	8 6 pw 16 - 34 uiBox 4 4 uiPad
	'gofree "Free" uiNBtn 'gofull "Full color" uiNBtn 'gomulti "Multi" uiNBtn
	'dohelp "Help F7" uiNBtn 'exit "Quit" uiNBtn uiLn
	8 42 pw 16 - 34 uiBox 4 4 uiPad
	'runuser "Run F1" uiNBtn 'b_load "Load" uiNBtn 'b_save "Save" uiNBtn uiLn
	freemode
	1 =? ( "FREE" 440 48 $ff80ff80 ttxt )
	2 =? ( "FULL" 440 48 $ff80ff80 ttxt )
	3 =? ( "MULTI" 440 48 $ff80ff80 ttxt )
	drop ;

:rightui | buttons over the 3d area (after the mouse zone of the camera, so they win the click)
	freemode 3 =? ( sw 374 - 12 112 30 uiBox 'dofull "Full view F6" uiBtn ) drop
	sw 154 - 12 142 30 uiBox
	'resetview "Reset view F4" uiBtn
	sw 254 - 12 92 30 uiBox
	'doaxes "Axes F5" uiBtn ;

#help
	"Your code runs once per voxel and leaves a color."
	"Free: 0 = empty, 1..16.    Full / Multi: $RRGGBBuma, 1 = empty (0 is black)."
	" "
	"x y z          voxel (y is the height)        tic    time step"
	"min max sign abs sqrt mod + - * /"
	"a b =? <? >? <=? >=? <>? ( ... )     runs the block when true"
	"dup drop swap over rot nip           the stack"
	": name ... ;    #var   'var !        your own words and variables"
	"white grey black darkbrown brown pink red orange yellow"
	"lightgreen green darkblue blue lightblue purple peach"
	" "
	"r g b rgb                    color from 0..255"
	"col rough metal glow mat     rough 0..7, metal 0..7, glow 0..3"
	"a amp sin    a amp cos       256 = one turn"
	": column ... ;               runs once per x z column (y is 0), faster"
	"x y z size noise             smooth noise 0..255"
	"cx cy cz r sphere            <=0 inside"
	"cx cy cz rx ry rz box        <=0 inside (half sizes)"
	"hue sat val hsv              color, all 0..255 (Full / Multi)"
	" "
	"F1 run   F2 play   F3 next tic   F4 reset view   F5 axes   F6 full view"
	"Mouse: left = turn / orbit, right = pan, middle = look (Multi), wheel = zoom"
	""

:panel
	0 0 pw sh uiBox $e0141824 bg
	headbtns
	8 80 pw 16 - sh 276 - uiBox 4 4 uiPad
	fmono txfont uiEdit showmark fmain txfont
	sh 188 - timeui
	freemode 3 =? ( sh 148 - multiui sh 74 - modestatus ) drop
	freemode 3 <>? ( sh 112 - modestatus ) drop
	freemode 1 =? ( legend ) drop ;

:playui
	panel
	rightui
	freemode 3 <>? ( "YOUR CUBE" cenR $ff80ff80 cubelabel ) drop
	cubeaxes
	'help helpdraw ;

:fullui		| multi without the panel: the keys move the camera
	"WASD / arrows: fly   Q E: down up   left: orbit   right: pan   middle: look   wheel: zoom   F6 / ESC: panel"
	16 sh 30 - $ffa0a0a0 ttxt
	job 1? ( jn jk "Generating %d / %d" sprint 16 12 $ffffe040 ttxt ) drop
	rightui
	cubeaxes
	'help helpdraw ;

:escape
	ppop 1? ( drop ; ) drop
	showhelp 1? ( drop dohelp ; ) drop
	job 1? ( drop canceljob ; ) drop
	fullview 1? ( drop dofull ; ) drop
	exit ;

:playkeys
	ppop 1? ( drop 0 'kf ! 0 'kr ! 0 'ku ! ; ) drop
	sdlkey
	<esc> =? ( 1 'esclatch ! escape )
	>esc< =? ( esclatch 0? ( escape ) drop 0 'esclatch ! )
	<f1> =? ( runuser )
	<f2> =? ( doplay )
	<f3> =? ( ticnext )
	<f4> =? ( resetview )
	<f5> =? ( doaxes )
	<f6> =? ( dofull )
	<f7> =? ( dohelp )
	<w> =? ( 1 'kf ! ) >w< =? ( 0 'kf ! )
	<s> =? ( -1 'kf ! ) >s< =? ( 0 'kf ! )
	<d> =? ( 1 'kr ! ) >d< =? ( 0 'kr ! )
	<a> =? ( -1 'kr ! ) >a< =? ( 0 'kr ! )
	<e> =? ( 1 'ku ! ) >e< =? ( 0 'ku ! )
	<q> =? ( -1 'ku ! ) >q< =? ( 0 'ku ! )
	<up> =? ( 1 'kf ! ) >up< =? ( 0 'kf ! )
	<dn> =? ( -1 'kf ! ) >dn< =? ( 0 'kf ! )
	<ri> =? ( 1 'kr ! ) >ri< =? ( 0 'kr ! )
	<le> =? ( -1 'kr ! ) >le< =? ( 0 'kr ! )
	drop ;

:playcam
	freemode 3 =? ( drop flykeys flycam ; ) drop
	makecam ;
:playframe
	jobstep
	anim
	playcam placeplay
	rl_frame_begin SS3Ddraw light rl_frame_end
	fini
	uiStart 4 4 uiPad
	fullview 0? ( pw 0 sw pw - sh immBox ) 1? ( 0 0 sw sh immBox ) drop viewmouse
	fullview 0? ( playui ) 1? ( fullui ) drop
	uiPopup? 'ppop !
	uiEnd
	fend
	uiFileDone? 1? ( dopend ) drop
	asauto
	playkeys
	GLUpdate ;

:initmem	| sprite 0: the single cube; then the pool
	NPOOL 1 + $700000 65536 + ssm_ini
	NPOOL 1 + ( 1? 1 - 32 32 32 ssm_add drop ) drop ;

: |<<< Boot
	"VOX BUILD" 1280 768 rimmGLini
	fonts_ini
	edram
	'fbuf 0 1024 cfill 'asfile 0 256 cfill
	voxvm_ini
	32 32 32 setgridn
	initmem
	ssm_image
	256 ss3dmem
	scene_ini
	mark
	loadcfg
	freemode 1 max 3 min openmode
	'playframe SDLshow
	asflush savecfg
	scene_end
	GLend ;
