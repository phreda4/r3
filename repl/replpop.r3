| replpop - autocomplete: candidates (commands, project, base and libraries), filter and accept
^repl/replhelp.r3
^repl/replfmt.r3
^repl/replbox.r3

##py 0

|---------------- autocompletado
#pwd * 128

##pn 0

##psel 0 ##poff 0

##nc 0

##ncap 0		| 1 = the list reached ncmax, the rest was not collected

#ncmax 1000

##recs 0

##ppool 0 #ppn 0	| names and effects of the project words (z.name uses a shared buffer)

#cp * 8000

##prw * 1536		| 6 rows of 256: name 0, lib 32, effect 96

#pq 0		| 1 = the word starts with ' : the search skips it, accept keeps it

##pnw 16		| width of the name column

#pv 0 #pold 0	| pv = cp holds all the candidates of pprev

#ppq 0

#pprev * 128

#acc * 160

#plib "project"

#phelp "defined in the project"

| candidato = 4 qwords: kind(0 comando/proyecto: eff = args, 1 palabra: eff = efecto) eff libreria nombre
:cadd | name lib eff kind -- ; chelp = its help (kind 1: the line of mhelp.txt, kind 0: the description)
	nc ncmax >=? ( 1 'ncap ! 4drop drop ; ) drop
	nc 6 << recs + dup nc 3 << 'cp + !
	>a a!+ a!+ a!+ a!+ chelp a!+
	1 'nc +! ;

:q | -- 'str ; the text to search (without the ' of an address)
	'pwd pq + ;

:ctadd | e --
	q =pre 0? ( 2drop ; ) drop
	dup e.desc 'chelp !
	dup e.lib over e.arg 0 cadd ;

