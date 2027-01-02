| gl33.r3 - apoyo para GL 3.3 core (hardware viejo)
^r3/lib/sdl2gl.r3
^r3/lib/glutil.r3

#sys-glTexBuffer
#gid
#ctx

##GL_RG32UI $823C
##GL_R32UI $8236

::gl33sub | ubo off size 'data --	; reemplaza glNamedBufferSubData
	>r >r >r
	GL_UNIFORM_BUFFER swap glBindBuffer
	GL_UNIFORM_BUFFER r> r> r> glBufferSubData ;

::gl33buf | size 'data usage -- buf
	>r >r >r
	1 'gid glGenBuffers
	GL_ARRAY_BUFFER gid glBindBuffer
	GL_ARRAY_BUFFER r> r> r> glBufferData
	GL_ARRAY_BUFFER 0 glBindBuffer
	gid ;

::gl33tbo | ifmt buf -- tex		; texture buffer (usa la unidad 8)
	$84C8 glActiveTexture
	1 'gid glGenTextures
	$8C2A gid glBindTexture
	$8C2A -rot sys-glTexBuffer sys3 drop
	GL_TEXTURE0 glActiveTexture
	gid ;

::gl33tbind | tex unit --
	GL_TEXTURE0 + glActiveTexture
	$8C2A swap glBindTexture ;

::gl33inst | buf --		; instancias de 32 bytes en los atributos 1 2 3 del vao actual
	GL_ARRAY_BUFFER swap glBindBuffer
	1 glEnableVertexAttribArray
	1 3 GL_UNSIGNED_INT 32 0 glVertexAttribIPointer
	1 1 glVertexAttribDivisor
	2 glEnableVertexAttribArray
	2 2 GL_INT 32 12 glVertexAttribIPointer
	2 1 glVertexAttribDivisor
	3 glEnableVertexAttribArray
	3 3 GL_INT 32 20 glVertexAttribIPointer
	3 1 glVertexAttribDivisor
	GL_ARRAY_BUFFER 0 glBindBuffer ;

:ubobind | prog "name" binding -- prog
	>r over swap glGetUniformBlockIndex
	$ffffffff and $ffffffff =? ( r> 2drop ; )
	r> pick2 -rot glUniformBlockBinding ;

::gl33load | 'shader -- prog	; compila y liga los UBO de renderlib
	loadShaderv
	"Matrices" 0 ubobind
	"DirectLight" 1 ubobind
	"PointLights" 2 ubobind
	"ShadowU" 3 ubobind ;

::gl33samp | prog "sampler" unit --
	rot dup glUseProgram rot glGetUniformLocation swap glUniform1i ;

|--- reemplaza GLIni de sdl2gl.r3: contexto 3.3
::GLIni | w h --
	'sh ! 'sw !
	$3231 SDL_init
	17 3 SDL_GL_SetAttribute		| version mayor
	18 3 SDL_GL_SetAttribute
	21 1 SDL_GL_SetAttribute
	5 1 SDL_GL_SetAttribute
	6 24 SDL_GL_SetAttribute
	$1FFF0000 dup sw sh $22 SDL_CreateWindow 'SDL_windows !
	SDL_windows SDL_GL_CreateContext 'ctx !
	1 SDL_GL_SetSwapInterval
	InitGLAPI
	"glTexBuffer" SDL_GL_GetProcAddress 'sys-glTexBuffer !
	5 'vcolorgl memfloat ;
