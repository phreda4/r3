| qrcode.r3 - generador de codigos QR en una textura SDL2
| modo byte (texto/UTF-8), versiones 1..40, ECC 0=L 1=M 2=Q 3=H
|
| qrtex     | "texto" ecc -- textura/0     ; codifica y crea la textura
| qrencode  | "texto" ecc -- lado/0        ; solo codifica (0 = no entra)
| qrtexture | -- textura/0                 ; textura del ultimo qrencode
| qr@       | x y -- 0/1                   ; modulo (1 = negro)
| qrdraw    | x y px textura --            ; dibuja en un cuadrado de px x px
|
| La textura mide lado+8 (margen blanco de 4 modulos), 1 pixel por modulo.
| La libera quien la pide (SDL_DestroyTexture).

^r3/lib/sdl2.r3

#qrtecc (
7 10 15 20 26 18 20 24 30 18 20 24 26 30 22 24 28 30 28 28 28 28 30 30 26 28 30 30 30 30 30 30 30 30 30 30 30 30 30 30
10 16 26 18 24 16 18 22 22 26 30 22 22 24 24 28 28 26 26 26 26 28 28 28 28 28 28 28 28 28 28 28 28 28 28 28 28 28 28 28
13 22 18 26 18 24 18 22 20 24 28 26 24 20 30 24 28 28 26 30 28 30 30 30 30 28 30 30 30 30 30 30 30 30 30 30 30 30 30 30
17 28 22 16 22 28 26 26 24 28 24 28 22 24 24 30 28 28 26 28 30 24 30 30 30 30 30 30 30 30 30 30 30 30 30 30 30 30 30 30 )

#qrtnb (
1 1 1 1 1 2 2 2 2 4 4 4 4 4 6 6 6 6 7 8 8 9 9 10 12 12 12 13 14 15 16 17 18 19 19 20 21 22 24 25
1 1 1 2 2 4 4 4 5 5 5 8 9 9 10 10 11 13 14 16 17 17 18 20 21 23 25 26 28 29 31 33 35 37 38 40 43 45 47 49
1 1 2 2 4 4 6 6 8 8 8 10 12 16 12 17 16 18 21 20 23 23 25 27 29 34 34 35 38 40 43 45 48 51 53 56 59 62 65 68
1 1 2 4 4 4 5 6 8 8 11 11 16 16 18 16 19 21 25 25 25 34 30 32 35 37 40 42 45 48 51 54 57 60 63 66 70 74 77 81 )

#qrlen #qrecc
#qrver #qrn #qrel #qrnb #qrraw #qrcap
#qrsd #qrns		| datos por bloque corto, cantidad de bloques cortos

#qrd * 3000		| datos
#qrc * 3800		| datos + ecc entrelazados
#qrdiv * 32		| polinomio generador
#qrr * 32		| resto
#qrm * 31329	| matriz 177x177 : bit0 negro, bit1 patron fijo

|---------- version
:rawm | ver -- bits
	dup 4 << 128 + over * 64 + swap
	1 >? ( dup 7 / 2 + dup 25 * 10 - * 55 - rot swap - swap )
	6 >? ( swap 36 - swap )
	drop ;

:qrsetver | ver -- datos
	dup 'qrver ! dup 2 << 17 + 'qrn !
	qrecc 40 * over + 1-
	dup 'qrtecc + c@ 'qrel !
	'qrtnb + c@ 'qrnb !
	rawm 3 >> dup 'qrraw !
	qrel qrnb * - ;

:qrneed | ver -- ver bytes
	qrlen 2 + over 9 >? ( drop 1+ ; ) drop ;

:qrfit | -- ver/0
	1 ( 41 <?
		dup qrsetver 'qrcap !
		qrneed qrcap <=? ( drop ; ) drop
		1+ ) drop 0 ;

|---------- datos
:qrnib | acc byte -- acc'
	dup 4 >> rot 4 << or ca!+ $f and ;

:qrbytes | "texto" --
	>b 'qrd >a
	4 qrver 9 >? ( swap qrlen 8 >> qrnib swap ) drop
	qrlen $ff and qrnib
	qrlen ( 1? 1- swap cb@+ $ff and qrnib swap ) drop
	4 << ca!+
	$ec qrcap qrlen - 2 - qrver 9 >? ( swap 1- swap ) drop
	( 1? 1- swap dup ca!+ $fd xor swap ) 2drop ;

|---------- reed solomon GF(256)
:gfm | x y -- z		; y >= 0
	0 swap
	( 1?
		dup 1 and neg pick3 and rot xor swap
		rot 1 << $100 and? ( $11d xor ) -rot
		1 >> ) drop nip ;

:qrgen | -- ; polinomio de grado qrel
	'qrdiv 0 32 cfill
	1 'qrdiv qrel + 1- c!
	1 qrel ( 1? 1- swap
		'qrdiv >a
		qrel ( 1? 1-
			over ca@ swap gfm a> 1+ c@ xor ca!+
			) drop
		2 gfm $ff and swap ) 2drop ;

