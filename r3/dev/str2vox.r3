| str2vox - make voxel with a string descr
| PHREDA 2026
|
| point in 12-12-12 format
| erosion+grow+color

^r3/util/glgfx.r3
^r3/r3dv/ss3d.r3
^r3/r3dv/ssmulti.r3
^r3/lib/rand.r3
^r3/lib/color.r3

#eye 0 0 0
#to 0 0 0
#up 0 1.0 0
#giro 0.1 #alto 0.08
#mx #my	


#vsizex #vsizey #vsizez	| size
#vcolor1 #vcolor2 #vatr	| colors
#p0 #p1
#vm1 #vm2 #vm3 | modifications

:get32 | v -- x y z 
	dup 8 >> $1f and 
	over 16 >> $1f and 
	rot  24 >> $1f and 
	;

:get32p | v -- x y z 
	dup 8 >> $1f and 24 <<
	over 16 >> $1f and vsizey 1- swap - 0 max 12 << or
	swap 24 >> $1f and vsizez 1- swap - 0 max or	
	;

:get32c | v -- color-rgbM
	dup 5 >> $f8 and dup 5 >> or 24 << swap
	dup 13 >> $f8 and dup 5 >> or 16 << swap
	21 >> $f8 and dup 5 >> or 8 << or or ;
	
:execol
	vm3 0? ( drop vcolor1 vatr or ; )
	vcolor1 8 >> vcolor2 8 >>
	rot randmax 3 << dup 5 >> or | 0 .. ff
	colmix | c1 c2 a -- c
	8 << vatr or
	;

| ssm_fill   | color x0 z0 l0 x1 z1 l1 --  
| ssm_erase  | x0 z0 l0 x1 z1 l1 --        
| ssm_paint  | color x0 z0 l0 x1 z1 l1 --  
#vectype 'ssm_fill
		
:(12)1- | v r -- v
	over $7ff7ff7ff + | add $7ff to every channel (only 0 give me a 0 in 11 pos)
	11 >> and - ; | when 0 then erase the chanel
	
:exegrow
	execol swap
	rand $001001001 and (12)1-
	dup 24 >> $fff and  | x
	over $fff and		| y
	rot 12 >> $fff and	| z
	pick2 1+ pick2 1+ pick2 1+
	vectype ex
	;
		
:exevox | p --	 
	vm1 1? ( 32 randmax >? ( 2drop ; ) ) drop | erosion
	vm2 1? ( 32 randmax >? ( drop exegrow ; ) ) drop | grow
	execol swap
	dup 24 >> $fff and | x
	over $fff and | y
	rot 12 >> $fff and | z
	pick2 pick2 pick2
	vectype ex
	;

#vecbox 'exevox
:exevvv vecbox ex ;
	
| DDA try already work
| 12.9 for eje (x bit 42, z bit 21, capa bit 0)
:ln-fix | p -- P		; $xxxzzzlll -> centro del voxel
	dup $fff000000 and 27 <<
	over $fff000 and 18 << or
	swap $fff and 9 << or
	$4000020000100 + ;
	
:ln-vox | P -- p
	dup 27 >> $fff000000 and
	over 18 >> $fff000 and or
	swap 9 >> $fff and or ;

:axd | p0 p1 sh -- p0 p1 d
	2dup >> $fff and pick3 rot >> $fff and - ;
	
:voxline | p0 p1
	0 axd >r 12 axd >r					| p0 p1		R: dl dz
	24 >> over 24 >> -					| p0 dx		(x: ultimo uso de p1, sin mascara)
	r> r>								| p0 dx dz dl
	pick2 abs pick2 abs max over abs max 1 max	| p0 dx dz dl n
	swap 9 << over /					| p0 dx dz n I
	rot 9 << pick2 / 21 << +			| p0 dx n I
	rot 9 << pick2 / 42 << +			| p0 n I
	-rot 1+ >r ln-fix r>				| I P n+1
	( 1? 1-
		over ln-vox exevox
		swap pick2 + swap ) 3drop ;

| bittrick, order 12 bit x y z
:pminmax | p0 p1 -- min max	; por eje, campos 0..2047
	2dup swap $800800800 or swap - $800800800 and	| p0 p1 d	(bit 11 if p0>=p1)
	dup 11 >> -										| p0 p1 m	($7ff when p0>=p1)
	pick2 pick2 xor and								| p0 p1 t
	rot over xor -rot xor ;
	
#cntv
:every 
	cntv 24 >> $fff and ( 1? 1-
		over exevvv
		swap $1000000 + swap
		) 2drop	;
	
:everz | p0 cz p0' -- p0 cz
	cntv 12 >> $fff and ( 1? 1-
		over every
		swap $1000 + swap
		) 2drop	;

:voxbox | p0 p1 --
	pminmax | now p0 have mins and p1 have maxs
	over - $001001001 + 'cntv !
	cntv $fff and ( 1? 1- | traverse z
		over everz
		swap 1+ swap
		) 2drop ;
		
| calc center and rad
#esum
		
:distc | p sh -- q
	swap over >> $fff and 2*
	esum pick2 >> $fff and -
	16 << swap cntv swap >> $fff and / dup *.
	;
	
:elipse | p --
	dup 24 distc over 12 distc + over 0 distc +
	1.0 >? ( 2drop ; ) drop
	exevox ;

