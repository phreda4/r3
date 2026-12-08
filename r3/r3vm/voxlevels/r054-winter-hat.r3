| Winter Hat
| A cone-shaped hat: a red body, a white brim and a white pompom.
| grid 11 13 11
:rr x dup * z dup * + 40000 * ;
:inband | -- 0/1
	498 y 100 * - 0 <? ( drop 0 ; )
	dup * rr <? ( drop 0 ; ) drop
	298 y 100 * - 0 <=? ( drop 1 ; )
	dup * rr >? ( drop 0 ; ) drop 1 ;
: inband 1? ( drop y -4 <? ( drop white ; ) drop red ; ) drop
	x dup * y 5 - dup * + z dup * + 3 <? ( drop white ; ) drop 0 ;
