| OpenGl full shader mtl
| PHREDA 2023

^r3/opengl/objcommon.r3

#IDprojection	|uniform mat4 u_projection;
#IDview			|uniform mat4 u_view;
#IDmodel		|uniform mat4 u_world;
#shaderid

#shmat1 "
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

out vec3 FragPos;
out vec3 Normal;
out vec2 TexCoords;

uniform mat4 model;
uniform mat4 view;
uniform mat4 projection;

void main()
{
    FragPos = vec3(model * vec4(aPos, 1.0));
    Normal = mat3(transpose(inverse(model))) * aNormal;  
    TexCoords = aTexCoords;
    
    gl_Position = projection * view * vec4(FragPos, 1.0);
}
@-----------------------
"

::loadshaderobj | --
	'shmat1
	loadShaderv | "fragment" "vertex" -- idprogram
	0? ( drop .input ; )
	objuniforms



	dup "projection" glGetUniformLocation 'IDprojection !
	dup "view" glGetUniformLocation 'IDview !
	dup "model" glGetUniformLocation 'IDmodel !

	'shaderid ! 
	;
	
::startshader	
	shaderid glUseProgram	
	;

|----------------------------------------------------------
::shadercam | adr --
	IDprojection 1 0 pick3 glUniformMatrix4fv 64 +
	IDview 1 0 pick3 glUniformMatrix4fv 64 +
	IDmodel 1 0 pick3 glUniformMatrix4fv |64 +
	drop
	;

::drawobjm | adr --
	0? ( drop ; ) 1 objdraw ;
