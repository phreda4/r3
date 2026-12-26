| replcore - session and project of r3repl (no UI)
| includes, defined names, project text (defs) and the repl/proj/<n>/<n>.r3 files
| the generated program and its execution are in replgen.r3 ; the screen in repl.r3
^r3/lib/console.r3
^repl/replib.r3
| r3token and r3genera must come before the definition of tok below (r3token uses the r3map one)
^r3/d4/r3token.r3
^r3/d4/r3genera.r3

##lmax $100000		| a file read to the free memory is limited to 1 MB
##lbig 0			| size of the last file that was not read because of lmax (0 = nothing left out)

::fsize | "file" -- size ; 0 = it does not exist
	fileinfo 0? ( ; ) drop fileisize ;

::loadtxt | "file" -- 'text ; the file as a text at here, here goes after it: mark before, empty after
	0 'lbig !
	here 0 over c!
	swap dup fsize lmax >? ( 'lbig ! drop dup 1+ 'here ! ; ) drop
	over swap load
	0 swap c!+ 'here ! ;

##pro 0			| 1: the project was not loaded whole, it is not saved
#plost 0		| something was left out

##tk * 256		| current token (see tok)
##lo2 * 2048		| current line

:lenl | adr -- n ; length of the line
	0 swap ( c@+ $ff and 1? 13 <>? 10 <>? drop swap 1+ swap ) 2drop ;

::lcopy | adr -- ; the line to lo2, 2047 characters at most (a file or an output has any length)
	dup lenl 2047 min
	'lo2 pick2 pick2 cmove
	'lo2 + 0 swap c! drop ;

|---------------- estado de la sesion
##sstk * 2048		| pila de la sesion (valores recuperados de mem/repl.out)
##sn 0
##incs * 4096		| includes de la sesion, 32 x 128 ("^r3/lib/math.r3")
##ninc 0 ##ninc0 0
##defs 0		| texto del proyecto (sin includes)
##defs> 0
##defl 0
##mdirty 1		| the project changed: the model (replmodel) must be built again

|---------------- texto: tokens, includes y nombres
::tok | adr -- adr' ; copies the token to 'tk (copynom), returns the delimiter (>>sp)
	dup 'tk swap copynom >>sp ;

::nextl | adr -- adr' ; start of the next line (>>cr stops AT the CR/LF)
	>>cr c@+ $ff and
	0? ( drop 1- ; )
	13 =? ( drop dup c@ $ff and 10 =? ( drop 1+ ; ) drop ; )
	drop ;

::eachline | adr 'vec -- ; for every line: the line goes to lo2 and vec ( adr -- adr ) is called
	>r ( dup c@ $ff and 1? drop dup lcopy r@ ex nextl ) 2drop r> drop ;

::incnth | i -- "^path" ; the include i of the session
	7 << 'incs + ;

::lkind | adr -- k ; 0 expresion, 1 include, 2 definicion, 3 vacia/comentario
	trim c@ $ff and
	0? ( drop 3 ; )
	$5e =? ( drop 1 ; )
	$7c =? ( drop 3 ; )
	$3a =? ( drop 2 ; )
	$23 =? ( drop 2 ; )
	drop 0 ;

::inc? | "^path" -- 0/1
	0 ( ninc <?
		dup incnth pick2 = 1? ( 3drop 1 ; ) drop
		1+ ) 2drop 0 ;

