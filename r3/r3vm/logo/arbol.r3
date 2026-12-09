| recursive tree: each branch splits into two shorter ones
:shrink | length -- length'
	7 * 10 / ;

:branch | length --
	8 <? ( drop ; )
	dup fd 25 rt
	dup shrink branch
	50 lt
	dup shrink branch
	25 rt
	bk ;

: $64a240 color 2 size
	pu 0 -220 setpos pd
	0 seth
	75 branch
	;
