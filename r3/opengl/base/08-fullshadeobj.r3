| OpenGL example
| PHREDA 2023
|MEM 64
^r3/lib/sdl2.r3
^r3/lib/sdl2gl.r3
^r3/lib/glutil.r3
^r3/lib/3dgl.r3

^r3/lib/rand.r3
^r3/util/arr16.r3
^r3/rimm/rimmgl.r3
^r3/rimm/rimmwid.r3
^r3/opengl/shaderobj.r3

#flpos [ 1.2 20.0 2.0 ] | light position
#flamb [ 1.0 1.0 1.0 ] | ambi
#fldif [ 0.9 0.9 0.9 ] | diffuse
#flspe [ 1.0 1.0 1.0 ] | spec
	
#fprojection * 64
#fview * 64
#fmodel * 64
	
#pEye 0.0 0.0 3.0
#pTo 0 0 0
#pUp 0 1.0 0

:eyecam
	'pEye 'pTo 'pUp mlookat 'fview mcpyf ;

:initvec
	matini
	0.1 1000.0 0.9 3.0 4.0 /. mperspective 
	'fprojection mcpyf	| perspective matrix
|	'fmodel midf	| view matrix >>
	eyecam		| eyemat
	12 'flpos memfloat 
	;

|--------------	
#o1 * 80
#arrayobj 0 0
#fhit

:hit | mask pos -- pos
	-1.0 <? ( over 'fhit +! )
	1.0 >? ( over 'fhit +! )
	nip ;
	
:rhit	
	fhit 
	%1 and? ( b> 8 + dup @ neg swap ! )
	%10 and? ( b> 16 + dup @ neg swap ! )
	%100 and? ( b> 24 + dup @ neg swap !  )
	drop ;
	
:objexec | adr -- 
	dup 8 + >b
	|------- rot+pos obj
	0 'fhit ! 
	matini 
	b@+ %1 b@+ hit %10 b@+ hit %100 b@+ hit mrpos
	'fmodel mcpyf | model matrix
	
	|------- refresh & hit
	5 3 << + >b rhit
	b@+ b> 5 3 << - dup @ rot +rota swap !
	b@+ b> 5 3 << - +! | +x
	b@+ b> 5 3 << - +! | +y
	b@+ b> 5 3 << - +! | +z
	
	|------- draw
	startshader
	'fprojection shadercam
	'flpos shaderlight
	b@+ drawobjm
	;
	
:+obj | obj vz vy vx vrzyx z y x rzyx --
	'objexec 'arrayobj p!+ >a 
	a!+ a!+ a!+ a!+ 
	a!+ a!+ a!+ a!+ 
	a! ;

#cntobj 
:objrand
	cntobj randmax 3 << 'o1 + @ ;
	
:velrot 0.01 randmax 0.005 - ;
:velpos 0.02 randmax 0.01 - ;
	
:+objr	
	velpos velpos velpos |vz |vy |vx
	velrot velrot velrot packrota |vrz |vry |vrx
	0 0 0 
	0 | 0 0 0 packrota
	+obj ;

:+objr2
	0 0 0 
	velrot velrot velrot packrota
	2.0 randmax 1.0 -	| pos z
	2.0 randmax 1.0 - | pos y
	2.0 randmax 1.0 - | pos x	
	0 | 0 0 0 packrota
	+obj ;

|------ vista
#xm #ym
#rx #ry

:dnlook
	SDLx SDLy 'ym ! 'xm ! ;

:movelook
	SDLx SDLy
	ym over 'ym ! - neg 7 << 'rx +!
	xm over 'xm ! - 7 << neg 'ry +!  ;

|--------------	
:main
	uiStart immFull
	immMouse
	1 =? ( sdlw 0.2 * 'pEye 16 + +! eyecam ) | over
	2 =? ( dnlook )
	3 =? ( movelook ) | active
	drop

	SDLGLcls
	'arrayobj p.draw

	SDL_windows SDL_GL_SwapWindow
	SDLkey
	>esc< =? ( exit ) 	
	<f1> =? ( 50 ( 1? 1- objrand +objr ) drop ) 
	<f2> =? ( 50 ( 1? 1- objrand +objr2 ) drop ) 
	<f3> =? ( 'arrayobj dup @ swap p.del )
	
	<up> =? ( 0.1 'pEye +! eyecam )
	<dn> =? ( -0.1 'pEye +! eyecam )
	<le> =? ( 0.1 'pEye 8 + +! eyecam )
	<ri> =? ( -0.1 'pEye 8 + +! eyecam )
	<a> =? ( 0.1 'pEye 16 + +! eyecam )
	<d> =? ( -0.1 'pEye 16 + +! eyecam )

	<spc> =? ( objrand 0 0 0 0 0 0.0 0.0 0 +obj )
	drop ;	


#objs 	
"media/obj/Mario/mario.objm"
|"media/obj/rock.objm"
|"media/obj/food/Lollipop.objm"
 ( 0 )

|---------------------------		
:ini	
	loadshaderobj			| load shader
	0 'cntobj !
	'o1 >a			| load objs
	'objs ( dup c@ 1? drop
		dup loadobjm a!+
		1 'cntobj +!
		>>0 ) drop
	initvec
	1000 'arrayobj p.ini 
|	.cls	
	.cr .cr glinfo
	"<esc> - Exit" .println
	"<f1> - 50 obj moving" .println
	"<f2> - 50 obj static" .println
	"<spc> - 1 obj moving" .println	
	
|	 o1 0 0 0 $001000f0000e -0.5 0.0 0.0 0 +obj 
	;
	
|----------- BOOT
:
	"08-fullshadeobj | Rueda: zoom | Flechas, A/D: camara | F1: 50 moviles | F2: 50 fijos | F3: borrar 1 | Espacio: 1 mas | Esc: salir" 800 600 SDLinitGL
	glInfo	
	GL_DEPTH_TEST glEnable 
	GL_CULL_FACE glEnable	
	GL_LESS glDepthFunc 
 	ini
	20 ( 1? 1- objrand +objr2 ) drop
	'main SDLshow
    SDL_Quit 
	;	