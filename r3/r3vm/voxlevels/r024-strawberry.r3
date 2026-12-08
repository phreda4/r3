| Strawberry
| A red strawberry with a peach core, seeds and green leaves.
| grid 5 5 5
: x abs y abs max z abs max 2 <? ( drop peach ; ) drop
	z abs 2 - x abs 1 - or x y - or 0? ( drop peach ; ) drop
	y z or 0? ( drop peach ; ) drop
	y -2 =? ( drop z 1 + x or 0? ( drop peach ; ) drop z 1 - x 1 - or 0? ( drop peach ; ) drop 0 ) drop
	y 2 =? ( drop x abs z abs + 3 <? ( drop green ; ) drop 0 ) drop
	red ;
