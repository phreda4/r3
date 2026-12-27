| camara orbital con el mouse, alrededor de 0 0 0
| 'dnorbit 'mvorbit onDnMove
| 'pEye orbit	| deja en 'orbeye el ojo pEye girado
^r3/lib/3dgl.r3
^r3/lib/sdl2.r3

#xm #ym
#opitch #oyaw
##orbeye 0 0 0

::dnorbit
	SDLx SDLy 'ym ! 'xm ! ;

::mvorbit
	SDLx SDLy
	ym over 'ym ! - 7 << opitch swap - -0.2 max 0.2 min 'opitch !
	xm over 'xm ! - 7 << 'oyaw +! ;

::orbit | 'eye --
	ab[ >a
	oyaw sincos				| s c
	a@ over *. a> 16 + @ pick3 *. +		| s c x'
	a> 16 + @ pick2 *. a@ pick4 *. -		| s c x' z'
	2swap 2drop
	a@ dup *. a> 16 + @ dup *. + sqrt.	| x' z' h
	opitch sincos				| x' z' h s c
	pick2 over *. a> 8 + @ pick3 *. - 0.1 max	| x' z' h s c h2
	a> 8 + @ pick2 *. pick4 pick4 *. + 'orbeye 8 + !
	nip nip					| x' z' h h2
	swap 1 max /.				| x' z' k
	swap over *. 'orbeye 16 + !
	*. 'orbeye !
	]ba ;

::orbitz | 'eye -- ; como orbit, para escenas con Z hacia arriba
	@+ 'orbeye ! @+ neg 'orbeye 16 + ! @ 'orbeye 8 + !	| x z -y
	'orbeye orbit
	'orbeye 8 + @ 'orbeye 16 + @ neg 'orbeye 8 + ! 'orbeye 16 + ! ;
