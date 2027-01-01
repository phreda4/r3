| Text Editor
| PHREDA 2025

^r3/util/tui.r3
^r3/lib/clipboard.r3
|^r3/lib/trace.r3

##filename * 1024
#hashfile 

#nlw		| ancho linea 0=hidden
#xlinea 0
##ylinea 0	| primera linea visible
#ycursor
#xcursor

#inisel		| inicio seleccion
#finsel		| fin seleccion

#scrini>	| comienzo de pantalla
#scrend>	| fin de pantalla

##fuente	| fuente editable
##fuente>	| cursor
##$fuente	| fin de texto

#undobuffer |'undobuffer
#undobuffer>
#undobuffer<	| tope valido de redo

#findpad * 128	|----- find text

#jstk * 256		|----- places to come back to: 32 offsets
#jname * 8192	| and the file of each one (256 bytes each)
#jn 0			| how many
#jtop * 256		| first line shown at each place (offset)
#postab * 8704	| last place of 32 files, newest first: name(256) cursor(8) top(8)
#cacheyl	| linea de scrini>, cache
#cachepi
#fwhole 0		| 1 = find only whole words (the find text is a word of the code)

::tupath= | a b -- 1/0 ; same file: the whole path (=s stops at the first blank)
	2dup = 0? ( nip nip ; ) drop swap = ;

:ubackc | adr -- adr' ; primer byte del caracter utf8, sin pasar de fuente
	utf8lead fuente max ;

|----- themes

##themeold ( 255 226 244 196 201 50 226 46 18 235 233 239 250 46 )
##themenew ( 255 228 241 204 135 44 220 114 17 232 235 239 216 208 )

#th 'themenew

::tuTheme! | 'theme -- ; 'themeold / 'themenew
	'th ! ;

::tcol | n -- col256 ; colors of the editor: 0 string 1 include 2 comment 3 definition 4 variable 5 address 6 number 7 word
	th + c@ $ff and ;

|----- select
:inselect | adr -- adr
	inisel finsel in? ( 8 tcol .bc ) ;
	
:atselect | adr -- addr
	inisel =? ( 8 tcol .bc ; ) 
	finsel =? ( fuente> =? ( 10 tcol .bc ; ) 9 tcol .bc ) ;

#1sel 

:rsel | p -- ; seleccion entre 1sel y p
	1sel over <? ( swap ) 'finsel ! 'inisel ! ;

