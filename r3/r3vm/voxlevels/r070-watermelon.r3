| Watermelon
| A half watermelon: a green rind, red flesh and black seeds.
| grid 13 15 13
:rsq | n -- round(sqrt(n))
	dup sqrt dup dup * pick2 swap - over >? ( drop nip 1 + ; ) drop nip ;
: y -7 =? ( drop x dup * z dup * + 48 <? ( drop white ; ) drop 0 ; ) drop
	y 1 >=? ( drop 0 ; ) drop
	z abs y abs >? ( drop 0 ; ) drop
	x dup * y dup * + z dup * + rsq 6 =? ( drop green ; ) 6 >? ( drop 0 ; ) drop
	z 1 and 0? ( drop y 1 and 0? ( drop x 3 mod 0? ( drop black ; ) drop 0 ) drop 0 ) drop red ;
