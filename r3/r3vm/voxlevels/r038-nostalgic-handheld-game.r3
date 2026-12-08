| Nostalgic Handheld Game
| A handheld console: a green screen, a cut corner, a d-pad and two red buttons.
| grid 9 10 4
: z 0 1 in? ( drop x abs 3 <? ( drop y 1 5 in? ( drop z 0? ( drop green ; ) drop 0 ; ) drop 0 ) drop 0 ) drop
	z 1 =? ( drop x abs 3 =? ( drop y 1 5 in? ( drop grey ; ) drop 0 ) drop 0 ) drop
	z abs 2 <? ( drop x abs 5 <? ( drop x y - 9 <? ( drop white ; ) drop 0 ; ) drop 0 ) drop
	z 2 =? ( drop x 1 - y 3 + or 0? ( drop red ; ) drop x 3 - y 2 + or 0? ( drop red ; ) drop
		x 2 + abs y 2 + abs + 2 <? ( drop black ; ) drop 0 ; ) drop 0 ;
