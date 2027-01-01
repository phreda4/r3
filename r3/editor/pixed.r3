|MEM 128
| PIXED - sprite sheet pixel editor over rimm (SDL2)
| ./r3lin r3/dev/pixed.r3
|
| the document is ONE image (up to 2048x2048); sprite width/height cut it in frames
| mouse: left draws, right erases, wheel zooms, middle button pans
| animation: From/To in the right panel, or shift+click a frame (strip or sheet)
| keys: B pencil, E eraser, L line, R rect, O ellipse, G fill, I picker, left/right: frame
| Ctrl+N new, Ctrl+O open, Ctrl+S save, Ctrl+Z/Y undo-redo, Ctrl+C/V copy-paste frame, ESC quits

^r3/lib/sdl2gfx.r3
^r3/lib/sdl2image.r3
^r3/util/txfont.r3
^r3/lib/gui/rimmsdl.r3
^r3/lib/gui/rimmcolor.r3
^r3/lib/gui/rimmfile.r3
^r3/lib/gui/rimmmenu.r3
^r3/lib/gui/rimmdlg.r3

|--- buffers ( reserved from here )
#psheet		| pshw x pshh ARGB pixels, alpha 0 = transparent
#pbase		| frame before the current edit, packed
#pclip		| copied frame, packed
#pfstk		| flood fill stack
#pundo		| undo pool

#pshw 128 #pshh 128		| sheet size
#pspw 32 #psph 32		| sprite size
#plspw 0 #plsph 0
#pgroup 0 #pga 1 #pgb 1	| animate only frames pga..pgb ( 1 based )
#pfrm 0 #pscr 0
#pclw 0 #pclh 0
#ptex 0
#pfont 0
#pfname * 1024
#pnamed 0 #pdirty 0
#pfile 0			| pending file dialog: 1 open, 2 save

#ptool 0
#ptools "Pencil (B)" "Eraser (E)" "Line (L)" "Rect (R)" "Filled rect" "Ellipse (O)" "Filled ellipse" "Fill (G)" "Picker (I)" 0
#popts 4
#poptl "Mirror X" "Mirror Y" "Grid" 0
#pview 0
#pviews "Frame" "Sheet" 0
#pbsz 1
#ppc 0
#pcol $ffff0000
#pplay 0 #pfps 8

#ppal [
$000000 $1D2B53 $7E2553 $008751 $AB5236 $5F574F $C2C3C7 $FFF1E8
$FF004D $FFA300 $FFEC27 $00E436 $29ADFF $83769C $FF77A8 $FFCCAA
$FFFFFF $DDDDDD $BBBBBB $999999 $777777 $555555 $333333 $111111
$FF0000 $00FF00 $0000FF $FFFF00 $00FFFF $FF00FF $885533 $FF8800 ]

#pzoom 12 #ppanx 0 #ppany 0
#pcax 0 #pcay 0 #pcaw 0 #pcah 0
#pox 0 #poy 0
#pfitreq 1
#pdrag 0 #ppan 0
#plmx 0 #plmy 0
#pmx 0 #pmy 0		| pixel under the mouse
#plpx 0 #plpy 0		| last pixel of the stroke
#ptx0 0 #pty0 0		| start of the stroke

#rsrc [ 0 0 0 0 ]
#rdst [ 0 0 0 0 ]

|--- frames inside the sheet
:pcols | -- n
	pshw pspw / ;
:pcount | -- n
	pshh psph / pcols * ;
:pfx0 | -- x
	pfrm pcols mod pspw * ;
:pfy0 | -- y
	pfrm pcols / psph * ;

:padr | x y -- adr ; sheet coordinates
	pshw * + 2 << psheet + ;

:ppxa | x y -- adr|0 ; frame coordinates
	psph >=? ( 2drop 0 ; ) -? ( 2drop 0 ; )
	swap pspw >=? ( 2drop 0 ; ) -? ( 2drop 0 ; )
	pfx0 + swap pfy0 + padr ;

:pfrget | buf -- ; current frame to a packed buffer
	0 ( psph <?
		2dup pspw * 2 << +
		pfx0 pick2 pfy0 + padr pspw dmove
		1+ ) 2drop ;

:pfrput | buf -- ; packed buffer to the current frame
	0 ( psph <?
		pfx0 over pfy0 + padr
		pick2 pick2 pspw * 2 << +
		pspw dmove
		1+ ) 2drop ;

:pfrchg | -- f ; 1 if the frame differs from pbase
	ab[
	pbase >b
	0 ( psph <?
		pfx0 over pfy0 + padr >a
		pspw ( 1? 1- da@+ db@+ <>? ( 3drop ]ba 1 ; ) drop ) drop
		1+ ) drop
	]ba 0 ;

|--- texture of the sheet
:ptexfr | -- ; upload the current frame
	pfx0 'rsrc d!+ pfy0 swap d!+ pspw swap d!+ psph swap d!
	ptex 'rsrc pfx0 pfy0 padr pshw 2 << SDL_UpdateTexture drop ;

