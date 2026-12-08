| Toy Tank
| A green tank on black tracks, with a turret and a cannon.
| grid 15 11 13
: z abs 2 <? ( drop x 3 - abs 5 <? ( drop y 4 - abs 2 <? ( drop green ; ) drop 0 ) drop 0 ) drop
	x y abs + 6 >=? ( drop 0 ; ) drop
	y abs 4 >=? ( drop 0 ; ) drop
	0 x - y abs + 6 >=? ( drop 0 ; ) drop
	z abs 4 >? ( drop black ; ) drop
	y -2 >? ( drop green ; ) drop 0 ;
