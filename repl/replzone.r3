| replzone - zones of the project text (defs): the units that are edited as a whole
| zone kinds: 1 code (: ::)  2 data (# ##)  3 comments (| in the first column, contiguous)  4 other text
| the tokens are the ones of r3token (r3lex): a definition starts at : or # wherever it is,
| and reaches the next one ; a | in the first column that comes before a definition starts a comment zone
| z.build scans defs (linear): call it before using the zones, the text may have changed
^repl/replcore.r3
^r3/d4/r3token.r3

##zmax 2048
##zn 0				| zones found by z.build
#zt * 65536			| 32 bytes each: off len - kind|line<<24
#zi -1 #zline 0
#zname * 256

:zr | i -- 'rec
	5 << 'zt + ;

::z.off | i -- n
	zr @ ;
::z.len | i -- n ; bytes, up to the end of its last line
	zr 8 + @ ;
::z.kind | i -- k
	zr 24 + c@ $ff and ;
::z.line | i -- n ; first line (0 = first line of defs)
	zr 24 + @ 24 >> $ffff and ;
::z.adr | i -- adr
	z.off defs + ;

:mk? | c -- 0/1 ; : or #
	$3a =? ( drop 1 ; ) $23 =? ( drop 1 ; ) drop 0 ;

:z.nm | adr -- adr' ; after the marks of a definition
	( dup c@ $ff and mk? 1? drop 1+ ) drop ;

|---------------- comments that are not part of a definition
::z.col0? | adr -- adr 0/1 ; first char of a line
	dup defs =? ( drop 1 ; ) drop
	dup 1- c@ $ff and 0? ( drop 1 ; )
	10 =? ( drop 1 ; ) 13 =? ( drop 1 ; ) drop 0 ;

::z.cond? | adr -- adr 0/1 ; |WIN| |LIN| |MEM ... are part of the code around them
	dup 1+ "WIN|" =pre nip 1? ( ; ) drop
	dup 1+ "LIN|" =pre nip 1? ( ; ) drop
	dup 1+ "MAC|" =pre nip 1? ( ; ) drop
	dup 1+ "RPI|" =pre nip 1? ( ; ) drop
	dup 1+ "HAI|" =pre nip 1? ( ; ) drop
	dup 1+ "META|" =pre nip ;

:z.nextdef? | adr -- 0/1 ; after the comments there is a definition or the end
	( r3lex 1 =? drop nip )
	>r 2drop r>
	0? ( drop 1 ; ) 3 =? ( drop 1 ; ) 4 =? ( drop 1 ; ) drop 0 ;

::z.cbound? | adr -- adr 0/1 ; adr is a comment that starts a comment block before a definition
	z.col0? 0? ( ; ) drop
	z.cond? 1? ( drop 0 ; ) drop
	dup z.nextdef? ;

::z.nl | i -- n ; lines
	dup z.adr swap z.len over +
	dup 1- c@ $ff and 10 <>? ( drop 10 ccount 1+ ; ) drop 10 ccount ;

#zcut 0 #zch 0
::z[ | i -- adr ; the text of zone i alone: it is cut at its end until ]z (not nested)
	dup z.adr swap z.len over + dup 'zcut ! c@ 'zch ! 0 zcut c! ;
::]z | --
	zch zcut c! ;

|---------------- scan
#zls		| start of the line of the current token
#zused		| there is code before the token in its line
#zlf		| line ends since the previous token
#zln		| line number of zls

:z.lf | ini from -- ini ; counts the lines from 'from' to the token
	( over <?
		c@+ 10 =? ( 1 'zlf +! 1 'zln +! over 'zls ! 0 'zused ! ) drop
		) drop ;

:z.eol | fin -- end ; the line end is part of the zone when only blanks follow
	dup ( c@+ $ff and 32 =? drop ) drop 1-
	( dup c@ $ff and 9 =? drop 1+ ( c@+ $ff and 32 =? drop ) drop 1- ) drop
	dup c@ $ff and 13 =? ( drop 1+ dup c@ $ff and 10 =? ( drop 1+ nip ; ) drop nip ; )
	10 =? ( drop 1+ nip ; )
	2drop ;

:z.start | ini -- adr
	zused 1? ( drop ; ) 2drop zls ;

