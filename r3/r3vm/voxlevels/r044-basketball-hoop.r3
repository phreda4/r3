| Basketball Hoop
| A backboard with a red rim and a net that is made of a pattern.
| grid 5 9 7
: z -3 =? ( drop
		y -4 =? ( drop 0 ; ) drop
		y 1 - abs 2 =? ( drop x abs 3 <? ( drop white ; ) drop 0 ) drop
		x abs 2 =? ( drop y 1 - abs 3 <? ( drop white ; ) drop 0 ) drop grey ; ) drop
	y -2 =? ( drop
		z -2 =? ( drop x abs 2 <? ( drop red ; ) drop 0 ) drop
		x abs 3 <? ( drop z 1 - abs 2 =? ( drop red ; ) drop 0 ) drop
		z 1 - abs 3 <? ( drop x abs 2 =? ( drop red ; ) drop 0 ) drop 0 ; ) drop
	y -2 <? ( drop
		z 1 - abs 2 =? ( drop x abs 3 <? ( drop x y + abs 1 and ; ) drop 0 ) drop
		x abs 2 =? ( drop z 1 - abs 3 <? ( drop z y + abs 1 and 1 xor ; ) drop 0 ) drop 0 ; ) drop 0 ;