::inc+ | "^path" --
	dup inc? 1? ( 2drop ; ) drop
	ninc 31 >=? ( 2drop 1 'plost ! ; ) drop
	ninc incnth strcpy 1 'ninc +! 1 'mdirty ! ;

::defs+ | str -- ; agrega la linea a las definiciones de la sesion
	defs> defs - $1e000 >=? ( 2drop 1 'plost ! ; ) drop
	defs> strcpyl 1- 13 swap c!+ 10 swap c!+
	0 over c! 'defs> ! 1 'defl +! 1 'mdirty ! ;

::defs+n | adr -- ; agrega un bloque de varias lineas, una por linea
	[ 'lo2 defs+ ; ] eachline ;

|---------------- proyectos: repl/proj/<nombre>/<nombre>.r3
##pdir "repl/proj/"
##pname * 64
##ppath * 256
##pfold * 256
##menubuf * 1024

::setproj | "name" --
	'pname strcpy
	'pname 'pname 'pdir "%s%s/%s.r3" sprint 'ppath strcpy
	'pname 'pdir "%s%s" sprint 'pfold strcpy ;

:mk1 | "path" -- ; creates one folder (no shell: sys on Windows does not run cmd)
|WIN|	0 CreateDirectory drop
|LIN|	$1ff libc-mkdir drop
|MAC|	$1ff libc-mkdir drop
|RPI|	$1ff libc-mkdir drop
|HAI|	$1ff libc-mkdir drop
	;

::mkproj | creates repl/proj/<name> (each level, existing ones are ignored)
	"repl" mk1 "repl/proj" mk1 'pfold mk1 ;

::proj-clear
	0 'pro ! 0 'plost ! 0 'ninc ! defs 'defs> ! 0 defs c! 0 'defl !
	1 'mdirty ! ;

:pline | procesa la linea que esta en 'lo2
	'lo2 "| r3repl" =pre nip 1? ( drop ; ) drop
	defl 0? ( 'lo2 trim c@ 0? ( 2drop ; ) drop ) drop
	'lo2 lkind
	1 =? ( drop 'lo2 trim tok drop 'tk inc+ ; )
	drop 'lo2 defs+ ;

::proj-parse | adr -- ; includes y definiciones desde el texto
	proj-clear
	[ dup lenl 2047 >? ( 1 'plost ! ) drop pline ; ] eachline
	plost 'pro ! ;

::proj-load | -- ok
	'ppath filexist 0? ( ; ) drop
	mark 'ppath loadtxt proj-parse empty
	lbig 1? ( 1 'pro ! ) drop 1 ;

:fmove | from to -- ; replaces the file 'to'
|WIN|	dup delete MoveFile drop
|LIN|	libc-rename drop
|MAC|	libc-rename drop
|RPI|	libc-rename drop
|HAI|	libc-rename drop
	;

#ptmp * 256

::proj-save | -- ok ; 0 = not saved. It is written apart and then renamed
	pro 1? ( drop 0 ; ) drop
	'ppath "%s.tmp" sprint 'ptmp strcpy
	'ptmp delete
	mark
	'pname "| r3repl - project %s" ,print ,nl
	0 ( ninc <? dup incnth ,s ,nl 1+ ) drop
	,nl
	defs ,s
	'ptmp savemem
	empty
	'ptmp filexist 0? ( ; ) drop
	'ptmp 'ppath fmove
	'ptmp filexist 1? ( drop 0 ; ) drop 1 ;

::proj-bak | -- ; a copy of the file as it is, before an edit that changes what was written
	'ppath filexist 0? ( drop ; ) drop
	mark here 'ppath load here - here swap 'ppath "%s.bak" sprint save empty ;

::proj-ensure | -- ok ; crea el proyecto si no existe
	'ppath filexist 1? ( drop 1 ; ) drop
	mkproj proj-clear proj-save ;

::proj-remember
	'pname count "mem/repl.last" save ;

:okch? | c -- 0/1 ; a-z A-Z 0-9 _ -
	65 90 in? ( drop 1 ; ) 97 122 in? ( drop 1 ; ) 48 57 in? ( drop 1 ; ) 95 =? ( drop 1 ; ) 45 =? ( drop 1 ; ) drop 0 ;

::namecheck | str -- 0/1
	dup count nip 30 >? ( 2drop 0 ; ) drop
	dup c@ $ff and 0? ( 2drop 0 ; ) drop
	( c@+ $ff and 1? okch? 0? ( 2drop 0 ; ) drop )
	2drop 1 ;

::sanit | str -- ; reemplaza por _ lo que no sea valido
	( dup c@ $ff and 1? okch? 0? ( 95 pick2 c! ) drop 1+ ) 2drop ;

:osset | -- ; r3token must read |WIN| |LIN| ... as the r3 that runs the program
|WIN|	0 'osgen !
|LIN|	1 'osgen !
|MAC|	2 'osgen !
|RPI|	3 'osgen !
|HAI|	4 'osgen !
	;

::findcheck | str -- 0/1 ; only letters, digits, _ - . (it goes into a shell command)
	( c@+ $ff and 1? 46 <>? ( okch? 0? ( 2drop 0 ; ) ) drop )
	2drop 1 ;

#pbk * 256
::proj-undo | -- ok ; the file and its .bak are exchanged
	'ppath "%s.bak" sprint 'pbk strcpy
	'pbk filexist 0? ( ; ) drop
	mark here dup 'pbk load 'here !
	here over -
	proj-bak
	'ppath save
	empty
	proj-load drop 1 ;

::core-init | -- ; the text of the project (defs) is reserved at the boot ; the rest of the memory is for mark ... empty
	here dup 'defs ! $20000 + 'here !
	defs 'defs> ! 0 defs c!
	osset ;
