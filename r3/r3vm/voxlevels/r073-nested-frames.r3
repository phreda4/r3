| Nested Frames
| Cube frames inside cube frames; the color depends on the distance to the 4th frame.
| grid 15 15 15
:ca x abs y abs max ;
:cb x abs z abs max ;
:cc y abs z abs max ;
: x y or z or 0? ( drop 0 ; ) drop
	ca cb - ca cc - or 1? ( drop 0 ; ) drop
	ca 4 - abs ;
