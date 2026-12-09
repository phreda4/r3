| random walk with random colors
: 2 size
	1400 ( 1? 1 -
		16 rand pc
		20 rand 5 + fd
		360 rand rt
		xcor abs 280 >? ( pu 0 0 setpos pd ) drop	| back to the center
		) drop
	;
