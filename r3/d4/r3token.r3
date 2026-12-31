| r3d4 tokenizer
| convert source code in exec tokens

| PHREDA 2024
|------------------
^r3/d4/r3map.r3
^r3/d4/r3vmd.r3

##switchmem 10
#sst * 512 	| stack for blocks and count
#sst> 'sst

:sst!	sst> d!+ 'sst> ! ;
:sst@   -4 'sst> +! sst> d@ ;
:level 	sst> 'sst xor ;	

#flag		| current flag for word

|---- dicc
| info1
| $..............01 - code/data
| $..............02 - loc/ext
| $..............04	1 es usado con direccion
| $..............08	1 r esta desbalanceada		| var cte
| $..............10	0 un ; 1 varios ;
| $..............20	1 si es recursiva
| $..............40	1 si tiene anonimas
| $..............80	1 termina sin ;
| $............ff.. flag2-------------------
| $.............100 mem access word
| $.............200 >A
| $.............400 a
| $.............800 >B
| $............1000 b
| $............2000 tiene 'word
| $......ffffff....	-> tok+ -> code
| $ffffff.......... -> src+ -> src
|
| info2
| $..............ff - Data use		255
| $............ff.. - Data delta	-128..127
| $........ffff.... - calls			64k
| $ffffffff........ - len

|-------------------------------------------
|-------------------------------- includes
| Target of the generated code: lines |WIN| |LIN| |MAC| |RPI| |HAI| are active only for the target.
| osgen 0 WIN, 1 LIN, 2 MAC, 3 RPI, 4 HAI (Haiku). External variable: set it before r3load to compile
| for another system. The default is the system where this compiler runs.
##osgen
|WIN|	0
|LIN|	1
|MAC|	2
|RPI|	3
|HAI|	4

| metagen 1: the lines |META| are active (metabuild and metahelp set it). A lib that can't be compiled
| alone, because it needs words that the program that uses it defines (a rimm backend), has there the
| include it needs to compile. For the compiler of programs and for any other tool it is a comment.
##metagen 0

:iscom
	1+
	"WIN|" =pre 1? ( drop osgen 0 =? ( drop 4 + ; ) ) drop | Compila para WINDOWS
	"LIN|" =pre 1? ( drop osgen 1 =? ( drop 4 + ; ) ) drop | Compila para LINUX
	"MAC|" =pre 1? ( drop osgen 2 =? ( drop 4 + ; ) ) drop | Compila para MAC
	"RPI|" =pre 1? ( drop osgen 3 =? ( drop 4 + ; ) ) drop | Compila para RPI
	"HAI|" =pre 1? ( drop osgen 4 =? ( drop 4 + ; ) ) drop | Compila para HAIKU
	"META|" =pre 1? ( drop metagen 1 =? ( drop 5 + ; ) ) drop	| Compila las libs (metabuild, metahelp)
	"MEM" =pre 1? ( drop				| MEM 640
		4 +
		trim str>nro 'switchmem !
		>>cr ; ) drop
    >>cr ;

:includepal | str car -- str'
	$7c =? ( drop 1- iscom ; )		| $7c |	 Comentario
	$22 =? ( drop >>str ; )		| $22 "	 Cadena
	drop >>sp ;
	
|-------------------------------------------
| the token rules of this file, for the tools that read source text (r3repl)
| tipo: 0 end  1 comment  2 string  3 :  4 #  5 ^  6 word, number, base or 'word
| fin is after the token ; a comment ends where the compiler goes on (after |LIN| when it is active)
::r3lex | adr -- ini fin tipo
	( dup c@ $ff and 33 <?
		0? ( drop dup 0 ; ) drop 1+ )
	$7c =? ( drop dup switchmem swap iscom swap 'switchmem ! 1 ; )
	$22 =? ( drop dup 1+ >>str 2 ; )
	$5e =? ( drop dup >>cr 5 ; )
	$3a =? ( drop dup >>sp 3 ; )
	$23 =? ( drop dup >>sp 4 ; )
	drop dup >>sp 6 ;

:ininc? | str -- str adr/0
	'inc ( inc> <?
		@+ pick2 =s 1? ( drop ; ) drop
		8 + ) drop 0 ;

:realfilename | str -- str
	"." =pre 0? ( drop "%l" sprint ; ) drop
	2 + 'r3path "%s/%l" sprint ;

:rtrim | str -- str ; the name ends at a control char , as in the VM : tab , CR
	dup ( c@+ $ff and 31 >? drop ) drop 2 -
	( dup c@ $ff and 33 <? drop 1- ) drop
	0 swap 1+ c! ;
	
:load.inc | str -- str newsrc ; incluye codigo
	here over realfilename rtrim 
	dup filexist 0? ( 2drop drop	| the same two values as when it loads : str 0
			dup "Include not found" error! 0
			; ) drop
	load 0 swap c!
	here dup only13 'here !
	;

|*** need recursion detection!!
:includes | filename src -- filename
	dup ( trimcar 1?					| src src' char
		( $5e =? drop 					| $5e ^  Include
			ininc? 0? ( drop
				load.inc 0? ( 2drop src - over inc> !+ !+ 'inc> ! ; )	| no existe: registra el archivo que lo pide
				includes
				error 1? ( 2drop ; ) drop
				dup ) drop
			>>cr trimcar )
		includepal ) 2drop
	src - 
	over inc> !+ !+ 'inc> ! 
	;
	
|-------------------------------------------
|-------------------------------- 1pass

:isstr | adr -- 'adr
	flag 1? ( drop 1+ >>str ; ) drop
	1+ | skyp "
	( c@+ 1? 
		1 'cntstr +! 
		34 =? ( drop c@+ 34 <>? ( drop 1- ; ) ) 
		drop ) drop ;
	
:wrd2dicc | src -- src'
	( dup c@ $ff and 33 <?
		0? ( nip ; ) drop 1+ )	| trim0
	$7c =? ( drop iscom ; )	| $7c |	 Comentario
	$5e =? ( drop >>cr ; )	| $5e ^  Include
	$3A =? ( drop 0 'flag ! 1 'cntdef +! >>sp ; )	| $3a :  Definicion
	$23 =? ( drop 1 'flag ! 1 'cntdef +! >>sp ; )	| $23 #  Variable
	1 'cnttok +!
	$22 =? ( drop isstr ; )	| $22 "	 Cadena
	drop >>sp ;

| traverse code, calc sizes
:pass1
	1 'cntdef !
	0 'cnttok !
	0 'cntstr !
	'inc ( inc> <?				| every include
		8 + @+ src +
		( wrd2dicc 1? ) drop
		1 'cnttok +! | +1 jump for boot sequence
		) drop ;

