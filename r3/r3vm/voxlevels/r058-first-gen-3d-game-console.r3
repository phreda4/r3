| First Gen 3D Game Console
| A game console: gray case with cut corners, a green board, buttons and a gamepad.
| grid 13 5 13
: x abs 4 <? ( drop z abs 6 =? ( drop 0 ; ) drop 0 ) drop
	z abs 4 <? ( drop x abs 6 =? ( drop 0 ; ) drop 0 ) drop
	y -1 =? ( drop
		z -5 =? ( drop x 1 2 in? ( drop black ; ) -1 =? ( drop yellow ; ) -2 =? ( drop red ; ) -3 =? ( drop white ; ) drop grey ; ) drop
		x abs 5 <? ( drop z abs 5 <? ( drop green ; ) drop 0 ) drop 0 ) drop
	y 0? ( drop
		x abs 4 >? ( drop z 6 =? ( drop yellow ; ) drop grey ; ) drop
		z abs 4 >? ( drop z 6 =? ( drop yellow ; ) drop grey ; ) drop
		x abs 3 <? ( drop z -1 >? ( drop x abs z 2 + <? ( drop grey ; ) drop 0 ; ) drop 0 ) drop
		z -1 <? ( drop z -4 >? ( drop
			x abs 4 =? ( drop 0 ; ) drop
			x -1 =? ( drop 0 ; ) drop
			x 0 <? ( drop black ; ) drop
			x z + 1 and 7 + ; ) drop 0 ) drop 0 ; ) drop
	y 1 =? ( drop x abs 5 <? ( drop z abs 5 <? ( drop 0 ; ) drop 0 ) drop
		z 5 =? ( drop x abs 3 <? ( drop 0 ; ) drop 0 ) drop 0 ) drop
	grey ;