:ptexall | --
	ptex 0 psheet pshw 2 << SDL_UpdateTexture drop ;

:ptexnew | -- ; after a size change
	ptex 1? ( dup SDL_DestroyTexture ) drop
	SDLrenderer $16362004 1 pshw pshh SDL_CreateTexture 'ptex !
	ptex 1 SDL_SetTextureBlendMode
	ptexall ;

|--- undo: stack of rectangles [x y w h pixels] in a pool
#puofs * 1032		| 129 offsets, puofs[pucnt] = end of the pool
#pucnt 0 #pupos 0
#pux #puy #puw #puh

:puof | n -- adr
	3 << 'puofs + ;

:puclear | --
	0 'pucnt ! 0 'pupos ! 0 'puofs ! ;

:pudrop1 | -- ; forget the oldest
	1 puof @
	pundo over pundo + pucnt puof @ pick3 - cmove
	0 ( pucnt <?
		dup 1+ puof @ pick2 - over puof !
		1+ ) 2drop
	-1 'pucnt +! ;

:pupush | -- ; save pbase as the previous state of the current frame
	pupos 'pucnt !
	pspw psph * 2 << 16 +			| need
	( pucnt 127 >? drop pudrop1 ) drop
	( pucnt puof @ over + $2000000 >? drop pudrop1 ) drop
	pucnt puof @ pundo +			| need adr
	pfx0 over d! pfy0 over 4 + d! pspw over 8 + d! psph over 12 + d!
	16 + pbase pspw psph * dmove	| need
	pucnt puof @ + 1 'pucnt +! pucnt puof !
	pucnt 'pupos ! ;

:puexch | n -- ; swap the entry with the sheet
	puof @ pundo +
	dup d@ 'pux ! dup 4 + d@ 'puy ! dup 8 + d@ 'puw ! dup 12 + d@ 'puh !
	ab[
	16 + >a
	0 ( puh <?
		pux over puy + padr >b
		puw ( 1? 1- da@ db@ da!+ db!+ ) drop
		1+ ) drop
	]ba
	| show the frame that changed
	puw pspw <>? ( drop ; ) drop
	puh psph <>? ( drop ; ) drop
	puy psph / pcols * pux pspw / + pcount 1- min 'pfrm ! ;

:pundo1 | --
	pdrag 1? ( drop ; ) drop
	pupos 0? ( drop ; ) 1- dup 'pupos ! puexch ptexall 1 'pdirty ! ;

:predo1 | --
	pdrag 1? ( drop ; ) drop
	pupos pucnt >=? ( drop ; ) dup puexch 1+ 'pupos ! ptexall 1 'pdirty ! ;

|--- an edit of the current frame
:pedbegin | --
	pbase pfrget ;

:pedend | -- ; only real changes go to the undo stack
	pfrchg 0? ( drop ; ) drop
	pupush ptexfr 1 'pdirty ! ;

|--- brush, mirror
#psx #psy

:pset | x y --
	ppxa 0? ( drop ; ) ppc swap d! ;

:pstamp | x y --
	pbsz 2/ - 'psy ! pbsz 2/ - 'psx !
	pbsz ( 1? 1-
		pbsz ( 1? 1-
			dup psx + pick2 psy + pset
		) drop
	) drop ;

:pmirpx | x -- x' ; mirrored center of the brush
	pspw swap - pbsz 1 and - ;
:pmirpy | y -- y'
	psph swap - pbsz 1 and - ;

:pplot | x y --
	2dup pstamp
	popts 1 and? ( pick2 pmirpx pick2 pstamp ) drop
	popts 2 and? ( pick2 pick2 pmirpy pstamp ) drop
	popts 3 and 3 <>? ( 3drop ; ) drop
	pmirpy swap pmirpx swap pstamp ;

|--- shapes
#plx #ply #plx1 #ply1 #pldx #pldy #plsx #plsy #plerr
#prx0 #pry0 #prx1 #pry1
#pew #peh #pecx #pecy #pefill

:psgn | a b -- s
	<? ( drop 1 ; ) drop -1 ;

:pline | x0 y0 x1 y1 --
	'ply1 ! 'plx1 ! 'ply ! 'plx !
	plx1 plx - abs 'pldx !
	ply1 ply - abs neg 'pldy !
	plx plx1 psgn 'plsx !
	ply ply1 psgn 'plsy !
	pldx pldy + 'plerr !
	( plx ply pplot
		plx plx1 xor ply ply1 xor or 1? drop
		plerr 2* pldy >=? ( pldy 'plerr +! plsx 'plx +! )
		pldx <=? ( pldx 'plerr +! plsy 'ply +! ) drop
	) drop ;

:prect | x0 y0 x1 y1 --
	'pry1 ! 'prx1 ! 'pry0 ! 'prx0 !
	prx0 pry0 prx1 pry0 pline
	prx1 pry0 prx1 pry1 pline
	prx1 pry1 prx0 pry1 pline
	prx0 pry1 prx0 pry0 pline ;

