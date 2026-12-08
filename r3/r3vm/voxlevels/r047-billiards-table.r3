| Billiards Table
| A green table with dark wood rails, six pockets and four legs.
| grid 11 8 15
: y 0 1 in? ( drop darkbrown ; ) drop
	y 2 =? ( drop
		x abs 5 =? ( drop darkbrown ; ) drop
		z abs 7 =? ( drop darkbrown ; ) drop
		x abs 4 =? ( drop darkbrown ; ) drop
		z abs 6 =? ( drop darkbrown ; ) drop
		z 5 mod 0? ( drop x abs 3 =? ( drop 0 ; ) drop 0 ) drop
		x abs 4 <? ( drop z abs 6 <? ( drop green ; ) drop 0 ) drop 0 ; ) drop
	y 3 =? ( drop
		x abs 5 =? ( drop darkbrown ; ) drop
		z abs 7 =? ( drop darkbrown ; ) drop
		x abs 4 =? ( drop green ; ) drop
		z abs 6 =? ( drop green ; ) drop 0 ; ) drop
	y 0 <? ( drop x abs 2 3 in? ( drop z abs 4 5 in? ( drop black ; ) drop 0 ) drop 0 ) drop 0 ;