:qrrem | adr len -- ; resto en qrr
	'qrr 0 32 cfill
	( 1? 1- swap
		c@+ 'qrr c@ xor $ff and
		'qrr dup 1+ qrel cmove
		'qrr >a 'qrdiv >b
		qrel ( 1? 1- over cb@+ swap gfm ca@ xor ca!+ ) 2drop
		swap ) 2drop ;

|---------- bloques y entrelazado
:qrblen | i -- i len
	qrsd over qrns <? ( drop ; ) drop 1+ ;

:qrpos | i k -- pos
	qrsd <? ( qrnb * + ; )
	qrnb * + qrns - ;

:qrblock | src i -- src' i
	qrblen
	pick2 over qrrem
	dup ( 1? 1-
		pick2 over qrpos 'qrc +
		pick4 pick2 + c@ swap c!
		) drop
	rot + swap
	'qrr >a
	qrcap over + 'qrc +
	qrel ( 1? 1- swap ca@+ over c! qrnb + swap ) 2drop ;

:qrblocks | --
	qrgen
	qrnb qrraw qrnb mod - 'qrns !
	qrraw qrnb / qrel - 'qrsd !
	'qrd 0 ( qrnb <? qrblock 1+ ) 2drop ;

|---------- patrones fijos
#qbx #qby #qcx #qcy #qmk

:qrset | x y color --
	2 or -rot qrn * + 'qrm + c! ;

:qrbox | lado -- ; color = bit (distancia al centro) de qmk
	dup dup * ( 1? 1-
		dup pick2 /mod qbx + swap qby +
		2dup qcy - abs swap qcx - abs max
		qmk swap >> 1 and qrset
		) 2drop ;

:qrfinder | x y -- ; esquina del bloque 8x8
	dup 'qby ! 1? ( 1+ ) 3 + 'qcy !
	dup 'qbx ! 1? ( 1+ ) 3 + 'qcx !
	8 qrbox ;

:qrtiming | --
	0 ( qrn <?
		dup 1 and 1 xor
		6 pick2 pick2 qrset
		over 6 rot qrset
		1+ ) drop ;

#qrap * 8	| centros de alineacion
#qrna

:qrstep | ver na -- na paso
	over 2 << over 1 << + 1+ over 1 << 2 - / 1 <<
	rot 32 =? ( nip 26 swap ) drop ;

:qralipos | --
	qrver dup 7 / 2 + dup 'qrna !
	qrstep
	qrn 7 - pick2 1-
	( 1?
		2dup 'qrap + c!
		1- swap pick2 - swap
		) 4drop
	6 'qrap c! ;

:qrali1 | i --
	0? ( drop ; )
	qrna 1- =? ( drop ; )
	qrna dup 1- * =? ( drop ; )
	qrna /mod
	'qrap + c@ $ff and dup 'qcx ! 2 - 'qbx !
	'qrap + c@ $ff and dup 'qcy ! 2 - 'qby !
	5 qrbox ;

:qralign | --
	qrver 1 =? ( drop ; ) drop
	qralipos
	$5 'qmk !
	0 ( qrna dup * <? dup qrali1 1+ ) drop ;

:fbit | i -- bit ; de los bits en A
	a> swap >> 1 and ;

:qrformat | mascara --
	qrecc 1 xor 3 << or
	dup 10 ( 1? 1- swap dup 9 >> $537 * swap 1 << xor swap ) drop
	swap 10 << or $5412 xor >a
	0 ( 6 <? 8 over pick2 fbit qrset 1+ ) drop
	8 7 6 fbit qrset
	8 8 7 fbit qrset
	7 8 8 fbit qrset
	9 ( 15 <? 14 over - 8 pick2 fbit qrset 1+ ) drop
	0 ( 8 <? qrn 1- over - 8 pick2 fbit qrset 1+ ) drop
	8 ( 15 <? 8 qrn 15 - pick2 + pick2 fbit qrset 1+ ) drop
	8 qrn 8 - 1 qrset ;

:qrversion | --
	qrver 7 <? ( drop ; )
	dup 12 ( 1? 1- swap dup 11 >> $1f25 * swap 1 << xor swap ) drop
	swap 12 << or >a
	0 ( 18 <?
		qrn 11 - over 3 mod + over 3 /
		pick2 fbit
		pick2 pick2 pick2 qrset
		-rot swap rot qrset
		1+ ) drop ;

:qrfixed | --
	'qrm 0 qrn dup * cfill
	qrtiming
	$b 'qmk !
	0 0 qrfinder
	qrn 8 - 0 qrfinder
	0 qrn 8 - qrfinder
	qralign
	0 qrformat
	qrversion ;

|---------- datos en zigzag
#qrbi

:qrput | x y --
	qrn * + 'qrm +
	dup c@ 2 and? ( 2drop ; ) drop
	qrbi dup 3 >> qrraw >=? ( 3drop ; )
	'qrc + c@ over 7 and 7 xor >> 1 and
	swap 1+ 'qrbi !
	swap c! ;

