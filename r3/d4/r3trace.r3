| r3trace : where does a program crash
| PHREDA 2026
| ./r3lin r3/d4/r3trace.r3 file.r3 [-c] [-keep]
| runs a copy of the program that notes the word of the main file in course
|   -c     compile the copy and run the executable
|   -keep  do not delete the copy ( file-trace.r3 )
| exit code: 0 the program finished, 1 it did not, 2 bad use
^r3/d4/r3cli.r3
^r3/d4/r3genera.r3
^r3/d4/r3genprof.r3
^r3/d4/inc-trace.r3

#fname #comp #keep #nmain
#dst * 1024
#cmd * 2048
#trm

|WIN| #binname "mem\trbin.exe"
|WIN| #binrun "mem\trbin.exe"
|LIN| #binname "mem/trbin"
|LIN| #binrun "./mem/trbin"
|MAC| #binname "mem/trbin"
|MAC| #binrun "./mem/trbin"

:usage
	"use: r3trace file.r3 [-c] [-keep]" .printlf
	2 .bye ;

:option | str --
	dup "-c" = 1? ( 2drop 1 'comp ! ; ) drop
	dup "-keep" = 1? ( 2drop 1 'keep ! ; ) drop
	dup c@ $2d =? ( 2drop usage ; ) drop
	fname 1? ( 2drop usage ; ) drop
	'fname ! ;

:dstname | -- ; in the same folder, for the ^./ includes
	fname 'dst strcpy
	fname ".r3" =pos 0? ( 2drop usage ; ) 2drop
	"-trace.r3" 'dst count + 3 - strcpy ;

|---- run
:build | -- ok
	'binname delete
	'binname 'dst 'r3exe "%s r3/d4/r3compile.r3 ""%s"" -o %s" sprint 'cmd strcpy
	'cmd sys
	'binname filexist ;

:runcopy | -- ok
	.flush
	comp 1? ( drop build 0? ( ; ) drop 'binrun sys 1 ; ) drop
	'dst 'r3exe "%s ""%s""" sprint 'cmd strcpy 'cmd sys 1 ;

|---- report
:wordline | row --
	nmain + nro>dic
	dup @ 40 >>> src + fname r3loc
	r3wordname loccol locline 'locname "  %s:%d:%d: %w" .printlf ;

:report | -- code
	trm @ 2 =? ( drop "trace: the program finished" .printlf 0 ; )
	0? ( drop "trace: it ended before the main boot" .printlf 1 ; ) drop
	"trace: the program ended inside ( the last call first ):" .printlf
	trm 8 + @ 0
	( over <? 20 <?		| depth i
		over over - 1- $3ff and 3 << trm 16 + + @ wordline
		1+ )
	- 1? ( dup "  ... %d more" .printlf ) drop
	1 ;

:main | -- code
	'option cli.args
	fname 0? ( drop usage ; ) cli.file
	dstname
	"^r3/d4/inc-trace.r3" 'profinc !
	fname 'dst r3prof
	fname cli.load 0? ( drop 1 ; ) drop
	dic< dic - 4 >> 'nmain !
	'trshare inisharev trshare 'trm !
	trm 0 8208 cfill
	runcopy
	keep 0? ( 'dst delete ) drop
	0? ( drop "build failed" .printlf 'trshare unlinkshare 1 ; ) drop
	report
	'trshare unlinkshare ;

: main .bye ;
