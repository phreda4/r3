| shaders que usan varios programas (formato de loadShaderv)

##shheight "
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
    gl_Position = projection * view * model * vec4(aPos, 1.0);
}
@-----------------------
"

##shfont2 "
@fragment-----------------------
#version 330 core
in vec2 uv;
uniform sampler2D u_FontTexture;
uniform vec4 fgColor;
out vec4 FragColor;

void main()
{
	FragColor =  fgColor * texture(u_FontTexture, uv);
}
@vertex--------------------------
#version 330 core
layout (location = 0) in vec2 aPos;
layout (location = 1) in vec2 uvIn;
out vec2 uv;

uniform mat4 projection;

void main()
{
	gl_Position = projection * vec4(aPos.x, aPos.y, 0.0, 1.0);
	uv = uvIn;
}
@-------------------------------
"

##shbasscr "
@fragment
#version 330 core
uniform vec4 fgColor;
out vec4 FragColor;
void main()
{
FragColor = fgColor;
}
@vertex
#version 330 core
layout (location = 0) in vec2 aPos;

uniform mat4 projection;

void main()
{
	gl_Position = projection * vec4(aPos.x, aPos.y, 0.0, 1.0);
}
@
@-----------------------
"

##shmsdf "
@fragment-----------------------
#version 330

in vec2 uv;
out vec4 color;
uniform sampler2D u_FontTexture;
uniform vec4 fgColor;

float median(float r, float g, float b) {
    return max(min(r, g), min(max(r, g), b));
}

void main() {
	vec3 sample = texture( u_FontTexture, uv ).rgb;
	ivec2 sz = textureSize( u_FontTexture, 0 );
	float dx = dFdx( uv.x ) * sz.x;
	float dy = dFdy( uv.y ) * sz.y;
	float toPixels = 8.0 * inversesqrt( dx * dx + dy * dy );
	float sigDist = median( sample.r, sample.g, sample.b );
	float w = fwidth( sigDist );
	float opacity = smoothstep( 0.5 - w, 0.5 + w, sigDist );
	color = vec4(fgColor.rgb, opacity); //fgColor*opacity;
}
@vertex--------------------------
#version 330 core
layout (location = 0) in vec2 aPos;
layout (location = 1) in vec2 uvIn;
out vec2 uv;

uniform mat4 projection;

void main()
{
	gl_Position = projection * vec4(aPos.x, aPos.y, 0.0, 1.0);
	uv = uvIn;
}
@-------------------------------
"

