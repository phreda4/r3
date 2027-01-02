| rlcull - rechazo barato en XZ: caja que envuelve lo que ve la camara
| PHREDA 2026
|
| La caja contiene todas las esferas (radio <= margen) que acepta la prueba
| esfera-frustum: nunca descarta algo visible, solo descarta menos.
|
|   tanh tanv cull_lens                    pendientes del frustum
|   'eye 'F 'R 'U lejos margen cullframe   una vez por cuadro (F R U: base unitaria)
|   adr boxvis?  -- adr flag               objeto con x en adr y z en adr+16
|   ##cl_xa ##cl_xb ##cl_za ##cl_zb        limites, para recorrer una grilla
^r3/lib/math.r3
^r3/lib/svoxlite/ss3d.r3

##cl_xa ##cl_xb ##cl_za ##cl_zb
#cl_bx #cl_bz #cl_hx #cl_hz
#cl_e #cl_f #cl_r #cl_u
#cl_m #cl_tanh #cl_tanv #cl_sech #cl_secv #cl_hw #cl_hv

::cull_lens | tanh tanv --
	dup 'cl_tanv ! dup *. 1.0 + sqrt. 'cl_secv !
	dup 'cl_tanh ! dup *. 1.0 + sqrt. 'cl_sech ! ;

:cl_ext | o -- ext		; extension del corte en el eje o (0 = x, 16 = z)
	dup cl_r + @ abs cl_hw *. swap cl_u + @ abs cl_hv *. + ;

:cl_slice | d --		; agranda los limites con el corte a profundidad d
	dup cl_tanh *. cl_m cl_sech *. + 'cl_hw !
	dup cl_tanv *. cl_m cl_secv *. + 'cl_hv !
	cl_f @ over *. cl_e @ +				| d cx
	0 cl_ext 2dup - cl_xa min 'cl_xa ! + cl_xb max 'cl_xb !
	cl_f 16 + @ *. cl_e 16 + @ +		| cz
	16 cl_ext 2dup - cl_za min 'cl_za ! + cl_zb max 'cl_zb ! ;

::cullframe | 'eye 'F 'R 'U far margin --
	'cl_m ! >r 'cl_u ! 'cl_r ! 'cl_f ! 'cl_e !
	100000.0 dup 'cl_xa ! 'cl_za !
	-100000.0 dup 'cl_xb ! 'cl_zb !
	cl_m neg cl_slice
	r> cl_m + cl_slice
	cl_xa cl_xb + 2/ 'cl_bx !  cl_xb cl_xa - 1+ 2/ 'cl_hx !
	cl_za cl_zb + 2/ 'cl_bz !  cl_zb cl_za - 1+ 2/ 'cl_hz ! ;

::boxvis? | adr -- adr flag
	dup @ cl_bx - abs cl_hx >? ( drop 0 ; ) drop
	dup 16 + @ cl_bz - abs cl_hz >? ( drop 0 ; ) drop
	1 ;

|==================================================================
| ex scgrid.r3
|==================================================================
| scgrid - escena estatica en grilla XZ: el culling copia bloques de instancias
| grilla de 64x64 celdas. Instancias ss3d de 32 bytes, ordenadas por celda
|   19 sc_size = celdas de 8.0 (mundo +-256) ; 20 sc_size = celdas de 16.0 (mundo +-512)
|
|   sc_reset
|   x0 y0 z0 x1 y1 z1 sc_solid        (opcional, antes de sc_add) volumen macizo: no se ve lo de adentro
|   x y z q escala spr color radio sc_add
|   sc_build                          una vez
|   tanh lejos sc_lens                pendiente horizontal y distancia de dibujo (en XZ)
|   'eye 'to primera sc_cull -- n     escribe en 3dss_array desde 'primera'; devuelve el total
|   n ss3dlen!

#SCMAX 65536
#sc_sh 19 #sc_half 256.0
#tins * 2097152		| instancias en orden de carga
#sins * 2097152		| instancias ordenadas por celda
#tcel * 524288		| celda de cada objeto
#start * 32776		| primera instancia de cada celda (1025)
#next * 32768
#sol * 12288		| 256 volumenes x 6
##sc_n ##sc_max		| objetos cargados ; tope de instancias dibujadas
#sc_nsol #sc_maxr #sc_maxy
#sc_k 0.75 #sc_far 90.0

#ox #oy #oz #oq #os #op #oc #orad

::sc_size | bits --
	dup 'sc_sh ! 1 swap << 32 * 'sc_half ! ;

::sc_reset
	0 'sc_n ! 0 'sc_nsol ! 0 'sc_maxr ! 0 'sc_maxy ! ;

::sc_solid | x0 y0 z0 x1 y1 z1 --
	sc_nsol 255 >? ( drop 4drop 2drop ; )
	48 * 'sol + 40 + >a
	a! -8 a+ a! -8 a+ a! -8 a+ a! -8 a+ a! -8 a+ a!
	1 'sc_nsol +! ;

