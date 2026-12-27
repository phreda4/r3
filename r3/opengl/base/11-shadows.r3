| OpenGL example
| PHREDA 2023
|MEM 64
^r3/lib/3dgl.r3
^r3/lib/rand.r3
^r3/lib/gui.r3
^r3/util/arr16.r3

^r3/lib/sdl2.r3
^r3/lib/sdl2gl.r3

^r3/opengl/shaderobj.r3
^r3/opengl/glorbit.r3
^r3/lib/glutil.r3

|-------------------------------------
#fprojection * 64
#fview * 64
	
#pEye 1.0 7.0 7.0
#fpEye [ 0 0 0 ]
#pTo 0 0 0
#pUp 0 1.0 0

#lightPos -4.0 4.0 -1.0 
#flightPos [ 0 0 0  ]

#lightSpaceMatrix * 64

#borderColor [ 1.0 1.0 1.0 1.0 ]

#near_plane [ 1.0 ]
#far_plane [ 7.5 ]

|-----------
#cubevao
#cubevbo

#vertcube [ | back face
	-1.0 -1.0 -1.0  0.0  0.0 -1.0 0.0 0.0 | bottom-left
	 1.0  1.0 -1.0  0.0  0.0 -1.0 1.0 1.0 | top-right
	 1.0 -1.0 -1.0  0.0  0.0 -1.0 1.0 0.0 | bottom-right         
	 1.0  1.0 -1.0  0.0  0.0 -1.0 1.0 1.0 | top-right
	-1.0 -1.0 -1.0  0.0  0.0 -1.0 0.0 0.0 | bottom-left
	-1.0  1.0 -1.0  0.0  0.0 -1.0 0.0 1.0 | top-left
	| front face
	-1.0 -1.0  1.0  0.0  0.0  1.0 0.0 0.0 | bottom-left
	 1.0 -1.0  1.0  0.0  0.0  1.0 1.0 0.0 | bottom-right
	 1.0  1.0  1.0  0.0  0.0  1.0 1.0 1.0 | top-right
	 1.0  1.0  1.0  0.0  0.0  1.0 1.0 1.0 | top-right
	-1.0  1.0  1.0  0.0  0.0  1.0 0.0 1.0 | top-left
	-1.0 -1.0  1.0  0.0  0.0  1.0 0.0 0.0 | bottom-left
	| left face
	-1.0  1.0  1.0 -1.0  0.0  0.0 1.0 0.0 | top-right
	-1.0  1.0 -1.0 -1.0  0.0  0.0 1.0 1.0 | top-left
	-1.0 -1.0 -1.0 -1.0  0.0  0.0 0.0 1.0 | bottom-left
	-1.0 -1.0 -1.0 -1.0  0.0  0.0 0.0 1.0 | bottom-left
	-1.0 -1.0  1.0 -1.0  0.0  0.0 0.0 0.0 | bottom-right
	-1.0  1.0  1.0 -1.0  0.0  0.0 1.0 0.0 | top-right
	| right face
	 1.0  1.0  1.0  1.0  0.0  0.0 1.0 0.0 | top-left
	 1.0 -1.0 -1.0  1.0  0.0  0.0 0.0 1.0 | bottom-right
	 1.0  1.0 -1.0  1.0  0.0  0.0 1.0 1.0 | top-right         
	 1.0 -1.0 -1.0  1.0  0.0  0.0 0.0 1.0 | bottom-right
	 1.0  1.0  1.0  1.0  0.0  0.0 1.0 0.0 | top-left
	 1.0 -1.0  1.0  1.0  0.0  0.0 0.0 0.0 | bottom-left     
	| bottom face
	-1.0 -1.0 -1.0  0.0 -1.0  0.0 0.0 1.0 | top-right
	 1.0 -1.0 -1.0  0.0 -1.0  0.0 1.0 1.0 | top-left
	 1.0 -1.0  1.0  0.0 -1.0  0.0 1.0 0.0 | bottom-left
	 1.0 -1.0  1.0  0.0 -1.0  0.0 1.0 0.0 | bottom-left
	-1.0 -1.0  1.0  0.0 -1.0  0.0 0.0 0.0 | bottom-right
	-1.0 -1.0 -1.0  0.0 -1.0  0.0 0.0 1.0 | top-right
	| top face
	-1.0  1.0 -1.0  0.0  1.0  0.0 0.0 1.0 | top-left
	 1.0  1.0  1.0  0.0  1.0  0.0 1.0 0.0 | bottom-right
	 1.0  1.0 -1.0  0.0  1.0  0.0 1.0 1.0 | top-right     
	 1.0  1.0  1.0  0.0  1.0  0.0 1.0 0.0 | bottom-right
	-1.0  1.0 -1.0  0.0  1.0  0.0 0.0 1.0 | top-left
	-1.0  1.0  1.0  0.0  1.0  0.0 0.0 0.0  | bottom-left        
	]
	
