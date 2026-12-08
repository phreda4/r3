| 3x3 Grid
| A white frame: lines at |x| = 2 and |y| = 2, three layers deep.
| grid 7 7 3
: z abs 2 >=? ( drop 0 ; ) drop
	x abs 2 =? ( drop white ; ) drop
	y abs 2 =? ( drop white ; ) drop 0 ;
