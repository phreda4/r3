| Roll A D6
| A white die with black pips.
| grid 5 5 5
: z abs 2 =? ( drop
		z 0 <? ( drop x abs 1 =? ( drop y abs 2 <>? ( drop black ; ) drop 0 ) drop white ; ) drop
		x y or 0? ( drop black ; ) drop white ; ) drop
	y abs 2 =? ( drop
		y 0 >=? ( drop z abs 1 =? ( drop x z sign + 0? ( drop black ; ) drop 0 ) drop white ; ) drop
		x abs 1 =? ( drop z abs 1 =? ( drop black ; ) drop 0 ) drop
		x z or 0? ( drop black ; ) drop white ; ) drop
	x abs 2 =? ( drop
		x 0 >=? ( drop z abs 1 =? ( drop y abs 1 =? ( drop black ; ) drop 0 ) drop white ; ) drop
		y z - 0? ( drop black ; ) drop white ; ) drop
	white ;