|-------------------------------------------	
|-------------------------------- 2pass
| token format
| ..............ff token nro
| ffffff.......... adr to src
| ......ffffffff.. value


#codeini 	| for calc token len
#iswhile	| flag for IF/WHILE
#endcnt		| count ;

:,qv	fmem> !+ 'fmem> ! ;
:,dv	fmem> d!+ 'fmem> ! ;
:,cv	fmem> c!+ 'fmem> ! ;
:,tv	'fmem> +! ;

#gmem ',qv | data 

:,t | src nro -- src
	over src - 40 << or		| store src pointer
	tok> !+ 'tok> ! ;
	
:emptyvar
	flag 1 nand? ( drop ; ) drop | only var
	$10 'flag +! | var empty...if used then not a constant
	0 ,qv ;
	
:callend
	flag 1 and? ( drop ; ) drop | only code
	tok> codeini - 3 >> | code_length
	32 <<
	dic> 8 - ! | info in wordnow
	tok> 8 - @ $ff and 7 =? ( drop			| termina con ;
		endcnt 1 >? ( $10 'flag +! ) drop ; ) drop
	$80 'flag +!						| termina sin ; (cae en la palabra siguiente)
	endcnt 1? ( $10 'flag +! ) drop ;
	
:endef
	level 1? ( drop "missing )" error! 0 ; ) drop
	tok> codeini - 0? ( emptyvar ) drop	| no token in def
	codeini 1? ( callend ) drop	 |callend	|??
	tok> 'codeini !
	flag  
|	$10 or | <<<< avoid inline ( mark all multiple ; )
	dic> 16 - dic <? ( 2drop ; ) +! | store flag
	;
	
#noboot	

:boot?	
	noboot 0? ( drop ; ) 
	boot>> -? ( drop 'boot>> ! ; ) 
	swap 'boot>> ! 	
	8 << 2 or ,t ; | call prev	
	
:.def 
	endef 0? ( ; ) 
	0 'flag !
	0 'endcnt !
	0 'noboot !
	1+ dup c@
	$3A =? ( 2 'flag ! swap 1+ swap ) 	|::
	33 <? ( dic> dic - 4 >> 'noboot ! swap 1- swap ) | : alone
	drop
	dup src - 40 << 
	tok> tok - 3 >> 16 << or
	dic> !+ 0 swap !+ 'dic> !
	boot?
	>>sp 
	;

:.var 
	endef 0? ( ; ) 
	1 'flag !
	1+ dup c@
	$23 =? ( 3 'flag ! swap 1+ swap ) 	|##
	drop
	',qv 'gmem ! 			| save qword default
	dup src - 40 << 
	tok> tok - 3 >> 16 << or
	dic> !+ 
	fmem> fmem - 32 << | start free memory for vars
	swap !+ 'dic> !
	>>sp ;
	
|  0     1    2     3     4    5     6
| .lits .lit .word .wadr .var .vadr .str ...

#strq

:str! | src mem -- src 'mem
	>a dup 'strq ! 1+ | skip "
	( c@+ 1? 
		dup ca!+
		34 =? ( drop c@+ 
			34 <>? ( drop 1- 0 a> 1- c!+ ; ) 
			) drop 
		) 2drop strq "unfinish str" error! | at the opening quote
		0 0 ;	
	
:.strvar | adr -- adr'
	fmem> strm - 8 << 6 or ,t | ** check
	fmem> str! 0? ( drop ; ) 'fmem> ! ;
	
:.str 
	flag 1 and? ( drop .strvar ; ) drop | only var
	strm> strm - 8 << 6 or ,t 
	strm> str! 0? ( drop ; ) 'strm> ! ;
	
:.nrovar
	0 ,t | always big literal
	dup str>anro nip gmem ex
	>>sp ;
	
:.nro 
	flag 1 and? ( drop .nrovar ; ) drop | only var
	dup str>anro nip
	dup 32 << 32 >> =? ( | fit in 1 token?
		$ffffffff and 8 << 1 or ,t | small literal
		>>sp ; ) drop
	0 ,t	| src token, big literal
	>>sp ;
	
|----------
:blockIn
	tok> tok - 3 >> sst! ;

:cond | atok' tok -- atok'
	dup $ff and
	$d <? ( 2drop ; ) | 0?..
	$19 >? ( 2drop ; ) | ..in?
	drop
	dup 8 >> $ffffffff and 1? ( 2drop ; ) drop | no jump
	tok> pick2 - 8 + $ffffffff and 8 << or | saltar a tok>
	over 8 - !	| add adr to ??
	1 'iswhile !
	;

:blockOut | tok n -- tok
	level 0? ( 2drop "missing (" error! 0 ; ) drop
	0 'iswhile !
	sst@ 3 << tok + 
	tok> 			| src n from to
	over 8 + ( over <? @+ 	|** need skip []!
		cond ) 2drop 	
	iswhile 1? ( drop
		tok> - $ffffffff and 8 << swap 
		6 + or ,t >>sp
		; ) drop 
	8 - dup @ 
	tok> pick2 - 8 << or | jump if
	swap !
	6 + ,t >>sp  | load tok**
	;

:anonIn
	flag sst!	| save flag
	tok> tok - 3 >> sst! 
	;
	
:anonOut
	level 0? ( 2drop "missing [" error! 0 ; ) drop
	-1 'endcnt +!
	tok> 8 - @ $ff and 7 <>? ( | 7 = ;
		pick2 "need ; in ]" error!
		) drop
	sst@ 3 << tok + | tok[
	tok> over - 8 - 8 << over @ or over !
	8 + tok - 3 >> 8 << swap 6 + or ,t >>sp 	| ] = (indice del 1er token dentro de [ ]) << 8
	sst@ 'flag !	| restore flag
	flag $40 or 'flag !
	;

	
:.basevar | adr nro -- adr
	2dup 6 + ,t drop 
	2 =? ( drop ',cv 'gmem ! >>sp ; )	| (
	3 =? ( drop ',qv 'gmem ! >>sp ; )	| )
	4 =? ( drop ',dv 'gmem ! >>sp ; )	| [
	5 =? ( drop ',qv 'gmem ! >>sp ; )	| ]
	45 =? ( drop ',tv 'gmem ! >>sp ; )	| *
	drop
	"base in var" error!
	0
	;
	
:.base | adr nro -- adr
	flag 1 and? ( drop .basevar ; ) drop	| var
	1 =? ( 1 'endcnt +! )
	2 =? ( blockIn )	| (
	3 =? ( blockOut ; )	| )
	4 =? ( anonIn ) 	| [
	5 =? ( anonOut ; )	| ]
	6 + ,t >>sp 
	;
	
:.wordinvar | adr nro -- adr
	flag $2000 or 'flag ! | with addr word
	1- dup 4 << dic + 
	@ 1 and? ( drop 
		dup 4 << dic + 8 + @ 32 >>> fmem + ,qv 
		8 << 5 or ,t >>sp ; ) drop 
	dup 4 << dic + @ dic>tok ,qv
	8 << 3 or ,t >>sp ; 
	
:.word | adr nro -- adr
	flag 1 and? ( drop .wordinvar ; ) drop	| in var always adr
	1- dup 4 << dic + 
	dic> 16 - =? ( flag $20 or 'flag ! )	| recursive
	@ 
|	dup $ff00 and flag or 'flag ! | copy flag2 to current word
	1 and? ( drop 8 << 4 or ,t >>sp ; ) | data
	drop 8 << 2 or ,t >>sp ; | code
	
:.adr | adr nro -- adr
	flag 1 and? ( drop .wordinvar ; ) drop	| in var always adr
	flag $2000 or 'flag ! | with addr word
	1- dup 4 << dic +
	@ 1 and? ( drop 8 << 5 or ,t >>sp ; ) | adata
	drop 8 << 3 or ,t >>sp ; | acode
	
:wrd2token | str -- str'
	( dup c@ $ff and 33 <?
		0? ( nip ; ) drop 1+ )	| trim0
		
	|over "%w " .print |** debug
	
	$5e =? ( drop >>cr ; )	| $5e ^  Include
	$7c =? ( drop iscom ; )	| $7c |	 Comentario
	$3A =? ( drop .def ; )	| $3a :  Definicion
	$23 =? ( drop .var ; )	| $23 #  Variable
	$22 =? ( drop .str ; )	| $22 "	 Cadena
	$27 =? ( drop 			| $27 ' Direccion
		|dup ?base 1? ( drop "No Addr for base dicc" error! ; ) drop
		1+ 
		?word 1? ( .adr ; ) drop
		1- "addr not exist" error!
		0 ; )
	drop
	dup isNro 1? ( drop .nro ; ) drop	| numero
	dup ?base 1? ( .base ; ) drop		| base
	?word 1? ( .word ; ) drop			| palabra
 	"word not found" error!
	0 ;

:contword | dic -- dic
	dup @ $81 and $80 <>? ( drop ; ) drop | code sin ;
	dup 24 + @
	$ffffffff00000000 and | len
	over 8 + +!
	;
	
:pass2	
	-1 'boot>> !
	'sst 'sst> !		| stack
	0 'codeini !
	'inc ( inc> <?		| every include

|		dup @ "%w<<" .println

		8 + dup @ 
		dup dic> dic - 4 >> 32 << or pick2 ! | store first word in upper dword
		src +
		( wrd2token 1? ) drop 
		
		error 1? ( 2drop ; ) drop
		| a block can't stay open at the end of its file
		level 1? ( drop sst@ 3 << tok + @ 40 >>> src + "missing )" error! drop ; ) drop
		
		inc> 16 - <? ( dic> 'dic< ! ) | main source code mark
		8 + ) drop 
	|callend
	1 endef 0? ( drop ; ) drop	| endef deja 0 solo si hay error; el 1 evita leer basura de la pila
	| continue word need add lengths
	dic> 16 - ( dic >? 
		16 - contword ) drop	
	
	tok> tok - 3 >> 16 << dic> !+	| last token in dicc
	fmem> fmem - 32 << swap !		| tok end & fmem end
	dic> dic - 4 >> 32 << inc> 8 + ! | last entry in inc
	;
	
|-------------------------------------------	
| pass 3 - tree calls
:+call! | dic -- dic
	$10000 over 8 + +! ;
	
:overcode | dc 'tok tok ctok -- dc 'tok xx xx
	drop tok>dic +call! 
	dup 8 + @ 16 >> $ffff and 1 >? ( ; ) | only 1 call traverse
	drop 
	rot !+ swap | add to dicc calls
	2dup ;

:overdire | dc 'tok tok ctok -- dc 'tok xx xx
	drop tok>dic +call! 
	dup @ $4 or over !					| set adr flag
	dup 8 + @ 16 >> $ffff and 1 >? ( ; )	| only 1 call traverse
	drop 
	rot !+ swap | add to dicc calls
	2dup ;

:checkc
	2 =? ( overcode ; ) | word
	3 =? ( overdire ; ) | adr
	4 =? ( overcode ; ) | var
	5 =? ( overdire ; ) | adr
	;
	
:rcode | dc word -- dc
	toklen		| dc tok len
	( 1? 1- >r
		@+ dup $ff and | dup "%d" .println
		checkc 2drop r> ) 2drop ;

:rdata | stack nro -- stack
	toklend 
	( 1? 1- >r
		@+ dup $ff and 
		2 5 in? ( overdire )
		2drop r> ) 2drop ;
		
:datacode | dc word -- dc
	dup @ 1 and? ( drop rdata ; ) drop rcode ;

:pass3	
	cntdef 1-
	nro>dic +call!
	here !+
	( here >? | diccalls
		8 - dup @ datacode ) drop ;	

|-------------------------------------------
| pass 4 - static stack analisis
#usod
#deltad
#deltar
#cntfin
#pano		| anonima
#cano
#finlist * 800  | 100 ;
#lastdircode
#exunk	| 1 if the word has an ex with unknown stack effect
#doubt	| 1 if the word calls a word whose stack effect is not reliable
#wdoubt * $10000	| for each word of the dictionary : its effect is not reliable
#prevtok		| number of the token before : 7 = ;  11 = ]  3 = 'word
#bdepth * 512	| stack depth at each open (
#bdepth> 'bdepth
#bif * 128	| 1 : the ( at this level follows a conditional
#cuse #cdel		| use and delta of the last [ ]
#pend			| warnings of this word : 1 << ( type - 1 )
#regA #regB	| lastdircode saved by >a >b
#selfdic
#selfn			| calls to the word itself in the current path
#bself * 512	| selfn at each open ( or [
#bself> 'bself
#finself * 100	| 1 : the path of this ; calls the word itself
#recok			| 1 : recursive word with a path without recursion
#ntk			| address of the token after the current one
#ppos * 128		| source position of the first cause , by warning type
#bpos * 512		| position of each open (
#rr				| R depth for the warnings : continuations don't count
#brs * 128		| rr at each open (
#bxr * 128		| rr when the block is left
#rstk * 512		| rr saved by each [
#rstk> 'rstk
#finpos * 400	| position of each ;

:tkpos | -- pos ; position in src of the current token
	ntk 8 - @ 40 >>> ;

:setpend | pos type -- ; the first cause of each type in the word
	1 over 1- << pend and? ( 3drop ; )
	pend or 'pend !
	3 << 'ppos + ! ;
#fmtn			| values asked by the format string that the word returns
#wfmt * $10000	| the same , by number of word
#nosig			| 1 : calls a word without static signature
#wnosig * $10000	| 1 : recursive word whose ; disagree , no static signature

|------------------------------------------
| ORIGIN of each stack cell , to know which code an ex runs
| cell : data<<8 | kind . 0 unknown , 1 'word , 2 [ ] , 3 'var , 4 var @
| 5 'table + , 6 table @ , 7 parameter n
#ov * 256		| cells above the inputs
#ovn #opar		| cells , parameters already taken
#olost			| 1 : depth unknown , a pop is not a parameter
#oA #oB			| origins in the registers A B
#obk * 4608		| 16 frames of ( ovn opar olost , 32 cells )
#obkn
#oa #ob #oc #od
#unpr			| 1 : the word ( or a called one ) runs an unknown vector
#wunpr * $10000

:wunpr> | dic -- adr
	dic - 4 >> 'wunpr + ;
::r3unproven? | dic -- 0/1
	wunpr> c@ ;

:o.reset
	0 'ovn ! 0 'opar ! 0 'olost ! 0 'oA ! 0 'oB ! 0 'obkn ! 0 'unpr ! ;
#vopen * $10000		| 1 : open , by number of word
#vwalk * $10000		| 1 : a pointer leaves this data , it can reach the next one
#vpair * 32768		| var<<32 | code
#npair
#vround				| 0 : the signatures are not ready
#exres #exuse #exdel	| the ex that is running has a known effect
#pv #pt #pn			| prescan : var , tokens left , previous token

::resetinfo | --
	0 'flag !
	'sst 'sst> !		| stack
	0 'pano ! 0 'cano ! 0 'cntfin !
	0 'usoD ! 0 'deltaD ! 0 'deltaR ! -1 'lastdircode ! 0 'exunk ! 0 'doubt ! -1 'prevtok ! 0 'pend ! 'bdepth 'bdepth> ! 0 'rr ! 'rstk 'rstk> ! -1 'regA ! -1 'regB !
	0 'selfn ! 'bself 'bself> ! 0 'nosig ! 0 'fmtn ! 0 'exres ! o.reset ;

:pushvar
	deltaD $ff and 8 << 
	usoD $ff and or 8 << 
	deltaR $ff and or
	sst! ;

:popvar
	sst@ 
	dup 56 << 56 >> 'deltaR !
	dup 8 >> $ff and 'usoD ! 
	40 << 56 >> 'deltaD ! ;

:popblk	| end of ( ) block: restore stack delta but KEEP the max stack use seen inside
	sst@ 
	dup 56 << 56 >> 'deltaR !
	dup 8 >> $ff and usoD max 'usoD ! 
	40 << 56 >> 'deltaD ! ;

:dropvar
	sst> 'sst =? ( drop ; ) drop
	sst@ drop ;

|------------------------------------------
| cantidad de pila usada en formato print "%d.."
#controc ( 1  1  1  1  1  0  1  1  1  1  1  1  1  1  0  1 )	| as ,emit : %% and %. take nothing , %m takes one

:is25
	$25 <>? ( drop ; ) drop
	c@+ $f and 'controc + c@
	rot + swap
	;

:strusestack | "" -- n
	0 swap ( c@+ 1?
		34 =? ( drop c@+ 34 <>? ( 2drop ; ) )
		is25 ) 2drop ;
		
|------------		
:.blit 
:.lit
:.data 
	drop
	;
:.adata 
	8 >> $ffffff and 'lastdircode ! ;	| last address pushed (var or code), used by ex
	
:wdoubt> | dic -- adr
	dic - 4 >> 'wdoubt + ;

:inherit | dic -- dic ; the doubt of a called word passes to this one ( only for the warnings )
	dup wdoubt> c@ 1? ( 1 'doubt ! ) drop ;

:fmtret | n -- n' ; a format followed by ; is not used here : the word returns it
	ntk @ $ff and 7 <>? ( drop ; ) drop
	fmtn max 'fmtn ! 0 ;

:fmtuse | n -- ; values that a returned format will ask for
	0? ( drop ; )
	deltaD over - neg 0 max usoD max 'usoD !
	neg 'deltaD +! ;

:fmtcall | dic -- ; a call to a word that returns a format
	dic - 4 >> 'wfmt + c@
	ntk @ $ff and 7 =? ( drop fmtn max 'fmtn ! ; ) drop	| returned again
	fmtuse ;

:.code 
	|dup 8 - @
	tok>dic inherit
	selfdic =? ( 1 'selfn +! )
	dup dic - 4 >> 'wnosig + c@ 1? ( 1 'nosig ! ) drop
	dup @ 8 >> $ff and flag or 'flag !	| copy flags2 from called word
	dup 8 + @ 							| get info2 from word
	dup $ff and deltaD swap - neg 0 max usoD max 'usoD !
	48 << 56 >> 'deltaD +!
	fmtcall ;							| a returned format is used here
	
:.acode 
	|dup 8 - @ 
	8 >> $ffffff and 'lastdircode ! ;
	
:.str
 	|dup 8 - @ 
	8 >> $ffffffff and strm + | string
|	dup .write .cr
	strusestack fmtret
	deltaD over - neg 0 max usoD max 'usoD !
	neg 'deltaD +!
	;
:.;
	rr 1? ( tkpos 8 setpend ) drop
	tkpos cntfin 2 << 'finpos + d!
	pano 1? ( 2drop ; ) 2drop
	deltaD $ff and 8 << 
	usoD $ff and or 8 << 
	deltaR $ff and or
	cntfin 3 << 'finlist + !
	selfn 'finself cntfin + c!
	1 'cntfin +! ;
:pushself	selfn bself> d!+ 'bself> ! ;
:popself	bself> 'bself =? ( drop ; ) 4 - dup 'bself> ! d@ 'selfn ! ;

:.(
	drop
	pushself
	0 prevtok 13 >=? ( 25 <=? ( nip 1 swap ) ) drop
	bdepth> 'bdepth - 2 >> 'bif + c!
	tkpos bdepth> 'bdepth - 'bpos + d!
	rr bdepth> 'bdepth - 2 >> 'brs + c!
	rr bdepth> 'bdepth - 2 >> 'bxr + c!
	deltaD bdepth> d!+ 'bdepth> !
	pushvar ;

| a block must leave the depth it had at the ( , except when it ends with ;
:chkblock | --
	bdepth> 'bdepth =? ( drop ; ) 4 - dup 'bdepth> ! d@
	prevtok 7 =? ( 2drop ; ) drop
	deltaD =? ( drop ; ) drop
	tkpos 2 setpend ;

| a ( ) block that goes on must leave R as it was at the (
:chkblockR | --
	bdepth> 'bdepth =? ( drop ; ) 'bdepth - 2 >> 1-
	prevtok 7 <>? (
		over 'brs + c@ rr <>? ( tkpos 8 setpend ) drop ) drop
	'bxr + c@ 'rr ! ;

:inloop? | -- 0/1 ; some outer block is a loop
	0 bdepth> 'bdepth - 2 >> 1-
	( 1? 1- dup 'bif + c@ 0? ( rot drop 1 -rot ) drop ) drop ;

:chkempty | --
	prevtok 8 <>? ( drop ; ) drop
	inloop? 1? ( tkpos 10 setpend ) drop ;

:chkcond | tok -- ; a block that is not a loop needs a conditional before its (
	8 >> $ffffff and 1? ( drop ; ) drop
	bdepth> 'bdepth =? ( drop ; ) 'bdepth - 2 >> 1- 'bif + c@ 1? ( drop ; ) drop
	bdepth> 'bdepth - 4 - 'bpos + d@ 7 setpend ;

:.)
	chkcond
	chkempty
	chkblockR
	chkblock
	popself
	popblk ;
:.[
	drop
	pushself
	pushvar 1 'pano +! 1 'cano +!
	0 'usoD ! 0 'deltaD !
	rr rstk> d!+ 'rstk> ! 0 'rr ! ;		| measure the anonymous word alone
:.]
	drop
	popself
	usoD 'cuse ! deltaD 1- 'cdel !	| the ] itself counts the address it pushes
	rstk> 'rstk >? ( 4 - dup d@ 'rr ! dup 'rstk> ! ) drop
	popvar -1 'pano +! 1 'deltad +! ; | push adr

| a continuation ( pushed with >r ) must take one cell at most and leave the same
:badcont | use delta --
	1? ( 2drop tkpos 3 setpend ; ) drop
	1 >? ( tkpos 3 setpend ) drop ;

:chkcont | -- ; the token is >r
	prevtok
	11 =? ( drop -1 'rr +! cuse cdel badcont ; )
	3 <>? ( drop ; ) drop
	lastdircode -? ( drop ; ) nro>dic
	dup @ 1 and? ( 2drop ; ) drop	| a variable
	-1 'rr +!
	8 + @ dup $ff and swap 48 << 56 >> badcont ;
:.??
	dup 8 >> $ffffffff and 0? ( tkpos 11 setpend ) drop	| no jump : no ( ) uses it
	24 << 32 >> over + 8 - 		| go to )
	@ 8 >> $ffffff and 0? ( drop ; ) drop	| IF -> do nothing
	bdepth> 'bdepth >? ( rr over 'bdepth - 2 >> 1- 'bxr + c! ) drop
	dropvar pushvar ; 						| WHILE -> copy stack
##exstrict 0	| 1: error when the vectors of an ex table have different stack delta
#vuse #vdel #vcnt #vbad #curdic

|---- warnings : they do not stop the compilation
| one qword for each : ( address of the word in the dictionary << 8 ) | type
|   type 1 = the ; of the word leave different stack
|   type 2 = a ( ) block changes the stack depth
|   type 3 = a continuation ( >r ) changes the stack
|   type 4 = the boot ( : ) leaves values on the stack
|   type 5 = the boot takes values from an empty stack
|   type 6 = a literal number is used as address by @ or ! (and variants)
|   type 7 = a ( ) block that is not a loop and does not follow a conditional
##cntwarn
|   type 8 = the return stack is unbalanced ( at a ; or at the ) of a block )
|   type 10 = an empty ( ) inside a loop
|   type 11 = a conditional without a ( ) block
|   type 12 = a definition with the name of a base word : it can't be called
##warns * 2048
##warnpos * 2048	| position in src of each warning

:addwarn | type -- ; one for each word and type
	cntwarn 255 >? ( 2drop ; ) drop
	dup 3 << 'ppos + @ cntwarn 3 << 'warnpos + !
	curdic 8 << or
	cntwarn
	1? ( dup 1- 3 << 'warns + @ pick2 =? ( 3drop ; ) drop )
	3 << 'warns + !
	1 'cntwarn +! ;

::r3warnmsg | type -- str
	6 =? ( drop "a literal number is used as a memory address" ; )
	7 =? ( drop "a ( ) block without a conditional" ; )
	4 =? ( drop "the boot leaves values on the stack" ; )
	5 =? ( drop "the boot takes values from an empty stack" ; )
	8 =? ( drop "the return stack is unbalanced" ; )
	10 =? ( drop "an empty ( ) inside a loop" ; )
	11 =? ( drop "a conditional without a ( ) block" ; )
	12 =? ( drop "redefines a base word, it can't be called" ; )
	2 =? ( drop "a ( ) block changes the stack depth" ; )
	3 =? ( drop "the continuation changes the stack" ; )
	drop "its ; leave different stack" ;

::r3boot? | dic -- 0/1 ; the word is a boot ( : alone )
	@ 40 >>> src + c@+ $3a <>? ( 2drop 0 ; ) drop
	c@ $ff and 33 <? ( drop 1 ; ) drop 0 ;

::r3wordname | dic -- str ; name of the word for a message
	dup r3boot? 1? ( 2drop "boot" ; ) drop @ dic>name ;

:chkboot | -- ; the boot starts and ends with an empty stack
	curdic r3boot? 0? ( drop ; ) drop
	usoD 1? ( 5 addwarn ) drop
	tkpos 32 'ppos + !		| type 4 : at the last token
	deltaD 0 >? ( 4 addwarn ) drop ;

:vecinfo | tok --	; stack effect of one vector of the table
	dup $ff and 3 <>? ( 2drop ; ) drop	| only code addresses
	8 >> $ffffff and nro>dic
	dup @ 1 and? ( 2drop ; ) drop
	inherit
	8 + @
	dup $ff and vuse max 'vuse !	| use: the max of all
	48 << 56 >>						| delta
	vcnt 0? ( drop 'vdel ! 1 'vcnt ! ; ) drop
	vdel <>? ( 1 'vbad !
		exstrict 1? ( curdic @ dic>name "ex: vectors with different stack delta" error! ) drop )
	drop ;

:exdata | dic --	; 'table @ ex: all vectors of the table must have the same effect
	0 'vuse ! 0 'vcnt ! 0 'vbad !
	toklend ( 1? 1- swap @+ vecinfo swap ) 2drop
	vcnt 0? ( drop 1 'exunk ! ; ) drop	| no vectors (runtime var): unknown
	vbad 1? ( drop 1 'exunk ! ; ) drop	| vectors differ: unknown
	vuse deltaD swap - neg 0 max usoD max 'usoD !
	vdel 'deltaD +! ;

:.ex
	drop
	exres 1? ( drop 0 'exres !
		exuse deltaD swap - neg 0 max usoD max 'usoD !
		exdel 'deltaD +!
		-1 'lastdircode ! ; ) drop
	lastdircode -? ( drop 1 'exunk ! ; ) nro>dic
	-1 'lastdircode !	| consumed
	dup @ 1 and? ( drop exdata ; ) drop
	inherit
	8 + @
	dup $ff and deltaD swap - neg 0 max usoD max 'usoD !
	48 << 56 >> 'deltaD +!
	;
	
#toklis 
.blit .lit .code .acode .data .adata .str
.; .( .) .[ .] 
.EX .?? .?? .?? .?? 
.?? .?? .?? .?? .?? .?? .?? .?? .?? 

|------------------------------------------
:debuginfo
|	usoD deltaD " d:%d u:%d " .print
	dup $ff and |dup "%h<" .print
	6 >? ( dup 7 - basename .print ) drop
	;
	
::r3nosig? | dic -- 0/1
	dic - 4 >> 'wnosig + c@ ;

:o.lose
	0 'ovn ! 1 'olost ! ;
:o.push | v --
	ovn 31 >? ( drop o.lose 0 ) 3 << 'ov + ! 1 'ovn +! ;
:o.pop | -- v
	ovn 0? ( drop olost 1? ( drop 0 ; ) drop opar 8 << 7 or 1 'opar +! ; )
	1- dup 'ovn ! 3 << 'ov + @ ;
:o.effect | use delta -- ; unknown results
	over + swap ( 1? 1- o.pop drop ) drop
	( 1? 1- 0 o.push ) drop ;

:o.frame | -- adr
	obkn 288 * 'obk + ;
:o.save
	obkn 15 >? ( drop 1 'obkn +! ; ) drop
	ovn o.frame !+ opar swap !+ olost swap !+ 'ov 32 move
	1 'obkn +! ;
:o.restore
	o.frame @+ 'ovn ! @+ 'opar ! @+ 'olost ! 'ov swap 32 move ;
:o.merge1 | i --
	dup 3 << 'ov + @ over 3 << o.frame + 24 + @ <>? ( 0 pick2 3 << 'ov + ! ) 2drop ;
:o.merge
	ovn o.frame @ <>? ( drop o.lose ; ) drop
	opar o.frame 8 + @ <>? ( drop o.lose ; ) drop
	0 ( ovn <? dup o.merge1 1+ ) drop ;
:o.close | -- ; )
	obkn 0? ( drop o.lose ; ) 1- dup 'obkn !
	15 >? ( drop o.lose ; ) drop
	prevtok 7 =? ( drop o.restore ; ) drop	| the block ends with ; : only the skip path follows
	o.merge ;
:o.open | -- ; ( : a loop forgets all
	o.save
	prevtok 13 25 in? ( drop ; ) drop
	0 ( ovn <? 0 over 3 << 'ov + ! 1+ ) drop 0 'oA ! 0 'oB ! ;

:o.deref | kind -- ; @
	o.pop dup $ff and
	3 =? ( drop 8 >> 8 << 4 or o.push ; )
	5 =? ( drop 8 >> 8 << 6 or o.push ; )
	2drop 0 o.push ;
:o.add
	o.pop o.pop
	dup $ff and 3 =? ( drop nip 8 >> 8 << 5 or o.push ; ) 5 =? ( drop nip o.push ; ) drop drop
	dup $ff and 3 =? ( drop 8 >> 8 << 5 or o.push ; ) 5 =? ( drop o.push ; ) 2drop
	0 o.push ;

|------------------------------------------
| VECTORS kept in variables and tables
| closed : only 'word or 0 is ever stored and the address never leaves
:v.open | nro --
	1 swap 'vopen + c! ;
:v.walk | nro --
	dup v.open 1 swap 'vwalk + c! ;
:v.cand | var code --
	npair 4095 >? ( 2drop v.open ; ) drop
	swap 32 << or npair 3 << 'vpair + ! 1 'npair +! ;
:tok0? | tok -- 0/1 ; literal zero
	dup $ff and 1 >? ( 2drop 0 ; ) drop
	40 >>> src + str>anro nip 0? ( drop 1 ; ) drop 0 ;

:scandata1 | tok --
	dup $ff and
	3 =? ( drop 8 >> $ffffff and pv swap v.cand ; )
	5 =? ( drop 8 >> $ffffff and v.walk pv v.open ; )
	drop tok0? 1? ( drop ; ) drop pv v.open ;

:nexttok | adr n -- tok ; the token n places ahead , 0 at the end
	pt >=? ( 2drop 0 ; ) 3 << + @ ;

:scanadr | adr tok -- adr ; 'var : what is done with it ?
	8 >> $ffffff and 'pv !
	dup 0 nexttok $ff and
	73 =? ( drop ; )					| 'v @
	49 =? ( drop dup 1 nexttok $ff and 73 =? ( drop ; ) drop pv v.walk ; )	| 'v + @
	81 <>? ( drop pv v.walk ; ) drop	| not a store : the address leaves
	pn -? ( drop pv v.open ; )
	dup $ff and 3 =? ( drop 8 >> $ffffff and pv swap v.cand ; ) drop
	tok0? 1? ( drop ; ) drop pv v.open ;

:chkadr | adr tok -- adr tok
	dup $ff and 5 <>? ( drop ; ) drop
	swap over scanadr swap ;

:scancode | dic --
	-1 'pn !
	toklen 'pt !			| adr
	( pt 1? drop
		@+ -1 'pt +!		| adr' tok
		chkadr
		'pn ! ) 2drop ;

:scandic | nro --
	dup nro>dic dup @ 1 and? ( drop swap 'pv ! toklend ( 1? 1- swap @+ scandata1 swap ) 2drop ; ) drop
	nip scancode ;

:spread | nro -- ; data declared after a walked data can be written through it
	dup 'vwalk + c@ 0? ( 2drop ; ) drop
	1+ cntdef >=? ( drop ; )
	dup nro>dic @ 1 and? ( drop v.walk ; ) 2drop ;

:prescan
	0 'npair !
	0 ( cntdef <? 0 over 'vopen + c! 0 over 'vwalk + c! 1+ ) drop
	0 ( cntdef <? dup scandic 1+ ) drop
	0 ( cntdef <? dup spread 1+ ) drop ;

#vbadv #vcn
:vcand1 | code --
	nro>dic dup @ 1 and? ( 2drop 1 'vbadv ! ; ) drop
	dup r3nosig? over r3unproven? or over dic - 4 >> 'wfmt + c@ or 1? ( 2drop 1 'vbadv ! ; ) drop
	8 + @ dup $ff and exuse max 'exuse !
	48 << 56 >>
	vcn 0? ( drop 'exdel ! 1 'vcn ! ; ) drop
	exdel <>? ( 1 'vbadv ! ) drop ;

:vchk | var pair -- var
	dup 32 >> pick2 =? ( drop $ffffffff and vcand1 ; ) 2drop ;

:v.resolve | var -- 0/1
	vround 0? ( nip ; ) drop
	dup 'vopen + c@ 1? ( 2drop 0 ; ) drop
	0 'vbadv ! 0 'vcn ! 0 'exuse ! 0 'exdel !
	0 ( npair <?
		dup 3 << 'vpair + @ rot swap vchk swap
		1+ ) 2drop
	vcn 0? ( ; ) drop
	vbadv 1 xor ;

:o.exvar | cell -- ; vector read from a variable or a table
	8 >> v.resolve 0? ( drop 1 'unpr ! o.lose ; ) drop
	1 'exres !
	exuse exdel o.effect ;

:o.ex
	o.pop dup $ff and
	4 =? ( drop o.exvar ; ) 6 =? ( drop o.exvar ; )
	1 <>? ( 2drop 1 'unpr ! o.lose ; ) drop
	8 >> nro>dic
	dup r3nosig? over r3unproven? or over dic - 4 >> 'wfmt + c@ or 1? ( 2drop 1 'unpr ! o.lose ; ) drop
	dup dic - 4 >> 'lastdircode !	| the vector that really runs
	8 + @ dup $ff and swap 48 << 56 >> o.effect ;

:o.std | ntok --
	r3ainfo c@+ swap c@ o.effect ;

:o.cond | ntok -- ; a test drops its operands and keeps the value it tests
	r3ainfo 1+ c@ -? ( neg ( 1? 1- o.pop drop ) ) drop ;

:o.prim | ntok --
	26 =? ( drop o.pop dup o.push o.push ; )
	28 =? ( drop o.pop o.pop dup o.push swap o.push o.push ; )
	32 =? ( drop o.pop o.pop swap o.push o.push ; )
	33 =? ( drop o.pop o.pop drop o.push ; )
	34 =? ( drop o.pop 'oc ! o.pop 'ob ! o.pop 'oa ! ob o.push oc o.push oa o.push ; )
	35 =? ( drop o.pop 'oc ! o.pop 'ob ! o.pop 'oa ! oc o.push oa o.push ob o.push ; )
	36 =? ( drop o.pop 'ob ! o.pop 'oa ! oa o.push ob o.push oa o.push ob o.push ; )
	41 =? ( drop o.pop 'od ! o.pop 'oc ! o.pop 'ob ! o.pop 'oa ! oc o.push od o.push oa o.push ob o.push ; )
	49 =? ( drop o.add ; )
	73 =? ( drop o.deref ; )
	93 =? ( drop o.pop 'oA ! ; )
	94 =? ( drop oA o.push ; )
	108 =? ( drop o.pop 'oB ! ; )
	109 =? ( drop oB o.push ; )
	o.std ;

:o.drop | n --
	( 1? 1- o.pop drop ) drop ;
:o.fmtlit | n --
	ntk @ $ff and 7 =? ( 2drop ; ) drop o.drop ;
:o.fmtcall | dic --
	dic - 4 >> 'wfmt + c@ o.fmtlit ;

:o.tok | tok ntok --
	25 >? ( nip o.prim ; )
	13 >=? ( nip o.cond ; )
	0? ( 2drop 0 o.push ; )
	1 =? ( 2drop 0 o.push ; )
	4 =? ( drop 8 >> $ffffff and 8 << 4 or o.push ; )
	2 =? ( drop tok>dic dup r3unproven? 1? ( 1 'unpr ! ) drop dup 8 + @ dup $ff and swap 48 << 56 >> o.effect o.fmtcall ; )
	3 =? ( drop 8 >> $ffffff and 8 << 1 or o.push ; )
	5 =? ( drop 8 >> $ffffff and 8 << 3 or o.push ; )
	6 =? ( drop 8 >> $ffffffff and strm + strusestack o.fmtlit ; )
	nip
	8 =? ( drop o.open ; )
	9 =? ( drop o.close ; )
	10 =? ( drop o.save 0 'ovn ! 1 'olost ! ; )
	11 =? ( drop obkn 0? ( drop o.lose ; ) 1- 'obkn ! o.restore 2 o.push ; )
	12 =? ( drop o.ex ; )
	drop ;

:regtrack | ntok --	; follow the vector address through the registers
	93 =? ( lastdircode 'regA ! -1 'lastdircode ! drop ; )	| >A
	94 =? ( regA 'lastdircode ! drop ; )						| A>
	108 =? ( lastdircode 'regB ! -1 'lastdircode ! drop ; )	| >B
	109 =? ( regB 'lastdircode ! drop ; )						| B>
	drop ;

:chkmem | ntok -- ntok ; 73 = @ ... 92 = D+! ; 0 1 = number
	73 <? ( ; ) 92 >? ( ; )
	prevtok -? ( drop ; ) 1 >? ( drop ; ) drop
	tkpos 6 setpend ;

::tokeninfo | tok --
|	debuginfo
	dup $ff and | tok ntok
	dup r3ainfo
	c@+ deltaD swap - neg 0 max usoD max 'usoD !
	c@+ 'deltaD +!
	c@+ dup 'deltaR +! 'rr +!
	c@ $ff and flag or 'flag !
|	usoD deltaD " d:%d u:%d " .println
	chkmem
	2dup o.tok
	42 =? ( chkcont )			| >r
	dup >r
	25 >? ( nip regtrack r> 'prevtok ! ; )
	3 << 'toklis + @ ex
	r> 'prevtok ! ;

#finm

:chkfin | --	; every ; of the word must leave the same stack movement
	cntfin 2 <? ( drop ; ) drop
	exunk doubt or 1? ( drop ; ) drop		| ex with unknown effect , here or in a called word : can't compare
	recok 0? ( drop curdic @ $20 and? ( drop ; ) ) drop	| recursive without a base path: unknown
	'finlist @ $ff0000 and 'finm !	| deltaD (use may differ , R has its own warning)
	'finlist 8 + cntfin 1- ( 1? 1- swap
		@+ $ff0000 and finm <>? ( 
			over 'finlist - 3 >> 1- 2 << 'finpos + d@ 'ppos 8 + !
			1 addwarn ) drop
		swap ) 2drop ;

:walk | dic --
	dup 'selfdic ! toklen ( 1? 1- swap
		@+ over 'ntk ! tokeninfo
		usoD 1? ( tkpos 5 setpend ) drop
		swap ) 2drop ;

:basefin | -- adr/0 ; the first ; reached without calling the word itself
	0 ( cntfin <?
		'finself over + c@ 0? ( drop 3 << 'finlist + ; ) drop
		1+ ) drop 0 ;

:sig! | dic sig -- dic ; store use and delta of the word
	over 8 + dup @ $ffff nand rot or swap ! ;

:walksig | dic sig -- dic ; walk again, the word has this effect in its own calls
	sig! resetinfo dup walk
	0 sig! ;

:recchk | dic -- dic ; every ; must give the delta of the base one
	0 ( cntfin <?
		'finlist over 3 << + @ basefin @ xor $ff0000 and 1? ( pick2 dic - 4 >> 'wnosig + 1 swap c! ) drop
		1+ ) drop ;

:recfix | dic -- dic
	dup dic - 4 >> 'wnosig + 0 swap c!
	0 'recok !
	curdic @ $20 nand? ( drop ; ) drop
	basefin 0? ( drop ; )
	1 'recok !
	@ 8 >> $ffff and walksig
	| a deeper use found in the second walk: once more
	basefin @ 8 >> $ffff and
	dup $ff and usoD <? ( drop $ff00 and usoD $ff and or walksig ; )
	2drop ;

:anacode | dic --
	|dup @ dic>name "%w" .println
	resetinfo
	dup 'curdic !
	0 over wdoubt> c!
	dup dic - 4 >> 'wfmt + 0 swap c!
	0 over wunpr> c!
	dup walk
	recfix
	fmtn curdic dic - 4 >> 'wfmt + c!
	recok curdic @ $20 nand? ( swap drop 1 swap ) drop
	cntfin 0? ( swap drop 0 swap ) drop
	1? ( swap recchk swap ) drop
	nosig 1? ( over dic - 4 >> 'wnosig + 1 swap c! ) drop
	unpr curdic wunpr> c!
	chkfin
	exunk doubt or curdic @ $20 and or 0? (
		pend 2 and? ( 2 addwarn ) 4 and? ( 3 addwarn ) drop
		chkboot
		) drop
	exunk doubt or curdic wdoubt> c!
	pend 32 and? ( 6 addwarn ) 64 and? ( 7 addwarn ) drop
	pend 128 and? ( 8 addwarn ) 512 and? ( 10 addwarn ) 1024 and? ( 11 addwarn ) drop
|	usoD deltaD " d:%d u:%d " .println .cr
	| store in dic
	flag 8 << 'flag !
	deltar 1? ( $08 'flag +! ) drop	| unbalanced R
	flag over @ or over !	| store flags2

	usod $ff and deltad $ff and 8 << or
	swap 8 + dup @ $ffff nand rot or swap ! | store stackmov
	;
	
::wwinfo	
	deltaD $ff and 8 << 
	usoD $ff and or 8 << 
	deltaR $ff and or 
	sst> 'sst - 2 >> $ff and 32 << or
	;
	
:resetinfod | --
	;
	
:anadata | dic --
	resetinfod
	drop
	;
	
:chkbase | dic -- dic
	dup r3boot? 1? ( drop ; ) drop
	dup @ 40 >>> src + dup c@ $ff and 33 <? ( 2drop ; ) drop ?base 0? ( drop ; ) drop
	dup 'curdic !
	dup @ 40 >>> 'ppos 96 + !
	12 addwarn ;

:StaticStackAnalisis
	chkbase
	dup @ 1 and? ( drop anadata ; ) drop anacode ;
	
:sighash | -- h ; signatures and marks of all the words
	0 0 ( cntdef <?
		dup nro>dic dup 8 + @ $ffff and swap dup r3unproven? swap r3nosig? 2* or 16 << or
		pick2 31 * + rot drop swap
		1+ ) drop ;

:pass4once
	0 'cntwarn !
	0 ( cntdef <?
	|dup "%d" .println 
		dup nro>dic 
	|	dup @ dic>name "%w" .println
		StaticStackAnalisis
		1+ ) drop ;

#lasth
:pass4 | -- ; repeat until the signatures don't change
	prescan
	0 'vround ! pass4once
	npair 0? ( drop ; ) drop
	sighash 'lasth !
	1 ( 5 <?
		dup 'vround ! pass4once
		sighash lasth =? ( 2drop ; ) 'lasth !
		1+ ) drop
	0 'vround ! pass4once pass4once ;	| no fixed point : leave the vectors unknown
	
|-------------------------------------------
::r3loadmem | mem 'filename --
|-------------------------------------------
	empty mark | reuse mem (need 1 mark) CAUTION
	0 0 error!
	0 'cntwarn !
	dup 'filename strcpy
	'r3path strpath
	'src !
	'inc 'inc> ! 
	
	'filename src includes drop | load includes
	error 1? ( drop ; ) drop
	pass1			| calc sizes
	makemem			| reserve mem
	pass2			| tokenize code
	error 1? ( drop ; ) drop	
|	cnttok cntdef "%d %d" .println	
	tok> tok - 3 >> 'cnttok !	| real token use
	dic> dic - 4 >> 'cntdef !	| real definition use
	inc> 'inc - 4 >> 'cntinc !
|	cnttok cntdef "%d %d" .println
	fmem> 'here !	| mark memory for vars
	pass3			| calc tree calls
	pass4
	;

::r3loadmemd | mem 'filename --
|-------------------------------------------
	empty mark | reuse mem (need 1 mark) CAUTION
	0 0 error!
	0 'cntwarn !
	dup 'filename strcpy
	'r3path strpath
	'src !
	'inc 'inc> ! 
	
	'filename src includes drop | load includes
	error 1? ( drop ; ) drop
	pass1			| calc sizes
	makemem			| reserve mem
	pass2			| tokenize code
	error 1? ( drop ; ) drop
|	cnttok cntdef "%d %d" .println	
	tok> tok - 3 >> 'cnttok !	| real token use
	dic> dic - 4 >> 'cntdef !	| real definition use
	inc> 'inc - 4 >> 'cntinc !
|	cnttok cntdef "%d %d" .println
	fmem> 'here !	| mark memory for vars	
	;
	
|-------------------------------------------
::r3load | 'filename --
|-------------------------------------------
	here dup 'src !
	over load 
	here =? ( "no source code" error! drop ; ) 
	0 swap c! 
	src only13 'here !
	mark | <<< reload includes from here CAUTION
	src swap r3loadmem
	;
	

|--------- info map
	
:countlines | adr -- line
	0 src ( pick2 <=? 
		>>crnext swap 1+ swap ) 
	drop nip ;
	
:onlywords
	dup @ 1 and? ( drop 16 + ; ) drop | variable no graba
	
	@+ countlines 1-
	,q				| fff -nro de linea
|	8 +
	@+ |swap @+ 
|	rot 32 << or 
	,q 				| info y mov<<32
	;
	
::r3tokeninfo
	mark
	dic< ( dic> <? | solo codigo principal
		onlywords ) drop

	"mem/infomap.db" savemem
	empty ;
	