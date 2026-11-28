|MEM 64
| ssmedit r3dv - editor de multi3dsprite (.ssm): nodos, huesos, poses y clips
| PHREDA 2026
|
| Organizado como 3dssed.r3, con la interfaz de voxed.r3 (paneles conmutables, atajos, archivos).
| Carga un .ssv (sprites) y un .ssm. Cada nodo = un sprite del .ssv (o un hueso sin voxeles) con padre,
| posicion (voxeles), rotacion y escala LOCALES al padre. Marcadores en el origen de cada nodo
| (celeste; rojo = seleccionado).
|
| MOUSE   boton derecho (arrastrar) = orbitar | boton medio (arrastrar) = desplazar | rueda = zoom
|         clic izquierdo = seleccionar nodo (sprite o marcador) | arrastrar = mover el nodo en el plano
|         de trabajo (X / Y / Z); con snap se redondea a la grilla
| TECLAS  W S = zoom, A D Q E = desplazar | F = centrar en el nodo | TAB nodo siguiente
|         ESPACIO agregar nodo bajo el mouse | INS duplicar | SUPR borrar hoja
|         flechas / INICIO FIN = empujar x y z | RE PAG AV PAG = escala
|         F1 nodos | F2 anim | F3 vista | F4 archivo | F5 grabar slot | F9 cargar slot
|         Ctrl+S grabar | Ctrl+O abrir | Ctrl+N nuevo | ESC sale (pregunta si hay cambios)
| ARCHIVO "Grabar como" / "Abrir": dialogos de rimm; al grabar el anterior queda en .bak.
|         Slot rapido: media/ssv/edit<n>.ssm
| POSES Y CLIPS  "editar pose": los valores editan la pose actual en vez del armado del nodo.
|         clip = keys (pose, ms) con loop; "ver clip" / "reproducir" previsualizan.

^r3/lib/rand.r3
^r3/lib/mem.r3
^r3/lib/str.r3

^r3/util/varanim.r3
^r3/rimm/rimmgl.r3
^r3/rimm/rimmwid.r3
^r3/rimm/rimmfile.r3

^./renderlib.r3
^./rlshapes.r3
^./ss3d.r3
^./ss3dshadow.r3
^./ssmodel.r3
^./rlgrid.r3

#SSVFILE "media/ssv/vox"

|----------------------
| Camara orbital alrededor de tgt (derecho = orbitar, medio = desplazar, rueda = zoom)
#cam_yaw  0
#cam_pit  0
#cdist 4.5
#tgt 0.0 1.5 0.0
#camEye 0 0 0
#camTo  0.0 1.5  0.0
#camUp  0.0 1.0 0.0
#camFor 0 0 0
#camRig 0 0 0
#camViewUp 0 0 0

#cp #sp #cy #sy

:makecam
	cam_yaw sincos 'cy ! 'sy !
	cam_pit -0.24 max 0.24 min
	sincos 'cp ! 'sp !
	'camFor >a
	cy neg cp *. a!+
	sp neg a!+
	sy neg cp *. a!
	'camFor v3Nor
	'camRig >a
	sy a!+
	0 a!+
	cy neg a!+
	'camRig v3Nor
	'camViewUp >a
	cy sp *. neg a!+
	cp a!+
	sy sp *. neg a!
	'camTo >a 'tgt >b
	b@+ a!+ b@+ a!+ b@ a!
	'camEye >a 'tgt >b
	b@+ cy cp *. cdist *. - a!+
	b@+ sp cdist *. - a!+
	b@ sy cp *. cdist *. - a!
	'camEye 'camTo 'camUp rl_camera ;

#xp #yp
:movecam
	sdlb 4 <>? ( drop ; ) drop
	sdlx dup xp - 0.002 *
	'cam_yaw +! 'xp !
	sdly dup yp - -0.002 *
	cam_pit + -0.24 max 0.24 min 'cam_pit ! 'yp !
	makecam ;

:panmouse
	sdlb 2 <>? ( drop ; ) drop
	sdlx dup xp - 0.0015 * cdist *. 'tgt 'camRig pick2 v3+* drop 'xp !
	sdly dup yp - 0.0015 * cdist *. 'tgt 'camViewUp pick2 v3+* drop 'yp !
	makecam ;

:zoomk | f --		; cdist *= f
	cdist swap *. 0.3 max 40.0 min 'cdist ! makecam ;

:wheelcam
	SDLw 0? ( drop ; ) 0.1 * 1.0 swap - zoomk ;

#va #vl #vu
:keycam
	va 1? ( 1.0 va + zoomk ) drop
	vl 1? ( 'tgt 'camRig vl cdist *. v3+* makecam ) drop
	vu 1? ( 'tgt 'camUp vu cdist *. v3+* makecam ) drop ;

| vistas animadas
:totop
	'cam_yaw 0 cam_yaw 21 1.0 0 +vanim
	'cam_pit -0.25 cam_pit 21 1.0 0 +vanim ;
