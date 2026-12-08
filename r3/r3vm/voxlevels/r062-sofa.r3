| Sofa
| A brown sofa with a back, two arms, dark legs and a peach rug.
| grid 9 9 9
: y -4 =? ( drop peach ; ) drop
	y -3 =? ( drop z 0 <? ( drop darkbrown ; ) drop x abs 2 =? ( drop z 3 - abs 1 =? ( drop darkbrown ; ) drop 0 ) drop 0 ) drop
	x abs 4 =? ( drop z 0 <? ( drop y 0 <? ( drop darkbrown ; ) drop 0 ) drop 0 ) drop
	x abs 4 <? ( drop
		z -4 =? ( drop y 1 <? ( drop brown ; ) drop 0 ) drop
		y -2 =? ( drop z 0 <? ( drop brown ; ) drop 0 ) drop 0 ) drop
	y -2 =? ( drop z 1 >? ( drop x abs 3 <? ( drop brown ; ) drop 0 ) drop 0 ) drop 0 ;
