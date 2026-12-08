| Tiled Room
| A checkered floor and two walls: one with a window.
| grid 13 13 13
: y -6 =? ( drop x z + 1 and 2 * 12 + ; ) drop
	z 6 =? ( drop
		x abs 1 2 in? ( drop y abs 1 2 in? ( drop 0 ; ) drop 0 ) drop
		x abs 4 <? ( drop y abs 4 <? ( drop brown ; ) drop 0 ) drop white ; ) drop
	x -6 =? ( drop white ; ) drop 0 ;