:inside | 'sol -- 1/0
	>a
	ox orad - a@+ <? ( drop 0 ; ) drop
	oy orad - a@+ <? ( drop 0 ; ) drop
	oz orad - a@+ <? ( drop 0 ; ) drop
	ox orad + a@+ >? ( drop 0 ; ) drop
	oy orad + a@+ >? ( drop 0 ; ) drop
	oz orad + a@ >? ( drop 0 ; ) drop
	1 ;

:hidden | -- 1/0
	0 ( sc_nsol <?
		dup 48 * 'sol + inside 1? ( nip ; ) drop
		1+ ) drop 0 ;

:cellx | x -- i
	sc_half + sc_sh >> 0 max 63 min ;

::sc_add | x y z q escala spr color radio --
	'orad ! 'oc ! 'op ! 'os ! 'oq ! 'oz ! 'oy ! 'ox !
	sc_n SCMAX >=? ( drop ; ) drop
	hidden 1? ( drop ; ) drop
	ox oy oz oq os op oc 0 ss3dset		| arma la instancia en la posicion 0
	sc_n 5 << 'tins + 3dss_array 4 move
	oz cellx 6 << ox cellx + sc_n 3 << 'tcel + !
	orad sc_maxr max 'sc_maxr !
	oy orad + sc_maxy max 'sc_maxy !
	1 'sc_n +! ;

::sc_build | --		; ordenamiento por conteo
	ss3dmax 'sc_max !
	'start 0 4097 fill
	0 ( sc_n <?
		1 over 3 << 'tcel + @ 1+ 3 << 'start + +!
		1+ ) drop
	0 ( 4096 <?
		dup 3 << 'start + dup @ swap 8 + +!
		1+ ) drop
	'next 'start 4096 move
	0 ( sc_n <?
		dup 3 << 'tcel + @ 3 << 'next +
		dup @ 5 << 'sins +
		1 rot +!
		over 5 << 'tins + 4 move
		1+ ) drop ;

::sc_lens | tanh lejos --
	'sc_far ! 'sc_k ! ;

|----- 4 rectas en XZ relativas a la camara: a*x + b*z <= c
#la * 32 #lb * 32 #lc * 32
#camx #camy #camz #fx #fz #flen #mm #xa #xb #z0 #nvis

:line! | a b c i --
	3 << dup 'lc + rot swap !		| a b i
	dup 'lb + rot swap !
	'la + ! ;

:square
	1.0 0 sc_far 0 line!  -1.0 0 sc_far 1 line!
	0 1.0 sc_far 2 line!  0 -1.0 sc_far 3 line! ;

:wedge
	fx flen /. 'fx ! fz flen /. 'fz !
	fx fz sc_far 0 line!
	fx neg fz neg mm 1 line!
	fz neg fx sc_k *. - fx fz sc_k *. - mm 2 line!
	fz fx sc_k *. - fx neg fz sc_k *. - mm 3 line! ;

:camset | 'eye 'to --
	>a >b
	b@+ 'camx ! b@+ 'camy ! b@ 'camz !
	a@+ camx - 'fx ! a@+ camy - abs a@ camz - 'fz !		| deja |dy|
	fx dup *. fz dup *. + sqrt. 'flen !
	| margen: radio mayor + lo que la inclinacion puede abrir el ancho
	dup flen 1 max /. 1.0 min				| |dy| queda en pila: cuanto mas inclinada, mas margen
	camy abs sc_maxy camy - max sc_k *. *. sc_maxr + 'mm !
	flen 2* >=? ( drop square ; ) drop			| mirando casi vertical
	wedge ;

:clip | i --
	3 <<
	dup 'lb + @ dup z0 *. swap z0 1 sc_sh << + *. min	| i min(b*z)
	over 'lc + @ swap -							| i c'
	swap 'la + @								| c' a
	64 >? ( /. xb min 'xb ! ; )
	-64 <? ( /. xa max 'xa ! ; )
	drop -1.0 <? ( 1000.0 'xa ! ) drop ;

:row | iz --
	dup sc_sh << sc_half - camz - 'z0 !
	sc_far 2 << dup 'xb ! neg 'xa !
	0 clip 1 clip 2 clip 3 clip
	xa xb >? ( 2drop ; )
	camx + cellx xb camx + cellx			| iz i0 i1
	rot 6 << dup rot + 1+ 3 << 'start + @	| i0 base fin
	-rot + 3 << 'start + @				| fin ini
	swap over -							| ini n
	sc_max nvis - min					| no pasar el maximo de instancias
	0 <=? ( 2drop ; )
	nvis 5 << 3dss_array +				| ini n dst
	rot 5 << 'sins +					| n dst src
	pick2 2 << move
	'nvis +! ;

::sc_all | primera -- n	; sin culling, para comparar
	sc_max over - sc_n min 0 max			| primera n
	over 5 << 3dss_array + 'sins pick2 2 << move
	+ ;

::sc_cull | 'eye 'to primera -- n
	'nvis !
	camset
	0 ( 64 <? dup row 1+ ) drop
	nvis ;
