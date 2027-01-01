| Ss scene editor
| PHREDA 2026
|
| mouse (3d view): left = pick and drag, shift+left = add to selection,
|   right = orbit, middle = pan, wheel = zoom
| keys: space place, tab next, del delete, ins / Ctrl+D duplicate, arrows move,
|   home/end up-down, pgup/pgdn scale, - + sprite, F focus, G preview, 1 2 3 views,
|   WASD QE move camera, Ctrl+N/O/S/Z/Y/C/V/A, ESC deselect / exit
|MEM 32

^r3/lib/rand.r3
^r3/lib/str.r3

^r3/util/varanim.r3
^r3/lib/gui/rimmgl.r3
^r3/lib/gui/rimmwid.r3
^r3/lib/gui/rimmcolor.r3
^r3/lib/gui/rimmfile.r3
^r3/lib/gui/rimmdlg.r3
^r3/lib/gui/rimmmenu.r3
^r3/lib/gui/rimmtheme.r3

^./renderlib.r3
^./ss3d.r3
^./ss3dshadow.r3
^./rlgrid.r3
^./rlforward.r3		| despues de ss3dshadow: misma copia de ss3d

|---------------------- camara
#cam_yaw 0
#cam_pit 0
#camEye -10.0 2.0 0.0
#camTo  0.0 0.0  0.0
#camUp  0.0 1.0  0.0
#camViewUp 0 0 0
#camFor 0 0 0		| hacia atras
#camRig 0 0 0		| derecha

#cosp #sinp #cosw #sinw

:makecam
	cam_yaw sincos 'cosw ! 'sinw !
	cam_pit -0.24 max 0.24 min
	sincos 'cosp ! 'sinp !
	'camTo >a 'camEye >b
	b@+ cosw cosp *. + a!+
	b@+ sinp + a!+
	b@+ sinw cosp *. + a!
	'camFor >a
	cosw neg cosp *. a!+
	sinp neg a!+
	sinw neg cosp *. a!
	'camFor v3Nor
	'camRig >a
	sinw a!+
	0 a!+
	cosw neg a!
	'camRig v3Nor
	'camViewUp >a
	cosw sinp *. neg a!+
	cosp a!+
	sinw sinp *. neg a!
	'camEye 'camTo 'camUp rl_camera ;

|---------------------- rayo del mouse y plano de trabajo
#gaxis 1		| normal del plano: 0 = x (YZ), 1 = y (XZ), 2 = z (XY)
#glevel 0.0

#camForMouse 0 0 0
#raydir 0 0 0
#v3hit 0 0 0
#xdir #ydir

:raymouse | --
	sdlx 2* fix. sw / 1.0 - camAsp *. camFov *. 'xdir !
	sdly 2* fix. sh / 1.0 - camFov *. 'ydir !
	'camForMouse >a
	'camFor @      'camRig @      xdir *. + 'camViewUp @      ydir *. + a!+
	'camFor 8 + @  'camRig 8 + @  xdir *. + 'camViewUp 8 + @  ydir *. + a!+
	'camFor 16 + @ 'camRig 16 + @ xdir *. + 'camViewUp 16 + @ ydir *. + a!
	'camForMouse v3Nor
	'raydir >a
	'camForMouse @ neg a!+
	'camForMouse 8 + @ neg a!+
	'camForMouse 16 + @ neg a! ;

#rg
:rayat | coord -- flag ; corta el rayo con el plano gaxis = coord, punto en v3hit
	'raydir gaxis 3 << + @ 'rg !
	rg abs 655 <? ( 2drop 0 ; ) drop
	'camEye gaxis 3 << + @ - rg /.
	0.5 <? ( drop 0 ; )		| detras o encima de la camara
	dup 'raydir @ *. 'camEye @ + 'v3hit !
	dup 'raydir 8 + @ *. 'camEye 8 + @ + 'v3hit 8 + !
	'raydir 16 + @ *. 'camEye 16 + @ + 'v3hit 16 + !
	1 ;

|---------------------- objetos
| datos que ss3d no guarda: rotacion (3 x 16 bits) y color propio
#obrot * 8192
#ocol * 8192
#cntobjs 0

#sflag * 1024		| 1 byte por objeto: seleccionado
#sel -1				| principal (-1 = ninguno: el panel edita el pincel)
#ldirty 1			| hay que rehacer la lista de objetos

| pincel: con que se colocan los objetos nuevos
#bspr 0
#brot 0
#bsx 2.0 #bsy 2.0 #bsz 2.0
#bcol $ffffff00
#inview 0			| el mouse esta sobre la vista 3d

| panel: lo que muestran los widgets (del seleccionado o del pincel)
#vrx #vry #vrz
#sx 2.0 #sy 2.0 #sz 2.0
#nrosprite 0
#pcol #plast
#opos 0 0 0

#slock 1
#snap 0
#gstep 0.25

:snapg+ | v>=0 -- v'
	gstep 2/ + gstep / gstep * ;
:snapg | v -- v'
	snap 0? ( drop ; ) drop
	-? ( neg snapg+ neg ; )
	snapg+ ;
:snaprot | v -- v' ; al multiplo de 15 grados
	snap 0? ( drop ; ) drop
	$ffff and 24 * 32768 + 16 >> 65536 * 24 / ;
:snap32 | v -- v' ; ss3d guarda la escala en pasos de 1/32
	1024 + 11 >> 1 max 11 << ;
:clampv | v -- v'
	0.125 max 16.0 min ;

:getrot | -- rot
	vrx $ffff and 16 << vry $ffff and or 16 << vrz $ffff and or ;

