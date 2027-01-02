|MEM 256
| demofwd -- democull con transparentes (pasada forward) y preview
| PHREDA 2026
|
| La lista de instancias de ss3d se rehace en cada frame:
|  - los objetos moviles (lista 'objlst') se actualizan y se escriben TODOS: no hay culling por objeto
|  - la ciudad es estatica y esta en una cuadricula de CITYN x CITYN celdas (una calle cada STREET celdas,
|    el resto son manzanas de 2x2 edificios). Las instancias de cada celda estan ya codificadas (c_enc):
|    por frame solo se prueban las celdas (esfera contra frustum y 'drawdist') y se copian los rangos
|  - el tapado de camara es opcional (F5): lo que queda entre la camara y el jugador. Las celdas que el
|    segmento no toca se copian igual; solo las que toca se emiten objeto por objeto
|  - todo se escribe en las instancias 1..n (la 0 es el jugador) y ss3dlen! indica cuantas se dibujan
|
|  flechas: mover   espacio: saltar
|  F1: +1 objeto movil   F2: +50   F3: culling de celdas si/no   F4: distancia de dibujo
|  F5: objetos que tapan al jugador (entre la camara y el jugador): no / transparentes / ocultos
|      los transparentes salen de la lista de ss3d y se dibujan con rlforward.r3 (fwd_copy + alpha)
|  F9: culling por caja de los moviles si/no
|  F6: sombras del sol si/no (el sol se define en lightsun; la direccion de la luz es la de las sombras)
|  F7: recuadro de preview si/no   RePag/AvPag: cambia el sprite del preview (fwd_preview, abajo a la izquierda)
|  F8: busca el limite de objetos: agrega hasta que los fps bajen de FPSMIN y refina por biseccion
|      (otra vez F8 cancela). Los fps se miden cada FPSWIN ms y se ven en la primera linea.
|-----
^r3/lib/rand.r3

^r3/util/glgfx.r3
^r3/lib/svox/ss3d.r3
^r3/lib/svox/sccull.r3
^r3/lib/svox/rlforward.r3
^r3/lib/svox/rlgrid.r3

|---------------------------------
:LIM     40.0 ;		| los moviles rebotan en +-LIM (x z)
:OBJMAX  $1ffff ;		| objetos en la lista maestra (131071)

#objcnt 0
#objlst 0
#nvis 0				| instancias escritas este frame (incluye al jugador)
#cullmov 1			| 1 = culling por caja XZ de los moviles
#cullon 1			| 1 = culling de celdas de la ciudad activo
#occmode 1			| lo que tapa al jugador: 0 = nada, 1 = transparente, 2 = oculto
#prview 1			| 1 = recuadro de preview
#prsel 0			| sprite del preview
#prang 0			| giro del preview
#drawdist 90.0		| distancia maxima de dibujo (en z de camara), solo para las celdas

|--- ciudad estatica por cuadricula
:CITYN   64 ;			| celdas por lado
:CELLSZ  16.0 ;			| lado de una celda
:STREET  4 ;			| una calle cada STREET celdas
:CITYHALF CITYN CELLSZ * 2/ ;
#c_rmax 0				| radio de la celda mas grande
#ncity 0				| objetos de la ciudad (cada piso de edificio es un objeto)
#c_start 0 #c_count 0 #c_high 0	| por celda: primer objeto, cantidad y altura maxima (CITYN*CITYN qwords)
#c_lst 0				| registros de los objetos de la ciudad ordenados por celda (128 bytes c/u)
#c_enc 0				| las mismas instancias ya codificadas (32 bytes c/u), en el mismo orden
#cvis 0 #cdraw 0		| celdas visibles y objetos de la ciudad escritos en este frame
#cityslow 0			| 1 = todas las celdas objeto por objeto (para comparar)

|--- fps y busqueda del limite de objetos (F8)
:FPSMIN 30 ;			| fps que tiene que mantener
:FPSWIN 500 ;		| ventana de medicion (ms)

#fps 0				| fps de la ultima ventana
#fcnt 0 #ft0 0		| frames de la ventana y su comienzo (ms)
#stress 0			| 0 = apagado, 1 = subiendo, 2 = biseccion
#slo 0 #shi 0		| cantidad de objetos que dio fps bien / mal
#slim -1			| ultimo limite encontrado (-1 = todavia ninguno)
#slimmax 0			| 1 = no hubo limite: se llego al maximo de la lista o de las instancias

