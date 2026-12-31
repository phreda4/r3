| r3compile : make the executable of a program, from the command line
| same stages as r3build: r3plain -> r3comp4 -> script of asm/
| PHREDA 2026
| ./r3lin r3/d4/r3compile.r3 file.r3 [-o out] [-os win|lin|mac|rpi|hai]
|		[-inline n] [-budget n] [-unroll] [-term] [-align] [-genx64] [-v]
| -genx64: assemble with r3/d4/exegen/genx64.r3, the script of asm/ if it fails
| another system than this one: only the asm is generated
| exit code: 0 ok, 1 error, 2 bad use
| mem/menu.mem and mem/build.mem are restored at the end
^r3/d4/r3cli.r3
^r3/d4/r3backend.r3

|WIN| #nul " > nul"
|LIN| #nul " > /dev/null"
|MAC| #nul " > /dev/null"
|RPI| #nul " > /dev/null"
|HAI| #nul " > /dev/null"

##oname #verbose #hostos #usegen
#oldmenu * 1024 #lenmenu
#oldopt * 64 #lenopt
#sumbuf * 512

|---- arguments
:setos | str --
	bo.osnum -? ( drop cli.usage ; ) 'bo.target ! ;

:num | -- n
	cli.next str>nro nip ;

:option | str --
	dup "-o" = 1? ( 2drop cli.next 'oname ! ; ) drop
	dup "-os" = 1? ( 2drop cli.next setos ; ) drop
	dup "-inline" = 1? ( 2drop num 0 max 99 min 'bo.inline ! ; ) drop
	dup "-budget" = 1? ( 2drop num 1 max 16 min 'bo.budget ! ; ) drop
	dup "-unroll" = 1? ( 2drop 1 'bo.unroll ! ; ) drop
	dup "-term" = 1? ( 2drop 1 'bo.term ! ; ) drop
	dup "-align" = 1? ( 2drop 1 'bo.align ! ; ) drop
	dup "-genx64" = 1? ( 2drop 1 'usegen ! ; ) drop
	dup "-v" = 1? ( 2drop 1 'verbose ! ; ) drop
	cli.onefile ;

:options
	'option cli.args
	cli.needfile
	oname 0? ( drop bo.target bk.out 'oname ! ; )
	".r3" =pos 1? ( 2drop cli.usage ; ) 2drop ;	| never overwrite a source

|---- state of r3build
:keep
	'oldmenu "mem/menu.mem" load 'oldmenu - 'lenmenu !
	'oldopt "mem/build.mem" load 'oldopt - 'lenopt ! ;

:restore
	lenmenu 1? ( 'oldmenu over "mem/menu.mem" save ) drop
	lenmenu 0? ( "mem/menu.mem" delete ) drop
	lenopt 1? ( 'oldopt over "mem/build.mem" save ) drop
	lenopt 0? ( "mem/build.mem" delete ) drop ;

|---- stages
:redir | -- str
	verbose 1? ( drop "" ; ) drop 'nul ;

:child | "name" --
	redir swap 'r3exe "%s r3/d4/%s.r3%s" sprint sys ;

:showfile | "file" --
	here swap load 0 swap c!
	here "%s" .printlf ;

:showsum | "file" --
	'sumbuf swap load 0 swap c!
	'sumbuf "  %s" .printlf ;

:dplain | -- ok
	"mem/plain.r3" delete "mem/plain.sum" delete
	"1 plain" .printlf .flush
	"r3plain" child
	"mem/plain.sum" showsum
	"mem/plain.r3" filexist ;

:allexist | -- 0/1
	"asm/code.asm" filexist 0? ( ; ) drop
	"asm/data.asm" filexist 0? ( ; ) drop
	"asm/set.asm" filexist ;

:dgen | -- ok
	"asm/code.asm" delete "asm/data.asm" delete "asm/set.asm" delete "mem/asm.sum" delete
	"2 generate asm" .printlf .flush
	"r3comp4" child
	"mem/asm.sum" showsum
	allexist ;

:asmfasm
	redir oname bo.target bo.term bk.container bo.target bk.cmd "%s %s %s%s" sprint sys ;

:asmgen | -- ok
	usegen 0? ( ; ) drop
	bo.target bk.gen 0? ( ; )
	redir swap oname swap bo.target bo.term bk.container swap 'r3exe
	"%s %s %s %s%s" sprint sys
	oname filexist 0? ( "genx64 failed, using the script of asm/" .printlf ; ) ;

:dbin | -- ok
	"3 assemble" .printlf .flush
	oname delete "mem/bin.log" delete
	asmgen 0? ( asmfasm ) drop
	oname fileinfo 0? ( "mem/bin.log" showfile ; ) drop
	fileisize 10 >> oname "  %s  %d KB" .printlf
	1 ;

:make | -- code
	cli.fname count 1+ "mem/menu.mem" save
	bo.save
	dplain 0? ( drop 1 ; ) drop
	dgen 0? ( drop 1 ; ) drop
	bo.target hostos <>? ( drop "target is not this system: asm/ generated, not assembled" .printlf 0 ; ) drop
	bo.target bk.ok? 0? ( drop "no assembler for this target" .printlf 1 ; ) drop
	dbin 0? ( drop 1 ; ) drop
	0 ;

:main | -- code
	"use: r3compile file.r3 [-o out] [-os win|lin|mac|rpi|hai] [-inline n] [-budget n] [-unroll] [-term] [-align] [-genx64] [-v]" 'cli.help !
	osgen dup 'hostos ! 'bo.target !
	options
	bo.target 'osgen !
	cli.fname cli.load 0? ( drop 1 ; ) drop	| errors with file and line
	keep make restore ;

: main .bye ;
