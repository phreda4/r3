^r3/lib/rand.r3
^r3/lib/sdl2.r3
^r3/lib/sdl2gl.r3
^r3/lib/sdl2gfx.r3
^r3/lib/sdl2ttf.r3
^r3/opengl/shaderobj.r3
^r3/lib/glutil.r3

|-------------------------------------
:glinit
	"13-text ttf | Esc: salir" 800 600 SDLinitGL
	
|	GL_DEPTH_TEST glEnable 
|	GL_CULL_FACE glEnable	
|	GL_LESS glDepthFunc 
	
	0 0 800 600 glViewport
	;	

:mem2float | cnt to from --
	>a >b ( 1? 1 - da@+ f2fp db!+ ) drop ;
	
#fontshader
	
#shfont1 "
@fragment---------------
#version 330 core
in vec2 uv;
uniform sampler2D u_FontTexture;
uniform vec4 fgColor;
out vec4 FragColor;

void main()
{
//	float alpha = texture(u_FontTexture, uv).a;
//	vec4 Fc = vec4(1,1,0.2,1);FragColor = vec4(Fc.rgb, alpha);
	//FragColor = vec4(fgColor.rgb, alpha);
	//FragColor = vec4(1,1,1,1);
	FragColor = texture(u_FontTexture, uv);
}
@vertex-----------------
#version 330 core
layout (location = 0) in vec2 aPos;
layout (location = 1) in vec2 uvIn;
out vec2 uv;

void main()
{
	gl_Position = vec4(aPos.x, aPos.y, 0.0, 1.0);
	uv = uvIn;
}
@-----------------------
"

:initshaders
	'shfont1
	loadShaderv 'fontshader !
	;	
	
#font
#ink
#x #y
#t

#surface
:Surface->w surface 16 + d@ ;
:Surface->h surface 20 + d@ ;
:Surface->p surface 24 + d@ ;
:Surface->pixels surface 32 + @ ;
:GLBPP 
	surface 8 + @ 16 + c@
	32 =? ( drop GL_RGBA ; ) 
	24 =? ( drop GL_RGB ; )
	drop GL_RED ;	

:fp, f2fp , ;

#tt #vt #bt
#ws #hs

:glrendertext | "" x y --
	'y ! 'x ! 
	
	fontshader glUseProgram
	
	1 'tt glGenTextures
    GL_TEXTURE_2D tt glBindTexture
	font swap ink TTF_RenderUTF8_Blended 'Surface !
	GL_TEXTURE_2D 0 GLBPP Surface->p 2 >> Surface->h 0 pick3  GL_UNSIGNED_BYTE Surface->pixels glTexImage2D
	GL_TEXTURE_2D GL_TEXTURE_MIN_FILTER GL_NEAREST glTexParameteri
	GL_TEXTURE_2D GL_TEXTURE_MAG_FILTER GL_NEAREST glTexParameteri
	Surface->w 0.005 * 'ws !
	Surface->h 0.005 * 'hs !
	surface SDL_FreeSurface
	
	GL_TEXTURE0 glActiveTexture
	GL_TEXTURE_2D tt glBindTexture
	
	1 'vt glGenVertexArrays
	1 'bt glGenBuffers
	vt glBindVertexArray
	GL_ARRAY_BUFFER bt glBindBuffer
	
	mark
	x fp, y fp, 			0.0 fp, 1.0 fp,
	x ws + fp, y fp, 		1.0 fp, 1.0 fp,
	x ws + fp, y hs + fp, 	1.0 fp, 0.0 fp,
	x fp, y hs + fp, 		0.0 fp, 0.0 fp,
	empty | size
	
	GL_ARRAY_BUFFER 16 2 << here GL_STATIC_DRAW glBufferData
	0 glEnableVertexAttribArray 0 3 GL_FLOAT GL_FALSE 4 2 << 0 glVertexAttribPointer
	1 glEnableVertexAttribArray 1 2 GL_FLOAT GL_FALSE 4 2 << 2 2 << glVertexAttribPointer
	
	GL_BLEND glEnable
	GL_SRC_ALPHA GL_ONE_MINUS_SRC_ALPHA glBlendFunc

	GL_TRIANGLE_FAN 0 4 glDrawArrays | 16 bytes per vertex
	0 glBindVertexArray
	1 'vt glDeleteVertexArrays
	1 'bt glDeleteBuffers	
	1 'tt glDeleteTextures
	;
	
:main
	|gui
	|'dnlook 'movelook onDnMove

	$4100 glClear | color+depth

	"Hola Mundo" -0.8 -0.8 glrendertext
	$ffffff 'ink !
	SDL_windows SDL_GL_SwapWindow
	SDLkey
	>esc< =? ( exit ) 	
	
	drop ;		
|----------- BOOT
:
	glinit
	initshaders

	"media/ttf/Roboto-bold.ttf" 24 TTF_OpenFont 
	0? ( drop "No se encontro la fuente TTF" .println .flush SDL_Quit ; )
	'font !
|	font 1 TTF_SetFontSDF
	$ffff0000 'ink !
	
	'main SDLshow
	SDL_Quit
	;	