:z.open | kind adr -- ; a zone starts at adr
	zn zmax >=? ( 3drop -1 'zi ! ; ) drop
	zn 'zi ! 1 'zn +!
	zi zr >a
	defs - a!+
	0 a!+
	0 a!+
	zln 24 << or a!+ ;

:z.ext | fin -- ; the current zone reaches the end of this token
	zi -? ( 2drop ; ) drop
	z.eol defs - zi zr @ - zi zr 8 + ! ;

:zk | -- kind ; of the current zone (0 none)
	zi -? ( drop 0 ; ) zr 24 + c@ $ff and ;

:z.com | ini --
	z.cbound? 0? ( drop zk 0? ( drop 3 swap z.start z.open ; ) 2drop ; ) drop
	zk 3 =? ( drop zlf 2 <? ( 2drop ; ) drop 3 swap z.start z.open ; ) drop
	3 swap z.start z.open ;

:z.other | ini -- ; loose text
	zk 0? ( drop 4 swap z.start z.open ; )
	3 =? ( drop 4 swap z.start z.open ; )
	2drop ;

:z.blank? | adr -- 0/1
	( dup c@ $ff and 9 =? drop 1+ ( c@+ $ff and 32 =? drop ) drop 1- ) drop
	( c@+ $ff and 32 =? drop ) drop 1-
	c@ $ff and 0? ( drop 1 ; ) 13 =? ( drop 1 ; ) 10 =? ( drop 1 ; ) drop 0 ;

:z.prefix? | ini fin -- ini fin 0/1 ; "|LIN|" with code after it: it goes with that code
	over z.cond? nip 0? ( ; ) drop
	dup z.blank? 1 xor ;

:z.tok | ini fin tipo -- fin
	1 =? ( drop z.prefix? 1? ( drop nip ; ) drop over z.com dup z.ext nip ; )
	3 =? ( drop over 1 swap z.start z.open 1 'zused ! dup z.ext nip ; )
	4 =? ( drop over 2 swap z.start z.open 1 'zused ! dup z.ext nip ; )
	drop over z.other 1 'zused ! dup z.ext nip ;

::z.build | --
	0 'zn ! -1 'zi ! 0 'zln ! 0 'zused !
	defs 'zls !
	defs ( 0 'zlf !
		dup r3lex 1? | from ini fin tipo
		>r >r swap z.lf r> r>
		z.tok
		) 4drop ;

|---------------- names
#zq * 256

:z.defname | adr -- 'name ; after the marks of the first definition token
	( r3lex 1? | ini fin tipo
		3 =? ( 2drop z.nm ; ) 4 =? ( 2drop z.nm ; )
		drop nip ) 2drop ;

::z.name | i -- 'str ; the name of a code or data zone, the beginning of the first line for the others
	dup z.kind 3 <? ( drop z.adr z.defname 'zname swap copynom 'zname ; ) drop
	z.adr lcopy 'lo2 60 + 0 swap c! 'lo2 'zname strcpy 'zname ;

::z.find | "name" -- i ; the last code or data zone with that name, as the compiler compares (-1 none)
	z.nm 'zq strcpy zn
	( 1? 1-
		dup z.kind 3 <? ( drop dup z.adr z.defname 'zq =s 1? ( drop ; ) ) drop
		) drop -1 ;

|---------------- editing the text
::defs-recount | -- ; defl = lines of defs
	defs count over + 10 ccount 'defl ! ;

:defs-end! | adr -- ; the text of the project now ends at adr
	'defs> ! 0 defs> c! defs-recount 1 'mdirty ! ;

:,mem | adr n -- ; n bytes to here
	dup >r here -rot cmove r> 'here +! ;

#sf 0 #sn 0 #sa 0 #sc 0 #sT 0
::z.splice | off n adr cnt -- ok ; the n bytes at off become the cnt bytes at adr (lines with CR LF)
	'sc ! 'sa ! 'sn ! 'sf !
	defs> defs - sn - sc + $1e000 >=? ( drop 0 ; ) drop
	mark here 'sT !
	defs sf + sn + defs> over - ,mem
	defs sf + sa sc cmove
	defs sf + sc + sT defs> defs sf + sn + - cmove
	defs> sc + sn - defs-end!
	empty 1 ;

#zpend 0 #zany 0
:z.emit | adr -- ; a line of the text (the blank lines before it, if it is not the first one)
	zany 1? ( drop zpend ( 1? 1- ,nl ) ) drop
	0 'zpend ! 1 'zany !
	lcopy 'lo2 ,s ,nl ;

:z.lines | "text" -- ; the text to here as CR LF lines, without blank lines at the beginning or at the end
	0 'zpend ! 0 'zany !
	( dup c@ $ff and 1? drop
		dup z.blank? 1? ( 1 'zpend +! ) 0? ( over z.emit ) drop nextl ) 2drop ;

::z.replace | i "text" -- ok ; zone i is replaced by the text
	mark
	here swap z.lines
	swap dup z.off swap z.len
	rot dup here swap -
	z.splice
	empty ;

:z.endoff | i -- off ; where the zone and the blank lines after it end
	1+ zn <? ( z.off ; ) drop defs> defs - ;

#crlf ( 13 10 0 )

::z.delete | i -- ok ; the zone and the blank lines after it
	dup z.off swap z.endoff over -
	over defs + z.col0? nip 1? ( drop defs 0 z.splice ; ) drop
	'crlf 2 z.splice ;

::z.norm | -- ok ; a blank line after each zone, no other blank lines between zones
	z.build
	mark here
	0 ( zn <? dup z.adr over z.len ,mem dup z.adr over z.len + 1- c@ $ff and 10 <>? ( ,nl ) drop ,nl 1+ ) drop
	here over - $1e000 >=? ( 2drop empty 0 ; ) drop
	defs over dup here swap - cmove
	here swap - defs + defs-end!
	empty 1 ;