|---------------------- seleccion
:sel? | i -- f
	'sflag + c@ ;

:clearsel
	'sflag 0 1024 cfill -1 'sel ! 1 'ldirty ! ;

:selone | i --
	clearsel
	-? ( drop ; )
	1 over 'sflag + c! 'sel ! ;

:firstsel | -- i|-1
	0 ( cntobjs <? dup sel? 1? ( drop ; ) drop 1+ ) drop -1 ;

:seltog | i --
	-? ( drop ; )
	1 'ldirty !
	dup sel? 1? ( drop 0 over 'sflag + c! drop firstsel 'sel ! ; ) drop
	1 over 'sflag + c! 'sel ! ;

:selall
	cntobjs 0? ( drop ; ) drop
	0 ( cntobjs <? 1 over 'sflag + c! 1+ ) drop
	0 'sel ! 1 'ldirty ! ;

:nsel | -- n
	0 0 ( cntobjs <? dup sel? rot + swap 1+ ) drop ;

#ew
:eachsel | 'word -- ; word ( i -- )
	'ew !
	0 ( cntobjs <? dup sel? 1? ( over ew ex ) drop 1+ ) drop ;

|---------------------- escribir instancias
:setcolor | i -- ; el seleccionado se tiñe, salvo con un popup abierto
	dup sel? 0? ( drop dup 3 << 'ocol + @ swap ss3dcol ; ) drop
	uiPopup? 1? ( drop dup 3 << 'ocol + @ swap ss3dcol ; ) drop
	$ffa04001 swap ss3dcol ;

:paintall
	0 ( cntobjs <? dup setcolor 1+ ) drop ;

:fixids
	0 ( cntobjs <? dup dup ss3dobj 1+ ) drop
	cntobjs ss3dlen! ;

:setbrush | i -- ; instancia i con el pincel (sin posicion)
	bsx bspr bcol pick3 ss3dcs
	bsx bsy bsz pick3 ss3dscl3
	brot over 3 << 'obrot + !
	brot rxyz>q16 over ss3dqua
	bcol over 3 << 'ocol + !
	dup ss3dobj ;

:copyinst | src dst --
	over 3 << 'obrot + @ over 3 << 'obrot + !
	over 3 << 'ocol + @ over 3 << 'ocol + !
	ss3dcopy ;

:hx | -- x
	gaxis 0? ( drop glevel ; ) drop 'v3hit @ snapg ;
:hy | -- y ; sobre el piso se apoya la base del objeto
	gaxis 1 =? ( drop cntobjs ss3difloor glevel + ; ) drop 'v3hit 8 + @ snapg ;
:hz | -- z
	gaxis 2 =? ( drop glevel ; ) drop 'v3hit 16 + @ snapg ;

:putbrush | i -- i flag ; en la posicion del mouse sobre el plano ( i = cntobjs )
	raymouse
	glevel rayat 0? ( ; ) drop
	dup setbrush
	hx hy hz pick3 ss3dxyz
	1 ;

|---------------------- estado de la escena: el mismo formato para archivo, undo y copiar
| cabecera 4 qwords (magic, cantidad, n3dsprites, 0)
| objeto 9 qwords: spr sx sy sz x y z rot color   (SSC1: 8, sin color)
#SSC1 $31435353
#SSC2 $32435353
#SLOT 73760			| 32 + 1024 * 72

#wp #rp
#t1 #t2 #t3
:out! wp ! 8 'wp +! ;
:in@ rp @ 8 'rp +! ;
:rec3 | a b c --
	't3 ! 't2 ! 't1 ! t1 out! t2 out! t3 out! ;

:recw | i --
	dup ss3dspr@ out!
	dup ss3dscl@ rec3
	dup ss3dxyz@ rec3
	dup 3 << 'obrot + @ out!
	3 << 'ocol + @ out! ;

#lspr #ls1 #ls2 #ls3 #lp1 #lp2 #lp3 #lrot #lcol
#rcells 9

:recread
	in@ n3dsprites 1- min 0 max 'lspr !
	in@ 'ls1 ! in@ 'ls2 ! in@ 'ls3 !
	in@ 'lp1 ! in@ 'lp2 ! in@ 'lp3 !
	in@ 'lrot !
	$ffffff00 'lcol !
	rcells 9 =? ( in@ 'lcol ! ) drop ;

:recput | i -- ; el registro leido en la instancia i
	ls1 lspr lcol pick3 ss3dcs
	ls1 ls2 ls3 pick3 ss3dscl3
	lp1 lp2 lp3 pick3 ss3dxyz
	lrot over 3 << 'obrot + !
	lrot rxyz>q16 over ss3dqua
	lcol over 3 << 'ocol + !
	dup ss3dobj ;

:serialize | adr --
	'wp ! SSC2 out! cntobjs out! n3dsprites out! 0 out!
	0 ( cntobjs <? dup recw 1+ ) drop ;

:deserialize | adr --
	dup @ SSC1 =? ( 8 'rcells ! ) drop
	dup 8 + @ ss3dmax min 'cntobjs !
	32 + 'rp !
	0 ( cntobjs <? recread dup recput 1+ ) drop
	9 'rcells !
	cntobjs ss3dlen!
	1 'ldirty ! ;

:statesize | adr -- bytes
	8 + @ 72 * 32 + ;

:same? | a b -- f
	over statesize over statesize <>? ( 3drop 0 ; )	| a b sa
	3 >> ab[
	rot >a swap >b								| n
	( 1? 1- a@+ b@+ <>? ( 2drop ]ba 0 ; ) drop ) drop
	]ba 1 ;

|---------------------- undo / redo
#undobuf #tmpbuf #savebuf #clipbuf
#ucur 0 #utop 0

:ustate | n -- adr
	SLOT * undobuf + ;

:dirty? | -- f
	ucur ustate savebuf same? 1 xor ;

:advance | -- ; un nivel mas, se pierde el mas viejo si no entra
	ucur 31 <? ( 1+ 'ucur ! ; ) drop
	0 ustate 1 ustate SLOT 31 * cmove ;

:commit | -- ; agrega un nivel si la escena cambio
	tmpbuf serialize
	tmpbuf ucur ustate same? 1? ( drop ; ) drop
	advance
	ucur ustate tmpbuf tmpbuf statesize cmove
	ucur 'utop !
	1 'ldirty ! ;

:history0 | -- ; la escena actual es el punto de partida, sin cambios
	0 'ucur ! 0 'utop !
	0 ustate serialize
	savebuf serialize ;

:ugo | n --
	dup 'ucur ! ustate deserialize clearsel ;

#drag 0
:undo
	drag 1? ( drop ; ) drop
	commit
	ucur 0? ( drop ; ) 1- ugo ;
:redo
	drag 1? ( drop ; ) drop
	ucur utop >=? ( drop ; ) 1+ ugo ;

|---------------------- archivo
#fname * 1024
#pfile 0			| 1 abrir, 2 guardar
#msg * 128
#msgt 0

:say | "text" --
	'msg strcpy msec 4000 + 'msgt ! ;

:newscene
	0 'cntobjs ! 0 ss3dlen! clearsel history0
	0 'fname c! ;

#ldsz
:filecells | -- n|0
	here @ SSC1 =? ( drop 8 ; ) SSC2 =? ( drop 9 ; ) drop 0 ;

:lerr | "text" -- ; sin nombre: Ctrl+S no pisa lo que no se pudo abrir
	0 'fname c! say ;

:loadfile
	'fname filexist 0? ( drop "File not found" lerr ; ) drop
	here 'fname load here - 'ldsz !
	ldsz 32 <? ( drop "Not a scene file" lerr ; ) drop
	filecells 0? ( drop "Not a scene file" lerr ; )
	here 8 + @ * 3 << 32 + ldsz >? ( drop "Truncated scene file" lerr ; ) drop
	here deserialize clearsel history0
	here 16 + @ n3dsprites <>? ( drop "Loaded (made with another sprite set)" say ; ) drop
	cntobjs "Loaded %d objects" sprint say ;

:written? | -- f ; el archivo tiene lo que hay en tmpbuf
	here 'fname load here -
	tmpbuf statesize <>? ( drop 0 ; ) drop
	here tmpbuf same? ;

:savefile
	tmpbuf serialize
	tmpbuf tmpbuf statesize 'fname save
	written? 0? ( drop "Cannot save the file" say ; ) drop
	commit
	savebuf tmpbuf tmpbuf statesize cmove
	cntobjs "Saved %d objects" sprint say ;

:askopen 1 'pfile ! 'fname 1000 1 uiFileAsk ;
:saveas 2 'pfile ! 'fname 1000 2 uiFileAsk ;
:savescene
	'fname c@ 0? ( drop saveas ; ) drop savefile ;

:guard | 'action -- ; pregunta antes de perder cambios
	commit
	dirty? 0? ( drop ex ; ) drop
	0 "Unsaved changes" "Discard the changes of this scene?" uiConfirm ;

:mnew 'newscene guard ;
:mopen 'askopen guard ;
:mexit 'exit guard ;

:filedone
	uiFileDone? 0? ( drop ; ) drop
	pfile 1 =? ( drop loadfile ; ) drop
	'fname count + 4 - ".ssc" cmpstr 0? ( drop savefile ; ) drop
	".ssc" 'fname strcat
	'fname filexist 0? ( drop savefile ; ) drop
	'savefile [ 0 'fname c! ; ] "Overwrite" "The file already exists. Replace it?" uiConfirm ;

|---------------------- operaciones
:delsel
	drag 1? ( drop ; ) drop
	nsel 0? ( drop ; ) drop
	0 0 ( cntobjs <?				| j i
		dup sel? 0? ( drop 2dup swap copyinst swap 1+ swap 0 )
		drop 1+ ) drop
	'cntobjs !
	fixids clearsel ;

#n0 #dupw
:dupsel
	drag 1? ( drop ; ) drop
	sel -? ( drop ; )
	dup ss3dscl@ 2drop swap ss3dspr@ ss3dLX * 0.01 *. 'dupw !
	cntobjs 'n0 !
	0 ( n0 <?
		dup sel? 1? (
			cntobjs ss3dmax <? (
				pick2 over copyinst
				dup ss3dxyz@ rot dupw + snapg -rot pick3 ss3dxyz
				1 'cntobjs +! )
			drop )
		drop 1+ ) drop
	fixids
	cntobjs n0 <=? ( drop ; ) drop
	clearsel
	n0 ( cntobjs <? 1 over 'sflag + c! 1+ ) drop
	n0 'sel ! ;

:copysel
	sel -? ( drop ; ) drop
	clipbuf 'wp ! SSC2 out! nsel out! n3dsprites out! 0 out!
	sel recw			| el principal primero: es la referencia al pegar
	0 ( cntobjs <?
		dup sel <>? ( dup sel? 1? ( over recw ) drop ) drop
		1+ ) drop
	nsel "Copied %d objects" sprint say ;

#ox #oy #oz
:pastesel
	drag 1? ( drop ; ) drop
	clipbuf @ 0? ( drop ; ) drop
	gstep 'ox ! 0 'oy ! 0 'oz !
	inview 1? (
		raymouse glevel rayat 1? (
			'v3hit @ snapg clipbuf 64 + @ - 'ox !
			'v3hit 8 + @ snapg clipbuf 72 + @ - 'oy !
			'v3hit 16 + @ snapg clipbuf 80 + @ - 'oz !
			gaxis 1 =? ( 0 'oy ! ) drop
			) drop
		) drop
	clearsel
	clipbuf 32 + 'rp !
	clipbuf 8 + @					| n
	( 1? 1-
		cntobjs ss3dmax <? (
			recread
			ox 'lp1 +! oy 'lp2 +! oz 'lp3 +!
			dup recput
			1 over 'sflag + c!
			sel -? ( over 'sel ! ) drop
			1 'cntobjs +! )
		drop ) drop
	cntobjs ss3dlen! fixids ;

:addobj
	inview 0? ( drop ; ) drop
	cntobjs ss3dmax >=? ( drop ; ) putbrush 0? ( 2drop ; ) drop
	selone
	1 'cntobjs +!
	cntobjs ss3dlen! ;

:selnext
	cntobjs 0? ( drop ; ) drop
	sel 1+ cntobjs mod selone ;

|--- aplicar una propiedad del panel al pincel o a la seleccion
:apspr | i --
	dup ss3dscl@ 'ls3 ! 'ls2 ! 'ls1 !
	ls1 nrosprite pick2 3 << 'ocol + @ pick3 ss3dcs
	ls1 ls2 ls3 pick3 ss3dscl3 drop ;
:apscl | i --
	sx sy sz pick3 ss3dscl3 drop ;
:aprot | i --
	getrot over 3 << 'obrot + !
	getrot rxyz>q16 swap ss3dqua ;
:apcol | i --
	3 << 'ocol + pcol swap ! ;

:chspr
	nrosprite 0 max n3dsprites 1- min 'nrosprite !
	sel -? ( drop nrosprite 'bspr ! ; ) drop
	'apspr eachsel 1 'ldirty ! ;
:chscl
	sx clampv snap32 'sx ! sy clampv snap32 'sy ! sz clampv snap32 'sz !
	sel -? ( drop sx 'bsx ! sy 'bsy ! sz 'bsz ! ; ) drop
	'apscl eachsel ;
:chrot
	vrx snaprot 'vrx ! vry snaprot 'vry ! vrz snaprot 'vrz !
	sel -? ( drop getrot 'brot ! ; ) drop
	'aprot eachsel ;
:chcol
	sel -? ( drop pcol 'bcol ! ; ) drop
	'apcol eachsel ;

:chgx slock 1? ( sx dup 'sy ! 'sz ! ) drop chscl ;
:chgy slock 1? ( sy dup 'sx ! 'sz ! ) drop chscl ;
:chgz slock 1? ( sz dup 'sx ! 'sy ! ) drop chscl ;
:scalek | k -- ; multiplica la escala (mantiene las proporciones)
	dup sx *. 'sx ! dup sy *. 'sy ! sz *. 'sz ! chscl ;
:scalex2 2.0 scalek ;
:scalehalf 0.5 scalek ;
:scale1 1.0 dup dup 'sz ! 'sy ! 'sx ! chscl ;

:loadpanel | -- ; el panel refleja la seleccion o el pincel
	pcol plast <>? ( chcol ) drop		| cambiado por el selector de color
	sel -? ( drop
		bspr 'nrosprite !
		bsx 'sx ! bsy 'sy ! bsz 'sz !
		brot dup 32 >> $ffff and 'vrx ! dup 16 >> $ffff and 'vry ! $ffff and 'vrz !
		bcol dup 'pcol ! 'plast ! ; )
	dup ss3dxyz@ 'opos 16 + ! 'opos 8 + ! 'opos !
	dup ss3dspr@ 'nrosprite !
	dup ss3dscl@ 'sz ! 'sy ! 'sx !
	dup 3 << 'obrot + @ dup 32 >> $ffff and 'vrx ! dup 16 >> $ffff and 'vry ! $ffff and 'vrz !
	3 << 'ocol + @ dup 'pcol ! 'plast ! ;

|--- mover
#dx #dy #dz
:apmove | i --
	dup ss3dxyz@			| i x y z
	dz + swap dy + swap rot dx + -rot
	pick3 ss3dxyz drop ;

:moveto | x y z -- ; lleva el principal a x y z, el resto se mueve igual
	sel -? ( 4drop ; )
	ss3dxyz@ 'dz ! 'dy ! 'dx !
	dz - 'dz ! dy - 'dy ! dx - 'dx !
	'apmove eachsel ;

:nd | p d -- p'
	0? ( drop ; ) + snapg ;

#nx #ny #nz
:nudge | dx dy dz --
	sel -? ( 4drop ; ) drop 'nz ! 'ny ! 'nx !
	sel ss3dxyz@				| x y z
	nz nd rot nx nd rot ny nd rot
	moveto ;

:movx opos snapg 'opos 8 + @ 'opos 16 + @ moveto ;
:movy 'opos @ 'opos 8 + @ snapg 'opos 16 + @ moveto ;
:movz 'opos @ 'opos 8 + @ 'opos 16 + @ snapg moveto ;

|---------------------- arrastre
#doff 0 0 0
#keepg

:getpos | -- ; posicion del principal en opos
	sel ss3dxyz@ 'opos 16 + ! 'opos 8 + ! 'opos ! ;

:planehit | -- flag ; el plano de trabajo por el objeto principal
	sel -? ( drop 0 ; ) drop
	getpos
	'opos gaxis 3 << + @ rayat ;

:dragbegin
	0 'drag !
	planehit 0? ( drop ; ) drop
	sel ss3dxyz@
	'v3hit 16 + @ - 'doff 16 + !
	'v3hit 8 + @ - 'doff 8 + !
	'v3hit @ - 'doff !
	1 'drag ! ;

:dragmouse
	drag 0? ( drop ; ) drop
	sdlb 1 nand? ( drop 0 'drag ! ; ) drop
	raymouse
	planehit 0? ( drop ; ) drop
	'opos gaxis 3 << + @ 'keepg !
	'v3hit @ 'doff @ + snapg 'opos !
	'v3hit 8 + @ 'doff 8 + @ + snapg 'opos 8 + !
	'v3hit 16 + @ 'doff 16 + @ + snapg 'opos 16 + !
	keepg 'opos gaxis 3 << + !
	'opos @ 'opos 8 + @ 'opos 16 + @ moveto ;

|---------------------- camara: orbita, paneo, foco
#pivot 0 0 0
#oa #ob #oc
#ox0 #oy0 #oz0

:dot | 'v -- n ; producto con (ox0 oy0 oz0)
	@+ ox0 *. swap @+ oy0 *. swap @ oz0 *. + + ;

:setpivot
	sel +? ( ss3dxyz@ 'pivot 16 + ! 'pivot 8 + ! 'pivot ! ; ) drop
	'camEye @ 'camFor @ 10 * - 'pivot !
	'camEye 8 + @ 'camFor 8 + @ 10 * - 'pivot 8 + !
	'camEye 16 + @ 'camFor 16 + @ 10 * - 'pivot 16 + ! ;

:orbit | dyaw dpit -- ; gira la camara entera alrededor de pivot
	'camEye @ 'pivot @ - 'ox0 !
	'camEye 8 + @ 'pivot 8 + @ - 'oy0 !
	'camEye 16 + @ 'pivot 16 + @ - 'oz0 !
	'camRig dot 'oa ! 'camViewUp dot 'ob ! 'camFor dot 'oc !
	cam_pit + -0.24 max 0.24 min 'cam_pit !
	'cam_yaw +!
	makecam
	'pivot @ 'camRig @ oa *. + 'camViewUp @ ob *. + 'camFor @ oc *. + 'camEye !
	'pivot 8 + @ 'camRig 8 + @ oa *. + 'camViewUp 8 + @ ob *. + 'camFor 8 + @ oc *. + 'camEye 8 + !
	'pivot 16 + @ 'camRig 16 + @ oa *. + 'camViewUp 16 + @ ob *. + 'camFor 16 + @ oc *. + 'camEye 16 + !
	makecam ;

:pan | dx dy --
	'ob ! 'oa !
	'camEye >a
	a@ 'camRig @ oa *. + 'camViewUp @ ob *. + a!+
	a@ 'camRig 8 + @ oa *. + 'camViewUp 8 + @ ob *. + a!+
	a@ 'camRig 16 + @ oa *. + 'camViewUp 16 + @ ob *. + a!
	makecam ;

:focus
	sel -? ( drop "Nothing selected" say ; )
	ss3dxyz@
	'camFor 16 + @ 8 * + 'camEye 16 + !
	'camFor 8 + @ 8 * + 'camEye 8 + !
	'camFor @ 8 * + 'camEye !
	makecam ;

:camVelMove | ve 'v3 -- ve
	over 2dup
	'camEye -rot v3+*
	'camTo  -rot v3+*
	makecam ;

#va #vl #vu
:keycam
	va 1? ( 'camFor camVelMove ) drop
	vl 1? ( 'camRig camVelMove ) drop
	vu 1? ( 'camUp camVelMove ) drop ;

:viewto | yaw pit x y z --
	'camEye 16 + @ swap 'camEye 16 + swap rot 21 1.0 0 +vanim
	'camEye 8 + @ swap 'camEye 8 + swap rot 21 1.0 0 +vanim
	'camEye @ swap 'camEye swap rot 21 1.0 0 +vanim
	cam_pit swap 'cam_pit swap rot 21 1.0 0 +vanim
	cam_yaw over - 32768 + $ffff and 32768 - over + 'cam_yaw !	| giro corto
	cam_yaw swap 'cam_yaw swap rot 21 1.0 0 +vanim ;

:totop 0 -0.25 0.0 12.0 0.0 viewto ;
:tofront 0 0 -10.0 2.0 0.0 viewto ;
:toside -0.25 0 0.0 2.0 10.0 viewto ;

|---------------------- mouse en la vista 3d
#xp #yp

:pickmouse
	raymouse
	'camEye 'raydir cntobjs ss3dpick
	keymd 1 and? ( drop seltog ; ) drop
	-? ( selone ; )
	dup sel? 0? ( drop selone dragbegin ; ) drop
	'sel ! 1 'ldirty !
	dragbegin ;

:dnmouse
	sdlx 'xp ! sdly 'yp !
	sdlb 4 =? ( drop setpivot ; )
	2 =? ( drop ; )
	drop pickmouse ;

:movemouse
	sdlb 4 and? ( drop sdlx xp - 0.001 * sdly yp - -0.001 * orbit sdlx 'xp ! sdly 'yp ! ; )
	2 and? ( drop sdlx xp - 0.012 * sdly yp - 0.012 * pan sdlx 'xp ! sdly 'yp ! ; )
	drop dragmouse ;

:viewmouse
	0 'inview !
	sdlb 1 nand? ( 0 'drag ! ) drop
	immMouse
	0? ( drop ; )
	1 'inview !
	1 =? ( sdlw 1? ( -0.4 * 'camFor camVelMove ) drop )
	2 =? ( dnmouse )
	3 =? ( movemouse )
	drop ;

|---------------------- sol
#sun_az 0.625
#sun_el 0.237
#shadowon 1
#shadowlast 1
#azdeg #eldeg

:setsun
	sun_el 0.01 max 0.25 min 'sun_el !
	sun_el cos sun_az cos *.
	sun_el sin
	sun_el cos sun_az sin *.
	1.0 1.0 1.0 1.0 ss3dsun ;

:light
	0.2
	1.0 1.0 1.0
	'camEye >a
	a@+ a@+ 1.0 + a@
	rl_point_light ;

|---------------------- barra de menu
:mundo undo ;
:mhelp
	"Left: pick / drag    Shift+click: multi select" uiLabel
	"Right: orbit    Middle: pan    Wheel: zoom" uiLabel
	"Space: place    Tab: next    Del: delete" uiLabel
	"Ins or Ctrl+D: duplicate    Arrows, Home/End: move" uiLabel
	"PgUp/PgDn: scale    - +: sprite" uiLabel
	"F: focus    G: preview    1 2 3: views" uiLabel
	"WASD QE: camera    ESC: deselect / exit" uiLabel
	ui--
	[ 'uiDialogClose "OK" uiBtn ; ] uiDialogFoot ;
:help 'mhelp "Controls" 520 0 uiDialog ;

#thumbs 1
#preview 0

:menufile
	'mnew "New        Ctrl+N" uiMItem
	'mopen "Open...    Ctrl+O" uiMItem
	'savescene "Save       Ctrl+S" uiMItem
	'saveas "Save as..." uiMItem
	uiMSep
	'mexit "Exit" uiMItem ;
:menuedit
	'undo "Undo       Ctrl+Z" uiMItem
	'redo "Redo       Ctrl+Y" uiMItem
	uiMSep
	'copysel "Copy       Ctrl+C" uiMItem
	'pastesel "Paste      Ctrl+V" uiMItem
	'dupsel "Duplicate  Ctrl+D" uiMItem
	'delsel "Delete     Del" uiMItem
	uiMSep
	'selall "Select all Ctrl+A" uiMItem
	'clearsel "Deselect   ESC" uiMItem ;
:menuview
	'totop "Top    1" uiMItem
	'tofront "Front  2" uiMItem
	'toside "Side   3" uiMItem
	'focus "Focus selection  F" uiMItem
	uiMSep
	[ preview 1 xor 'preview ! ; ] "Placement preview  G" uiMItem
	'thNext "Next theme" uiMItem ;
:menuhelp
	'help "Controls" uiMItem ;

:topbar
	uiPanelBg
	uiMenuBar
	'menufile "File" uiMenu
	'menuedit "Edit" uiMenu
	'menuview "View" uiMenu
	'menuhelp "Help" uiMenu
	uiMenuEnd ;

|---------------------- panel izquierdo: sprites y objetos
#TH 48
#tleft "Thumbnails" "Names" 0
#tplane "YZ" "XZ" "XY" 0
#stab 0
#spage 0
#npage 1
#thx #thy #thw			| origen y celda de la grilla de miniaturas
#thon 0
#lsv 0 0
#lov 0 0
#objtxt				| nombres de los objetos para la lista

:lfmt | sel -- "fmt"
	0? ( drop "  %d  %s" ; ) drop "* %d  %s" ;

:buildlist
	ldirty 0? ( drop ; ) drop
	0 'ldirty !
	objtxt
	0 ( cntobjs <?					| adr i
		dup ss3dspr@ ssnameid
		over 1+
		pick2 sel? lfmt sprint						| adr i str
		rot strcpyl swap
		1+ ) drop
	0 swap c! ;

:nrows | -- n
	6 ;

:thumbcell | n -- ; n = casilla visible
	dup spage nrows 4 * * +			| n spr
	n3dsprites >=? ( 2drop ; )
	nrosprite =? ( uiPopup? 0? ( drop colFill
		over 3 and thw * thx + 1+ pick2 2 >> thw * thy + 1+ thw 2 - dup frect 0 ) drop )
	2drop ;

:gridclick
	sdlx thx - thw / 0 max 3 min
	sdly thy - thw / 0 max nrows 1- min 4 * +
	spage nrows 4 * * +
	n3dsprites >=? ( drop ; )
	'nrosprite ! chspr ;

:pgprev spage 1- 0 max 'spage ! ;
:pgnext spage 1+ npage 1- min 'spage ! ;

:thumbgrid
	n3dsprites nrows 4 * 1- + nrows 4 * / 'npage !
	cw 4 / 'thw !
	cx 'thx ! cy 'thy !
	1 'thon !
	0 ( nrows 4 * <? dup thumbcell 1+ ) drop
	thx thy thw 4 * thw nrows * uiZoneBox
	'gridclick uiDwn
	uiBackBox
	thw nrows * uiAdvH
	3 uiCols
	'pgprev "<" uiBtn
	npage spage 1+ "%d / %d" sprint uiLabelC
	'pgnext ">" uiBtn
	1 uiCols ;

:namelist
	nrosprite 'lsv !
	'lsv 12 ss3names uiList
	lsv nrosprite <>? ( 'nrosprite ! chspr ; ) drop ;

:clicklist
	keymd 1 and? ( drop lov seltog ; ) drop
	lov selone ;

:leftpanel
	uiPanelBg
	'stab 'tleft uiTabs
	stab 0? ( thumbgrid ) 1 =? ( namelist ) drop
	nrosprite ssnameid uiLabelC
	ui--
	cntobjs "Scene: %d objects" sprint uiLabelC
	buildlist
	cntobjs 0? ( drop "(empty - press Space)" uiLabelC ; ) drop
	sel 'lov !
	'lov fy fh + cy - rh / 1- 3 max objtxt uiList
	lov sel <>? ( drop clicklist ; ) drop ;

|---------------------- panel derecho
#s1 1 #s2 1 #s3 1 #s4 1 #s5 1 #s6 0
#vscr 0 0

:target | -- "text"
	sel -? ( drop "Brush (new objects)" ; ) drop
	nsel 1 >? ( "%d objects selected" sprint ; ) drop
	sel 1+ "Object %d" sprint ;

:secpos
	0.2 uiProps
	"x" uiLabel -100.0 100.0 'opos uiDragf uiEx? 1? ( movx ) drop
	"y" uiLabel -100.0 100.0 'opos 8 + uiDragf uiEx? 1? ( movy ) drop
	"z" uiLabel -100.0 100.0 'opos 16 + uiDragf uiEx? 1? ( movz ) drop
	1 uiCols ;

#degx #degy #degz
:t2d 360 * 32768 + 16 >> ;
:d2t 16 << 360 / ;
:secrot
	vrx t2d 'degx ! vry t2d 'degy ! vrz t2d 'degz !
	0.2 uiProps
	"x" uiLabel 0 360 'degx uiDragi uiEx? 1? ( degx d2t 'vrx ! chrot ) drop
	"y" uiLabel 0 360 'degy uiDragi uiEx? 1? ( degy d2t 'vry ! chrot ) drop
	"z" uiLabel 0 360 'degz uiDragi uiEx? 1? ( degz d2t 'vrz ! chrot ) drop
	1 uiCols ;

:secscale
	0.2 uiProps
	"x" uiLabel 0.125 16.0 'sx uiDragf uiEx? 1? ( chgx ) drop
	"y" uiLabel 0.125 16.0 'sy uiDragf uiEx? 1? ( chgy ) drop
	"z" uiLabel 0.125 16.0 'sz uiDragf uiEx? 1? ( chgz ) drop
	1 uiCols
	'slock "Uniform" uiSwitch
	3 uiCols
	'scalex2 "x2" uiBtn
	'scalehalf "/2" uiBtn
	'scale1 "1:1" uiBtn
	1 uiCols ;

:secsnap
	'snap "Snap (grid / 15 deg)" uiSwitch
	0.45 uiProps
	"Grid step" uiLabel 0.0625 2.0 'gstep uiDragf uiEx? 1? ( gstep 2048 + 12 >> 1 max 12 << 'gstep ! ) drop
	"Level" uiLabel -20.0 20.0 'glevel uiDragf uiEx? 1? ( glevel snapg 'glevel ! ) drop
	1 uiCols
	"Work plane" uiLabel
	'gaxis 'tplane uiTabs
	'preview "Placement preview (G)" uiSwitch ;

:seclight
	'shadowon "Shadows" uiSwitch
	'rl_ao_on "Ambient occlusion" uiSwitch
	sun_az t2d 'azdeg ! sun_el t2d 'eldeg !
	0.45 uiProps
	"Sun azimuth" uiLabel 0 360 'azdeg uiDragi uiEx? 1? ( azdeg d2t 'sun_az ! setsun ) drop
	"Sun height" uiLabel 4 90 'eldeg uiDragi uiEx? 1? ( eldeg d2t 'sun_el ! setsun ) drop
	1 uiCols ;

:actions
	2 uiCols
	'undo "Undo" uiBtn "Ctrl+Z" uiTooltip
	'redo "Redo" uiBtn "Ctrl+Y" uiTooltip
	'dupsel "Duplicate" uiBtn "Ins or Ctrl+D" uiTooltip
	stDang 'delsel "Delete" uiBtn "Del" uiTooltip stTheme
	1 uiCols ;

:rightpanel
	uiPanelBg
	'vscr fh flpady 2* - uiScroll
	target uiLabelC
	actions
	sel +? ( 's1 "POSITION" uiSection 1? ( secpos ) drop ) drop
	's2 "ROTATION (deg)" uiSection 1? ( secrot ) drop
	's3 "SCALE" uiSection 1? ( secscale ) drop
	's4 "COLOR / MATERIAL" uiSection 1? ( 'pcol uiColorMatH ) drop
	's5 "SNAP / PLANE" uiSection 1? ( secsnap ) drop
	's6 "LIGHT" uiSection 1? ( seclight ) drop
	uiEndScroll
	uiRest ;

|---------------------- barra de estado
:planename | -- "text"
	gaxis 0? ( drop "YZ" ; ) 1 =? ( drop "XZ" ; ) drop "XY" ;

:docname | -- "name"
	'fname c@ 0? ( drop "(untitled)" ; ) drop 'fname ;

:onoff | f -- "text"
	0? ( drop "off" ; ) drop "on" ;
:star | f -- "text"
	0? ( drop "" ; ) drop "*" ;

:statusbar
	uiPanelBg
	msec msgt <? ( drop 'msg uiLabel ; ) drop
	snap onoff
	planename ss3dmax cntobjs nsel
	docname
	dirty? star
	swap
	"%s%s   |   selected %d   |   objects %d/%d   |   plane %s   |   snap %s   |   Help > Controls" sprint
	uiLabel ;

|---------------------- teclado
#spcdn 0

:ctrlkeys | key --
	<n> =? ( mnew ) <o> =? ( mopen ) <s> =? ( savescene )
	<z> =? ( undo ) <y> =? ( redo )
	<c> =? ( copysel ) <v> =? ( pastesel )
	<d> =? ( dupsel ) <a> =? ( selall )
	drop ;

:escape
	sel +? ( drop clearsel ; ) drop
	0 'sdlkey !		| el dialogo no debe recibir este ESC
	mexit ;

:plainkeys | key --
	>esc< =? ( escape )
	<w> =? ( -0.05 'va ! ) <s> =? ( 0.05 'va ! )
	<a> =? ( 0.04 'vl ! ) <d> =? ( -0.04 'vl ! )
	<q> =? ( 0.04 'vu ! ) <e> =? ( -0.04 'vu ! )
	<spc> =? ( spcdn 0? ( addobj ) drop 1 'spcdn ! )
	<tab> =? ( selnext )
	<ins> =? ( dupsel ) <del> =? ( delsel )
	<f> =? ( focus )
	<g> =? ( preview 1 xor 'preview ! )
	<1> =? ( totop ) <2> =? ( tofront ) <3> =? ( toside )
	<le> =? ( gstep neg 0 0 nudge ) <ri> =? ( gstep 0 0 nudge )
	<up> =? ( 0 0 gstep neg nudge ) <dn> =? ( 0 0 gstep nudge )
	<home> =? ( 0 gstep 0 nudge ) <end> =? ( 0 gstep neg 0 nudge )
	<pgup> =? ( 1.25 scalek ) <pgdn> =? ( 0.8 scalek )
	<-> =? ( nrosprite 1- 'nrosprite ! chspr ) <+> =? ( nrosprite 1+ 'nrosprite ! chspr )
	drop ;

:keys | popup --
	sdlkey
	>w< =? ( 0 'va ! ) >s< =? ( 0 'va ! )
	>a< =? ( 0 'vl ! ) >d< =? ( 0 'vl ! )
	>q< =? ( 0 'vu ! ) >e< =? ( 0 'vu ! )
	>spc< =? ( 0 'spcdn ! )
	swap 1? ( 2drop 0 'va ! 0 'vl ! 0 'vu ! ; ) drop
	keymd 2 and? ( drop ctrlkeys ; ) drop
	plainkeys ;

|---------------------- cuadro
:interface
	loadpanel
	0 'thon !
	uiFull
	rh 8 + uiN topbar uiRest
	rh 8 + uiS statusbar uiRest
	| la vista va antes que los paneles: su id de gui no debe cambiar con la
	| seleccion, si no el boton apretado queda tomado y el mouse no responde
	fx 230 + fy fw 480 - fh immBox
	viewmouse
	loadpanel			| por si cambio la seleccion
	230 uiO leftpanel uiRest
	250 uiE rightpanel uiRest ;

:thumbdraw | n --
	dup spage nrows 4 * * +
	n3dsprites >=? ( 2drop ; )
	dup ss3dLX 0? ( 3drop ; ) drop
	$2000 fwd_preview
	dup 3 and thw * thx + thw TH - 2/ +
	swap 2 >> thw * thy + thw TH - 2/ +
	sh swap - TH - fwd_show ;

:drawthumbs
	thon 0? ( drop ; ) drop
	uiPopup? 1? ( drop ; ) drop
	0 ( nrows 4 * <? dup thumbdraw 1+ ) drop ;

:hud
	fini
	uiStart 4 4 uiPad immFull
	interface
	filedone
	uiPopup? keys
	uiEnd
	keycam
	fend
	sdlb 0? ( uiPopup? 0? ( commit ) drop ) drop ;

:ghost | -- ; vista previa de lo que se va a colocar
	preview 0? ( drop ; ) drop
	inview 0? ( drop ; ) drop
	drag 1? ( drop ; ) drop
	cntobjs ss3dmax >=? ( drop ; )
	putbrush 0? ( 2drop ; ) drop
	1+ ss3dlen! ;

:main
	vupdate
	makecam
	cntobjs ss3dlen!
	ghost
	paintall
	shadowon shadowlast <>? ( dup 'shadowlast ! dup ss3dshadow! ) drop
	rl_frame_begin
	SS3Ddraw
	gaxis 1 =? ( 0 glevel rl_grid_plane )
	2 =? ( 1 glevel rl_grid_plane )
	0? ( 2 glevel rl_grid_plane )
	drop
	draw_grid
	light
	rl_frame_end
	hud
	drawthumbs
	GLUpdate ;

:load3d
	"media/ssv/dino"
	dup 1024 ss3dload
	ss3loadnames ;

:viewresize
	sw sh rl_resizewin
	fixFontResize ;

: | <<<<<<<< Boot
	"Scene r3dv"
	1280 800 GLini
	GLInfo
	$fff vaini
	glgfx
	"media/ttf/VictorMono-Bold.ttf" 16 txload txfont
	load3d
	rl_init
	1 rl_grid_init
	2048 ss3dshadowini
	1 TH fwd_init			| solo el preview, para las miniaturas
	1 ss3dshadowauto

	here 'undobuf ! SLOT 32 * 'here +!
	here 'tmpbuf ! SLOT 'here +!
	here 'savebuf ! SLOT 'here +!
	here 'clipbuf ! SLOT 'here +!
	here 'objtxt ! $10000 'here +!
	0 clipbuf !
	"ssc" uiFileFilter

	'viewresize SDLeventR
	setsun
	shadowon ss3dshadow!
	bcol dup 'pcol ! 'plast !
	newscene
	makecam
	tofront

	'main SDLshow

	rl_grid_free
	ss3dshadowend
	rl_shutdown
	SS3Dshutdown
	GLend
	;
