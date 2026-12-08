| Penguin
| A penguin: white belly, dark outline, eyes and a yellow beak.
| grid 5 7 4
: x y or z 2 - or 0? ( drop yellow ; ) drop
	z 2 =? ( drop y -3 >? ( drop 0 ; ) drop 0 ) drop
	x 0? ( drop y -3 =? ( drop 0 ; ) drop 0 ) drop
	y 1 =? ( drop z 1 =? ( drop x abs 1 =? ( drop black ; ) drop 0 ) drop 0 ) drop
	x 2 + y 3 + min z 1 + min 0? ( drop darkbrown ; ) drop
	x 2 - y 3 - max z 2 - max 0? ( drop darkbrown ; ) drop
	white ;
