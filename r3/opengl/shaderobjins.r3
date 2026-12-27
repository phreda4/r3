| OpenGl full shader mtl
| PHREDA 2023

^r3/opengl/objcommon.r3

#IDins | mat inst
#IDprojection	|uniform mat4 u_projection;
#IDview			|uniform mat4 u_view;
#shaderidi

#shmat1ins "
@fragment---------------
#version 330 core
out vec4 FragColor;

struct Material {
    vec3 ambient;
    vec3 diffuse;
    vec3 specular;    
    sampler2D diffuseMap;
    sampler2D specularMap;    	
    float shininess;
}; 

struct Light {
    vec3 position;
    vec3 ambient;
    vec3 diffuse;
    vec3 specular;
};

in vec3 FragPos;  
in vec3 Normal;  
in vec2 TexCoords;
  
uniform vec3 viewPos;
uniform Material material;
uniform Light light;

void main()
{
    // ambient
    vec3 ambient = light.ambient * material.ambient* texture(material.diffuseMap, TexCoords).rgb;
//    vec3 ambient = light.ambient * material.ambient;
//    vec3 ambient = light.ambient * texture(material.diffuseMap, TexCoords).rgb;
	
    // diffuse 
    vec3 norm = normalize(Normal);
    vec3 lightDir = normalize(light.position - FragPos);
    float diff = max(dot(norm, lightDir), 0.0);
    vec3 diffuse = light.diffuse * diff * material.diffuse * texture(material.diffuseMap, TexCoords).rgb;
//    vec3 diffuse = light.diffuse * diff * material.diffuse ;	
//    vec3 diffuse = light.diffuse * diff * texture(material.diffuseMap, TexCoords).rgb;
    
    // specular
    vec3 viewDir = normalize(viewPos - FragPos);
    vec3 reflectDir = reflect(-lightDir, norm);  
    float spec = pow(max(dot(viewDir, reflectDir), 0.0), material.shininess);
    vec3 specular = light.specular * spec * material.specular * texture(material.specularMap, TexCoords).rgb;  
//    vec3 specular = light.specular * spec * material.specular ;  	
        
    vec3 result = ambient + diffuse + specular;
    FragColor = vec4(result, 1.0);
} 
@vertex-----------------
#version 330 core
layout (location = 0) in vec3 aPos;
layout (location = 1) in vec3 aNormal;
layout (location = 2) in vec2 aTexCoords;
layout (location = 3) in mat4 aInstanceMatrix;

out vec3 FragPos;
out vec3 Normal;
out vec2 TexCoords;

//uniform mat4 model;
uniform mat4 view;
uniform mat4 projection;

void main()
{
    FragPos = vec3(aInstanceMatrix * vec4(aPos, 1.0));
    Normal = mat3(transpose(inverse(aInstanceMatrix))) * aNormal;  
    TexCoords = aTexCoords;
    
    gl_Position = projection * view * vec4(FragPos, 1.0);
}
@-----------------------
"

::loadshaderi | --
	'shmat1ins
	loadShaderv | "fragment" "vertex" -- idprogram
	0? ( drop .input ; )
	objuniforms
	dup "aInstanceMatrix" glGetAttribLocation 'IDins ! |<<
	


	dup "projection" glGetUniformLocation 'IDprojection !
	dup "view" glGetUniformLocation 'IDview !
|	dup "model" glGetUniformLocation 'IDmodel !

	'shaderidi ! 
	;
	
::startshaderi	
	shaderidi glUseProgram	
	;	
|----------------------------------------------------------
::shadercami | adr --
	IDprojection 1 0 pick3 glUniformMatrix4fv 64 +
	IDview 1 0 pick3 glUniformMatrix4fv 64 +
|	IDmodel 1 0 pick3 glUniformMatrix4fv |64 +
	drop
	;
	
::shaderinstance | 'adr --
	;

|-------------------------------------
##instanceCount

::loadobjmi | file cnt -- mem
	'instanceCount !
	loadobjm 0? ( ; )
	dup >b
	here dup b> - b> 8 + d! | store the offset
	1 over glGenBuffers |(1, &modelmartrixbuffer);
	GL_ARRAY_BUFFER over d@ glBindBuffer | model_matrix_buffer
	4 + 
	GL_ARRAY_BUFFER 64 instanceCount * 0 GL_DYNAMIC_DRAW glBufferData 
	
	IDins 4 GL_FLOAT GL_FALSE 64 0 glVertexAttribPointer
	IDins glEnableVertexAttribArray
	IDins 1 glVertexAttribDivisor

	IDins 1 + 4 GL_FLOAT GL_FALSE 64 16 glVertexAttribPointer
	IDins 1 + glEnableVertexAttribArray
	IDins 1 + 1 glVertexAttribDivisor

	IDins 2 + 4 GL_FLOAT GL_FALSE 64 32 glVertexAttribPointer
	IDins 2 + glEnableVertexAttribArray
	IDins 2 + 1 glVertexAttribDivisor

	IDins 3 + 4 GL_FLOAT GL_FALSE 64 48 glVertexAttribPointer
	IDins 3 + glEnableVertexAttribArray
	IDins 3 + 1 glVertexAttribDivisor
	'here !
|	64 instanceCount * + 'here ! | no need mem here!!
	b>
	;

::matmemset | obj -- mem
	dup 8 + d@ + 
	GL_ARRAY_BUFFER swap d@ glBindBuffer
	GL_ARRAY_BUFFER GL_WRITE_ONLY glMapBuffer
	;
::matmemun
	GL_ARRAY_BUFFER glUnmapBuffer
	;
	
 
	
|	ncolor $ff and 8 << $02 or ,q			| tipo 2 - indices
|	0 ,			| filenames +8
|	0 ,			| VA		+12
|	0 , 		| vertex>	+16
|	0 , 		| normal>	+20
|	0 , 		| uv>		+24
|	0 ,			| index> 	+28
|	auxvert> auxvert - ,		| cntvert +32
|	indexa> indexa - ,			| cntindex +36



::drawobjmi | adr --
	0? ( drop ; ) instanceCount objdraw ;