:sela	| add to select 
	inisel 0? ( fuente> '1sel ! ) drop
	fuente> rsel ;

:sele | empty select
	0 dup 'inisel ! 'finsel ! ; 
	
|----- edit
#modo		| 0 = insertar, 1 = sobreescribir

:clearundo
	undobuffer dup 'undobuffer> ! 'undobuffer< ! ;

|---- un historial por archivo (8, se reusa el que hace mas que no se usa)
#ubase			| 8 buffers de 128kb
#utab * 256		| por buffer: undobuffer> undobuffer< hash-del-texto ultimo-uso
#unames * 2048	| y el archivo (256 bytes cada uno)
#ucur -1		| buffer en uso
#uclock #uold

:uslot | i -- adr
	5 << 'utab + ;

:uname | i -- adr
	8 << 'unames + ;

|---- undo/redo: cada registro es "en pos quitar ndel bytes y poner nins"
|  [pos:32][ndel:32][nins:32][bytes quitados][bytes puestos][cola:32]
|  cola = tamanio del registro | tipo << 24 | $80000000 si va unido al anterior
|  tipo 0 paso suelto  1 tecleo  2 back  3 del  (solo 1..3 se unen con su igual)
#unj			| 1 = no unir con el registro anterior (tras undo/redo)
#upos #udel #uins	| el registro en curso
#uadr #ukind #utail
#sa #sd #ss #sn		| parametros de splice

:cpos | -- pos ; offset del cursor
	fuente> fuente - ;

:tailmv | -- dst src cnt ; lo que sigue a lo quitado, con su 0
	sa sn + sa sd + $fuente over - 1+ ;

:movetail | --
	sn sd >? ( drop tailmv cmove> ; ) drop tailmv cmove ;

:splice | adr ndel src nins -- ; en adr quita ndel bytes y pone nins desde src
	'sn ! 'ss ! 'sd ! 'sa !
	movetail
	sa ss sn cmove
	sn sd - '$fuente +!
	sa cachepi <? ( 0 'cachepi ! ) drop ;

:urhead | rec --
	d@+ 'upos ! d@+ 'udel ! d@ 'uins ! ;

:recsize | rec -- size
	dup 4 + d@ swap 8 + d@ + 16 + ;

:undoroom | size -- ; descarta los registros mas viejos hasta que entre (size <= $20000)
	undobuffer ( undobuffer> over - pick2 + $20000 >? drop dup recsize + ) drop
	nip undobuffer =? ( drop ; )
	undobuffer over undobuffer> over - cmove
	undobuffer - neg 'undobuffer> +! ;

:jtype | rec -- flag ; sigue al texto del anterior y no es un espacio
	dup d@ swap 8 + d@ + upos <>? ( drop 0 ; ) drop
	uadr c@ $ff and 32 >? ( drop $80000000 ; ) drop 0 ;

:jkind | rec -- flag
	ukind
	1 =? ( drop jtype ; )
	2 =? ( drop d@ upos udel + =? ( drop $80000000 ; ) drop 0 ; )
	drop d@ upos =? ( drop $80000000 ; ) drop 0 ;

:joinflag | -- 0/$80000000
	unj 1? ( drop 0 ; ) drop
	ukind 0? ( ; ) drop
	undobuffer> undobuffer =? ( drop 0 ; ) drop
	undobuffer> 4 - d@
	dup 24 >> $7f and ukind <>? ( 2drop 0 ; ) drop
	$ffffff and undobuffer> swap - jkind ;

:urec | -- ; graba el registro en curso (antes de aplicarlo) e invalida redo
	udel uins + 16 +
	$20000 >? ( drop clearundo ; )
	dup undoroom
	ukind 24 << or joinflag or 'utail !
	upos undobuffer> d!+ udel swap d!+ uins swap d!+
	dup upos fuente + udel cmove udel +
	dup uadr uins cmove uins +
	utail swap d!+
	dup 'undobuffer> ! 'undobuffer< ! ;

:edit | pos ndel adr nins tipo -- ; toda modificacion del texto pasa por aqui
	'ukind ! 'uins ! 'uadr ! 'udel ! 'upos !
	udel uins or 0? ( drop ; ) drop
	urec
	0 'unj !
	upos fuente + udel uadr uins splice ;

:<<13 | a -- a
	( fuente >=?
		dup c@ 13 =? ( drop ; )
		drop 1- ) ;

:>>13 | a -- a
	( $fuente <=?
		dup c@ 13 =? ( drop ; )
		drop 1+ ) 1- ;

::tuelstart | adr -- adr' ; start of the line of adr
	1- <<13 1+ ;

:khome	fuente> tuelstart 'fuente> ! ;
:kend	fuente> >>13 'fuente> ! ;

|------- calc xy cursor
:cwidth | c -- w ; ancho visual: tab 2, continuacion utf8 0, resto 1
	9 =? ( drop 2 ; ) utf8c? 1? ( 1 nip ) ;

:emitcur
	13 =? ( drop 1 'ycursor +! 0 'xcursor ! ; )
	cwidth 'xcursor +! ;

:getcacheini |  -- pantanini>
	scrini> cachepi =? ( cacheyl 'ylinea ! ; ) drop
	0 'ylinea !
	fuente 
	( scrini> <? c@+ 13 =? ( 1 'ylinea +! ) drop ) 
	dup 'cachepi !
	ylinea 'cacheyl !
	;	
	
:cursorpos
	0 'xcursor !
	getcacheini
	ylinea 'ycursor !
	( fuente> <? c@+ emitcur ) drop 
	xcursor
	dup xlinea min swap fw - nlw + 1+ max 'xlinea ! ;
	
|-----------
:lineasup | adr n -- adr' ; sube n lineas (inicio de linea, >= fuente)
	( 1? swap 2 - <<13 1+ swap 1- ) drop
	fuente <? ( fuente nip ) ;

:setpantafin | cursor --
	1- <<13 1+ dup 'scrini> !
	fh ( 1? swap >>13 1+ swap 1- ) drop
	|$fuente <? ( 1- ) 
	'scrend> ! ;
	
:setpantaini | cursor --
	>>13 1+ dup 'scrend> ! 
	fh lineasup 'scrini> ! ;
	
:fixcur
	fuente>
	scrini> <? ( setpantafin ; )
	scrend> >=? ( setpantaini ; )
	drop ;

:fixpos fixcur cursorpos ;

::tuiecursor! | cursor --
	'fuente> ! fixpos ;
	
::tuipos! | pos --
	dup 'fuente> !
	fh 2/ lineasup 'scrini> !
	cursorpos
	;

::tuiposq! | pos --
	scrini> scrend> in? ( 'fuente> ! cursorpos ; ) tuipos! ;

:center | --	; the line of the cursor goes to the middle of the panel
	fuente> fh 2/ lineasup 'scrini> !
	$fuente 1+ 'scrend> !		| fixcur keeps this view until it is drawn
	cursorpos ;

::tuiposm! | pos -- ; cursor there, not near the top or bottom edge of the panel
	'fuente> !
	cursorpos
	ycursor ylinea -			| row in the panel
	fh 2 >> <? ( drop center ; )
	fh fh 2 >> - >=? ( drop center ; )
	drop ;
		
|-----------
:linecol | adr -- col 
	dup 1- <<13 1+		| adr ini
	0 swap			| adr col p
	( pick2 <? c@+ $ff and cwidth rot + swap )
	drop nip ;

:coladv | ini col -- adr 
	swap				| col p
	( swap 1? swap			| col p
		dup c@ $ff and
		0? ( drop nip ; )
		13 =? ( drop nip ; )
		cwidth pick2 >? ( drop nip ; )	| no entra (tab) -> antes del char
		rot swap - swap		| col-w p
		utf8next ) drop ;

 :karriba
 	fuente> fuente =? ( drop ; )
	dup linecol swap		| col cur
	1- <<13			| col cr
	fuente <? ( 2drop fuente 'fuente> ! ; )
	1- <<13 1+			| col inilinea
	swap coladv 'fuente> ! ;
 
 :kabajo
 	fuente> $fuente >=? ( drop ; )
	dup linecol swap		| col cur
	>>13				| col cr
	$fuente >=? ( 2drop $fuente 'fuente> ! ; )
	1+ swap coladv 'fuente> ! ;

:kder	fuente> $fuente <? ( utf8next 'fuente> ! ; ) drop ;
:kizq	fuente> fuente >? ( 1- ubackc 'fuente> ! ; ) drop ;
:kpgup	fh ( 1? 1- karriba fixcur ) drop ;
:kpgdn	fh ( 1? 1- kabajo fixcur ) drop ;

:scrollup | 'fuente -- 'fuente
	scrini> 2 - <<13 1+ 
	fuente <? ( drop ; )
	'scrini> ! ;

:scrolldw
	scrend> >>13 1+ 
	$fuente >=? ( drop ; ) 'scrend> !
	scrini> >>13 1+ 'scrini> ! ;
	
:evwmouse
	-? ( ( 1? 1+ scrolldw scrolldw ) ; )
	( 1? 1- scrollup scrollup ) ;	
	
|------------------------------------------------
				
:fin13 | -- ; queda solo cr al fin de linea
	fuente only13 1- '$fuente ! ;

:uleave | -- ; guarda el estado del historial, el texto todavia es el del archivo
	ucur -? ( drop ; )
	uslot undobuffer> swap !+ undobuffer< swap !+ fuente simplehash swap ! ;

:ufind | -- i ; el buffer de filename, si no el mas viejo
	0 ( 8 <? dup uname 'filename tupath= 1? ( drop ; ) drop 1+ ) drop
	0 'uold !
	1 ( 8 <? dup uslot 24 + @ uold uslot 24 + @ <? ( over 'uold ! ) drop 1+ ) drop
	uold ;

:ukeep | i -- flag ; el buffer tiene el historial de este mismo texto
	dup uname 'filename tupath= 0? ( nip ; ) drop
	uslot 16 + @ fuente simplehash =? ( drop 1 ; ) drop 0 ;

:urestore | i --
	dup ukeep 1? ( drop uslot @+ 'undobuffer> ! @ 'undobuffer< ! ; ) drop
	'filename swap uname strcpy
	clearundo ;

:uenter | -- ; recupera el historial del archivo si el texto no cambio
	ufind dup 'ucur !
	dup 17 << ubase + 'undobuffer !
	dup urestore
	uslot 24 + 1 'uclock +! uclock swap !
	1 'unj ! ;

:rewind | -- ; vista y cursor al inicio
	0 'cachepi !	| otro texto: recalcular la linea de arriba
	0 'xlinea !
	fuente dup 'scrini> ! 'fuente> !
	sele
	clearundo ;

:pent | i -- adr
	272 * 'postab + ;

:pfind | -- i/-1 ; the entry of filename
	0 ( 32 <?
		dup pent 'filename tupath= 1? ( drop ; ) drop
		1+ ) drop -1 ;

:pput | -- ; remembers cursor and view of the file in the editor
	'filename c@ $ff and 0? ( drop ; ) drop
	pfind -? ( drop 31 )
	1? ( dup 272 * 'postab 272 + 'postab rot cmove> ) drop
	'filename 'postab strcpy
	fuente> fuente - 'postab 256 + !
	scrini> fuente - 'postab 264 + ! ;

:pget | -- ; back to the remembered place, if the file has one
	pfind -? ( drop ; )
	pent
	dup 264 + @ fuente + $fuente min tuelstart 'scrini> !
	$fuente 1+ 'scrend> !
	256 + @ fuente + $fuente min 'fuente> !
	cursorpos ;

:loadtxt | -- ; cargar texto
	uleave
	fuente 'filename 
	load 0 swap c!
	fin13 rewind uenter
	fuente simplehash 'hashfile !
	pget
	;

:savetxt | -- ; guarda texto
	fuente simplehash hashfile =? ( drop ; ) drop | no cambio
	mark	
	fuente ( c@+ 1?
		13 =? ( ,c 10 ) ,c ) 2drop
	'filename savemem
	empty 
	fuente simplehash 'hashfile !
	;
	
|---- draw text with colors
#focoe	
#modoline

#fc.
:.fcc | color -- ; .fc w/cache
	fc. =? ( drop ; )
	dup .fc 'fc. ! ;
	
:codecolor | adr -- adr
	dup c@ 
	33 <? ( drop ; )
	$22 =? ( drop 0 tcol .fcc 3 'modoline ! ; )		| $22 " string
	$5e =? ( drop 1 tcol .fcc 2 'modoline ! ; )		| $5e ^  Include
	$7c =? ( drop 2 tcol .fcc 2 'modoline ! ; )		| $7c |	 Comentario
	$3A =? ( drop 3 tcol .fcc ; )		| $3a :  Definicion
	$23 =? ( drop 4 tcol .fcc ; )	| $23 #  Variable
	$27 =? ( drop 5 tcol .fcc ; )	| $27 ' Direccion
	drop
	dup isNro 1? ( drop 6 tcol .fcc ; ) drop
	7 tcol .fcc ;
	
:ctlfix | c -- c' 
	dup $ff and
	32 <? ( drop 9 =? ( ; ) drop 46 ; )
	$7f =? ( 2drop 46 ; )
	drop ;

:utfrest | adr -- adr' 
	( dup c@ utf8c? 0? drop c@+ .emit ) drop ;
	
:fillend | nlin cnt adr -- nlin adr 	
	|nip .eline ;
	swap 1+ .nsp ;

:tabchar | adr 9 -- adr 32
	drop swap 0? ( swap 32 ; ) 1- swap .sp 32 ;
	
:cskip | adr c -- adr ; avanza estado de color (sin emitir)
	modoline 0? ( drop 32 =? ( drop codecolor ; ) drop ; )
	3 =? ( 2drop 1 'modoline ! ; )
	2 =? ( 2drop ; ) drop
	$22 =? ( drop 0 'modoline ! codecolor ; ) drop ;

:cskipm drop ;	| mono: sin color
:nocolor ;

#skipw 'cskip	| cskip / cskipm
#colw 'codecolor	| codecolor / nocolor

:modocolor 'codecolor 'colw ! 'cskip 'skipw ! ;
:modomono 'nocolor 'colw ! 'cskipm 'skipw ! ;

:cemit | adr char -- adr 
	9 =? ( tabchar )
	dup .emit skipw ex ;
		
	
:linenormal | n --
	9 tcol .bc 11 tcol .fcc
	nlw 0? ( 2drop ; ) drop
	1+ .d 4 .r. .write .sp ;

:linecur | n --
	nlw 0? ( 2drop 9 tcol .bc 11 tcol .fcc ; ) drop
	10 tcol .bc 12 tcol .fcc 1+ .d 4 .r. .write .sp ;	
	
:iniline | adr lin -- adr lin 
	fx over fy + .at
	dup ylinea + 
	ycursor =? ( linecur ; )
	linenormal ;
	
:skipx | adr -- adr' ; saltea xlinea columnas sin emitir, se detiene en CR/0
	xlinea swap			| n adr
	( swap 1? 1- swap
		atselect c@+ $ff and
		0? ( drop 1- nip ; )
		13 =? ( drop 1- nip ; )
		9 =? ( rot 1- 0 max -rot drop 32 )	| tab = 2 columnas
		skipw ex utf8skip )
	drop ;

:drawline | nlin adr -- nlin adr
	inselect
	0 'modoline ! | string multilinea****
	colw ex
	skipx
	fw nlw - 
	( 0 >? 1- swap 
		atselect
		c@+ 0? ( drop fillend 1- ; ) 
		13 =? ( drop fillend ; )
		ctlfix cemit utfrest
		swap ) drop
	>>crnext ;

|----------------------
:emline | adr lin -- adr lin 
	fx over fy + .at
	"~" .write fw 1- .nsp ;
	
:emptylines
	9 tcol .bc 11 tcol .fcc
	swap ( 1+ fh <? emline ) drop ;
	
:drawlines | ini -- end
	-1 'fc. !
	0 ( fh <?
		iniline swap 
		drawline
		$fuente =? ( emptylines ; )
		swap 1+ ) drop ;

|---- mouse & keys
:clickMouse0
	evtmxy fy -
	scrini> | x y c
	( swap 1? 1- swap >>crnext ) drop | x c
	swap fx - nlw - 0 max xlinea + swap | nlw<- line numbers
	( swap 1? 1- swap 
		c@+ 
		9 =? ( rot 1- 0 max -rot )
		13 =? ( 0 nip )
		0? ( drop nip 1- ; ) 
		drop utf8skip ) drop ;

:clickMouse clickMouse0 ubackc ;

#tclick

:dclick |"double click" .println
	fuente>
	( dup c@ $ff and 32 >? drop 1- ) drop
	1+ dup 'inisel ! 
	( c@+ $ff and 32 >? drop ) drop
	1- 'finsel !
	;
	
:dns
	clickMouse 
	'1sel ! ;

:mos
	clickMouse rsel ;

:ups
	msec dup tclick - 400 <? ( 2drop dclick ; ) drop 'tclick !
	clickMouse
	dup 1sel =? ( 2drop sele ; ) drop
	rsel ;

| 0 = normal
| 1 = over (not all sytems)
| 2 = in
| 3 = active
| 4 = active(outside)
| 5 = out
| 6 = click
:EditMouse
	tuiw 
	2 =? ( dns )
	3 =? ( mos )
	6 =? ( ups clickMouse 'fuente> ! cursorpos )
	drop ;

:cursordel
	fuente>
	inisel <? ( drop ; )
	finsel <=? ( drop inisel 'fuente> ! ; ) drop
	finsel inisel - neg 'fuente> +! ;

:remsel
	inisel 0? ( drop ; ) drop
	inisel fuente - finsel inisel - 0 0 0 edit
	cursordel sele ;

:selrange | -- pos ndel ; lo que reemplaza el texto nuevo: la seleccion si el cursor la toca
	inisel 0? ( drop cpos 0 ; ) drop
	fuente> inisel <? ( drop sele cpos 0 ; )
	finsel >? ( drop sele cpos 0 ; ) drop
	inisel fuente - finsel inisel - ;

:replsel | adr nins tipo -- ; escribe sobre la seleccion como un solo paso
	>r >r >r selrange r> r> r> edit
	upos uins + fuente + 'fuente> !
	sele ;

:txtcopy
	inisel 0? ( drop ; )
	finsel over -				| ini cnt (fin exclusivo)
	here pick2 pick2 cmove	| copia a here
	nip 0 over here + c!		| cnt ; terminador
|LIN|	here over cr>lf
|HAI|	here over cr>lf
	here swap copyclipboard ;

:txtcut
	txtcopy remsel ;

:txtpaste
	here pasteclipboard
	here only13 drop here pastefix
	here here count nip 0 replsel ;

|-------------

:undostep | -- flag ; deshace un registro; flag<>0 si seguia unido al anterior
	undobuffer> undobuffer =? ( drop 0 ; ) drop
	undobuffer> 4 - d@ dup 'utail !
	$ffffff and neg 'undobuffer> +!
	undobuffer> urhead
	upos fuente + uins undobuffer> 12 + udel splice
	upos fuente + utail 24 >> $7f and 2 =? ( swap udel + swap ) drop 'fuente> !
	utail $80000000 and ;

:redostep | -- flag ; rehace un registro; flag<>0 si el siguiente esta unido
	undobuffer> undobuffer< =? ( drop 0 ; ) drop
	undobuffer> urhead
	upos fuente + udel undobuffer> 12 + udel + uins splice
	upos uins + fuente + 'fuente> !
	udel uins + 16 + 'undobuffer> +!
	undobuffer> undobuffer< =? ( drop 0 ; )
	dup recsize + 4 - d@ $80000000 and ;

:controlz | undo (un paso = registros unidos)
	sele 1 'unj !
	( undostep 1? drop ) drop ;

:controly | redo
	sele 1 'unj !
	( redostep 1? drop ) drop ;

:backu | borra el caracter utf8 anterior
	fuente> fuente <=? ( drop ; )
	dup 1- ubackc				| cur ini
	dup fuente - rot rot -			| pos n
	0 0 2 edit
	upos fuente + 'fuente> ! ;

:delu | borra el caracter utf8 bajo el cursor
	fuente> $fuente >=? ( drop ; )
	utf8next fuente> - cpos swap 0 0 3 edit ;

:kdel
	inisel 0? ( drop delu ; )
	drop remsel ;

:kback
	inisel 0? ( drop backu ; )
	drop remsel ;
	
:chmode
	modo 1 xor 'modo ! .ovec ;	| el cursor es siempre bloque; el modo se ve en la barra

|---- places to come back to: go to definition and find save the place, tuejback goes back
:jnam | i -- adr ; the file of the place i
	8 << 'jname + ;

:jsame? | pos -- pos 0/1 ; the last saved place is in the line of pos
	jn 0? ( ; ) drop
	jn 1- jnam 'filename tupath= 0? ( ; ) drop
	jn 1- 3 << 'jstk + @ fuente + tuelstart over fuente + tuelstart = ;

:jpushpos | pos -- ; saves a place (not twice in the same line; with 32, the oldest goes away)
	jsame? 1? ( -1 'jn +! ) drop	| same line: the new column replaces it
	jn 32 >=? ( 'jstk dup 8 + 248 cmove 'jname dup 256 + 7936 cmove 'jtop dup 8 + 248 cmove -1 'jn +! ) drop
	'filename jn jnam strcpy
	scrini> fuente - jn 3 << 'jtop + !
	jn 3 << 'jstk + ! 1 'jn +! ;

::tuejpush | -- ; saves the place of the cursor
	cpos jpushpos ;

::tuejdepth | -- n ; how many places are saved (32 at most)
	jn ;

:jfile | i -- i ; if the place i is in another file: saves this one and loads it
	dup jnam 'filename tupath= 1? ( drop ; ) drop
	savetxt pput dup jnam 'filename strcpy loadtxt ;

::tuejfile | i -- str ; the file of the place i
	jnam ;

::tuefile | -- str ; the file in the editor
	'filename ;

::tuejback | -- ; back to the last saved place
	jn 0? ( drop ; )
	1- dup 'jn ! jfile
	dup 3 << 'jtop + @ fuente + $fuente min tuelstart 'scrini> !	| same view
	$fuente 1+ 'scrend> !
	3 << 'jstk + @ fuente + $fuente min tuiecursor! ;

|-------------
:pfx? | c -- 0/1 ; the ' : # that go before a word
	$27 =? ( drop 1 ; ) $3a =? ( drop 1 ; ) $23 =? ( drop 1 ; ) drop 0 ;

:bblank? | p -- 0/1 ; before p there is a blank (or the start of the text)
	fuente <=? ( drop 1 ; ) 1- c@ $ff and 33 <? ( drop 1 ; ) drop 0 ;

:fok? | adr -- adr 0/1 ; the match is a word (if fwhole): a blank before (maybe after the ' : #) and a blank after
	fwhole 0? ( drop 1 ; ) drop
	dup ( dup 1- c@ $ff and pfx? 1? drop 1- ) drop bblank? 0? ( ; ) drop
	dup 'findpad count nip + c@ $ff and 32 >? ( drop 0 ; ) drop 1 ;

:fnextm | adr -- adr'/0 ; the next match from adr
	( 'findpad findstri 1?
		fok? 1? ( drop ; ) drop 1+ )
	;

:fprevm | from -- adr'/0 ; the previous match from from
	( fuente 'findpad pick2 rfindstri 1?
		fok? 1? ( drop nip ; ) drop
		fuente <=? ( 2drop 0 ; )
		nip 1- )
	nip ;

:findnext
	'findpad c@ 0? ( drop ; ) drop
	fuente> $fuente >=? ( drop ; ) 1+ fnextm 0? ( drop ; )
	'fuente> ! ;

:findprev
	'findpad c@ 0? ( drop ; ) drop
	fuente> fuente <=? ( drop ; ) 1- fprevm 0? ( drop ; )
	'fuente> ! ;	

:enterfind | -- ; pide texto a buscar (como filesearch en main.r3) y busca
	fhome 7 .fc 4 .bc .eline 
	" find: " .write
	.input
	'pad c@ 0? ( drop ; ) drop
	'pad 'findpad strcpy 0 'fwhole !
	cpos findnext cpos <>? ( dup jpushpos ) drop ;	

|---- go to definition (same file): the last definition before the cursor of the word under it
##tuemiss	| 1 = the last ctrl+g did not find the definition in this file
#gword * 256
#gw 0 #gcs 0 #gbest 0 #gfirst 0

:wstart | -- adr ; start of the word under the cursor, or of the one before it
	fuente> ( dup 1- c@ $ff and 32 >? drop 1- ) drop fuente max ;

:gskip | 'str -- 'str' ; skips the ' : # of a word
	dup c@ 
	$27 =? ( drop 1+ ; ) | '
	$3a =? ( drop 1+ dup c@ $3a =? ( drop 1+ ; ) drop ; ) 
	$23 =? ( drop 1+ dup c@ $23 =? ( drop 1+ ; ) drop ; ) 
	drop ;

:gstr | adr -- adr' ; a string (adr is in the first quote)
	1+ ( dup c@ $ff and 1? $22 <>? drop 1+ )
	$22 =? ( drop 1+ ; ) drop ;

:gdef | adr -- adr' ; a : or # token: is it a definition of the word?
	dup gskip gw =s 0? ( drop >>sp ; ) drop
	dup gcs <? ( dup 'gbest ! ) drop
	gfirst 0? ( over 'gfirst ! ) drop
	>>sp ;

:gtok | adr -- adr' ; a token, only the ones that begin with : or # count
	dup c@ $ff and
	$3a =? ( drop gdef ; )
	$23 =? ( drop gdef ; )
	drop >>sp ;

:gstep | adr -- adr' ; a comment, a string or a token
	dup c@ $ff and
	0? ( drop 1+ ; )
	$7c =? ( drop >>13 ; )
	$22 =? ( drop gstr ; )
	drop gtok ;

:gscan | -- ; gbest = the last definition before the cursor, gfirst = the first one
	0 'gbest ! 0 'gfirst !
	fuente ( trim $fuente <? gstep ) drop ;

::tuegodef | -- ; goes to the definition of the word under the cursor, saving the place to come back
	0 'tuemiss !
	wstart 'gcs !
	gcs >>sp gcs -
	0? ( drop ; ) 250 >? ( drop ; )
	'gword gcs pick2 cmove
	0 over 'gword + c! drop
	'gword gskip 'gw !
	gw c@ $ff and 0? ( drop ; ) drop
	gscan
	gbest 0? ( drop gfirst ) 0? ( drop 1 'tuemiss ! ; )
	dup gcs =? ( 2drop ; ) drop
	tuejpush tuipos! ;

::tuefindword | -- ; the next whole word like the one under the cursor (wraps), the place is saved
	wstart 'gcs !
	gcs gskip 'gw !
	gw gcs >>sp over -
	0? ( 2drop ; ) 60 >? ( 2drop ; )
	'findpad pick2 pick2 cmove
	0 over 'findpad + c! 2drop
	1 'fwhole !
	gw 1+ $fuente min fnextm 0? ( drop fuente fnextm )
	0? ( drop ; )
	gw =? ( drop ; )
	tuejpush 'fuente> ! ;

|---- insert a text at any place (the include of the IDE): ctrl+z removes it, the cursor and the saved places go with the text
#ia 0 #in 0 #jo 0 #jm 0

:jshift1 | i --
	dup jnam 'filename tupath= 0? ( 2drop ; ) drop
	dup 3 << 'jtop + dup @ jo >? ( jm + dup pick2 ! ) 2drop
	3 << 'jstk + dup @ jo >=? ( jm + dup pick2 ! ) 2drop ;

:jshift | off n -- ; the saved places at or after off go n bytes forward
	'jm ! 'jo !
	0 ( jn <? dup jshift1 1+ ) drop ;

::tueinsat | 'str adr --
	'ia ! dup count nip 'in !
	in 0? ( 2drop ; ) drop
	ia fuente - 0 rot in 0 edit
	ia fuente - in jshift
	fuente> ia >=? ( in 'fuente> +! ) drop
	scrini> ia >=? ( in 'scrini> +! ) drop
	inisel ia >=? ( in 'inisel +! ) drop
	finsel ia >=? ( in 'finsel +! ) drop ;

::tueKeyMove
	[UP] =? ( karriba sele ) 
	[DN] =? ( kabajo sele )
	[RI] =? ( kder sele ) 
	[LE] =? ( kizq sele )
	[HOME] =? ( khome sele ) 
	[END] =? ( kend sele )
	[PGUP] =? ( kpgup sele ) 
	[PGDN] =? ( kpgdn sele )
	;
	
#uch			| el byte que se escribe

:canover | c -- c f ; sobreescribir solo ascii sobre ascii
	$80 >=? ( 0 ; )
	13 =? ( 0 ; )
	fuente> $fuente >=? ( drop 0 ; )
	c@ $ff and $80 >=? ( drop 0 ; )
	13 =? ( drop 0 ; ) drop -1 ;

:insins | -- ; inserta uch
	'uch 1 1 replsel ;

:insertchar | c -- ; inserta o sobreescribe c
	'uch c!
	modo 0? ( drop insins ; ) drop
	selrange nip 1? ( remsel ) drop	| solo si el cursor la toca
	'uch c@ $ff and canover 0? ( 2drop insins ; ) 2drop
	cpos 1 'uch 1 0 edit
	1 'fuente> +! ;

:typeutf | key n -- ; inserta un caracter utf8 completo
	( 1? 1- swap dup $ff and insertchar 8 >> swap ) 2drop fixpos ;
	
:EditFoco
	tuif 0? ( 'focoe ! ; )
	|1 =? ( startfocus ) 
	'focoe !
	tuC!	| activate cursor
	evtmw 1? ( evwmouse cursorpos ) drop
	uikey 0? ( drop ; )	
	32 126 in? ( insertchar fixpos ; ) 
	.ukey 1? ( typeutf ; ) drop
	[tab] =? ( insertchar fixpos ; ) 
	[enter] =? ( insertchar fixpos ; ) 
	
	[BACK] =? ( kback )
	[DEL] =? ( kdel )
	
	tueKeyMove
	[INS] =? ( chmode )	
	[SHIFT+UP] =? ( sela karriba sela )
	[SHIFT+DN] =? ( sela kabajo sela )
	[SHIFT+RI] =? ( sela kder sela )
	[SHIFT+LE] =? ( sela kizq sela )
	[SHIFT+PGUP] =? ( sela kpgup sela )
	[SHIFT+PGDN] =? ( sela kpgdn sela )
	[SHIFT+HOME] =? ( sela khome sela )
	[SHIFT+END] =? ( sela kend sela )
	$18 =? ( txtcut ) | ctrl-x
	$3 =? ( txtcopy ) | ctrl-c
	$16 =? ( txtpaste ) | ctrl-v
	$1a =? ( controlz ) | ctrl-z undo
	$19 =? ( controly ) | ctrl-y redo
	$6 =? ( enterfind )	| ctrl-f find
	$e =? ( findnext )	| ctrl-n find next
	$10 =? ( findprev )	| ctrl-p find prev
	$17 =? ( tuefindword )	| ctrl-w find the word under the cursor
	$7 =? ( tuegodef )	| ctrl-g go to the definition of the word
	$14 =? ( tuejback )	| ctrl-t back to the place before the jump

	drop fixpos ;


|---- MAIN words
::tuEditLN! | n -- ; line number place
	'nlw ! ;

::tuEditShowCursor
	fx xcursor + xlinea - nlw +
	fy ycursor ylinea - 0 max fh 1- min +	| fila dentro del widget
	.at .savec
	|.ovec = bloque en los dos modos
	.ovec 
	;
	
::tuEditCode 
	modocolor
:editw	
	EditMouse
	EditFoco
|	fw 8 <? ( drop ; ) drop
	scrini> drawlines 'scrend> ! 
	focoe 0? ( drop ; ) drop
	tuEditShowCursor
	;

::tuReadCode
	modocolor
	fixpos
	scrini> drawlines 'scrend> !
	tuEditShowCursor
	.blockc ;	| read only: steady block, it may be redrawn all the time

::tuReadCodeMono
	modomono
	scrini> drawlines 'scrend> ! ;
	
:modename | -- str
	modo 1? ( drop "OVR" ; ) drop "INS" ;

::tuecursor. | -- str ; line:column and mode (the first % takes the last value)
	modename xcursor 1+ ycursor 1+ "%d:%d %s" sprint ;
	
::TuLoadMem | "" --
	fuente strcpy
	fin13 rewind ;

::TuLoadMemC | "" -- | already sane
	fuente strcpyl 1- '$fuente !
	rewind ;

::tuposload | "file" -- ; reads the remembered places
	'postab swap load drop ;

::tupossave | "file" -- ; adds the current place and writes them all
	pput
	'postab 8704 rot save ;

::TuLoadCode | "" --
	pput
	'filename strcpy
	loadtxt ;

::TuNewCode
	uleave
	"r3/new.r3" 'filename strcpy
	fuente '$fuente !
	0 fuente !
	0 'hashfile !
	rewind uenter ;

::TuSaveCode 
	savetxt ;

|----
::tokenCursor | 'mark --
	dup $fff and 
	ylinea <? ( 2drop ; ) 
	ylinea -
	fh >=? ( 2drop ; ) 
	over 12 >> $fff and xlinea - -? ( 3drop ; ) fw nlw - >=? ( 3drop ; ) fx + nlw + 
	swap fy + .at
	dup 24 >> $ffff and fuente + 
	swap 40 >> $ff and .type
	;

|---------------	
:
	here 8 +
	dup 'fuente !
	dup 'fuente> !
	dup '$fuente !
	$3ffff +			| 256kb texto
	dup 'ubase ! dup 'undobuffer !
	clearundo
	$100000 +			| 8 historiales de 128kb
	'here ! | -- FREE
	mark 
;