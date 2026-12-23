| Tree in the wind, with falling leaves. from 0 to 31 loops
#u
:ball | cx cy cz -- squared distance (the crown moves with u)
	z - dup * swap y - dup * + swap u - dup * + ;
:noise | -- 0..15
	x 7 * y 13 * + z 11 * + x z * + 15 and ;
:leaf | -- color
	30  noise 7 * 110 +  35  rgb ;
:crown | -- <0 inside
	y -4 <? ( drop 1 ; ) drop
	x abs z abs max 13 >? ( drop 1 ; ) drop
	0 7 0 ball 40 -
	-6 3 2 ball 20 - min
	6 4 -2 ball 22 - min
	1 3 -6 ball 16 - min
	-1 4 6 ball 16 - min
	noise + ;
:trunk | -- <=0 inside
	y 4 >? ( drop 1 ; ) drop
	x dup * z dup * +  y -10 <? ( drop 10 - ; ) drop  4 - ;

: tic 8 * 2 sin  y 14 + 0 max *  20 /  x swap - 'u !
	y -12 <? ( drop 60  noise 5 * 100 +  40  rgb ; ) drop
	x 10 + abs z 5 - abs + y 3 - tic 31 and 2 / + abs +
	2 <? ( drop 230 140 30 rgb ; ) drop
	x 9 - abs z 6 + abs + y 3 - tic 16 + 31 and 2 / + abs +
	2 <? ( drop 210 180 30 rgb ; ) drop
	crown 0 <? ( drop leaf ; ) drop
	trunk 0 <=? ( drop 110  noise 2 * 60 +  30  rgb 6 0 0 mat ; ) drop
	1 ;
