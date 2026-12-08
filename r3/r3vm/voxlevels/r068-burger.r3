| Burger
| A burger: a bun, lettuce, cheese and a patty.
| grid 11 6 11
:rsq | n -- round(sqrt(n))
	dup sqrt dup dup * pick2 swap - over >? ( drop nip 1 + ; ) drop nip ;
:dd x dup * z dup * + rsq ;
: dd 6 >=? ( drop 0 ; ) drop
	y -1 =? ( drop x z + 3 and 0? ( drop brown ; ) drop darkbrown ; )
	0 =? ( drop yellow ; ) 1 =? ( drop lightgreen ; ) 2 =? ( drop orange ; ) -2 =? ( drop orange ; )
	3 =? ( drop dd 4 >? ( drop 0 ; ) drop x 2 * z + 3 and 0? ( drop peach ; ) drop orange ; ) drop 0 ;
