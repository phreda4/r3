| Simple Sushi
| A red center, a white ring and green around it.
| grid 5 5 3
: x y or 0? ( drop red ; ) drop
	x abs y abs max 1 =? ( drop white ; ) drop green ;
