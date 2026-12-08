| Tennis Racquet
| A flat racquet: red frame, white strings and a black handle.
| grid 7 10 1
: y 2 - abs 3 =? ( drop x abs 4 <? ( drop red ; ) drop 0 ) drop
	x abs 3 =? ( drop y 2 - abs 4 <? ( drop red ; ) drop 0 ) drop
	x abs 1 =? ( drop y 2 - abs 3 <? ( drop white ; ) drop 0 ) drop
	y 2 - abs 1 =? ( drop x abs 3 <? ( drop white ; ) drop 0 ) drop
	x 0? ( drop y -1 <? ( drop y -3 <? ( drop black ; ) drop red ; ) drop 0 ) drop 0 ;
