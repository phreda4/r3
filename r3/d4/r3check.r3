| r3check : errors and warnings of a program, from the command line
| PHREDA 2026
| ./r3lin r3/d4/r3check.r3 file.r3 [-all] [-strict] [-w] [-os win|lin|mac|rpi|hai]
| exit code: 0 ok, 1 error (or warnings with -w), 2 bad use
^r3/d4/r3cli.r3

#fname #all #wfail #nwarn

:usage
	"use: r3check file.r3 [-all] [-strict] [-w] [-os win|lin|mac|rpi|hai]" .printlf
	2 .bye ;

:setos | str --
	cli.target -? ( drop usage ; ) 'osgen ! ;

:option | str --
	dup "-all" = 1? ( 2drop 1 'all ! ; ) drop
	dup "-strict" = 1? ( 2drop 1 'exstrict ! ; ) drop
	dup "-w" = 1? ( 2drop 1 'wfail ! ; ) drop
	dup "-os" = 1? ( 2drop cli.next setos ; ) drop
	dup c@ $2d =? ( 2drop usage ; ) drop
	fname 1? ( 2drop usage ; ) drop		| only one file
	'fname ! ;

:warn | dic<<8|type --
	dup $ff and swap 8 >>		| type dic
	all 0? ( drop dic< <? ( 2drop ; ) dup ) drop
	1 'nwarn +!
	dup @ 40 >>> src + fname r3loc
	r3wordname swap r3warnmsg swap	| msg name
	loccol locline 'locname "%s:%d:%d: warning: %w: %s" .printlf ;

:check | -- code
	fname cli.load 0? ( drop "FAIL errors:1" .printlf 1 ; ) drop
	0 ( cntwarn <? dup 3 << 'warns + @ warn 1+ ) drop
	nwarn cnttok cntdef cntinc
	"OK inc:%d words:%d tokens:%d errors:0 warnings:%d" .printlf
	wfail nwarn 0? ( nip ; ) drop ;

: 'option cli.args
	fname 0? ( drop usage ; ) cli.file
	check .bye ;
