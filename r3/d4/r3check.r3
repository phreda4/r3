| r3check : errors and warnings of a program, from the command line
| PHREDA 2026
| ./r3lin r3/d4/r3check.r3 file.r3 [-all] [-strict] [-w] [-os win|lin|mac|rpi|hai]
| exit code: 0 ok, 1 error (or warnings with -w), 2 bad use
^r3/d4/r3cli.r3

##all #wfail #nwarn

:setos | str --
	bo.osnum -? ( drop cli.usage ; ) 'osgen ! ;

:option | str --
	dup "-all" = 1? ( 2drop 1 'all ! ; ) drop
	dup "-strict" = 1? ( 2drop 1 'exstrict ! ; ) drop
	dup "-w" = 1? ( 2drop 1 'wfail ! ; ) drop
	dup "-os" = 1? ( 2drop cli.next setos ; ) drop
	cli.onefile ;

:warn | n --
	dup 3 << 'warns + @
	dup $ff and swap 8 >>		| n type dic
	all 0? ( drop dic< <? ( 3drop ; ) dup ) drop
	1 'nwarn +!
	rot 3 << 'warnpos + @ src + cli.fname r3loc
	r3wordname swap r3warnmsg swap	| msg name
	loccol locline 'locname "%s:%d:%d: warning: %w: %s" .printlf ;

:check | -- code
	cli.fname cli.load 0? ( drop "FAIL errors:1" .printlf 1 ; ) drop
	0 ( cntwarn <? dup warn 1+ ) drop
	nwarn cnttok cntdef cntinc
	"OK inc:%d words:%d tokens:%d errors:0 warnings:%d" .printlf
	wfail nwarn 0? ( nip ; ) drop ;

: "use: r3check file.r3 [-all] [-strict] [-w] [-os win|lin|mac|rpi|hai]" 'cli.help !
	'option cli.args
	cli.needfile
	check .bye ;
