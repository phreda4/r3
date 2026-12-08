| U Pipe
| A bent pipe in the shape of a U: light green walls and blue water inside.
| grid 15 15 7
:rsq | n -- round(sqrt(n))
	dup sqrt dup dup * pick2 swap - over >? ( drop nip 1 + ; ) drop nip ;
:d1 x abs 4 - dup * z dup * + rsq ;
:mm x dup * y 1 + dup * + ;
:a1 mm 4 * z dup * 4 * + 55 + ;
:a2 mm 4 * z dup * 4 * + 39 + ;
: y -1 >=? ( drop y 6 <? ( drop
		y 2 >? ( drop d1 3 =? ( drop lightgreen ; ) 3 <? ( drop y 5 <? ( drop blue ; ) drop 0 ; ) drop 0 ; ) drop
		d1 2 =? ( drop lightgreen ; ) 2 <? ( drop blue ; ) drop 0 ; ) drop 0 ) drop
	y -1 <? ( drop
		a1 dup * mm 1024 * <? ( drop blue ; ) drop
		a2 dup * mm 1024 * <? ( drop lightgreen ; ) drop 0 ; ) drop 0 ;
