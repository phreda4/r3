| gamesfx.r3 - sonidos de videojuego generados (sin .mp3) sobre supermix.r3
| PHREDA 2025
|
| Un SONIDO es un solo bloque de datos, escrito con la sintaxis de datos de 32 bits:
|   ##nombre [ ... ]    (cada valor ocupa un dword; no hay terminador ni capas)
| Es un tono con barrido de frecuencia (o una rafaga de ruido: ondas 9 10 11): 10 valores. Los efectos
| compuestos (arpegios, repeticiones) se hacen con melodias (sfxtune).
|
|   $kwc  f0    f1    dur   vol   delay  A     D    S   R
|   $103  200.0 70.0  0.09  0.14  0.0    0.001 0.09 0.0 0.005   <- tono
|   $190  440.0 440.0 0.09  0.18  0.0    0.001 0.09 0.0 0.005   <- ruido blanco (wave 9)
|
|   $kwc  primer valor, tres nibbles en hexa:  k = kind   w = wave   c = crv
|         ej: kind=1 wave=10 crv=2 -> $1A2.  Un sonido con kind 0 no suena
|   kind  1 tono / ruido
|   wave  forma de onda 0..11, ver sfxwavename (0 cuadrada 1 sierra 2 seno 3 triangulo ... 9 10 11 ruido
|         blanco rosa marron: ignoran f0 y f1)
|   crv   curva de la envolvente: 0 lineal, 1 cuadratica, 2 cubica, 3 cuartica (~exp(-6t))
|   f0    frecuencia inicial en Hz (16.16)
|   f1    frecuencia final en Hz: el tono barre f0->f1 (exponencial) durante 'dur'
|   dur   duracion de la nota en segundos; despues se agrega la cola R
|   vol   volumen 0..1 (16.16)
|   delay retardo en segundos desde que se dispara el sonido
|   A D S R  envolvente: ataque(s) decaimiento(s) nivel de sostenido(0..1) release(s)
|   (16.16 en 32 bits con signo: las frecuencias llegan a 32767 Hz)
|
| Todo arranca con precision de muestra (supermix: smtick + smplayhzat), asi que el delay
| y las notas de las melodias no dependen de los cuadros por segundo.
|
| API
|   sfxinit                  inicia supermix, instrumentos y secuenciador
|   sfxupdate                llamar una vez por cuadro (genera/encola el audio)
|   'sonido sfxplay          dispara un sonido
|   'sonido n sfxplayp       igual, transpuesto n semitonos (variacion)
|   "patron" bpm ins loop sfxtune -- id       melodia (mini-notacion Strudel, abajo); ins = instrumento de
|                                            supermix (iosc isweep isample...), fijo para toda la melodia
|   id vol crv sfxtunemix -- id   volumen (16.16) y curva de la melodia (por defecto 1.0 y 0)
|   id sfxtunestop           corta una melodia
|   id "patron" sfxtunetext  cambia el patron de una melodia que suena (entra en el proximo ciclo, sigue el compas)
|   id bpm sfxtunebpm         cambia el tempo de una melodia que suena
|   id ins sfxtuneins         cambia el instrumento de una melodia que suena (vale desde la proxima nota)
|   id sfxtuneplaying -- 0/1  la melodia sigue sonando?          id sfxtunecycle -- n   ciclo actual
|   sfxstop                  corta todo
|   v sfxvol                 volumen general (1.0 por defecto, 2.0 mas fuerte y satura antes)
|
| PISTAS: instrumento editable + melodia en bucle + notas sostenidas (teclado). 8 pistas, cada una con
|   sus parametros y su melodia; sirven para editores/sliders (ver chipa.r3).
|   n sfxtrk -- rec          registro de la pista n. Los campos son variables de 64 bits (16.16) para
|                            sliders y combos:  rec tkwave|tka|tkd|tks|tkr|tkvol|tkcrv|tkdet -- adr
|   tkwave  (puede ir directo a uiCombo) onda 0..11 (nombres en sfxtnames), igual que la columna wave
|           de los sonidos (9 10 11 = ruido blanco rosa marron)
|   tka tkd tks tkr   envolvente: ataque y decaimiento (s), sostenido (0..1), release (s)
|   tkvol tkcrv       volumen (1.0) y curva de la envolvente (0 lineal .. 3 cuartica)
|   tkdet             detune: con 0 suena un solo oscilador; con tkdet > 0 las ondas tonales (0..8) suenan
|                     en unison (7 osciladores desafinados, fraccion de la frecuencia del extremo: 0.01 = 1%;
|                     con Saw es la supersierra). El ruido no usa detune.
|   n sfxtrkapply                aplica los parametros: llamar despues de cambiarlos (valen desde la proxima nota)
|   n "patron" bpm sfxtrkplay    melodia en bucle; si ya suena, el patron nuevo entra en el proximo ciclo
|   n sfxtrkstop      n bpm sfxtrkbpm      n sfxtrkplaying -- 0/1      n sfxtrkcycle -- n
|   midi n sfxtrkon   midi n sfxtrkoff    nota sostenida con el instrumento de la pista
|
| MELODIAS: mini-notacion de Strudel (el parser es eval.r3, ahi esta la sintaxis completa)
|   c4 d4 e4 f4          notas: c4 = do central (midi 60); sin octava = octava 3; c#4 db4; un numero = midi
|   ~                    silencio            [c4 d4]  un paso con dos notas    <c4 d4>  una por ciclo
|   c4*2  c4/2           mas rapido / mas lento    c4!2  replica    c4@3  c4 _  pesos    c4?  al azar
|   [c4 e4, g4]  {c4 e4 g4}  (c4 d4)  c4(3,8)  c4^0.5   capas, acordes, azar, euclidiano, volumen
|   c4:3 (variante) se acepta pero aqui no cambia el sonido
|   Un CICLO dura 4 pulsos a 'bpm' (240/bpm segundos): "c4 d4 e4 f4" son cuatro negras. Para melodias largas se
|   escribe un compas por ciclo con <...>:   <[c4 d4 e4 f4] [g4@2 e4@2]>   (loop 1 repite)
| REGISTROS: el registro B apunta al registro actual (la melodia en proceso o el sonido que
| se esta tocando); A es scratch de hojas (l.adsr). Las palabras exportadas de supermix preservan
| A y B, y la API publica de gamesfx tambien (ab[ ]ba).
| El instrumento elegido con smi! (y smvel! smcurve! smpan!) no cambia al usar esta API.
| Capas y notas se disparan con smplayhzat (el retardo en muestras lo maneja la voz): no hay cola de eventos.

