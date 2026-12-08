| Green Planet
| A planet with a red core, an orange mantle and a light green crust.
| grid 11 11 11
:rsq | n -- round(sqrt(n))
	dup sqrt dup dup * pick2 swap - over >? ( drop nip 1 + ; ) drop nip ;
: x dup * y dup * + z dup * + rsq 6 >=? ( drop 0 ; ) 2 <? ( drop red ; ) 5 <? ( drop orange ; ) drop lightgreen ;
