| voxfly.r3 - full camera (orbit, pan, look around, fly) and the box of a multi volume
| PHREDA 2026
^r3/r3vm/voxview.r3

##ftgt 0.0 0.0 0.0
##fyaw 0.125 ##fpit 0.09 ##fdist 8.0
##fcy ##fsy ##fcp ##fsp
##camFor 0 0 0
##camRig 0 0 0
##camVU 0 0 0
##fullview 0
##kf ##kr ##ku
::flybase
	fyaw sincos 'fcy ! 'fsy !
	fpit -0.24 max 0.24 min dup 'fpit ! sincos 'fcp ! 'fsp !
	'camFor >a fcy neg fcp *. a!+ fsp neg a!+ fsy neg fcp *. a!
	'camRig >a fsy a!+ 0 a!+ fcy neg a!
	'camVU >a fcy fsp *. neg a!+ fcp a!+ fsy fsp *. neg a! ;
::flycam
	flybase
	'camTo 'ftgt v3=
	'camTo 'camRig camsx fdist * 0.00104 *. neg v3+*	| leaves room for the panel
	'camEye 'camTo v3=
	'camEye 'camFor fdist neg v3+*
	'camEye 'camTo 'camUp rl_camera ;
::flyorbit
	sdlx dup xp - 0.0015 * 'fyaw +! 'xp !
	sdly dup yp - 0.0015 * 'fpit +! 'yp ! ;
::flypan
	sdlx dup xp - 0.001 * fdist *. neg 'ftgt 'camRig rot v3+* 'xp !
	sdly dup yp - 0.001 * fdist *. 'ftgt 'camVU rot v3+* 'yp ! ;
::flylook	| the eye stays, the target turns around it
	'ftgt 'camFor fdist neg v3+*
	sdlx dup xp - 0.001 * 'fyaw +! 'xp !
	sdly dup yp - 0.001 * 'fpit +! 'yp !
	flybase
	'ftgt 'camFor fdist v3+* ;
::flywheel
	SDLw 0? ( drop ; ) 0.1 * 1.0 swap - fdist *. 0.2 max 40.0 min 'fdist ! ;
::flykeys
	fullview 0? ( drop ; ) drop
	fdist 1.0 max 0.015 *.				| speed
	'ftgt 'camFor pick2 kf * v3+*
	'ftgt 'camRig pick2 kr * v3+*
	'ftgt 'camUp pick2 ku * v3+*
	drop ;
##dnx 0 ##dny 0 ##dnz 0	| sprites generated (0 = none)
##mnx 10 ##mny 2 ##mnz 10	| sprites wanted
::flyreset
	0.0 'ftgt ! 0.0 'ftgt 8 + ! 0.0 'ftgt 16 + !
	0.125 'fyaw ! 0.09 'fpit !
	dnx 0? ( drop mnx ) dnz 0? ( drop mnz ) max 0.8 * 'fdist ! ;
##cnx * 64	| screen x of the 8 corners
##cny * 64
##cnv * 64
##bedge ( 0 1  2 3  4 5  6 7  0 2  1 3  4 6  5 7  0 4  1 5  2 6  3 7 )
##ci2
::prj | i --			; corner i (bit0 x, bit1 y, bit2 z) to the screen
	'ci2 !
	ci2 1 and 2* 1 - dnx 0? ( drop mnx ) 0.16 * * 'camEye @ - 'pjx !
	ci2 2 and 1 - dny 0? ( drop mny ) 0.16 * * 'camEye 8 + @ - 'pjy !
	ci2 4 and 1 >> 1 - dnz 0? ( drop mnz ) 0.16 * * 'camEye 16 + @ - 'pjz !
	'camFor dotv 0.1 <? ( drop 0 ci2 3 << 'cnv + ! ; ) 'pjd !
	1 ci2 3 << 'cnv + !
	sh 2/ 16 << camFov /. 'ppu !
	sw 2/ 'camRig dotv pjd /. ppu *. 16 >> + ci2 3 << 'cnx + !
	sh 2/ 'camVU dotv pjd /. ppu *. 16 >> - ci2 3 << 'cny + ! ;
::edge | a b --
	3 << swap 3 << swap
	over 'cnv + @ over 'cnv + @ and 0? ( 3drop ; ) drop
	over 'cnx + @ pick2 'cny + @
	pick2 'cnx + @ pick3 'cny + @
	line 2drop ;
::multibox
	0 ( 8 <? dup prj 1 + ) drop
	0 ( 12 <?
		$60ffffff
		over 0? ( nip $ffff4040 swap ) 4 =? ( nip $ff40ff40 swap ) 8 =? ( nip $ff5090ff swap ) drop
		'fcolor !
		dup 2* 'bedge + c@+ swap c@ edge
		1 + ) drop
	$ffffffff 'fcolor ! ;
::boxclip | the box does not go over the panel
	fullview 1? ( drop multibox ; ) drop
	pw 0 sw pw - sh gclipPush multibox gclipPop ;
