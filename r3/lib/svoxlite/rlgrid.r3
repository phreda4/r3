^r3/lib/svoxlite/renderlib.r3

| ============================================================
| GRID SHADER - infinite floor grid, deferred-compatible
| Renders into the GBuffer (gNormal + gAlbedo + depth).
| Reverse-Z: depthFunc = GL_GREATER, clear = 0.
| The grid plane is Y = 0 in world space.
| A fullscreen quad is ray-cast to find the intersection;
| fragments above the plane (or behind the camera) are discarded.
| Depth is written explicitly so the gbuffer depth test hides
| the grid behind any geometry drawn before rl_frame_end.
| ============================================================

#rl_shader_grid "
@vertex-----------------
#version 330 core
out vec2 vScreen;
void main(){
    vec2 p = vec2((gl_VertexID << 1) & 2, gl_VertexID & 2) * 2.0 - 1.0;   // triangulo fullscreen
    vScreen = p;
    gl_Position = vec4(p, 0.5, 1.0); gl_Position.z = 2.0*gl_Position.z - gl_Position.w;   // z=0.5: dentro del clip ZERO_TO_ONE
}
@fragment---------------
#version 330 core

// ---------------------------------------------------------------
// FLOOR_FILL to paint the whole floor with FLOOR_COLOR_BASE.

//efine FLOOR_FILL // <--- PATCH

#define FLOOR_COLOR_BASE  vec3(0.18, 0.20, 0.26)   // solid floor colour
#define FLOOR_COLOR_LINE  vec3(0.45, 0.55, 0.75)   // grid line colour
// ---------------------------------------------------------------

// gAlbedo.a packs roughness=7(0xE0), metallic=0, glow=0 -> 224/255
// Precomputed as a constant to avoid a per-fragment division.
#define GBUFFER_PACK  0.87843137  // 224.0/255.0

in vec2 vScreen;

layout(std140) uniform Matrices {
    mat4 view; mat4 proj; mat4 invView; mat4 invProj; mat4 ProjView; vec4 viewPos;
};

vec2 octEncode(vec3 n){   // normal unitaria -> octaedro [-1,1]^2 (RG16F)
    n /= (abs(n.x) + abs(n.y) + abs(n.z));
    vec2 e = n.xy;
    if (n.z < 0.0) e = (1.0 - abs(e.yx)) * vec2(n.x >= 0.0 ? 1.0 : -1.0, n.y >= 0.0 ? 1.0 : -1.0);
    return e;
}
layout(location=0) out vec2 gNormal;   // octaedrica
layout(location=1) out vec4 gAlbedo;

uniform vec3 uGridScale;    // world units por celda en X Y Z
uniform int uStyle;         // 0 = piso, 1 = editor (linea fina, gris)
uniform float uFadeNear;    // fade start distance
uniform float uFadeFar;     // fade end distance
uniform int uAxis;          // plano: 0 = XZ (piso), 1 = XY, 2 = YZ
uniform float uLevel;       // altura del plano sobre su normal

// Depth de un punto del mundo (reverse-Z, clip ZERO_TO_ONE: depth = ndc.z).
float worldToDepth(vec3 wp) {
    vec4 cp = ProjView * vec4(wp, 1.0);
    return cp.z / cp.w;
}

void main() {
    // --- Ray reconstruction ---
    // Unproject NDC -> view-space direction without an explicit getRay() call.
    // invProj * vec4(ndc, 1, 1): punto del plano near (ndc.z=1 en reverse-Z).
    // OJO: ndc.z=0 es el infinito (far infinito) y da w=0 -> NaN.
    // Luego se rota a mundo con invView (solo rotacion).
    vec4 vDir = invProj * vec4(vScreen, 1.0, 1.0);
    vec3 rd   = normalize(mat3(invView) * (vDir.xyz / vDir.w));
    vec3 ro   = viewPos.xyz;

    // --- Intersect the plane ---
    vec3 n = uAxis == 1 ? vec3(0.0, 0.0, 1.0) : uAxis == 2 ? vec3(1.0, 0.0, 0.0) : vec3(0.0, 1.0, 0.0);
    float dn = dot(rd, n);
    if (abs(dn) < 1e-5) discard;
    float t = (uLevel - dot(ro, n)) / dn;
    if (t < (uStyle == 1 ? 0.05 : 0.0)) discard;

    // t == distance along the normalised ray -> no need for length(hit-ro)
    float fade = 1.0 - clamp((t - uFadeNear) / (uFadeFar - uFadeNear), 0.0, 1.0);
    if (fade <= 0.0) discard;

    vec3 hit = ro + rd * t;

    // --- Grid lines (AA via fwidth) ---
    vec3 q    = hit / uGridScale;
    vec2 gp   = uAxis == 1 ? q.xy : uAxis == 2 ? q.zy : q.xz;
    vec2 fw   = fwidth(gp);                         // compute once, reuse for gp5
    vec2 grid = abs(fract(gp - 0.5) - 0.5) / fw;
    float line = 1.0 - clamp(min(grid.x, grid.y) - 0.01, 0.0, 1.0);

    gNormal = octEncode(dn > 0.0 ? -n : n);

    if (uStyle == 1) {
        vec2 ge = abs(fract(gp - 0.5) - 0.5) / max(fw, vec2(1e-6));
        float le = max(1.0 - clamp(ge.x, 0.0, 1.0), 1.0 - clamp(ge.y, 0.0, 1.0)) * fade;
        if (le < 0.02) discard;
        gAlbedo = vec4(vec3(0.2) * le, 2.0/255.0);   // glow nivel 2
        gl_FragDepth = worldToDepth(hit);
        return;
    }

    // gp5 = gp / 5  ->  fwidth(gp5) = fw / 5  (fwidth is linear)
    vec2 gp5   = gp * 0.2;
    vec2 grid5 = abs(fract(gp5 - 0.5) - 0.5) / (fw * 0.2);
    float line5 = 1.0 - clamp(min(grid5.x, grid5.y) - 0.01, 0.0, 1.0);

    float lineMask = max(line * 0.35, line5 * 0.8);

#ifdef FLOOR_FILL
    vec3 col = mix(FLOOR_COLOR_BASE, FLOOR_COLOR_LINE, lineMask) * fade;
#else
    if (lineMask * fade < 0.02) discard;
    vec3 col = FLOOR_COLOR_LINE * (lineMask * fade);
#endif
    gAlbedo = vec4(col, GBUFFER_PACK);

    gl_FragDepth = worldToDepth(hit);
}
@-"

