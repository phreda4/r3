| Parse iqm file format and show in opengl
| PHREDA 2023

|MEM 64

^r3/lib/console.r3
^r3/lib/str.r3

^r3/lib/sdl2gl.r3
^r3/opengl/glfgui.r3
^r3/lib/glutil.r3

#EX_IQM_MAGIC "INTERQUAKEMODEL"
#EX_IQM_VERSION 2

#filename * 1024
#filepath * 1024
#iqm.
#iqm.str

:]iqm.str 0? ( "" nip ; ) iqm.str + ;

|.................
#iqm.mesh #iqm.mesho 
#iqm.verta #iqm.vert #iqm.vertao 
#iqm.tri #iqm.trio #iqm.tria
#iqm.join #iqm.joino	
#iqm.pose #iqm.poseo
#iqm.anim #iqm.animo
#iqm.nroframes #iqm.fracha #iqm.frameo #iqm.bouo

#framenow

#IQM_POSITION
#IQM_TEXCOORD     
#IQM_NORMAL       
#IQM_TANGENT      
#IQM_BLENDINDEXES 
#IQM_BLENDWEIGHTS 
#IQM_COLOR     
#IQM_CUS	| $10 -> $7

#nil 0 0		
  
:]offvpos IQM_POSITION 0? ( 2drop 'nil ; ) swap 3 2 << * + ;
:]offvtex IQM_TEXCOORD 0? ( 2drop 'nil ; ) swap 2 2 << * + ;
:]offvnor IQM_NORMAL 0? ( 2drop 'nil ; ) swap 3 2 << * + ;
:]offvtan IQM_TANGENT 0? ( 2drop 'nil ; ) swap 4 2 << * + ;
:]offvbin IQM_BLENDINDEXES 0? ( 2drop 'nil ; ) swap 2 << + ;
:]offvbwe IQM_BLENDWEIGHTS 0? ( 2drop 'nil ; ) swap 2 << + ;
:]offvcol IQM_COLOR 0? ( 2drop 'nil ; ) swap 2 << + ;
	
:vertexoff |
	'IQM_POSITION 0 8 fill
	iqm.vertao 
	iqm.verta ( 1? 1- swap
		d@+ $10 and? ( $7 nip ) $7 and
		over 12 + d@ 1? ( iqm. + )
		swap 3 << 'IQM_POSITION + !
		16 + swap ) 2drop ;	

	
|------------------------------
#shaderd
#shaderfb
#shaderba

| http://rodolphe-vaillant.fr/entry/77/skeletal-animation-forward-kinematic
#shforward "
@fragment-----------------------
#version 330 core

out vec4 color;

in vec3 frag;
in vec3 normal;
in vec2 uv;
in mat3 TBN;

uniform sampler2D u_texture;
uniform sampler2D u_spec;
uniform sampler2D u_norm;

uniform mat4 u_projection;
uniform mat4 u_view;
uniform mat4 u_inverse_view;

uniform bool u_ambient_pass;

uniform samplerCube u_reflection;

/* spot lights */
const int MAX_SL = 32;
struct spot_light {
  vec3 position;
  vec3 direction;
  vec3 color;
  float inner;
  float outer;
  bool is_shadow;
  float far;
};
// for dynamic spotlights
uniform spot_light u_spot_light;
uniform sampler2D  u_spot_depth;
// for static spotlights
uniform spot_light u_spot_lights[MAX_SL];
uniform int        u_spot_count;
uniform bool       u_spot_active;
/* ------------ */

/* dir light */
struct dir_light {
  vec3 position;
  vec3 target;
  vec3 color;
  float far;
};
uniform dir_light u_dir_light;
uniform sampler2D u_dir_depth;
uniform mat4      u_dir_transform;
uniform bool      u_dir_active;
/* ------------ */

/* point light */
const int MAX_PL = 64;
struct point_light {
  vec3 position;
  vec3 color;
  bool is_shadow;
  float far;
};
// for dynamic lights
uniform point_light u_point_light;
uniform samplerCube u_point_depth;
// for static ones done in a single render pass
uniform point_light u_point_lights[MAX_PL];
uniform int         u_point_count;
uniform bool        u_point_active;
/* ------------ */

vec3 pcf_offset[20] = vec3[]
(
  vec3( 1,  1,  1), vec3( 1, -1,  1), vec3(-1, -1,  1), vec3(-1,  1,  1), 
  vec3( 1,  1, -1), vec3( 1, -1, -1), vec3(-1, -1, -1), vec3(-1,  1, -1),
  vec3( 1,  1,  0), vec3( 1, -1,  0), vec3(-1, -1,  0), vec3(-1,  1,  0),
  vec3( 1,  0,  1), vec3(-1,  0,  1), vec3( 1,  0, -1), vec3(-1,  0, -1),
  vec3( 0,  1,  1), vec3( 0, -1,  1), vec3( 0, -1, -1), vec3( 0,  1, -1)
);

vec3 calc_point_light(point_light light)
{
  point_light l = light;
  l.position = vec3(u_view * vec4(l.position, 1.0));

  vec3 fragpos = frag;
  vec3 normals = texture(u_norm, uv).rgb;
  normals = normalize(normals * 2.0 - 1.0);
  normals = normalize(TBN * normals);
  
  vec3 diff    = texture(u_texture, uv).rgb;
  vec3 spec   = texture(u_spec, uv).rgb;

  vec3 view_dir  = normalize(-fragpos);
  vec3 light_dir = l.position - fragpos;
  float dist = length(light_dir);
  light_dir = normalize(light_dir);
  
  // diffuse
  vec3 diffuse   = max(dot(light_dir, normals), 0.0) * diff * l.color;

  // specular
  vec3 halfwayd  = normalize(light_dir + view_dir);
  float specs    = pow(max(dot(normals, halfwayd), 0.0), 64.0f);
  vec3 specular = l.color * specs * spec;

  // attenuation
  float attenuation = 1.0f / (1.0f + 0.14f * dist + 0.07f * (dist * dist));
  diffuse  *= attenuation;
  specular *= attenuation;

  // shadows
  float costheta = clamp(dot(normals, light_dir), 0.0, 1.0);
  float bias     = 0.2*tan(acos(costheta));
  bias           = clamp(bias, 0.1, 0.2);
  float shadow = 0.0f;
  if (l.is_shadow) {
    vec3 frag_to_light  = mat3(inverse(u_view)) * (fragpos - l.position);
    float current_depth = length(frag_to_light);
    float view_dist     = length(-fragpos);

    // PCF smoothing
    float radius = (1.0 + (view_dist / l.far)) / l.far;
    float offset = 0.1;
    int   samples = 20;
    float closest_depth = 0.0f;
    for (int i=0; i<samples; ++i) {
      closest_depth  = texture(u_point_depth, frag_to_light + pcf_offset[i] * radius).r;
      closest_depth *= l.far;
      if (current_depth - bias > closest_depth)
        shadow += 1.0;
    }
    shadow /= float(samples);
  }

  return vec3((1.0 - shadow) * (diffuse + specular));
}

void main()
{
  vec3 diffuse = vec3(0.0f);


//  if (u_ambient_pass) {
    diffuse += texture(u_texture, uv).rgb * 0.5;
//  } else {
    // shadow casters
//    if (u_point_count <= 0)
//      diffuse += calc_point_light(u_point_light);
//  }

  // non shadow casters
  if (u_point_count > 0)
    for (int i=0; i<u_point_count; i++)
      diffuse += calc_point_light(u_point_lights[i]);

  color = vec4(diffuse, 1.0);
}
@vertex--------------------------
#version 330 core

layout (location = 0) in vec3 in_position;
layout (location = 1) in vec2 in_uv;
layout (location = 2) in vec3 in_normals;
layout (location = 3) in vec4 in_tangents;
layout (location = 4) in vec4 in_color;
layout (location = 5) in vec4 in_boneindex;
layout (location = 6) in vec4 in_boneweights;
//layout (location = 7) in mat4 in_instancematrix;

out vec3 frag;
out vec3 normal;
out vec2 uv;
out mat3 TBN;

uniform mat4 u_view;
uniform mat4 u_projection;
uniform mat4 u_model;
uniform mat4 u_bone_matrix[200];
uniform bool u_has_skeleton;

void main()
{
  mat4 transform = u_model;
  if (u_has_skeleton == true) {
    vec4 boneindex = in_boneindex*255.0;
    vec4 boneweights = in_boneweights*255.0;
    mat4 skeleton = u_bone_matrix[int(boneindex.x)] * boneweights.x +
                    u_bone_matrix[int(boneindex.y)] * boneweights.y +
                    u_bone_matrix[int(boneindex.z)] * boneweights.z +
                    u_bone_matrix[int(boneindex.w)] * boneweights.w;

    transform = transform * skeleton;
  }

  vec4 v = u_projection * u_view * transform * vec4(in_position, 1.0);

  gl_Position    = v;
  normal         = mat3(transpose(inverse(u_view * transform))) * in_normals;
  frag           = vec3(u_view * u_model * vec4(in_position, 1.0f));
  uv             = in_uv;

  // calculate tbn matrix for normal mapping
  vec3 T = normalize(vec3(u_view * transform * vec4(in_tangents.xyz, 0.0)));
  vec3 B = normalize(vec3(u_view * transform * in_tangents));
  vec3 N = normalize(vec3(u_view * transform * vec4(in_normals, 0.0)));
  TBN    = mat3(T, B, N);
}
@-------------------------------
"

#shfbo "
@fragment-----------------------
#version 330 core

in vec2 uv;

out vec4 color;

uniform sampler2D u_texture;

vec3 aces_tonemap(vec3 x) {
  float a = 2.51;
  float b = 0.03;
  float c = 2.43;
  float d = 0.59;
  float e = 0.14;
  return clamp((x*(a*x+b))/(x*(c*x+d)+e), 0.0, 1.0);
}

const vec3 u_white_point = vec3(0.75, 0.75, 0.75);

void main()
{
  vec3 tex_color = textureLod(u_texture, uv, 0.0).rgb;
  // if (length(tex_color) <= 0)
    // discard;
  tex_color = vec3(1.0) - exp(tex_color / u_white_point);
  color = vec4(aces_tonemap(tex_color), 1.0);
}
@vertex--------------------------
#version 330 core

layout (location = 0) in vec2 in_position;
layout (location = 1) in vec2 in_uv;

out vec2 uv;

void main() 
{
  gl_Position = vec4(in_position.x, in_position.y, 0.0f, 1.0f);
  uv = in_uv;
}
@-------------------------------
"

#shbasic "
@f---------------------
#version 330 core
out vec4 FragColor;

in VS_OUT {
    vec3 FragPos;
    vec3 Normal;
    vec2 TexCoords;
    vec4 FragPosLightSpace;
} fs_in;

uniform sampler2D diffuseTexture;


void main()
{           
    vec3 color = texture(diffuseTexture, fs_in.TexCoords).rgb;
    vec3 normal = normalize(fs_in.Normal);
    vec3 lightColor = vec3(1.0);
    // ambient
    vec3 ambient = 0.5 * lightColor;
    // calculate shadow
                  
    vec3 lighting = ambient  * color;    
    
    FragColor = vec4(lighting, 1.0);
}
@v---------------------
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

void main()
{
    vs_out.FragPos = vec3(model * vec4(aPos, 1.0));
    vs_out.Normal = transpose(inverse(mat3(model))) * aNormal;
    vs_out.TexCoords = aTexCoords;
    vs_out.FragPosLightSpace = vec4(vs_out.FragPos, 1.0);
    gl_Position = projection * view * model * vec4(aPos, 1.0);
}
@
@-----------------------
"

:initshaders
	'shforward loadShaderv 'shaderd !
	'shfbo loadShaderv 'shaderfb !
	
	'shbasic loadShaderv 'shaderba !
	;
	
 
#fprojection * 64
#fview * 64
#fmodel * 64
	
#pEye 0.0 0.0 10.0
#pTo 0 0.0 0.0
#pUp 0 1.0 0.0

:eyecam
	'pEye 'pTo 'pUp mlookat 'fview mcpyf ;

#tex_dif
#tex_nor
#tex_spe

:initvec
	matini
	0.1 1000.0 0.9 3.0 4.0 /. mperspective 'fprojection mcpyf	| perspective matrix
	eyecam		| eyemat
	'fmodel midf
	$ffffffff glColorTex 'tex_dif ! | ALPHA B G R 
	$ffff7f7f glColorTex 'tex_nor !
	$000000ff glColorTex 'tex_spe !
	;

|------------------------------

#VAO
#VBO
#VIO

#listmesh
#parenbones
#listbones
#listanim

#listframes

|------------------------
:loadt | default string pre -- fl
	'filepath "%s/%s%s" sprint 
	dup filexist 0? ( 2drop ; ) drop
	nip glImgTex ;
		
:]parent | nro -- parent
	parenbones + c@ ;

