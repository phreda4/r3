| Camp fire: flames with glow over two logs. from 0 to 31 loops
:flick | -- wobble of the flame
	y 30 * x 20 * + tic 32 * - 2 sin
	y 20 * z 40 * + tic 24 * - 2 sin + ;
:flame | -- <0 inside
	y -10 <? ( drop 1 ; ) drop
	x dup * z dup * + sqrt flick + 3 *  10 y - - ;
:logs | -- <0 inside
	y -10 >? ( drop 1 ; ) drop
	x abs z abs max 9 >? ( drop 1 ; ) drop
	x abs z abs min 2 - ;

: y -12 <? ( drop 45 35 30 rgb ; ) drop
	logs 0 <? ( drop 100 55 25 rgb 6 0 0 mat ; ) drop
	x dup * z dup * + 100 - abs
	24 <? ( y -11 <=? ( 2drop 130 130 140 rgb ; ) drop ) drop
	flame 0 <? ( drop
		255  90 y 12 * -  0  rgb 0 0 1 mat ; ) drop
	1 ;
