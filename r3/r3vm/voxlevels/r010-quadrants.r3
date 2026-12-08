| Quadrants
| Four zones: first y > 0 (split by x), then z > 0, then the rest.
| grid 5 5 5
: y 0 >? ( drop x 0 >? ( drop green ; ) drop orange ; ) drop
	z 0 >? ( drop blue ; ) drop red ;