| ============================================================
| Grid state
#rl_sh_grid       0
#rl_u_grid_scale -1
#rl_u_grid_fnear -1
#rl_u_grid_ffar  -1
#rl_u_grid_axis  -1
#rl_u_grid_level -1
#rl_u_grid_style -1
#rl_grid_style 0
#rl_grid_level [ 0.0 ]

| Fullscreen triangle from gl_VertexID; uses the empty VAO (rl_empty_vao)
| from renderlib.

#rl_grid_sx 1.0	| world units por celda en cada eje
#rl_grid_sy 1.0
#rl_grid_sz 1.0
#rl_grid_svec 0 0	| los tres en float32
#rl_grid_fnear  [ 10.0 ]   | fade starts at 10 units
#rl_grid_ffar   [ 80.0 ]   | fully faded at 80 units

:modfill
	'rl_shader_grid "//efine FLOOR_FILL" findstr
	"#d" 2 cmove | patch shader
	;

::rl_grid_init | fillgrid --
	1? ( modfill ) drop
	2 'rl_grid_fnear memfloat
    'rl_shader_grid gl33load 'rl_sh_grid !
    rl_sh_grid "uGridScale" glGetUniformLocation 'rl_u_grid_scale !
    rl_sh_grid "uStyle" glGetUniformLocation 'rl_u_grid_style !
    rl_sh_grid "uFadeNear"  glGetUniformLocation 'rl_u_grid_fnear !
    rl_sh_grid "uFadeFar"   glGetUniformLocation 'rl_u_grid_ffar  !
	rl_sh_grid "uAxis" glGetUniformLocation 'rl_u_grid_axis !
	rl_sh_grid "uLevel" glGetUniformLocation 'rl_u_grid_level !
    ;

::rl_grid_free
    rl_sh_grid 1? ( rl_sh_grid glDeleteProgram 0 'rl_sh_grid ! ) drop ;

| Call this INSIDE rl_frame_begin / rl_frame_end
| (after drawscene, before rl_frame_end)
::draw_grid
    rl_sh_grid glUseProgram
	rl_grid_sx f2fp 'rl_grid_svec d!
	rl_grid_sy f2fp 'rl_grid_svec 4 + d!
	rl_grid_sz f2fp 'rl_grid_svec 8 + d!
    rl_u_grid_scale 1 'rl_grid_svec glUniform3fv
    rl_u_grid_style rl_grid_style glUniform1i
    rl_u_grid_fnear 1 'rl_grid_fnear glUniform1fv
    rl_u_grid_ffar  1 'rl_grid_ffar  glUniform1fv
    rl_empty_vao glBindVertexArray
    GL_TRIANGLES 0 3 glDrawArrays
    0 glBindVertexArray
    ;

| plano de la grilla: axis 0 = XZ, 1 = XY, 2 = YZ ; level en punto fijo
::rl_grid_plane | axis level --
	'rl_grid_level d! 1 'rl_grid_level memfloat
	rl_sh_grid glUseProgram
	rl_u_grid_level 1 'rl_grid_level glUniform1fv
	rl_u_grid_axis swap glUniform1i ;

::rl_grid_scale | sx sy sz --	; tamano de celda por eje, punto fijo
	'rl_grid_sz ! 'rl_grid_sy ! 'rl_grid_sx ! ;

::rl_grid_editor | --	; linea fina gris con glow, fundido a 60 (despues de rl_grid_init)
	1 'rl_grid_style !
	60.0 f2fp 'rl_grid_ffar d! ;
