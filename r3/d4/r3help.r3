| r3help : help of the words from the command line (data: helptxt.r3)
| PHREDA 2026
| ./r3lin r3/d4/r3help.r3 word ...		effect, description and include
| ./r3lin r3/d4/r3help.r3 -lib console		the words of a library ( base = the core words )
| ./r3lin r3/d4/r3help.r3 -s text		search in names and descriptions
| exit code: 0 found, 1 not found, 2 bad use
^r3/d4/r3cli.r3
^r3/d4/helptxt.r3

#mode		| 0 word  1 library  2 search
#nargs #code #cnt
#key

:usage
	"use: r3help word ... | -lib name | -s text" .printlf
	2 .bye ;

:include | n -- ; the include that the word of the line n needs
	dup hw.libidx -? ( 2drop ; ) drop
	hw.where "    ^%s" .printlf ;

:show | n -- ; a line with its include
	dup hline "%s" .printlf include ;

:row | n -- ; a line of a list
	1 'cnt +!
	hline "  %s" .printlf ;

|---- search
:has? | n -- 0/1
	hline key findstri 1? ( drop 1 ; ) ;

:sline | n --
	dup has? 0? ( 2drop ; ) drop
	dup hw.where over hline "%s	[%s]" .printlf drop
	1 'cnt +! ;

:dosearch | --
	0 ( hw.count <? dup sline 1+ ) drop ;

|---- library: "console" or the whole path
:islib? | lib -- 0/1
	hw.libname
	key = 1? ( ; ) drop 0 ;

:ispath? | lib -- 0/1 ; the path ends with /key.r3
	hw.libname key "/%s.r3" sprint =pos nip ;

:inlib | n lib -- n ; the line n is printed if its library is lib
	over hw.libidx <>? ( drop ; ) drop
	dup row ;

:listlib | lib --
	dup hw.libname "^%s" .printlf
	0 ( hw.count <? over inlib 1+ ) 2drop ;

:isbase | --
	"^base" .printlf
	0 ( hbase <? dup row 1+ ) drop ;

:dolib | --
	key "base" = 1? ( drop isbase ; ) drop
	0 ( dup 3 << 'liblist + @ 1? drop
		dup ispath? 1? ( over listlib ) drop
		dup islib? 1? ( over listlib ) drop
		1+ ) 2drop ;

|---- words
:simrow | n -- n ; 10 at most
	cnt 10 >=? ( drop ; ) drop
	dup has? 1? ( over row ) drop ;

:similar | --
	0 'cnt !
	"  similar:" .printlf
	0 ( hw.count <? simrow 1+ ) drop ;

:doword | "word" --
	dup hw.find -? ( drop dup 'key ! "%s: not found" .printlf similar 1 'code ! ; )
	( +? dup show over swap hw.next ) 2drop ;

:option | str --
	dup "-lib" = 1? ( 2drop 1 'mode ! cli.next 'key ! ; ) drop
	dup "-s" = 1? ( 2drop 2 'mode ! cli.next 'key ! ; ) drop
	1 'nargs +!
	mode 1? ( 2drop usage ; ) drop
	doword ;

:run | --
	mode 0? ( drop nargs 0? ( usage ) drop ; ) drop
	key c@ 0? ( drop usage ; ) drop
	mode 1 =? ( drop dolib ; ) drop
	dosearch ;

:main | -- code
	hw.load 0? ( drop "mhelp.txt is not ready: run r3/d4/metabuild.r3 and metahelp.r3" .printlf 2 ; ) drop
	'option cli.args
	run
	mode 0? ( drop code ; ) drop
	cnt 0? ( drop "not found" .printlf 1 ; ) drop
	0 ;

: main .bye ;
