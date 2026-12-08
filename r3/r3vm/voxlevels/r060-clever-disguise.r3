| Clever Disguise
| A face behind a disguise: glasses, a yellow nose and a black mustache.
| grid 7 11 7
: y -2 >? ( drop z 0 >? ( drop x abs y 1 + abs + z 1 - abs + 3 <? ( drop yellow ; ) drop 0 ) drop 0 ) drop
	z 1 =? ( drop
		y -1 <? ( drop x abs y 2 + abs + 4 <? ( drop black ; ) drop 0 ) drop
		y 0 >? ( drop x 0 <>? ( drop x abs 3 =? ( drop black ; ) drop x abs 1 =? ( drop black ; ) drop y 2 - abs 1 =? ( drop black ; ) drop 0 ) drop 0 ) drop
		y 2 =? ( drop x 0? ( drop black ; ) drop white ; ) drop 0 ; ) drop
	x abs 3 =? ( drop y 2 =? ( drop z 1 + abs 2 <? ( drop black ; ) drop 0 ) drop
		y 1 =? ( drop z -3 =? ( drop black ; ) drop 0 ) drop 0 ) drop 0 ;
