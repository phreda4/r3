| Taco
| A taco: a yellow shell with meat, cheese, lettuce and tomatoes.
| grid 17 7 5
: z abs 2 <? ( drop
		y -3 =? ( drop yellow ; ) 0 =? ( drop orange ; )
		1 =? ( drop x z + 1 and lightgreen + ; )
		2 =? ( drop x z 2 * + 0? ( drop red ; ) drop x z 4 * - 0? ( drop red ; ) drop 0 ; )
		-2 -1 in? ( drop darkbrown ; ) drop 0 ; ) drop
	z abs 2 =? ( drop y -3 2 in? ( drop x y + 6 <? ( drop y x - 6 <? ( drop yellow ; ) drop 0 ) drop 0 ) drop 0 ) drop 0 ;
