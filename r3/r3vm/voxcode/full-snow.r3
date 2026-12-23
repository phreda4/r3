| Pine under the snow. from 0 to 31 loops
:flake | -- 0 where there is a snow flake
	x 17 * z 31 * + x z * + 31 and
	0? ( drop y tic + x 5 * + z 3 * + 15 and ; ) ;
:rad | -- radius of the pine at this height
	12 y - 5 mod  12 y - 4 /  + 1 + ;
:pine | -- <=0 inside
	y -9 <? ( drop 1 ; ) drop
	y 12 >? ( drop 1 ; ) drop
	x dup * z dup * + rad dup * - ;

: y -12 <? ( drop 235 240 250 rgb ; ) drop
	pine 0 <=? ( drop
		12 y - 5 mod 1 <=? ( drop 225 235 245 rgb ; ) drop
		20  x y + z + 3 and 14 * 90 +  60  rgb ; ) drop
	x abs z abs max 1 <=? ( y -9 <? ( 2drop 90 55 30 rgb ; ) drop ) drop
	flake 0? ( drop 255 255 255 rgb 0 0 1 mat ; ) drop
	1 ;
