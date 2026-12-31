| r3 optimizer
| PHREDA 2024
| r3 to r3 optimizer translator
| plan:
|
| + one file, plain lib
| + remove unused words (after inline and fold of constants)
| + remove the vars that are only written (with their stores), see rounds and ,ST in r3opt
| + a lookup of a function (GetProcAddress, dlsym ...) whose result is not used goes away, see pureimp?
| + translate noname definitions (inline if they call the word that contains them)
| + target system: ##osgen (r3token), inline limit: ##inlinelenmax (r3opt)
|-----------------
^r3/lib/console.r3
^r3/util/utfg.r3
^r3/d4/r3token.r3
^r3/d4/r3plainopt.r3
^r3/d4/buildopt.r3
^r3/d4/blog.r3

#plainmsg * 128	| reason of the failure ( 0 = none )

|---------------------------------------- big buffers -> free memory
| #b * N (N >= bigbuf) --> #b , the boot stores in it MEM + offset
| 'b --> b     b --> b @     MEM --> MEM total +
| 'next used as the end of b --> MEM end +

##bigbuf 0			| min size to move a buffer (0 = no)
#bofs * $40000		| dword: offset+1 of a moved buffer (0 = not moved)
#bsiz * $40000		| dword: its size
#bref * $40000		| dword: n+1 if the var is  #v 'buffer(n)
#bkeep * $10000		| 1 = the data of other var needs the static address
#btot 0

:bofs@ | n -- ofs+1/0
	2 << 'bofs + d@ ;
:bref@ | n -- buf+1/0
	2 << 'bref + d@ ;
:tokn | tok -- n
	8 >> $ffffffff and ;

:endofs | n -- end ; end of the buffer before n
	1- dup bofs@ 1- swap 2 << 'bsiz + d@ + ;

:isend? | adr n -- 0/1 ; 'n (adr = next token) is the end of the buffer n-1
	0? ( nip ; )
	1- bofs@ 0? ( nip ; ) drop
	tokana> >=? ( drop 0 ; )
	@+ $ff and
	17 22 in? ( 2drop 1 ; )
	50 =? ( 2drop 1 ; )				| -
	1 >? ( 5 <>? ( 2drop 0 ; ) )	| only  lit -  or  'var -
	drop tokana> >=? ( drop 0 ; )
	@ $ff and 50 =? ( drop 1 ; ) drop 0 ;

:,pvadr | adr tok -- adr
	dup tokn pick2 over isend? 1? ( drop endofs nip "MEM $%h +" ,print ; ) drop
	bofs@ 1? ( drop tokn "w%h" ,print ; ) drop
	,tokenstrw ;

:,ptok | adr tok -- adr
	btot 0? ( drop ,tokenstrw ; ) drop
	dup $ff and
	134 =? ( 2drop btot "MEM $%h +" ,print ; )
	5 =? ( drop ,pvadr ; )
	4 =? ( drop dup ,tokenstrw tokn bofs@ 1? ( " @" ,s ) drop ; )
	drop ,tokenstrw ;

:,binit | -- ; reserve, first thing of the boot
	btot 0? ( drop ; ) drop
	0 ( cntdef <?
		dup bofs@ 1? ( 1- over swap " MEM $%h + 'w%h !" ,print dup ) drop
		1+ ) drop
	0 ( cntdef <?
		dup bref@ 1? ( 1- bofs@ 1- over swap " MEM $%h + 'w%h !" ,print dup ) drop
		1+ ) drop ;

|----------------------------------------
:dataw | n -- n
	dup 4 << dic + @ dic>name "| #%w " ,print ,cr	| info in plain
	dup "#w%h" ,print
	dup bofs@ 1? ( drop ,cr ; ) drop		| moved buffer
	dup bref@ 1? ( drop " 0" ,s ,cr ; ) drop	| set in the boot
	dup 4 << dic + toklend		| n tok len
	( 1? 1- swap ,sp 
		@+ ,tokenstrd
		swap ) 2drop 
	,cr ;

:,tokana | -- ; the tokens of the last analysis
	'tokana ( tokana> <? ,sp
		@+ ,ptok ) drop ,cr ;

|----------------------------------------	
:,anonw | token --
	dup @ 8 >> $ffffffff and 	| to idx
	dup ":a%h" ,print 
	3 << tok +				| to from
	wordanon				| analysis
	,tokana ;

#cnta
#cw			| word of collectanon
#anon * 800 | 100 anon max per word

:addanon | tokaddr -- ; save the ] token, if the anon is a word apart
	cw over anoninline? 1? ( 2drop ; ) drop	| it stays inline in the word
	cnta 100 <? ( 3 << 'anon + ! 1 'cnta +! ; ) 
	drop 1 'optovf !
	cw 4 << dic + @ dic>name "too many anonymous words in :%w (max 100)" sprint 'plainmsg strcpy drop ;

