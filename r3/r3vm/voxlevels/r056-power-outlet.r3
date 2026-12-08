| Power Outlet
| A wall outlet: a gray plate, a green frame and white slots.
| grid 11 13 13
: z -4 <? ( drop grey ; ) drop
	z 0 <? ( drop
		x abs 3 >? ( drop grey ; ) drop
		y abs 4 >? ( drop grey ; ) drop
		z -4 =? ( drop green ; ) drop
		y abs 4 =? ( drop green ; ) drop
		x abs 3 =? ( drop green ; ) drop 0 ; ) drop
	z 0 >? ( drop 0 ; ) drop
	x abs 4 >=? ( drop 0 ; ) drop
	y abs 6 >=? ( drop 0 ; ) drop
	x 0? ( drop y 1 + abs 2 =? ( drop 0 ; ) drop 1 ; ) drop
	x abs 1 =? ( drop y abs 2 =? ( drop 0 ; ) drop y 1 - abs 2 =? ( drop 0 ; ) drop 1 ; ) drop
	white ;
