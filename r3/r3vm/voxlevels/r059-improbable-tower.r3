| Improbable Tower
| A tower of crossed brown beams on a gray floor.
| grid 7 9 7
: y -4 =? ( drop grey ; ) drop
	z abs 2 =? ( drop y 1 + z sign + 3 and 1 =? ( drop x abs 4 <? ( drop brown ; ) drop 0 ) drop 0 ) drop
	x abs 2 =? ( drop y x sign + 3 and 1 =? ( drop z abs 4 <? ( drop brown ; ) drop 0 ) drop 0 ) drop 0 ;
