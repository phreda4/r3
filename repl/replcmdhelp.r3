| replcmdhelp - commands of help: /help /words /lib
^repl/replview.r3

|---------------- comandos
#cb * 256

:cput | str w -- ; copia str en A y rellena con espacios hasta w
	over count nip - 0 max swap
	a> strcpyl 1- >a
	( 1? 1- 32 ca!+ ) drop ;

:cmdstr | e -- 'str ; columnas alineadas: comando, argumentos, descripcion
	ab[ 'cb >a
	dup 9 cput dup e.arg 15 cput
	e.desc a> strcpy ]ba 'cb ;

:helpline | e --
	cmdstr 8 tl+ ;

::cmd-help | arg --
	drop "Commands" 7 tl+
	'ctab ( dup c@ $ff and 1? drop dup helpline e.next ) 2drop
	lnb ;

#carg 0 #ntk 0

:wline | e --
	cmdstr 8 tstep ;

:full12? | -- 0/1 ; one more match: only 12 are shown
	1 'ntk +! ntk 12 >? ( drop 1 ; ) drop 0 ;

:wtry | e --
	dup carg findstri 0? ( 2drop ; ) drop
	full12? 1? ( 2drop ; ) drop
	wline ;

:libline | -- 0
	ce effstr cl cw "%s  ^%s  %s" sprint 8 tstep 0 ;

:m.wlib | -- stop
	carg wsub 0? ( ; ) drop
	full12? 1? ( ; ) drop
	libline ;

::cmd-words | arg --
	trim 'carg !
	carg c@ 0? ( drop
		"base + mlibs.r3 libraries  -  /lib word  shows the include" 6 tstep
		"/words dup   to search" 6 tstep
		tsb ; ) drop
	0 'ntk !
	'ctab ( dup c@ $ff and 1? drop dup wtry e.next ) 2drop
	'm.wlib scanwords drop
	ntk 0? ( "no results" 6 tstep ) drop
	ntk 12 >? ( "..." 6 tstep ) drop
	tsb ;

:m.libline | -- stop
	'tk wis 0? ( ; ) drop
	libline ;

::cmd-lib | arg --
	arg1 0? ( drop "usage: /lib word" 6 tstep ; ) drop
	'tk wfind
	0? ( "not found in base or mlibs.r3" 4 tstep )
	1 =? ( ce effstr 'tk "%s  base  %s  -  no include needed" sprint 8 tstep )
	2 =? ( 'm.libline scanwords drop )
	drop tsb ;
