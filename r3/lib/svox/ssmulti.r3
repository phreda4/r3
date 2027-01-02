| ssmulti.r3 - muchos 3dsprites ss3d en memoria estatica, comprimidos de a uno
| PHREDA 2026
|
| Cada 3dsprite guarda su propia region de la tira de colores: las tiras NO se comparten entre
| sprites (ni entre columnas), asi se puede editar de a uno: se abre (descomprime al pad de
| trabajo), se modifica y al cambiar de sprite (o con ssm_flush) se vuelve a comprimir y se
| acomoda la tira:
|   - mismo largo: se reescribe la region
|   - distinto largo: se corre la cola de la tira y se corrigen inicios de region y bases
| La mascara de ocupacion esta siempre en dcols (no hace falta abrir para leerla).
| Una columna con un solo color usa el flag de tira uniforme (base = $01000000 | indice).
| Todo en memoria estatica reservada en ssm_ini (sin malloc/realloc).
|
| MEMORIA: cada sprite ocupa SIEMPRE 32 x 32 columnas (ci = z*32 + x, 1024 por sprite) y 32 capas,
| sea cual sea su tamanio real (sx ly rw, <= 32). El tamanio real es metadata: al mostrar
| (ssm_image / ssm_sync) y al grabar solo se empaquetan las sx*rw columnas reales con la mascara
| recortada a las ly capas. Lo que queda fuera del tamanio se conserva en memoria (se puede
| agrandar de nuevo) pero no se ve ni se graba.
| En la GPU cada sprite empieza en la columna n*1024 y sus columnas van empaquetadas (z*sx + x).
|
| color directo $RRGGBBuma (no hay paleta indexada). Pad: un d por voxel, (ci*32 + capa)*4.
| Un bit apagado en la mascara hace que el color del pad se ignore.
|
| ssm_ini    | maxspr maxcolors --         reserva memoria (usa 'here')
| ssm_add    | sx layers rows -- n         agrega un sprite vacio (-1 si no entra o tamanio invalido)
| ssm_size!  | sx layers rows n --         cambia el tamanio real (no borra voxeles)
| ssm_size   | n -- sx layers rows
| ssm_ci     | x z -- ci                   columna dentro del sprite
| ssm_vget   | n ci layer -- 0/bit         ocupacion (no abre n)
| ssm_vocc!  | on n ci layer --            ocupa/vacia un voxel (abre n)
| ssm_vcol!  | color n ci layer --         color $RRGGBBuma del voxel (abre n)
| ssm_vcol@  | n ci layer -- color
|
| sobre el sprite ABIERTO (no hacen nada sin sprite abierto), x z layer inclusivos y recortados a 0..31
| (lo que queda totalmente fuera no toca nada):
| ssm_fill   | color x0 z0 l0 x1 z1 l1 --  ocupa y colorea la caja
| ssm_erase  | x0 z0 l0 x1 z1 l1 --        vacia la caja
| ssm_paint  | color x0 z0 l0 x1 z1 l1 --  cambia el color de los voxeles ocupados de la caja
| ssm_fillv  | color x z l --              ocupa y colorea un voxel
| ssm_erasev | x z l --                    vacia un voxel
| ssm_paintv | color x z l --              cambia el color de un voxel ocupado
| ssm_clear  | n --                        vacia el sprite (abre n)
| ssm_copy   | dst src --                  copia contenido y tamanio de src en dst (queda abierto dst)
|
| acceso directo al pad del sprite abierto:
| ssm_pad    | -- adr                      pad: adr + (ci*32 + capa)*4
| ssm_mask   | ci -- adr                   d de la mascara de la columna ci del abierto
| ssm_dirty  | --                          avisa que se modifico pad/mascara del abierto
|
| ayuda para undo (el que lo maneja es el editor):
| ssm_snapsz | -- bytes                    tamanio de una copia
| ssm_snap   | 'dst --                     copia el sprite abierto (pad + mascaras + cual es)
| ssm_rest   | 'src --                     abre el sprite de la copia y lo restaura
|
| ssm_edit   | n --                        abre n (comprime el abierto antes)
| ssm_flush  | --                          comprime el abierto (sigue abierto)
| ssm_close  | --                          comprime y cierra
| si la tira se llena el abierto no se puede comprimir: ssm_err = 1, sigue abierto y con los cambios,
| y no se puede abrir otro, cerrar, insertar, sacar, cargar en el ni grabar. Salida: vaciarlo
| (ssm_clear), usar menos colores o ssm_rest. Luego de ssm_edit verificar con ssm_open.
| ssm_image  | --                          arma imagen .ssv en here para ss3dmem (deja here al inicio)
|                                          agregar TODOS los sprites antes de ssm_image
| ssm_sync   | 'upcols 'uppal 'upspr --    comprime y sube lo modificado ('ss3dupcols 'ss3duppal 'ss3dupspr)
| ssm_save   | "archivo.ssv" --            compresion completa (tiras compartidas, tamanio real)
| ssm_saver  | "archivo.ssv" first cnt --  idem, solo los sprites first .. first+cnt-1
| ssm_save1  | "archivo.ssv" n --          idem, solo el sprite n
| ssm_crop!  | 0/1 --                      al grabar, cada sprite se recorta a su bounding box de voxeles
|                                          (se corre al origen y su tamanio pasa a ser el del bbox)
| ssm_bbox   | n -- x0 z0 l0 x1 z1 l1 ok   bounding box de los voxeles de n (ok = 0 si esta vacio)
| ssm_savec  | "archivo.ssv" --            igual, y ademas los voxeles ocultos (6 vecinos llenos dentro del
|                                          sprite) pierden el color (comodin): mas chico, pero si se
|                                          vuelve a editar y se descubren salen sin color
| ssm_savec1 | "archivo.ssv" n --          idem ssm_savec, solo el sprite n
| ssm_savecr | "archivo.ssv" first cnt --  idem ssm_savec, solo los sprites first .. first+cnt-1
| ssm_load   | "archivo.ssv" --            carga .ssv completo y lo deja comprimido de a un sprite
| ssm_load1  | "archivo.ssv" n -- ok       carga el primer sprite del .ssv en n (toma su tamanio; queda abierto)
| ssm_loadr  | "archivo.ssv" first cnt -- n  carga el .ssv en los sprites first .. first+cnt-1 y vacia los que
|                                          sobran; devuelve la cantidad de sprites del archivo (0 = error)
| ssm_ins    | n --                        inserta un sprite vacio en n: los siguientes bajan un lugar y el
|                                          ultimo se pierde (se libera su tira); cantidad fija
| ssm_del    | n --                        saca el sprite n: los siguientes suben un lugar y el ultimo queda vacio
| ssm_clrerr | --                          borra el error (ssm_err)
| ssm_used ssm_cap ssm_n ssm_open ssm_err ssm_cols ssm_rstart ssm_rlen   consultas