:pfrect | x0 y0 x1 y1 --
	'pry1 ! 'prx1 ! 'pry0 ! 'prx0 !
	pry0 pry1 min ( pry0 pry1 max <=?
		prx0 prx1 min ( prx0 prx1 max <=?
			2dup swap pplot 1+ ) drop
		1+ ) drop ;

:pell? | dx dy w h -- f
	rot over * dup * >r		| dx w h
	rot over * dup * r> +	| w h a
	-rot * dup *			| a (w*h)^2
	<=? ( drop 1 ; ) drop 0 ;

:pinner? | x y -- x y f
	pew 2 <=? ( drop 0 ; ) drop
	peh 2 <=? ( drop 0 ; ) drop
	over 2* pecx - over 2* pecy - pew 2 - peh 2 - pell? ;

:pellpix | x y --
	over 2* pecx - over 2* pecy - pew peh pell? 0? ( 3drop ; ) drop
	pefill 1? ( drop pplot ; ) drop
	pinner? 1? ( 3drop ; ) drop
	pplot ;

:pell | x0 y0 x1 y1 --
	'pry1 ! 'prx1 ! 'pry0 ! 'prx0 !
	prx1 prx0 - abs 1+ 'pew !
	pry1 pry0 - abs 1+ 'peh !
	prx0 prx1 + 'pecx !
	pry0 pry1 + 'pecy !
	pry0 pry1 min ( pry0 pry1 max <=?
		prx0 prx1 min ( prx0 prx1 max <=?
			2dup swap pellpix 1+ ) drop
		1+ ) drop ;

:pwith1 | 'w -- ; run w with a 1 pixel brush
	pbsz swap 1 'pbsz ! ex 'pbsz ! ;