:tofront
	'cam_yaw 0 cam_yaw 21 1.0 0 +vanim
	'cam_pit 0 cam_pit 21 1.0 0 +vanim ;
:toside
	'cam_yaw -0.25 cam_yaw 21 1.0 0 +vanim
	'cam_pit 0 cam_pit 21 1.0 0 +vanim ;

|----------------------
| sol (azimut y altura en vueltas) y luces
#sun_az 0.625
#sun_el 0.237
#shadowon 1

:setsun
	sun_el 0.01 max 0.25 min 'sun_el !
	sun_el cos sun_az cos *.
	sun_el sin
	sun_el cos sun_az sin *.
	1.0 1.0 1.0 1.0 ss3dsun ;

:light
	0.3
	1.0 1.0 1.0
	'camEye >a
	a@+ a@+ 1.0 + a@
	rl_point_light ;

|----------------------
| snap a grilla (posicion, en voxeles) y a 15 grados (rotacion)
#snap 0
#gstep 1.0

:snapg+ | v>=0 -- v'
	gstep 2/ + gstep / gstep * ;
:snapg | v -- v'		; redondea al paso de grilla si snap esta activo
	snap 0? ( drop ; ) drop
	-? ( neg snapg+ neg ; )
	snapg+ ;
:chgstep gstep 2048 + 12 >> 1 max 12 << 'gstep ! ;

#rstep 0.0417			| paso de rotacion en vueltas (1/24 = 15 grados)
:rotstep | -- vueltas
	snap 1? ( drop 2731 ; ) drop rstep ;

|----------------------
| modelo y seleccion
#dd #mi				| descripcion e instancia
#sel -1				| nodo seleccionado
#cnt #ccnt			| contadores para nombres nuevos
#ni #pp #na
#px #py #pz #sc			| transformacion que se edita (voxeles 16.16)
#ssel 0				| sprite elegido para agregar / asignar (-1 = hueso)
#psel -1			| padre elegido
#hlcol $ffd09000
#mx #my #mz #mk
#rpx 0 #rpy 1.5 #rpz 0		| posicion y escala de la raiz del modelo en el mundo
#rsc 3.0

#editpose 0 #pcur 0		| editar la pose pcur en vez del armado
#ccur 0 #kms 0 #ksel 0 #cloop 1 #ksl
#showclip 0 #playing 0 #tm 0	| vista previa del clip
#nscroll 0 #nrows 7		| lista de nodos: primera fila y filas visibles
#modif 0				| hay cambios sin grabar
:mod! 1 'modif ! ;

:name@ | i -- adr
	ssmo_nadr 44 + d@ ssmo_name ;
:sprname | spr -- "nombre"
	-? ( drop "hueso" ; ) ssnameid ;

:nsel? | -- 1/0
	sel -? ( drop 0 ; )
	ssmo_nodes <? ( drop 1 ; ) drop 0 ;
:pose? | -- 1/0
	pcur -? ( drop 0 ; )
	ssmo_poses <? ( drop 1 ; ) drop 0 ;
:clip? | -- 1/0
	ccur -? ( drop 0 ; )
	ssmo_clips <? ( drop 1 ; ) drop 0 ;
:posemode? | -- 1/0
	editpose 0? ( ; ) drop pose? ;