:initcube
	1 'cubeVAO glGenVertexArrays
	1 'cubeVBO glGenBuffers
	| fill buffer
	36 8 * 'vertcube memfloat
	GL_ARRAY_BUFFER cubeVBO glBindBuffer
	GL_ARRAY_BUFFER 36 8 * 2 << 'vertcube GL_STATIC_DRAW glBufferData
	| link vertex attributes
	cubeVAO glBindVertexArray
	0 glEnableVertexAttribArray
	0 3 GL_FLOAT GL_FALSE 8 2 << 0 glVertexAttribPointer
	1 glEnableVertexAttribArray
	1 3 GL_FLOAT GL_FALSE 8 2 << 3 2 << glVertexAttribPointer
	2 glEnableVertexAttribArray
	2 2 GL_FLOAT GL_FALSE 8 2 << 6 2 << glVertexAttribPointer
	GL_ARRAY_BUFFER 0 glBindBuffer
	0 glBindVertexArray
	;

:rendercube
    cubevao glBindVertexArray
    GL_TRIANGLES 0 36 glDrawArrays 
    0 glBindVertexArray
	;
	
#vertplane [ | positions   | normals    | texcoords 8 *
	 25.0 -0.5  25.0  0.0 1.0 0.0  25.0  0.0
	 25.0 -0.5 -25.0  0.0 1.0 0.0  25.0 25.0 	 
	-25.0 -0.5 -25.0  0.0 1.0 0.0   0.0 25.0	 
	-25.0 -0.5  25.0  0.0 1.0 0.0   0.0  0.0
	 ]
	
#planeVAO
#planeVBO

:initplane		 
    1 'planeVAO glGenVertexArrays
    1 'planeVBO glGenBuffers
    planeVAO glBindVertexArray
    GL_ARRAY_BUFFER planeVBO glBindBuffer
	4 8 * 'vertplane memfloat
    GL_ARRAY_BUFFER 48 2 << 'vertplane GL_STATIC_DRAW glBufferData
    0 glEnableVertexAttribArray
    0 3 GL_FLOAT GL_FALSE 8 2 << 0 glVertexAttribPointer
    1 glEnableVertexAttribArray
    1 3 GL_FLOAT GL_FALSE 8 2 << 3 2 << glVertexAttribPointer
    2 glEnableVertexAttribArray
    2 2 GL_FLOAT GL_FALSE 8 2 << 6 2 << glVertexAttribPointer
    0 glBindVertexArray
	;

:renderplane
    planeVAO glBindVertexArray
	GL_TRIANGLE_FAN 0 4 glDrawArrays 
    0 glBindVertexArray
	;
	
|----------------------------------------------	
#quadVAO
#quadVBO

#quadVertices [
	-0.98 0.98 0.0 0.0 1.0
	-0.98 0.2 0.0 0.0 0.0
	-0.2 0.98 0.0 1.0 1.0
	-0.2 0.2 0.0 1.0 0.0
	]

