| Bowling
| A yellow lane, a triangle of pins and a black ball.
| grid 7 9 9
: y -4 =? ( drop x abs 4 <? ( drop yellow ; ) drop 0 ) drop
	z 0 <? ( drop
		y 1 >=? ( drop 0 ; ) drop
		x z xor 1 and 0? ( drop 0 ; ) drop
		x abs z abs >=? ( drop 0 ; ) drop
		y -1 =? ( drop red ; ) drop white ; ) drop
	y -1 <? ( drop x 1 2 in? ( drop z 2 3 in? ( drop black ; ) drop 0 ) drop 0 ) drop 0 ;