#trans 0 0 0
#rotat 0 0 0 0
#scale 0 0 0 

:resettt
	'trans >a
	0 a!+ 0 a!+ 0 a!+
	0 a!+ 0 a!+ 0 a!+ 0 a!+
	1.0 a!+ 1.0 a!+ 1.0 a!+ ;
	
:matparent
	over ]parent -? ( drop ; )  
	7 << listbones + mmi* 
	;
	
:makebones
	here 'parenbones !
	iqm.joino
	iqm.join 
	( 1? 1- swap
		d@+ drop 
		|d@+ ]iqm.str "%s " .println | name
		d@+ ,c |dup $ff and "%h " .print | parent
		40 + swap ) 2drop
		
	here 'listbones !
	iqm.joino
	0 ( iqm.join <? swap
		d@+ drop 
		|d@+ ]iqm.str "%s " .println | name
		d@+ drop |dup $ff and "%h " .print | parent
		'trans >a
		10 ( 1? 1- swap
			d@+ fp2f a!+ 
			swap ) drop 
		matini
		|'rotat matqua
		'trans @+ swap @+ swap @ mtran		
|		'scale @+ swap @+ swap @ mscale
		|matinv
		matparent
		here mcpy
		128 'here +!
		swap 1 + ) 2drop ;


|typedef struct {
|  int parent;
|  uint channelmask;
|  float channeloffset[10];
|  float channelscale[10];

#offfra>

:offval | -- val
	offfra> d@+ swap 'offfra> ! fp2f ;

:]iqm.pose | nro - ooff
	88 * iqm.poseo + ;