^r3/lib/mem.r3
^r3/lib/math.r3

#SENT $00000001			| comodin / "sin color"

#smax #pmax				| capacidades: sprites, colores
#nspr #npal				| usados
#sprt #rst				| tabla de sprites (8 bytes: org d | sx ly rw 0 c) / regiones (inicio d, largo d)
#dcols #dpal			| columnas (mascara d, base d) 1024 por sprite y tira de colores (d)
#wcol #cbuf #cbo		| pad de trabajo 32x32x32, salida de compresion, bases relativas
#pbuf #sdirty			| buffer de empaquetado, flags por sprite (1 = columnas, 2 = tabla)
#xcols #xpal			| fuente de decodificacion (normalmente dcols/dpal)
#open -1 #wdirty #ssmerr
#pd0 #pd1				| rango modificado de la tira de colores

:smorg | n -- org
	10 << ;
:smsx | n -- sx
	3 << sprt + 4 + c@ $ff and ;
:smly | n -- layers
	3 << sprt + 5 + c@ $ff and ;
:smrw | n -- rows
	3 << sprt + 6 + c@ $ff and ;
:smnc | n -- columnas reales
	dup smsx swap smrw * ;
:smrs | n -- inicio
	3 << rst + d@ ;
:smrl | n -- largo
	3 << rst + 4 + d@ ;
:ncols | -- columnas en memoria
	nspr 10 << ;

::ssm_used npal ;
::ssm_cap pmax ;
::ssm_n nspr ;
::ssm_open open ;				| sprite abierto (descomprimido) o -1
::ssm_err ssmerr ;
::ssm_clrerr 0 'ssmerr ! ;
::ssm_cols | n -- cnt
	smnc ;
::ssm_rstart | n -- idx
	smrs ;
::ssm_rlen | n -- cnt
	smrl ;
::ssm_size | n -- sx layers rows
	dup smsx swap dup smly swap smrw ;
::ssm_ci | x z -- ci
	5 << + ;

|---- bounding box de los voxeles de un sprite (solo mascaras: no hace falta abrirlo)
| mx, mz, ml = bits de las x, z y capas ocupadas (ml = 0 si esta vacio)
:bboxn | n -- mx mz ml
	ab[
	smorg 3 << dcols + >a
	0 >b								| B acumula ml
	0 0									| mx mz
	0 ( 1024 <? a@+ $ffffffff and		| mx mz i m
		1? (
			b> or >b					| mx mz i
			1 over 31 and << >r rot r> or -rot
			1 over 5 >> << rot or swap
			0 ) drop
		1+ ) drop
	b> ]ba ;

::ssm_bbox | n -- x0 z0 l0 x1 z1 l1 ok
	bboxn 0? ( 3drop 32 32 32 -1 -1 -1 0 ; )
	rot dup ctz swap msb >r			| mz ml x0			R: x1
	rot dup ctz swap msb >r			| ml x0 z0			R: x1 z1
	rot dup ctz swap msb			| x0 z0 l0 l1
	r> r> swap rot 1 ;				| x0 z0 l0 x1 z1 l1 1

#scrop
::ssm_crop! | 0/1 --
	'scrop ! ;

:pdclr
	$7fffffff 'pd0 ! -1 'pd1 ! ;
:pdmk | a b --
	pd1 max 'pd1 ! pd0 min 'pd0 ! ;

:sfl | n bits --		; marca flags de GPU del sprite n
	swap sdirty + dup c@ pick2 or swap c! drop ;
:sflafter | n --		; columnas de los sprites siguientes
	1+ ( nspr <? dup 1 sfl 1+ ) drop ;

::ssm_ini | maxspr maxcolors --
	'pmax ! 'smax !
	here
	dup 'sprt ! smax 3 << +
	dup 'rst ! smax 3 << +
	dup 'dcols ! smax 13 << +
	dup 'dpal ! pmax 2 << +
	dup 'wcol ! 131072 +
	dup 'cbuf ! 131072 +
	dup 'cbo ! 4096 +
	dup 'pbuf ! 8192 +
	dup 'sdirty ! smax +
	align16 'here !
	sprt 0 smax 4 << cfill
	dcols 0 smax 13 << cfill
	sdirty 0 smax cfill
	0 'nspr ! 0 'npal ! -1 'open ! 0 'wdirty ! 0 'ssmerr !
	dcols 'xcols ! dpal 'xpal !
	pdclr ;

|---- tamanio
:dimok | v -- 1/0
	1 <? ( drop 0 ; ) 32 >? ( drop 0 ; ) drop 1 ;
