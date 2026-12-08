| Variable Outcomes
| Two diagonals that change color behind z = 0, and a black plane at z = 0.
| grid 7 7 7
: z 0? ( drop black ; ) drop
	x y + 0? ( drop z 0 <? ( drop yellow 1 + ; ) drop yellow ; ) drop
	x y - 0? ( drop z 0 <? ( drop pink 1 + ; ) drop pink ; ) drop 0 ;
