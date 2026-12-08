| Orange Creamsicle
| An ice cream on a stick: orange coating, white inside, a peach stick.
| grid 5 11 3
: x z or 0? ( drop y -5 -1 in? ( drop peach ; ) drop 0 ) drop
	z 0? ( drop x abs 2 <? ( drop y -1 3 in? ( drop white ; ) drop 0 ) drop 0 ) drop
	y -2 4 in? ( drop
		x abs 2 =? ( drop z abs 2 <? ( drop orange ; ) drop 0 ) drop
		z abs 1 =? ( drop x abs 3 <? ( drop orange ; ) drop 0 ) drop 0 ) drop
	y -2 =? ( drop z 0? ( drop x abs 3 <? ( drop orange ; ) drop 0 ) drop 0 ) drop
	y 4 =? ( drop z 0? ( drop x abs 3 <? ( drop orange ; ) drop 0 ) drop 0 ) drop 0 ;
