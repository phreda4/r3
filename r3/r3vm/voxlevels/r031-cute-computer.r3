| Cute Computer
| A small computer: a screen with a face, a pink case and a light blue keyboard.
| grid 7 9 7
: z -2 =? ( drop
		x abs 4 <? ( drop
			y -1 3 in? ( drop
				x abs 3 =? ( drop y 0 2 in? ( drop white ; ) drop 0 ) drop
				x -1 =? ( drop y 2 =? ( drop white ; ) drop 0 ) drop
				darkblue ; ) drop 0 ) drop 0 ) drop
	y -4 =? ( drop pink ; ) drop
	z -1 <? ( drop pink ; ) drop
	y -3 =? ( drop x abs 4 <? ( drop z 0 3 in? ( drop lightblue ; ) drop 0 ) drop 0 ) drop 0 ;
