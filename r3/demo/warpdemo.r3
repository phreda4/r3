| warpdemo.r3
| Demo de warplib.r3 solo con imagenes de la distro (media/img): sin video ni webcam.
| PHREDA 2026
|
| paginas:  1 deformadores   2 tint shaders   3 combinaciones   4 papel y tela
|           5 agua, lente y rotura
| izq/der imagen   arriba/abajo cantidad   espacio pausa   esc salir

^r3/lib/sdl2.r3
^r3/lib/sdl2gfx.r3
^r3/lib/sdl2image.r3
^r3/util/pcfont.r3
^r3/util/warplib.r3

:RW 1280 ;
:RH 720 ;
:TOP 28 ;
:BOT 22 ;
:NIMG 6 ;

#imgfiles "media/img/wood.jpg" "media/img/marble.jpg" "media/img/metal.jpg"
"media/img/cards.png" "media/img/tiles.png" "media/img/bdash.png" 0
#imgs * 64

|----- ajustes extra de una celda (tint por esquina, color, alpha, recorte)
:x.tint4 $ffff5050 $ffffff50 $ff50ff50 $ff5050ff wptint4 ;
:x.color $ffff7070 wptint ;
:x.alpha $70ffffff wptint ;
:x.crop 0.25 0.25 0.75 0.75 wpuv ;

|----- paginas: cada celda son 3 valores: 'deformador 'tintshader 'ajuste (0 = ninguno)
|      y su nombre, en el mismo orden, en la lista de nombres de la pagina

#p1
0 0 0
'wpf.wave 0 0
'wpf.ripple 0 0
'wpf.twirl 0 0
'wpf.bulge 0 0
'wpf.skew 0 0
'wpf.tear 0 0
'wpf.flip 0 0
'wpf.jelly 0 0
'wpf.mirror 0 0
'wpf.mirror4 0 0
#n1 "none" "wave" "ripple" "twirl" "bulge" "skew" "tear" "flip" "jelly" "mirror" "mirror4" 0

#p2
'wpf.wave 0 0
'wpf.wave 'wptf.rainbow 0
'wpf.wave 'wptf.vign 0
'wpf.wave 'wptf.scan 0
'wpf.wave 'wptf.pulse 0
'wpf.wave 0 'x.tint4
'wpf.wave 0 'x.color
'wpf.wave 0 'x.alpha
'wpf.wave 'wptf.sepia 0
'wpf.wave 'wptf.duo 0
'wpf.wave 'wptf.grad 0
'wpf.wave 'wptf.vhs 0
'wpf.wave 'wptf.neon 0
'wpf.wave 'wptf.burn 0
#n2 "wave (sin tint)" "rainbow" "vignette" "scanlines" "pulse" "tint4 degradado" "wptint color" "wptint alpha 44%" "sepia" "duotono" "degradado animado" "vhs" "neon" "burn" 0

#p3
'wpf.twirl 'wptf.vign 0
'wpf.bulge 0 'x.crop
'wpf.flip 'wptf.scan 0
'wpf.mirror4 'wptf.rainbow 0
'wpf.crumple 'wptf.sepia 0
'wpf.roll 'wptf.duo 0
'wpf.curl 'wptf.vign 0
'wpf.drops 'wptf.grad 0
'wpf.heat 'wptf.vhs 0
'wpf.glitch 'wptf.neon 0
'wpf.melt 'wptf.burn 0
'wpf.globe 'wptf.grad 0
#n3 "twirl+vign" "wpuv recorte+bulge" "flip+scan" "mirror4+rainbow" "crumple+sepia" "roll+duotono" "curl+vign" "drops+degradado" "heat+vhs" "glitch+neon" "melt+burn" "globe+degradado" 0

#p4
'wpf.crumple 0 0
'wpf.roll 0 0
'wpf.curl 0 0
'wpf.fold 0 0
'wpf.accordion 0 0
'wpf.flag 0 0
'wpf.blinds 0 0
'wpf.swing 0 0
#n4 "crumple" "roll" "curl" "fold" "accordion" "flag" "blinds" "swing" 0

