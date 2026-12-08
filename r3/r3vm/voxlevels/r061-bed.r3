| Bed
| A bed: a dark base, orange posts and frame, white sheets and pillows.
| grid 9 9 9
: y -4 =? ( drop darkbrown ; ) drop
	z abs 4 =? ( drop 0 ; ) drop
	x abs 4 =? ( drop
		y -3 >? ( drop y x sign 1 + <? ( drop orange ; ) drop 0 ) drop
		y x sign 2 + <? ( drop z abs 2 >? ( drop orange ; ) drop 0 ) drop 0 ; ) drop
	y -2 =? ( drop x 1 and 6 + ; ) -1 =? ( drop x 1 and 6 + ; ) drop
	y 0? ( drop x 1 >? ( drop z 3 mod 1? ( drop white ; ) drop 0 ) drop 0 ) drop 0 ;