^r3/lib/math.r3
^r3/lib/rand.r3
^./supermix.r3
^./eval.r3

|--------------------------------------------------------------- tablas
##sfxwaves 'oscSqr 'oscSaw 'oscSin 'oscTri 'oscPul2 'oscPul1 'oscSinF 'oscHSin 'oscSin3 'oscWhite 'oscPink 'oscBrown
##sfxnwaves 12			| ondas de sonido (nibble wave: 0..11)

##sfxtnames "Sqr" "Saw" "Sin" "Tri" "Pul25" "Pul10" "SinFold" "HSin" "Sin3" "White" "Pink" "Brown" 0		| 0..11 ondas (= sfxwaves)

:sxname | 'lista n -- str
	( 1? 1- swap >>0 swap ) drop ;

::sfxwavename | n -- "str"
	'sfxtnames swap 0 max 11 min sxname ;


|--------------------------------------------------------------- estado
#sxinsT			| instrumento de efectos: oscilador con barrido (tonos y ruidos)
#sxclock 0		| muestra (absoluta) donde empieza el proximo bloque a generar
#sxbstart 0		| inicio del bloque que se esta por generar
#sxvolume 1.0		| master: con 1.0 quedan unos 5 dB de margen para sumar sonidos

|--------------------------------------------------------------- sonidos (tono / ruido)
:sxslideof | f0 f1 dur -- oct/s	| log2(f1/f0)/dur
	0? ( 3drop 0 ; )
	rot 0? ( 3drop 0 ; )					| f1 dur f0
	pick2 0? ( 4drop 0 ; ) =? ( 3drop 0 ; )	| f1 dur f0
	rot swap /. log2. swap /. ;

:l.k db@ 8 >> $f and ;			| B = sonido en curso
:l.w db@ 4 >> $f and ;
:l.c db@ $f and ;
:l.f0 b> 4 + d@ ;
:l.f1 b> 8 + d@ ;
:l.dur b> 12 + d@ ;
:l.vol b> 16 + d@ ;
:l.delay b> 20 + d@ ;
:l.adsr b> 24 + >a da@+ da@+ da@+ da@+ packADSR ;

:sxsetins | osc ins --		| onda y ADSR del sonido en el instrumento; lo selecciona
	dup >r smOSC!  l.adsr r@ smASDR!  r> smi! ;

