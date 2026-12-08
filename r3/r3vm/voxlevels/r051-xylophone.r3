| Xylophone
| A xylophone: colored bars on a black frame, and two mallets.
| grid 13 17 9
: y 6 =? ( drop x abs 2 =? ( drop z 2 + abs 2 <? ( drop yellow ; ) drop z 0? ( drop black ; ) drop 0 ; ) drop 0 ) drop
	y 3 =? ( drop
		x abs 7 >=? ( drop 0 ; ) drop
		x 1 and 1? ( drop 0 ; ) drop
		z abs 9 * x 2 * 32 + >=? ( drop 0 ; ) drop
		z abs 1 =? ( drop grey ; ) drop orange ; ) drop
	y 1 - abs 2 <? ( drop z abs 2 <? ( drop x abs 7 <? ( drop black ; ) drop 0 ) drop 0 ) drop
	z 0? ( drop x abs 6 =? ( drop y 0 <? ( drop black ; ) drop 0 ) drop 0 ) drop
	y -8 =? ( drop x abs 6 =? ( drop z abs 4 <? ( drop black ; ) drop 0 ) drop 0 ) drop 0 ;