:getpose | frame pose -- frame pose
	resettt
	dup ]iqm.pose
	'trans >a
|	dup d@ , parent
|	dup d@ $ff and "%h " .print 
	dup 8 + >b | off/+40->scale
	dup 4 + d@ | mask
	$01 ( $400 <?  | mask cnt 
		db@ fp2f swap | mask off cnt
		pick2 and? ( swap offval b> 40 + d@ fp2f *. + swap  )
		swap a!+ 4 b+
		1 << ) 3drop ;

#animamats
#posenow

:matparent
	dup ]parent -? ( drop ; ) 
	7 << posenow + mmi* ;
	
:makeposes
	iqm.frameo 'offfra> !
	here 'animamats !
	0 ( iqm.nroframes <? 
		here 'posenow !
		0 ( iqm.pose <? 
			getpose
			matini
			|'rotat  matqua 
			'trans @+ swap @+ swap @ mtran
			'scale @+ swap @+ swap @ mscale
			matparent		
			here mcpy
			128 'here +!
			1+ ) drop
		1+ ) drop ;
		
:makeanims
	here 'listanim !
	iqm.animo
	iqm.anim dup ,
	( 1? 1 - swap
		d@+ drop |]iqm.str "%s " .print | name
		d@+ , |"%d-" .print | inicio
		d@+ , |"%d " .print | cant
		d@+ fp2f , |"fps:%f " .print
		d@+ , |"%h" .println flag
		swap ) 2drop ;
				