:sxplaynote | hz --
	l.vol smvel!  l.c smcurve!
	l.dur l.delay aurate *. smplayhzat ;

:sxplaysound | 'sonido ratio --		| B = sonido
	swap >b
	l.k 1 <>? ( 2drop ; ) drop				| kind 0 no suena
	l.w 0 max 11 min 3 << 'sfxwaves + @ sxinsT sxsetins
	l.f0 l.f1 l.dur sxslideof smslide!
	l.f0 *. sxplaynote ;

|--------------------------------------------------------------- melodias
| mini-notacion Strudel (eval.r3): cada ciclo se evalua una vez, los eventos se guardan y se
| programan por bloque con smplayhzat (precision de muestra).
| registro de melodia (64 bytes), 8 simultaneas; B apunta al registro en proceso:
|   0 arbol (buffer de eval.r3, 0 = inactiva)  8 largo del ciclo (muestras)  16 inicio del ciclo actual (muestra)
|   24 nro de ciclo  32 instrumento  40 loop  48 vol(dword)  52 crv(dword)  56 eventos del ciclo (-1 = sin generar)
#sxtunes * 512
#sxtoks * $20000		| arbol de cada melodia: 16 KB (512 nodos)
#sxevs * $4000		| eventos del ciclo actual de cada melodia: 2 KB (256 eventos)

:sxtune@ | n -- adr		| registro de la melodia n
	6 << 'sxtunes + ;

:t.tree b> ;
:t.clen b> 8 + ;
:t.cstart b> 16 + ;
:t.cyc b> 24 + ;
:t.ins b> 32 + ;
:t.loop b> 40 + ;
:t.vol b> 48 + ;
:t.crv b> 52 + ;
:t.nev b> 56 + ;

:t.evs | -- adr		| buffer de eventos de la melodia B
	b> 'sxtunes - 6 >> 11 << 'sxevs + ;

| un ciclo = 4 pulsos a 'bpm': duracion en muestras
:sxclen | bpm -- muestras
	aurate 240 * swap 1 max / ;

:sxgen | --			| evalua el ciclo actual de la melodia B y guarda sus eventos
	'stack 'stack> !
	t.tree @ t.cyc @ evalat
	stack> 'stack - 3 >> 256 min dup t.nev !	| t.evs: 256 eventos por melodia
	t.evs 'stack rot move ;

:sxevvel | ev -- vel	| volumen del evento (0 = normal) por el de la melodia
	48 >> $ff and 1? ( 16 << 255 / t.vol d@ *. ; ) drop t.vol d@ ;

:sxev | ev --			| programa el evento si cae dentro de este bloque
	dup 16 >> $ffff and t.clen @ * 16 >> t.cstart @ + sxbstart -	| ev delay
	0 <? ( 2drop ; ) 2048 >=? ( 2drop ; )
	swap										| delay ev
	t.ins @ smi!
	dup sxevvel smvel!  t.crv d@ smcurve!
	dup 32 >> $ff and smnote>hz					| delay ev hz
	swap $ffff and t.clen @ * 16 >> 16 << aurate / 0.9 *.	| delay hz seg
	rot smplayhzat ;

:sxevs1 | --			| eventos del ciclo de la melodia B que caen en este bloque
	t.evs t.nev @ ( 1? 1- >r @+ sxev r> ) 2drop ;

:sxadvance | -- 0/1		| pasa al ciclo siguiente (0 = la melodia termino)
	t.loop @ 0? ( drop 0 t.tree ! 0 ; ) drop
	1 t.cyc +!  t.clen @ t.cstart +!  sxgen 1 ;

:sxtune1 | --			| programa la melodia B en este bloque
	t.tree @ 0? ( drop ; ) drop
	t.nev @ -? ( sxgen ) drop
	64 ( 1? 1-
		sxevs1
		t.cstart @ t.clen @ + sxbstart 2048 + >=? ( 2drop ; ) drop
		sxadvance 0? ( 2drop ; ) drop ) drop ;

:sxtunesched | --
	'sxtunes >b
	8 ( 1? 1- sxtune1 64 b+ ) drop ;

:sxtunesclear | --
	'sxtunes 0 512 cfill ;

|--------------------------------------------------------------- API
:sxtick | --				| hook de supermix: antes de generar cada bloque
	sxclock 'sxbstart !
	smisave sxtunesched smirest
	2048 'sxclock +! ;

