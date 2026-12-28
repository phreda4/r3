| r3cli : what the command line tools of r3 share
| arguments, exit codes, load of a program and its error
| exit code: 0 ok, 1 error, 2 bad use
| PHREDA 2026
^r3/lib/console.r3
^r3/lib/args.r3
^r3/d4/r3loc.r3
^r3/d4/buildopt.r3

##cli.fname	| the file to work on, 0 = not given
##cli.help	| help of the tool: "use: ..." 'cli.help !
#cli.i		| argument in process

|WIN| ##r3exe "r3"		| the interpreter of this system
|LIN| ##r3exe "./r3lin"
|MAC| ##r3exe "./r3mac"
|RPI| ##r3exe "./r3rpi"
|HAI| ##r3exe "./r3hai"

|---- the tools keep their temporary files in mem/, a new clone does not have it
|WIN| :makemem | --
|WIN|	"mem" filexist 1? ( drop ; ) drop "cmd /c mkdir mem" sys ;
|LIN| :makemem | --
|LIN|	"mem" $1ed libc-mkdir drop ;
|MAC| :makemem | --
|MAC|	"mem" $1ed libc-mkdir drop ;

::cli.next | -- str ; the following argument, "" if there is none
	1 'cli.i +! cli.i arg ;

::cli.args | 'vec -- ; vec ( str -- ) for each argument
	1 'cli.i !
	( cli.i argc <? arg over ex 1 'cli.i +! ) 2drop ;

::cli.usage | -- ; print the help and end with 2
	cli.help .printlf 2 .bye ;

::cli.onefile | str -- ; for the arguments that are not options: only one file
	dup c@ $2d =? ( 2drop cli.usage ; ) drop	| unknown option
	cli.fname 1? ( 2drop cli.usage ; ) drop
	'cli.fname ! ;

::cli.file | file -- ; end with 2 if it does not exist
	dup filexist 1? ( 2drop ; ) drop
	"%s: file not found" .printlf 2 .bye ;

::cli.needfile | -- ; cli.fname has to be given and exist
	cli.fname 0? ( drop cli.usage ; ) cli.file ;

::cli.load | file -- ok ; load and tokenize, print the error
	dup r3load
	error 0? ( 2drop 1 ; ) drop
	lerror swap r3loc
	lerror error loccol locline 'locname "%s:%d:%d: error: %s: %w" .printlf
	0 ;

: makemem ;
