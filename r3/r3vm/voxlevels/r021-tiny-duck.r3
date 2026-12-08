| Tiny Duck
| A tiny duck: yellow head, green neck, a body and orange feet.
| grid 3 6 5
: x y 2 - or z 2 - or 0? ( drop yellow ; ) drop
	x z 1 - or 0? ( drop y 0 3 in? ( drop green ; ) drop 0 ) drop
	y 0? ( drop x abs 2 <? ( drop z -2 1 in? ( drop brown ; ) drop 0 ) drop 0 ) drop
	x 0? ( drop z -2 1 in? ( drop y 1 =? ( drop brown ; ) -1 =? ( drop grey ; ) drop 0 ; ) drop 0 ; ) drop
	x abs 1 =? ( drop y -2 -1 in? ( drop z -1 =? ( drop orange ; ) drop 0 ) drop 0 ) drop 0 ;