|----------
#bonesmat>
#bonestr
#bonestr>

:matbonesid | fill animation with id
	here 'bonesmat> !
	iqm.pose ( 1? 1 -
		bonesmat> midf
|		bonesmat> mcpyf
		64 'bonesmat> +!	
		) drop ;
		
:matbonesbase | fill animation 
	here 'bonesmat> !
	listbones iqm.pose ( 1? 1 - swap
		dup matinim
		bonesmat> mcpyf
		64 'bonesmat> +!
		128 + swap ) 2drop ;


:parentmat | nro 'pose -- nro 'pose
	over ]parent 0? ( drop ; )
	7 << bonestr + mmi* | * parent
	;

:calcbones | frame  --
	here dup 'bonesmat> !	| skeleton mat now
	iqm.pose 6 << + 
	dup 'bonestr ! 'bonestr> ! | transform now
	iqm.pose 7 << * animamats +	| frame 
	0 ( iqm.pose <? swap | nro pose[i]
		dup matinim | init matrix in pose
|		parentmat 	| * parent if 
|		bonestr> mcpy 128 'bonestr> +! | copy transform
|		over 7 << listbones + mm* | mul
		
		bonesmat> mcpyf 64 'bonesmat> +! | copy result
		128 + swap 1+ ) 2drop 
	;
	
