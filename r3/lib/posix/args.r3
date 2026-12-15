| args: command line arguments and environment (Linux/Mac, via /proc/self/cmdline)
| same under  ./r3lin prog.r3 a b  and in a compiled  ./prog a b
| arg 0 = script (interpreter) or program (compiled); arg 1.. = user arguments
^r3/lib/str.r3
^r3/lib/posix/posix.r3

#argbuf 0	| 0-terminated strings, ends with an empty string
##argc 0	| arguments seen by the script
#argb 0		| raw index of arg 0 (1 under the interpreter, 0 compiled)

:base | s -- s' ; address after the last /
	dup ( c@+ 1? $2f =? ( drop nip dup dup ) drop ) 2drop ;

:raw | n -- s
	argbuf swap n>>0 ;

:interp? | -- 0/1 ; argv[0] is r3xxx and argv[1] is a .r3 file
	0 raw base "r3" =pre nip
	1 raw ".r3" =pos nip and ;

::arg | n -- "str" ; argument n (0 = script name); "" if it does not exist
	-? ( drop "" ; )
	argc >=? ( drop "" ; )
	argb + raw ;

::getenv | "NAME" -- "value"/0 ; 0 if the variable is not defined
	libc-getenv ;

:argsini
	here dup 'argbuf !
	"/proc/self/cmdline" load		| e
	0 over c! 0 over 1+ c!
	dup 2 + 'here !
	0 argbuf ( pick2 <? c@+ 0? ( rot 1+ -rot ) drop ) drop nip	| n
	interp? 'argb !
	argb - 'argc !
	;

: argsini ;
