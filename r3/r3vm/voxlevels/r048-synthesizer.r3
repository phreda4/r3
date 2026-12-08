| Synthesizer
| A purple synthesizer with piano keys and black legs.
| grid 13 13 5
: z 2 >=? ( drop 0 ; ) -2 <? ( drop 0 ; ) drop
	y 3 4 in? ( drop
		y 3 =? ( drop purple ; ) drop
		x abs 6 =? ( drop purple ; ) drop
		z -2 =? ( drop purple ; ) drop
		z 1 <? ( drop x 0 <? ( drop x 1 and 0? ( drop black ; ) drop white ; ) drop x 1 and 0? ( drop white ; ) drop black ; ) drop
		white ; ) drop
	x abs 4 =? ( drop y 2 + abs 4 =? ( drop black ; ) drop 0 ) drop
	z -1 =? ( drop y 3 <? ( drop x abs y 2 + abs - 0? ( drop black ; ) drop 0 ) drop 0 ) drop 0 ;
