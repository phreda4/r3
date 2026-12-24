| voxvm.r3 - the voxel VM of arena-vox and vox-build (rcodevm + voxel words)
| PHREDA 2026
|
| voxvm_ini                  registers the words (once, at boot)
| compileuser  -- 1/0        compiles the editor text
| runvox       -- color      runs the code for the voxel vx vy vz
| findcolumn   -- ip/0       the user word "column" (once per x z column)
| runcolumn    --            runs it (y is 0 there); afterwards runvox keeps its variables
^r3/lib/str.r3
^r3/rimm/rimmedit.r3
^r3/r3vm/rcodevm.r3

##tic 0			| time step seen by the code
##vfull 0		| 1 = the colors of the VM are $RRGGBBuma
##cmask $1f		| mask of the value left by the code
##nocol 0		| empty voxel: 0 in palette modes, 1 in full color
##orgx 16 ##orgy 16 ##orgz 16	| x y z of the code = voxel - org
##vx ##vy ##vz
##ustate 0		| 0 not run, 1 ok, 2 error
##utok 0
##solved 0
##colip 0		| ip of the user word "column", 0 = none
##pal [
$000000 $F4F1EA $9AA0A8 $1B1C20 $4A2C1A $A0612F $FF7FB0 $E8223A
$FF9A1F $FFE23A $8CE05A $1FA14F $23367A $2E7FE8 $7ED3FF $8E4FC4
$FFCDA6 $6B2056 $A79BD0 $55585F $1AA39A $0E5E34 $7A1530 $D4A017
$BFE9FF $FF6F3C $C0FF3E $3EFFC0 $3E8CFF $30406A $FF004D $FFEC27 ]
::palc | i -- color	; $RRGGBBuma
	2 << 'pal + d@ 8 << ;

:ix vx orgx - 32 << vmpush ;
:iy vy orgy - 32 << vmpush ;
:iz vz orgz - 32 << vmpush ;
:imin vmpop 32 >> vmpop 32 >> min 32 << vmpush ;
:imax vmpop 32 >> vmpop 32 >> max 32 << vmpush ;
:isign | -1, 0 or 1 (the sign of r3 returns 1 for 0)
	vmpop 32 >>
	0 <? ( drop -1 32 << vmpush ; )
	0? ( drop 0 vmpush ; ) drop
	1 32 << vmpush ;
:kcol | i --			; color name: index in palette modes, real color in full color
	vfull 1? ( drop palc 32 << vmpush ; ) drop 32 << vmpush ;
:kwhite 1 kcol ;
:kgrey 2 kcol ;
:kblack 3 kcol ;
:kdarkbrown 4 kcol ;
:kbrown 5 kcol ;
:kpink 6 kcol ;
:kred 7 kcol ;
:korange 8 kcol ;
:kyellow 9 kcol ;
:klightgreen 10 kcol ;
:kgreen 11 kcol ;
:kdarkblue 12 kcol ;
:kblue 13 kcol ;
:klightblue 14 kcol ;
:kpurple 15 kcol ;
:kpeach 16 kcol ;

:itic tic 32 << vmpush ;
:popn | -- n
	vmpop 32 >> ;
:byte0 | n -- 0..255
	0 max 255 min ;
:irgb | r g b -- col
	popn byte0 8 <<
	popn byte0 16 << or
	popn byte0 24 << or
	32 << vmpush ;
:imat | col rough metal glow -- col
	popn 3 and
	popn 7 and 2 << or
	popn 7 and 5 << or
	popn $ffffff00 and or
	32 << vmpush ;
:isin | a amp -- v
	popn popn 8 << sincos drop *. 32 << vmpush ;
:icos | a amp -- v
	popn popn 8 << sincos nip *. 32 << vmpush ;

:hash3 | x y z -- 0..255
	1274126177 * swap 668265263 * + swap 374761393 * +
	dup 13 >> xor 1103515245 * 16 >> $ff and ;

#nx0 #ny0 #nz0 #ntx #nty #ntz #ns
:corner | i -- v		; value of the lattice point i of the cell
	dup 1 and nx0 +
	over 1 >> 1 and ny0 +
	pick2 2 >> nz0 +
	hash3 nip ;
:lerp | a b t -- v		; t 0..256
	>r over - r> 8 *>> + ;
:smooth | n -- cell t	; t eased 0..256
	100000 ns * + dup ns / swap ns mod 8 << ns /
	dup dup * 768 rot 2* - * 16 >> ;

:inoise | x y z size -- 0..255	; smooth noise, size = cell in voxels
	popn 1 max 'ns !
	popn smooth 'ntz ! 'nz0 !
	popn smooth 'nty ! 'ny0 !
	popn smooth 'ntx ! 'nx0 !
	0 corner 1 corner ntx lerp 2 corner 3 corner ntx lerp nty lerp
	4 corner 5 corner ntx lerp 6 corner 7 corner ntx lerp nty lerp
	ntz lerp 32 << vmpush ;

