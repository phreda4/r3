| Doggo
| A dog seen from the side: head, ears, tail, body and legs.
| grid 3 7 7
: y 1 =? ( drop x abs z 3 - abs + 2 <? ( drop orange ; ) drop 0 ) drop
	y 2 =? ( drop x z 2 - or 0? ( drop orange ; ) drop 0 ) drop
	x 0? ( drop y 3 <? ( drop z 3 + abs y 2 - abs + 2 <? ( drop orange ; ) drop 0 ) drop 0 ) drop
	z -3 =? ( drop x abs 1 =? ( drop y -1 <? ( drop y 1 and 0? ( drop brown ; ) drop orange ; ) drop 0 ) drop 0 ) drop
	x z 1 - or 0? ( drop y 1 - abs 2 <? ( drop brown ; ) drop 0 ) drop
	x abs 1 =? ( drop z 0 >? ( drop z 3 <? ( drop
		y z + 2 - abs 3 <? ( drop brown ; ) drop
		y -3 =? ( drop z 2 =? ( drop orange ; ) drop 0 ; ) drop 0 ; ) drop 0 ) drop 0 ) drop
	z 3 =? ( drop 0 ; ) drop
	x abs 2 <? ( drop y -1 0 in? ( drop brown ; ) drop 0 ; ) drop 0 ;
