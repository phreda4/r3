|MEM 128
| ssmedit r3dv - editor for multi3dsprite models (.ssm): nodes, bones, poses and clips
| PHREDA 2026
|
| Loads a .ssv (sprites) and a .ssm. Every node = a sprite of the .ssv (or a bone without voxels) with a
| parent, position (voxels), rotation and scale LOCAL to the parent. A marker is drawn at the origin of
| every node (light blue; red = selected).
|
| LAYOUT  menu bar | left: Nodes (tree) | right: Node, Transform, View, Light | bottom: Timeline | status
| MOUSE   right drag = orbit | middle drag = pan | wheel = zoom
|         left click = select node (sprite or marker) | left drag = move the node on the work plane
|         (X / Y / Z); with snap the position goes to the grid
| KEYS    W S = zoom, A D Q E = pan | F = center on node | TAB next node
|         SPACE add a child node under the mouse | INS or Ctrl+D duplicate | DEL delete leaf
|         arrows / HOME END = push x y z | PGUP PGDN = scale
|         F1 nodes | F2 properties | F3 timeline
|         Ctrl+Z undo | Ctrl+Y redo | Ctrl+S save | Ctrl+O open | Ctrl+N new
|         ESC exit (asks if there are changes)
| FILE    Save as / Open use the rimm dialogs; saving keeps the previous file as .bak.
| TIMELINE  "Edit pose": the values edit the current pose instead of the rest transform of the node.
|         A clip is a list of keys (pose, ms). Click or drag in the timeline = move the time (Preview);
|         click a key = select it, drag a key = change its time, +Key adds the current pose at the time.

^r3/lib/rand.r3
^r3/lib/mem.r3
^r3/lib/str.r3

^r3/util/varanim.r3
^r3/rimm/rimmgl.r3
^r3/rimm/rimmwid.r3
^r3/rimm/rimmfile.r3
^r3/rimm/rimmcolor.r3
^r3/rimm/rimmdlg.r3
^r3/rimm/rimmmenu.r3
^r3/rimm/rimmtheme.r3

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

#cosp #sinp #cosw #sinw

:makecam
	cam_yaw sincos 'cosw ! 'sinw !
	cam_pit -0.24 max 0.24 min
	sincos 'cosp ! 'sinp !
	'camFor >a
	cosw neg cosp *. a!+
	sinp neg a!+
	sinw neg cosp *. a!
	'camFor v3Nor
	'camRig >a
	sinw a!+
	0 a!+
	cosw neg a!+
	'camRig v3Nor
	'camViewUp >a
	cosw sinp *. neg a!+
	cosp a!+
	sinw sinp *. neg a!
	'camTo >a 'tgt >b
	b@+ a!+ b@+ a!+ b@ a!
	'camEye >a 'tgt >b
	b@+ cosw cosp *. cdist *. - a!+
	b@+ sinp cdist *. - a!+
	b@ sinw cosp *. cdist *. - a!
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
#ccur 0 #ksel 0 #cloop 1 #ksl
#showclip 0 #playing 0 #tm 0	| vista previa del clip
#modif 0				| hay cambios sin grabar
:mod! 1 'modif ! ;

#msg * 128
#msgt 0

:name@ | i -- adr
	ssmo_nadr 44 + d@ ssmo_name ;
:sprname | spr -- "nombre"
	-? ( drop "bone" ; ) ssnameid ;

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