|void ex_model_update_matrices(ex_model_t *m)
|{
|  for (int i=0; i<m->bones_len; i++) {
|    ex_calc_bone_matrix(mat, pose[i].translate, pose[i].rotate, pose[i].scale);
|    if (b.parent >= 0) {
|      mat4x4_mul(transform[i], mat, transform[b.parent]);
|      mat4x4_mul(result, m->inverse_base[i], transform[i]);
|    } else {
|      mat4x4_dup(transform[i], mat);
|      mat4x4_mul(result, m->inverse_base[i], mat);
|    }

|    mat4x4_dup(m->bones[i].transform, transform[i]);
|    mat4x4_dup(m->skeleton[i], result);
|  }
|}	
|.................
:iqmload | "" -- obj
	dup 'filename strcpy
	dup 'filepath strpath
	here dup rot load 0 swap c!+ 'here !
	'iqm. !
	
	iqm. @ 'EX_IQM_MAGIC @ <>? ( drop ; ) drop
	
|	'filename "load: %s" .println
	
	iqm. 28 +
	d@+ drop d@+ iqm. + 'iqm.str ! 
	d@+ 'iqm.mesh ! d@+ iqm. + 'iqm.mesho ! 
	d@+ 'iqm.verta ! d@+ 'iqm.vert ! d@+ iqm. + 'iqm.vertao !
	d@+ 'iqm.tri ! d@+ iqm. + 'iqm.trio ! d@+ iqm. + 'iqm.tria !
	d@+ 'iqm.join ! d@+ iqm. + 'iqm.joino !
	d@+ 'iqm.pose ! d@+ iqm. + 'iqm.poseo !
	d@+ 'iqm.anim ! d@+ iqm. + 'iqm.animo !
	d@+ 'iqm.nroframes ! d@+ 'iqm.fracha ! d@+  iqm. + 'iqm.frameo ! d@+ iqm. + 'iqm.bouo !
