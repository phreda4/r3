| Importance Of End
| White planes through the center and four colored corners.
| grid 7 7 7
: x 0? ( drop white ; ) drop y 0? ( drop white ; ) drop z 0? ( drop white ; ) drop
	x abs y abs min z abs min 2 <? ( drop 0 ; ) drop
	x sign y sign 2 * + z sign 4 * +
	7 =? ( drop lightgreen ; ) 1 =? ( drop yellow ; )
	-3 =? ( drop red ; ) -5 =? ( drop blue ; ) drop 0 ;
