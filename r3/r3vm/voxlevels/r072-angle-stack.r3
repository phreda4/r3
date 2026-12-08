| Angle Stack
| A rainbow rod along the diagonal of the cube, with a yellow dot.
| grid 31 31 31
: x 4 - y 4 - or z 4 - or 0? ( drop yellow ; ) drop
	x y - abs y z - abs max x z - abs max 1 >? ( drop 0 ; ) drop
	x y min z min 6 + 0 <=? ( drop 0 ; ) ;