| registro de objeto: 16 celdas de 8 bytes (128 bytes)
|  0 x  1 y  2 z  3 q  4 scale  5 spr  6 color  7 radio    <- orden de ss3dset
|  8 vx 9 vy 10 vz 11 movil(1/0) 12 angulo
:]obj | n -- adr
	7 << objlst + ;

|---------------------------------
|--- crear objetos
| radio de la esfera que envuelve la caja del sprite (16.16)
#maxr 0
:objrad | scale spr -- r
	>b
	b> ss3dLX dup *
	b> ss3dLY dup * +
	b> ss3dLZ dup * +
	32 << sqrt		| sqrt(suma)<<16 = raiz en 16.16
	*. 0.005 *.
	dup maxr max 'maxr ! ;		| radio mayor: margen de la caja

| ciudad: cada edificio es una pila de pisos; un piso es el sprite BLOQUE (16x16x16 voxeles, ver mkcity.r3)
| escalado para que mida c_bw de lado. Los registros son iguales a los de los moviles.
:BLOQUE 6 ;				| sprite del bloque en media/ssv/city.ssv
:]city | n -- adr
	7 << c_lst + ;
:c_x | i -- x		| centro de la celda i (en x o en z)
	CELLSZ * CITYHALF neg + CELLSZ 2/ + ;

#c_bx #c_bz #c_bw #c_bf #c_bsx #c_bcol #c_maxh #c_cx #c_cz #c_i
:c_color | -- color	| tinte pastel
	$a0 $ff randminmax 24 <<
	$a0 $ff randminmax 16 << or
	$a0 $ff randminmax 8 << or ;
:c_floor | k --		| piso k del edificio actual
	ncity ]city >a
	c_bx a!+
	c_bw over * c_bsx BLOQUE ss3dfloor + a!+		| y: apoyado en el piso, k pisos arriba
	c_bz a!+
	0 rxyz>q16 a!+							| q (sin giro)
	c_bsx a!+ BLOQUE a!+					| scale y sprite
	c_bcol a!+
	c_bw dup *. 3 * 4 / sqrt. a!+			| radio de la caja
	0 a!+ 0 a!+ 0 a!+						| vx vy vz
	0 a!+ 0 a!+								| estatico, angulo
	drop 1 'ncity +! ;
:c_bld | x z --		| un edificio de 1 a 6 pisos
	'c_bz ! 'c_bx !
	3.8 5.0 randminmax 'c_bw !
	1 7 randminmax 'c_bf !
	c_bw 100 * BLOQUE ss3dLX / 'c_bsx !
	c_color 'c_bcol !
	0 ( c_bf <? dup c_floor 1+ ) drop
	c_bw c_bf * c_maxh max 'c_maxh ! ;
:c_bldo | dx dz --		| edificio en el centro de la manzana + (dx dz) con algo de variacion
	-0.5 0.5 randminmax + c_cz + swap
	-0.5 0.5 randminmax + c_cx + swap
	c_bld ;
:c_block | c --			| manzana de 2x2 edificios
	dup CITYN mod c_x 'c_cx !
	CITYN / c_x 'c_cz !
	-3.7 -3.7 c_bldo 3.7 -3.7 c_bldo -3.7 3.7 c_bldo 3.7 3.7 c_bldo ;
:c_block? | c -- flag	| no es calle
	dup CITYN mod STREET mod 0? ( 2drop 0 ; ) drop
	CITYN / STREET mod 0? ( drop 0 ; ) drop 1 ;

:c_s@ | c -- n		; primer objeto de la celda
	3 << c_start + @ ;
:c_n@ | c -- n		; cantidad de objetos de la celda
	3 << c_count + @ ;
:c_h@ | c -- h		; altura del edificio mas alto
	3 << c_high + @ ;

:c_build
	here 'c_start ! CITYN CITYN * 3 << 'here +!
	here 'c_count ! CITYN CITYN * 3 << 'here +!
	here 'c_high ! CITYN CITYN * 3 << 'here +!
	here 'c_lst ! CITYN CITYN * 24 * 7 << 'here +!	| lugar para 24 pisos por celda
	here 'c_enc ! CITYN CITYN * 24 * 5 << 'here +!
	0 'ncity !
	0 ( CITYN CITYN * <? dup 'c_i !
		ncity c_i 3 << c_start + !
		0 'c_maxh !
		c_i c_block? 1? ( drop c_i c_block 0 ) drop
		ncity c_i c_s@ - c_i 3 << c_count + !
		c_maxh c_i 3 << c_high + !
		c_maxh 2/ CELLSZ 0.72 *. + c_rmax max 'c_rmax !
		1+ ) drop ;