| ssm_fill   | color x0 z0 l0 x1 z1 l1 --  
| ssm_erase  | x0 z0 l0 x1 z1 l1 --        
| ssm_paint  | color x0 z0 l0 x1 z1 l1 --  
:ssm_erasef ssm_erase drop ;
	
#listype 'ssm_fill 'ssm_erasef 'ssm_paint 'ssm_fill 

| mala distribucion
|vvvvvvvvvvvvvvvvvvvvvvvvvvv
| @ ABC DEFG | fill
| H IJK LMNO | erase 
| P QRS TUVW | paint
|^^^^^^^^^^^^^^^^^^^^^^^^^^
:sett | v -- v
	dup 3 >> $3 and 3 << 'listype + @ 'vectype ! ;
	
:i0 | color1 | @
	get32c 'vcolor1 ! ;
	
:i1 | color2 | A
	get32c 'vcolor2 ! ;
	
:i2 | atrib | B
	get32 $3 and swap $7 and 2 << or swap $7 and 5 << or 'vatr ! ;
	
:i3 | modif	| C
	get32 'vm3 ! 'vm2 ! 'vm1 ! ;
	
:i4 | point | d
	$20 nand? ( get32p 'p0 ! ; ) | D=put d=oly store p0
	get32p dup exevox 
	'p0 ! ;
	
:i5 | line | e
	get32p 
	p0 over voxline
	'p0 ! ;
	
:i6 | box  | f
	'exevox 'vecbox !
	get32p p0 voxbox ;
	
:i7	| sphere | g
	'elipse 'vecbox !
	get32p p0 2dup + 'esum !
	voxbox ;
	
#listj i0 i1 i2 i3 i4 i5 i6 i7

:check0 | v -- v fnand ; | check for any byte 0 in dword
	dup $01010101 - over nand $80808080 ;

:strbuild | str --
	dup ssm_edit 
	dup ssm_clear
	>r
	$ffffff00 'vcolor1 !
	$00000000 'vcolor2 !	
	0 'vm3 ! 0 'vm2 ! 0 'vm1 ! 
	0 'vatr ! 
	d@+ 
	|dup $ff and $76 <>? ( 3drop "no size" .println ; ) drop
	get32 1+ 'vsizez ! 1+ 'vsizey ! 1+ 'vsizex ! 
	vsizex vsizey vsizez r> ssm_size!  | sx layers rows n --
	( d@+ check0 nand? drop 
		sett
		dup $7 and 3 << 'listj + @ ex
		) 3drop	;
	
|      PLBS - point line box sphere	
| @ABC DEFG  | fill
| HIJK LMNO  | erase
| PQRS TUVW  | paint

| M=4D 1101
:testconvert

	"v___@_@_d@@@c@B_dAAAdBBB@@@_dCCCfGHI@_@@c@O_d@__e_@@@_O_cO@_D@OOg___"
	0 strbuild

	"v___@@@_dbbbGyyy@@R@dbbbWrrr"
	1 strbuild

	"v___@_@_d@@@c@B_dAAAdBBB@@@_dCCCfGHI@__FcO@_D@OOg___b@@_@_@@c@@_d@__e_@@"
	2 strbuild

	"v___C@@AB@\@@WY]AWY]d@@@F_A_@TV[ATV[d@A@N@A_d@A@N_A@dPA@NPA_d@APN_APC@@E@SLJASLJdABFF^Q^C@@A@]WUA]WUd@REF_S_@KMSAKMSd@TEF_V_dBVGF]V]@FDGAFDGdBVGJ]V]C@@G@KMSAKMSdBUGF]U]C@@A@]WUA]WUdDIEFIOE@OV]AOV]dEJEFHNE@]WUA]WUdELEFHLEdMIEFROE@OV]AOV]dNJEFQNE@]WUA]WUdNLEFQLEdVIEF[OE@OV]AOV]dWJEFZNE@]WUA]WUdWLEFZLEdKBEFTHE@KMSAKMSdLBEFSGE@FDGAFDGdOBENPGE@MNSAMNSdWVVF[YZ@FDGAFDGdWZVF[ZZ"
	3 strbuild
	
	"v___C@@AB@\@@WY]AWY]d@@@F_A_@TV[ATV[d@A@N@A_d@A@N_A@dPA@NPA_d@APN_AP@KMSAKMSdLBNFNGQdQBNFSGQ@^^_A^^_dKHMFTPR@^UOA^UOdIINFJOPdUINFVOPdJPKGU[UCBDH@UKFAUKFdIVLGV^WC@@A@FDGAFDGdMUKFMVKdRUKFRVK"
	4 strbuild

	
	'ss3dupcols 'ss3duppal 'ss3dupspr ssm_sync 
	;
	
:init
	16 
	dup $ffff ssm_ini
	( 1? 1- 1 1 1 ssm_add drop ) drop
	ssm_image
|-----	
	32 ss3dmem
	ss3dreset
	
	0 >a
	-2.0 ( 2.0 <=? 
		-2.0 ( 2.0 <=? 
				over 0 pick2 0 0 0 1.0 packq 4.0 a> $ffffff00 a> ss3dset 
				1 a+
			2.0 + ) drop
		2.0 + ) drop

	|0 0 0 0 0 0 1.0 packq 4.0 0 $ffffff00 0 ss3dset 
	;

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
