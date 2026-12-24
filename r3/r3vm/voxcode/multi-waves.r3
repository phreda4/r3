| Multi: x z from -160 to 159, y from -32 to 31 (10 x 2 x 10 sprites). 1 = empty
| column runs once per x z: the height is computed there
#h
:column x 2 * tic 4 * + 12 sin  z 3 * 10 sin +  'h ! ;
: y h >? ( drop 1 ; ) drop
	y -8 <? ( drop blue ; ) drop
	y 12 >? ( drop white ; ) drop
	green ;
