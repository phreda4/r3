| str2vox - make voxel with a string descr
| PHREDA 2026
|
^r3/util/glgfx.r3
^r3/r3dv/ss3d.r3
^r3/r3dv/ssmulti.r3
^r3/lib/rand.r3

#eye 0 0 0
#to 0 0 0
#up 0 1.0 0
#giro 0.1 #alto 0.08
#mx #my	

| here build
| ssm_fill   | color x0 z0 l0 x1 z1 l1 --  fill with color
| ssm_erase  | x0 z0 l0 x1 z1 l1 --        erase
| ssm_paint  | color x0 z0 l0 x1 z1 l1 --  paint

:3>3 pick2 pick2 pick2 ;

:buildvox
	0 ssm_edit 
	0 ssm_clear

	$ffffff00 
	32 randmax dup dup 
	3>3 ssm_fill

	;	
	
:rebuildvox
	buildvox
	'ss3dupcols 'ss3duppal 'ss3dupspr ssm_sync 
	;
	

:check0 | v -- v fnand ; | check for any byte 0 in dword
	dup $01010101 - over nand $80808080 ;
	
:get32 | v -- x y z 
	dup 8 >> $1f and 
	over 16 >> $1f and 
	rot  24 >> $1f and 
	;

:get32c | v -- color-rgbM
	dup 8 >> $1f and dup 3 << or 24 << swap 
	dup 16 >> $1f and dup 3 << or 16 << swap
	24 >> $1f and dup 3 << or 8 << or or ;

| *** debug
:.p3
	pick2 pick2 pick2 "%d %d %d " .println
	;
| format 4byte token (dword) but ascii

| col1 col2 atr mod poi lin box sph	(.....xxx)
| put,erase,paint,???  				(...xx...)
| modify: erosion,color,grow

#vsizex #vsizey #vsizez	| size
#vcolor1 #vcolor2 #vatr	| colors
#vx1 #vy1 #vz1
#vx2 #vy2 #vz2
#vm1 #vm2 #vm3 | modifications

| jump table
:i0 | color1
	get32c 'vcolor1 ! ;
	
:i1 | color2
	get32c 'vcolor2 ! ;
	
:i2 | atrib
	'vatr ! ;
	
:i3 | modif	
	get32 'vm3 ! 'vm2 ! 'vm1 ! ;
	
:i4 | point |d
	get32 'vz1 ! 'vy1 ! 'vx1 ! 
	vcolor1 vx1 vy1 vz1 
	3>3 ssm_fill | point
	;
:i5 | line | e
	get32 'vz2 ! 'vy2 ! 'vx2 ! ;
	
:i6 | box  | f
	get32 'vz2 ! 'vy2 ! 'vx2 ! 
	vcolor1 
	vx1 vy1 vz1 
	vx2 vy2 vz2
	ssm_fill | box
	;
	
:i7	| sphere | g
	get32 'vz2 ! 'vy2 ! 'vx2 ! ;
	
#listj i0 i1 i2 i3 i4 i5 i6 i7

| NEVER CRASH !!!!
:strbuild | str --
	d@+ 
	dup $ff and $76 <>? ( 2drop "no size" .println ; ) drop
	get32 1+ 'vsizez ! 1+ 'vsizey ! 1+ 'vsizex ! 
	( d@+ check0 nand? drop 
		dup $7 and 		|dup ">%d<" .println
		3 << 'listj + @ ex
		) 3drop
	|.cr
	|vsizez vsizey vsizex "%d %d %d" .println
	;
	
:testconvert
	0 ssm_edit 
	0 ssm_clear

	"v___@_@_d@@@dAAAdBBB@@@_dCCCfGHI" strbuild

	$ffffff00 
	32 randmax dup dup 
	3>3 ssm_fill
	
	'ss3dupcols 'ss3duppal 'ss3dupspr ssm_sync 
	;
	
:init
	16 $ffff ssm_ini
	32 32 32 ssm_add drop
	buildvox
	ssm_close ssm_image
	1 ss3dmem
	ss3dreset
	0 0 0 0 0 0 1.0 packq 5.0 0 $ffffff00 0 ss3dset ;

:cam
	alto sincos 4.0 *. swap 4.0 *. 'eye 8 + !
	giro sincos pick2 *. 'eye 16 + ! *. 'eye !
	'eye 'to 'up rl_camera ;

:raton
	sdlb 1? (
		sdlx mx - 130 * neg 'giro +!
		sdly my - 130 * alto + -0.2 max 0.2 min 'alto !
		cam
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
	<f1> =? ( testconvert )
	>esc< =? ( exit )
	drop ;

:
	"ss3d minimo" 800 600 GLini
	glgfx
	init
	rl_init
	sw sh rl_resizewin
	cam
	'main SDLshow
	rl_shutdown
	SS3Dshutdown
	GLend ;
