| blog - log of one stage of the build
| PHREDA 2026
|
| every stage of the build (r3plain, r3comp, r3comp4) is a program run by r3build.
| blog prints each line in the terminal and keeps it, to leave it in files that r3build shows:
|    <base>.log   all the lines
|    <base>.sum   one line, the summary of the stage ( or the error )
|
| usage:  "mem/plain" blog.start   ...  "text %d" blog   ...  "summary" blog.sum   ...  blog.end

^r3/lib/console.r3
^r3/lib/str.r3

#blogn * 128	| base name
#blogb * 8192	| text of the log
#blog> 'blogb
#blogs * 256	| summary
#blogeol ( 13 10 0 )

::blog.start | "base" --
	'blogn strcpy
	'blogb 'blog> !
	0 'blogs c! ;

:badd | str --
	blog> 'blogb - 7800 >? ( 2drop ; ) drop
	blog> swap ( c@+ 1? rot c!+ swap ) 2drop 'blog> ! ;

::blog | p p .. "" -- ; print a line and add it to the log
	sprint
	dup "%s" .println
	badd 'blogeol badd ;

::blog.sum | p p .. "" -- ; the summary of the stage ( also a line of the log, with > )
	sprint 'blogs strcpy
	'blogs "> %s" blog ;

::blog.end | -- ; write the files
	'blogb blog> 'blogb - 'blogn "%s.log" sprint save
	'blogs count 'blogn "%s.sum" sprint save ;
