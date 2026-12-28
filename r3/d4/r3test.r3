| r3test : run programs and compare their output with the expected one
| PHREDA 2026
| ./r3lin r3/d4/r3test.r3 dir|file.r3 ... [-c] [-update]
| each test x.r3 has its expected output in x.out : what it prints and "exit=n"
|   -c       also compile it (r3compile.r3) and compare the executable
|   -update  write the .out files from the interpreted run
| exit code: 0 all pass, 1 a test fails, 2 bad use
^r3/d4/r3cli.r3

#MAXOUT $fffff
#comp #update
#paths * 512	| 64 arguments
#npaths
#npass #nfail #ok
#tname * 1024 #ename * 1024 #dname * 1024
#exp 0 #got 0
#lbuf * 256 #lbuf>
#cmd * 2048	| the program line: sprint can't read its own buffer

|---- commands of the system
|WIN| :runprog | "prog" -- ; output and exit code to mem/test.out
|WIN|	'cmd strcpy 'cmd "cmd /v:on /c ""%s > mem\test.out 2>&1 & >>mem\test.out echo exit=!errorlevel!""" sprint sys ;
|WIN| :interp | -- str
|WIN|	'tname "r3 ""%s""" sprint ;
|WIN| #binname "mem\testbin.exe"
|WIN| :build | --
|WIN|	'tname "cmd /c r3 r3/d4/r3compile.r3 ""%s"" -o mem\testbin.exe > mem\test.build 2>&1" sprint sys ;

|LIN| :runprog | "prog" --
|LIN|	'cmd strcpy 'cmd "timeout 10 %s < /dev/null > mem/test.out 2>&1; echo exit=$? >> mem/test.out" sprint sys ;
|MAC| :runprog | "prog" --
|MAC|	'cmd strcpy 'cmd "%s < /dev/null > mem/test.out 2>&1; echo exit=$? >> mem/test.out" sprint sys ;
|LIN| :interp | -- str
|LIN|	'tname 'r3exe "%s ""%s""" sprint ;
|MAC| :interp | -- str
|MAC|	'tname 'r3exe "%s ""%s""" sprint ;
|LIN| #binname "mem/testbin"
|MAC| #binname "mem/testbin"
|LIN| :build | --
|LIN|	'tname 'r3exe "%s r3/d4/r3compile.r3 ""%s"" -o mem/testbin > mem/test.build 2>&1" sprint sys ;
|MAC| :build | --
|MAC|	'tname 'r3exe "%s r3/d4/r3compile.r3 ""%s"" -o mem/testbin > mem/test.build 2>&1" sprint sys ;

|WIN| :runbin | -- str
|WIN|	'binname ;
|LIN| :runbin | -- str
|LIN|	'binname "./%s" sprint ;
|MAC| :runbin | -- str
|MAC|	'binname "./%s" sprint ;

|---- texts
:putc | c -- ; without CR
	13 =? ( drop ; ) ca!+ ;

:readn | "file" buf -- ; the file in buf without CR, ends with 0
	dup rot load 0 swap c!
	dup >a
	( c@+ 1? putc ) 2drop
	0 ca! ;

:difline | -- n ; first line that differs, 0 = equal
	exp >a got >b 1
	( ca@+ cb@+ =?
		0? ( 2drop 0 ; )
		10 =? ( swap 1+ swap )
		drop ) drop ;

:nextl | adr -- adr' ; after the next LF, or at the final 0
	( c@+ 1? 10 =? ( drop ; ) drop ) drop 1- ;

:putl | c --
	lbuf> 'lbuf - 200 >=? ( 2drop ; ) drop
	lbuf> c!+ 'lbuf> ! ;

:line | adr n -- 'str ; the line n of the text
	( 1 >? 1- swap nextl swap ) drop
	'lbuf 'lbuf> !
	( c@+ 1? 10 <>? putl ) 2drop
	0 lbuf> c! 'lbuf ;

|---- one run against the expected output
:fail | "why" --
	'tname "FAIL %s: %s" .printlf
	0 'ok ! ;

:compare | "mode" --
	"mem/test.out" fileinfo 0? ( 2drop "no output" fail ; ) drop
	fileisize MAXOUT >? ( 2drop "output too large" fail ; ) drop
	"mem/test.out" got readn
	difline 0? ( 2drop ; )		| mode n
	swap 'tname "FAIL %s [%s] line %d" .printlf
	0 'ok !
	difline
	exp over line "  expected: %s" .printlf
	got swap line "  got:      %s" .printlf ;

:run | "prog" "mode" --
	swap "mem/test.out" delete runprog compare ;

:compiled | --
	'binname delete build
	'binname filexist 0? ( drop
		"build failed" fail
		here "mem/test.build" load 0 swap c! here "%s" .printlf ; ) drop
	runbin "compiled" run ;

|---- one test
:names | "file.r3" --
	dup 'tname strcpy
	'ename strcpy
	"out" 'ename count + 2 - strcpy ;

:expected | -- ok
	update 1? ( drop
		interp "mem/test.out" delete runprog
		"mem/test.out" got readn
		got count 'ename save
		'ename exp readn 1 ; ) drop
	'ename filexist 0? ( "no .out file (use -update)" fail ; ) drop
	'ename exp readn
	interp "interpreted" run
	1 ;

:test | "file.r3" --
	names 1 'ok !
	expected 1? ( comp 1? ( compiled ) drop ) drop
	ok 1? ( drop 1 'npass +! ; ) drop
	1 'nfail +! ;

|---- files and folders
:entry | adr --
	dup FDIR 1? ( 2drop ; ) drop
	FNAME ".r3" =pos 0? ( 2drop ; ) drop
	'dname "%s/%s" sprint 'lbuf strcpy		| names are short
	'lbuf test ;

:folder | "dir" --
	'dname strcpy
	'dname
|WIN|	"%s/*" sprint
	ffirst
	( 1? entry fnext ) drop ;

:path | "file or folder" --
	".r3" =pos 1? ( drop dup cli.file test ; ) drop
	dup cli.file folder ;

:usage
	"use: r3test dir|file.r3 ... [-c] [-update]" .printlf
	2 .bye ;

:option | str --
	dup "-c" = 1? ( 2drop 1 'comp ! ; ) drop
	dup "-update" = 1? ( 2drop 1 'update ! ; ) drop
	dup c@ $2d =? ( 2drop usage ; ) drop
	npaths 64 >=? ( 2drop usage ; )
	3 << 'paths + !
	1 'npaths +! ;

:main | -- code
	here dup 'exp ! MAXOUT + 1+ dup 'got ! MAXOUT + 1+ 'here !
	'option cli.args
	npaths 0? ( drop usage ; ) drop
	0 ( npaths <? dup 3 << 'paths + @ path 1+ ) drop
	npass nfail or 0? ( drop "no tests" .printlf 2 ; ) drop
	nfail npass "pass:%d fail:%d" .printlf
	nfail 0? ( ; ) drop 1 ;

: main .bye ;