|--------------------------------------------------------------- pistas: registro
| 8 pistas x 128 bytes, campos de 64 bits: 0 wave (3 celdas: uiCombo usa var+8 y var+16 como estado)
| 24 a 32 d 40 s 48 r 56 vol 64 crv 72 det (parametros, 16.16)  80 io 88 is (instrumentos
| onda y unison, -1 = sin crear)  96 ins (el que suena)  104 id (melodia en curso, -1 = ninguna).
| Los instrumentos se crean la primera vez que se usa la pista.
#sxtrks * 1024
#sxtkn * 1024		| notas sostenidas: 128 bytes por pista (id de voz por nota midi)
#sxtk 0			| pista en curso (registro)

::sfxtrk | n -- rec		| registro de la pista n (0..7)
	0 max 7 min 7 << 'sxtrks + ;
::tkwave 0 + ;
::tka 24 + ;
::tkd 32 + ;
::tks 40 + ;
::tkr 48 + ;
::tkvol 56 + ;
::tkcrv 64 + ;
::tkdet 72 + ;
:tkio 80 + ;
:tkis 88 + ;
:tkins 96 + ;
:tkid 104 + ;

:sxtkreset | --
	0 ( 8 <? dup sfxtrk 'sxtk !
		0 sxtk tkwave !
		0.002 sxtk tka !  0.05 sxtk tkd !  0.8 sxtk tks !  0.1 sxtk tkr !
		1.0 sxtk tkvol !  0 sxtk tkcrv !  0.0 sxtk tkdet !
		-1 sxtk tkio !  -1 sxtk tkis !  0 sxtk tkins !  -1 sxtk tkid !
		1+ ) drop
	'sxtkn 0 1024 cfill ;

::sfxinit0 | --			| igual que sfxinit pero sin SDL_Init (la app ya inicio SDL / render offline)
	sminit
	0 'sxclock !
	sxtunesclear sxtkreset
	0.001 0.05 0.8 0.1 packADSR 'oscSqr isweep 'sxinsT !
	sxvolume smmaster!
	'sxtick 'smtick ! ;

::sfxinit | --			| SDL audio + supermix + secuenciador
	$10 SDL_Init			| SDL_INIT_AUDIO
	sfxinit0 ;

::sfxupdate | --
	ab[ smupdate ]ba ;

::sfxclock | -- muestras		| muestras generadas hasta ahora (reloj del secuenciador)
	sxclock ;

::sfxvol | v --
	dup 'sxvolume ! smmaster! ;

::sfxplay | 'sonido --
	1.0 smisave ab[ sxplaysound ]ba smirest ;

::sfxplayp | 'sonido semitonos --
	fix. 12 / pow2. smisave ab[ sxplaysound ]ba smirest ;

:sxtunefree | -- id/-1
	0 ( 8 <?
		dup sxtune@ @ 0? ( drop ; ) drop
		1+ ) drop -1 ;

:sxtunenew | "patron" bpm ins loop -- id
	sxtunefree -? ( >r 4drop r> ; )		| txt bpm ins loop id
	dup sxtune@ >b  >r
	t.loop !  t.ins !					| txt bpm
	sxclen t.clen !						| txt
	r@ 14 << 'sxtoks + dup t.tree !		| txt buf
	processat drop
	sxclock t.cstart !  0 t.cyc !  -1 t.nev !
	1.0 t.vol d!  0 t.crv d!
	r> ;

::sfxtune | "patron" bpm ins loop -- id
	ab[ sxtunenew ]ba ;

:sxtunemix | id vol crv -- id
	rot -? ( 3drop -1 ; )				| vol crv id
	dup sxtune@ >b
	>r t.crv d! t.vol d! r> ;

::sfxtunemix | id vol crv -- id
	ab[ sxtunemix ]ba ;

::sfxtunestop | id --
	-? ( drop ; ) 0 swap sxtune@ ! ;

|--- control en vivo de una melodia (id de sfxtune)
:sxtunetext | id "patron" --
	swap -? ( 2drop ; )
	dup sxtune@ >b
	t.tree @ 0? ( 3drop ; ) drop			| txt id
	14 << 'sxtoks + processat drop ;	| se parsea en el buffer de la melodia: el ciclo ya generado no cambia

::sfxtunetext | id "patron" --
	ab[ sxtunetext ]ba ;

:sxtunebpm | id bpm --
	swap -? ( 2drop ; )
	sxtune@ >b
	sxclen t.clen ! ;

::sfxtunebpm | id bpm --
	ab[ sxtunebpm ]ba ;

