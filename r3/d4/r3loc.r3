| r3loc : file, line and column of an address of the source loaded by r3token
| PHREDA 2026
^r3/d4/r3token.r3

##locname * 1024	| file
##locpos			| offset inside the file
##locline
##loccol

#ename #eofs #bol

:path>str | 'name -- str
	"." =pre 1? ( drop 2 + 'r3path "%s/%l" sprint ; ) drop "%l" sprint ;

:trimend | adr -- ; removes the trailing blanks
	dup count nip
	( 1? 2dup + 1- dup c@ $ff and 32 >? ( 4drop ; ) drop 0 swap c! 1- ) 2drop ;

::incname | 'name 'dst -- ; the path of an include ("./" is relative to the program)
	>r
	path>str r@ strcpy		| as r3token: the name may have blanks, it ends at a control char
	r@ ( c@+ $ff and 31 >? drop ) drop 1- 0 swap c!
	r> trimend ;

:lines | adr -- ; line and column of adr in the file at eofs
	src eofs + dup 'bol ! 1 'locline !
	( over <? c@+ 13 =? ( 1 'locline +! over 'bol ! ) drop ) drop
	bol - 1+ 'loccol ! ;

::r3loc | adr 'main -- ; adr is in the main source or in an include loaded after it
	'ename ! 0 'eofs !
	dup src -
	'inc ( inc> <?			| adr off inc
		@+ swap @+ $ffffffff and	| off name inc' ofs
		pick3 <=? ( eofs >=? ( dup 'eofs ! pick2 'ename ! ) )
		drop nip ) drop
	eofs - 'locpos !
	lines
	eofs 0? ( drop ename 'locname strcpy ; ) drop	| main: its path as it is
	ename 'locname incname ;
