| replinst - the program that is run, generated from the tokens (boots skipped, hooks, /trace)
^repl/replchk.r3

|--- the program that is run: generated from the tokens of the assembled one (gen-src)
| the boot words of the project are left out, the hooks of the session (repl-init, repl-done) are called around the line
| /trace: a .tr before every ; of the project words
| the generated text keeps the line of every token of mem/repl.r3 (errors and gyour keep their meaning)
##trace 0
##trnm * 24576		| names of the project words (24 bytes each), by word number - first project word
##trbuf * 32016		| mem/repl.trc as it was read
#ckol 0 #ckcur 0 #ckanon 0

::trname | n -- str
	1024 >=? ( drop "?" ; ) 24 * 'trnm + ;

:cktrn | n -- ; saves the name of the word n
	dup cknmain -
	1024 >=? ( 2drop ; )
	24 * 'trnm +
	swap nro>dic @ dic>name 'cktmp swap copynom
	0 'cktmp 23 + c!
	'cktmp swap strcpy ;

:ckpad | line -- ; blank lines until the output is on that line
	( ckol over <? drop 13 ,c 1 'ckol +! ) 2drop ;

:ckptr | tok -- tok line
	dup 40 >>> src + src swap cklines ;

:ckp | tok -- ; token and space
	,tokgen ,sp ;

:ckhk | "word" -- ; the call to a hook of the session, if the program defines it (only for a typed line)
	gk 0 <>? ( 2drop ; ) drop
	dup ckfind -? ( 2drop ; ) drop
	,s ,sp ;

:ckgbc | tok idx -- ; call inside the final boot: the hooks of the session go around .rbegin and .rdump
	dup r3name ".rdump" =s 1? ( 2drop "repl-done" ckhk ckp ; ) drop
	r3name ".rbegin" =s 1? ( drop ckp "repl-init" ckhk ; ) drop
	ckp ;

:ckgcall | tok -- ; word call: the calls to boot words are not written (they only chain the boots; the includes chain the libraries)
	dup 8 >> $ffffffff and
	dup r3isboot 1? ( 3drop ; ) drop
	ckcur boot>> =? ( drop ckgbc ; ) drop
	drop ckp ;

:ckgsemi | tok -- ; ; of a project word (not in an anonymous one): with /trace the stack is recorded first
	ckanon 1? ( drop ckp ; ) drop
	ckcur boot>> =? ( drop ckp ; ) drop
	ckcur ckrdl =? ( drop ckp ; ) drop
	trace 0? ( drop ckp ; ) drop
	gk 0 <>? ( drop ckp ; ) drop
	ckcur cknmain - "%d .tr " ,print
	ckp ;

:ckgtok | tok --
	ckptr ckpad
	dup $ff and
	2 =? ( drop ckgcall ; )
	7 =? ( drop ckgsemi ; )
	10 =? ( 1 'ckanon +! )
	11 =? ( -1 'ckanon +! )
	drop ckp ;

:ckgdef | n -- ; a word of the program (the boot words of the project are not written)
	dup ckboot1? 1? ( 2drop ; ) drop
	dup 'ckcur ! dup cktrn
	dup r3name src swap cklines ckpad
	dup nro>dic @ ,r3pre
	dup boot>> <>? ( dup ,wname ) drop ,sp
	nro>dic toklend
	( 1? 1- swap @+ ckgtok swap ) 2drop ;

:ckgen | -- ; the program that is run, from the tokens (the lines of mem/repl.r3 are kept)
	dic< dic - 4 >> 'cknmain !
	"rdline" ckfind 'ckrdl !
	0 'ckanon !
	cknmain r3name src swap cklines dup 'ckol !
	cklstart
	mark
	src ( over <? c@+ $ff and ,c ) 2drop
	cknmain ( cntdef <? dup ckgdef 1+ ) drop
	13 ,c
	"mem/repl.r3" savemem empty ;

:ckload | -- 0/1 ; tokenizes mem/repl.r3 (1 = ok) ; r3free frees it
	"mem/repl.r3" r3tok
	error 1? ( drop r3free 0 ; ) drop 1 ;

::chk-gen | -- 0/1 ; the program that is run is written from the tokens (1) ; 0 = it could not be written
	ckload 0? ( ; ) drop
	ckgen r3free
	ckload 1? ( drop r3free 1 ; ) drop		| the new program must compile
	0 ;
