| Water waves: two drops making rings. from 0 to 31 loops
| column runs once per x z: the height of the water is computed there
#h
:column
	x 7 + dup * z 5 + dup * + sqrt 28 * tic 16 * - 3 sin
	x 8 - dup * z 9 - dup * + sqrt 36 * tic 8 * - 2 sin +
	'h ! ;

: y h >? ( drop 1 ; ) drop
	y -10 <? ( drop 190 165 110 rgb ; ) drop
	y 2 >=? ( drop 225 245 255 rgb 1 1 0 mat ; ) drop
	10  y 16 * 140 +  y 8 * 220 +  rgb 1 3 0 mat ;