:dim3 | sx ly rw -- 1/0
	dimok 0? ( nip nip ; ) drop
	dimok 0? ( nip ; ) drop
	dimok ;
:setsz | sx ly rw n --
	3 << sprt + 4 +							| sx ly rw a
	swap over 2 + c!						| sx ly a
	swap over 1+ c!							| sx a
	c! ;

::ssm_add | sx layers rows -- n
	pick2 pick2 pick2 dim3 0? ( 4drop -1 ; ) drop
	nspr smax >=? ( 4drop -1 ; ) drop
	nspr setsz
	nspr 10 << nspr 3 << sprt + d!
	npal nspr 3 << rst + d!
	0 nspr 3 << rst + 4 + d!
	nspr 3 sfl
	nspr dup 1+ 'nspr ! ;

::ssm_size! | sx layers rows n --
	pick3 pick3 pick3 dim3 0? ( drop 4drop ; ) drop
	-? ( 4drop ; ) nspr >=? ( 4drop ; )
	dup 3 sfl setsz ;

|---- decodificar / expandir
:getcolor | base layer -- color
	over $ffffffff and 24 >> 1 =? ( 2drop $ffffff and 2 << xpal + d@ ; ) drop
	+ 2 << xpal + d@ ;

:expandcol | o ci --		; usa A
	dup 7 << wcol + >a
	+ 3 << xcols + d@+ $ffffffff and swap d@			| m b
	over 0? ( 3drop ; ) drop
	0 ( 32 <?							| m b i
		pick2 over >> 1 and
		1? ( pick2 pick2 getcolor da! ) drop
		4 a+ 1+ ) 3drop ;

:smexpand | n --
	ab[
	smorg wcol SENT 32768 dfill
	0 ( 1024 <? 2dup expandcol 1+ ) 2drop
	]ba ;

|---- comprimir el pad -> cbuf (tira) y cbo (base relativa a la region)
| compresion moderada, dentro de la region del sprite: una columna mezclada se busca en los
| ultimos 128 colores (puede solapar el final) y un color uniforme en toda la region.
| B = fin de la tira en cbuf
#MIX $10000000000					| "colores mezclados": fuera del rango de un color

:unic | u c -- u'					; acumula colores: u = SENT ninguno, color, o MIX
	SENT =? ( drop ; )
	swap SENT =? ( drop ; )
	=? ( ; ) drop MIX ;

:uniform | cw lo hi -- u			; usa A
	over - 1+ swap 2 << rot + >a	| n
	SENT swap						| u n
	( 1? 1- da@+ rot swap unic swap ) drop ;

:findc | c -- adr			; busca el color en la region; si no esta lo agrega
	cbuf ( b> <? d@+ pick2 =? ( drop nip 4 - ; ) drop ) drop
	db!+ b> 4 - ;

:okc | d -- 0/1				; usa A ; entra el color de A+ sobre d ? (SENT = comodin)
	da@+
	SENT =? ( 2drop 1 ; ) over =? ( 2drop 1 ; ) drop
	SENT =? ( drop 1 ; ) drop 0 ;

:fits | src dst n -- 1/0		; usa A
	rot >a
	( 1? 1- swap d@+ okc 0? ( nip nip ; ) drop swap )
	2drop 1 ;

:find | src n p -- src n p'	; primer p' >= p donde entra (puede pasar el final); si no, b>
	( b> <?
		pick2 over b> over - 2 >> pick4 min fits
		1? ( drop ; ) drop
		4 + ) ;

:put | p -- p+4			; usa A y B ; pasado el final agrega, adentro solo llena
	da@+
	over b> >=? ( drop db!+ 4 + ; ) drop
	SENT =? ( drop 4 + ; )
	over d! 4 + ;

:merge | src n p --
	rot >a swap
	( 1? 1- swap put swap ) 2drop ;

:share | src n p -- p'			; ubica la columna desde p, devuelve donde quedo
	find dup >r merge r> ;

:compresscol | ci --			; usa A y B ; ci = columna en dcols
	dup 3 << dcols + d@ $ffffffff and			| ci m
	swap 1023 and swap							| k m
	0? ( drop 0 swap 2 << cbo + d! ; )
	dup ctz swap msb pick2 7 << wcol + -rot		| k cw lo hi
	pick2 pick2 pick2 uniform
	MIX <>? (									| k cw lo hi u
		nip nip nip findc						| k adr
		cbuf - 2 >> $1000000 or swap 2 << cbo + d! ; ) drop
	over - 1+									| k cw lo n
	swap rot over 2 << +						| k n lo src
	rot											| k lo src n
	b> 512 - cbuf max share						| k lo p		ventana de 128 colores
	cbuf - 2 >> swap -							| k base
	swap 2 << cbo + d! ;

:compress | n -- largo
	ab[
	cbuf >b
	smorg ( dup compresscol 1+ 1023 and? ) drop	| las 1024 columnas del sprite
	b> cbuf - 2 >> ]ba ;

|---- region: mover la cola, corregir bases, colocar
:movecols | from to count --
	ab[
	over pick3 <? ( drop						| asc: copia hacia abajo
		rot 2 << dpal + >a swap 2 << dpal + >b
		( 1? 1- da@+ db!+ ) drop
		]ba ; ) drop
	pick2 over + 1- 2 << dpal + >a					| desc: de atras hacia adelante
	over over + 1- 2 << dpal + >b
	nip nip ( 1? 1- da@ -4 a+ db! -4 b+ ) drop
	]ba ;

:shiftbases | from delta --
	ab[
	ncols pick2 - 0 max						| from delta n
	rot 3 << dcols + 4 + >a						| delta n
	( 1? 1- da@ pick2 + da! 8 a+ ) 2drop
	]ba ;

