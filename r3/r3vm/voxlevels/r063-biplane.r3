| Biplane
| A red biplane: two wings, a tail, a propeller and black struts.
| grid 15 9 13
: x 7 =? ( drop
		y 0? ( drop z abs 3 <? ( drop black ; ) drop 0 ) drop
		z 0? ( drop y abs 3 <? ( drop black ; ) drop 0 ) drop 0 ; ) drop
	z 0? ( drop
		x 0 1 in? ( drop y abs 2 <? ( drop 0 ; ) drop 0 ) drop
		y 0 >? ( drop x -1 =? ( drop y 1 =? ( drop darkblue ; ) 2 =? ( drop yellow ; ) drop 0 ; ) drop 0 ) drop 0 ) drop
	y abs 2 <? ( drop z abs 2 <? ( drop red ; ) drop 0 ) drop
	x 4 =? ( drop y 0 <? ( drop y abs 4 <? ( drop z abs y abs - 0? ( drop red ; ) drop 0 ) drop 0 ) drop 0 ) drop
	y 1 - abs 3 =? ( drop x 2 - abs 2 <? ( drop red ; ) drop 0 ) drop
	x -4 <? ( drop z abs y abs + x abs 2 - <? ( drop y 0? ( drop red ; ) drop z 0? ( drop y 0 >? ( drop red ; ) drop 0 ) drop 0 ) drop 0 ) drop
	x 2 =? ( drop z abs 5 =? ( drop y 1 - abs 3 <? ( drop black ; ) drop 0 ) drop 0 ) drop
	z 0? ( drop x -6 =? ( drop y -2 =? ( drop black ; ) drop 0 ) drop 0 ) drop
	x 4 =? ( drop y -4 =? ( drop z abs 3 =? ( drop black ; ) drop 0 ) drop 0 ) drop
	x 2 =? ( drop y 2 =? ( drop z abs 2 <? ( drop grey ; ) drop 0 ) drop 0 ) drop 0 ;
