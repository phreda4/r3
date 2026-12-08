| No
| A forbidden sign: a red circle with a bar, over white.
| grid 9 9 1
:rsq | n -- round(sqrt(n))
	dup sqrt dup dup * pick2 swap - over >? ( drop nip 1 + ; ) drop nip ;
: x dup * y dup * + rsq 4 >? ( drop 0 ; ) 4 =? ( drop red ; ) drop
	x y - 0? ( drop red ; ) drop white ;
