| Guitar
| An acoustic guitar seen from the front: body, neck, strings and a sound hole.
| grid 7 21 7
:ys y 5 + ;
:zs z 2 + ;
:fin | rim -- color		; a voxel of the body: rim = 1 when it is on the border
	zs 0? ( drop
		1? ( drop brown ; ) drop
		x 0? ( drop ys -3 =? ( drop brown ; ) drop 0 ) drop
		x abs 2 =? ( drop ys 2 =? ( drop brown ; ) drop 0 ) drop 0 ; ) drop
	zs 0 <? ( 2drop brown ; ) drop
	drop x abs ys abs + 1 >? ( drop orange ; ) drop 0 ;
:bodyc
	zs abs 2 >=? ( drop 0 ; ) drop
	ys 2 <? ( drop
		x dup * 289 * ys dup * 196 * +
		dup 2832 >? ( 2drop 0 ; ) drop
		1870 >=? ( drop 1 fin ; ) drop 0 fin ; )
	drop
	x dup * 576 * ys dup * 196 * +
	dup 5644 >? ( 2drop 0 ; ) drop
	3726 >=? ( drop 1 fin ; ) drop 0 fin ;
: x 0? ( drop
		z 0? ( drop y abs 8 <? ( drop black ; ) drop 0 ) drop
		z -1 =? ( drop y 5 - abs 5 <? ( drop brown ; ) drop 0 ) drop
		z -2 =? ( drop y 1 - abs 2 <? ( drop brown ; ) drop 0 ) drop
		bodyc ; ) drop
	y 4 >? ( drop y 1 and 0? ( drop x abs 2 <? ( drop z -1 =? ( drop brown ; ) drop 0 ) drop 0 ) drop 0 ) drop
	bodyc ;
