| Tic Tac Toe
| The board lines, a red X in the middle and two small green circles.
| grid 9 9 1
: x abs 2 =? ( drop white ; ) drop
	y abs 2 =? ( drop white ; ) drop
	x abs y abs - 0? ( drop x abs 2 <? ( drop red ; ) drop 0 ; ) drop
	x 4 - dup * y 4 - dup * + 1 <=? ( drop green ; ) drop
	x 4 - dup * y 4 + dup * + 1 <=? ( drop green ; ) drop 0 ;
