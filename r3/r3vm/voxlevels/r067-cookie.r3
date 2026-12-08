| Cookie
| A round cookie: a white filling between two black wafers.
| grid 9 7 9
:rsq | n -- round(sqrt(n))
	dup sqrt dup dup * pick2 swap - over >? ( drop nip 1 + ; ) drop nip ;
: y abs 4 >=? ( drop 0 ; ) drop
	y abs 2 <? ( drop x dup * z dup * + rsq 4 <? ( drop white ; ) drop 0 ; ) drop
	x dup * z dup * + rsq 5 <? ( drop black ; ) drop 0 ;
