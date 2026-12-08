| Stairwell
| A red floor at z = 0 and gray stairs going up on both sides.
| grid 7 7 7
: z 0? ( drop red ; ) drop
	x z sign * y =? ( drop grey ; ) drop 0 ;
