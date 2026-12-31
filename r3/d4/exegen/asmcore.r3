| exegen/asmcore.r3 - nucleo comun de ensamblado ( x64 y arm64 )
| simbolos, expresiones, datos, etiquetas locales y pasadas
| PHREDA 2026
^r3/lib/console.r3

##a.base
##a.out
##a.len
##a.errors
##undef
##cp
##p
##tk
##tl
##chg
##jn
##jlong * $40000
##a.init		| direccion despues del ultimo byte inicializado
##a.ins		| vector: -- ; instruccion del procesador ( token actual )
##a.dir		| vector: -- f ; directivas del contenedor
##sym * $400000	| ( nombre , largo , valor , marca ) x $20000
##names * $40000
##namep
##gl #gll		| ultima etiqueta global
##lbuf * 256

::pc | -- addr
	cp a.out - a.base + ;
::e1 | b --
	cp c!+ 'cp ! ;
::en | v n --
	( 1? 1- swap dup e1 8 >> swap ) 2drop ;
::e4 4 en ;

|------------- texto
::ch p c@ $ff and ;
::p+ 1 'p +! ;
::isws | c -- f
	32 =? ( drop 1 ; ) 9 =? ( drop 1 ; ) 13 =? ( drop 1 ; ) drop 0 ;
::ws ( ch isws 1? drop p+ ) drop ;
::idc? | c -- f
	$30 <? ( $2e =? ( drop 1 ; ) drop 0 ; )
	$39 <=? ( drop 1 ; ) $5f =? ( drop 1 ; )
	$20 or $61 <? ( drop 0 ; ) $7a >? ( drop 0 ; ) drop 1 ;
::ident | -- ; token en tk tl
	ws p 'tk ! ( ch idc? 1? drop p+ ) drop p tk - 'tl ! ;
::eat? | c -- f
	ws ch <>? ( drop 0 ; ) drop p+ 1 ;

::a.same | a b n -- f
	( 1? 1- >r c@+ rot c@+ rot <>? ( r> 4drop 0 ; ) drop swap r> ) 3drop 1 ;
::samei | lit tok n -- f ; sin distinguir mayusculas
	( 1? 1- >r c@+ $20 or rot c@+ $20 or rot <>? ( r> 4drop 0 ; ) drop swap r> ) 3drop 1 ;
::is? | "lit" -- f ; el token es igual a la cadena
	dup count nip tl <>? ( 2drop 0 ; ) drop tk tl samei ;


::a.starts | adr "lit" -- f ; adr comienza con lit
	( c@+ 1? >r swap c@+ r> <>? ( 3drop 0 ; ) drop swap ) 3drop 1 ;
::a.word | adr "lit" -- f ; palabra completa
	( c@+ 1? >r swap c@+ r> <>? ( 3drop 0 ; ) drop swap ) 2drop c@ $ff and 32 >? ( drop 0 ; ) drop 1 ;
::a.str= | "a" "b" -- f
	( c@+ rot c@+ rot <>? ( 3drop 0 ; ) 1? drop swap ) 3drop 1 ;

|------------- simbolos
::hash | -- h
	0 tk tl ( 1? 1- >r c@+ rot 31 * + swap r> ) 2drop $1ffff and ;
::match? | adr -- f
	dup 8 + @ tl <>? ( 2drop 0 ; ) drop @ tk tl a.same ;
::probe | h -- adr
	dup 5 << 'sym + dup @ 0? ( drop nip ; ) drop
	dup match? 1? ( drop nip ; )
	2drop 1+ $1ffff and probe ;

::local | -- ; .nombre -> global.nombre
	tk c@ 46 <>? ( drop ; ) drop
	'lbuf gl gll cmove
	'lbuf gll + tk tl cmove
	'lbuf 'tk ! gll 'tl +! ;

::a.fatal | "msg" --
	.println .flush 1 .bye ;
##nsym
::keep | -- adr ; copia permanente del nombre
	1 'nsym +! nsym $1c000 >? ( "demasiados simbolos" a.fatal ) drop
	namep 'names - $3ff00 >? ( "demasiados nombres de simbolos" a.fatal ) drop
	namep tk tl cmove namep dup tl + 'namep ! ;

