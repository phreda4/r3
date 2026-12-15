| args: command line arguments and environment
| Linux: /proc/self/cmdline | Windows: GetCommandLine (same quoting rules as CommandLineToArgv)
| same under  ./r3lin prog.r3 a b  and in a compiled  ./prog a b
| arg 0 = script (interpreter) or program (compiled); arg 1.. = user arguments
^r3/lib/mem.r3
|WIN| ^r3/lib/win/kernel32.r3
|LIN| ^r3/lib/posix/posix.r3
|MAC| ^r3/lib/posix/posix.r3
|HAI| ^r3/lib/posix/posix.r3

#argbuf 0	| 0-terminated strings, ends with an empty string
##argc 0	| arguments seen by the script
#argb 0		| raw index of arg 0 (1 under the interpreter, 0 compiled)

:base | s -- s' ; address after the last / or \
	dup ( c@+ 1? $2f =? ( drop nip dup 0 ) $5c =? ( drop nip dup 0 ) drop ) 2drop ;

:raw | n -- s
	argbuf swap n>>0 ;

:interp? | -- 0/1 ; argv[0] is r3xxx and argv[1] is a .r3 file
	0 raw base "r3" =pre nip
	1 raw ".r3" =pos nip and ;

::arg | n -- "str" ; argument n (0 = script name); "" if it does not exist
	-? ( drop "" ; )
	argc >=? ( drop "" ; )
	argb + raw ;

::getenv | "NAME" -- "value"/0 ; 0 if the variable is not defined (Windows: also if it is empty; the value is only valid until the next use of memory)
|WIN|	here 32767 GetEnvironmentVariable 0? ( ; ) drop here
|LIN|	libc-getenv
|MAC|	libc-getenv
|HAI|	libc-getenv
	;

|------- Windows command line: register A reads it, the strings are written at here
#wq 0		| 1 inside quotes

:wskip | -- ; skip blanks
	a> trim >a ;

:wprog | -- ; program name: no escapes, up to the closing quote or the first blank
	ca@ $22 =? ( drop 1 a+
		( ca@ 1? $22 <>? drop ca@+ ,c ) drop
		ca@ $22 =? ( 1 a+ ) drop ,eol ; )
	drop a> dup ,word >>sp >a ,eol ;

:wbs | -- ; run of backslashes: before a quote they escape it (2n -> n and the quote toggles, 2n+1 -> n and a quote)
	0 ( ca@ $5c =? drop 1 a+ 1+ ) drop
	ca@ $22 =? ( drop
		dup 1 >> ( 1? 1- $5c ,c ) drop
		1 and 1? ( drop $22 ,c 1 a+ ; ) drop
		wq 1 xor 'wq ! 1 a+ ; )
	drop ( 1? 1- $5c ,c ) drop ;

:wquote | -- ; a quote toggles; inside quotes "" is a literal quote
	wq 1? ( a> 1+ c@ $22 =? ( drop drop $22 ,c 2 a+ ; ) drop ) drop
	wq 1 xor 'wq ! 1 a+ ;

:wmore? | -- c/0 ; 0 if the argument ended
	ca@ 0? ( ; )
	wq 1? ( drop ; ) drop
	$20 >? ( ; ) drop 0 ;

:wchar | --
	ca@ $5c =? ( drop wbs ; )
	$22 =? ( drop wquote ; )
	drop ca@+ ,c ;

:warg | --
	0 'wq !
	( wmore? 1? drop wchar ) drop ;

:wload | "commandline" -- ; the list of strings at here (here ends after the last 0)
	ab[ trim >a
	here 'argbuf ! wprog
	( wskip ca@ 1? drop warg ,eol ) drop
	]ba ;

:argsetup | e -- ; e = end of the list of strings
	0 over c! 0 over 1+ c!
	dup 2 + 'here !
	0 argbuf ( pick2 <? c@+ 0? ( rot 1+ -rot ) drop ) drop nip	| n
	interp? 'argb !
	argb - 'argc ! ;

:argsini
|WIN|	GetCommandLine wload here argsetup
|LIN|	here dup 'argbuf ! "/proc/self/cmdline" load argsetup
|MAC|	here dup 'argbuf ! "/proc/self/cmdline" load argsetup
|HAI|	here dup 'argbuf ! "/proc/self/cmdline" load argsetup
	;

: argsini ;
