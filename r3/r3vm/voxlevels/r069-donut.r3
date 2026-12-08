| Donut
| A donut: a yellow ring, with pink icing and a hole in the middle.
| grid 21 7 21
:ss x dup * z dup * + ;
: ss 33 + y dup * + dup * ss 196 * >=? ( drop 0 ; ) drop
	y 0 >? ( drop ss 40 + y dup * + dup * ss 196 * <? ( drop yellow ; ) drop pink ; ) drop yellow ;