:clampsel
	sel ssmo_nodes 1- min -1 max 'sel !
	psel ssmo_nodes 1- min -1 max 'psel !
	ssel n3dsprites 1- min -1 max 'ssel !
	pcur ssmo_poses 1- min 0 max 'pcur !
	ccur ssmo_clips 1- min 0 max 'ccur !
	clip? 0? ( drop 0 'ksel ! ; ) drop
	ksel ccur ssmo_ckeys 1- min 0 max 'ksel ! ;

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
	nsel? 0? ( 2drop ; ) drop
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
| node tree for uiTree: strings in depth-first order, first byte = $40 + depth (+ $80 = open)
#drag 0
#tvar -1 0				| selected visible line, first visible line
#trows 8
#tcnt #tvc #tl0 #skd #lsel -2
#tptr
#tbuf * 49152
#tadr * 8192			| string of each entry
#tn * 4096				| entry -> node
#tdp * 1024				| entry depth
#tvis * 4096			| visible line -> entry
#tcl * 1024				| node closed (0 = open)

:treereset
	0 'tcnt ! -2 'lsel !
	0 ( 1024 <? 0 over 'tcl + c! 1+ ) drop ;

:oflag | node -- $80/0
	'tcl + c@ 0? ( drop $80 ; ) drop 0 ;
:isclosed | byte -- 0/1
	$80 and 0? ( drop 1 ; ) drop 0 ;

:nlabel | node -- str		| the name, or the name of its sprite if it has none
	dup name@ dup c@ 1? ( drop nip ; ) 2drop ssmo_nadr d@ sprname ;

:tadd | node depth --
	tcnt 1000 >=? ( 2drop ; ) drop
	over tcnt 2 << 'tn + d!
	dup tcnt 'tdp + c!
	tptr tcnt 3 << 'tadr + !
	1 'tcnt +!
	over oflag over 31 min $40 + or
	tptr c! 1 'tptr +!
	over dup nlabel swap "%d %s" sprint tptr strcpyl 'tptr !
	1+ swap dup 1+
	( ssmo_nodes <?
		dup ssmo_nadr 4 + d@ pick2 =? ( drop dup pick3 tadd dup ) drop
		1+ ) drop
	2drop ;

:tv1 | k --			; is entry k visible? (no closed ancestor)
	dup 'tdp + c@ skd >? ( 2drop ; )
	99 'skd !
	over tvc 2 << 'tvis + d!
	1 'tvc +!
	swap 2 << 'tn + d@ 'tcl + c@ 1? ( drop 'skd ! ; ) 2drop ;
:tvisible
	0 'tvc ! 99 'skd !
	0 ( tcnt <? dup tv1 1+ ) drop ;

:treeread			| the clicks of the last frame (open / close) go back to tcl
	0 ( tcnt <? dup 3 << 'tadr + @ c@ isclosed over 2 << 'tn + d@ 'tcl + c! 1+ ) drop ;

:reveal | node --		; open the ancestors
	( ssmo_nadr 4 + d@ -1 >? 0 over 'tcl + c! ) drop ;

:syncsel				| the node parameters follow the selection
	sel ssmo_nadr d@ 'ssel !
	sel ssmo_nadr 4 + d@ 'psel ! ;
:selchanged
	sel 'lsel !
	nsel? 0? ( drop ; ) drop
	sel reveal syncsel ;

:sel2line | -- line/-1
	nsel? 0? ( drop -1 ; ) drop
	0 ( tvc <? dup 2 << 'tvis + d@ 2 << 'tn + d@ sel =? ( drop ; ) drop 1+ ) drop -1 ;

:tscroll				| keeps the selected line visible
	tl0 -? ( drop ; )
	'tvar 8 + @ <? ( 'tvar 8 + ! ; )
	'tvar 8 + @ trows + >=? ( trows - 1+ 'tvar 8 + ! ; )
	drop ;

:treebuild
	treeread
	sel lsel <>? ( selchanged ) drop
	0 'tcnt ! 'tbuf 'tptr !
	0 ( ssmo_nodes <? dup ssmo_nadr 4 + d@ -1 =? ( drop dup 0 tadd dup ) drop 1+ ) drop
	0 tptr c!
	tvisible
	sel2line dup 'tl0 ! 'tvar !
	tscroll ;

:line>node | line -- node
	2 << 'tvis + d@ 2 << 'tn + d@ ;
:treeafter				| the user chose another line
	tvar tl0 =? ( drop ; ) drop
	tvar -? ( drop ; ) tvc >=? ( drop ; ) line>node 'sel ! ;

|----------------------
| archivo: .ssm actual (cpath), dialogos de rimm, .bak al grabar
#status 0		| 0 nada, 1 guardado, 2 cargado, 3 sin archivo valido, 4 otro .ssv, 5 sin lugar
#cpath * 512		| ruta del .ssm actual ("" = sin nombre)
#fbuf * 1024
#fpend 0			| que hacer cuando se acepta el dialogo
#ask 0				| accion que espera confirmacion (hay cambios sin grabar)
#le
#showN 1 #showV 1 #showT 1	| paneles visibles
#inview 0 #ccmod 0 #ppop 0	| mouse en la vista 3D / Ctrl apretado / popup abierto (rimm)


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

:say | "text" --
	'msg strcpy msec 4000 + 'msgt ! ;

|--- undo / redo: copias de la descripcion
#SLOT $100000
#undobuf #tmpbuf #savebuf
#ucur 0 #utop 0
#fsel -2			| nodo cargado en los campos del panel

:ustate | n -- adr
	20 << undobuf + ;

:snapto | adr -- ; con relleno en cero para comparar de a qwords
	ssmo_snapsize -8 and over + 0 swap !
	ssmo_snap ;

:fits? | -- f
	ssmo_snapsize SLOT 8 - <? ( drop 1 ; ) drop 0 ;

:same? | a b -- f
	ab[ >b >a
	a> d@ 48 * 32 + a> 4 + d@ a> d@ * 5 << +
	a> 8 + d@ 4 << + a> 12 + d@ 3 << + a> 16 + d@ +		| bytes
	7 + 3 >>
	( 1? 1- a@+ b@+ <>? ( 2drop ]ba 0 ; ) drop ) drop
	]ba 1 ;

:history0 | -- ; el modelo actual es el punto de partida
	0 'ucur ! 0 'utop ! -2 'fsel !
	fits? 0? ( drop "Model too big for undo" say ; ) drop
	0 ustate snapto savebuf snapto ;

:advance
	ucur 31 <? ( 1+ 'ucur ! ; ) drop
	0 ustate 1 ustate SLOT 31 * cmove ;

:commit | -- ; agrega un nivel si el modelo cambio
	fits? 0? ( drop ; ) drop
	tmpbuf snapto
	tmpbuf ucur ustate same? 1? ( drop ; ) drop
	advance
	ucur ustate tmpbuf ssmo_snapsize 7 + -8 and cmove
	ucur 'utop !
	ucur ustate savebuf same? 1 xor 'modif !
	-2 'fsel ! ;

:newinst
	dd ssmo_inst 'mi !
	rsc mi ssmo_rscale
	rpx rpy rpz mi ssmo_rpos ;

:setdd | d --			; descripcion nueva: reinicia contadores y seleccion
	'dd !
	ssmo_nodes 'cnt ! ssmo_clips 'ccnt !
	newinst
	-1 'sel ! 0 'pcur ! 0 'ccur ! 0 'editpose ! 0 'ksel !
	0 'modif ! 0 'status ! treereset history0 ;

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
	commit fits? 1? ( savebuf snapto ) drop
	0 'modif ! 1 'status ! ;

:docnew
	512 8 8 64 ssmo_new "vox.ssv" ssmo_ssv!
	setdd
	0 'cpath c! ;

#STARTFILE "media/ssv/edit.ssm"
:initmodel
	'STARTFILE ssmo_load 0? ( drop docnew focusroot ; )
	setdd 'STARTFILE 'cpath strcpy
	ssmo_nodes 1? ( 0 'sel ! ) drop
	ssvcheck ;

:dopend				| el dialogo se acepto: el camino esta en fbuf
	fpend 1 =? ( drop ".ssm" ensext 'fbuf 'cpath strcpy savescene 0 'fpend ! ; )
	2 =? ( drop 'fbuf loadpath 0 'fpend ! ; )
	drop 0 'fpend ! ;

:guard | 'action -- ; pregunta antes de perder cambios
	commit
	modif 0? ( drop ex ; ) drop
	0 "Unsaved changes" "Discard the changes of this model?" uiConfirm ;
:gnew 'docnew guard ;
:gopen 'opendlg guard ;
:gexit 'exit guard ;

:ugo | n --
	dup 'ucur ! ustate ssmo_restore
	clampsel -2 'fsel ! -2 'lsel !
	ucur ustate savebuf same? 1 xor 'modif ! ;
:undo
	drag 1? ( drop ; ) drop commit
	ucur 0? ( drop ; ) 1- ugo ;
:redo
	drag 1? ( drop ; ) drop commit
	ucur utop >=? ( drop ; ) 1+ ugo ;

|----------------------
| operaciones sobre nodos
:addn | padre -- nodo/-1
	ssel swap ssmo_node 'ni !
	ni -? ( drop 5 'status ! -1 ; ) drop
	1 'cnt +! cnt "node%d" sprint ni ssmo_nname
	ni 'sel ! mod!
	ni ;

:b_addchild sel addn drop ;
:b_addroot -1 addn drop ;

:dupw | -- voxeles		; desplazamiento en x del duplicado: un ancho del sprite
	sel ssmo_nadr d@ -? ( drop 4.0 ; ) ss3dLX 16 << ;

:b_dup
	nsel? 0? ( drop ; ) drop
	sel ssmo_ndup -? ( drop 5 'status ! ; ) 'ni !
	1 'cnt +! cnt "node%d" sprint ni ssmo_nname
	dupw 'nx !
	ni ssmo_nadr 8 + 'na ! na d@ nx + snapg na d!
	0 ( ssmo_poses <? dup ni ssmo_pnode dup d@ nx + snapg swap d! 1+ ) drop
	ni 'sel ! mod! ;

:b_del
	nsel? 0? ( drop ; ) drop
	sel ssmo_nadr 4 + d@ 'pp !
	sel ssmo_ndel 1? ( drop pp 'sel ! mod! ; ) drop ;

:inbranch | i -- f ; cuelga del seleccionado?
	( sel >? ssmo_nadr 4 + d@ ) sel =? ( drop 1 ; ) drop 0 ;
:b_delbranch | -- ; el nodo y todo lo que cuelga de el
	nsel? 0? ( drop ; ) drop
	sel ssmo_nadr 4 + d@ 'pp !
	ssmo_nodes ( 1- sel >=?		| los hijos tienen indice mayor: de atras hacia adelante
		dup inbranch 1? ( over ssmo_ndel drop ) drop
		) drop
	pp 'sel ! mod! ;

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
#np
:cppose | n -- ; fila n de la pose pcur a la pose np
	np over ssmo_pnode pcur pick2 ssmo_pnode 32 cmove drop ;
:b_duppose
	pose? 0? ( drop ; ) drop
	ssmo_pose -? ( drop "No room for more poses" say ; ) 'np !
	0 ( ssmo_nodes <? dup cppose 1+ ) drop
	np 'pcur ! 1 'editpose ! mod! ;
:b_keypose | -- ; el key elegido pasa a usar la pose actual
	clip? 0? ( drop ; ) drop
	pose? 0? ( drop ; ) drop
	ccur ssmo_ckeys 0? ( drop ; ) drop
	ksel ccur ssmo_ckey@ nip
	ksel ccur ssmo_kdel
	pcur swap ccur ssmo_kadd 'ksel ! mod! ;
#nname * 32
#cname * 32
#lclip -2
:b_rename
	nsel? 0? ( drop ; ) drop
	'nname sel name@ =s 1? ( drop ; ) drop
	'nname sel ssmo_nname -2 'lsel ! mod! ;
:b_cliprename
	clip? 0? ( drop ; ) drop
	'cname ccur ssmo_cname@ =s 1? ( drop ; ) drop
	'cname ccur ssmo_cname! mod! ;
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
	pcur tm 10 / 10 * ccur ssmo_kadd 'ksel ! mod! ;
:b_delkey
	clip? 0? ( drop ; ) drop
	ksel ccur ssmo_kdel mod! ;

|----------------------
| vista: armado / pose / clip
#lms #dtm
:clock | -- ; milisegundos desde el cuadro anterior
	msec dup lms - 0 max 100 min 'dtm ! 'lms ! ;
:viewplay | -- 1/0		; vista previa del clip actual
	showclip 0? ( ; ) drop
	clip? 0? ( ; ) drop
	playing 1? ( dtm 'tm +! ) drop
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

:selhl | -- nodo ; sin resaltado mientras hay un popup: se ve el color propio
	ppop 1? ( drop -1 ; ) drop sel ;

:drawscene
	updview
	selhl hlcol mi ssmo_hilite
	'ss3dset 0 mi ssmo_draw dup 'ninst ! ss3dlen!
	mapinst
	0 ( ssmo_nodes <? dup marker 1+ ) drop ;

|----------------------
| interface: menu | Nodes (left) | properties (right) | Timeline (bottom) | status
:rowh | -- px
	txh 8 + ;

:modelabel | -- "text"
	posemode? 1? ( drop pcur 1+ "editing pose %d" sprint ; ) drop "editing rest transform" ;

|--- nodes
:ui_nodes
	uiPanelBg
	"NODES" uiLabelC
	fh cy fy - - rowh 3 * - 8 - rowh / 3 max 'trows !
	'tvar trows 'tbuf uiTree
	treeafter
	2 uiCols
	'b_addchild "+ Child" uiBtn "Space: add under the mouse" uiTooltip
	'b_addroot "+ Root" uiBtn
	'b_dup "Duplicate" uiBtn "Ins or Ctrl+D" uiTooltip
	stDang 'b_del "Delete" uiBtn "Del: leaf nodes only" uiTooltip stTheme
	1 uiCols
	stDang 'b_delbranch "Delete branch" uiBtn "The node and all its children" uiTooltip stTheme ;

|--- campos del nodo: los combos y el color cambian despues de dibujar, se aplican al cuadro siguiente
#cspr 0 0 #cpar 0 0
#lspr #lpar #ncol #lcol
#sprlist #parlist

:buildsprites
	"(bone)" sprlist strcpyl
	0 ( n3dsprites <? dup ssnameid rot strcpyl swap 1+ ) drop
	0 swap c! ;

:buildparents
	"(root)" parlist strcpyl
	0 ( ssmo_nodes 1000 min <?
		dup nlabel over "%d  %s" sprint		| adr i str
		rot strcpyl swap
		1+ ) drop
	0 swap c! ;

:chgfields | -- ; lo que el usuario cambio en el cuadro anterior
	nsel? 0? ( drop ; ) drop
	fsel sel <>? ( drop ; ) drop
	ncol lcol <>? ( dup 'lcol ! dup sel ssmo_ncol mod! ) drop
	cspr lspr <>? ( dup 'lspr ! dup 1- 'ssel ! b_setspr -2 'fsel ! ) drop
	cpar lpar <>? ( dup 'lpar ! dup 1- 'psel ! b_setpar -2 'fsel ! -2 'lsel ! ) drop ;

:loadfields
	nsel? 0? ( drop ; ) drop
	sel ssmo_nadr d@ 1+ dup 'cspr ! 'lspr !
	sel ssmo_nadr 4 + d@ 1+ dup 'cpar ! 'lpar !
	sel ssmo_nadr 40 + d@ $ffffffff and dup 'ncol ! 'lcol !
	fsel sel =? ( drop ; ) drop
	sel 'fsel !
	sel name@ 'nname strcpy
	buildparents ;

:secnode
	0.3 uiProps
	"Name" uiLabel 'nname 31 uiInputLine
	"" uiLabel 'b_rename "Rename" uiBtn
	"Sprite" uiLabel 'cspr sprlist uiCombo
	"Parent" uiLabel 'cpar parlist uiCombo
	"Color" uiLabel 'ncol uiColorMatH
	1 uiCols ;

#rdeg 15
:secxform
	modelabel uiLabelC
	0.3 uiProps
	"x" uiLabel -48.0 48.0 'px uiDragf uiEx? 1? ( px snapg 'px ! applypos ) drop
	"y" uiLabel -48.0 48.0 'py uiDragf uiEx? 1? ( py snapg 'py ! applypos ) drop
	"z" uiLabel -48.0 48.0 'pz uiDragf uiEx? 1? ( pz snapg 'pz ! applypos ) drop
	"Scale" uiLabel 0.1 3.0 'sc uiDragf uiEx? 1? ( applysc ) drop
	"Turn" uiLabel 1 90 'rdeg uiDragi uiEx? 1? ( rdeg 16 << 360 / 'rstep ! ) drop
	1 uiCols
	3 uiCols
	'b_rx+ "X +" uiBtn 'b_ry+ "Y +" uiBtn 'b_rz+ "Z +" uiBtn
	'b_rx- "X -" uiBtn 'b_ry- "Y -" uiBtn 'b_rz- "Z -" uiBtn
	1 uiCols
	'b_rrot "Reset rotation" uiBtn ;

|--- view
#tplane "X" "Y" "Z" "Auto" 0

:secview
	3 uiCols
	'totop "Top" uiBtn 'tofront "Front" uiBtn 'toside "Side" uiBtn
	1 uiCols
	'focussel "Center on node (F)" uiBtn
	'focusroot "Center on model" uiBtn
	'snap "Snap (grid, 15 deg)" uiSwitch
	0.45 uiProps
	"Grid (vox)" uiLabel 0.0625 8.0 'gstep uiDragf uiEx? 1? ( chgstep ) drop
	1 uiCols
	"Work plane (normal)" uiLabel
	'gsel 'tplane uiTabs ;

#azdeg #eldeg
:seclight
	'shadowon "Shadows" uiSwitch uiEx? 1? ( shadowon ss3dshadow! ) drop
	'rl_ao_on "Ambient occlusion" uiSwitch
	sun_az 360 * 32768 + 16 >> 'azdeg ! sun_el 360 * 32768 + 16 >> 'eldeg !
	0.45 uiProps
	"Sun azimuth" uiLabel 0 360 'azdeg uiDragi uiEx? 1? ( azdeg 16 << 360 / 'sun_az ! setsun ) drop
	"Sun height" uiLabel 4 90 'eldeg uiDragi uiEx? 1? ( eldeg 16 << 360 / 'sun_el ! setsun ) drop
	1 uiCols ;

#s1 1 #s2 1 #s3 0 #s4 0
#vscr 0 0

:nodetitle | -- "text"
	nsel? 0? ( drop "No node selected" ; ) drop
	ssmo_nodes sel "Node %d  (of %d)" sprint ;

:ui_props
	uiPanelBg
	'vscr fh flpady 2* - uiScroll
	nodetitle uiLabelC
	nsel? 1? (
		's1 "NODE" uiSection 1? ( secnode ) drop
		syncvars
		's2 "TRANSFORM" uiSection 1? ( secxform ) drop
		) drop
	's3 "VIEW" uiSection 1? ( secview ) drop
	's4 "LIGHT" uiSection 1? ( seclight ) drop
	uiEndScroll
	uiRest ;

|--- status
:basedoc | -- "name"
	'cpath c@ 0? ( drop "(unnamed)" ; ) drop 'cpath basename ;
:dirtymark | -- "text"
	modif 0? ( drop "" ; ) drop "*" ;

:statustxt | -- str
	msec msgt <? ( drop 'msg ; ) drop
	status 1 =? ( drop "saved" ; ) 2 =? ( drop "loaded" ; )
	3 =? ( drop "no valid file" ; ) 4 =? ( drop "warning: the .ssm uses another .ssv" ; )
	5 =? ( drop "no room (maximum nodes)" ; ) drop "" ;

:ui_status
	uiPanelBg
	statustxt modelabel ssmo_poses ssmo_nodes dirtymark basedoc
	"%s%s   |   %d nodes   |   %d poses   |   %s   %s" sprint uiLabel ;

|--- timeline
#tlx #tly #tlw #tlh #tspan 1000
#kdrag 0 #kcp #kcm #kp #km #kbest

:lastms | -- ms
	clip? 0? ( ; ) drop
	ccur ssmo_ckeys 0? ( ; ) 1- ccur ssmo_ckey@ nip ;
:calcspan
	lastms dup 4 / + 100 + 1000 max 'tspan ! ;
:phead | -- ms
	lastms 1? ( tm swap mod ; ) drop tm ;

:ms>x | ms -- x
	tlw tspan */ tlx + ;
:x>ms | x -- ms
	tlx - tspan tlw 1 max */ 0 max tspan min ;

:kcolor | k -- color
	ksel =? ( drop $ffffc040 ; ) drop $ff40a0e0 ;

:tl-grid
	$ff22303c 'fcolor !
	0 ( tspan <? dup ms>x tly 14 + 1 tlh 14 - frect 100 + ) drop
	$ff8fa3b5 'fcolor !
	0 ( tspan <? dup ms>x 3 + tly 1 + txat dup "%d" sprint txwrite 500 + ) drop ;

:tl-key | k --
	dup kcolor 'fcolor !
	dup ccur ssmo_ckey@ 'km ! 'kp !
	km ms>x 4 - tly 16 + 9 tlh 18 - frect
	$ffe0e0e0 'fcolor !
	km ms>x 7 + tly 18 + txat kp "P%d" sprint txwrite
	drop ;

:tl-pick | -- k/-1
	-1 'kbest !
	0 ( ccur ssmo_ckeys <? dup ccur ssmo_ckey@ nip ms>x sdlx - abs 7 <? ( over 'kbest ! ) drop 1+ ) drop
	kbest ;

:scrub
	sdlx x>ms 'tm ! 1 'showclip ! ;

:tl-down
	tl-pick -? ( drop 0 'kdrag ! scrub ; )
	dup 'ksel ! ccur ssmo_ckey@ 'tm ! 'pcur ! 1 'kdrag ! 1 'showclip ! ;

:kmove				| drag of the selected key: delete and add again at the new time
	sdlx x>ms 5 + 10 / 10 * dup 'tm !
	ksel ccur ssmo_ckey@ 'kcm ! 'kcp !
	kcm =? ( drop ; )
	ksel ccur ssmo_kdel
	kcp swap ccur ssmo_kadd 'ksel !
	mod! ;

:tl-held
	kdrag 1? ( drop kmove ; ) drop scrub ;

:timeline
	uiWinBox 'tlh ! 'tlw ! 'tly ! 'tlx !
	sdlb 1 nand? ( 0 'kdrag ! ) drop
	$ff0c1016 'fcolor ! tlx tly tlw tlh frect
	clip? 0? ( drop $ff8fa3b5 'fcolor ! tlx 8 + tly 8 + txat "No clip: press +Clip" txwrite ; ) drop
	calcspan
	tl-grid
	0 ( ccur ssmo_ckeys <? dup tl-key 1+ ) drop
	$ffff4040 'fcolor ! phead ms>x tly 1 tlh frect
	tlx tly tlw tlh uiZoneBox
	'tl-down uiDwn 'tl-held uiSel ;

:clipinfo | -- str
	clip? 0? ( drop "No clip" ; ) drop
	ccur ssmo_ckeys ccur ssmo_cname@ ssmo_clips ccur 1+ "Clip %d/%d  %s  (%d keys)" sprint ;
:poseinfo | -- str
	pose? 0? ( drop "No pose" ; ) drop
	ssmo_poses pcur 1+ "Pose %d/%d" sprint ;
:timeinfo | -- str
	phead "t = %d ms" sprint ;

:sl_pose
	ssmo_poses 0? ( drop "no poses" uiLabel ; ) drop
	"pose" 0 ssmo_poses 1- 'pcur uiSlideriL ;
:sl_clip
	ssmo_clips 0? ( drop "no clips" uiLabel ; ) drop
	"clip" 0 ssmo_clips 1- 'ccur uiSlideriL ;

:loadclipname
	clip? 0? ( drop ; ) drop
	lclip ccur =? ( drop ; ) drop
	ccur 'lclip !
	ccur ssmo_cname@ 'cname strcpy ;

:ui_timeline
	uiPanelBg
	clip? 1? ( ccur ssmo_cloop@ 'cloop ! ) drop
	loadclipname
	uiPush
	rowh uiN
	4 uiCols
	clipinfo uiLabel 'cname 31 uiInputLine
	poseinfo uiLabel timeinfo uiLabel
	1 uiCols
	uiRest
	rowh uiN
	'b_newpose "+Pose" uiNBtn "New pose from the rest transform" uiTooltip
	'b_duppose "Copy pose" uiNBtn
	'b_delpose "-Pose" uiNBtn
	'editpose "Edit pose" uiNToggle "Values and drag change the pose" uiTooltip
	'b_newclip "+Clip" uiNBtn 'b_cliprename "Rename" uiNBtn "Rename the clip" uiTooltip 'b_delclip "-Clip" uiNBtn
	'cloop "Loop" uiNToggle uiEx? 1? ( cloop ccur ssmo_cloop! mod! ) drop
	'b_addkey "+Key" uiNBtn "Current pose at the current time" uiTooltip
	'b_keypose "Key=Pose" uiNBtn "The selected key uses the current pose" uiTooltip
	'b_delkey "-Key" uiNBtn
	'showclip "Preview" uiNToggle 'playing "Play" uiNToggle
	uiLn
	uiRest
	rowh uiN
	2 uiCols sl_pose sl_clip 1 uiCols
	uiRest
	timeline
	uiPop ;

|--- menus
:tg | 'var --
	dup @ 1 xor swap ! ;

:menufile
	'gnew "New          Ctrl+N" uiMItem
	'gopen "Open...      Ctrl+O" uiMItem
	'savescene "Save         Ctrl+S" uiMItem
	'saveasdlg "Save as..." uiMItem
	uiMSep
	'gexit "Exit         ESC" uiMItem ;
:menuedit
	'undo "Undo         Ctrl+Z" uiMItem
	'redo "Redo         Ctrl+Y" uiMItem
	uiMSep
	'b_addchild "Add child" uiMItem
	'b_dup "Duplicate    Ctrl+D" uiMItem
	'b_del "Delete       Del" uiMItem
	'b_delbranch "Delete branch" uiMItem ;
:menuview
	[ 'showN tg ; ] "Nodes        F1" uiMItem
	[ 'showV tg ; ] "Properties   F2" uiMItem
	[ 'showT tg ; ] "Timeline     F3" uiMItem
	uiMSep
	'focussel "Center on node  F" uiMItem
	'focusroot "Center on model" uiMItem
	uiMSep
	'thNext "Next theme" uiMItem ;

:topbar
	uiPanelBg
	uiMenuBar
	'menufile "File" uiMenu
	'menuedit "Edit" uiMenu
	'menuview "View" uiMenu
	uiMenuEnd ;

|--- panels
:tlh# | -- px
	rowh 7 * 8 + ;

:viewbox			| the 3D view = what the panels leave free (same carving as interface, nothing is drawn)
	uiFull
	rh 8 + uiN uiRest
	rh 8 + uiS uiRest
	showT 1? ( tlh# uiS uiRest ) drop
	showN 1? ( 220 uiO uiRest ) drop
	showV 1? ( 250 uiE uiRest ) drop
	uiWinBox immBox ;

:interface
	1 'fscale !
	$ffffffff 'fcolor !
	uiFull
	rh 8 + uiN topbar uiRest
	rh 8 + uiS ui_status uiRest
	showT 1? ( tlh# uiS ui_timeline uiRest ) drop
	showN 1? ( 220 uiO ui_nodes uiRest ) drop
	showV 1? ( 250 uiE ui_props uiRest ) drop ;

:kk | -- 1/0		; letter keys: only in the 3D view, no popup, no Ctrl
	ppop 1? ( drop 0 ; ) drop
	ccmod 1? ( drop 0 ; ) drop
	inview ;

#spcdn 0

:ctrlkeys | key --
	<s> =? ( savescene ) <o> =? ( gopen ) <n> =? ( gnew )
	<z> =? ( undo ) <y> =? ( redo ) <d> =? ( b_dup )
	drop ;

:plainkeys | key --
	>esc< =? ( 0 'sdlkey ! gexit )		| el dialogo no debe recibir este ESC
	<w> =? ( kk 1? ( -0.05 'va ! ) drop )
	<s> =? ( kk 1? ( 0.05 'va ! ) drop )
	<a> =? ( kk 1? ( 0.01 'vl ! ) drop )
	<d> =? ( kk 1? ( -0.01 'vl ! ) drop )
	<q> =? ( kk 1? ( 0.01 'vu ! ) drop )
	<e> =? ( kk 1? ( -0.01 'vu ! ) drop )
	<f> =? ( kk 1? ( focussel ) drop )
	<tab> =? ( kk 1? ( selnext ) drop )
	<spc> =? ( kk 1? ( spcdn 0? ( addat ) drop 1 'spcdn ! ) drop )
	<ins> =? ( kk 1? ( b_dup ) drop ) <del> =? ( kk 1? ( b_del ) drop )
	<le> =? ( kk 1? ( gstep neg 0 0 nudge ) drop ) <ri> =? ( kk 1? ( gstep 0 0 nudge ) drop )
	<up> =? ( kk 1? ( 0 gstep 0 nudge ) drop ) <dn> =? ( kk 1? ( 0 gstep neg 0 nudge ) drop )
	<home> =? ( kk 1? ( 0 0 gstep neg nudge ) drop ) <end> =? ( kk 1? ( 0 0 gstep nudge ) drop )
	<pgup> =? ( kk 1? ( 0.1 scalestep ) drop ) <pgdn> =? ( kk 1? ( -0.1 scalestep ) drop )
	<f1> =? ( 'showN tg ) <f2> =? ( 'showV tg ) <f3> =? ( 'showT tg )
	drop ;

:keys | --
	sdlkey
	<ctrl> =? ( 1 'ccmod ! ) <ctr2> =? ( 1 'ccmod ! )
	>ctrl< =? ( 0 'ccmod ! ) >ctr2< =? ( 0 'ccmod ! )
	>w< =? ( 0 'va ! ) >s< =? ( 0 'va ! )
	>a< =? ( 0 'vl ! ) >d< =? ( 0 'vl ! )
	>q< =? ( 0 'vu ! ) >e< =? ( 0 'vu ! )
	>spc< =? ( 0 'spcdn ! )
	ppop 1? ( 2drop ; ) drop
	ccmod 1? ( drop ctrlkeys ; ) drop
	plainkeys ;

:hud
	fini
	uiStart 4 4 uiPad immFull
	keycam
	chgfields
	treebuild
	loadfields
	viewbox viewmouse	| first widget of the frame: its id does not change when the panels do
	interface
	uiFileDone? 1? ( dopend ) drop
	uiPopup? 'ppop !
	keys
	uiEnd
	fend
	sdlb 0? ( uiPopup? 0? ( playing 0? ( commit ) drop ) drop ) drop ;

:main
	vupdate
	clock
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
	"ssmedit r3dv" 1280 800 GLini GLInfo
	$fff vaini
	glgfx
	"media/ttf/VictorMono-Bold.ttf" 14 txload txfont
	rl_init
	IniShapes
	'SSVFILE dup 256 ss3dload ss3loadnames
	here 'undobuf ! SLOT 32 * 'here +!
	here 'tmpbuf ! SLOT 'here +!
	here 'savebuf ! SLOT 'here +!
	here 'sprlist ! $8000 'here +!
	here 'parlist ! $10000 'here +!
	buildsprites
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