:pshape | -- ; from (ptx0,pty0) to the current pixel
	ptool
	2 =? ( ptx0 pty0 pmx pmy pline )
	3 =? ( ptx0 pty0 pmx pmy prect )
	4 =? ( [ ptx0 pty0 pmx pmy pfrect ; ] pwith1 )
	5 =? ( 0 'pefill ! ptx0 pty0 pmx pmy pell )
	6 =? ( 1 'pefill ! [ ptx0 pty0 pmx pmy pell ; ] pwith1 )
	drop ;

|--- flood fill
#pftg #pffc #pfsp

:pfpush | x y --
	2dup ppxa 0? ( 3drop ; )
	dup d@ $ffffffff and pftg <>? ( 4drop ; ) drop
	pffc swap d!
	16 << or pfsp 2 << pfstk + d! 1 'pfsp +! ;

:pflood | x y --
	2dup ppxa 0? ( 3drop ; ) d@ $ffffffff and 'pftg !
	ppc $ffffffff and 'pffc !
	pftg pffc =? ( 3drop ; ) drop
	0 'pfsp !
	pfpush
	( pfsp 1? drop
		-1 'pfsp +! pfsp 2 << pfstk + d@
		dup $ffff and swap 16 >> $ffff and
		2dup 1- pfpush 2dup 1+ pfpush
		over 1- over pfpush over 1+ over pfpush
		2drop ) drop ;

|--- document
:pzero | -- ; clear the sheet
	psheet 0 pshw pshh * dfill ;

:pfit | --
	1 'pfitreq ! ;

:pgoto | n --
	pdrag 1? ( 2drop ; ) drop
	pcount 1- min 0 max 'pfrm ! ;

:pchecksize | -- ; keep the sprite size inside the sheet
	pspw 1 max pshw min 'pspw !
	psph 1 max pshh min 'psph !
	pfrm pcount 1- min 0 max 'pfrm !
	pspw plspw xor psph plsph xor or 0? ( drop ; ) drop
	pspw 'plspw ! psph 'plsph !
	0 'pgroup ! pfit ;

:pnewsheet | w h --
	'pshh ! 'pshw !
	pzero ptexnew puclear
	0 'pfrm ! 0 'pdirty ! 0 'pnamed ! 0 'pdrag ! 0 'pgroup !
	"sprite.png" 'pfname strcpy
	pchecksize pfit ;

:presize | w h -- ; change the sheet size keeping the image
	pbase psheet pshw pshh * dmove
	pshw pshh						| w h ow oh
	2swap							| ow oh w h
	over pshw <? ( puclear ) drop	| the undo rectangles may not fit
	dup pshh <? ( puclear ) drop
	'pshh ! 'pshw !					| ow oh
	pzero
	0 ( over pshh min <?			| ow oh y
		0 over padr					| ow oh y dst
		over pick4 * 2 << pbase +	| ow oh y dst src
		pick4 pshw min dmove
		1+ ) 3drop
	ptexnew 1 'pdirty ! pchecksize ;

|--- the whole sheet fitted in a box, cut in cells of pgw x pgh
#pax #pay #paw #pah
#pvs #pvw #pvh #pvx #pvy
#pgw 32 #pgh 32

:psheetdraw | x y w h --
	'pah ! 'paw ! 'pay ! 'pax !
	paw 16 << pshw / pah 16 << pshh / min 16.0 min 1 max 'pvs !
	pshw pvs * 16 >> 1 max 'pvw !
	pshh pvs * 16 >> 1 max 'pvh !
	pax paw pvw - 2/ + 'pvx !
	pay pah pvh - 2/ + 'pvy !
	$707070 color pvx pvy pvw pvh frect
	pvx 'rsrc d! pvy 'rsrc 4 + d! pvw 'rsrc 8 + d! pvh 'rsrc 12 + d!
	$909090 color
	pvy ( pvy pvh + <?
		dup pvy - 3 >> 1 and 3 << pvx +
		( pvx pvw + <?
			dup pick2 8 8 frect
			16 + ) drop
		8 + ) drop
	SDLrenderer ptex 0 'rsrc SDL_RenderCopy ;

:pxs | x -- screenx
	pvw pshw */ pvx + ;
:pys | y -- screeny
	pvh pshh */ pvy + ;

:psheetgrid | --
	$505058 color
	0 ( pshw pgw / <=?
		dup pgw * pxs pvy pvy pvh + lineV
		1+ ) drop
	0 ( pshh pgh / <=?
		dup pgh * pys pvx swap pvx pvw + lineH
		1+ ) drop ;

:pcellbox | f -- ; outline of the frame f
	pshw pgw / /mod				| row col
	pgw * pxs swap pgh * pys	| x y
	pgw pvw pshw */ pgh pvh pshh */ rect ;

:pcellhit | -- f|-1 ; frame under the mouse
	sdlx pvx - -? ( drop -1 ; ) pshw pvw */ pgw / pshw pgw / >=? ( drop -1 ; )
	sdly pvy - -? ( 2drop -1 ; ) pshh pvh */ pgh / pshh pgh / >=? ( 2drop -1 ; )
	pshw pgw / * + ;

|--- animation range
:pfirst | -- f
	pgroup 0? ( ; ) drop pga 1- pcount 1- min ;
:plast | -- f
	pgroup 0? ( drop pcount 1- ; ) drop pgb 1- pcount 1- min ;

:prange | f -- ; from the current frame to f
	pfrm 2dup min 1+ 'pga ! max 1+ 'pgb ! 1 'pgroup ! ;

:ppickfr | f -- ; click selects, shift+click marks the range
	keymd 1 and? ( drop prange ; ) drop pgoto ;

|--- dialogs
|--- sprite size, chosen looking at the sheet
#pqw 32 #pqh 32				| size being edited
#pqc 4 #pqr 4				| columns and rows
#plqw #plqh #plqc #plqr

:pqsync | -- ; size changed: columns and rows follow
	pshw pqw / 'pqc ! pshh pqh / 'pqr !
	pqw 'plqw ! pqh 'plqh ! pqc 'plqc ! pqr 'plqr ! ;

:pqdrag | -- ; drag over the sheet: the first cell ends at the mouse
	sdlx pvx - 0 max pshw pvw */ 1+ pshw min 'pqw !
	sdly pvy - 0 max pshh pvh */ 1+ pshh min 'pqh ! ;

:pqset | n --
	dup pshw min 'pqw ! pshh min 'pqh ! ;

:pfootspr | --
	2 uiCols
	[ pqw 'pspw ! pqh 'psph ! uiDialogClose ; ] "OK" uiBtn
	'uiDialogClose "Cancel" uiBtn
	1 uiCols ;

:pdlgsprite | --
	"Drag on the sheet to mark sprite 1, or drag the numbers" uiLabelC
	cx cy cw rh 13 * psheetdraw
	pqw 'pgw ! pqh 'pgh !
	psheetgrid
	$ffff00 color 0 pcellbox
	cx cy cw rh 13 * uiZoneBox 'pqdrag uiDrag uiBackBox
	rh 13 * uiAdvH
	4 uiCols
	"Width" uiLabel 1 pshw 'pqw uiDragi
	"Height" uiLabel 1 pshh 'pqh uiDragi
	pqw plqw xor pqh plqh xor or 1? ( pqsync ) drop
	"Columns" uiLabel 1 pshw 'pqc uiDragi
	"Rows" uiLabel 1 pshh 'pqr uiDragi
	pqc plqc <>? ( pshw over / 1 max 'pqw ! pqw 'plqw ! ) 'plqc !
	pqr plqr <>? ( pshh over / 1 max 'pqh ! pqh 'plqh ! ) 'plqr !
	5 uiCols
	[ 8 pqset ; ] "8x8" uiBtn
	[ 16 pqset ; ] "16x16" uiBtn
	[ 32 pqset ; ] "32x32" uiBtn
	[ 48 pqset ; ] "48x48" uiBtn
	[ 64 pqset ; ] "64x64" uiBtn
	1 uiCols
	pshh pqh mod pshw pqw mod pshh pqh / pshw pqw / *
	"%d frames, unused pixels: %d right, %d bottom" sprint uiLabelC
	'pfootspr uiDialogFoot ;

:pdlgpick | --
	pspw 'pqw ! psph 'pqh ! pqsync
	'pdlgsprite "Sprite size" 620 0 uiDialog ;

|--- new sheet: sprite size x columns and rows
#pnsw 32 #pnsh 32 #pnc 4 #pnr 4

:pnewok | --
	uiDialogClose
	pnsw 'pspw ! pnsh 'psph !
	pnsw pnc * 2048 min pnsh pnr * 2048 min pnewsheet ;

:pfootnew | --
	2 uiCols
	'pnewok "Create" uiBtn
	'uiDialogClose "Cancel" uiBtn
	1 uiCols ;

:pdlgfresh | --
	"Sprite" uiLabelC
	4 uiCols
	"Width" uiLabel 1 256 'pnsw uiDragi
	"Height" uiLabel 1 256 'pnsh uiDragi
	1 uiCols
	"Frames" uiLabelC
	4 uiCols
	"Columns" uiLabel 1 64 'pnc uiDragi
	"Rows" uiLabel 1 64 'pnr uiDragi
	1 uiCols
	pnsh pnr * 2048 min pnsw pnc * 2048 min "Sheet %dx%d pixels" sprint uiLabelC
	ui--
	'pfootnew uiDialogFoot ;

:pdlgnew | --
	pspw 'pnsw ! psph 'pnsh !
	'pdlgfresh "New sprite sheet" 460 0 uiDialog ;

|--- PNG
#psurf

:pclean | -- ; transparent pixels are 0
	psheet pshw pshh * ( 1? 1-
		over d@ $ff000000 nand? ( 0 pick3 d! ) drop
		swap 4 + swap ) 2drop ;

:ploadsurf | surf -- ; ARGB copy of the surface into the sheet
	dup 16 + d@ 'pshw ! dup 20 + d@ 'pshh !
	dup $16362004 0 SDL_ConvertSurfaceFormat 'psurf !
	SDL_FreeSurface
	0 ( pshh <?
		0 over padr
		over psurf 24 + d@ * psurf 32 + @ +
		pshw dmove
		1+ ) drop
	psurf SDL_FreeSurface
	pclean ;

:ptoobig | surf --
	SDL_FreeSurface
	0 "Open" "Image larger than 2048x2048" uiMsgBox ;

:pload | --
	'pfname IMG_Load
	0? ( drop 0 "Open" "The image could not be loaded" uiMsgBox ; )
	dup 16 + d@ 2048 >? ( drop ptoobig ; ) drop
	dup 20 + d@ 2048 >? ( drop ptoobig ; ) drop
	ploadsurf
	ptexnew puclear
	0 'pfrm ! 0 'pdirty ! 1 'pnamed ! 0 'pgroup !
	pshw pshh >? ( pshw pshh mod 0? ( pshh dup 'pspw ! 'psph ! ) drop ) drop	| horizontal strip
	pchecksize pfit
	pdlgpick ;

:psave | --
	pshw pshh createSurf 'psurf !
	0 ( pshh <?
		dup psurf 24 + d@ * psurf 32 + @ +
		0 pick2 padr
		pshw dmove
		1+ ) drop
	psurf 'pfname IMG_SavePNG
	psurf SDL_FreeSurface
	0 'pdirty ! 1 'pnamed ! ;

|--- actions
:pguard | 'action -- ; ask before losing changes
	pdirty 0? ( drop ex ; ) drop
	0 "Unsaved changes" "Discard the changes of this sheet?" uiConfirm ;

:paskopen | --
	1 'pfile ! 'pfname 1000 1 uiFileAsk ;
:psaveas | --
	2 'pfile ! 'pfname 1000 2 uiFileAsk ;
:psavecur | --
	pnamed 0? ( drop psaveas ; ) drop psave ;
:popen | --
	'paskopen pguard ;

#pnw 128 #pnh 128

:pdlgok | --
	uiDialogClose
	pnw pnh presize ;

:pfootsize | --
	2 uiCols
	'pdlgok "OK" uiBtn
	'uiDialogClose "Cancel" uiBtn
	1 uiCols ;

:pdlgsize | --
	"Width" uiLabel 1 2048 'pnw uiDragi
	"Height" uiLabel 1 2048 'pnh uiDragi
	ui--
	'pfootsize uiDialogFoot ;

:pnew | --
	'pdlgnew pguard ;
:psizedlg | --
	pshw 'pnw ! pshh 'pnh !
	'pdlgsize "Sheet size" 260 0 uiDialog ;

:paddrow | --
	pshh psph + 2048 >? ( drop ; )
	pshw swap presize ;
:paddcol | --
	pshw pspw + 2048 >? ( drop ; )
	pshh presize ;

:pcopy | --
	pclip pfrget pspw 'pclw ! psph 'pclh ! ;

:ppaste | --
	pdrag 1? ( drop ; ) drop
	pclw 0? ( drop ; ) drop
	pedbegin
	0 ( pclh psph min <?
		pfx0 over pfy0 + padr
		over pclw * 2 << pclip +
		pclw pspw min dmove
		1+ ) drop
	pedend ;

:pclearfr | --
	pdrag 1? ( drop ; ) drop
	pedbegin
	0 ( psph <?
		pfx0 over pfy0 + padr 0 pspw dfill
		1+ ) drop
	pedend ;

:pquit | --
	'exit pguard ;

|--- menus
:pmfile
	'pnew "New...  Ctrl+N" uiMItem
	'popen "Open...  Ctrl+O" uiMItem
	'psavecur "Save  Ctrl+S" uiMItem
	'psaveas "Save as..." uiMItem
	uiMSep
	'pquit "Exit  ESC" uiMItem ;

:pmedit
	'pundo1 "Undo  Ctrl+Z" uiMItem
	'predo1 "Redo  Ctrl+Y" uiMItem
	uiMSep
	'pcopy "Copy frame  Ctrl+C" uiMItem
	'ppaste "Paste frame  Ctrl+V" uiMItem
	'pclearfr "Clear frame" uiMItem ;

:pmsheet
	'pdlgpick "Sprite size..." uiMItem
	'psizedlg "Sheet size..." uiMItem
	'paddrow "Add row of frames" uiMItem
	'paddcol "Add column of frames" uiMItem ;

:pmview
	'pfit "Fit" uiMItem
	[ popts 4 xor 'popts ! ; ] "Grid" uiMItem
	'thNext "Next theme" uiMItem ;

|--- canvas
:pfdiv | n d -- q ; floor division
	swap 65536 pick2 * + swap / 65536 - ;

:pzone | x y w h -- state
	uiZoneBox uiState $f and uiBackBox ;

:playout | --
	pcax pcaw pspw pzoom * - 2/ + ppanx + 'pox !
	pcay pcah psph pzoom * - 2/ + ppany + 'poy ! ;

:pmousepix | --
	sdlx pox - pzoom pfdiv 'pmx !
	sdly poy - pzoom pfdiv 'pmy ! ;

:pdofit | --
	pfitreq 0? ( drop ; ) drop
	pcaw 16 - pspw / pcah 16 - psph / min 1 max 64 min 'pzoom !
	0 'ppanx ! 0 'ppany ! 0 'pfitreq ! ;

:psetpc | -- ; stroke color from the button and the tool
	0 'ppc !
	ptool 1 =? ( drop ; ) drop
	pdrag 1 nand? ( drop ; ) drop
	pcol 'ppc ! ;

:ppick | --
	pmx pmy ppxa 0? ( drop ; )
	d@ $ffffffff and $ff000000 nand? ( drop ; ) 'pcol ! ;

:pstrokemove | --
	ptool 2 >=? ( drop pbase pfrput pshape ptexfr ; ) drop
	plpx plpy pmx pmy pline pmx 'plpx ! pmy 'plpy !
	ptexfr ;

:pstrokestart | btn --
	'pdrag ! psetpc
	pmx 'ptx0 ! pmy 'pty0 ! pmx 'plpx ! pmy 'plpy !
	ptool 8 =? ( drop ppick 0 'pdrag ! ; ) drop
	pedbegin
	ptool 7 =? ( drop pmx pmy pflood pedend 0 'pdrag ! ; )
	2 >=? ( drop pshape ptexfr ; )
	drop pmx pmy pplot ptexfr ;

:pdostroke | state --
	pdrag 1? ( nip sdlb and 0? ( drop 0 'pdrag ! pedend ; ) drop pstrokemove ; ) drop
	2 <>? ( drop ; ) drop
	sdlb 1 and? ( drop 1 pstrokestart ; )
	4 and? ( drop 4 pstrokestart ; ) drop ;

:pdopan | state --
	2 =? ( sdlb 2 and 'ppan ! ) drop
	sdlb 2 and ppan and 0? ( drop 0 'ppan ! ; ) drop
	sdlx plmx - 'ppanx +! sdly plmy - 'ppany +! ;

:pdozoom | state -- ; keep the pixel under the mouse
	0? ( drop ; ) drop
	sdlw 0? ( drop ; )
	pzoom + 1 max 64 min				| z
	sdlx dup pox - pick2 pzoom */ -		| z newox
	pcax pcaw pspw pick4 * - 2/ + - 'ppanx !
	sdly dup poy - pick2 pzoom */ -
	pcay pcah psph pick4 * - 2/ + - 'ppany !
	'pzoom ! ;

:pchecker | x y w h -- ; transparent background, only the visible part
	gclipPush
	$909090 color
	pcay ( pcay pcah + <?
		dup pcay - 3 >> 1 and 3 << pcax +
		( pcax pcaw + <?
			dup pick2 8 8 frect
			16 + ) drop
		8 + ) drop
	gclipPop ;

:pblit | frame x y w h -- ; draw a frame of the sheet
	'rdst 12 + d! 'rdst 8 + d! 'rdst 4 + d! 'rdst d!
	dup pcols mod pspw * 'rsrc d!
	pcols / psph * 'rsrc 4 + d!
	pspw 'rsrc 8 + d! psph 'rsrc 12 + d!
	SDLrenderer ptex 'rsrc 'rdst SDL_RenderCopy ;

:pgrid | --
	popts 4 nand? ( drop ; ) drop
	pzoom 6 <? ( drop ; ) drop
	$505058 color
	0 ( pspw <=?
		dup pzoom * pox + poy poy psph pzoom * + 1- lineV
		1+ ) drop
	0 ( psph <=?
		dup pzoom * poy + pox swap pox pspw pzoom * + 1- lineH
		1+ ) drop ;

:pcursor | --
	$ffffff color
	pmx pbsz 2/ - pzoom * pox + pmy pbsz 2/ - pzoom * poy + pbsz pzoom * dup rect ;

:pframeview | state --
	pdofit playout pmousepix
	dup pdozoom dup pdopan
	playout pmousepix
	dup pdostroke
	pox poy pspw pzoom * psph pzoom *
	$707070 color 2over 2over frect
	pchecker
	pfrm pox poy pspw pzoom * psph pzoom * pblit
	pgrid
	$000000 color pox 1- poy 1- pspw pzoom * 2 + psph pzoom * 2 + rect
	1? ( pcursor ) drop ;

:psheetview | state -- ; the whole image, a click selects a frame
	pcax 8 + pcay 8 + pcaw 16 - pcah 16 - psheetdraw
	pspw 'pgw ! psph 'pgh !
	popts 4 and? ( psheetgrid ) drop
	pgroup 1? (
		$ffff00 color
		pfirst ( plast <=? dup pcellbox 1+ ) drop
		) drop
	$ffffff color pfrm pcellbox
	2 <>? ( drop ; ) drop
	pcellhit -? ( drop ; )
	keymd 1 and? ( drop prange ; ) drop
	pgoto 0 'pview ! ;

:pdraw | state --
	pview 1? ( drop psheetview ; ) drop pframeview ;

:pcanvas | --
	'pview 'pviews uiTabs
	uiWinBox							| x y w h
	rot + cy - rh - 'pcah !				| x w
	'pcaw ! 'pcax ! cy 'pcay !
	$26262c color pcax pcay pcaw pcah frect
	pcax pcay pcaw pcah gclipPush
	pcax pcay pcaw pcah pzone pdraw
	gclipPop
	colText pcax 4 + pcay pcah + 2 + txat
	psph pspw pshh pshw pzoom pmy pmx "%d,%d  %dx   sheet %dx%d  sprite %dx%d   " txprint
	pdirty 1? ( "*" txwrite ) drop
	'pfname "%s" txprint ;

|--- palette
#pps #ppx #ppy

:ppalclick | adr --
	sdlb 1 and? ( drop d@ $ff000000 or 'pcol ! ; ) drop
	pcol $ffffff and swap d! ;

:ppalette | --
	cw 8 / 'pps !
	cx 'ppx ! cy 'ppy !
	0 ( 32 <?
		dup 2 << 'ppal + d@			| n c
		dup color
		over 7 and pps * ppx + pick2 3 >> pps * ppy + pps 1- dup frect
		pcol $ffffff and =? ( $ffffff color
			over 7 and pps * ppx + pick2 3 >> pps * ppy + pps 1- dup rect )
		drop 1+ ) drop
	ppx ppy pps 8 * pps 4 * pzone
	2 =? ( sdlx ppx - pps / 0 max 7 min sdly ppy - pps / 0 max 3 min 3 << + 2 << 'ppal + ppalclick )
	drop
	pps 4 * uiAdvH ;

|--- preview and strip
#pbw #pbh

:paspect | box -- ; size of the sprite inside a square box
	pspw psph >=? ( drop dup 'pbw ! psph pspw */ 1 max 'pbh ! ; )
	drop dup 'pbh ! pspw psph */ 1 max 'pbw ! ;

:pprevf | -- f
	pplay 0? ( drop pfrm ; ) drop
	msec pfps * 1000 / plast pfirst - 1+ 1 max mod pfirst + ;

:ppreview | --
	cx cw 128 - 2/ + cy				| x y
	$404040 color 2dup 128 128 frect
	128 paspect
	128 pbh - 2/ + swap 128 pbw - 2/ + swap
	pprevf -rot pbw pbh pblit
	128 uiAdvH ;

#pstx #psty #pstw #psth #pvis

:pthumb | i -- i ; thumbnail of the frame pscr+i
	dup 52 * pstx + 8 +				| i x
	$606068 color
	over pscr + pfrm =? ( $ffffff color ) drop
	dup psty 4 + 42 42 rect
	$404040 color
	dup 1+ psty 5 + 40 40 frect
	40 paspect
	over pscr +						| i x f
	over 1+ 40 pbw - 2/ +			| i x f tx
	psty 5 + 40 pbh - 2/ +			| i x f tx ty
	pbw pbh pblit
	pgroup 1? (						| mark of the animated frames
		pick2 pscr + pfirst >=? ( plast <=? ( $ffff00 color pick2 psty 1+ 42 3 frect ) ) drop
		) drop
	colText psty 48 + txat
	dup pscr + 1+ "%d" txprint ;

:pstrip | --
	uiWinBox 'psth ! 'pstw ! 'psty ! 'pstx !
	pstw 16 - 52 / 1 max 'pvis !
	pfrm pscr min pfrm pvis - 1+ max pcount pvis - min 0 max 'pscr !
	0 ( pvis pcount pscr - min <?
		pthumb 1+ ) drop
	pstx psty pstw psth pzone		| state
	0? ( drop ; )
	sdlw 1? ( pfrm over - pgoto ) drop
	2 <>? ( drop ; ) drop
	sdlx pstx - 8 - -? ( drop ; )
	52 / pscr + pcount >=? ( drop ; ) ppickfr ;

|--- panels
:pleft | --
	uiPanelBg
	"Tool" uiLabelC
	'ptool 'ptools uiRadio
	ui--
	"Brush" 1 16 'pbsz uiSlideriL
	'popts 'poptl uiCheck
	ui--
	"Color" uiLabel
	'pcol uiColorAlphaH
	"Palette (right: store)" uiLabel
	ppalette ;

:pright | --
	uiPanelBg
	"Sprite size" uiLabelC
	2 uiCols
	"Width" uiLabel 1 pshw 'pspw uiDragi
	"Height" uiLabel 1 pshh 'psph uiDragi
	1 uiCols
	pchecksize
	'pdlgpick "Pick on sheet..." uiBtn
	pcount pfrm 1+ "Frame %d/%d" sprint uiLabelC
	ppreview
	'pplay "Play" uiToggle
	"FPS" 1 30 'pfps uiSlideriL
	'pgroup "Play a range" uiToggle
	pgroup 1? (
		pga 1 max pcount min 'pga !
		pgb pga max pcount min 'pgb !
		2 uiCols
		"From" uiLabel 1 pcount 'pga uiDragi
		"To" uiLabel 1 pcount 'pgb uiDragi
		1 uiCols
		) drop
	ui--
	2 uiCols
	'pcopy "Copy" uiBtn 'ppaste "Paste" uiBtn
	'pundo1 "Undo" uiBtn 'predo1 "Redo" uiBtn
	1 uiCols
	'pclearfr "Clear frame" uiBtn
	ui--
	'paddrow "Add row" uiBtn
	'paddcol "Add column" uiBtn ;

|--- keyboard
#pcmod 0
#pstart 1		| ask for the new sheet on the first frame

:pctrlkey | key --
	<z> =? ( pundo1 ) <y> =? ( predo1 )
	<c> =? ( pcopy ) <v> =? ( ppaste )
	<s> =? ( psavecur ) <o> =? ( popen ) <n> =? ( pnew ) drop ;

:ptoolkey | key --
	<b> =? ( 0 'ptool ! ) <e> =? ( 1 'ptool ! ) <l> =? ( 2 'ptool ! )
	<r> =? ( 3 'ptool ! ) <o> =? ( 5 'ptool ! ) <g> =? ( 7 'ptool ! )
	<i> =? ( 8 'ptool ! )
	<le> =? ( pfrm 1- pgoto ) <ri> =? ( pfrm 1+ pgoto ) drop ;

:pkeys | popup key --
	<ctrl> =? ( 1 'pcmod ! ) <ctr2> =? ( 1 'pcmod ! )
	>ctrl< =? ( 0 'pcmod ! ) >ctr2< =? ( 0 'pcmod ! )
	swap 1? ( 2drop ; ) drop
	>esc< =? ( drop 0 'sdlkey ! pquit ; )	| the dialog must not get this ESC
	pcmod 1? ( drop pctrlkey ; ) drop
	ptoolkey ;

:pfiledone | --
	uiFileDone? 0? ( drop ; ) drop
	pfile 1 =? ( drop pload ; ) drop
	'pfname count + 4 - ".png" cmpstr 1? ( ".png" 'pfname strcat ) drop
	psave ;

:main
	$1c1c20 cls
	uiStart
	4 4 uiPad
	pfont txfont
	pchecksize
	rh 8 + uiN
		uiMenuBar
		'pmfile "File" uiMenu
		'pmedit "Edit" uiMenu
		'pmsheet "Sheet" uiMenu
		'pmview "View" uiMenu
		uiMenuEnd
	uiRest
	200 uiO pleft uiRest
	220 uiE pright uiRest
	78 uiS uiPanelBg pstrip uiRest
	pcanvas
	pfiledone
	pstart 1? ( 0 'pstart ! pdlgnew ) drop
	uiPopup? sdlkey pkeys
	uiEnd
	sdlx 'plmx ! sdly 'plmy !
	SDLredraw ;

:
	"PIXED" 1100 720 SDLinitR
	"media/ttf/Roboto-Medium.ttf" 16 txload 'pfont !
	SDLblend
	here 'psheet ! $1000000 'here +!
	here 'pbase ! $1000000 'here +!
	here 'pclip ! $1000000 'here +!
	here 'pfstk ! $1000000 'here +!
	here 'pundo ! $2000000 'here +!
	"png" uiFileFilter
	128 128 pnewsheet
	'main SDLshow
	SDLquit ;
