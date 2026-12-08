| Puzzle Cube
| A cube with a different color on each face, and black lines.
| grid 5 5 5
:colorize | color -- color
	x abs y abs min 2 =? ( 2drop black ; ) drop
	x abs z abs min 2 =? ( 2drop black ; ) drop
	y abs z abs min 2 =? ( 2drop black ; ) drop ;
: z 2 =? ( drop orange colorize ; ) -2 =? ( drop red colorize ; ) drop
	x 2 =? ( drop green colorize ; ) -2 =? ( drop lightblue colorize ; ) drop
	y 2 =? ( drop white colorize ; ) -2 =? ( drop yellow colorize ; ) drop 0 ;
