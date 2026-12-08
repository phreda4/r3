| Fancy Hourglass
| Two cones with dark caps: yellow on top, light blue at the bottom.
| grid 13 13 13
: x abs z abs + y abs 1 + >=? ( drop 0 ; ) drop
	y abs 6 =? ( drop darkbrown ; ) drop
	y 0 <? ( drop lightblue ; ) drop yellow ;