|	d@+ "comm %d " .print d@+ "off:%h " .println | comments
|	d@+ "ext %d " .print d@+ "off:%h " .println	 | extend
	drop

	vertexoff

	|......................
	| generate geometry (without index)
	here >a
	0 ( iqm.vert <?
		dup ]offvpos d@+ da!+ d@+ da!+ d@ da!+
		dup ]offvtex d@+ da!+ d@ da!+
		dup ]offvnor d@+ da!+ d@+ da!+ d@ da!+
		dup ]offvtan d@+ da!+ d@+ da!+ d@+ da!+ d@ da!+
		dup ]offvcol d@ da!+
		dup ]offvbin d@ da!+
		dup ]offvbwe d@ da!+
		1+ ) drop 
	|......................
    1 'VAO glGenVertexArrays
    1 'VBO glGenBuffers
	1 'VIO glGenBuffers

    VAO glBindVertexArray
    GL_ARRAY_BUFFER VBO glBindBuffer
    GL_ARRAY_BUFFER iqm.vert 15 * 2 << here GL_STATIC_DRAW glBufferData
	
    0 glEnableVertexAttribArray |POS
    0 3 GL_FLOAT GL_FALSE 15 2 << 0 glVertexAttribPointer
    1 glEnableVertexAttribArray | UV
    1 2 GL_FLOAT GL_FALSE 15 2 << 3 2 << glVertexAttribPointer
    2 glEnableVertexAttribArray | NOR
    2 3 GL_FLOAT GL_FALSE 15 2 << 5 2 << glVertexAttribPointer
	3 glEnableVertexAttribArray | TAN
    3 4 GL_FLOAT GL_FALSE 15 2 << 8 2 << glVertexAttribPointer
    4 glEnableVertexAttribArray | COL
    4 4 GL_UNSIGNED_BYTE GL_TRUE 15 2 << 12 2 << glVertexAttribPointer
    5 glEnableVertexAttribArray | B IND
    5 4 GL_UNSIGNED_BYTE GL_TRUE 15 2 << 13 2 << glVertexAttribPointer
    6 glEnableVertexAttribArray | B WEI
    6 4 GL_UNSIGNED_BYTE GL_TRUE 15 2 << 14 2 << glVertexAttribPointer

	|..... rotate triangles 0.1.2 -> 2.1.0
	iqm.trio >a
	iqm.tri ( 1? 1-
		da@ 8 a+ da@ -8 a+ | 0..2
		da!+ 4 a+ da!+
		) drop 
		
	GL_ELEMENT_ARRAY_BUFFER VIO glBindBuffer
	GL_ELEMENT_ARRAY_BUFFER iqm.tri 3 * 2 << iqm.trio GL_STATIC_DRAW glBufferData	
	
    0 glBindVertexArray	

	here 'listmesh !
	|... load texture and meshes
	iqm.mesho
	iqm.mesh dup , 
	( 1? 1- swap
		d@+ drop 			|]iqm.str .print | name
		d@+ ]iqm.str 		|" %s" .print | material
		tex_dif over "" loadt ,
		tex_spe over "spec_" loadt ,
		tex_nor swap "norm_" loadt ,
		d@+ drop d@+ drop | vertex ini-end
		d@+ 3 * 2 << swap | tri-ini (bytes)
		d@+ 3 *  | tri-cnt (vertex)
		, swap ,
		swap ) 2drop 
	|............... bones
	| cnt
	| parent | mat4x4 inv
	makebones
	|............... anims
	| cnt
	| ini cnt fps flag
	makeanims
	|............... poses
	| frames * poses
	| frame, (40 bytes)/pose
	makeposes
	;

|------------------------------
|  /* -- SCREEN QUAD -- */
#vertices [
    -1.0  1.0 0.0 1.0
    -1.0 -1.0 0.0 0.0
     1.0 -1.0 1.0 0.0
    -1.0  1.0 0.0 1.0
     1.0 -1.0 1.0 0.0
     1.0  1.0 1.0 1.0 
	]
#border [ 1.0 1.0 1.0 1.0 ]

#vaosq
#vbosq

#display.width 800
#display.height 600

#framebuffer.fbo
#framebuffer.rbo
#framebuffer.cbo
#framebuffer.vao 
#framebuffer.vbo
#framebuffer.width
#framebuffer.height
 