:+obj
	objcnt OBJMAX >=? ( drop ; ) drop
	3.0 6.0 randminmax 2 5 randminmax		| scale spr (dude, globe, mono)
	objcnt ]obj >a
	-30.0 30.0 randminmax a!+				| x
	1.0 8.0 randminmax a!+					| y
	-30.0 30.0 randminmax a!+				| z
	0 a!+									| q (se calcula con el angulo)
	over a!+ dup a!+						| scale spr
	$ffffff00 $ff randmax $fc and or a!+	| color (sin glow)
	objrad a!+								| radio
	-0.1 0.1 randminmax a!+					| vx
	0 a!+									| vy
	-0.1 0.1 randminmax a!+					| vz
	1 a!+									| movil
	$ffff randmax a!+						| angulo
	1 'objcnt +! ;

|---------------------------------
|--- mover los objetos moviles
| avanza en x o z y rebota en +-LIM
:movax | 'pos 'vel --
	>b >a
	a@ b@ +
	dup abs LIM >? ( 2drop b@ neg b! ; )
	drop a! ;

| avanza en y con gravedad y rebota en el piso
:movay | 'pos 'vel --
	>b >a
	a@ b@ +
	0.5 <? ( drop b@ abs b! a@ )
	a!
	-0.001 b@ + b! ;

:upobj | adr -- adr
	dup 88 + @ 0? ( drop ; ) drop
	dup dup 64 + movax
	dup 8 + over 72 + movay
	dup 16 + over 80 + movax
	dup 96 + >a
	a@ 300 + $ffff and dup a!			| angulo += 300
	16 << rxyz>q16 over 24 + ! ;

|---------------------------------
|--- jugador y camara
#vd #vr #vpz
#pxp #pyp #pzp
#prot

#camEye -4.0 1.0 0.0
#camTo  0.0 0.0  0.0
#camUp  0.0 1.0  0.0

#camEyeD 0 0 0
#camDist 4.0
#camRot

#cF 0 0 0		| adelante
#cR 0 0 0		| derecha
#cU 0 0 0		| arriba
#tanV #tanH #secV #secH

| base de la camara y pendientes del frustum
:camvec
	'cF 'camTo v3= 'cF 'camEye v3-
	'cF v3nor
	'cR 'cF v3= 'cR 'camUp v3vec
	'cR v3nor
	'cU 'cR v3= 'cU 'cF v3vec
	camFov 'tanV !
	camFov rl_w rl_h 16 <</ *. 'tanH !
	tanH tanV cull_lens
	1.0 tanV dup *. + sqrt. 'secV !
	1.0 tanH dup *. + sqrt. 'secH ! ;

:camera
	pyp pzp 1.5 + pxp 'camTo !+ !+ !

	prot 0.5 + neg camrot - 0.02 *. 'camrot +!

	'camEyeD >a
	camrot sincos
	camDist *. pxp + a!+
	3.0 a!+
	camDist *. pyp + a!+

	'camEye >a 'camEyeD >b
	a@ b@+ over - 0.05 *. + a!+
	a@ b@+ over - 0.05 *. + a!+
	a@ b@+ over - 0.05 *. + a!+

	'camEye 'camTo 'camUp rl_camera | 'eye 'to 'up --
	camvec
	;

|---------------------------------
|--- visibilidad
#rel 0 0 0			| centro (objeto o celda) - camara
#zz #rr

| esfera contra frustum: near, distancia y los 4 planos laterales (solo se usa con las celdas de la ciudad)
:sphvis? | -- flag
	zz rr + camNear <? ( drop 0 ; ) drop
	zz rr - drawdist >? ( drop 0 ; ) drop
	'cR 'rel v3ddot abs | xx
	zz tanH *. rr secH *. + >? ( drop 0 ; ) drop
	'cU 'rel v3ddot abs | yy
	zz tanV *. rr secV *. + >? ( drop 0 ; ) drop
	1 ;

|--- oclusion: objetos entre la camara y el jugador
| fase ancha: esfera contra segmento camara -> centro del jugador
| fase fina:  caja orientada del objeto (ss3dhit), ya escrito en la instancia nvis
| alpha de los objetos que tapan (0..255)
:OCCALPHA 70 ;
:OCCM 0.6 ;				| margen junto al jugador que no se oculta
#occd 0 0 0				| jugador - camara
#ocF 0 0 0				| idem, normalizado
#occlen					| largo del segmento
#occt					| parametro (0..1) hasta donde un impacto oculta
#occc					| 1 = la esfera del objeto actual corta el segmento

