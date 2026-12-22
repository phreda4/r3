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