:isphere | cx cy cz r -- d	; <=0 inside
	popn dup * neg
	popn vz orgz - - dup * +
	popn vy orgy - - dup * +
	popn vx orgx - - dup * +
	32 << vmpush ;

:ibox | cx cy cz rx ry rz -- d	; <=0 inside
	popn popn popn		| rz ry rx
	popn vz orgz - - abs pick3 -
	popn vy orgy - - abs pick3 - max
	popn vx orgx - - abs pick2 - max
	nip nip nip 32 << vmpush ;

#hh #hs #hv #hf
:hsvp hv 255 hs - * 255 / ;
:hsvq hv 255 hs hf * 255 / - * 255 / ;
:hsvt hv 255 hs 255 hf - * 255 / - * 255 / ;
:hsvrgb | r g b -- col
	8 << swap 16 << or swap 24 << or 32 << vmpush ;
:ihsv | hue sat val -- color	; all 0..255, the hue wraps
	popn byte0 'hv ! popn byte0 'hs !
	popn $ff and 6 * dup $ff and 'hf ! 8 >> 'hh !
	hh
	0? ( drop hv hsvt hsvp hsvrgb ; )
	1 =? ( drop hsvq hv hsvp hsvrgb ; )
	2 =? ( drop hsvp hv hsvt hsvrgb ; )
	3 =? ( drop hsvp hsvq hv hsvrgb ; )
	4 =? ( drop hsvt hsvp hv hsvrgb ; )
	drop hv hsvp hsvq hsvrgb ;

#wordt * 640
#words "x" "y" "z" "min" "max" "sign"
	"white" "grey" "black" "darkbrown" "brown" "pink" "red" "orange"
	"yellow" "lightgreen" "green" "darkblue" "blue" "lightblue" "purple" "peach"
	"tic" "rgb" "mat" "sin" "cos"
	"noise" "sphere" "box" "hsv" 0
#worde ix iy iz imin imax isign
	kwhite kgrey kblack kdarkbrown kbrown kpink kred korange
	kyellow klightgreen kgreen kdarkblue kblue klightblue kpurple kpeach
	itic irgb imat isin icos
	inoise isphere ibox ihsv
#wordd ( $10 $10 $10 $f2 $f2 $01
	$10 $10 $10 $10 $10 $10 $10 $10 $10 $10 $10 $10 $10 $10 $10 $10
	$10 $e3 $d4 $f2 $f2
	$d4 $d4 $b6 $e3 0 )

#steps #errip
::voxvm_ini
	'wordt 'words vmlistok
	'wordt 'worde 'wordd vmcpuio ;

::voxvm_game | --	; the game does not get the construction words (noise sphere box hsv)
	0 'wordt 27 3 << + ! ;

:vmloop | --		; from ip to the end of the word, or until an error
	0 'steps !
	ip ( 1? vmstepck
		1 'steps +! steps 20000 >? ( 17 'terror ! ) drop
		terror 1? ( drop 'errip ! ; ) drop
		) drop ;

:vmrst		| with a column word the variables are kept
	colip 0? ( drop vmreset ; ) drop
	vmboot vmstart ;

::runvox | -- color
	vmrst vmloop
	terror 1? ( drop 0 ; ) drop
	vmdeep 1 <? ( drop nocol ; ) drop
	vmpop 32 >> cmask and ;

::runcolumn | --
	vmreset colip vmstart vmloop ;

:iscolumn | entry -- ip/0
	dup 1 and? ( drop drop 0 ; ) drop
	dup 16 >> $ffff and src + "column" =w 0? ( 2drop 0 ; ) drop
	32 >> code + ;

#found
::findcolumn | -- ip/0
	0 'found !
	'dicc ( dicc> <?
		@+ iscolumn 1? ( dup 'found ! ) drop
		) drop
	found ;

::errtxt | -- str
	terror 17 =? ( drop "too many steps (infinite loop?)" ; ) drop
	vmerror ;
::codetokens | -- n
	code 8 - @ 16 >> $ffff and ;
::errsrc | -- src		; source position of the failing instruction
	errip 0? ( drop fuente ; ) 8 - vm2src
	fuente max fuente count nip fuente + min ;
::markerr | src --
	'fuente> ! clearmark fuente> $3f00ff44 addsrcmark ;		| red outline, translucent red fill (the word is still readable)

::compileuser | -- 1/0
	0 'colip !
	empty mark
	fuente vmcompile
	1 >? ( 'terror ! markerr 2 'ustate ! 0 'solved ! 0 ; ) 2drop
	vmcpu drop 0 'terror !
	codetokens 'utok !
	clearmark
	1 ;
