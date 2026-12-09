| rgb, background, label and hexagons
: $101030 bg
	8 ( 1? 1 -
		dup 32 * over 20 * 255 swap - pick2 10 * 128 + rgb
		3 size
		6 ( 1? 1 -
			90 fd 60 rt
			) drop
		45 rt
		) drop
	pu 0 -200 setpos pd
	$ffffff color
	"r3logo" label
	;
