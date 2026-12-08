| Basketball Ball
| A brown cube with black lines.
| grid 7 7 7
: y x * 0? ( drop black ; ) drop
	x abs 3 - y abs 3 - or 0? ( drop black ; ) drop
	z abs 3 - y abs 2 - or 0? ( drop black ; ) drop brown ;
