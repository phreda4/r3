| Multi: x z from -160 to 159, y from -32 to 31 (10 x 2 x 10 sprites). 1 = empty
: x 2 * tic 4 * + 12 sin  z 3 * 10 sin +
	y swap >? ( drop 1 ; ) drop
	y -8 <? ( drop blue ; ) drop
	y 12 >? ( drop white ; ) drop
	green ;