:collectanon | nro -- ; address of every ] token of the word in 'anon
	0 'cnta !
	dup 'cw !
	4 << dic + toklen 
	( 1? 1- swap @+ $ff and
		11 =? ( over 8 - addanon ) | ]
		drop swap ) 2drop ;

:withanon | nro --
	collectanon
	0 ( cnta <? 
		'anon over 3 << + @ ,anonw
		1+ ) drop ;
	
:codew | n -- n
	dup withanon
	dup 4 << dic + @ dic>name "| :%w | " ,print	| info in plain
	dup 4 << dic + 8 + @ ,mov ,cr
	dup ":w%h" ,print 
	dup wordanalysis
	,tokana ;

|---------------------------------------- PASS 2: dead words
| after optimization (inline, folded constants) mark only the words
| that are still referenced, starting from the boot word.
| 'mk 1 byte per definition, 'wq work list

#mk * $10000
#rd * $10000		| 1 byte per definition: var read or with its address used (in this round)
#esc * $10000		| the address of the var escapes (it is not only stored)
#stc * $10000		| stores to the var (0, 1, 2 = many)
#pic * $10000		| the var has a store  "name" GETPROC 'var !  with a name of the list of pureimp?
#wq * $40000
#wq> 'wq

:marked? | nro -- 0/1
	'mk + c@ ;

:pushw | nro -- ; mark and queue
	dup 'mk + c@ 1? ( 2drop ; ) drop
	dup 'mk + 1 swap c!
	wq> d!+ 'wq> ! ;

:rdset | nro -- ; the var is read, or its address is used
	'rd + 1 swap c! ;

:rd? | nro -- 0/1
	'rd + c@ ;

:nextst? | adr -- 0/1 ; the token in adr is a store ( ! C! W! D! +! C+! W+! D+! )
	tokana> >=? ( drop 0 ; )
	@ $ff and 81 84 in? ( drop 1 ; ) 89 92 in? ( drop 1 ; ) drop 0 ;

:escset | nro -- ; the address of the var escapes
	'esc + 1 swap c! ;

:stinc | nro -- ; one store more (2 = many)
	'stc + dup c@ 1+ 2 min swap c! ;

|--- imports that look for a function and have no effects: a call that does not use the result goes away
:pureimp? | str -- 0/1
	dup "SDL_GL_GetProcAddress" cmpstr 0? ( 2drop 1 ; ) drop
	dup "glXGetProcAddress" cmpstr 0? ( 2drop 1 ; ) drop
	dup "glXGetProcAddressARB" cmpstr 0? ( 2drop 1 ; ) drop
	dup "wglGetProcAddress" cmpstr 0? ( 2drop 1 ; ) drop
	dup "eglGetProcAddress" cmpstr 0? ( 2drop 1 ; ) drop
	dup "GetProcAddress" cmpstr 0? ( 2drop 1 ; ) drop
	dup "dlsym" cmpstr 0? ( 2drop 1 ; ) drop
	drop 0 ;

:gpimp? | adr -- 0/1 ; the tokens before  'var !  (adr = token after 'var) are  "name" GETPROC
	'tokana 24 + <? ( drop 0 ; )
	dup 16 - @ $ff and 136 <>? ( 2drop 0 ; ) drop
	dup 24 - @ dup $ff and 6 <>? ( 3drop 0 ; ) drop
	8 >> $ffffffff and strm + pureimp? nip ;

#sv

:scanvadr | adr tok -- ; the token after the .vadr tok is in adr
	8 >> $ffffffff and 'sv !
	dup nextst? 0? ( 2drop sv dup rdset escset ; ) drop
	sv stinc
	dup @ $ff and 81 <>? ( 2drop ; ) drop		| only a ! can be the init of the import
	gpimp? 1? ( 1 sv 'pic + c! ) drop ;

:scanrd | -- ; vars of tokana that are read (.var) or whose address is not only stored (.vadr)
	'tokana ( tokana> <? @+
		dup $ff and
		4 =? ( over 8 >> $ffffffff and rdset )
		5 =? ( pick2 pick2 scanvadr )
		2drop ) drop ;

:scanana | -- ; mark every word referenced by the tokens in tokana
	'tokana ( tokana> <? @+ 
		dup $ff and 2 5 in? ( over 8 >> $ffffffff and pushw ) 2drop ) drop
	scanrd ;

:markanon | token -- ; analyze the body of one anonymous word
	dup @ 8 >> $ffffffff and 3 << tok + 
	wordanon scanana ;

:markcode | nro --
	dup wordanalysis scanana
	collectanon
	0 ( cnta <? 
		'anon over 3 << + @ markanon
		1+ ) drop ;