:gcmd | -- ; the commands (not after ')
	pq 1? ( drop ; ) drop
	'ctab ( dup c@ $ff and 1? drop dup ctadd e.next ) 2drop ;

:m.pre | -- stop
	q wpre 0? ( ; ) drop
	cw cl ce 1 cadd ncap ;

:r.name | rec -- "name"
	24 + @ ;

:r.lib | rec -- "lib"
	16 + @ ;

:r.help | rec -- 'line
	32 + @ ;

|--- text of the help (helptxt.r3: hw.eff hw.desc hw.effab)
:r.effs | rec dst -- ; the effect column: the one of the help, or the computed one
	over @ 0? ( drop swap 8 + @ swap 120 hw.cpy ; ) drop
	0 over c!
	over r.help 1? ( dup pick2 120 hw.eff ) drop
	dup c@ $ff and 1? ( 3drop ; ) drop
	swap 8 + @ hw.effab swap 120 hw.cpy ;

::seldesc | -- 'str ; what the selected word is
	psel 3 << 'cp + @ dup @ 0? ( drop r.help 0? ( drop "" ) ; ) drop
	r.help hw.desc ;

:rcmp | a b -- n ; shorter first (the exact one), then alphabetical
	over count nip over count nip
	- 0? ( drop cmpstr ; ) nip nip ;

:cgt | tmp j -- tmp j 0/1 ; cp[j-1] goes after tmp ?
	dup 0? ( ; ) drop
	dup 1- 3 << 'cp + @ r.name pick2 r.name rcmp
	0? ( drop 0 ; ) +? ( drop 1 ; ) drop 0 ;

:csort | --
	1 ( nc <?
		dup 3 << 'cp + @ over
		( cgt 1? drop
			dup 1- 3 << 'cp + @ over 3 << 'cp + !
			1- )
		drop 3 << 'cp + !
		1+ ) drop ;

:fillrow | k --
	dup 3 << 'cp + @ swap poff - 8 << 'prw +
	over r.name over 31 hw.cpy
	over r.lib over 32 + 63 hw.cpy
	96 + r.effs ;

:peff | kind name -- 'str ; the stack effect of a project word
	swap 2 =? ( 2drop "data" ; ) drop
	m.find -? ( drop "" ; )
	m.eff hw.effab ;

:zadd | i -- ; a definition of the project that starts with the text
	nc ncmax >=? ( 2drop 1 'ncap ! ; ) drop
	dup z.kind 3 >=? ( 2drop ; ) drop
	dup z.name q =pre 0? ( 3drop ; ) drop
	ppn 7 << ppool + swap over strcpy		| i slot
	1 'ppn +!
	over z.kind over peff over 64 + strcpy
	'phelp 'chelp !
	nip dup 'plib swap 64 + 0 cadd ;

:gproj | -- ; the code and data zones of the project
	m.ready z.build 0 'ppn !
	0 ( zn <? dup zadd 1+ ) drop ;

:gather | --
	0 'nc ! 0 'ncap !
	ab[ gcmd gproj 'm.pre scanwords drop ]ba		| cadd uses A: only gather calls it
	csort ;

:hide? | -- 1/0 ; palabras de 1 letra no abren popup (salvo / y .)
	q 1+ c@ $ff and 1? ( drop 0 ; ) drop
	q c@ $ff and $2f =? ( drop 0 ; ) $2e =? ( drop 0 ; ) drop 1 ;

:refill | -- ; llena las filas visibles desde poff
	0 ( pn <? dup poff + fillrow 1+ ) drop ;

::selvis | -- ; mantiene psel dentro de la ventana
	psel poff <? ( psel 'poff ! ) drop
	psel poff pn + >=? ( psel pn - 1+ 'poff ! ) drop
	refill ;

#pwmax 100

:incom? | -- 0/1 ; the cursor is in a comment or in a string
	bxc 0? ( ; ) drop
	bxc 1- 'ba + c@ $ff and
	1 =? ( drop 1 ; ) 2 =? ( drop 1 ; ) drop 0 ;

:namew | -- ; the name column fits the longest name
	10 0 ( nc <? dup 3 << 'cp + @ r.name count nip rot max swap 1+ ) drop
	31 min 'pnw ! ;

:keepone | k rec -- k' ; the record stays if its name has the text; k = records kept
	dup r.name q =pre nip 0? ( 2drop ; ) drop
	over 3 << 'cp + ! 1+ ;

:refilter | -- ; the list of the previous text, only the ones that still match
	0 0 ( nc <? dup 3 << 'cp + @ rot swap keepone swap 1+ ) drop 'nc ! ;

:cached? | -- 0/1 ; the list of the previous text has all the candidates of this one
	pold 0? ( ; ) drop
	ncap 1? ( drop 0 ; ) drop
	ppq pq <>? ( drop 0 ; ) drop
	q 'pprev =pre nip ;

:getlist | --
	cached? 1? ( drop refilter ; ) drop		| filtering keeps the order
	gather ;

:setq | -- ; pq = 1 if the word starts with '
	0 'pq !
	'pwd c@ $ff and $27 =? ( 1 'pq ! ) drop ;

::popup! | --
	pv 'pold ! 0 'pv !
	0 'pn ! 0 'psel ! 0 'poff !
	bx.color incom? 1? ( drop ; ) drop
	bx.word dup bxc swap - pwmax >? ( 2drop ; ) drop
	ab[ 'pwd >a ( bxc <? dup 'bx + c@ ca!+ 1+ ) drop 0 ca! ]ba
	'pwd c@ 0? ( drop ; ) drop
	setq
	q c@ 0? ( drop ; ) drop
	q isNro 1? ( drop ; ) drop
	hide? 1? ( drop ; ) drop
	getlist
	q 'pprev strcpy pq 'ppq ! 1 'pv !
	namew
	nc 6 min py 1- 1 max min 'pn ! refill ;

::accept | --
	pn 0? ( drop ; ) drop
	psel poff - 8 << 'prw +
	pq 0? ( drop bx.accept ; ) drop
	'acc 1+ strcpy $27 'acc c! 'acc bx.accept ;