:placebases | ps org --		; usa A y B: A = columnas del sprite, B = cbo
	3 << dcols + >a cbo >b
	1024 ( 1? 1-
		da@ $ffffffff and 1? ( drop db@ pick2 + )
		4 a+ da! 4 a+ 4 b+ ) 2drop ;

:placeregion | n --		; usa A y B ; copia cbuf a la region de n y fija las bases
	ab[
	dup smorg swap dup smrs swap smrl				| org ps len
	over 2 << dpal + >b cbuf >a
	( 1? 1- da@+ db!+ ) drop					| org ps
	swap placebases
	]ba ;

:shiftregions | ow dl n --	; cola de la tira corrida dl: inicios y bases de los sprites siguientes
	dup sflafter
	dup smrs pick3 +						| ow dl n tf
	dup pick3 + npal pick2 - movecols
	dup 1+ ( nspr <? dup 3 << rst + dup d@ pick4 + swap d! 1+ ) drop
	1+ nspr <? ( dup smorg pick2 shiftbases ) drop
	nip 'npal +! ;

:smcommit
	open 0 <? ( drop ; ) drop
	wdirty 0? ( drop ; ) drop
	open compress open smrl					| nw ow
	over over -							| nw ow dl
	npal over + pmax >? ( 4drop 1 'ssmerr ! ; ) drop
	dup 1? ( pick2 pick2 open shiftregions ) drop
	pick2 open 3 << rst + 4 + d!
	open placeregion
	open 1 sfl
	open smrs dup pick4 + 1- pdmk
	dup 1? ( open smrs npal 1- pdmk ) drop
	0 'wdirty ! 3drop ;

|---- API: abrir / editar
::ssm_edit | n --
	-? ( drop ; ) nspr >=? ( drop ; ) open =? ( drop ; )
	smcommit
	wdirty 1? ( 2drop ; ) drop		| no entra: no perder los cambios
	dup smexpand 'open !
	0 'wdirty ! ;

::ssm_flush smcommit ;
::ssm_close smcommit wdirty 1? ( drop ; ) drop -1 'open ! ;

:vok | n -- 1/0		; abre n, 1 si quedo abierto
	dup ssm_edit open =? ( drop 1 ; ) drop 0 ;

::ssm_vget | n ci layer -- 0/bit
	rot smorg rot + 3 << dcols + d@ $ffffffff and swap 1 swap << and ;

::ssm_vocc! | on n ci layer --
	pick2 vok 0? ( drop 4drop ; ) drop
	pick2 smorg pick2 + 3 << dcols +				| on n ci l va
	pick3 1 sfl 1 'wdirty !
	pick4 1? ( drop dup d@ 1 pick3 << or swap d! 4drop ; ) drop
	dup d@ 1 pick3 << nand swap d!
	swap 7 << swap 2 << + wcol + SENT swap d!
	2drop ;

::ssm_vcol! | color n ci layer --
	pick2 vok 0? ( drop 4drop ; ) drop
	swap 7 << swap 2 << + wcol +					| color n addr
	rot swap d!
	1 sfl 1 'wdirty ! ;

::ssm_vcol@ | n ci layer -- color
	pick2 open =? ( drop swap 7 << swap 2 << + wcol + d@ nip ; ) drop
	rot smorg rot + 3 << dcols + 4 + d@ swap getcolor ;

|---- acceso directo al pad del abierto
:colma | ci -- adr		; mascara de la columna ci del abierto
	open 10 << + 3 << dcols + ;

::ssm_pad wcol ;
::ssm_mask | ci -- adr
	colma ;
::ssm_dirty
	open -? ( drop ; ) drop
	1 'wdirty ! open 1 sfl ;

|---- por rango (sobre el abierto)
#rx0 #rz0 #rl0 #rx1 #rz1 #rl1 #rlm #rc

:smsrt | a b -- lo hi
	2dup <? ( drop ; ) drop swap ;
:smclp | a b -- lo hi		; ordenado y recortado; lo > hi si queda fuera
	smsrt 31 min swap 0 max swap ;

:rbox | x0 z0 l0 x1 z1 l1 --	; deja la caja ordenada y recortada en rx0..rl1, rlm = mascara de capas
	>r rot r> smclp 'rl1 ! 'rl0 !					| x0 z0 x1 z1
	rot swap smclp 'rz1 ! 'rz0 !					| x0 x1
	smclp 'rx1 ! 'rx0 !
	1 rl1 rl0 - 1+ << 1- rl0 << $ffffffff and 'rlm !
	rl0 rl1 >? ( -1 'rz1 ! ) drop ;	| capas fuera: no recorrer columnas

:reach | 'xt --		; xt: ci --
	ab[
	rz0 ( rz1 <=?
		rx0 ( rx1 <=?
			over 5 << over + pick3 ex
			1+ ) drop
		1+ ) 2drop
	]ba ;

:rdone
	1 'wdirty ! open 1 sfl ;

:fillcol | ci --		; usa A
	dup colma dup d@ rlm or swap d!
	7 << wcol + rl0 2 << + >a
	rl1 rl0 - 1+ ( 1? 1- rc da!+ ) drop ;

:erasecol | ci --		; usa A
	dup colma dup d@ rlm nand swap d!
	7 << wcol + rl0 2 << + >a
	rl1 rl0 - 1+ ( 1? 1- SENT da!+ ) drop ;

:paintcol | ci --		; usa A
	dup colma d@ $ffffffff and swap 7 << wcol + rl0 2 << + >a	| m
	rl0 ( rl1 <=?
		over over >> 1 and 1? ( rc da! ) drop 4 a+
		1+ ) 2drop ;

::ssm_fill | color x0 z0 l0 x1 z1 l1 --
	rbox 'rc !
	open -? ( drop ; ) drop
	'fillcol reach rdone ;

::ssm_erase | x0 z0 l0 x1 z1 l1 --
	rbox
	open -? ( drop ; ) drop
	'erasecol reach rdone ;

::ssm_paint | color x0 z0 l0 x1 z1 l1 --
	rbox 'rc !
	open -? ( drop ; ) drop
	'paintcol reach rdone ;

|---- un solo voxel (sobre el abierto), fuera de 0..31 no hace nada
:v1ci | x z l -- l ci		; ci = -1 si queda fuera o no hay abierto
	pick2 pick2 or over or
	-32 and? ( drop nip nip -1 ; ) drop
	open -? ( drop nip nip -1 ; ) drop
	-rot ssm_ci ;

:v1adr | l ci -- adr			; voxel en el pad
	7 << wcol + swap 2 << + ;

| no test
::ssm_fillv | color x z l --
	v1ci |-? ( 3drop ; )						| color l ci
	dup colma dup d@ 1 pick4 << or swap d!
	v1adr d!
	rdone ;

::ssm_erasev | x z l --
	v1ci |-? ( 2drop ; )						| l ci
	dup colma dup d@ 1 pick4 << nand swap d!
	v1adr SENT swap d!
	rdone ;

::ssm_paintv | color x z l --
	v1ci |-? ( 3drop ; )						| color l ci
	dup colma d@ pick2 >> 1 and
	0? ( 4drop ; ) drop
	v1adr d!
	rdone ;

::ssm_clear | n --
	vok 0? ( drop ; ) drop
	ab[ open 13 << dcols + >a 1024 ( 1? 1- 0 da! 8 a+ ) drop ]ba
	wcol SENT 32768 dfill
	rdone ;

::ssm_copy | dst src --
	over -? ( 3drop ; ) nspr >=? ( 3drop ; ) over =? ( 3drop ; ) drop
	-? ( 2drop ; ) nspr >=? ( 2drop ; )
	dup vok 0? ( 3drop ; ) drop
	smcommit
	wdirty 1? ( 3drop ; ) drop
	dup smsx over smly pick2 smrw pick4 setsz			| d s
	over 3 sfl
	ab[ dup 13 << dcols + >a over 13 << dcols + >b
	1024 ( 1? 1- da@ db! 8 a+ 8 b+ ) drop ]ba			| d s
	drop 'open !
	rdone ;

|---- undo: copia del sprite abierto (n, mascaras, pad)
::ssm_snapsz 135172 ;
::ssm_snap | 'dst --
	open -? ( drop -1 swap d! ; )		| dst open
	over d!								| dst
	ab[ open 13 << dcols + >a dup 4 + >b
	1024 ( 1? 1- da@ db!+ 8 a+ ) drop ]ba
	4100 + wcol 131072 cmove ;

::ssm_rest | 'src --
	dup d@ -? ( 2drop ; ) nspr >=? ( 2drop ; )
	vok 0? ( 2drop ; ) drop
	ab[ dup 4 + >a open 13 << dcols + >b
	1024 ( 1? 1- da@+ db! 8 b+ ) drop ]ba
	4100 + wcol swap 131072 cmove
	rdone ;

|---- GPU: columnas empaquetadas al tamanio real
:pk1 | lm v -- m b		; una columna: mascara recortada a los layers y su base (0 si vacia)
	dup $ffffffff and rot and					| v m
	0? ( nip 0 ; )
	swap 32 >> ;

:packrow | lm sx --		; usa A y B: sx columnas de A hacia B (ambos avanzan)
	( 1? 1- over a@+ pk1 swap db!+ db!+ ) 2drop ;

:packspr | n dst --		; usa A y B ; sx*rw columnas (mascara d, base d) de n en dst
	ab[ >b
	dup smly 1 swap << 1- $ffffffff and swap			| lm n
	dup smsx swap							| lm sx n
	dup smorg 3 << dcols + swap					| lm sx p n
	smrw								| lm sx p r
	( 1? 1-
		over >a pick3 pick3 packrow
		swap 256 + swap ) 4drop
	]ba ;

::ssm_image | --
	smcommit
	here								| imagen
	"SSV2" d@ , nspr , smax 10 << , pmax ,
	here sprt nspr 3 << cmove nspr 3 << 'here +!
	here 0 smax 13 << cfill
	0 ( nspr <? dup dup 13 << here + packspr 1+ ) drop
	smax 13 << 'here +!
	here dpal pmax 2 << cmove pmax 2 << 'here +!
	'here ! ;

:uprow | 'upspr i -- 'upspr i		; entrada i de la tabla
	dup 3 << 8 over sprt +			| s i off len adr
	pick4 ex ;
:upcol | 'upcols i -- 'upcols i		; columnas del sprite i
	dup pbuf packspr
	dup 13 << over smnc 3 << pbuf	| c i off len adr
	pick4 ex ;

:syncspr | 'upcols 'upspr i -- 'upcols 'upspr i
	dup open =? ( wdirty 1? ( 2drop ; ) drop ) drop	| sin comprimir: no subirlo
	dup sdirty + c@ $ff and			| c s i f
	2 and? ( pick2 pick2 uprow 2drop )
	1 and? ( pick3 pick2 upcol 2drop )
	drop
	0 over sdirty + c! ;

::ssm_sync | 'upcols 'uppal 'upspr --
	>r swap r>							| p c s
	smcommit
	0 ( nspr <? syncspr 1+ ) drop 2drop	| p
	pd0 pd1 <=? (						| p pd0
		pd0 2 << pd1 pd0 - 1+ 2 << dpal pd0 2 << +
		pick4 ex ) drop
	drop
	pdclr ;

|---- compresion completa (tiras compartidas con comodines, igual que vox2x) -> .ssv
#fpmax #fp #fh #fnp #fabort #hcnt #fsn
#HM 524287
#WINDOW 128
#sst * 128							| colores de la columna que se graba (fsn entradas)

:fmatch | i -- 1/0					; la columna sst entra en la tira a partir de i
	fsn fnp pick2 - min				| i lim
	0 ( over <?						| i lim j
		dup 2 << 'sst + d@
		SENT <>? (
			over pick4 + 2 << fp + d@
			SENT <>? ( over <>? ( 4drop drop 0 ; ) ) drop
		) drop
		1+ ) 3drop 1 ;

:fmset | p k -- p k
	dup 2 << 'sst + d@ SENT =? ( drop ; )
	pick2 pick2 + 2 << fp + d! ;

:fmerge | p --
	dup fsn + fpmax >? ( 2drop 1 'fabort ! ; ) drop
	dup fsn + fnp >? (							| p fin
		fnp ( over <? SENT over 2 << fp + d! 1+ ) drop
		dup 'fnp ! ) drop
	0 ( fsn <? fmset 1+ ) 2drop ;

:fhash | -- h
	2166136261 0 ( fsn <?
		dup 2 << 'sst + d@ rot xor 16777619 * $ffffffff and swap 1+ ) drop
	dup 15 >> xor HM and ;

:fhfind | h -- P0/0
	16 ( 1? 1- swap
		dup HM and 2 << fh + d@
		0? ( 3drop 0 ; )
		dup fmatch 1? ( drop nip nip ; ) 2drop
		1+ swap )
	2drop 0 ;

:fhins | p h --
	hcnt 393216 >=? ( 3drop ; ) drop
	16 ( 1? 1- swap						| p n h
		dup HM and 2 << fh + dup d@		| p n h adr v
		0? ( drop nip nip d! 1 'hcnt +! ; ) 2drop
		1+ swap )
	3drop ;

:fwfind | -- P0/0
	fnp WINDOW - 1 max
	( fnp <? dup fmatch 1? ( drop ; ) drop 1+ ) drop 0 ;

:ffind | -- P0
	fhash								| h
	dup fhfind 1? ( nip dup fmerge ; ) drop
	fwfind 1? ( dup fmerge swap over swap fhins ; ) drop
	fnp dup fmerge swap over swap fhins ;

#ocols #osp #svoc #svo #svsx #svrw #svlm #scull #sv0 #svc #szt #svox #svoz #svol
#hdr * 16

:nmask | z x -- m		; mascara de la columna (z,x) (ya recortada) del sprite que se graba, 0 si esta fuera
	-? ( 2drop 0 ; ) svsx >=? ( 2drop 0 ; )
	swap -? ( 2drop 0 ; ) svrw >=? ( 2drop 0 ; )
	svoz + 5 << swap svox + + svo + 3 << dcols + d@ $ffffffff and svol >> svlm and ;

:hidmask | z x m -- hm	; capas con los 6 vecinos llenos
	-rot								| m z x
	2dup 1- nmask						| m z x a
	pick2 pick2 1+ nmask and
	pick2 1- pick2 nmask and
	pick2 1+ pick2 nmask and
	nip nip								| m a
	over and over 1 << and swap 1 >> and ;

:colhm | z x m -- hm
	scull 0? ( 4drop 0 ; ) drop
	hidmask ;

:putl | b lo v l -- b lo v l		; la capa l, si su bit esta en v, pasa a sst
	over over >> 1 and 0? ( drop ; ) drop
	dup svol + pick4 swap getcolor		| b lo v l color
	over pick4 - 2 << 'sst + d! ;

:savecol0 | z x --
	over svoz + 5 << over svox + + svo + 3 << dcols +		| z x va
	dup d@ $ffffffff and svol >> svlm and					| z x va m
	0? ( 4drop ; )
	dup svoc 3 << ocols + d!
	dup msb over ctz - 1+ 'fsn !
	'sst SENT 32 dfill
	swap 4 + d@ swap					| z x b m
	>r -rot r>							| b z x m
	dup >r colhm r>						| b hm m
	dup ctz -rot						| b lo hm m
	swap nand							| b lo v		capas visibles
	over ( 2dup >> 1? drop putl 1+ )	| b lo v l 0
	2drop drop nip						| lo
	SENT 0 ( fsn <? swap over 2 << 'sst + d@ unic swap 1+ ) drop
	MIX <>? ( 'sst d! 1 'fsn ! drop
		ffind $1000000 or svoc 3 << ocols + 4 + d! ; ) drop
	ffind swap - svoc 3 << ocols + 4 + d! ;

:savecol | z x --
	savecol0 1 'svoc +! ;

| caja de salida de un sprite (6 bytes en szt): sx ly rw, corrimiento x z capa
:span | m -- cnt
	dup msb swap ctz - 1+ ;

:boxfull | n --			; usa A
	dup smsx ca!+ dup smly ca!+ smrw ca!+ 0 ca!+ 0 ca!+ 0 ca! ;

:boxcrop | n --			; usa A
	bboxn 0? ( 3drop 1 ca!+ 1 ca!+ 1 ca!+ 0 ca!+ 0 ca!+ 0 ca! ; )
	pick2 span ca!+ dup span ca!+ over span ca!+		| mx mz ml
	rot ctz ca!+ swap ctz ca!+ ctz ca! ;

:prepspr | n --		; tamanio de salida y corrimiento (recorte al bounding box si ssm_crop! 1)
	ab[
	dup sv0 - 3 << szt + >a
	scrop 1? ( drop boxcrop ]ba ; ) drop
	boxfull ]ba ;

:loadbox | 'box --		; usa A ; parametros del sprite que se graba
	>a
	ca@+ $ff and 'svsx !
	ca@+ $ff and 1 swap << 1- $ffffffff and 'svlm !
	ca@+ $ff and 'svrw !
	ca@+ $ff and 'svox !
	ca@+ $ff and 'svoz !
	ca@ $ff and 'svol ! ;

:savespr | n --
	dup smorg 'svo !
	sv0 - 3 <<							| off
	ab[ dup szt + loadbox ]ba
	dup osp + svoc over d!				| off oa
	4 + swap szt + 3 cmove
	0 ( svrw <? 0 ( svsx <? 2dup savecol 1+ ) drop 1+ ) drop ;

:totcols | -- cnt
	0 0 ( svc <? dup 3 << szt + dup c@ $ff and swap 2 + c@ $ff and * rot + swap 1+ ) drop ;

:savefile | "file" --
	smcommit
	wdirty 1? ( 2drop ; ) drop
	here									| f here0
	dup 'szt ! svc 3 << 'here +!
	sv0 ( sv0 svc + <? dup prepspr 1+ ) drop
	totcols									| f here0 tc
	here dup 'osp ! svc 3 << +
	dup 'ocols ! over 3 << +
	dup 'fp ! npal 2 + 2 << +
	dup 'fh ! 2097152 +
	'here !
	osp 0 svc 3 << cfill
	ocols 0 pick2 3 << cfill
	fh 0 2097152 cfill
	SENT fp d! 1 'fnp ! 0 'fabort ! 0 'hcnt ! npal 2 + 'fpmax !
	0 'svoc !
	sv0 ( sv0 svc + <? dup savespr 1+ ) drop
	"SSV2" d@ 'hdr d! svc 'hdr 4 + d! dup 'hdr 8 + d! fnp 'hdr 12 + d!
	'hdr 16 pick4 save						| f here0 tc
	osp svc 3 << pick4 append
	ocols over 3 << pick4 append
	fp fnp 2 << pick4 append
	drop 'here ! drop
	fabort 1? ( 1 'ssmerr ! ) drop ;

:svset | first cnt -- ok		; rango de sprites a grabar (recortado a los que existen)
	over -? ( 3drop 0 ; ) drop
	nspr pick2 - min 'svc !
	'sv0 !
	svc 1 <? ( drop 0 ; ) drop 1 ;

::ssm_saver | "file" first cnt --
	svset 0? ( 2drop ; ) drop 0 'scull ! savefile ;
::ssm_savecr | "file" first cnt --
	svset 0? ( 2drop ; ) drop 1 'scull ! savefile ;
::ssm_save | "file" --
	0 nspr ssm_saver ;
::ssm_savec | "file" --
	0 nspr ssm_savecr ;
::ssm_save1 | "file" n --
	1 ssm_saver ;
::ssm_savec1 | "file" n --
	1 ssm_savecr ;

|---- carga de .ssv completo -> individual
#ln #lc #ltab #lcols #lpal #lo #lx #ly #lz

:ldfld | n --		; campos de la entrada n de la tabla del archivo
	3 << ltab +
	dup d@ 'lo !
	4 + c@+ $ff and 'lx !
	c@+ $ff and 'ly !
	c@ $ff and 'lz ! ;

:ldone? | -- 1/0		; la entrada leida con ldfld es valida
	lx dimok 0? ( ; ) drop
	ly dimok 0? ( ; ) drop
	lz dimok 0? ( ; ) drop
	lo lx lz * + lc >? ( drop 0 ; ) drop 1 ;

:ldok? | -- 1/0
	0 ( ln <?
		dup ldfld
		ldone? 0? ( nip ; ) drop
		1+ ) drop 1 ;

:loadmap | n --		; columnas del archivo (z*sx+x) -> 1024 por sprite (z*32+x)
	dup ldfld
	lx ly lz pick3 setsz
	dup 10 << over 3 << sprt + d!
	ab[
	0 ( lz <?							| n z
		dup lx * lo + 3 << lcols + >a
		dup 5 << pick2 10 << + 3 << dcols + >b
		lx ( 1? 1- a@+ b!+ ) drop
		1+ ) 2drop
	]ba ;

:smloadspr | n --
	dup smexpand dup compress					| n nw
	npal over + pmax >? ( 3drop 1 'ssmerr ! ; ) drop
	over 3 << rst +
	npal over d! over swap 4 + d!				| n nw
	over placeregion
	nip 'npal +! ;

::ssm_load | "file" --
	here swap load here - 16 <? ( drop 1 'ssmerr ! ; ) drop
	here d@ "SSV2" d@ <>? ( drop 1 'ssmerr ! ; ) drop
	here 4 + d@ 'ln ! here 8 + d@ 'lc !
	ln smax >? ( drop 1 'ssmerr ! ; ) drop
	here 16 + 'ltab ! ltab ln 3 << + 'lcols ! lcols lc 3 << + 'lpal !
	ldok? 0? ( drop 1 'ssmerr ! ; ) drop
	sprt 0 smax 4 << cfill
	dcols 0 smax 13 << cfill
	sdirty 0 smax cfill
	0 ( ln <? dup loadmap 1+ ) drop
	ln 'nspr ! 0 'npal ! -1 'open ! 0 'wdirty !
	lpal 'xpal !
	0 ( nspr <? dup smloadspr 1+ ) drop
	dcols 'xcols ! dpal 'xpal !
	sdirty 3 nspr cfill
	pdclr 0 npal 1- pdmk ;

|---- carga del primer sprite de un .ssv en el sprite n (usa el pad del abierto)
:ld1col | lm ci src --		; usa A y B ; columna src del archivo -> mascara y pad de la columna ci
	>a
	da@+ $ffffffff and rot and				| ci m
	2dup swap colma d!
	0? ( 2drop ; )
	swap 7 << wcol + >b
	da@										| m b
	0 ( 32 <?								| m b i
		pick2 over >> 1 and
		1? ( pick2 pick2 getcolor db! ) drop
		4 b+ 1+ ) 3drop ;

:ldparse | "file" -- ok		; lee el .ssv en here y valida la cabecera y todos los sprites
	here swap load here - 16 <? ( drop 0 ; ) drop
	here d@ "SSV2" d@ <>? ( drop 0 ; ) drop
	here 4 + d@ 'ln ! here 8 + d@ 'lc !
	ln 1 <? ( drop 0 ; ) drop
	here 16 + 'ltab ! ltab ln 3 << + 'lcols ! lcols lc 3 << + 'lpal !
	ldok? ;

:ldrow | n lm z -- n lm z		; usa A y B ; la fila z del archivo
	0 ( lx <?						| n lm z x
		pick2 pick2 5 << pick2 +	| n lm z x lm ci
		pick3 lx * pick3 + lo + 3 << lcols +
		ld1col
		1+ ) drop ;

:ldone | idx n --		; sprite idx del archivo (leido con ldparse) pasa al sprite n (usa el pad)
	swap ldfld							| n
	dup ssm_clear
	open over <>? ( 2drop ; ) drop
	lx ly lz pick3 setsz dup 3 sfl
	1 ly << 1- $ffffffff and			| n lm
	lpal 'xpal !
	ab[ 0 ( lz <? ldrow 1+ ) drop ]ba
	2drop
	dpal 'xpal !
	rdone ;

::ssm_load1 | "file" n -- ok
	smcommit
	wdirty 1? ( 3drop 0 ; ) drop
	swap ldparse 0? ( nip ; ) drop
	0 swap ldone 1 ;

::ssm_loadr | "file" first cnt -- n
	smcommit
	wdirty 1? ( 4drop 0 ; ) drop
	swap -? ( 3drop 0 ; ) nspr >=? ( 3drop 0 ; )	| f cnt first
	swap nspr pick2 - min							| f first cnt
	rot ldparse 0? ( nip nip ; ) drop				| first cnt
	dup ( 1? 1- pick2 over + ssm_clear ) drop
	ssm_close
	0 ( over ln min <?								| first cnt i
		dup dup pick4 + ldone
		1+ ) drop
	2drop
	ssm_close
	ln ;

|---- insertar / sacar un sprite (la cantidad total no cambia)
:smblank | n --		; sprite vacio de 1x1x1
	dup 13 << dcols + 0 8192 cfill
	dup 10 << over 3 << sprt + d!
	1 1 1 pick3 setsz
	3 sfl ;

::ssm_del | n --
	-? ( drop ; ) nspr >=? ( drop ; )
	smcommit
	wdirty 1? ( 2drop ; ) drop
	dup ssm_clear ssm_close
	( nspr 1- <?
		dup 1+ 3 << sprt + @ over 3 << sprt + !
		dup 1+ 3 << rst + @ over 3 << rst + !
		dup 13 << dcols + over 1+ 13 << dcols + 8192 cmove
		dup 10 << over 3 << sprt + d!
		dup 3 sfl
		1+ ) drop
	nspr 1- dup smblank 3 << rst + npal over d! 0 swap 4 + d! ;

::ssm_ins | n --
	-? ( drop ; ) nspr >=? ( drop ; )
	smcommit
	wdirty 1? ( 2drop ; ) drop
	nspr 1- ssm_clear ssm_close
	nspr 2 - ( over >=?
		dup 3 << sprt + @ over 1+ 3 << sprt + !
		dup 3 << rst + @ over 1+ 3 << rst + !
		dup 1+ 13 << dcols + over 13 << dcols + 8192 cmove
		dup 1+ 10 << over 1+ 3 << sprt + d!
		dup 1+ 3 sfl
		1- ) drop							| n
	dup smblank
	dup nspr 1- <? ( dup 1+ 3 << rst + d@ over 3 << rst + d! ) drop
	0 swap 3 << rst + 4 + d! ;

|==================================================================
| ex voxhist.r3
|==================================================================
| voxhist - deshacer / rehacer de varios niveles para un sprite de ssmulti
| PHREDA 2026
|
| Anillo de HMAX copias completas (ssm_snap). Deshacer y rehacer intercambian
| el sprite abierto con su copia, sin memoria extra por nivel.
|
|   h_ini      una vez, despues de ssm_ini: reserva la memoria en here
|   h_reset    olvida el historial (al cambiar de sprite)
|   h_push     -- adr   antes de modificar el sprite abierto; adr = la copia
|   h_undo     h_redo
|   hnu hnr    niveles que se pueden deshacer / rehacer

#HMAX 32		| potencia de 2
##hnu ##hnr
#hbase			| posicion en el anillo de la entrada mas vieja
#hbuf #htmp

:hadr | i -- adr
	hbase + HMAX 1 - and ssm_snapsz * hbuf + ;

::h_ini | --
	here 'htmp ! ssm_snapsz 'here +!
	here 'hbuf ! HMAX ssm_snapsz * 'here +! ;

::h_reset | --
	0 'hnu ! 0 'hnr ! 0 'hbase ! ;

::h_push | -- adr
	hnu HMAX >=? ( 1 'hbase +! -1 'hnu +! ) drop
	hnu hadr dup ssm_snap
	1 'hnu +!  0 'hnr ! ;

:hswap | adr --		; intercambia el sprite abierto con la copia
	htmp ssm_snap
	dup ssm_rest
	htmp ssm_snapsz cmove ;

::h_undo | --
	hnu 0? ( drop ; ) drop
	-1 'hnu +!  hnu hadr hswap  1 'hnr +! ;

::h_redo | --
	hnr 0? ( drop ; ) drop
	hnu hadr hswap  1 'hnu +!  -1 'hnr +! ;
