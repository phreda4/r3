| demo_shapes.r3 - Demo todas las formas
| Cubo (geom) + Esfera, Capsula, Cilindro, Cono, Disco, Plano (impostors)
| PHREDA 2026
^r3/lib/svox/renderlib.r3
^r3/util/glgfx.r3
^r3/lib/svox/rlshapes.r3
^r3/lib/gui/rimmgl.r3
^r3/lib/gui/rimmcore.r3

| ============================================================
| CAMARA
| ============================================================

#cam_yaw  -0.6
#cam_pit   0.35
#cam_dist  9.0
#camEye   -10.0 2.0 0.0
#camTo      0.0 0.0 0.0
#camUp      0.0 1.0 0.0

| ============================================================
| LUZ
| ============================================================

#fsun [
-2.5 2.0 -1.5 0
 1.0 1.0  1.0 1.1 ]

| ============================================================
| ESCENA
| Disposicion: formas en circulo, cada una orbitando/girando
|
|  Posiciones fijas en circulo radio=3.5, paso=PI*2/6
|  0: cubo      (derecha)
|  1: esfera    (der-abajo)
|  2: capsula   (izq-abajo)
|  3: cilindro  (izquierda)
|  4: cono      (izq-arriba)
|  5: disco     (der-arriba)
|  Centro: plano inclinado
| ============================================================

:drawscene

    | --- PLANO INFINITO (fondo/suelo) ---
    matini
    0 -0.8 0 mpos
    2.0 $33441100 draw_plane   | 0 = infinito

    | --- CUBO - gira sobre si mismo, posicion fija ---
    matini
    3.5 0 0 mpos
    msec 2 << 0 msec 3 << mrot3
    0.7 dup dup mscale
    $ff6644f0 draw_cube

    | --- ESFERA - pulsa y orbita lento ---
    matini
    msec 2 << cos 3.5 *. 0.2 msec 2 << sin 3.5 *. mpos
	msec 3 << 0 msec 4 << mrot3
    msec 3 << sin 0.5 *. 0.8 + dup 0.2 mscale
    0.55 $44ccfff0 draw_sphere

    | --- CAPSULA - parada, gira lento en Y ---
    matini
    -3.5 0 0 mpos
    0 msec 3 << msec 4 << mrot3
    0.3 1.1 $88ff44f0 draw_capsule

    | --- CILINDRO - tumbado, rueda ---
    matini
    0 0 3.5 mpos
    msec 3 << 0 msec 4 << mrot3
    0.35 0.9 $ffcc22f0 draw_cylinder

    | --- CONO - orbita vertical, apunta arriba ---
    matini
    msec 4 << sin 3.0 *. 0 msec 4 << cos 3.0 *. mpos
	msec 2 << 0 msec 3 << mrot3
    0.4 1.0 $ff44aaf8 draw_cone

    | --- DISCO - gira inclinado en el centro ---
    matini
    0 0.5 0 mpos
    msec 3 << 0 msec 4 << mrot3   | inclinacion animada
    1.1 $ffffff88 draw_disc
    ;

| ============================================================
| CAMARA
| ============================================================

#xp #yp
:movecam
    sdlx dup xp - 0.002 * 'cam_yaw +! 'xp !
    sdly dup yp - neg 0.002 *
    cam_pit + 1.4 min -1.4 max 'cam_pit !
    'yp !
:calcam
    'camEye >a
    cam_yaw cos cam_pit cos *. cam_dist *. a!+
    cam_pit sin cam_dist *. a!+
    cam_yaw sin cam_pit cos *. cam_dist *. a!
    'camEye 'camTo 'camUp rl_camera ;
:wheelcam
    SDLw 0? ( drop ; ) neg
    0.3 * 'cam_dist +!
    cam_dist 2.0 max 'cam_dist !
    calcam ;

| ============================================================
| LUCES
| ============================================================

:set_lights
    'fsun rl_set_sun

    | luz roja orbita izquierda-abajo
    1.5 0.9 0.1 0.1
    msec 3 <<
    dup cos -4 *
    over sin -4 *
    rot sin 3.0 *.
    rl_point_light

    | luz azul orbita derecha-arriba
    1.5 0.1 0.3 0.9
    msec 3 <<
    dup cos 4 *
    over sin 4 *
    rot 0.5 + sin 3.0 *.
    rl_point_light

    | luz blanca cenital fija
    2.0 0.8 0.8 0.8
    0.0 0.0 0.0
    rl_point_light
    ;

| ============================================================
| RENDER / MAIN
| ============================================================

:render
    rl_frame_begin
    drawscene
    set_lights
    rl_frame_end ;

:main
    render

    fini
    2 'fscale !
    $7f000000 'fcolor !
    8 sh 48 - 500 40 frect
    $ffffffff 'fcolor !
    16 sh 40 - fat
    "r3forth - Shapes" ftext
    fend

    GLUpdate

    uiStart immFull
    immMouse
    1 =? ( wheelcam )
    2 =? ( sdlx 'xp ! sdly 'yp ! )
    3 =? ( movecam )
    drop

    sdlkey
    >esc< =? ( exit )
    drop ;

:viewresize 
	sw sh rl_resizewin fixFontResize ;

| ============================================================
| BOOT
| ============================================================

: | <<<<<< Boot
    "demo_shapes r3dv" 1024 768 GLini GLInfo
    glgfx
	"media/img/VGA8x16.png" 8 16 fload txfont

    rl_init
    IniShapes

    8 'fsun memfloat

    'viewresize SDLeventR
    calcam

    'main SDLshow

    rl_shutdown
    GLend
    endShapes
    ;
