| Ring
| Distance to the center minus 10, and the height.
: x 16 - dup * z 16 - dup * + sqrt 10 - dup *
	y 16 - dup * + 16 >? ( drop 0 ; ) drop 14 ;