:scrollsel				| mantiene el nodo seleccionado a la vista en la lista
	ssmo_nodes nrows - 0 max nscroll min 0 max 'nscroll !
	sel -? ( drop ; )
	nscroll <? ( 'nscroll ! ; )
	nscroll nrows + >=? ( nrows - 1+ 'nscroll ! ; )
	drop ;

:clampsel
	sel ssmo_nodes 1- min -1 max 'sel !
	psel ssmo_nodes 1- min -1 max 'psel !
	ssel n3dsprites 1- min -1 max 'ssel !
	pcur ssmo_poses 1- min 0 max 'pcur !
	ccur ssmo_clips 1- min 0 max 'ccur !
	clip? 0? ( drop 0 'ksel ! ; ) drop
	ksel ccur ssmo_ckeys 1- min 0 max 'ksel !
	scrollsel ;

:curentry | -- adr		; transformacion editada: x y z qx qy qz qw s (pose actual o armado del nodo)
	posemode? 1? ( drop pcur sel ssmo_pnode ; ) drop
	sel ssmo_nadr 8 + ;

:syncvars
	nsel? 0? ( drop ; ) drop
	curentry 'na !
	na d@ 'px ! na 4 + d@ 'py ! na 8 + d@ 'pz ! na 28 + d@ 'sc ! ;
:applypos
	nsel? 0? ( drop ; ) drop
	curentry 'na !
	px na d! py na 4 + d! pz na 8 + d! mod! ;
:applysc
	nsel? 0? ( drop ; ) drop
	sc 0.05 max curentry 28 + d! mod! ;

#nx
:nudge | dx dy dz --		; empuja el nodo (con snap)
	nsel? 0? ( 4drop ; ) drop
	syncvars
	pz + snapg 'pz ! py + snapg 'py ! px + snapg 'px !
	applypos ;
:scalestep | d --
	nsel? 0? ( drop ; ) drop
	syncvars sc + 0.1 max 'sc ! applysc ;

:selprev sel 1- ssmo_nodes 1- min -1 max 'sel ! ;
:selnext
	ssmo_nodes 0? ( drop ; ) drop
	sel 1+ ssmo_nodes mod 'sel ! ;

:focussel				| centra la camara en el nodo seleccionado
	nsel? 0? ( drop ; ) drop
	sel mi ssmo_wpos 'tgt 16 + ! 'tgt 8 + ! 'tgt ! makecam ;
:focusroot
	rpx 'tgt ! rpy 'tgt 8 + ! rpz 'tgt 16 + ! makecam ;

|----------------------
| archivo: .ssm actual (cpath), slots rapidos media/ssv/edit<n>.ssm, dialogos de rimm, .bak al grabar
#slot 0
#status 0		| 0 nada, 1 guardado, 2 cargado, 3 sin archivo valido, 4 otro .ssv, 5 sin lugar
#cpath * 512		| ruta del .ssm actual ("" = sin nombre)
#fbuf * 1024
#fpend 0			| que hacer cuando se acepta el dialogo
#ask 0				| accion que espera confirmacion (hay cambios sin grabar)
#le
#showN 1 #showA 1 #showV 0 #showF 0	| paneles visibles
#inview 0 #ccmod 0 #ppop 0	| mouse en la vista 3D / Ctrl apretado / popup abierto (rimm)

:slotfile | -- "filename"
	slot "media/ssv/edit%d.ssm" sprint ;

:lslash | "str" -- adr/0		; ultimo / o \
	0 'le !
	( dup c@ 1?
		$2f =? ( over 'le ! ) $5c =? ( over 'le ! )
		drop 1+ ) 2drop le ;
:basename | "path" -- "name"
	dup lslash 0? ( drop ; ) nip 1+ ;

:copyfile | "src" "dst" --
	swap here swap load here -				| dst n
	0? ( 2drop ; )
	here swap rot save ;
:backup | "file" --		; el anterior queda en file.bak
	dup "%s.bak" sprint copyfile ;

:newinst
	dd ssmo_inst 'mi !
	rsc mi ssmo_rscale
	rpx rpy rpz mi ssmo_rpos ;

:setdd | d --			; descripcion nueva: reinicia contadores y seleccion
	'dd !
	ssmo_nodes 'cnt ! ssmo_clips 'ccnt !
	newinst
	-1 'sel ! 0 'pcur ! 0 'ccur ! 0 'editpose ! 0 'ksel ! 0 'nscroll !
	0 'modif ! 0 'status ! ;

:ssvcheck				| el .ssm pide otro .ssv que el cargado (vox.ssv)
	ssmo_ssv "vox.ssv" =s 1? ( drop ; ) drop
	4 'status ! ;

:loadpath | "path" --	; carga el .ssm; si falla deja el modelo actual
	dup ssmo_load 0? ( 2drop 3 'status ! ; )
	setdd
	'cpath strcpy
	2 'status !
	ssvcheck ;

|--- dialogos de archivo (rimmfile) y confirmacion de cambios sin grabar
:openpend | code mode --	; abre el dialogo de rimm; al aceptar se ejecuta fpend
	swap 'fpend ! 'fbuf 1024 rot uiFileAsk ;
:sugg | -- "path"
	'cpath c@ 0? ( drop "media/ssv/nuevo.ssm" ; ) drop 'cpath ;
:saveasdlg
	sugg 'fbuf strcpy
	"ssm" uiFileFilter
	1 2 openpend ;
:opendlg
	"media/ssv/" 'fbuf strcpy
	"ssm" uiFileFilter
	2 1 openpend ;
:ensext | ".ext" --		; fbuf termina en .ext
	'fbuf over =pos nip 1? ( 2drop ; ) drop
	'fbuf strcat ;
:savescene
	'cpath c@ 0? ( drop saveasdlg ; ) drop
	'cpath backup
	'cpath ssmo_save
	0 'modif ! 1 'status ! ;

:docnew
	512 8 8 64 ssmo_new "vox.ssv" ssmo_ssv!
	setdd
	0 'cpath c! ;

:slot- slot 1- 0 max 'slot ! ;
:slot+ slot 1+ 9 min 'slot ! ;
:saveslot
	slotfile 'cpath strcpy savescene ;
:loadslot
	slotfile loadpath ;

:initmodel
	slotfile ssmo_load 0? ( drop docnew focusroot 0 'sel ! ssmo_nodes 0? ( -1 'sel ! ) drop ; )
	setdd slotfile 'cpath strcpy
	0 'sel ! ssmo_nodes 0? ( -1 'sel ! ) drop
	ssvcheck ;

:dopend				| el dialogo se acepto: el camino esta en fbuf
	fpend 1 =? ( drop ".ssm" ensext 'fbuf 'cpath strcpy savescene 0 'fpend ! ; )
	2 =? ( drop 'fbuf loadpath 0 'fpend ! ; )
	drop 0 'fpend ! ;

:doact | code --
	1 =? ( drop docnew ; )
	2 =? ( drop opendlg ; )
	3 =? ( drop exit ; )
	4 =? ( drop loadslot ; )
	drop ;
:guard | code --		| con cambios sin grabar pregunta (en el panel de archivo)
	modif 0? ( drop doact ; ) drop 'ask ! 1 'showF ! ;
:gnew 1 guard ;
:gopen 2 guard ;
:gexit 3 guard ;
:gloadslot 4 guard ;
:askyes ask doact 0 'ask ! ;
:askno 0 'ask ! ;
:escape					| ESC: cancela la pregunta pendiente o sale (preguntando si hay cambios)
	ask 1? ( drop askno ; ) drop 3 guard ;

|----------------------
| operaciones sobre nodos
:addn | padre -- nodo/-1
	ssel swap ssmo_node 'ni !
	ni -? ( drop 5 'status ! -1 ; ) drop
	1 'cnt +! cnt "nodo%d" sprint ni ssmo_nname
	ni 'sel ! mod!
	ni ;

:b_addchild sel addn drop ;
:b_addroot -1 addn drop ;

:dupw | -- voxeles		; desplazamiento en x del duplicado: un ancho del sprite
	sel ssmo_nadr d@ -? ( drop 4.0 ; ) ss3dLX 16 << ;

:b_dup
	nsel? 0? ( drop ; ) drop
	sel ssmo_ndup -? ( drop 5 'status ! ; ) 'ni !
	1 'cnt +! cnt "nodo%d" sprint ni ssmo_nname
	dupw 'nx !
	ni ssmo_nadr 8 + 'na ! na d@ nx + snapg na d!
	0 ( ssmo_poses <? dup ni ssmo_pnode dup d@ nx + snapg swap d! 1+ ) drop
	ni 'sel ! mod! ;

:b_del
	nsel? 0? ( drop ; ) drop
	sel ssmo_nadr 4 + d@ 'pp !
	sel ssmo_ndel 1? ( drop pp 'sel ! mod! ; ) drop ;

:remappsel
	psel -? ( drop ; ) ssmo_moved 'psel ! ;

:b_setpar				| cambia el padre conservando la posicion en el mundo (solo en el armado)
	nsel? 0? ( drop ; ) drop
	psel sel =? ( drop ; ) drop
	posemode? 1? ( drop psel sel ssmo_npar! 1? ( drop sel ssmo_moved 'sel ! mod! ; ) drop ; ) drop
	sel mi ssmo_wpos 'pz ! 'py ! 'px !
	psel sel ssmo_npar! 0? ( drop ; ) drop
	remappsel
	sel ssmo_moved 'sel !
	mi ssmo_bind mi ssmo_update
	px py pz sel mi ssmo_w2l 'pz ! 'py ! 'px !
	sel ssmo_nadr 8 + 'na !
	px na d! py na 4 + d! pz na 8 + d!
	mod! ;

:b_setspr
	nsel? 0? ( drop ; ) drop
	ssel sel ssmo_nspr! mod! ;

:b_rrot
	nsel? 0? ( drop ; ) drop
	curentry 'na !
	0 na 12 + d! 0 na 16 + d! 0 na 20 + d! 1.0 na 24 + d! mod! ;
:b_rx+ nsel? 0? ( drop ; ) drop 1.0 0 0 rotstep curentry ssmo_trotate mod! ;
:b_rx- nsel? 0? ( drop ; ) drop 1.0 0 0 rotstep neg curentry ssmo_trotate mod! ;
:b_ry+ nsel? 0? ( drop ; ) drop 0 1.0 0 rotstep curentry ssmo_trotate mod! ;
:b_ry- nsel? 0? ( drop ; ) drop 0 1.0 0 rotstep neg curentry ssmo_trotate mod! ;
:b_rz+ nsel? 0? ( drop ; ) drop 0 0 1.0 rotstep curentry ssmo_trotate mod! ;
:b_rz- nsel? 0? ( drop ; ) drop 0 0 1.0 rotstep neg curentry ssmo_trotate mod! ;

| poses y clips
:b_newpose
	ssmo_pose -? ( drop ; ) 'pcur ! 1 'editpose ! mod! ;
:b_delpose
	pose? 0? ( drop ; ) drop
	pcur ssmo_pdel drop mod! ;
:b_newclip
	1 'ccnt +! ccnt "clip%d" sprint 1 ssmo_clip -? ( drop ; ) 'ccur ! mod! ;
:b_delclip
	clip? 0? ( drop ; ) drop
	ccur ssmo_cdel mod! ;
:b_addkey
	clip? 0? ( drop ; ) drop
	pose? 0? ( drop ; ) drop
	pcur kms ccur ssmo_kadd 'ksel ! mod! ;
:b_delkey
	clip? 0? ( drop ; ) drop
	ksel ccur ssmo_kdel mod! ;

|----------------------
| vista: armado / pose / clip
:viewplay | -- 1/0		; vista previa del clip actual
	showclip 0? ( ; ) drop
	clip? 0? ( ; ) drop
	playing 1? ( 16 'tm +! ) drop
	ccur tm mi ssmo_play 1 ;

:updview
	viewplay 1? ( drop ; ) drop
	posemode? 1? ( drop pcur mi ssmo_pose! ; ) drop
	mi ssmo_bind ;

|----------------------
| rayo del mouse, seleccion y plano de trabajo
#raydir 0 0 0
#xdir #ydir
#bt #bi #pk #nh #dx #dy #dz #tt #ex2 #ey2 #ez2
#i2n * 4096
#ik #ninst

:raymouse | x y --		; rayo (origen camEye) hacia el pixel x y, en raydir
	2* fix. sh / 1.0 - camFov *. 'ydir !
	2* fix. sw / 1.0 - camAsp *. camFov *. 'xdir !
	'raydir >a
	'camFor @ 'camRig @ xdir *. + 'camViewUp @ ydir *. + a!+
	'camFor 8 + @ 'camRig 8 + @ xdir *. + 'camViewUp 8 + @ ydir *. + a!+
	'camFor 16 + @ 'camRig 16 + @ xdir *. + 'camViewUp 16 + @ ydir *. + a!
	'raydir v3Nor
	'raydir >a a@ neg a!+ a@ neg a!+ a@ neg a! ;

:mapinst					| instancia ss3d -> nodo (los nodos con sprite, en orden)
	0 'ik !
	0 ( ssmo_nodes <? dup ssmo_nadr d@ 0 >=? ( over ik 2 << 'i2n + d! 1 'ik +! ) drop 1+ ) drop ;

:spritehit
	'camEye 'raydir ninst ss3dpick 'pk !
	pk -? ( drop ; ) drop
	'camEye 'raydir pk ss3dhit 0 <? ( drop ; ) 'bt !
	pk 2 << 'i2n + d@ 'bi ! ;

:nodehit | i --		; marcador del nodo contra el rayo
	dup 'nh ! mi ssmo_wpos
	'camEye 16 + @ - 'dz ! 'camEye 8 + @ - 'dy ! 'camEye @ - 'dx !
	dx 'raydir @ *. dy 'raydir 8 + @ *. + dz 'raydir 16 + @ *. + 'tt !
	tt 0 <=? ( drop ; ) drop
	dx 'raydir @ tt *. - 'ex2 !
	dy 'raydir 8 + @ tt *. - 'ey2 !
	dz 'raydir 16 + @ tt *. - 'ez2 !
	ex2 dup *. ey2 dup *. + ez2 dup *. + 330 >? ( drop ; ) drop
	tt bt <? ( tt 'bt ! nh 'bi ! ) drop ;

:pickray | -- nodo/-1		; nodo mas cercano al rayo en raydir
	$7fffffffffff 'bt ! -1 'bi !
	spritehit
	0 ( ssmo_nodes <? dup nodehit 1+ ) drop
	bi ;

| plano de trabajo: perpendicular al eje gaxis (0 x, 1 y, 2 z), a la altura pcoord
#gsel 3				| 0 x | 1 y | 2 z | 3 automatico (eje al que mira la camara)
#gaxis 1
#pcoord 0
#bestv
#dpos 0 0 0
#doff 0 0 0
#dhit 0 0 0
#drag 0
#rg
#tgx #tgy #tgz

:setgaxis				| elige el eje del plano de trabajo
	gsel 3 <? ( 'gaxis ! ; ) drop
	0 'gaxis !
	'camFor @ abs 'bestv !
	'camFor 8 + @ abs bestv >? ( dup 'bestv ! 1 'gaxis ! ) drop
	'camFor 16 + @ abs bestv >? ( 2 'gaxis ! ) drop ;

:planehit | -- flag		; rayo del mouse contra el plano de trabajo
	'raydir gaxis 3 << + @ 'rg !
	rg abs 655 <? ( drop 0 ; ) drop
	pcoord 'camEye gaxis 3 << + @ - rg /.
	-? ( drop 0 ; )
	dup 'raydir @ *. 'camEye @ + 'dhit !
	dup 'raydir 8 + @ *. 'camEye 8 + @ + 'dhit 8 + !
	'raydir 16 + @ *. 'camEye 16 + @ + 'dhit 16 + !
	1 ;

:dragbegin | arranca el arrastre del seleccionado (si hay)
	0 'drag !
	setgaxis
	nsel? 0? ( drop ; ) drop
	sel mi ssmo_wpos 'dpos 16 + ! 'dpos 8 + ! 'dpos !
	'dpos gaxis 3 << + @ 'pcoord !
	planehit 0? ( drop ; ) drop
	'dpos @ 'dhit @ - 'doff !
	'dpos 8 + @ 'dhit 8 + @ - 'doff 8 + !
	'dpos 16 + @ 'dhit 16 + @ - 'doff 16 + !
	1 'drag ! ;

:dragmove | arrastra el nodo al punto donde el rayo (raydir) corta el plano de trabajo
	planehit 0? ( drop ; ) drop
	'dhit @ 'doff @ + 'tgx !
	'dhit 8 + @ 'doff 8 + @ + 'tgy !
	'dhit 16 + @ 'doff 16 + @ + 'tgz !
	tgx tgy tgz sel mi ssmo_w2l
	snapg 'pz ! snapg 'py ! snapg 'px !
	applypos ;

:dragmouse
	drag 0? ( drop ; ) drop
	sdlb 1 nand? ( drop 0 'drag ! ; ) drop
	sdlx sdly raymouse dragmove ;

:addat | agrega un nodo hijo del seleccionado bajo el mouse (en el plano de trabajo)
	setgaxis
	sel addn -? ( drop ; ) drop
	sdlx sdly raymouse
	sel -? ( drop 'rpx gaxis 3 << + @ ) ( drop sel mi ssmo_wpos 'tgz ! 'tgy ! 'tgx ! 'tgx gaxis 3 << + @ )
	'pcoord !
	planehit 0? ( drop ; ) drop
	'dhit @ 'dhit 8 + @ 'dhit 16 + @ sel mi ssmo_w2l
	snapg 'pz ! snapg 'py ! snapg 'px !
	px py pz sel ssmo_npos ;

:pickmouse
	sdlx sdly raymouse pickray 'sel ! dragbegin ;
:dnmouse
	sdlx 'xp ! sdly 'yp !
	sdlb 1 <>? ( drop ; ) drop
	pickmouse ;

:viewmouse
	sdlb 1 nand? ( 0 'drag ! ) drop
	immMouse dup 'inview !
	1 =? ( wheelcam )
	2 =? ( dnmouse )
	3 =? ( dragmouse movecam panmouse )
	drop ;

|----------------------
| escena
:mcol | i -- color
	sel =? ( drop $ffff3020 ; ) drop $30c0ff20 ;

:marker | i --
	dup 'mk ! mi ssmo_wpos 'mz ! 'my ! 'mx !
	matini 0.03 dup dup mscale mx my mz mpos
	mk mcol draw_cube ;

:drawscene
	updview
	sel hlcol mi ssmo_hilite
	'ss3dset 0 mi ssmo_draw dup 'ninst ! ss3dlen!
	mapinst
	0 ( ssmo_nodes <? dup marker 1+ ) drop ;

|----------------------
| interfaz (tamanos relativos al texto; paneles conmutables como voxed.r3)
:bg | color --
	'fcolor ! uiWinBox frect $ffffffff 'fcolor ! ;

:modelabel | -- "texto"
	posemode? 1? ( drop "editando POSE" ; ) drop "editando ARMADO" ;

:nodeinfo
	nsel? 0? ( drop "sin nodo seleccionado" uiLabelC ; ) drop
	sel ssmo_nadr 4 + d@ sel name@
	"%s   padre:%d" sprint uiLabelC ;

|--- lista de nodos (sangria por profundidad)
#gi
:rowpick gi 'sel ! ;
:depth | i -- d
	0 swap ( ssmo_nadr 4 + d@ -1 >? swap 1+ swap ) drop ;
:indstr | d -- "sangria"
	0? ( drop "" ; ) 1 =? ( drop " " ; ) 2 =? ( drop "  " ; ) 3 =? ( drop "   " ; )
	drop "    " ;
:noderow | i --
	'gi !
	uiZone 'rowpick uiClk
	gi sel =? ( $ff3070c0 'fcolor ! uilFill ) drop
	$ffffffff 'fcolor !
	gi ssmo_nadr d@ sprname
	gi name@
	gi
	gi depth indstr
	"%s%d %s [%s]" sprint uiLabel ;
:nodelist
	nscroll ( nscroll nrows + ssmo_nodes min <? dup noderow 1+ ) drop
	ssmo_nodes nrows >? ( drop "desde" 0 ssmo_nodes nrows - 'nscroll uiSlideriL ; ) drop ;

:ui_model
	"NODOS" uiLabelC
	modelabel uiLabelC
	syncvars
	nodelist
	nodeinfo
	"x" -48.0 48.0 'px uiSliderfL uiEx? 1? ( px snapg 'px ! applypos ) drop
	"y" -48.0 48.0 'py uiSliderfL uiEx? 1? ( py snapg 'py ! applypos ) drop
	"z" -48.0 48.0 'pz uiSliderfL uiEx? 1? ( pz snapg 'pz ! applypos ) drop
	"escala" 0.1 3.0 'sc uiSliderfL uiEx? 1? ( applysc ) drop
	"paso rot (vueltas)" 0.01 0.25 'rstep uiSliderfL
	'b_rx+ "X+" uiNBtn 'b_rx- "X-" uiNBtn
	'b_ry+ "Y+" uiNBtn 'b_ry- "Y-" uiNBtn
	'b_rz+ "Z+" uiNBtn 'b_rz- "Z-" uiNBtn
	'b_rrot "reset rot" uiNBtn
	uiLn ;

:ui_edit
	"AGREGAR / CAMBIAR" uiLabelC
	"sprite (-1 = hueso)" -1 n3dsprites 1- 'ssel uiSlideriL
	ssel sprname "%s" sprint uiLabelC
	'b_addchild "hijo" uiNBtn
	'b_addroot "raiz" uiNBtn
	'b_setspr "asignar sprite" uiNBtn
	uiLn
	"padre (-1 = raiz)" -1 ssmo_nodes 1- 'psel uiSlideriL
	'b_setpar "asignar padre" uiNBtn
	'b_dup "duplicar" uiNBtn
	'b_del "borrar (hoja)" uiNBtn
	uiLn ;

:keyline | k --
	dup 'ksl ! ccur ssmo_ckey@ ksl "%d: t=%d pose=%d" sprint uiLabelC ;

:clipinfo
	ccur ssmo_cloop@ 'cloop !
	'cloop "loop" uiToggle
	cloop ccur ssmo_cloop!
	ccur ssmo_ckeys ccur ssmo_cname@ "%s : %d keys" sprint uiLabelC
	0 ( ccur ssmo_ckeys 6 min <? dup keyline 1+ ) drop
	ccur ssmo_ckeys 1? ( "key a borrar" 0 ccur ssmo_ckeys 1- 'ksel uiSlideriL ) drop ;

:ui_anim
	"POSES Y CLIPS" uiLabelC
	ssmo_clips ssmo_poses "poses: %d   clips: %d" sprint uiLabelC
	'editpose "editar pose" uiToggle
	ssmo_poses 1? ( "pose actual" 0 ssmo_poses 1- 'pcur uiSlideriL ) drop
	'b_newpose "nueva pose" uiNBtn
	'b_delpose "borrar pose" uiNBtn
	uiLn
	ssmo_clips 1? ( "clip" 0 ssmo_clips 1- 'ccur uiSlideriL ) drop
	clip? 1? ( clipinfo ) drop
	'b_newclip "nuevo clip" uiNBtn
	'b_delclip "borrar clip" uiNBtn
	uiLn
	"tiempo del key (ms)" 0 3000 'kms uiSlideriL
	'b_addkey "agregar key" uiNBtn
	'b_delkey "borrar key" uiNBtn
	uiLn
	'showclip "ver clip" uiToggle
	'playing "reproducir" uiToggle
	"t (ms)" 0 3000 'tm uiSlideriL
	uiLn ;

:ui_sun
	"SOL" uiLabelC
	'rl_ao_on "SAO" uiToggle
	'shadowon "sombras" uiToggle uiEx? 1? ( shadowon ss3dshadow! ) drop
	"azimut" 0.0 1.0 'sun_az uiSliderfL uiEx? 1? ( setsun ) drop
	"altura" 0.0 0.25 'sun_el uiSliderfL uiEx? 1? ( setsun ) drop ;

:ui_view
	"VISTA" uiLabelC
	'focussel "centrar en nodo (F)" uiNBtn
	'focusroot "centrar en modelo" uiNBtn
	uiLn
	'snap "snap pos/rot 15" uiToggle
	"grilla (voxeles)" 0.0625 8.0 'gstep uiSliderfL uiEx? 1? ( chgstep ) drop
	"plano: 0 x  1 y  2 z  3 auto" uiLabelC
	"-" 0 3 'gsel uiSlideriL
	uiLn
	ui_sun ;

:cpname | -- str
	'cpath c@ 0? ( drop "(sin nombre)" ; ) drop 'cpath ;

:ui_file
	"ARCHIVO" uiLabelC
	ask 1? ( "Cambios sin grabar. Descartar?" uiLabelC 'askyes "Si" uiNBtn 'askno "No" uiNBtn uiLn ) drop
	'gnew "Nuevo" uiNBtn 'gopen "Abrir" uiNBtn 'savescene "Grabar" uiNBtn
	uiLn
	'saveasdlg "Grabar como..." uiNBtn
	uiLn
	cpname uiLabelC
	"- SLOT RAPIDO -" uiLabelC
	'slot- "-" uiNBtn 'slot+ "+" uiNBtn
	'saveslot "grabar" uiNBtn 'gloadslot "cargar" uiNBtn
	uiLn
	slot "slot %d" sprint uiLabelC ;

:docname | -- str
	'cpath c@ 0? ( drop modif 1? ( drop "(sin nombre) *" ; ) drop "(sin nombre)  " ; ) drop
	'cpath basename modif 1? ( drop "%s *" sprint ; ) drop "%s  " sprint ;

:statustxt | -- str
	status 1 =? ( drop "grabado" ; ) 2 =? ( drop "cargado" ; )
	3 =? ( drop "sin archivo valido" ; ) 4 =? ( drop "aviso: el .ssm usa otro .ssv" ; )
	5 =? ( drop "sin lugar (maximo de nodos)" ; ) drop "" ;

:topbar
	uiPush
	72 uiE
	stDang 'gexit "EXIT" uiBtn stTheme
	uiRest
	"ssmedit  " uiTlabel
	docname uiTlabel
	statustxt uiTlabel
	uiPop ;

:topbar2
	uiPush
	'selprev "<" uiNBtn 'selnext ">" uiNBtn
	'totop "T" uiNBtn 'tofront "F" uiNBtn 'toside "S" uiNBtn
	'showN "Nodos" uiNToggle 'showA "Anim" uiNToggle
	'showV "Vista" uiNToggle 'showF "Archivo" uiNToggle
	uiPop ;

:interface
	1 'fscale !
	$ffffffff 'fcolor !
	uiFull
	24 uiN
	$1f0000ff bg topbar
	24 uiN
	$1f0000ff bg topbar2
	showN 1? ( 29 3 << uiO $3f1f1f1f bg ui_model ui_edit ) drop
	showA 1? ( 31 3 << uiE $3f1f1f1f bg ui_anim ) drop
	showV 1? ( 31 3 << uiE $3f1f1f1f bg ui_view ) drop
	showF 1? ( 31 3 << uiE $3f1f1f1f bg ui_file ) drop
	uiRest uiWinBox immBox
	viewmouse ;

:kk | -- 1/0		; teclas: solo en la vista 3D, sin popup ni Ctrl
	ppop 1? ( drop 0 ; ) drop
	ccmod 1? ( drop 0 ; ) drop
	inview ;

:tg | 'var --
	dup @ 1 xor swap ! ;

:hud
	fini
	uiStart 4 4 uiPad immFull
	keycam
	interface
	uiPopup? 'ppop !
	uiEnd
	fend
	uiFileDone? 1? ( dopend ) drop

	sdlkey
	<ctrl> =? ( 1 'ccmod ! ) <ctr2> =? ( 1 'ccmod ! )
	>ctrl< =? ( 0 'ccmod ! ) >ctr2< =? ( 0 'ccmod ! )
	>esc< =? ( ppop 0? ( escape ) drop )
	<s> =? ( ccmod 1? ( savescene ) drop )
	<o> =? ( ccmod 1? ( 2 guard ) drop )
	<n> =? ( ccmod 1? ( 1 guard ) drop )
	<w> =? ( kk 1? ( -0.05 'va ! ) drop ) >w< =? ( 0 'va ! )
	<s> =? ( kk 1? ( 0.05 'va ! ) drop ) >s< =? ( 0 'va ! )
	<a> =? ( kk 1? ( 0.01 'vl ! ) drop ) >a< =? ( 0 'vl ! )
	<d> =? ( kk 1? ( -0.01 'vl ! ) drop ) >d< =? ( 0 'vl ! )
	<q> =? ( kk 1? ( 0.01 'vu ! ) drop ) >q< =? ( 0 'vu ! )
	<e> =? ( kk 1? ( -0.01 'vu ! ) drop ) >e< =? ( 0 'vu ! )
	<f> =? ( kk 1? ( focussel ) drop )
	<tab> =? ( kk 1? ( selnext ) drop )
	<spc> =? ( kk 1? ( addat ) drop )
	<ins> =? ( kk 1? ( b_dup ) drop ) <del> =? ( kk 1? ( b_del ) drop )
	<le> =? ( kk 1? ( gstep neg 0 0 nudge ) drop ) <ri> =? ( kk 1? ( gstep 0 0 nudge ) drop )
	<up> =? ( kk 1? ( 0 gstep 0 nudge ) drop ) <dn> =? ( kk 1? ( 0 gstep neg 0 nudge ) drop )
	<home> =? ( kk 1? ( 0 0 gstep neg nudge ) drop ) <end> =? ( kk 1? ( 0 0 gstep nudge ) drop )
	<pgup> =? ( kk 1? ( 0.1 scalestep ) drop ) <pgdn> =? ( kk 1? ( -0.1 scalestep ) drop )
	<f1> =? ( 'showN tg ) <f2> =? ( 'showA tg ) <f3> =? ( 'showV tg ) <f4> =? ( 'showF tg )
	<f5> =? ( saveslot ) <f9> =? ( 4 guard )
	drop ;

:main
	vupdate
	makecam
	clampsel
	rl_frame_begin
	drawscene
	SS3Ddraw
	draw_grid
	light
	rl_frame_end
	hud
	GLUpdate ;

:viewresize
	sh sw rl_resizewin
	fixFontResize ;

: | <<<<<<<< Boot
	"ssmedit r3dv" 1024 768 GLini GLInfo
	$fff vaini
	glgfx
	"media/ttf/VictorMono-Bold.ttf" 16 txload txfont
	rl_init
	IniShapes
	'SSVFILE dup 256 ss3dload ss3loadnames
	initmodel
	1 rl_grid_init
	2048 ss3dshadowini
	1 ss3dshadowauto
	'viewresize SDLeventR
	setsun
	shadowon ss3dshadow!
	makecam
	tofront
	'main SDLshow
	rl_grid_free
	ss3dshadowend
	SS3Dshutdown
	endShapes
	rl_shutdown
	GLend ;
