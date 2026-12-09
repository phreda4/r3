| Koch snowflake (recursive)
| the level is a variable so each call only receives the length
#level

:koch | length --
	level 0? ( drop fd ; ) drop
	-1 'level +!
	3 /
	dup koch 60 lt
	dup koch 120 rt
	dup koch 60 lt
	koch
	1 'level +! ;

: $78bbbb color 1 size
	pu -150 90 setpos pd
	90 seth
	3 'level !
	3 ( 1? 1 -
		300 koch 120 rt
		) drop
	;