:occsetup
	'occd >a pxp a!+ pzp 0.5 + a!+ pyp a!
	'occd 'camEye v3-
	'ocF 'occd v3= 'ocF v3nor
	'occd v3len 1 max 'occlen !
	1.0 OCCM occlen /. - 'occt ! ;

:occl? | -- flag
	'ocF 'rel v3ddot				| z sobre el segmento
	dup rr + 0 <=? ( 2drop 0 ; ) drop		| el objeto queda detras de la camara
	dup rr - occlen >=? ( 2drop 0 ; ) drop	| pasado el jugador
	dup *.							| z^2
	'rel dup v3ddot swap -			| distancia^2 al segmento
	rr dup *.
	<? ( drop 1 ; ) drop 0 ;

:vis? | adr -- adr		; solo la fase ancha del tapado: no se descarta ningun objeto
	0 'occc !
	occmode 0? ( drop ; ) drop
	'rel over v3= 'rel 'camEye v3-
	dup 56 + @ 'rr !
	occl? 'occc ! ;

| escribe el objeto en la siguiente instancia libre
:drawobj | adr --
	>b b@+ b@+ b@+ b@+ b@+ b@+ b@+ nvis ss3dset ;

| la caja de la instancia nvis (recien escrita) corta el segmento antes del margen
:occ? | -- flag
	occc 0? ( ; ) drop
	'camEye 'occd nvis ss3dhit
	0 >=? ( occt <? ( drop 1 ; ) ) drop 0 ;

:occ>fwd | la instancia nvis ya escrita pasa a la lista de transparentes (modo 1)
	occmode 1 =? ( nvis OCCALPHA fwd_copy ) drop ;