:markdata | nro -- ; words/vars referenced from the init of a variable
	4 << dic + toklend 
	( 1? 1- swap @+ 
		dup $ff and 2 5 in? ( over 8 >> $ffffffff and pushw 4 >=? ( over 8 >> $ffffffff and dup rdset escset ) ) 2drop 
		swap ) 2drop ;

:markitem | nro --
	dup 4 << dic + @ 1 and? ( drop markdata ; ) 
	drop markcode ;

:markall | --
	0 ( cntdef <? dup 'mk + 0 swap c! dup 'rd + 0 swap c!
		dup 'esc + 0 swap c! dup 'stc + 0 swap c! dup 'pic + 0 swap c! 1+ ) drop
	'wq 'wq> !
	cntdef 1- pushw
	'wq ( wq> <? d@+ markitem ) drop ;

|--- dead vars: a var that is only written is removed with its stores (see ,ST in r3opt)
|--- every round marks with the current set ('deadv); the vars without reads join the set,
|--- the ones that are used or whose store can not be removed leave it for good. Until nothing changes.

#dchg #dn

:setd | v -- ; set the state of the var dn (the bit 8 stays)
	dn 'deadv + dup c@ 8 and rot or swap c! ;

:purei? | n -- 0/1 ; an import of a function with no effects: one store, the init, and its address does not escape
	dup 'pic + c@ 0? ( nip ; ) drop
	dup 'esc + c@ 1? ( 2drop 0 ; ) drop
	'stc + c@ 1 =? ( drop 1 ; ) drop 0 ;

:chkpure | n -- ; keep the bit 8 of the var as purei? says
	dup 'dn ! purei?
	dn 'deadv + c@ 3 >> 1 and =? ( drop ; ) drop
	dn 'deadv + dup c@ 8 xor swap c! 1 'dchg ! ;

:vardead | n -- ; state of a var after marking
	dup 'dn !
	'deadv + c@
	2 and? ( drop 4 setd 1 'dchg ! ; )					| a store can not be removed
	1 and? ( drop dn rd? 0? ( drop ; ) drop 4 setd 1 'dchg ! ; )	| dead var that is used
	5 and? ( drop ; )
	drop dn rd? 1? ( drop ; ) drop 1 setd 1 'dchg ! ;

:chkvar | n --
	dup marked? 0? ( 2drop ; ) drop
	dup 4 << dic + @ 1 and? ( drop dup chkpure vardead ; ) 2drop ;

:cleardead | --
	0 ( cntdef <? dup 'deadv + 0 swap c! 1+ ) drop ;

#nrnd 0

:rounds | -- ; marks for good (mk) with the final set of dead vars
	cleardead
	0 ( 64 <?
		dup 1+ 'nrnd !
		markall
		0 'dchg !
		0 ( cntdef <? dup chkvar 1+ ) drop
		dchg 0? ( 2drop ; ) drop
		1+ ) drop
	cleardead markall ;				| it does not settle: no dead vars

:ndead | -- n ; vars removed
	0 'dn !
	0 ( cntdef <? dup 'deadv + c@ 1 and? ( 1 'dn +! ) drop 1+ ) drop
	dn ;

|---------------------------------------- choose the buffers to move
:marked! | n -- ; (clear its entries)
	dup 2 << 'bofs + 0 swap d!
	dup 2 << 'bref + 0 swap d!
	'bkeep + 0 swap c! ;

:isvar? | n -- 0/1
	4 << dic + @ 1 and ;

:bufsize | n -- size/0 ; data is exactly  * number
	dup isvar? 0? ( nip ; ) drop
	4 << dic + toklend 2 <>? ( 2drop 0 ; ) drop
	@+ $ff and 6 <=? ( 2drop 0 ; )
	7 - basename "*" =s 0? ( nip ; ) drop
	@ dup $ff and
	0? ( drop 40 >>> src + str>anro nip ; )
	1 =? ( drop 8 >> ; )
	2drop 0 ;

:keepref | len tok -- len
	dup $ff and 2 <? ( 2drop ; ) 5 >? ( 2drop ; ) | len tok type
	rot 1 =? ( -rot 5 =? ( 2drop ; ) drop tokn 'bkeep + 1 swap c! ; )
	-rot drop tokn 'bkeep + 1 swap c! ;

:scanrefs | n -- ; which vars are referenced from the data of n
	dup marked? 0? ( 2drop ; ) drop
	dup isvar? 0? ( 2drop ; ) drop
	4 << dic + toklend | adr len
	dup >r ( 1? 1- swap @+ r@ swap keepref drop swap ) 2drop r> drop ;

:choose | n --
	dup marked? 0? ( 2drop ; ) drop
	dup bufsize 0? ( 2drop ; )
	bigbuf <? ( 2drop ; )
	over 'bkeep + c@ 1? ( 2drop "w%h: big buffer referenced in data, not moved" blog ; ) drop
	over 2 << 'bsiz + over swap d!
	btot 1+ pick2 2 << 'bofs + d!
	15 + -16 and 'btot +! drop ;

:setref | n -- ; #v 'buffer
	dup marked? 0? ( 2drop ; ) drop
	dup isvar? 0? ( 2drop ; ) drop
	dup 4 << dic + toklend 1 <>? ( 3drop ; ) drop
	@ dup $ff and 5 <>? ( 3drop ; ) drop
	tokn dup bofs@ 0? ( 3drop ; ) drop
	1+ swap 2 << 'bref + d! ;

:movebufs | --
	0 'btot !
	0 ( cntdef <? dup marked! 1+ ) drop
	bigbuf 0? ( drop ; ) drop
	0 ( cntdef <? dup scanrefs 1+ ) drop
	0 ( cntdef <? dup choose 1+ ) drop
	0 ( cntdef <? dup setref 1+ ) drop
	btot "big buffers: %d bytes moved to free memory" blog ;

:,everyword | n -- n
	dup marked? 0? ( drop ; ) drop
	dup 4 << dic + @ 1 and? ( drop dataw ; ) 
	drop codew ;
	
:generate
	0 ( cntdef 1- <? ,everyword 1+ )
	dup withanon 
	"|-----BOOT-----" ,s ,cr
	":" ,print 
	,binit
	wordanalysis ,tokana ;

|--------------------------------			
:showvar
	fmem> fmem -
	strm> strm - cntstr
	tok> tok - 3 >> cnttok
	dic> dic - 4 >> cntdef
	"def:%d (%d) tok:%d (%d) str:%d (%d) m:%d" blog ;

:nlive | -- n ; definitions that stay in plain.r3
	0 'dn !
	0 ( cntdef <? dup marked? 1? ( 1 'dn +! ) drop 1+ ) drop
	dn ;

:plainerr | -- str
	'plainmsg c@ 1? ( drop 'plainmsg ; ) drop
	"optimizer buffer overflow (word too long or too many big literals)" ;

|---------------------		
:saveopt | --
	error 1? ( drop ; ) drop
	cntdef $ffff >? ( drop 1 'optovf ! "ERROR: too many definitions (max 65535), plain.r3 not saved" blog.sum ; ) drop
	0 'optovf ! 0 'plainmsg c!
	rounds
	movebufs
	mark
	switchmem btot $fffff + 20 >> + "|MEM %d" ,print ,cr
	"| " ,s 'filename ,s ,cr
	"| r3 optimizer" ,s ,cr
	inlinelenmax "| inlinelenmax %d" ,print ,cr
	osgen bo.osname "| target %s" ,print ,cr
	
	generate
	optovf 1? ( drop empty plainerr "ERROR: %s, plain.r3 not saved" blog.sum ; ) drop
	nrnd "rounds of dead vars: %d" blog
	ndead nlive cntdef "defs %d -> %d  dead vars %d" blog.sum
	"mem/plain.r3" savemem
	empty			| free buffer
	;

::r3plain | str --
	dup "loading %s..." blog
	r3load
	error 1? ( "ERROR: %s" blog.sum ; ) drop
	"tokenized" blog
	deferwi | for opt and inline
	showvar 
	"generating..." blog
	saveopt
	optovf 0? ( "done" blog ) drop
	;
	
|--------------------- BOOT
: 	
	'filename "mem/menu.mem" load drop
	
	.cr
	.reset 
	"mem/plain" blog.start
	"Make plain.r3" blog
	|--- generation parameters: set by r3build in mem/build.mem
	|--- (or uncomment to change by hand)
	|1 'osgen !			| target: 0 WIN, 1 LIN, 2 MAC, 3 RPI, 4 HAI (default: this system)
	|7 'inlinelenmax !	| max tokens of a word to inline (default 7, 0 = no inline)
	|$3fff 'bigbuf !	| move buffers of this size or more to free memory (0 = no)
	osgen 'bo.target ! inlinelenmax 'bo.inline ! inlinebudget 'bo.budget ! fmtunroll 'bo.unroll !
	bo.load	| the defaults of this system, changed by mem/build.mem
	bo.target 'osgen ! bo.inline 'inlinelenmax ! bo.budget 'inlinebudget ! bo.unroll 'fmtunroll !
	bo.bigbuf 1? ( $3fff 'bigbuf ! ) drop
	osgen bo.osname "target: %s" blog
	inlinelenmax "inline: %d" blog
	inlinebudget "inline budget: x%d" blog
	fmtunroll "unroll formats: %d" blog
	bigbuf "big buffers: min %d (0 = no)" blog
	mark
	'filename r3plain
	blog.end
	cols .hline
	|.cr "press any key to continue..." .print waitkey	
	;