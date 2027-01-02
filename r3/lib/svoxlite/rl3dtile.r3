| 3dtile 
| PHREDA 2026
^r3/lib/svoxlite/renderlib.r3

#rl_sh_planes 0

#pl_scaleX 1.0
#pl_scaleY 1.0
#pl_scaleZ 1.0

#rl_shader_planes "
@vertex-----------------
#version 330 core
layout(location=0) in int aPackedPos;
layout(location=1) in uint aUV;

layout(std140) uniform Matrices {
    mat4 view; mat4 proj; mat4 invView; mat4 invProj;
    mat4 ProjView; vec4 viewPos;
};
uniform vec2 uAtlasSize;

const float scaleX = 1.0;
const float scaleY = 1.0;
const float scaleZ = 1.0;

out vec3 vWorldPos;
out vec2 vUV;
flat out float vColorPk;

void main(){
    float x = float(aPackedPos << 2 >> 22 ) * scaleX;
    float y = float(aPackedPos << 12 >> 22 ) * scaleY;
    float z = float(aPackedPos << 22 >> 22 ) * scaleZ;
    vWorldPos   = vec3(x, y, z);
    uint u = aUV & 0xFFFu;
    uint v = (aUV >> 12u) & 0xFFFu;
	vColorPk=((aUV >> 24u) & 0xFFu)/255.0;
    vUV    = vec2(u, v) * uAtlasSize;
    gl_Position = ProjView * vec4(vWorldPos, 1.0); gl_Position.z = 2.0*gl_Position.z - gl_Position.w;
}
@fragment---------------
#version 330 core
in vec3 vWorldPos;
in vec2 vUV;
flat in float vColorPk;

uniform sampler2D uAtlas;
uniform vec2 uAtlasSize;

vec2 octEncode(vec3 n){   // normal unitaria -> octaedro [-1,1]^2 (RG16F)
    n /= (abs(n.x) + abs(n.y) + abs(n.z));
    vec2 e = n.xy;
    if (n.z < 0.0) e = (1.0 - abs(e.yx)) * vec2(n.x >= 0.0 ? 1.0 : -1.0, n.y >= 0.0 ? 1.0 : -1.0);
    return e;
}
layout(location=0) out vec2 gNormal;   // octaedrica
layout(location=1) out vec4 gAlbedo;

void main(){
	vec4 tex = texture(uAtlas, vUV);
	if(tex.a < 0.9) discard;
	vec3 dx = dFdx(vWorldPos);
	vec3 dy = dFdy(vWorldPos);
	gNormal = octEncode(normalize(cross(dx, dy)));
	gAlbedo = vec4(tex.rgb,vColorPk);
}
@-----------------------"

#pl_count 0

#pl_vao 
#pl_vbo 
#pl_ebo

##pl_atlas_tex  0		| export atlas
#pl_u_atlassize -1

::t3d_ini
	0 'pl_count ! 
	mark ;

::3dt3 | x y z -- v
	$3ff and swap
	$3ff and 10 << or swap
	$3ff and 20 << or ;

::t3d4v | uv p uv p uv p uv p --
	, , , , , , , , 1 'pl_count +! ;
 
::t3d4q | uvp uvp uvp uvp --
	,q ,q ,q ,q 1 'pl_count +! ;
	
::t3dv | (uv x y z) --
	3dt3 , , ;
::t3dq | (uv x y z) --
	t3dv 1 'pl_count +! ;
	
::t3d_end
	empty
	pl_vao glBindVertexArray
	GL_ARRAY_BUFFER pl_vbo glBindBuffer
	GL_ARRAY_BUFFER 0 pl_count 32 * here glBufferSubData
	here >a
	0 ( pl_count 6 * <? 
		dup da!+ dup 1 + da!+ dup 2 + da!+
		dup da!+ dup 2 + da!+ dup 3 + da!+
		4 + ) drop
	GL_ELEMENT_ARRAY_BUFFER pl_ebo glBindBuffer
	GL_ELEMENT_ARRAY_BUFFER 0 pl_count 24 * here glBufferSubData
	0 glBindVertexArray ;

::t3dstatic | cnt adr --
	mark
	here swap pick2 2 << move | 4qword p/panel
	dup 'pl_count !
	5 << 'here +!
	t3d_end ;

#pl_max 8192
#atlasimgsize 0

::ini3dtile | "filename" maxtiles --
	'pl_max !
	glLoadImg dup 'pl_atlas_tex !
	32 >> dup $ffff and swap 16 >> 
	1.0 swap / f2fp 1.0 rot / f2fp 'atlasimgsize d!+ d!

	'rl_shader_planes gl33load dup "uAtlas" 2 gl33samp 'rl_sh_planes !
	
	rl_sh_planes glUseProgram
	rl_sh_planes "uAtlasSize" glGetUniformLocation 'pl_u_atlassize !
	pl_u_atlassize 1 'atlasimgsize glUniform2fv 
	
	1 'pl_vao glGenVertexArrays
	1 'pl_vbo glGenBuffers
	1 'pl_ebo glGenBuffers

	pl_vao glBindVertexArray

	GL_ARRAY_BUFFER pl_vbo glBindBuffer
	GL_ARRAY_BUFFER PL_MAX 4 * 32 * 0 GL_DYNAMIC_DRAW glBufferData
	
	GL_ELEMENT_ARRAY_BUFFER pl_ebo glBindBuffer
	GL_ELEMENT_ARRAY_BUFFER PL_MAX 4 * 6 * 4 * 0 GL_DYNAMIC_DRAW glBufferData

| stride = 8 bytes
| attrib 0: aPackedPos  int  offset 0  → INTEGER attrib
	0 glEnableVertexAttribArray
	0 1 GL_INT 8 0 glVertexAttribIPointer
| attrib 1: aUV         uint  offset 4  → INTEGER attrib  
	1 glEnableVertexAttribArray
	1 1 GL_UNSIGNED_INT 8 4 glVertexAttribIPointer
	0 glBindVertexArray
	;

::end3dtile
	rl_sh_planes glDeleteProgram

	1 'pl_vao glDeleteVertexArrays
	1 'pl_vbo glDeleteBuffers
	1 'pl_ebo glDeleteBuffers

	pl_atlas_tex 1? ( 1 'pl_atlas_tex glDeleteTextures ) drop
	;

#pini #pcnt
::upd3dtiles | mem end ini --
	dup 'pini ! - 'pcnt ! >r
	pl_vao glBindVertexArray
	GL_ARRAY_BUFFER pl_vbo glBindBuffer
	GL_ARRAY_BUFFER pini 32 * pcnt 32 * r> glBufferSubData
	here >a
	0 ( pcnt 4 * <? 
		dup pini 4 * +
		dup da!+ dup 1 + da!+ dup 2 + da!+
		dup da!+ dup 2 + da!+ 3 + da!+
		4 + ) drop
	GL_ELEMENT_ARRAY_BUFFER pl_ebo glBindBuffer
	GL_ELEMENT_ARRAY_BUFFER pini 24 * pcnt 24 * here glBufferSubData
	0 glBindVertexArray 
	pini pcnt + pl_count max 'pl_count !
	;
	
::draw3dtiles
	GL_CULL_FACE glDisable
	rl_sh_planes glUseProgram
	GL_TEXTURE2 glActiveTexture
	GL_TEXTURE_2D pl_atlas_tex $ffffffff and glBindTexture
	pl_vao glBindVertexArray
	GL_TRIANGLES pl_count 6 * GL_UNSIGNED_INT 0 glDrawElements
	0 glBindVertexArray 
	;