:initquad
	20 'quadVertices memfloat
	1 'quadVAO glGenVertexArrays
	1 'quadVBO glGenBuffers
	quadVAO glBindVertexArray
	GL_ARRAY_BUFFER quadVBO glBindBuffer
	GL_ARRAY_BUFFER 20 2 << 'quadVertices GL_STATIC_DRAW glBufferData
	0 glEnableVertexAttribArray
	0 3 GL_FLOAT GL_FALSE 5 2 << 0 glVertexAttribPointer
	1 glEnableVertexAttribArray
	1 2 GL_FLOAT GL_FALSE 5 2 << 3 2 << glVertexAttribPointer
	;
	
:renderquad
	quadVAO glBindVertexArray
	GL_TRIANGLE_STRIP 0 4 glDrawArrays
	0 glBindVertexArray
	;
	
|----------------------------------------------	
#shader	
#simpleDepthShader
#debugDepthQuad

#woodTexture 
#marbleTexture 

#shshadow "
@fragment---------------
#version 330 core
out vec4 FragColor;

in VS_OUT {
    vec3 FragPos;
    vec3 Normal;
    vec2 TexCoords;
    vec4 FragPosLightSpace;
} fs_in;

uniform sampler2D diffuseTexture;
uniform sampler2D shadowMap;

uniform vec3 lightPos;
uniform vec3 viewPos;

float ShadowCalculation(vec4 fragPosLightSpace)
{
    // perform perspective divide
    vec3 projCoords = fragPosLightSpace.xyz / fragPosLightSpace.w;
    // transform to [0,1] range
    projCoords = projCoords * 0.5 + 0.5;
    // get closest depth value from light's perspective (using [0,1] range fragPosLight as coords)
    float closestDepth = texture(shadowMap, projCoords.xy).r; 
    // get depth of current fragment from light's perspective
    float currentDepth = projCoords.z;
    // check whether current frag pos is in shadow
	float bias = 0.006; //max(0.05 * (1.0 - dot(Normal, lightDir)), 0.005);  
	
    float shadow = currentDepth - bias > closestDepth  ? 1.0 : 0.0;

    return shadow;
}

void main()
{           
    vec3 color = texture(diffuseTexture, fs_in.TexCoords).rgb;
    vec3 normal = normalize(fs_in.Normal);
    vec3 lightColor = vec3(1.0);
    // ambient
    vec3 ambient = 0.3 * lightColor;
    // diffuse
    vec3 lightDir = normalize(lightPos - fs_in.FragPos);
    float diff = max(dot(lightDir, normal), 0.0);
    vec3 diffuse = diff * lightColor;
    // specular
    vec3 viewDir = normalize(viewPos - fs_in.FragPos);
    vec3 reflectDir = reflect(-lightDir, normal);
    float spec = 0.0;
    vec3 halfwayDir = normalize(lightDir + viewDir);  
    spec = pow(max(dot(normal, halfwayDir), 0.0), 64.0);
    vec3 specular = spec * lightColor;    
    // calculate shadow
    float shadow = ShadowCalculation(fs_in.FragPosLightSpace);                      
    vec3 lighting = (ambient + (1.0 - shadow) * (diffuse + specular)) * color;    
    
    FragColor = vec4(lighting, 1.0);
}
@vertex-----------------
#version 330 core
layout (location = 0) in vec3 aPos;
layout (location = 1) in vec3 aNormal;
layout (location = 2) in vec2 aTexCoords;

out vec2 TexCoords;

out VS_OUT {
    vec3 FragPos;
    vec3 Normal;
    vec2 TexCoords;
    vec4 FragPosLightSpace;
} vs_out;

uniform mat4 projection;
uniform mat4 view;
uniform mat4 model;
uniform mat4 lightSpaceMatrix;

void main()
{
    vs_out.FragPos = vec3(model * vec4(aPos, 1.0));
    vs_out.Normal = transpose(inverse(mat3(model))) * aNormal;
    vs_out.TexCoords = aTexCoords;
    vs_out.FragPosLightSpace = lightSpaceMatrix * vec4(vs_out.FragPos, 1.0);
    gl_Position = projection * view * model * vec4(aPos, 1.0);
}
@-----------------------
"

#shdepth "
@fragment---------------
#version 330 core

