| Mini Truck
| A small truck: a white cab, a green bed, black wheels and colored lights.
| grid 7 7 7
: x abs 3 =? ( drop 0 ; ) drop
	y -1 =? ( drop x abs 2 =? ( drop z abs 3 =? ( drop z sign 8 + ; ) drop 0 ) drop 0 ) drop
	y -3 =? ( drop x abs 2 =? ( drop z abs 2 =? ( drop black ; ) drop 0 ) drop 0 ; ) drop
	z 0 >? ( drop z 1 >? ( drop y 1 =? ( drop grey ; ) 2 =? ( drop grey ; ) drop 0 ) drop white ; ) drop
	green ;
