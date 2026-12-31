| buildopt - options of the build, shared by r3build (edits and saves) and r3plain (reads)
| file mem/build.mem = 9 qwords: target inline budget unroll gen term align bigbuf genx64
| PHREDA 2026
|
| usage: set the defaults in the bo.* variables, call bo.load, then read them back
|        ( fields that are not in the file keep the value they had:
|          a file of 4 qwords, from an older r3build, is valid )
|
| bo.osname is the only table of target names: r3build, r3plain and the generators use it

^r3/lib/core.r3
^r3/lib/str.r3

|---- options (keep together: saved as 9 qwords)
##bo.target 0		| 0 WIN, 1 LIN, 2 MAC, 3 RPI, 4 HAI (osgen)
##bo.inline 7		| max tokens of a word to inline (0 = no inline)
##bo.budget 2		| growth allowed when inlining a word with several calls (x inline)
##bo.unroll 0		| 1 = unroll format strings of ,print / sprint
##bo.gen 1			| not used ( it was the generator ) , keeps its place in build.mem
##bo.term 0		| 1 = terminal-safe container (the _t files of asm/)
##bo.align 0		| 1 = align 16 the head of the loops (r3comp4)
##bo.bigbuf 0		| 1 = big buffers out of the executable (r3plain)
##bo.genx64 0		| 1 = assemble with r3/d4/exegen/genx64.r3 (WIN LIN)

#bo.buf * 256

#bo.osn "WIN" "LIN" "MAC" "RPI" "HAI"

::bo.osname | n -- str ; name of the target n (out of range: the last one)
	0 max 4 min 2 << 'bo.osn + ;

::bo.osnum | str -- n/-1 ; target of the name (the case does not matter)
	0 ( 5 <?
		dup bo.osname pick2 = 1? ( drop nip ; ) drop
		1+ ) 2drop -1 ;

::bo.save | --
	'bo.target 72 "mem/build.mem" save ;

::bo.load | --
	'bo.buf "mem/build.mem" load 'bo.buf -
	16 <? ( drop ; )
	'bo.buf @ 4 >? ( drop bo.target ) 'bo.target !
	'bo.buf 8 + @ 0 max 99 min 'bo.inline !
	32 <? ( drop ; )
	'bo.buf 16 + @ 1 max 16 min 'bo.budget !
	'bo.buf 24 + @ 1 and 'bo.unroll !
	48 <? ( drop ; )
	'bo.buf 32 + @ 1 and 'bo.gen !
	'bo.buf 40 + @ 1 and 'bo.term !
	56 <? ( drop ; )
	'bo.buf 48 + @ 1 and 'bo.align !
	64 <? ( drop ; )
	'bo.buf 56 + @ 1 and 'bo.bigbuf !
	72 <? ( drop ; ) drop
	'bo.buf 64 + @ 1 and 'bo.genx64 ! ;