:render_resize | 
	GL_FRAMEBUFFER framebuffer.fbo glBindFramebuffer

	display.width 'framebuffer.width !
	display.height 'framebuffer.height !

	GL_TEXTURE_2D framebuffer.cbo glBindTexture
	GL_TEXTURE_2D 0 GL_RGB10_A2 framebuffer.width framebuffer.height 0 GL_RGBA GL_UNSIGNED_BYTE 0 glTexImage2D

	GL_TEXTURE_2D GL_TEXTURE_MIN_FILTER GL_NEAREST glTexParameteri
	GL_TEXTURE_2D GL_TEXTURE_MAG_FILTER GL_NEAREST glTexParameteri
	GL_TEXTURE_2D GL_TEXTURE_WRAP_R GL_CLAMP_TO_BORDER glTexParameteri
	GL_TEXTURE_2D GL_TEXTURE_WRAP_S GL_CLAMP_TO_BORDER glTexParameteri
	GL_TEXTURE_2D GL_TEXTURE_WRAP_T GL_CLAMP_TO_BORDER glTexParameteri
  
	GL_TEXTURE_CUBE_MAP GL_TEXTURE_BORDER_COLOR 'border glTexParameterfv
	GL_TEXTURE_2D 0 glBindTexture
	GL_FRAMEBUFFER GL_COLOR_ATTACHMENT0 GL_TEXTURE_2D framebuffer.cbo 0 glFramebufferTexture2D

	GL_RENDERBUFFER framebuffer.rbo glBindRenderbuffer
	GL_RENDERBUFFER GL_DEPTH24_STENCIL8 framebuffer.width framebuffer.height glRenderbufferStorage
	GL_RENDERBUFFER 0 glBindRenderbuffer
	GL_FRAMEBUFFER GL_DEPTH_STENCIL_ATTACHMENT GL_RENDERBUFFER framebuffer.rbo glFramebufferRenderbuffer

|  // test framebuffer
|  if (glCheckFramebufferStatus(GL_FRAMEBUFFER) != GL_FRAMEBUFFER_COMPLETE)
|    printf("Error! Framebuffer is not complete\n");

	GL_FRAMEBUFFER 0 glBindFramebuffer
	;
	
:iniscrquad
	'vertices >a 24 ( 1? 1 - da@ f2fp da!+ ) drop
	'border >a 4 ( 1? 1 - da@ f2fp da!+ ) drop
	
	1 'vaosq glGenVertexArrays
	1 'vbosq glGenBuffers
	vaosq glBindVertexArray

	GL_ARRAY_BUFFER vbosq glBindBuffer
	GL_ARRAY_BUFFER 24 2 << 'vertices GL_STATIC_DRAW glBufferData

	0 2 GL_FLOAT GL_FALSE 4 2 << 0 glVertexAttribPointer
	0 glEnableVertexAttribArray

	1 2 GL_FLOAT GL_FALSE 4 2 << 2 2 << glVertexAttribPointer
	1 glEnableVertexAttribArray
	0 glBindVertexArray
	
	1 'framebuffer.fbo glGenFramebuffers
	1 'framebuffer.rbo glGenRenderbuffers
	1 'framebuffer.cbo glGenTextures
	vaosq 'framebuffer.vao !
	vbosq 'framebuffer.vbo !
 
	display.width display.height render_resize
  
	;
	

	
|------------------------------
#rx #ry #rz
#mx #my #mz
#anima

:animation
	matbonesid 

|	matbonesbase

|	framenow calcbones 
|	framenow 1 + iqm.nroframes >=? ( 0 nip ) 'framenow !	
	;

:renderobj | obj --
	shaderd glUseProgram
	
	'fprojection shaderd "u_projection" shader!m4
	'fview shaderd "u_view" shader!m4
	
	rx $ffff and 32 << 
	ry $ffff and 16 << or 
	rz $ffff and or 
	mx my mz mrpos
	'fmodel mcpyf	
	
	'fmodel shaderd "u_model" shader!m4
	0 shaderd "u_point_count" shader!i
	0 shaderd "u_ambient_pass" shader!i
	4 shaderd "u_texture" shader!i
	5 shaderd "u_spec" shader!i
	6 shaderd "u_norm" shader!i
	|................
	1 shaderd "u_has_skeleton" shader!i
	shaderd "u_bone_matrix" glGetUniformLocation 
	animation	
	iqm.join 0 here glUniformMatrix4fv
	
	|................
    VAO glBindVertexArray
	GL_ELEMENT_ARRAY_BUFFER VIO glBindBuffer
	listmesh >a
	da@+ ( 1? 1- 
		GL_TEXTURE0 4 + glActiveTexture GL_TEXTURE_2D da@+ glBindTexture
		GL_TEXTURE0 5 + glActiveTexture GL_TEXTURE_2D da@+ glBindTexture
		GL_TEXTURE0 6 + glActiveTexture GL_TEXTURE_2D da@+ glBindTexture
		GL_TRIANGLES da@+ GL_UNSIGNED_INT da@+ glDrawElements	
		) drop 
    0 glBindVertexArray
	;
	
