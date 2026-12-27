| carga de shaders desde dos archivos
^r3/lib/mem.r3
^r3/lib/sdl2.r3
^r3/lib/sdl2gl.r3

#frag
#vert
#t		| aux var

:shCheckErr | ss --
	dup GL_COMPILE_STATUS 't glGetShaderiv
	t 1? ( 2drop ; ) drop
	512 0 here glGetShaderInfoLog
	here .println ;
	
:prCheckErr | ss --
	dup GL_LINK_STATUS 't glGetProgramiv
	t 1? ( 2drop ; ) drop
	512 't here glGetProgramInfoLog
	here .println ;

| load shader/vertex shader and return id
| free memory used - return 0 if fail
::loadShaders | "fragment" "vertex" -- idprogram
	here 16 + 	| room for 'vert and 'frag
	dup 'vert !
	swap LOAD vert =? ( 2drop 0 ; ) 
	0 swap c!+ 
	dup 'frag !
	swap LOAD frag =? ( drop 0 ; )  
	0 swap c!
	frag vert here !+ !
	|"vertex shader." .println
	GL_VERTEX_SHADER glCreateShader dup 
	dup 1 here 0 glShaderSource
	dup glCompileShader 
	dup GL_COMPILE_STATUS 't glGetShaderiv 
	t 0? ( drop shCheckErr 0 ; ) drop
	'vert !
	|"fragment shader." .println
	GL_FRAGMENT_SHADER glCreateShader dup
	dup 1 here 8 + 0 glShaderSource
	dup glCompileShader
	dup GL_COMPILE_STATUS 't glGetShaderiv 
	t 0? ( drop shCheckErr 0 ; ) drop
	'frag ! 
	
	glCreateProgram |'programID !
	dup vert glAttachShader
	dup frag glAttachShader
	dup glLinkProgram 
	dup glValidateProgram
	dup GL_LINK_STATUS 't glGetProgramiv 
	t 0? ( drop prCheckErr 0 ; ) drop
	
	vert glDeleteShader
	frag glDeleteShader
	;
