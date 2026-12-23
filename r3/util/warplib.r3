| warplib.r3
| WARP: deformacion de texturas con una malla sobre SDL_RenderGeometry
| PHREDA 2026
|
| Dibuja CUALQUIER textura SDL (imagen, render target, textura de video, webcam, un
| frame de spritesheet) como una malla de 32 x 32 celdas en vez del quad de 4 vertices de
| sdl2gfx. Cada vertice pasa por dos palabras tuyas ("shaders" en r3): un DEFORMADOR
| (mueve la posicion y las coordenadas de textura) y un TINT SHADER (color, luz, alpha).
| La placa interpola todo: el costo es 33*33 vertices por dibujo, no ancho*alto pixels.
|
| USO MINIMO
|	^r3/lib/sdl2.r3
|	^r3/util/warplib.r3
|	...
|	wpreset				| (ya se hace al incluir; sirve para volver al estado base)
|	'wpf.wave 0.2 wpfx		| deformador + cantidad     0.2 = 20% del semitamano
|	'wptf.vign wptfx		| tint shader
|	tt wptime			| tiempo en segundos 16.16 (lo avanzas vos)
|	x y ang zoom tex wpsprite	| x y enteros (centro), ang en vueltas (1.0 = 360), zoom 16.16
|
| El estado (deformador, tint, uv, blend) queda fijo hasta que lo cambies o
| llames a wpreset: configuralo antes de cada dibujo que sea distinto.
|
| DIBUJAR
|	wpsprite | x y ang zoom tex --	centro x y (px), tamano de la textura por zoom (como spriteRZ)
|	wpimage  | x y w h tex --	esquina x y, tamano w h en px (como images de sdl2gfx)
|	wpquad   | x y ang hw hh tex --	x y 16.16 px (centro), ang en vueltas, hw hh semitamano en px
|
| ESTADO
|	wpreset				estado base: sin deformador ni tint shader,
|					blanco, textura completa, blend sin tocar
|	wpfx     | 'deformador amt --	deformador y su cantidad amt (16.16); 0 en 'deformador = ninguno
|	wptfx    | 'tintshader --	tint shader; 0 = ninguno
|	wptint   | argb --		tint $AARRGGBB (multiplica la textura; alpha = transparencia)
|	wptint4  | c00 c10 c11 c01 --	tint por esquina (arriba-izq, arriba-der, abajo-der, abajo-izq),
|					se interpola en toda la malla (degradados)
|	wpuv     | u0 v0 u1 v1 --	sub-rectangulo de la textura en 0..1.0 (16.16): un frame
|					de spritesheet, un recorte, un scroll de textura
|	wpuvall				textura completa
|	wpblend  | mode --		blend de la textura: -1 no tocar, 0 none, 1 alpha, 2 add,
|					4 mod, 8 mul (SDL_BLENDMODE). MOD y MUL ignoran el alpha
|	wptime   | t --		tiempo en segundos 16.16 que ven los shaders (wpt)
|	wpdrawer!| 'word --		quien emite la geometria (por defecto wprgdraw, que usa
|					SDL_RenderGeometry). Ver "OTRO DIBUJANTE"
|
| ESCRIBIR UN DEFORMADOR  (una palabra  --  que se ejecuta por vertice)
| Lee:      wpnx wpny   posicion del vertice normalizada, -1.0 .. 1.0 (16.16)
|           wpamt       la cantidad dada a wpfx
|           wpt         el tiempo de wptime
| Escribe:  wpdx wpdy   desplazamiento en fracciones del semitamano (1.0 = medio ancho/alto)
|           wpdu wpdv   desplazamiento de las coordenadas de textura (1.0 = todo el sub-rect)
|           wpdl        luz 0..1.0 (oscurece el rgb del vertice)       [por defecto 1.0]
|           wpda        alpha 0..1.0 (multiplica el alpha del vertice) [por defecto 1.0]
| Todo lo que no escribas queda en 0 (1.0 en wpdl y wpda). Ejemplo, una onda con luz:
|	:onda
|		wpny 0.7 *. wpt 0.3 *. +	| fase
|		dup sin wpamt *. 'wpdx !	| mueve en x
|		cos 0.15 *. 0.85 + 'wpdl ! ;	| mas oscuro en los valles
|	'onda 0.2 wpfx
|
| ESCRIBIR UN TINT SHADER  (una palabra  --  que se ejecuta por vertice, despues del deformador)
| Lee wpnx wpny wpt wpdl wpda wpc;  escribe wpc ($AARRGGBB, el color del vertice antes
| de aplicar luz y alpha), wpdl, wpda.   Ejemplo:
|	:tintrojo wpc $ff000000 and $ff4040 or 'wpc ! ;
|
| DEFORMADORES INCLUIDOS  (se pasan como 'wpf.wave; wpamt = cantidad, 0.2 = 20%)
|  clasicos    wpf.wave wpf.ripple wpf.twirl wpf.bulge wpf.skew wpf.tear wpf.flip wpf.jelly
|              wpf.mirror wpf.mirror4 (espejos: mueven las coordenadas de textura)
|              wpf.swing    pendulo: el papel cuelga y gira desde el centro del borde de arriba
|  papel       wpf.crumple  bola de papel arrugado <-> papel plano, ciclo de ~8 s con pausa en
|                           los extremos. wpamt = profundidad de las arrugas; la bola se encoge
|                           a ~20% del tamano. Las arrugas se ven por posicion y por luz (wpdl)
|              wpf.roll     se enrolla desde un lado y se desenrolla (10 s). Cada ciclo gira 45
|                           grados: recorre las 8 direcciones (4 lados y 4 diagonales). El rollo
|                           crece con el papel que junta. wpamt no se usa
|              wpf.curl     una esquina se despega en un rollo grande, con sombra. Sin wpamt
|              wpf.fold     plega en dos (x), en cuatro (y) y desdobla (12 s). Sin wpamt
|              wpf.accordion fuelle que se comprime con pliegues que cambian altura y luz
|              wpf.flag     borde izquierdo fijo, la onda crece hacia la derecha
|              wpf.blinds   persiana de 8 tiras que giran; wpamt 0.2 = llegan a quedar de canto
|  agua/lente  wpf.drops    tres gotas con ondas circulares que se apagan
|              wpf.shock    anillo estrecho que sale del centro y empuja hacia afuera
|              wpf.fisheye wpf.pinch   lente que abulta / chupa el centro, respirando
|              wpf.melt     derretido: lo de abajo chorrea con ritmo distinto por columna
|              wpf.heat     espejismo: mueve la textura (wpdu wpdv), no la malla
|              wpf.cylinder wpf.globe  envuelve la imagen en un cilindro / una esfera
|  rotura      wpf.glitch   franjas que saltan de lado a saltos (7 por segundo)
|              wpf.explode  estallido: los vertices salen disparados, se desvanecen y se
|                           rearman (aprox. por vertice: la malla comparte vertices, no hay
|                           trozos sueltos con rotacion propia)
|
| TINT SHADERS INCLUIDOS  (el tint multiplica la textura: no puede desaturarla)
|              wptf.rainbow wptf.vign wptf.scan wptf.pulse
|              wptf.sepia   tinte marron calido con vineta suave
|              wptf.duo     duotono: degradado diagonal celeste -> naranja
|              wptf.grad    degradado animado rosa <-> celeste
|              wptf.vhs     scanlines que parpadean y una banda oscura que sube
|              wptf.neon    borde brillante y centro oscuro
|              wptf.burn    papel que se quema desde los bordes (brasa naranja y negro)
|
| NOTAS
| - Las coordenadas de textura se limitan a 0..1.0 del sub-rectangulo: no hay "wrap".
| - Deformadores y tint shaders se ejecutan con el registro A apuntando al buffer de vertices:
|   no deben usar A (si lo necesitan, protegerlo con ab[ ... ]ba). B esta libre.
| - La luz solo oscurece (el tint multiplica la textura, no puede pasar de 255).
| - La malla es fija: 32 x 32 celdas (33 x 33 vertices). La deformacion es por vertice y
|   SDL interpola linealmente en cada celda: un detalle mas fino que una celda se ve facetado.
| - wprgdraw le aplica el blend a la textura (SDL_SetTextureBlendMode); si dibujas con
|   alpha en una imagen cargada hace falta wpblend 1.
|
| OTRO DIBUJANTE  (por ej. un decoder de video que dibuja su propia textura)
| wpdraw llena el buffer wpvert (wpnv = 1089 vertices SDL_Vertex de 20 bytes) y llama a la
| palabra de wpdrawer!; el buffer wpidx (wpni = 6144 indices int32) se arma una sola vez al
| incluir la libreria. Esa palabra no recibe nada en la pila y
| lee wptex (el valor que diste como "tex" a wpquad/wpsprite/wpimage: puede ser un handle
| en vez de una textura), 'wpvert wpnv 'wpidx wpni. Ejemplo con ffmpeg.r3:
|	:vdraw wptex 'wpvert wpnv 'wpidx wpni VideoPoly ;
|	'vdraw wpdrawer!   ...   x y ang hw hh video wpquad
| Para volver al dibujante normal:  'wprgdraw wpdrawer!
|
| VARIABLES COMPARTIDAS (##): wpnx wpny wpamt wpt wpdx wpdy wpdu wpdv wpdl wpda wpc
|                            wptex  y los buffers wpvert wpidx   (constantes: wpnv wpni)
|=====================================================================

^r3/lib/sdl2.r3
^r3/lib/math.r3
^r3/lib/color.r3

:WPG 32 ;			| celdas por lado (fijo)
:WPS 11 ;			| 16 - 5: paso de una celda en 16.16 = 1<<WPS (1.0 / 32)
::wpnv 1089 ;		| vertices de la malla (WPG+1)^2
::wpni 6144 ;		| indices de la malla WPG*WPG*6

##wpvert * 22000		| (32+1)^2 vertices x 20 bytes
##wpidx * 25000		| 32*32*6 indices x 4 bytes
##wptex

#wpuf * 136		| u (float32) de cada columna: se calcula una vez por malla
#wpgv #wpvf		| v de la fila (grilla y float32)
#wpbm -1
#wpu0 #wpv0 #wpux 1.0 #wpvx 1.0 #wpuw 1.0 #wpvh 1.0
#wpc00 #wpc10 #wpc11 #wpc01 #wptg
#wpfxw #wptfw
#wpx #wpy #wpexx #wpexy #wpeyx #wpeyy	| centro y ejes del quad (ya con hw hh y el giro)

##wpamt ##wpt
##wpnx ##wpny ##wpdx ##wpdy ##wpdu ##wpdv ##wpdl ##wpda ##wpc

::wprgdraw | -- (lee wptex wpbm)
	wpbm 0 >=? ( wptex over SDL_SetTextureBlendMode ) drop
	SDLrenderer wptex 'wpvert wpnv 'wpidx wpni SDL_RenderGeometry ;

#wpdrawer 'wprgdraw

:spread | c -- s	canales argb en carriles de 16 bits (B R G A en 0 16 32 48)
	dup $ff00ff and swap $ff00ff00 and 24 << or ;

:lerpc | a b t -- c	interpola dos colores argb, t 0..1.0
	8 >> rot spread over 256 swap - *	| b t a*(256-t)
	-rot swap spread * +			| a*i+b*t en carriles
	8 >> $ff00ff00ff00ff and
	dup $ff00ff and swap 24 >> $ff00ff00 and or ;

#wprl #wprr		| color izq/der de la fila (tint4)

:wpshade | argb -- argb	aplica luz (rgb) y alpha
	wpdl 1.0 - wpda 1.0 - or 0? ( drop ; ) drop | <<for burn shader
	dup 24 >> $ff and wpda 1.0 clamp0max 8 >> * 8 >> 24 <<
	swap wpdl 1.0 clamp0max 8 >> shadow8 or ;

:wprgba | argb -- abgr ; SDL_Vertex guarda los bytes r g b a: intercambia rojo y azul
	dup $ff00ff00 and swap
	dup 16 >> $ff and swap $ff and 16 << or or ;

:wpfu | i -- float32	u del vertice: de la tabla salvo que el deformador toque wpdu
	wpdu 0? ( drop 2 << 'wpuf + d@ ; )
	swap WPS << + 1.0 clamp0max wpuw *. wpu0 + f2fp ;

:wpfv | -- float32	v del vertice: el de la fila salvo que el deformador toque wpdv
	wpdv 0? ( drop wpvf ; )
	wpgv + 1.0 clamp0max wpvh *. wpv0 + f2fp ;

:wpvertex | i --	columna i de la fila actual (wpgv, wpny)
	0 'wpdx ! 0 'wpdy ! 0 'wpdu ! 0 'wpdv ! 1.0 'wpdl ! 1.0 'wpda !
	dup WPS << 1 << 1.0 - 'wpnx !
	wpfxw 1? ( dup ex ) drop
	wpnx wpdx + wpny wpdy +				| i X Y
	over wpexx *. over wpeyx *. - wpx + f2fp da!+
	wpeyy *. swap wpexy *. + wpy + f2fp da!+	| i
	wpc00 'wpc !
	wptg 1? ( wprl wprr pick3 WPS << lerpc 'wpc ! ) drop	| (i en pick3 por el valor de wptg)
	wptfw 1? ( dup ex ) drop
	wpc wpshade wprgba da!+
	wpfu da!+ wpfv da!+ ;

#wpbx #wpby		| parte del x e y de pantalla que no cambia en la fila
#wprow			| palabra que arma una fila

:wprowfx | --	fila con deformador o tint shader: vertice por vertice
	0 ( WPG <=? dup wpvertex 1 + ) drop ;

:wprowplain | --	fila sin deformador ni tint shader: solo posicion, color y uv
	wpx wpny wpeyx *. - 'wpbx !
	wpny wpeyy *. wpy + 'wpby !
	wpc00 'wpc !
	0 ( WPG <=?
		dup 12 << 1.0 -				| i nx   (12 = WPS + 1)
		dup wpexx *. wpbx + f2fp da!+
		wpexy *. wpby + f2fp da!+		| i
		wptg 1? ( wprl wprr pick3 WPS << lerpc 'wpc ! ) drop
		wpc wprgba da!+
		dup 2 << 'wpuf + d@ da!+ wpvf da!+
		1 + ) drop ;

:wpmesh
	'wprowplain 'wprow !
	wpfxw wptfw or 1? ( 'wprowfx 'wprow ! ) drop
	'wpuf >a
	0 ( WPG <=? dup WPS << wpuw *. wpu0 + f2fp da!+ 1 + ) drop
	'wpvert >a
	0 ( WPG <=?					| j
		dup WPS << 'wpgv !
		wpgv 1 << 1.0 - 'wpny !
		wpgv wpvh *. wpv0 + f2fp 'wpvf !
		wptg 1? ( wpc00 wpc01 wpgv lerpc 'wprl ! wpc10 wpc11 wpgv lerpc 'wprr ! ) drop
		wprow ex
		1 + ) drop ;

|----- estado
::wpfx | 'deformador amt --
	'wpamt ! 'wpfxw ! ;

::wptfx | 'tintshader --
	'wptfw ! ;

::wptint | argb --
	'wpc00 ! 0 'wptg ! ;

::wptint4 | c00 c10 c11 c01 --
	'wpc01 ! 'wpc11 ! 'wpc10 ! 'wpc00 ! 1 'wptg ! ;

::wpuv | u0 v0 u1 v1 --
	'wpvx ! 'wpux ! 'wpv0 ! 'wpu0 !
	wpux wpu0 - 'wpuw !
	wpvx wpv0 - 'wpvh ! ;

::wpuvall | --
	0 0 1.0 1.0 wpuv ;

::wpblend | mode --
	'wpbm ! ;

::wptime | t --
	'wpt ! ;

::wpdrawer! | 'word --
	'wpdrawer ! ;

::wpreset | --
	-1 'wpbm ! 0 'wpfxw ! 0 'wptfw ! 0 'wpamt !
	$ffffffff wptint wpuvall
	'wprgdraw wpdrawer! ;

|----- dibujo
:wpxf | x y ang hw hh --
	>r >r $ffff and sincos			| x y sin cos   (r: hh hw)
	r> dup pick3 * 'wpexy ! over * 'wpexx !
	r> dup pick3 * 'wpeyx ! * 'wpeyy !
	drop 'wpy ! 'wpx ! ;

:wpdraw | tex --
	'wptex !
	wpmesh
	wpdrawer ex ;

::wpquad | x y ang hw hh tex --
	>r wpxf r> wpdraw ;

::wpsprite | x y ang zoom tex --
	dup >r SDLTexwh				| x y ang zoom w h
	pick2 17 *>> swap pick2 17 *>>		| x y ang zoom hh hw
	swap rot drop				| x y ang hw hh
	>r >r -rot 16 << swap 16 << swap rot	| x16 y16 ang
	r> r> r> wpquad ;

::wpimage | x y w h tex --	rectangulo de esquina x y y tamano w h (px enteros), como images de sdl2gfx
	>r 2/ swap 2/ swap			| x y hw hh
	2swap swap pick3 + swap pick2 +	| hw hh X Y
	16 << swap 16 << swap 2swap		| X Y hw hh
	0 -rot r> wpquad ;

|----- deformadores
#wptc #wpts #wph #wpd #wpk

::wpf.wave
	wpny 0.7 *. wpt 0.3 *. +
	dup sin wpamt *. 'wpdx !
	cos 0.15 *. 0.85 + 'wpdl !
	wpnx 0.7 *. wpt 0.23 *. + sin wpamt *. 'wpdy ! ;

::wpf.ripple
	wpnx wpny distfast 1.5 *. wpt 0.6 *. - 'wph !
	wph sin wpamt *. 0.25 *.
	dup wpnx *. 'wpdx ! wpny *. 'wpdy !
	wph cos 0.15 *. 0.85 + 'wpdl ! ;

::wpf.twirl
	wpnx wpny distfast 1.0 swap - 0 max
	wpamt *. wpt 0.25 *. sin 0.4 *. 0.6 + *. 1 <<
	sincos 'wptc ! 'wpts !
	wpnx wptc *. wpny wpts *. - wpnx - 'wpdx !
	wpny wptc *. wpnx wpts *. + wpny - 'wpdy ! ;

::wpf.bulge
	wpnx wpny distfast 1.0 swap - 0 max
	wpamt *. wpt 0.4 *. sin *. 1.5 *.
	dup wpnx *. 'wpdx ! wpny *. 'wpdy ! ;

::wpf.skew
	wpt 0.15 *. sincos 'wptc ! 'wpts !
	wpny wpts *. wpamt *. 'wpdx !
	wpnx wptc *. wpamt *. 'wpdy !
	wpnx wpny *. wpamt *. 0.5 *. wpdx + 'wpdx ! ;

::wpf.tear
	wpny 3.0 *. wpt 2.0 *. + sin wpamt *. 'wpdx ! ;

::wpf.flip | giro en Y con perspectiva
	wpt 0.25 *. sin wpamt *. sincos 'wptc ! 'wpts !
	1.0 wpnx wpts *. 0.5 *. + 'wpd !
	wpnx wptc *. wpd /. wpnx - 'wpdx !
	wpny wpd /. wpny - 'wpdy !
	wptc abs 0.45 *. 0.55 + 'wpdl ! ;

::wpf.jelly
	wpt 1.3 *. sin wpamt *. wpnx *. 'wpdx !
	wpt 1.3 *. 0.5 + sin wpamt *. wpny *. 'wpdy !
	wpny 0.5 *. wpt 1.7 *. + sin wpamt *. 0.3 *. wpdx + 'wpdx ! ;

::wpf.mirror | espejo horizontal (pliega u)
	0.5 wpnx abs 2/ - wpnx 1.0 + 2/ - 'wpdu ! ;

::wpf.mirror4 | espejo en los dos ejes
	0.5 wpnx abs 2/ - wpnx 1.0 + 2/ - 'wpdu !
	0.5 wpny abs 2/ - wpny 1.0 + 2/ - 'wpdv ! ;

::wpf.crumple | bola de papel (wpk 1.0) -> papel plano (wpk 0)
	wpt 0.12 *. sin 1.25 *. 1.0 + 2/ 1.0 clamp0max 'wpk !
	wpnx wpny distfast 0.15 *. 0.65 + wpk *. 'wpd !		| encogimiento: mas en las esquinas
	wpnx 1.7 *. wpny 1.1 *. + 0.13 + sin 'wph !
	wpamt wpk *. 0.6 *.
	dup wpny 2.3 *. wpnx 0.9 *. - 0.41 + sin *. wpnx wpd *. - 'wpdx !
	wph *. wpny wpd *. - 'wpdy !
	1.0 wpnx 3.1 *. wpny 2.0 *. - 0.77 + sin abs - 0.45 *.	| pliegues oscuros
	0.5 wph 2/ - 0.2 *. + wpk *. 1.0 swap - 'wpdl ! ;

::wpf.roll | papel enrollado: 8 direcciones (lados y diagonales), una por ciclo
	wpt 0.1 *.						| fase: la parte entera cuenta los ciclos
	dup 16 >> 13 << sincos 'wptc ! 'wpts !			| direccion del ciclo (45 grados por ciclo)
	cos 1.25 *. 1.0 swap - 2/ 1.0 clamp0max			| q: 0 plano .. 1.0 enrollado
	wptc abs wpts abs + swap				| tm q   (tm = semilargo del papel en esa direccion)
	over swap *. 1 <<					| tm L   (L = papel enrollado)
	dup 0.1 *. 0.06 + 'wpd !				| wpd = radio del rollo
	wpny wptc *. wpnx wpts *. - abs wptc wpts *. abs 1 << *.	| tm L pd   (en diagonal la linea es mas corta lejos del centro)
	rot swap - 'wpk !					| L   wpk = semilargo de esta linea
	wpk swap - wpk neg max				| c = donde empieza el rollo en esta linea
	wpnx wptc *. wpny wpts *. + swap -			| s = papel mas alla de c en este vertice
	0 <=? ( drop ; )
	dup wpd 6.2832 *. /. 0.25 min				| s fi   (fi en vueltas, 1/4 = tapa del rollo)
	dup sin wpd *. rot -					| fi dt
	dup wptc *. 'wpdx ! wpts *. 'wpdy !
	sin 0.7 *. 1.0 swap - 'wpdl ! ;			| el rollo se oscurece hacia el borde

::wpf.swing | pendulo: el papel cuelga y gira alrededor del centro del borde superior
	wpt 0.35 *. sin wpamt *. 0.35 *. sincos 'wptc ! 'wpts !
	wpny 1.0 + 'wph !						| distancia al pivote
	wpnx wptc *. wph wpts *. - wpnx - 'wpdx !
	wpnx wpts *. wph wptc *. + wph - 'wpdy ! ;

::wpf.curl | una esquina (abajo a la derecha) se despega en un rollo grande, con sombra
	wpt 0.12 *. cos 1.25 *. 1.0 swap - 2/ 1.0 clamp0max	| q: 0 plano .. 1.0 despegado
	1.55 *. 1.4142 swap -					| c = donde empieza el rollo (sobre la diagonal)
	wpnx wpny + 0.7071 *. swap -				| s = papel mas alla de c
	0 >? (
		dup 1.885 /. 0.35 min				| s fi  (fi en vueltas, radio 0.3)
		dup sin 0.3 *. rot -				| fi dt
		0.7071 *. dup 'wpdx ! 'wpdy !
		sin 0.55 *. 1.0 swap - 'wpdl ! ; )
	-0.3 >? ( 0.3 + 1.1 *. 1.0 swap - 'wpdl ! ; )		| sombra sobre el papel plano
	drop ;

::wpf.fold | plegado en dos y en cuatro (ciclo de ~12 s): dobla en x, luego en y, y desdobla
	wpt 0.08 *. $ffff and 2 <<					| u 0..4.0
	dup dup 4.0 swap - min 1.0 clamp0max 0.5 *. sincos 'wptc ! 'wpts !	| 1er pliegue (en x)
	1.0 - dup 2.0 swap - min 1.0 clamp0max 0.5 *. sincos 'wph ! 'wpd !	| 2do pliegue (en y)
	wpnx 0 >? ( dup wptc 1.0 - *. 'wpdx ! wptc abs 0.4 *. 0.6 + 'wpdl ! ) drop
	wpny 0 >? ( dup wph 1.0 - *. 'wpdy ! wph abs 0.4 *. 0.6 + wpdl *. 'wpdl ! ) drop ;

::wpf.accordion | fuelle: se comprime en x; los pliegues cambian la altura y la luz
	wpt 0.4 *. sin 1.0 + 2/ wpamt *. 3.0 *. 1.0 clampmax 'wpk !	| compresion 0..1.0
	wpnx 3.0 *. 'wph !						| fase de los pliegues
	wpnx wpk *. 0.5 *. neg 'wpdx !
	wpny wph sin *. wpk *. 0.15 *. 'wpdy !
	wph cos 2/ 0.5 + wpk *. 0.35 *. 1.0 swap - 'wpdl ! ;

::wpf.flag | bandera: el borde izquierdo queda fijo y la onda crece hacia la derecha
	wpnx 1.0 + 2/ 'wph !						| 0 anclado .. 1.0 libre
	wpnx 0.8 *. wpt 0.7 *. - 'wpd !				| fase de la onda
	wpd sin wpnx 2.1 *. wpt 1.1 *. - sin 0.35 *. + wpamt *. wph *. 'wpdy !
	wpd cos wpamt *. wph *. 0.3 *. neg 'wpdx !
	wpd cos 2/ 0.5 swap - wph *. 0.4 *. 1.0 swap - 'wpdl ! ;

::wpf.blinds | persiana horizontal: 8 tiras (4 filas cada una) que giran sobre su eje
	wpt 0.35 *. sin 1.0 + 2/ wpamt *. 1.25 *. 0.25 min cos 'wptc !	| cos del giro: 1.0 plana .. 0 de canto
	wpny 1.0 + 2 << $ffff and 'wpd !				| posicion dentro de la tira
	wpd 0.5 - 0.25 *. wptc 1.0 - *. 'wpdy !
	wptc abs 0.55 *. 0.45 + 'wpdl !
	wpd 0? ( wptc 0.15 + 1.0 clampmax 'wpda ! ) drop ;		| la fila del borde entre tiras se desvanece

:wpdrop | x y f --	gota en x y; f 0..1.0 = edad (el frente avanza hasta 2.0)
	'wpk ! wpny swap - swap wpnx swap -			| ry rx
	over over distfast wpk 1 << -				| ry rx e   (e = distancia al frente)
	dup 3.0 *. sin swap abs 2.5 *. 1.0 swap - 0 max *.	| ry rx onda*envolvente
	1.0 wpk - *. wpamt *. 0.5 *.				| ry rx a
	dup 4.0 *. 1.0 clamp0max 1.0 swap - wpdl *. 'wpdl !
	swap over *. wpdx + 'wpdx !
	*. wpdy + 'wpdy ! ;

::wpf.drops | gotas en el agua: tres fuentes de ondas desfasadas
	-0.5 -0.3 wpt 0.2 *. $ffff and wpdrop
	0.6 0.4 wpt 0.2 *. 0.35 + $ffff and wpdrop
	0.1 -0.7 wpt 0.2 *. 0.7 + $ffff and wpdrop ;

::wpf.shock | onda de choque: un anillo estrecho sale del centro y empuja hacia afuera
	wpt 0.3 *. $ffff and 'wph !					| edad 0..1.0 (ciclo ~3.3 s)
	wpnx wpny distfast wph 1 << -				| e = distancia al frente
	abs 4.0 *. 1.0 swap - 0 max dup *.				| anillo estrecho 0..1.0
	1.0 wph - *. wpamt *. 2.0 *.					| a
	dup 0.5 *. 1.0 clampmax 1.0 swap - 'wpdl !
	dup wpnx *. 'wpdx ! wpny *. 'wpdy ! ;

::wpf.fisheye | lente de ojo de pez que respira
	wpnx dup *. wpny dup *. + 1.0 swap - 0 max			| 1 - r2
	wpt 0.35 *. sin 0.4 *. 0.6 + wpamt *. 3.0 *. *.
	dup wpnx *. 'wpdx ! wpny *. 'wpdy ! ;

::wpf.pinch | pellizco: el centro se chupa hacia adentro
	wpnx wpny distfast 1.0 swap - 0 max dup *.			| (1 - r)^2
	wpt 0.3 *. sin 0.4 *. 0.6 + wpamt *. 6.0 *. *. neg
	dup wpnx *. 'wpdx ! wpny *. 'wpdy ! ;

::wpf.melt | derretido: la parte de abajo chorrea con distinto ritmo por columna
	wpt 0.18 *. sin 1.0 + 2/ 'wph !					| avance 0..1.0
	wpny 1.0 + 2/ dup *. 'wpd !					| ((y+1)/2)^2: casi nada arriba
	wpnx 2.7 *. 0.3 + sin 0.4 *. 0.6 +				| ritmo de la columna
	wpd *. wph *. wpamt *. 3.0 *. 'wpdy !
	wpny 0.9 *. wpt 0.8 *. + sin wpd *. wph *. wpamt *. 0.5 *. 'wpdx !
	1.0 wph wpd *. 0.4 *. - 'wpdl ! ;

::wpf.heat | espejismo: el calor mueve la textura (uv) sin mover la malla
	wpny 1.5 *. wpt 1.1 *. - sin wpamt *. 0.15 *. 'wpdu !
	wpnx 1.2 *. wpt 0.9 *. + sin wpamt *. 0.12 *. 'wpdv ! ;

::wpf.cylinder | envuelve la imagen en un cilindro vertical
	wpt 0.3 *. sin 1.0 + 2/ wpamt *. 0.03 + 0.25 min 'wph !	| A: abertura en vueltas
	wpnx wph *. 'wpd !
	wpd sin wph sin /. wpnx - 'wpdx !
	wpd cos 0.55 *. 0.45 + 'wpdl ! ;

::wpf.globe | envuelve la imagen en una esfera
	wpt 0.28 *. sin 1.0 + 2/ wpamt *. 1.2 *. 0.04 + 0.25 min 'wph !	| A: abertura en vueltas
	wpnx wph *. sincos 'wptc ! 'wpts !				| longitud
	wpny wph *. sincos 'wpd ! 'wpk !				| latitud
	wpts wpd *. wph sin /. wpnx - 'wpdx !
	wpk wph sin /. wpny - 'wpdy !
	wptc wpd *. 0.65 *. 0.35 + 'wpdl ! ;

::wpf.glitch | franjas horizontales que saltan de lado a saltos (7 por segundo)
	wpt 7.0 *. 16 >> 40503 *					| paso de tiempo
	wpny 1.0 + 3 << 16 >> 9301 * 12345 + xor			| mezclado con la franja (16 franjas)
	2654435 * 4 >> $ffff and 'wph !				| hash
	wph 3 and 0? ( wph 4 >> $ff and 128 - 9 << wpamt *. 1.5 *. 'wpdx ! ) drop ;

::wpf.explode | estallido (aprox. por vertice): salen disparados, se desvanecen y se rearman
	wpt 0.15 *. cos 1.25 *. 1.0 swap - 2/ 1.0 clamp0max 'wpk !	| q: 0 entero .. 1.0 estallado
	wpnx 1.0 + 4 << 16 >> wpny 1.0 + 4 << 16 >>			| ix iy (0..32)
	19349663 * swap 73856093 * xor					| hash del vertice
	dup 13 >> xor 2654435 * 5 >> 'wph !
	wpk wpamt *. 'wpd !
	wpnx 4.0 *. wph $ff and 128 - 10 << + wpd *. 'wpdx !
	wpny 4.0 *. wph 8 >> $ff and 128 - 10 << + wpd *. 'wpdy !
	1.0 wpk 0.85 *. - 'wpda !
	1.0 wpk 0.4 *. - 'wpdl ! ;

|----- tint shaders
::wptf.rainbow | matiz hsv2rgb (color.r3), pastel
	wpnx wpny + 0.25 *. wpt 0.2 *. + 0.55 1.0 hsv2rgb
	wpc $ff000000 and or 'wpc ! ;

::wptf.vign
	wpnx dup *. wpny dup *. + 0.45 *. 1.0 swap - 0 max wpdl *. 'wpdl ! ;

::wptf.scan
	wpny 4.0 *. wpt 1.5 *. + sin 0.25 *. 0.75 + wpdl *. 'wpdl ! ;

::wptf.pulse
	wpt 0.7 *. wpnx 0.2 *. + sin 0.3 *. 0.7 + wpdl *. 'wpdl ! ;

::wptf.sepia | tinte sepia con un poco de vineta
	wpc $ff000000 and $e6c590 or 'wpc !
	wpnx dup *. wpny dup *. + 0.12 *. 1.0 swap - wpdl *. 'wpdl ! ;

::wptf.duo | duotono: degradado diagonal entre celeste y naranja
	$0060c8ff $00ffa060 wpnx wpny + 2/ 2/ 0.5 + 1.0 clamp0max lerpc
	wpc $ff000000 and or 'wpc ! ;

::wptf.grad | degradado animado entre rosa y celeste
	$00ff80c0 $0080d0ff wpny 0.3 *. wpt 0.25 *. + sin 2/ 0.5 + lerpc
	wpc $ff000000 and or 'wpc ! ;

::wptf.vhs | scanlines que parpadean y una banda de ruido que sube
	wpny 20.0 *. wpt 7.0 *. + sin 0.1 *. 0.9 +
	wpny wpt 0.35 *. $ffff and 1 << 1.0 - - abs		| distancia a la banda
	0.12 swap - 0 max 4.0 *. 1.0 swap - *.
	wpdl *. 'wpdl ! ;

::wptf.neon | borde brillante y centro oscuro
	wpnx abs wpny abs max 0.8 - 0 max 5.0 *. 1.0 clampmax	| g: 0 centro .. 1.0 borde
	dup 0.65 *. 0.35 + wpdl *. 'wpdl !
	$00ffffff $0040ffe0 rot lerpc wpc $ff000000 and or 'wpc ! ;

::wptf.burn | papel que se quema desde los bordes hacia el centro
	wpnx wpny distfast wpnx 5.0 *. wpny 3.0 *. + sin 0.05 *. +
	wpt 0.12 *. sin 0.35 *. 0.95 + - 4.0 *. 1.0 clamp0max	| g: 0 sano .. 1.0 quemado
	dup dup 1.0 swap - *. 4.0 *.					| g brasa (el borde que arde)
	$ffffffff $00ff7010 rot lerpc 
	wpc $ff000000 and or | remove for alpha (need in full the alpha remove)
	'wpc !
	0.75 *. 1.0 swap - wpdl *. 'wpdl ! ;

|----- boot: make index
:ver\
	over WPG 1 + * over +	| v0
	dup da!+ 			| 1
	dup 1 + da!+ 		| 2
	dup WPG 2 + + da!+	| 4
	dup WPG 2 + + da!+  | 4
	dup WPG 1 + + da!+  | 3
	da!+ ;				| 1

:ver/
	2dup xor 
	1 and? ( drop ver\ ; ) drop
	over WPG 1 + * over +	| j i v0
	dup da!+ 			| 1
	dup 1 + da!+ 		| 2
	dup WPG 1 + + da!+  | 3
	dup 1 + da!+ 		| 2
	dup WPG 2 + + da!+  | 4
	WPG 1 + +  da!+ ;

:
	'wpidx >a
	0 ( WPG <? 0 ( WPG <? ver/ 1+ ) drop 1+ ) drop 
	wpreset ;