void main()
{             
    //gl_FragDepth = gl_FragCoord.z;
}
@vertex-----------------
#version 330 core
layout (location = 0) in vec3 aPos;

uniform mat4 lightSpaceMatrix;
uniform mat4 model;

void main()
{
    gl_Position = lightSpaceMatrix * model * vec4(aPos, 1.0);
}
@-----------------------
"

#shdebug "
@fragment---------------
#version 330 core
out vec4 FragColor;

in vec2 TexCoords;

uniform sampler2D depthMap;
uniform float near_plane;
uniform float far_plane;

// required when using a perspective projection matrix
float LinearizeDepth(float depth)
{
    float z = depth * 2.0 - 1.0; // Back to NDC 
    return (2.0 * near_plane * far_plane) / (far_plane + near_plane - z * (far_plane - near_plane));	
}

void main()
{             
    float depthValue = texture(depthMap, TexCoords).r;
    // FragColor = vec4(vec3(LinearizeDepth(depthValue) / far_plane), 1.0); // perspective
    FragColor = vec4(vec3(depthValue), 1.0); // orthographic
}
@vertex-----------------
#version 330 core
layout (location = 0) in vec3 aPos;
layout (location = 1) in vec2 aTexCoords;

out vec2 TexCoords;

void main()
{
    TexCoords = aTexCoords;
    gl_Position = vec4(aPos, 1.0);
}
@-----------------------
"

:initshaders
	'shshadow
	loadShaderv 'shader !
	'shdepth
	loadShaderv 'simpleDepthShader !
	'shdebug
	loadShaderv 'debugDepthQuad !

	shader glUseProgram	
	0 shader "diffuseTexture" shader!i
	1 shader "shadowMap" shader!i

	debugDepthQuad glUseProgram	
	0 debugDepthQuad "depthMap" shader!i
	'near_plane debugDepthQuad "near_plane" shader!f1
	'far_plane debugDepthQuad "far_plane" shader!f1
	
	"media/img/wood.jpg" glImgTex 'woodTexture !
	"media/img/marble.jpg" glImgTex 'marbleTexture !
	;
	

|--------------	 configure depth map FBO
#depthMapFBO
#depthMap
|const unsigned int SHADOW_WIDTH = 1024, SHADOW_HEIGHT = 1024;


:initDepthMap
    1 'depthMapFBO glGenFramebuffers
    1 'depthMap glGenTextures
    GL_TEXTURE_2D depthMap glBindTexture
    GL_TEXTURE_2D 0 GL_DEPTH_COMPONENT 1024 dup 0 GL_DEPTH_COMPONENT GL_FLOAT 0 glTexImage2D
    GL_TEXTURE_2D GL_TEXTURE_MIN_FILTER GL_NEAREST glTexParameteri
    GL_TEXTURE_2D GL_TEXTURE_MAG_FILTER GL_NEAREST glTexParameteri
    GL_TEXTURE_2D GL_TEXTURE_WRAP_S GL_CLAMP_TO_BORDER glTexParameteri
    GL_TEXTURE_2D GL_TEXTURE_WRAP_T GL_CLAMP_TO_BORDER glTexParameteri
	
    GL_TEXTURE_2D GL_TEXTURE_BORDER_COLOR 'borderColor glTexParameterfv
    
    GL_FRAMEBUFFER depthMapFBO glBindFramebuffer
    GL_FRAMEBUFFER GL_DEPTH_ATTACHMENT GL_TEXTURE_2D depthMap 0 glFramebufferTexture2D
    0 glDrawBuffer | none
    0 glReadBuffer | none
    GL_FRAMEBUFFER 0 glBindFramebuffer
	;
	

:eyecam
	'pEye orbit 'orbeye 'pTo 'pUp mlookat 
	'fview mcpyf 
	3 'fpEye 'orbeye mem2float | cnt to from --
	;

:initvec
	4 'borderColor memfloat
	2 'near_plane memfloat	
	
	matini
	0.1 1000.0 0.9 3.0 4.0 /. mperspective 