:sxtuneins | id ins --
	swap -? ( 2drop ; )
	sxtune@ >b
	t.ins ! ;

::sfxtuneins | id ins --
	ab[ sxtuneins ]ba ;

::sfxtuneplaying | id -- 0/1
	-? ( drop 0 ; ) sxtune@ @ 0? ( ; ) drop 1 ;

::sfxtunecycle | id -- n
	-? ( drop 0 ; ) sxtune@ 24 + @ ;

|--------------------------------------------------------------- pistas: API
:sxtkadsr | -- v1 v2
	sxtk tka @ sxtk tkd @ sxtk tks @ sxtk tkr @ packADSR ;

:sxtkset | n --			| envolvente al instrumento n
	sxtkadsr rot smASDR! ;

:sxtkuni? | -- 0/1			| 1 = onda tonal con detune: suena en unison (instrumento supersaw)
	sxtk tkdet @ 0? ( ; ) drop
	sxtk tkwave @ 9 <? ( drop 1 ; ) drop 0 ;

:sxtkwave | --			| funcion de onda en el instrumento (unison si hay detune, simple si no)
	sxtk tkwave @ 0 max 11 min 3 << 'sfxwaves + @
	sxtkuni? 1? ( drop
		sxtk tkis @ smOSC!
		sxtk tkdet @ sxtk tkis @ smAUX!
		sxtk tkis @ sxtk tkins ! ; ) drop
	sxtk tkio @ smOSC!  sxtk tkio @ sxtk tkins ! ;

:sxtkopen | --			| crea los 2 instrumentos de la pista la primera vez
	sxtk tkio @ -? ( drop
		sxtkadsr 'oscSin iosc sxtk tkio !
		sxtkadsr 'oscSaw sxtk tkdet @ isuper sxtk tkis !
		sxtkwave ; ) drop ;

:sxtkapply | --
	sxtkopen
	sxtk tkio @ sxtkset  sxtk tkis @ sxtkset
	sxtkwave
	sxtk tkid @ sxtk tkins @ sxtuneins
	sxtk tkid @ sxtk tkvol @ sxtk tkcrv @ sxtunemix drop ;

::sfxtrkapply | n --
	ab[ sfxtrk 'sxtk ! sxtkapply ]ba ;

:sxtkplay | "patron" bpm --
	sxtkopen
	sxtk tkid @ sfxtuneplaying 1? ( drop			| ya suena: tempo y patron nuevo en el proximo ciclo
		sxtk tkid @ swap sxtunebpm
		sxtk tkid @ swap sxtunetext ; ) drop
	sxtk tkins @ 1 sxtunenew dup sxtk tkid !
	sxtk tkvol @ sxtk tkcrv @ sxtunemix drop ;

::sfxtrkplay | n "patron" bpm --
	ab[ rot sfxtrk 'sxtk ! sxtkplay ]ba ;

::sfxtrkstop | n --
	sfxtrk tkid dup @ sfxtunestop -1 swap ! ;

::sfxtrkbpm | n bpm --
	swap sfxtrk tkid @ swap sfxtunebpm ;

::sfxtrkplaying | n -- 0/1
	sfxtrk tkid @ sfxtuneplaying ;

::sfxtrkcycle | n -- n
	sfxtrk tkid @ sfxtunecycle ;

|--- notas sostenidas (teclado): el id de la voz se guarda por nota
:sxtknote | midi -- adr
	0 max 127 min sxtk 'sxtrks - 'sxtkn + + ;

:sxtkon | midi --
	sxtkopen
	0 max 127 min dup sxtknote
	dup c@ 1? ( 3drop ; ) drop			| midi adr
	sxtk tkins @ smi!  sxtk tkvol @ smvel!  sxtk tkcrv @ smcurve!
	swap smplay swap c! ;

:sxtkoff | midi --
	sxtknote dup c@ 0? ( 2drop ; )
	smstop 0 swap c! ;

::sfxtrkon | midi n --
	smisave ab[ sfxtrk 'sxtk ! sxtkon ]ba smirest ;

::sfxtrkoff | midi n --
	ab[ sfxtrk 'sxtk ! sxtkoff ]ba ;

:sxtkhalt | --			| las melodias y voces ya no existen (sfxstop)
	0 ( 8 <? dup sfxtrk tkid -1 swap !  1+ ) drop
	'sxtkn 0 1024 cfill ;

::sfxstop | --
	smreset sxvolume smmaster!		| smreset deja el master en 1.0
	sxtunesclear sxtkhalt ;
