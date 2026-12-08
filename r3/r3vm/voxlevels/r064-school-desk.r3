| School Desk
| A desk with a chair, a green board, a pencil case and books.
| grid 15 11 15
: y -1 =? ( drop brown ; ) drop
	y 0 <? ( drop y 2 + 5 mod 0? ( drop z abs 7 <? ( drop brown ; ) drop 0 ) drop 0 ) drop
	y -1 <? ( drop x abs 7 =? ( drop z abs 7 <? ( drop brown ; ) drop 0 ) drop 0 ) drop
	y -3 <? ( drop y 1 and 0? ( drop x 1 + abs 4 <? ( drop z 1 - abs 5 <? ( drop green ; ) drop 0 ) drop 0 ) drop 0 ) drop
	x -5 =? ( drop y 5 + abs 2 <? ( drop z 1 - abs 5 <? ( drop green ; ) drop 0 ) drop 0 ) drop
	y -5 =? ( drop x 2 + abs 4 <? ( drop z 1 - abs 5 <? ( drop white ; ) drop 0 ) drop 0 ) drop
	y 0? ( drop x 3 =? ( drop
		z abs 5 =? ( drop z 0 <? ( drop red ; ) drop black ; ) drop
		z abs 4 =? ( drop z 0 <? ( drop grey ; ) drop yellow ; ) drop
		z abs 4 <? ( drop orange ; ) drop 0 ; ) drop 0 ) drop
	y 0 1 in? ( drop z abs 5 <? ( drop x 3 + abs 4 <? ( drop
		x -6 =? ( drop z 1 and 0? ( drop black ; ) drop 0 ; ) drop
		z 1 + 3 mod 0? ( drop lightblue ; ) drop white ; ) drop 0 ) drop 0 ) drop
	x 5 6 in? ( drop y 0 1 in? ( drop z -3 >? ( drop z 2 <? ( drop z y + -1 1 in? ( drop pink ; ) drop 0 ) drop 0 ) drop 0 ) drop 0 ) drop 0 ;
