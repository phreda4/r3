| repleval - real evaluation of a line or a zone and the report of its results
^repl/repltx.r3
^repl/replinst.r3

|---------------- evaluacion real
#datsig 0

:outlines | -- ; muestra la salida del programa (mem/repl.log)
	"mem/repl.log" 5 14 showfile ;

:err-where | 'file line -- ; where an error is: your line, a line of the project or another file
	0? ( 2drop ; )
	over "mem/repl.r3" = 0? ( drop swap "in %s  line %d" sprint 6 tstep ; ) drop
	dup inyour? 1? ( nip nip
		gyn 0? ( 2drop "in your line" 6 tstep ; ) drop
		"in your definition  line %d" sprint 6 tstep ; ) drop
	nip 'pname "in project %s  line %d" sprint 6 tstep ;

:show-err | -- ; runtime error (error.log)
	rd-err
	'emsg "error: %s" sprint 4 tstep
	'efile eline err-where ;

:fail | -- 0 ; descarta lo agregado en esta linea
	ninc0 'ninc ! 0 'busy ! tsb 0 ;

:okpaso | -- ; muestra los includes nuevos
	ninc0 ( ninc <?
		dup incnth "include      %s" sprint 3 tstep
		1+ ) drop ;

:prep | -- ok ; kind 1: valida e incluye ; los boots y los includes que faltan los resuelve chk-run con los tokens
	gk
	1 =? ( drop
		ga trim tok drop
		'tk 1+ filexist 0? ( drop "file not found" tse 0 ; ) drop
		'tk inc? 0? ( ninc 31 >=? ( 2drop "include limit reached (31), not added" tse 0 ; ) drop ) drop
		'tk inc+ 1 ; )
	drop 1 ;

|---------------- aviso previo: la linea escribe memoria? (lo calcula replchk con los tokens)
:mw.report | -- ; avisa antes de ejecutar si la linea escribe memoria
	mwflag 0? ( drop ; ) drop
	mark
	"memory      writes: " ,s
	'mwmb ( mwmb> <? dup ,s " " ,s >>0 ) drop
	"(kept between lines)" ,s ,eol
	memsize drop empty
	6 tstep ;

::show-chk | -- ; compile error found by replchk (nothing was run)
	'ckmsg "error: %s" sprint 4 tstep
	'ckfile ckline err-where ;

#mtx * 128

:mdef | i -- 'str ; defined word: its effect and if it writes memory
	dup m.eff effstr over m.name
	"defined      %s  ( %s )" sprint 'mtx strcpy
	m.writes? 1? ( drop 'mtx "%s  (writes memory)" sprint ; ) drop
	'mtx ;

:mredef | i -- ; warns if the name was already defined in the project
	dup m.prev -? ( 2drop ; )
	m.line swap m.name "warning      %s was already defined (line %d)" sprint 6 tstep ;

:trline | i -- ; one exit: word and stack (mem/repl.trc)
	ab[ 80 * 'trbuf 16 + + >a
	mark "exit         " ,s
	a@+ trname ,s
	"  [ " ,s
	a@+ dup 8 >? ( ".. " ,s ) drop 8 min
	( 1? 1- a@+ "%d " ,print ) drop
	"]" ,s ,eol ]ba
	memsize drop empty
	6 tstep ;

:show-trace | -- ; the stack at the exit of each project word of the run
	"mem/repl.trc" filexist 0? ( drop ; ) drop
	'trbuf "mem/repl.trc" load drop
	'trbuf @
	0 ( over 30 min <? dup trline 1+ ) drop
	30 >? ( dup 30 - "...          %d more exits" sprint 3 tstep ) drop
	'trbuf 8 + @ 1? ( dup "...          %d exits not recorded (limit)" sprint 3 tstep ) drop ;

:datacheck | -- ; the data does not survive a change of code
	codesig datsig =? ( drop ; ) 'datsig !
	"mem/repl.dat" fsize 9 <? ( drop ; ) drop	| 8 bytes = rdini alone
	data-clear "data reset   the code changed: variables have their initial value" 6 tstep ;

:full? | -- 0/1 ; the new definition or comment does not fit in the project text
	gk 2 <? ( drop 0 ; ) drop
	ga count nip ga crn 2* + defs> + defs - $1d000 >? ( drop 1 ; ) drop 0 ;

:noresult | -- ; the run did not leave the stack
	tms 19900 >? ( drop "stopped: time limit of 20 s (endless loop?)" 4 tstep ; ) drop
	"r3 did not produce the stack dump (the program crashed)" 4 tstep
	"(big data needs a |MEM n line in the project)" 6 tstep ;

|---------------- an address does not survive to the next line (it is another process)
#sn0 0

:quoted? | adr -- 0/1 ; the line has a string or a 'word (before a comment)
	( c@+ $ff and 1?
		34 =? ( 2drop 1 ; ) 39 =? ( 2drop 1 ; ) 124 =? ( 2drop 0 ; )
		drop ) nip ;

:addr-warn | -- ; heuristic: the line has a string or a 'word and the stack grew
	sn sn0 <=? ( drop ; ) drop
	ga quoted? 0? ( drop ; ) drop
	"warning      an address left on the stack may not be valid on the next line" 6 tstep ;

::real-eval | adr -- ok
	m.ready
	dup 'ga ! lkind 'gk !
	full? 1? ( drop "the project text is full" tse 0 ; ) drop
	gk 3 =? ( drop proj-bak ga defs+n z.norm drop psave 1 ; ) drop
	ninc 'ninc0 !
	prep 0? ( ; ) drop
	ga gk gen-src
	chk-run
	1 =? ( drop show-chk fail ; )
	2 =? ( drop 'ckmsg "stack underflow: %s" sprint 4 tstep fail ; )
	3 =? ( drop 'ckmsg tse fail ; )
	drop
	gk 0? ( mw.report ckwarn "line" w.report ) drop
	"mem/repl.trc" delete
	chk-gen 0? ( drop "the program could not be generated from the tokens" tse fail ; ) drop
	datacheck
	sn 'sn0 !
	do-run
	"error.log" filexist 1? ( drop show-err fail ; ) drop
	readdump
	2 =? ( drop noresult outlines fail ; )
	3 =? ( drop "stack underflow: the line consumes more values than available" 4 tstep outlines fail ; )
	4 =? ( drop "stack too large (more than 255 values)" 4 tstep outlines fail ; )
	drop
	okpaso
	gk 0? ( trace 1? ( show-trace ) drop ) drop
	outlines
	gk 2 =? (
		m.count defs-mark ga defs+n m.ready
		( m.count <? dup mdef 3 tstep dup mredef dup w.word 1+ ) drop
		defs-fmt z.norm drop ) drop
	gk ninc ninc0 - or 1? ( proj-bak psave ) drop
	0 'busy !
	gk 0? ( stack$ 5 tstep addr-warn ) drop
	tsb 1 ;