|------------------------------
:cuber
	shaderba glUseProgram
	'fprojection shaderba "projection" shader!m4
	'fview shaderba "view" shader!m4
	
|	matini
|	'fmodel mcpyf	
|	'fmodel midf
	rx neg $ffff and 32 << 
	ry neg $ffff and 16 << or 
	rz neg $ffff and or 
	mx my mz mrpos
|	msec 3 << $1ffff and 0.2 + dup dup mscale
	'fmodel mcpyf	

	'fmodel shaderba "model" shader!m4
	rendercube
	;

:bonescube
	shaderba glUseProgram
	'fprojection shaderba "projection" shader!m4
	'fview shaderba "view" shader!m4

	GL_TEXTURE0 glActiveTexture 
	GL_TEXTURE_2D tex_nor glBindTexture
	
	listbones iqm.pose ( 1? 1 - swap
		dup matinim
		mpush
		rx neg $ffff and 32 << 
		ry neg $ffff and 16 << or 
		rz neg $ffff and or 
		mx my mz mrpos
		m*

		'fmodel mcpyf	

		'fmodel shaderba "model" shader!m4
		rendercube
		
		128 + swap ) 2drop ;

:bonescubeani
	shaderba glUseProgram
	'fprojection shaderba "projection" shader!m4
	'fview shaderba "view" shader!m4

	GL_TEXTURE0 glActiveTexture 
	GL_TEXTURE_2D tex_nor glBindTexture
	
	listbones iqm.pose ( 1? 1 - swap
		dup matinim
|		mpush
|		rx neg $ffff and 32 << 
|		ry neg $ffff and 16 << or 
|		rz neg $ffff and or 
|		mx my mz mrpos
|		m*

		'fmodel mcpyf	

		'fmodel shaderba "model" shader!m4
		rendercube
		
		128 + swap ) 2drop ;
	
|------------------------------
	
:control
	glgui
	$ffffff glcolor
	0 0 glat
	'filename "Model: %s" sprint gltext glcr
	iqm.nroframes framenow "%d %d" sprint gltext
	
	sw 70 - 10 60 20 glwin
	'exit "Exit" gltbtn gldn
	10 32 180 20 glwin
	-1.0 1.0 'rx glSliderf gldn	
	-1.0 1.0 'ry glSliderf gldn	
	-1.0 1.0 'rz glSliderf gldn	
	-10.0 10.0 'mx glSliderf gldn	
	-10.0 10.0 'my glSliderf gldn	
	-500.0 500.0 'mz glSliderf gldn	
	'anima "Model|Bones|Animation" glCombo
	;

:main
	$4100 glClear | color+depth

	GL_DEPTH_TEST glEnable 
	GL_CULL_FACE glEnable
	GL_LESS glDepthFunc 	
	anima
	0? ( renderobj ) 
	1 =? ( bonescube )
	2 =? ( cuber ) 
	drop
	
	control
	
	SDL_windows SDL_GL_SwapWindow
	SDLkey
	>esc< =? ( exit )
	drop ;

	
#fwintext * 64
#fontshader
#scrshader
#fontTexture

|------------------------------
|----------- BOOT
|------------------------------
:
	|.................
	"16-iqmloader | Esc: salir" 800 600 SDLinitGL
	"media/dae/iqm/mrfixit.iqm" iqmload	
|	"media/dae/iqm/Sparrow.iqm" iqmload	
	|"media/dae/cube.iqm" iqmload	
	4
	glimmgui
	dup "%d" .println
	initvec
	dup "%d" .println
	initshaders
	dup "%d" .println
	iniscrquad
	initcube
	'main SDLshow 
	SDLquit	
	;	