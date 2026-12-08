| Building
| A tower with dark blue and yellow floors and a small roof.
| grid 5 9 5
: y 1 + abs 4 <? ( drop
		y 1 and 0? ( drop darkblue ; ) drop
		x abs z abs - 0? ( drop darkblue ; ) drop yellow ; ) drop
	y 3 =? ( drop x abs 2 <? ( drop z abs 2 <? ( drop darkblue ; ) drop 0 ) drop 0 ) drop
	y 4 =? ( drop x z or 0? ( drop darkblue ; ) drop 0 ) drop 0 ;