|	-2.0 2.0 -2.0 2.0 -2.0 2.0 mortho
	'fprojection mcpyf	| perspective matrix
	eyecam		| eyemat


	matini
	'lightPos 'pTo 'pUp mlookat
	mpush 
	10.0 -10.0 10.0 -10.0 17.5 -8.0 mortho 
	m*
	'lightSpaceMatrix mcpyf
	3 'flightPos 'lightPos mem2float | cnt to from --
	;

#mmodel	* 64

:model>shader | shader --
	'mmodel mcpyf 
	'mmodel over "model" shader!m4
	;

:renderScene | shader --
	GL_TEXTURE0 glActiveTexture
	GL_TEXTURE_2D marbleTexture glBindTexture

|	matini 
	0 0.0 -1.0 0.0 mrpos
	model>shader
	renderplane

	GL_TEXTURE0 glActiveTexture
	GL_TEXTURE_2D woodTexture 	glBindTexture

|	matini 
	msec $ffff and dup 16 << or
	0.0 1.5 0.0 mrpos
	model>shader
	rendercube

|	matini 
	$0 2.0 msec 7 << $1ffff and 1.0 mrpos
	0.8 dup dup mscale
	model>shader
	rendercube
	
|	matini 
	$3fff -1.0 0.0 2.0 mrpos
	msec 4 << $ffff and 0.5 + dup dup mscale
	model>shader
	rendercube
	
	drop
	;

:render
|	GL_BACK glCullFace
	shader glUseProgram
	
	'fprojection shader "projection" shader!m4

	'fview shader "view" shader!m4
	'fpEye shader "viewPos" shader!v3  

	'flightPos shader "lightPos" shader!v3
	'lightSpaceMatrix shader "lightSpaceMatrix" shader!m4

	GL_TEXTURE1 glActiveTexture
	GL_TEXTURE_2D depthMap glBindTexture
	
	shader renderScene
	;


:rendershadow
	|GL_FRONT glCullFace
	simpleDepthShader glUseProgram
	'lightSpaceMatrix simpleDepthShader "lightSpaceMatrix" shader!m4
	
	0 0 1024 dup glViewport
	GL_FRAMEBUFFER depthMapFBO glBindFramebuffer
	
	GL_DEPTH_BUFFER_BIT glClear

	simpleDepthShader renderScene
	GL_FRAMEBUFFER 0 glBindFramebuffer
	0 0 800 600 glViewport
	;
		
|-------- debug
:renderdebug
	debugDepthQuad glUseProgram
	GL_TEXTURE0 glActiveTexture
	GL_TEXTURE_2D depthMap glBindTexture
	renderQuad
	;
	
|------ vista

:movelook
	mvorbit eyecam ;

|--------------	
:main
	gui
	0 0 sw sh guiBox
	'dnorbit 'movelook onDnMove

	rendershadow
	$4100 glClear | color+depth
	render
|	renderdebug
	
	SDL_windows SDL_GL_SwapWindow
	SDLkey
	>esc< =? ( exit ) 	
	
	<up> =? ( 0.5 'pEye +! eyecam )
	<dn> =? ( -0.5 'pEye +! eyecam )
	<le> =? ( 0.5 'pEye 8 + +! eyecam )
	<ri> =? ( -0.5 'pEye 8 + +! eyecam )
	<a> =? ( 0.5 'pEye 16 + +! eyecam )
	<d> =? ( -0.5 'pEye 16 + +! eyecam )

	drop ;	
	
|----------- BOOT
:
	"11-shadows | Mouse: rotar | Flechas, A/D: camara | Esc: salir" 800 600 SDLinitGL

	
	GL_DEPTH_TEST glEnable 
	GL_CULL_FACE glEnable
	GL_LESS glDepthFunc 

	initvec

	initshaders
	
	initCube
	initPlane
|	initQuad
	initDepthMap

	.cr 
	glInfo		
	.cr 
	"<esc> - Exit" .println
	"<f1> - 1 obj moving" .println
	"<spc> - 1 obj fix" .println	
	.cr

	'main SDLshow
	SDL_Quit 
	;	