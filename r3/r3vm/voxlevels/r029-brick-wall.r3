| Brick Wall
| A red wall with black lines, standing on a two-color floor.
| grid 15 15 15
: y -7 =? ( drop x 10 + 3 / z 10 + 3 / + 1 and 0? ( drop grey ; ) drop darkblue ; ) drop
	z abs 2 >=? ( drop 0 ; ) drop
	y 5 >=? ( drop 0 ; ) drop
	y 1 + abs 2 =? ( drop black ; ) drop
	x abs 4 =? ( drop y 1 + abs 3 <? ( drop black ; ) drop 0 ) drop
	x 0? ( drop y 1 + abs 2 >? ( drop black ; ) drop 0 ) drop
	red ;