:addvis | adr --
	vis?
	nvis ss3dmax <? ( drop drawobj
		occ? 1? ( drop occ>fwd ; ) drop
		1 'nvis +! ; ) 2drop ;

|--- ciudad: las instancias de todos los edificios se codifican una vez, en c_enc, en el orden de las celdas
:c_code
	0 ( ncity <? dup 1+ 'nvis ! dup ]city drawobj 1+ ) drop
	c_enc 3dss_array 32 + ncity 5 << cmove
	1 'nvis ! ;

:c_sph | c --		| deja en rel, rr y zz la esfera que envuelve a la celda
	dup c_h@ 2/						| c hy
	dup CELLSZ 0.72 *. + 'rr !
	'rel >a
	over CITYN mod c_x a!+
	a!+
	CITYN / c_x a!
	'rel 'camEye v3-
	'cF 'rel v3ddot 'zz ! ;

:c_slow? | -- flag	| el segmento camara-jugador toca la celda: hay que emitirla objeto por objeto
	cityslow 1? ( ; ) drop
	occmode 0? ( ; ) drop
	occl? ;

#c_gn #c_nv0
:c_slow | c --		| objeto por objeto (con el tapado de camara)
	dup c_s@ swap c_n@
	( 1? 1- over ]city addvis swap 1+ swap ) 2drop ;

:c_fast | c --		| copia el rango ya codificado y le pone a cada instancia su indice
	dup c_n@ 'c_gn !
	nvis c_gn + ss3dmax >? ( 2drop ; ) drop
	c_s@ 5 << c_enc +
	nvis 5 << 3dss_array +
	dup >a swap
	c_gn 5 << cmove
	0 ( c_gn <? dup nvis + 16 << a> d@ $ffff and or a> d! 32 a+ 1+ ) drop
	c_gn 'nvis +! ;

:c_cell | c --
	dup c_n@ 0? ( 2drop ; ) drop
	dup c_sph
	cullon 1? ( drop sphvis? 0? ( 2drop ; ) ) drop
	1 'cvis +! nvis 'c_nv0 !
	c_slow? 0? ( drop c_fast nvis c_nv0 - 'cdraw +! ; ) drop
	c_slow nvis c_nv0 - 'cdraw +! ;

:SHADOWM 8.0 ;		| margen extra: una sombra puede entrar desde fuera de la vista

:c_idx | v -- i		; celda de una coordenada x o z
	CITYHALF + CELLSZ / 0 max CITYN 1- min ;

#c_i0 #c_i1 #c_j1
:c_range | --			; solo las celdas dentro de la caja (mismo orden que el recorrido total)
	'camEye 'cF 'cR 'cU drawdist c_rmax cullframe
	cl_xa c_idx 'c_i0 !  cl_xb c_idx 'c_i1 !  cl_zb c_idx 'c_j1 !
	cl_za c_idx ( c_j1 <=?
		c_i0 ( c_i1 <=?
			over CITYN * over + c_cell
			1+ ) drop
		1+ ) drop ;

:c_frame
	0 'cvis ! 0 'cdraw !
	cullon 1? ( drop c_range ; ) drop
	0 ( CITYN CITYN * <? dup c_cell 1+ ) drop ;

:addmov | adr --
	cullmov 0? ( drop addvis ; ) drop
	boxvis? 0? ( 2drop ; ) drop addvis ;

| rehace la lista de instancias: jugador (0) + ciudad + moviles (sin culling por objeto)
:cullobjs
	fwd_reset
	1 'nvis !
	occsetup
	c_frame
	'camEye 'cF 'cR 'cU drawdist maxr SHADOWM + cullframe
	0 ( objcnt <?
		dup ]obj upobj addmov
		1+ ) drop
	nvis ss3dlen!
	'camEye fwd_sort ;

|---------------------------------
|----- player
#walk ( 2 2 2 2 ) 

:jugador
	pxp pzp 0.5 + pyp

	prot 0.25 -
	$ffff and 16 << rxyz>q16

	5.0
	msec 7 >> $3 and 'walk + c@
	$ffffff00
	0 ss3dset

	1.4
	1.0 1.0 1.0
	pxp pzp 2.0 + pyp 1.0 +
	rl_point_light | int cr cg cb x y z --

	|--- update
	prot neg sincos
	vd *. 'pxp +!
	vd *. 'pyp +!
	vr prot + 'prot !

	pzp vpz +
	0 <=? ( drop 0 'pzp ! 0 'vpz ! ; )
	'pzp !
	-0.005 'vpz +!
	;

|-------------------------------
#ddi 2
#ddl 30.0 60.0 90.0 150.0 400.0

:nextdd
	ddi 1+ 5 mod 'ddi !
	ddi 3 << 'ddl + @ 'drawdist ! ;

|--- fps y busqueda del limite
:setobjs | n --		; deja la lista con n objetos (agrega o recorta) y reinicia la ventana de fps
	OBJMAX min
	( objcnt over <? drop +obj ) drop
	'objcnt !
	0 'fcnt ! msec 'ft0 ! ;

:stressdone | n --	; limite encontrado: la lista queda con n objetos
	dup 'slim ! setobjs 0 'stress ! ;

:stressgood			| los fps alcanzan con objcnt objetos
	objcnt 'slo !
	stress 1 =? ( drop
		objcnt OBJMAX >=? ( drop 1 'slimmax ! objcnt stressdone ; ) drop
		nvis ss3dmax >=? ( drop 1 'slimmax ! objcnt stressdone ; ) drop
		objcnt dup 2 >> 250 max + setobjs ; ) drop
	shi slo - 8 <=? ( drop slo stressdone ; ) drop
	slo shi + 2/ setobjs ;

:stressbad			| los fps no alcanzan con objcnt objetos
	objcnt 'shi ! 2 'stress !
	shi slo - 8 <=? ( drop slo stressdone ; ) drop
	slo shi + 2/ setobjs ;

:stressstep			| hay una medicion nueva de fps
	stress 0? ( drop ; ) drop
	fps FPSMIN <? ( drop stressbad ; ) drop
	stressgood ;

:stresskey			| F8: empieza la busqueda, o la cancela
	stress 0? ( drop
		0 'slo ! 0 'shi ! -1 'slim ! 0 'slimmax ! 1 'stress !
		0 'fcnt ! msec 'ft0 ! ; ) drop
	0 'stress ! ;

:fpsupd				| una vez por frame: cada FPSWIN ms calcula los fps
	1 'fcnt +!
	msec ft0 - FPSWIN <? ( drop ; )
	fcnt 1000 * over 2/ + swap / 'fps !		| redondeado: 30 fps clavados no deben dar 29
	0 'fcnt ! msec 'ft0 !
	stressstep ;

:stresshud
	16 176 fat
	stress 0? ( drop
		slim -? ( drop FPSMIN "F8: buscar el limite de objetos moviles (%d fps)" sprint ftext ; ) drop
		slimmax 1? ( drop FPSMIN slim ">=%d objetos moviles a %d fps (sin limite: tope de la lista o de las instancias)" sprint ftext ; ) drop
		FPSMIN ncity slim "limite: %d objetos moviles con %d de ciudad a %d fps" sprint ftext ; ) drop
	fps ncity objcnt "buscando: %d objetos moviles + %d de ciudad  fps:%d" sprint ftext ;

:hud
	fini
	2 'fscale !
	$ffffffff 'fcolor !
	16 16 fat
	fps ncity objcnt + nvis 1 - "visibles:%d  total:%d  fps:%d" sprint ftext
	16 48 fat
	cullon drawdist 16 >> cdraw cvis "celdas:%d  ciudad:%d  dist:%d  cull:%d" sprint ftext
	16 240 fat
	cullmov "F9 caja moviles:%d" sprint ftext
	16 80 fat
	fwd_n occmode "tapan:%d  transp:%d" sprint ftext
	16 112 fat
	ss3dshadow@ "sombras:%d" sprint ftext
	prview 1? ( 16 144 fat prsel ss3dLZ prsel ss3dLY prsel ss3dLX prsel ssnameid prsel "preview %d: %s  %dx%dx%d" sprint ftext ) drop
	stresshud
	fend ;

:juego
	camera				| antes de rl_frame_begin, que sube las matrices
	rl_frame_begin

	draw_grid

	jugador
	pxp pzp pyp 50.0 ss3dshadowarea	| sombras alrededor del jugador (x y z radio)
	cullobjs
	SS3Ddraw

	rl_frame_end

	prang 400 + $ffff and 'prang !
	prview 1? ( prsel prang fwd_preview 12 12 fwd_show ) drop

	hud

	GLUpdate
	fpsupd

	SDLkey
	>esc< =? ( exit )
	<f1> =? ( +obj )
	<f2> =? ( 50 ( 1? 1- +obj ) drop )
	<f3> =? ( 1 cullon - 'cullon ! )
	<f9> =? ( 1 cullmov - 'cullmov ! )
	<f4> =? ( nextdd )
	<f5> =? ( occmode 1 + 3 mod 'occmode ! )
	<f6> =? ( ss3dshadow@ 1 xor ss3dshadow! )
	<f7> =? ( 1 prview - 'prview ! )
	<f8> =? ( stresskey )
	<pgup> =? ( prsel 1 + n3dsprites mod 'prsel ! )
	<pgdn> =? ( prsel n3dsprites + 1 - n3dsprites mod 'prsel ! )

	<up> =? ( 0.1 'vd ! ) >up< =? ( 0 'vd ! )
	<dn> =? ( -0.1 'vd ! ) >dn< =? ( 0 'vd ! )
	<le> =? ( 0.01 'vr ! ) >le< =? ( 0 'vr ! )
	<ri> =? ( -0.01 'vr ! ) >ri< =? ( 0 'vr ! )
	<spc> =? ( vpz 0? ( 0.18 'vpz ! ) drop )

	drop
	;

:jugar
	ss3dreset
	0 'objcnt !
	c_build c_code
	200 ( 1? 1- +obj ) drop
	'juego SDLShow
	;

|-------------------------------------
:viewresize
	sw sh rl_resizewin
	fixFontResize ;

| sol: direccion HACIA el sol, color, intensidad (da tambien la direccion de las sombras)
:lightsun
	-0.5 8.0 -0.5  1.0 1.0 1.0 2.0 ss3dsun
	;

:load3d
	"media/ssv/city"
|	"media/ss/vox2"
|	"media/ss/sprites"
	dup $ffff ss3dload			| hasta 65535 instancias (el indice de instancia tiene 16 bits)
	ss3loadnames
	;

|-------------------------------------
: | <<<<<<<< Boot
	"play fwd" 1024 768 GLini GLInfo

	glgfx
	"media/img/VGA8x16.png" 8 16 fload txfont
	load3d
	rl_init
	1 rl_grid_init
	'viewresize SDLeventR
	2048 ss3dshadowini			| mapa 2048, grilla de ocupacion a mitad de resolucion
	0.25 0.0008 ss3dshadowbias	| bias fijo: escalas mezcladas (1..16), un bias automatico seguiria a la mayor
	lightsun
	1 ss3dshadow!
	256 256 fwd_init						| hasta 256 transparentes, preview de 256x256

	here 'objlst !
	OBJMAX 7 << 'here +!

	jugar

	rl_grid_free
	ss3dshadowend
	fwd_end
	rl_shutdown
	SS3Dshutdown
	GLend
	;
