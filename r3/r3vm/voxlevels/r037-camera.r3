| Camera
| A gray camera with a red button, a lens and a viewfinder.
| grid 5 7 6
: y 3 =? ( drop
		z abs 2 <? ( drop x 1 - abs 2 <? ( drop grey ; ) drop 0 ) drop
		z 0? ( drop x -2 =? ( drop red ; ) drop 0 ) drop 0 ; ) drop
	z abs 2 <? ( drop grey ; ) drop
	z 2 <? ( drop 0 ; ) drop
	y 2 >=? ( drop 0 ; ) drop
	y 1 + abs 2 =? ( drop x abs 2 <? ( drop black ; ) drop 0 ; ) drop
	x abs 2 =? ( drop y abs 3 <? ( drop black ; ) drop 0 ; ) drop
	y 1 + abs 2 <? ( drop x abs 2 <? ( drop white ; ) drop 0 ; ) drop 0 ;
