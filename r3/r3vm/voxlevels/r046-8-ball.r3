| 8 Ball
| A black sphere with a white spot.
| grid 15 15 15
: x dup * y dup * + z dup * + 64 >=? ( drop 0 ; ) drop
	y 7 <? ( drop black ; ) drop
	z abs 1 =? ( drop x abs 3 <? ( drop black ; ) drop 0 ) drop
	x abs 1 and 0? ( drop z abs 2 <? ( drop black ; ) drop 0 ) drop
	white ;
