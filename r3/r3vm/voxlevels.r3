| voxlevels.r3 - arena-vox puzzles, read from a folder
| PHREDA 2026
|
| Every puzzle is a text file in  r3/r3vm/voxlevels/  (the name sets the order: 01-floor.r3, 02-...).
| The file is the CODE that generates the target 3dsprite (32x32x32), written for the rcodevm:
|
|   | Name of the puzzle          <- line 1: a comment with the name (shown in the menu)
|   | A hint for the player       <- line 2: a comment with the hint (button Hint)
|   : y 2 >=? ( drop 0 ; ) drop 3 ;
|
| The code runs once per voxel. Words: x y z (0..31, y is the height), min max and the usual r3 ones.
| It must leave a color on the stack: 0 = empty, 1..15 = palette color.
| The player does not see the code: they write their own to copy the shape, and the
| amount of code (VM tokens) used by each one is compared.
|
| Use lvload once, before any mark (the texts stay in memory). After it:
|   nlevels   number of puzzles (at most maxlv)
|   n lvname  n lvhint  n lvcode   name, hint and code of the puzzle n
|-------------------------
^r3/lib/str.r3

::maxlv 32 ;				| maximum number of puzzles
##nlevels 0

#lvdir "r3/r3vm/voxlevels/"
#lvfiles * 2048				| sorted file names, 64 bytes each
#lvptrs * 256				| address of the text of each puzzle
#lvnames * 2048				| names, 64 bytes each
#lvhints * 4096				| hints, 128 bytes each
#lvpath * 256
#tmp * 64
#fnm
#pdst #pmax #ce #sj

:slotf | i -- adr
	6 << 'lvfiles + ;

:isr3 | name -- flag		; the name ends with .r3
	dup count nip 4 <? ( 2drop 0 ; ) drop
	dup count + 3 - ".r3" cmpstr 0? ( 2drop 1 ; ) 2drop 0 ;

:lvadd | entry --			; adds a file name to the list
	dup FDIR 1? ( 2drop ; ) drop
	FNAME 'fnm !
	fnm isr3 0? ( drop ; ) drop
	nlevels maxlv >=? ( drop ; ) drop
	fnm count nip 63 >? ( drop ; ) drop
	fnm nlevels slotf strcpy
	1 'nlevels +! ;

:swapslot | j --
	'sj !
	'tmp sj slotf 64 cmove
	sj slotf sj 1 + slotf 64 cmove
	sj 1 + slotf 'tmp 64 cmove ;

:lvsort | --				; bubble sort of the names
	0 ( nlevels 1 - <?
		0 ( nlevels 1 - pick2 - <?
			dup slotf over 1 + slotf cmpstr 0 >? ( over swapslot ) drop
			1 + ) drop
		1 + ) drop ;

:cpycomment | src dst max -- src'	; "| text" line to dst (max chars), returns the next line
	'pmax ! 'pdst !
	dup c@ $7c <>? ( drop 0 pdst c! ; ) drop
	1 + ( dup c@ 32 =? drop 1 + ) drop
	dup >>cr 'ce !
	ce over - pmax 1 - min
	0 over pdst + c!
	pdst -rot cmove
	ce dup c@ 13 =? ( drop 1 + ; ) drop ;

:lvread | i --				; loads the file i at here and takes the name and the hint
	'lvdir 'lvpath strcpy
	dup slotf 'lvpath strcat
	here dup 'lvpath load		| i from to
	dup 0 swap c!
	1 + 7 + -8 and 'here !		| i from
	dup only13 drop
	over 3 << 'lvptrs + !		| i
	dup 3 << 'lvptrs + @
	over 6 << 'lvnames + 64 cpycomment
	over 7 << 'lvhints + 128 cpycomment
	drop							| i
	dup 6 << 'lvnames + c@ 0? ( drop			| no name: use the file name
		dup slotf over 6 << 'lvnames + strcpy drop ; ) drop
	drop ;

:scanpath | -- "path"
|WIN|	'lvdir "%s*" sprint ;
	'lvdir ;

::lvload | --
	0 'nlevels !
	scanpath ffirst ( 1? lvadd fnext ) drop
	lvsort
	0 ( nlevels <? dup lvread 1 + ) drop ;

::lvname | n -- str
	6 << 'lvnames + ;
::lvhint | n -- str
	7 << 'lvhints + ;
::lvcode | n -- str
	3 << 'lvptrs + @ ;