:qry | col v -- col v y
	over 1+ 2 and? ( drop dup ; ) drop
	qrn 1- over - ;

:qrzigzag | --
	0 'qrbi !
	qrn 1- ( 0 >?
		6 =? ( 1- )
		0 ( qrn <?
			qry
			pick2 over qrput
			pick2 1- swap qrput
			1+ ) drop
		2 - ) drop ;

|---------- mascaras (invierte si da 0)
:m0 + 1 and ;
:m1 nip 1 and ;
:m2 drop 3 mod ;
:m3 + 3 mod ;
:m4 1 >> swap 3 / + 1 and ;
:m5 * dup 1 and swap 3 mod + ;
:m6 m5 1 and ;
:m7 2dup + 1 and -rot * 3 mod + 1 and ;

#qrms 'm0 'm1 'm2 'm3 'm4 'm5 'm6 'm7

:qrmask | mascara -- ; aplicar dos veces deshace
	3 << 'qrms + @
	'qrm >a
	0 ( qrn dup * <?
		ca@ 2 and 0? (
			over qrn /mod swap
			pick4 ex
			0? ( ca@ 1 xor ca! )
			drop )
		drop 1 a+
		1+ ) 2drop ;

|---------- penalizacion
#qrpen #qlast #qrun #qwin

:qrrun | c -- c
	qlast =? (
		1 'qrun +!
		qrun 5 =? ( 3 'qrpen +! ) 5 >? ( 1 'qrpen +! ) drop ; )
	dup 'qlast ! 1 'qrun ! ;

:qrwin | c --
	qwin 1 << or $7ff and dup 'qwin !
	$5d0 =? ( 40 'qrpen +! )
	$5d =? ( 40 'qrpen +! )
	drop ;

:qrline | paso adr --
	>a -1 'qlast ! 0 'qwin !
	qrn ( 1? 1- swap
		ca@ 1 and qrrun qrwin
		dup a+ swap ) drop
	4 ( 1? 1- 0 qrwin ) 2drop ;

:qrpen4 | adr -- ; bloque 2x2
	dup c@ 1 and
	over 1+ c@ 1 and +
	over qrn + c@ 1 and +
	swap qrn + 1+ c@ 1 and +
	0? ( 3 'qrpen +! )
	4 =? ( 3 'qrpen +! )
	drop ;

:qrpenalty | --
	0 'qrpen !
	0 ( qrn <?
		1 over qrn * 'qrm + qrline
		qrn over 'qrm + qrline
		1+ ) drop
	0 ( qrn dup 1- * <?
		dup qrn mod
		qrn 1- <>? ( over 'qrm + qrpen4 )
		drop 1+ ) drop
	'qrm >a
	0 qrn dup * ( 1? 1- ca@+ 1 and rot + swap ) drop
	20 * qrn dup * 10 * - abs
	qrn dup * 1- + qrn dup * / 1- 10 * 'qrpen +! ;

#qrbest #qrbm

:qrchoose | --
	$7fffffff 'qrbest !
	0 ( 8 <?
		dup qrmask dup qrformat
		qrpenalty
		qrpen qrbest <? ( dup 'qrbest ! over 'qrbm ! ) drop
		dup qrmask
		1+ ) drop
	qrbm dup qrmask qrformat ;

|---------- API
:qrenc | "texto" -- lado/0
	qrfit 0? ( nip dup 'qrn ! ; ) drop
	qrbytes qrblocks
	qrfixed qrzigzag qrchoose
	qrn ;

::qrencode | "texto" ecc -- lado/0
	3 and 'qrecc !
	count 'qrlen !
	ab[ qrenc ]ba ;

::qr@ | x y -- 0/1
	qrn * + 'qrm + c@ 1 and ;

#qrw
#qrpix * 136900		| 185x185 ARGB

:qrblack | i --
	qrn /mod swap 4 + qrw * + 4 + 2 << 'qrpix +
	$ff000000 swap d! ;

:qrpixels | --
	'qrpix >a
	qrw dup * ( 1? 1- $ffffffff da!+ ) drop
	0 ( qrn dup * <?
		dup 'qrm + c@ 1 and 1? ( over qrblack )
		drop 1+ ) drop ;

::qrtexture | -- textura/0
	qrn 0? ( ; )
	8 + 'qrw !
	ab[ qrpixels ]ba
	qrw dup SDLframebuffer
	dup 0 'qrpix qrw 2 << SDL_UpdateTexture drop
	dup 0 SDL_SetTextureScaleMode ;

::qrtex | "texto" ecc -- textura/0
	qrencode 0? ( ; ) drop
	qrtexture ;

#qrrec [ 0 0 0 0 ]

::qrdraw | x y px textura --
	>r
	ab[ 'qrrec >a
	rot da!+ swap da!+ dup da!+ da!+
	]ba
	SDLrenderer r> 0 'qrrec SDL_RenderCopy ;
