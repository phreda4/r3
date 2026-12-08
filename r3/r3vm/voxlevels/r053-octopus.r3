| Octopus
| A red octopus with a round head, two eyes and tentacles on a blue base.
| grid 11 8 11
:ecol z 2 - y 2 - or x abs 1 - or 0? ( drop black ; ) drop red ;
: y -2 <? ( drop darkblue ; ) drop
	y -2 =? ( drop x z * 0? ( drop red ; ) drop x abs z abs - 0? ( drop x abs 5 <>? ( drop red ; ) drop 0 ) drop 0 ) drop
	x dup * y 1 + dup * + z dup * + 5 <? ( drop ecol ; ) drop
	x dup * y 2 - dup * + z dup * + 8 <? ( drop ecol ; ) drop
	x z or 0? ( drop red ; ) drop 0 ;
