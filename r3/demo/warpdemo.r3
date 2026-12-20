| warpdemo.r3
| Demo de warplib.r3 solo con imagenes de la distro (media/img): sin video ni webcam.
| PHREDA 2026
|
| 1 deformadores   2 tint shaders   3 malla (wpgrid) y recorte (wpuv)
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

#fxtab 0 'wpf.wave 'wpf.ripple 'wpf.twirl 'wpf.bulge 'wpf.skew 'wpf.tear 'wpf.flip 'wpf.jelly 'wpf.mirror 'wpf.mirror4
#tftab 0 'wptf.rainbow 'wptf.vign 'wptf.scan 'wptf.pulse

#names1 "none" "wave" "ripple" "twirl" "bulge" "skew" "tear" "flip" "jelly" "mirror" "mirror4" "twirl+vign" 0
#names2 "wave (sin tint)" "rainbow" "vignette" "scanlines" "pulse" "tint4 degradado" "wptint color" "wptint alpha 44%" 0
#names3 "wpgrid 1 (2x2)" "wpgrid 2 (4x4)" "wpgrid 3 (8x8)" "wpgrid 4 (16x16)" "wpgrid 5 (32x32)" "wpuv recorte+bulge" "flip+scan" "mirror4" 0
#nametab 'names1 'names2 'names3
#ncs 12 8 8

#img #mode #amt 0.2 #pause #tt #tprev
#nc #rows #cw #ch #cx #cy #ci
#clip * 16
#lw

|----- modos: configuran el estado de warplib para la celda i
:m1 | i --
	11 <? ( 'fxtab over ncell+ @ amt wpfx drop ; ) drop
	'wpf.twirl amt wpfx 'wptf.vign wptfx ;

:m2 | i --
	'wpf.wave amt wpfx
	5 <? ( 'tftab over ncell+ @ wptfx drop ; )
	5 =? ( $ffff5050 $ffffff50 $ff50ff50 $ff5050ff wptint4 )
	6 =? ( $ffff7070 wptint )
	7 =? ( $70ffffff wptint )
	drop ;

:m3 | i --
	5 <? ( 1 + wpgrid 'wpf.twirl amt 1 << wpfx ; )
	5 =? ( 0.25 0.25 0.75 0.75 wpuv 'wpf.bulge amt wpfx )
	6 =? ( 'wpf.flip 0.3 wpfx 'wptf.scan wptfx )
	7 =? ( 'wpf.mirror4 0 wpfx )
	drop ;

#setups 'm1 'm2 'm3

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
	wpreset 4 wpgrid 1 wpblend
	ci 'setups mode ncell+ @ ex
	cx cw 2/ + cy ch 2/ + 0 fit 'imgs img ncell+ @ wpsprite
	SDLrenderer 0 SDL_RenderSetClipRect
	'nametab mode ncell+ @ ci n>>0 pcsize drop 8 + 'lw !
	$101418 color cx 4 + cy 4 + lw 18 frect
	$ffff80 pccolor
	cx 8 + cy 5 + pcat pcemits ;

:hud
	$80e0ff pccolor
	8 6 pcat
	amt 100 * 32768 + 16 >> 'imgfiles img n>>0
	"warp demo - %s - cantidad %d%%" pcprint
	$a0a0a0 pccolor
	8 RH 18 - pcat
	"1 deformadores  2 tint  3 malla/uv   izq/der imagen   arriba/abajo cantidad   espacio pausa   esc" pcemits ;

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