::slot | -- adr
	local hash probe ;

##passn
##drift
::def | v -- ; define el token
	slot >a a@ 0? ( keep a! tl a> 8 + ! ) drop
	a> 16 + @ <>? ( 1 'chg ! )
	a> 16 + ! a> 24 + @ $ffff and 1 or passn 16 << or a> 24 + ! ;

:label.v | adr -- v ; una etiqueta adelante trae la direccion de la pasada anterior
	dup 16 + @ swap 24 + @
	2 and? ( dup 16 >> passn <>? ( drop drop drift + ; ) drop ) drop ;

::val | -- v ; si aun no existe devuelve la posicion actual
	slot dup 24 + @ 1 and 0? ( 2drop 1 'undef +! pc ; ) drop label.v ;

::a.size! | n -- ; tamano del dato de la etiqueta actual
	8 << 1 or slot 24 + ! ;
::a.size | -- n ; tamano declarado ( 0 si no es un dato )
	slot 24 + @ 8 >> ;

::glabel | -- ; etiqueta global o local en la posicion actual
	slot dup 24 + @ 2 and 1? ( pc pick2 16 + @ - 'drift ! ) drop drop
	pc def
	slot 24 + dup @ 2 or swap !
	tk c@ 46 =? ( drop ; ) drop
	tk 'lbuf =? ( drop ; ) 'gl ! tl 'gll ! ;

|------------- expresiones
::dig | c -- n
	$39 >? ( $df and 7 - ) $30 - ;
::hexnum | adr -- v
	0 swap ( tk tl + <? c@+ dig rot 4 << or swap ) drop ;
::hsuf | -- v ; 0E7h
	0 tk ( tk tl + 1- <? c@+ dig rot 4 << or swap ) drop ;
::decnum | -- v
	0 tk ( tk tl + <? c@+ $30 - rot 10 * + swap ) drop ;
::num | -- v
	tk 1+ c@ $20 or $78 =? ( drop tk 2 + hexnum ; ) drop
	tk tl + 1- c@ $20 or $68 =? ( drop hsuf ; ) drop decnum ;

::ishex? | c -- f
	$30 <? ( drop 0 ; ) $39 <=? ( drop 1 ; )
	$20 or $61 <? ( drop 0 ; ) $66 >? ( drop 0 ; ) drop 1 ;
::dollar | -- v ; $ = posicion actual , $1F = hexadecimal
	p c@ ishex? 0? ( drop pc ; ) drop ident tk hexnum ;
::term0 | -- v
	ws ch 36 =? ( drop p+ dollar ; ) drop
	ident tk c@ $30 >=? ( $39 <=? ( drop num ; ) ) drop val ;
::term1 | -- v
	45 eat? 1? ( drop term0 neg ; ) drop term0 ;
::term | -- v
	ws p ident "not" is? 1? ( 2drop term1 not ; ) drop 'p ! term1 ;
::addt | v -- v' f
	43 eat? 1? ( drop term + 1 ; ) drop
	45 eat? 1? ( drop term - 1 ; ) drop 0 ;
::expr | -- v
	term ( addt 1? drop ) drop ;

|------------- datos
::dbstr | q --
	p+
	( ch 1?
		over =? ( drop p+ ch over <>? ( 2drop ; ) )
		e1 p+ ) 2drop ;
::dbitem
	ws ch 34 =? ( dbstr ; ) 39 =? ( dbstr ; ) drop expr e1 ;
::d.db	( dbitem 44 eat? 1? drop ) drop ;
::d.dn	| n --
	( dup expr swap en 44 eat? 1? drop ) 2drop ;
::d.res	| n -- ; reserva sin inicializar
	expr * ( 1? 1- 0 e1 ) drop ;
::d.align
	expr ( pc over mod 1? drop $90 e1 ) 2drop ;
::d.zalign | -- ; como el relleno reservado de las macros de fasm
	expr ( pc over mod 1? drop 0 e1 ) 2drop ;

::inited pc 'a.init ! ;

::data? | -- f ; ejecuta el token si es una directiva de datos
	"db" is? 1? ( drop d.db inited 1 ; ) drop
	"dw" is? 1? ( drop 2 d.dn inited 1 ; ) drop
	"dd" is? 1? ( drop 4 d.dn inited 1 ; ) drop
	"dq" is? 1? ( drop 8 d.dn inited 1 ; ) drop
	"rb" is? 1? ( drop 1 d.res 1 ; ) drop
	"rw" is? 1? ( drop 2 d.res 1 ; ) drop
	"rd" is? 1? ( drop 4 d.res 1 ; ) drop
	"rq" is? 1? ( drop 8 d.res 1 ; ) drop
	"align" is? 1? ( drop d.align 1 ; ) drop
	"zalign" is? 1? ( drop d.zalign 1 ; ) drop 0 ;

::dsize | -- n ; tamano de la directiva de datos del token
	"db" is? 1? ( drop 1 ; ) drop "dw" is? 1? ( drop 2 ; ) drop
	"dd" is? 1? ( drop 4 ; ) drop "dq" is? 1? ( drop 8 ; ) drop
	"rb" is? 1? ( drop 1 ; ) drop "rw" is? 1? ( drop 2 ; ) drop
	"rd" is? 1? ( drop 4 ; ) drop "rq" is? 1? ( drop 8 ; ) drop 0 ;

|------------- lineas y pasadas
::notnl | -- f
	ch 0? ( ; ) 10 =? ( drop 0 ; ) ;
::skipl
	( notnl 1? drop p+ ) drop ;

::a.error | --
	1 'a.errors +!
	a.errors 6 >? ( drop ; ) drop
	p 40 - ( p <? c@+ "%k" .print ) drop "  <- ?" .println .flush ;

##nk #nl
::named | -- ; "nombre = v" "nombre equ v" "nombre rq n"
	tk 'nk ! tl 'nl ! p
	61 eat? 1? ( drop expr nk 'tk ! nl 'tl ! def drop ; ) drop
	ident "equ" is? 1? ( drop expr nk 'tk ! nl 'tl ! def drop ; ) drop
	dsize 1? ( tk >r p >r
		nk 'tk ! nl 'tl ! pc def a.size!
		r> 'p ! r> 'tk ! 2 'tl ! data? 2drop ; ) drop
	nk 'tk ! nl 'tl ! 'p ! a.ins ex ;

::dolabel
	ident tk 'nk ! tl 'nl !
	ident expr
	nk 'tk ! nl 'tl ! def ;

::line
	ws ch
	0? ( drop ; )
	10 =? ( drop p+ ; )
	$3b =? ( drop skipl ; )
	drop ident
	58 eat? 1? ( drop glabel ; ) drop
	"label" is? 1? ( drop dolabel skipl ; ) drop
	data? 1? ( drop skipl ; ) drop
	a.dir ex 1? ( drop skipl ; ) drop
	named skipl ;

::pass | 'src --
	'p ! a.out 'cp ! 0 'chg ! 0 'jn ! 0 'undef ! 0 'a.errors !
	0 'gll ! a.base 'a.init ! 0 'drift ! 1 'passn +!
	( ch 1? drop line ) drop
	cp a.out - 'a.len ! ;

::passes | 'src --
	0 ( 30 <? over pass chg 0? ( 3drop ; ) drop 1+ ) 2drop
	1 'a.errors +! "las pasadas no convergen" .println ;

::a.asm | 'src base out -- ; ensambla el texto terminado en 0
	'a.out ! 'a.base !
	'jlong 0 $40000 cfill
	'sym 0 $400000 cfill
	'names 'namep ! 0 'nsym !
	passes
	undef 1? ( dup "simbolos sin definir: %d" .println ) drop
	a.errors 1? ( dup "errores: %d" .println ) drop ;

::a.ok? | -- f
	a.errors undef or 0? ( drop 1 ; ) drop 0 ;
