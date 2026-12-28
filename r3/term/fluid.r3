| fluid.r3 - simulacion de fluidos en terminal (SPH + marching squares)
| Autor original: Yusuke Endoh (mame) - endoh1, IOCCC 2012 "Fluid Sim!"
| Version r3forth: port para phreda4/r3
| ESC salir - 1 2 3 escena - R reiniciar
^r3/lib/console.r3
^r3/lib/math.r3

| particula (64 bytes): 0 x  8 y  16 vx  24 vy  32 fx  40 fy  48 dens  56 pared
#part * 256000	| 4000 particulas
#pend
#esc 0

#mk * 2000		| mascara de marching squares 81x24 (col 80 oculta)
#den * 8000		| densidad entera por celda
#chs "#/\_\||,//|.-`' "
#band ( 5 4 3 1 0 )

#sc1
"#                                                                              #"
"#        oooooooooo                                                            #"
"#        ooooooooooo                                                           #"
"#        oooooooooooo                                                          #"
"#        ooooooooooo                                                           #"
"#        oooooooooo                                                            #"
"#                                                                              #"
"#                    #                                                         #"
"#                     ##                                                       #"
"#                       ##                                                     #"
"#                         ##                                                   #"
"#                                                                              #"
"#                                               ##                             #"
"#                                             ##                               #"
"#                                           ##                                 #"
"#                                         ##                                   #"
"#                                                                              #"
"#                                                                              #"
"#                                                                              #"
"#                                                                              #"
"#                                                                              #"
"#                                                                              #"
"################################################################################"
""

#sc2
"#                                                                              #"
"#   oooooooooooooo                                        oooooooooooooo       #"
"#   oooooooooooooo                                        oooooooooooooo       #"
"#   oooooooooooooo                                        oooooooooooooo       #"
"#   oooooooooooooo                                        oooooooooooooo       #"
"#                                                                              #"
"#                                                                              #"
"##                                                                            ##"
" ##                                                                          ## "
"  ##                                                                        ##  "
"   ##                                                                      ##   "
"    ##                                                                    ##    "
"     ##                                                                  ##     "
"      ##                                                                ##      "
"       ##                                                              ##       "
"        ##                                                            ##        "
"         ##                              ##                          ##         "
"          ##                            ####                        ##          "
"           ##                          ######                      ##           "
"            ##                                                    ##            "
"             ##                                                  ##             "
"              ######################################################            "
""

#sc3
"#                                                                              #"
"#  oooooooooooooooooo                                                          #"
"#  oooooooooooooooooo                                                          #"
"#  oooooooooooooooooo                                                          #"
"#  oooooooooooooooooo                                                          #"
"#  oooooooooooooooooo                                                          #"
"#  oooooooooooooooooo                                                          #"
"#                                                                              #"
"##########################                                                     #"
"#                                                                              #"
"#                                                                              #"
"#                             ##########################                       #"
"#                                                                              #"
"#                                                                              #"
"#                                                     ##########################"
"#                                                                              #"
"#                                                                              #"
"#                  #                        #                                  #"
"#                  #                        #                                  #"
"#                  #                        #                                  #"
"#                  #                        #                                  #"
"#                  #                        #                                  #"
"################################################################################"
""

|---------------- carga de escena
:+part | pared x y -- pared ; agrega en A
	swap 16 << a!+ 16 << a!+
	0 a!+ 0 a!+ 0 a!+ 0 a!+ 0 a!+
	dup a!+ ;

:newp | x y pared -- ; graba en A
	rot 16 << a!+ swap 16 << a!+ 40 a+ a!+ ;

#sx #sy

:wall? | c -- 0/1
	$23 =? ( drop 1 ; ) drop 0 ;

:addcol | pared --
	sx sy 2* pick2 newp
	sx sy 2* 1+ rot newp ;