#p5
'wpf.drops 0 0
'wpf.shock 0 0
'wpf.fisheye 0 0
'wpf.pinch 0 0
'wpf.melt 0 0
'wpf.heat 0 0
'wpf.cylinder 0 0
'wpf.globe 0 0
'wpf.glitch 0 0
'wpf.explode 0 0
#n5 "drops" "shock" "fisheye" "pinch" "melt" "heat" "cylinder" "globe" "glitch" "explode" 0

#pages 'p1 'p2 'p3 'p4 'p5
#names 'n1 'n2 'n3 'n4 'n5
#ncs 11 14 12 8 10
#titles "deformadores" "tint shaders" "combinaciones" "papel y tela" "agua, lente y rotura" 0

#img #mode #amt 0.2 #pause #tt #tprev
#nc #rows #cw #ch #cx #cy #ci
#clip * 16
#lw

|----- configura el estado de warplib para la celda i de la pagina actual
:setup | i --
	3 * 'pages mode ncell+ @ swap ncell+ >a
	a@+ amt wpfx
	a@+ wptfx
	a@ 1? ( dup ex ) drop ;

|----- dibujo
:layout | n --
	dup 'nc ! 3 + 2 >> 'rows !
	RW 4 / 'cw !
	RH TOP - BOT - rows / 'ch ! ;

:fit | -- zoom 16.16
	'imgs img ncell+ @ SDLTexwh	| w h
	ch 12 - 16 << swap /		| w zh
	swap cw 12 - 16 << swap /	| zh zw
	min ;

:setclip
	ab[ 'clip >a cx da!+ cy da!+ cw da!+ ch da!+ ]ba
	SDLrenderer 'clip SDL_RenderSetClipRect ;

:cell | i --
	dup 'ci !
	dup 3 and cw * 'cx !
	2 >> ch * TOP + 'cy !
	$25292e color cx 3 + cy 3 + cw 6 - ch 6 - frect
	setclip
	wpreset 1 wpblend
	ci setup
	cx cw 2/ + cy ch 2/ + 0 fit 'imgs img ncell+ @ wpsprite
	SDLrenderer 0 SDL_RenderSetClipRect
	'names mode ncell+ @ ci n>>0 pcsize drop 8 + 'lw !
	$101418 color cx 4 + cy 4 + lw 18 frect
	$ffff80 pccolor
	cx 8 + cy 5 + pcat pcemits ;

:hud
	$80e0ff pccolor
	8 6 pcat
	'titles mode n>>0
	mode 1 +
	amt 100 * 32768 + 16 >> 'imgfiles img n>>0
	"warp demo - %s - cantidad %d%% - pagina %d: %s" pcprint
	$a0a0a0 pccolor
	8 RH 18 - pcat
	"1 deformadores  2 tint  3 combinaciones  4 papel  5 agua/lente   izq/der imagen   arriba/abajo cantidad   espacio pausa   esc" pcemits ;

:tick
	msec dup tprev - swap 'tprev ! 100 min
	pause 0? ( drop 16 << 1000 / tt + 'tt ! ; ) 2drop ;

:keys
	SDLkey
	>esc< =? ( exit )
	<ri> =? ( img 1 + NIMG mod 'img ! )
	<le> =? ( img NIMG + 1 - NIMG mod 'img ! )
	<up> =? ( amt 0.02 + 0.6 min 'amt ! )
	<dn> =? ( amt 0.02 - 0 max 'amt ! )
	<spc> =? ( pause 1 xor 'pause ! )
	$31 =? ( 0 'mode ! )
	$32 =? ( 1 'mode ! )
	$33 =? ( 2 'mode ! )
	$34 =? ( 3 'mode ! )
	$35 =? ( 4 'mode ! )
	drop ;

:frame
	tick keys
	$14171a cls
	tt wptime
	'ncs mode ncell+ @ dup layout
	0 ( over <? dup cell 1 + ) 2drop
	hud
	SDLredraw ;

:loadall
	0 'imgfiles
	( dup c@ 1? drop
		dup loadimg
		pick2 'imgs swap ncell+ !
		>>0 swap 1 + swap ) 2drop ;

:
	"Warp demo" RW RH SDLinit
	pcfont
	loadall
	wpreset
	'frame SDLshow
	SDLquit ;
