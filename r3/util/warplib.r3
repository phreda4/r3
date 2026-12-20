| warplib.r3
| WARP: deformacion de texturas con una malla sobre SDL_RenderGeometry
| PHREDA 2026
|
| Dibuja CUALQUIER textura SDL (imagen, render target, textura de video, webcam, un
| frame de spritesheet) como una malla de n x n celdas en vez del quad de 4 vertices de
| sdl2gfx. Cada vertice pasa por dos palabras tuyas ("shaders" en r3): un DEFORMADOR
| (mueve la posicion y las coordenadas de textura) y un TINT SHADER (color, luz, alpha).
| La placa interpola todo: el costo es n*n vertices por dibujo, no ancho*alto pixels.
|
| USO MINIMO
|	^r3/lib/sdl2.r3
|	^r3/lib/warplib.r3
|	...
|	wpreset				| (ya se hace al incluir; sirve para volver al estado base)
|	'wpf.wave 0.2 wpfx		| deformador + cantidad     0.2 = 20% del semitamano
|	'wptf.vign wptfx		| tint shader
|	tt wptime			| tiempo en segundos 16.16 (lo avanzas vos)
|	x y ang zoom tex wpsprite	| x y enteros (centro), ang en vueltas (1.0 = 360), zoom 16.16
|
| El estado (grilla, deformador, tint, uv, blend) queda fijo hasta que lo cambies o
| llames a wpreset: configuralo antes de cada dibujo que sea distinto.
|
| DIBUJAR
|	wpsprite | x y ang zoom tex --	centro x y (px), tamano de la textura por zoom (como spriteRZ)
|	wpimage  | x y w h tex --	esquina x y, tamano w h en px (como images de sdl2gfx)
|	wpquad   | x y ang hw hh tex --	x y 16.16 px (centro), ang en vueltas, hw hh semitamano en px
|
| ESTADO
|	wpreset				estado base: grilla 16 (k=4), sin deformador ni tint shader,
|					blanco, textura completa, blend sin tocar
|	wpgrid   | k --		celdas por lado = 1<<k (k 1..5: 2..32). Mas celdas = deformacion mas fina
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
| INCLUIDOS
|	deformadores  wpf.wave wpf.ripple wpf.twirl wpf.bulge wpf.skew wpf.tear wpf.flip
|	              wpf.jelly wpf.mirror wpf.mirror4      (se pasan como 'wpf.wave)
|	tint shaders  wptf.rainbow wptf.vign wptf.scan wptf.pulse
| wpf.mirror/mirror4 doblan las coordenadas de textura: usan una grilla par (16 por defecto).
|
| NOTAS
| - Las coordenadas de textura se limitan a 0..1.0 del sub-rectangulo: no hay "wrap".
| - Deformadores y tint shaders se ejecutan con el registro A apuntando al buffer de vertices:
|   no deben usar A (si lo necesitan, protegerlo con ab[ ... ]ba). B esta libre.
| - La luz solo oscurece (el tint multiplica la textura, no puede pasar de 255).
| - La deformacion es por vertice y SDL interpola linealmente en cada celda: para una
|   deformacion fuerte o con detalle fino usa mas celdas (wpgrid).
| - wprgdraw le aplica el blend a la textura (SDL_SetTextureBlendMode); si dibujas con
|   alpha en una imagen cargada hace falta wpblend 1.
|
| OTRO DIBUJANTE  (por ej. un decoder de video que dibuja su propia textura)
| wpdraw llena los buffers wpvert (wpnv vertices SDL_Vertex de 20 bytes) y wpidx (wpni
| indices int32) y llama a la palabra de wpdrawer!. Esa palabra no recibe nada en la pila y
| lee wptex (el valor que diste como "tex" a wpquad/wpsprite/wpimage: puede ser un handle
| en vez de una textura), 'wpvert wpnv 'wpidx wpni. Ejemplo con ffmpeg.r3:
|	:vdraw wptex 'wpvert wpnv 'wpidx wpni VideoPoly ;
|	'vdraw wpdrawer!   ...   x y ang hw hh video wpquad
| Para volver al dibujante normal:  'wprgdraw wpdrawer!
|
| VARIABLES COMPARTIDAS (##): wpnx wpny wpamt wpt wpdx wpdy wpdu wpdv wpdl wpda wpc
|                            wptex wpnv wpni  y los buffers wpvert wpidx
|=====================================================================

^r3/lib/sdl2.r3
^r3/lib/math.r3
^r3/lib/color.r3

:WPMAX 32 ;

##wpvert * 22000		| (32+1)^2 vertices x 20 bytes
##wpidx * 25000		| 32*32*6 indices x 4 bytes
##wpnv ##wpni ##wptex

#wpg 16 #wpgi 0 #wps 12
#wpuf * 136		| u (float32) de cada columna: se calcula una vez por malla
#wpgv #wpvf		| v de la fila (grilla y float32)
#wpbm -1
#wpu0 #wpv0 #wpux 1.0 #wpvx 1.0 #wpuw 1.0 #wpvh 1.0
#wpc00 #wpc10 #wpc11 #wpc01 #wptg
#wpfxw #wptfw
#wpx #wpy #wpexx #wpexy #wpeyx #wpeyy	| centro y ejes del quad (ya con hw hh y el giro)

##wpamt ##wpt
##wpnx ##wpny ##wpdx ##wpdy ##wpdu ##wpdv ##wpdl ##wpda ##wpc

::wprgdraw | -- (lee wptex wpnv wpni wpbm)
	wpbm 0 >=? ( wptex over SDL_SetTextureBlendMode ) drop
	SDLrenderer wptex 'wpvert wpnv 'wpidx wpni SDL_RenderGeometry ;

#wpdrawer 'wprgdraw

:wpmkidx
	wpg 'wpgi !
	wpg 1 + dup * 'wpnv !
	wpg wpg * 6 * 'wpni !
	'wpidx >a
	0 ( wpg <?
		0 ( wpg <?
			over wpg 1 + * over +		| j i v0
			dup da!+ dup 1 + da!+ dup wpg 2 + + da!+
			dup wpg 2 + + da!+ dup wpg 1 + + da!+ da!+
			1 + ) drop
		1 + ) drop ;

:spread | c -- s	canales argb en carriles de 16 bits (B R G A en 0 16 32 48)
	dup $ff00ff and swap $ff00ff00 and 24 << or ;

:lerpc | a b t -- c	interpola dos colores argb, t 0..1.0
	8 >> rot spread over 256 swap - *	| b t a*(256-t)
	-rot swap spread * +			| a*i+b*t en carriles
	8 >> $ff00ff00ff00ff and
	dup $ff00ff and swap 24 >> $ff00ff00 and or ;

#wprl #wprr		| color izq/der de la fila (tint4)

:wpshade | argb -- argb	aplica luz (rgb) y alpha
	wpdl 1.0 - wpda 1.0 - or 0? ( drop ; ) drop
	dup 24 >> $ff and wpda 1.0 clamp0max 8 >> * 8 >> 24 <<
	swap wpdl 1.0 clamp0max 8 >> shadow8 or ;

:wpfu | i -- float32	u del vertice: de la tabla salvo que el deformador toque wpdu
	wpdu 0? ( drop 2 << 'wpuf + d@ ; )
	swap wps << + 1.0 clamp0max wpuw *. wpu0 + f2fp ;

:wpfv | -- float32	v del vertice: el de la fila salvo que el deformador toque wpdv
	wpdv 0? ( drop wpvf ; )
	wpgv + 1.0 clamp0max wpvh *. wpv0 + f2fp ;

:wpvertex | i --	columna i de la fila actual (wpgv, wpny)
	0 'wpdx ! 0 'wpdy ! 0 'wpdu ! 0 'wpdv ! 1.0 'wpdl ! 1.0 'wpda !
	dup wps << 1 << 1.0 - 'wpnx !
	wpfxw 1? ( dup ex ) drop
	wpnx wpdx + wpny wpdy +				| i X Y
	over wpexx *. over wpeyx *. - wpx + f2fp da!+
	wpeyy *. swap wpexy *. + wpy + f2fp da!+	| i
	wpc00 'wpc !
	wptg 1? ( wprl wprr pick3 wps << lerpc 'wpc ! ) drop	| (i en pick3 por el valor de wptg)
	wptfw 1? ( dup ex ) drop
	wpc wpshade da!+
	wpfu da!+ wpfv da!+ ;

:wpmesh
	'wpuf >a
	0 ( wpg <=? dup wps << wpuw *. wpu0 + f2fp da!+ 1 + ) drop
	'wpvert >a
	0 ( wpg <=?					| j
		dup wps << 'wpgv !
		wpgv 1 << 1.0 - 'wpny !
		wpgv wpvh *. wpv0 + f2fp 'wpvf !
		wptg 1? ( wpc00 wpc01 wpgv lerpc 'wprl ! wpc10 wpc11 wpgv lerpc 'wprr ! ) drop
		0 ( wpg <=? dup wpvertex 1 + ) drop
		1 + ) drop ;

|----- estado
::wpgrid | k --
	1 max 5 min dup 16 swap - 'wps ! 1 swap << 'wpg ! ;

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
	4 wpgrid -1 'wpbm ! 0 'wpfxw ! 0 'wptfw ! 0 'wpamt !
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
	wpgi wpg <>? ( wpmkidx ) drop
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

::wpimage | x y w h tex --\trectangulo de esquina x y y tamano w h (px enteros), como images de sdl2gfx
	>r 2/ swap 2/ swap			| x y hw hh
	2swap swap pick3 + swap pick2 +	| hw hh X Y
	16 << swap 16 << swap 2swap		| X Y hw hh
	0 -rot r> wpquad ;

|----- deformadores
#wptc #wpts #wph #wpd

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

|----- arranque
:
	wpreset ;