:loadrow | str -- str'
	0 'sx !
	( c@+ 1?
		32 <>? ( dup wall? addcol )
		drop 1 'sx +! ) drop ;

:loadscene | 'sc --
	'part 0 256000 cfill
	'part >a 0 'sy !
	( dup c@ 1? drop
		loadrow 1 'sy +! ) 2drop
	a> 'pend ! ;

:reload
	esc
	0 =? ( drop 'sc1 loadscene ; )
	1 =? ( drop 'sc2 loadscene ; )
	drop 'sc3 loadscene ;

|---------------- densidad (A=p B=q)
:dens1
	a> @ b> @ -
	dup abs 2.0 >? ( 2drop ; ) drop
	a> 8 + @ b> 8 + @ -
	dup abs 2.0 >? ( 3drop ; ) drop
	dup *. swap dup *. +
	4.0 >? ( drop ; )
	sqrt. 2/ 1.0 - dup *.
	dup a> 48 + +!
	b> 48 + +! ;

:density
	'part ( pend <?				| propia = 1.0, pared + 9.0
		dup 56 + @ 9 * 1+ 16 << over 48 + !
		64 + ) drop
	'part ( pend <?
		dup >a
		dup 64 + ( pend <? dup >b dens1 64 + ) drop
		64 + ) drop ;

|---------------- fuerzas (A=p B=q)
:addfy | u --
	dup a> 48 + @ /. a> 40 + +!
	b> 48 + @ /. neg b> 40 + +! ;

:addfx | u --
	dup a> 48 + @ /. a> 32 + +!
	b> 48 + @ /. neg b> 32 + +! ;

:force1
	a> 56 + @ b> 56 + @ and 1? ( drop ; ) drop
	a> @ b> @ -
	dup abs 2.0 >? ( 2drop ; ) drop
	a> 8 + @ b> 8 + @ -
	dup abs 2.0 >? ( 3drop ; ) drop		| dx dy
	over dup *. over dup *. +
	4.0 >? ( 3drop ; )
	sqrt. 2/ 1.0 -						| dx dy w
	3.0 a> 48 + @ - b> 48 + @ - 2 <<	| dx dy w k
	rot over *. a> 24 + @ b> 24 + @ - 3 << +
	pick2 *. addfy						| dx w k
	rot *. a> 16 + @ b> 16 + @ - 3 << +
	*. addfx ;

:forces
	'part ( pend <?				| gravedad
		0 over 32 + ! 1.0 over 40 + !
		64 + ) drop
	'part ( pend <?
		dup >a
		dup 64 + ( pend <? dup >b force1 64 + ) drop
		64 + ) drop ;

:move1 | adr -- adr ; las paredes no se mueven
	dup 56 + @ 1? ( drop ; ) drop
	dup 16 + >a
	a> 16 + @ 10 / a@ + dup a!+		| adr vx
	over +!
	a> 16 + @ 10 / a@ + dup a!		| adr vy
	over 8 + +! ;

:movep
	'part ( pend <? move1 64 + ) drop ;

|---------------- dibujo
:plot | adr -- adr
	dup @ int.
	0 <? ( drop ; ) 79 >? ( drop ; )
	over 8 + @ 17 >>
	0 <? ( 2drop ; ) 22 >? ( 2drop ; )
	81 * +							| adr idx
	dup 'mk +
	dup c@ 8 or over c! 1+
	dup c@ 4 or over c! 80 +
	dup c@ 2 or over c! 1+
	dup c@ 1 or swap c!
	2 << 'den + >a					| adr
	dup 48 + @ int.
	a> d@ over + da!+				| +0
	a> d@ over + da!+				| +1
	316 a+
	a> d@ over + da!+				| +81
	a> d@ + da! ;					| +82

:kband | v -- 0..5
	56 << 56 >> abs 16 - 0 max 4 min 'band + c@ ;

:color | dens -- c256
	dup 20 - kband
	over 40 - kband 6 * +
	swap 60 - kband 36 * + 16 + ;

#lc
:setbg | c --
	lc =? ( drop ; ) dup 'lc ! .bc ;

:drawcell | idx -- idx
	dup 2 << 'den + d@ color setbg
	15 over 'mk + c@ - 'chs + c@ .emit ;

:render
	'mk 0 1944 cfill
	'den 0 1944 dfill
	'part ( pend <? plot 64 + ) drop
	.home
	0 ( 23 <?
		-1 'lc ! .White
		0 ( 80 <?
			over 81 * over + drawcell drop
			1+ ) drop
		.Reset .cr
		1+ ) drop
	" Fluid Sim - Yusuke Endoh, IOCCC 2012 | 1-3 escena  R reinicia  ESC sale" .write
	.flush ;

|---------------- principal
:key | key --
	$31 =? ( drop 0 'esc ! reload ; )
	$32 =? ( drop 1 'esc ! reload ; )
	$33 =? ( drop 2 'esc ! reload ; )
	$72 =? ( drop reload ; )
	$52 =? ( drop reload ; )
	drop ;

:main
	.alsb .hidec .cls
	reload
	( inkey [esc] <>?
		key
		density forces movep
		render
		10 ms
		) drop
	.Reset .cls .masb .showc .flush ;

: main .free ;
