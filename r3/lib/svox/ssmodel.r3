| ssmodel.r3 - multi3dsprite: jerarquia de 3dsprites (nodos/huesos), poses y animaciones
| PHREDA 2026
|
| Una DESCRIPCION (archivo .ssm, compartida) es una lista de nodos con padre; una INSTANCIA
| (ssmo_inst) tiene su propio estado local/mundo y su transformacion raiz, asi muchas
| instancias comparten la misma descripcion.
| Cada nodo: sprite del .ssv (o -1 = hueso sin voxeles), padre (o -1 = raiz, siempre un indice
| MENOR que el del nodo), posicion/rotacion/escala LOCALES al padre, color, nombre.
| Posiciones en VOXELES (16.16, 1.0 = un voxel). El sprite se dibuja centrado en el nodo.
| Mundo (como ss3d): voxel = 0.01 * escala; escala del nodo = escala_raiz * producto de escalas.
| Rotaciones: quaternion unitario 16.16 (qx qy qz qw).
|
| ARCHIVO .ssm (little endian, todo d de 32 bits)
|   cabecera 48 bytes: "SSM1" nnodos nposes nclips nkeys npool ssvname(off pool) 0 0 0 0 0
|   nodos  nnodos*48:  spr parent x y z qx qy qz qw escala color nombre(off pool)
|   poses  nposes*nnodos*32: por nodo x y z qx qy qz qw escala (transformacion local absoluta)
|   clips  nclips*16:  nombre(off) primerkey nkeys flags(bit0 = loop)
|   keys   nkeys*8:    pose tiempo_ms   (ordenadas por tiempo; duracion = ultimo key)
|   pool   npool bytes: strings terminados en 0 (offset 0 = "")
|
| DESCRIPCION (armado)
|   ssmo_new    | nodos poses clips keys -- d     capacidades; queda como actual
|   ssmo_cur    | d --                            elige la descripcion actual
|   ssmo_node   | spr parent -- i                 (-1 si no entra o el padre no es menor)
|   ssmo_npos   | x y z i --     ssmo_nrot | qx qy qz qw i --     ssmo_nscale | s i --
|   ssmo_ncol   | color i --     ssmo_nname | "nombre" i --       ssmo_ssv! | "archivo.ssv" --
|   ssmo_qaxis  | ax ay az turnos -- qx qy qz qw  (eje unitario)
|   ssmo_pose   | -- p            nueva pose = copia de los nodos (nodos nuevos entran en todas las poses)
|   ssmo_pnode  | p nodo -- adr    ssmo_t! | x y z qx qy qz qw s adr --
|   ssmo_clip   | "nombre" loop -- c     ssmo_key | pose ms --   (al ultimo clip)
|   ssmo_snap   | adr --  ssmo_restore | adr --  ssmo_snapsize | -- bytes   (copia para undo)
|   ssmo_save   | "archivo.ssm" --        ssmo_load | "archivo.ssm" -- d (0 si falla; queda actual)
| EDICION (descripcion actual; ssmo_load deja lugar para agregar nodos/poses/clips)
|   ssmo_ndel   | i -- 1/0        borra un nodo hoja (los indices mayores bajan 1)
|   ssmo_npar!  | padre i -- 1/0  cambia el padre (-1 = raiz, sin ciclos) y reordena; ssmo_moved | viejo -- nuevo
|   ssmo_sort   | -- 1/0          deja todo padre antes que sus hijos (ssmo_moved da el nuevo indice)
|   ssmo_nspr!  | spr i --        ssmo_nrotate | ax ay az turnos i --  (gira en el eje local, eje unitario)
|   ssmo_qmul   | a4 b4 -- q4     quaternion a*b normalizado
|   ssmo_trotate | ax ay az turnos adr --  igual que nrotate sobre una transformacion (8 d: x y z qx qy qz qw s)
| EDICION DE POSES / CLIPS (descripcion actual)
|   ssmo_pdel    | p -- 1/0        borra la pose p (y sus keys; las poses mayores bajan 1)
|   ssmo_kadd    | pose ms c -- k  inserta un key en el clip c ordenado por tiempo (-1 si no entra)
|   ssmo_kdel    | k c --          borra el key k del clip c      ssmo_ckeys | c -- n
|   ssmo_ckey@   | k c -- pose ms  ssmo_cloop! | 0/1 c --   ssmo_cloop@ | c -- 0/1
|   ssmo_cname@  | c -- adr        ssmo_cname! | "nombre" c --  ssmo_cdel | c --  (con sus keys)
|   ssmo_ndup    | i -- j          duplica el nodo i (mismo padre, transformacion, color, nombre y filas de pose)
| INSTANCIA
|   ssmo_inst   | d -- m            ssmo_bind | m --        (pose de armado)
|   ssmo_rpos   | x y z m --  ssmo_rrot | qx qy qz qw m --  ssmo_rscale | s m --   (raiz, en mundo)
|   ssmo_pose!  | pose m --         ssmo_blend | pa pb t m --    ssmo_play | clip ms m --
|   ssmo_loc    | nodo m -- adr     (8 d editables: animacion por programa)
|   ssmo_hilite | nodo color m --   (nodo -1 = ninguno)   ssmo_wpos | nodo m -- x y z  (mundo)
|   ssmo_w2l    | x y z nodo m -- lx ly lz   punto del mundo (escala ss3d) -> voxeles locales del nodo
|                (necesita ssmo_update; sirve para arrastrar o ubicar un nodo con el mouse)
|   ssmo_update | m --              ssmo_world | nodo m -- adr (8 d: x y z qx qy qz qw s, en voxeles)
|   ssmo_draw   | 'ss3dset primero m -- siguiente    dibuja con instancias ss3d primero.. (usa 'ss3dset)
| CONSULTAS
|   ssmo_nodes ssmo_poses ssmo_clips ssmo_nadr ssmo_ssv ssmo_name | off -- adr

^r3/lib/mem.r3
^r3/lib/math.r3

#cur				| descripcion actual

| campos de la descripcion (qwords): 0 nodos 8 poses 16 clips 24 keys 32 pool(bytes)
|   40 pnodos 48 pposes 56 pclips 64 pkeys 72 ppool 80 capnodos 88 cappose 96 capclip 104 capkey
|   112 cappool 120 ssvname
:dset | val off --
	cur + ! ;
:dget | off -- val
	cur + @ ;

:alloc | bytes -- adr		; memoria cero, alineada a 8
	7 + -8 and
	here dup 0 pick3 cfill
	swap 'here +! ;

::ssmo_cur | d --
	'cur ! ;
::ssmo_nodes 0 dget ;
::ssmo_poses 8 dget ;
::ssmo_clips 16 dget ;
::ssmo_nadr | i -- adr		; registro del nodo (48 bytes)
	48 * 40 dget + ;
::ssmo_name | off -- adr
	72 dget + ;
::ssmo_ssv | -- adr
	120 dget 72 dget + ;

::ssmo_new | nodos poses clips keys -- d
	128 alloc 'cur !
	104 dset 96 dset 88 dset 80 dset
	4096 112 dset 1 32 dset
	80 dget 48 * alloc 40 dset
	88 dget 80 dget * 5 << alloc 48 dset
	96 dget 4 << alloc 56 dset
	104 dget 3 << alloc 64 dset
	4096 alloc 72 dset
	cur ;

|---- nodos
::ssmo_node | spr parent -- i
	0 dget 80 dget >=? ( 3drop -1 ; )		| spr parent n
	over <=? ( 3drop -1 ; )				| el padre debe ser menor
	ab[ dup ssmo_nadr >a
	-rot swap da!+ da!+				| spr parent
	0 da!+ 0 da!+ 0 da!+				| x y z
	0 da!+ 0 da!+ 0 da!+ 1.0 da!+			| qx qy qz qw
	1.0 da!+ $ffffff00 da!+ 0 da!+			| escala color nombre
	]ba
	0 ( 8 dget <? dup 80 dget * pick2 + 5 << 48 dget + pick2 ssmo_nadr 8 + 32 cmove 1+ ) drop
	dup 1+ 0 dset ;

::ssmo_npos | x y z i --
	ab[ ssmo_nadr 16 + >a da! -4 a+ da! -4 a+ da! ]ba ;
::ssmo_nrot | qx qy qz qw i --
	ab[ ssmo_nadr 32 + >a da! -4 a+ da! -4 a+ da! -4 a+ da! ]ba ;
::ssmo_nscale | s i --
	ssmo_nadr 36 + d! ;
::ssmo_ncol | color i --
	ssmo_nadr 40 + d! ;

:addname | "s" -- off
	count 1+							| s len
	32 dget 2dup + 112 dget >? ( 4drop 0 ; )	| s len off fin
	32 dset								| s len off
	dup >r 72 dget + -rot cmove r> ;

::ssmo_nname | "nombre" i --
	>r addname r> ssmo_nadr 44 + d! ;
::ssmo_ssv! | "archivo.ssv" --
	addname 120 dset ;

::ssmo_qaxis | ax ay az turnos -- qx qy qz qw
	2/ sincos >r >r					| ax ay az   (r: cos sin)
	rot r@ *. -rot swap r@ *. swap r@ *.		| ax*s ay*s az*s
	r> drop r> ;

|---- poses
::ssmo_pose | -- p
	8 dget 88 dget >=? ( drop -1 ; ) drop
	8 dget dup 80 dget * 5 << 48 dget +		| p pa
	0 ( 0 dget <? dup 5 << pick2 + over ssmo_nadr 8 + 32 cmove 1+ ) 2drop
	dup 1+ 8 dset ;

::ssmo_pnode | p nodo -- adr
	swap 80 dget * + 5 << 48 dget + ;

::ssmo_t! | x y z qx qy qz qw s adr --
	ab[ 28 + >a da! -4 a+ da! -4 a+ da! -4 a+ da! -4 a+ da! -4 a+ da! -4 a+ da! -4 a+ da! ]ba ;

|---- clips
::ssmo_clip | "nombre" loop -- c
	16 dget 96 dget >=? ( drop 2drop -1 ; ) drop
	swap addname 16 dget				| loop off c
	ab[ dup 4 << 56 dget + >a
	-rot da!+ 24 dget da!+ 0 da!+ da!+		| nombre primerkey 0 loop
	]ba
	dup 1+ 16 dset ;

::ssmo_key | pose ms --
	16 dget 0? ( 3drop ; ) drop
	24 dget 104 dget >=? ( 3drop ; ) drop
	ab[ 24 dget 3 << 64 dget + >a swap da!+ da!+ ]ba
	24 dget 1+ 24 dset
	16 dget 1- 4 << 56 dget + 8 + dup d@ 1+ swap d! ;

|---- edicion de la jerarquia
#sperm * 4096
#sinv * 4096
#splc * 1024
#sbuf * 49152
#srow * 32768

:sparok? | i -- 1/0		; el padre ya esta ubicado (o es raiz)
	ssmo_nadr 4 + d@ -? ( drop 1 ; ) 'splc + c@ ;

:place | k i -- k'		; ubica el nodo i en el lugar k si su padre ya esta ubicado
	dup sparok? 0? ( 2drop ; ) drop
	dup pick2 2 << 'sperm + d! 1 swap 'splc + c! 1+ ;

:sortpass | k -- k'
	0 ( 0 dget <? dup 'splc + c@ 0? ( rot pick2 place -rot ) drop 1+ ) drop ;

:permnode | k --
	dup 48 * 'sbuf +					| k b
	over 2 << 'sperm + d@ ssmo_nadr over swap 48 cmove
	nip dup 4 + d@ -? ( 2drop ; )			| b padre
	2 << 'sinv + d@ swap 4 + d! ;

:permpose | p --
	80 dget * 5 << 48 dget +				| so
	0 ( 0 dget <? dup 5 << 'srow + over 2 << 'sperm + d@ 5 << pick3 + 32 cmove 1+ ) drop
	'srow 0 dget 5 << cmove ;

::ssmo_sort | -- 1/0		; todo padre antes que sus hijos (orden estable); 0 si hay ciclo
	0 dget 1024 >? ( drop 0 ; ) drop
	'splc 0 1024 cfill
	0 0 ( 0 dget <? swap sortpass swap 1+ ) drop	| k = nodos ubicados
	0 dget <? ( drop 0 ; ) drop
	0 ( 0 dget <? dup dup 2 << 'sperm + d@ 2 << 'sinv + d! 1+ ) drop
	0 ( 0 dget <? dup permnode 1+ ) drop
	40 dget 'sbuf 0 dget 48 * cmove
	0 ( 8 dget <? dup permpose 1+ ) drop
	1 ;

::ssmo_moved | viejo -- nuevo		; indice nuevo de un nodo despues de ssmo_sort
	2 << 'sinv + d@ ;

:anc? | p i -- 1/0		; i es ancestro de p (o p mismo)
	swap ( -1 >? dup pick2 =? ( 3drop 1 ; ) drop ssmo_nadr 4 + d@ ) 2drop 0 ;

::ssmo_npar! | padre i -- 1/0
	swap -1 max swap				| pa ti
	-? ( 2drop 0 ; )
	0 dget >=? ( 2drop 0 ; )
	over 0 dget >=? ( 3drop 0 ; ) drop
	2dup anc? 1? ( 3drop 0 ; ) drop
	ssmo_nadr 4 + d!
	ssmo_sort ;

:shiftrecs | adr stride cnt --	; sube cada registro una posicion (adr = destino del primero)
	ab[ rot >a
	( 1? 1- a> dup pick3 + pick3 cmove over a+ ) 2drop ]ba ;

::ssmo_ndel | i -- 1/0		; solo nodos hoja
	-? ( drop 0 ; )
	0 dget >=? ( drop 0 ; )
	0 ( 0 dget <? dup ssmo_nadr 4 + d@ pick2 =? ( 3drop 0 ; ) drop 1+ ) drop
	40 dget over 48 * + 48 0 dget pick3 - 1- shiftrecs
	0 ( 8 dget <? dup 80 dget * 5 << 48 dget + pick2 5 << + 32 0 dget pick4 - 1- shiftrecs 1+ ) drop
	0 ( 0 dget 1- <? dup ssmo_nadr 4 + dup d@ pick3 >? ( 1- over d! 0 ) drop drop 1+ ) drop
	drop 0 dget 1- 0 dset 1 ;

::ssmo_nspr! | spr i --
	ssmo_nadr d! ;

::ssmo_ndup | i -- j
	dup ssmo_nadr dup d@ swap 4 + d@ ssmo_node	| i j
	-? ( nip ; )
	dup ssmo_nadr 8 + pick2 ssmo_nadr 8 + 40 cmove
	0 ( 8 dget <? dup 80 dget * dup pick3 + 5 << 48 dget + swap pick4 + 5 << 48 dget + 32 cmove 1+ ) drop
	nip ;

|---- edicion de clips / keys / poses
:shiftup | adr stride cnt --	; baja cada registro (inserta lugar): copia de atras hacia adelante
	ab[ dup 1- pick2 * pick3 + >a rot drop
	( 1? 1- a> dup pick3 + swap pick3 cmove over neg a+ ) 2drop ]ba ;

:findins | kf n ms -- kf n j		; primer key del clip con tiempo > ms
	0 ( pick2 <?
		dup pick4 + 3 << 64 dget + 4 + d@ pick2 >? ( drop nip ; ) drop
		1+ ) nip ;

:bumpkf | c delta --		; corre el primer key de los clips siguientes a c
	swap 1+ ( 16 dget <? dup 4 << 56 dget + 4 + pick2 over d@ + swap d! 1+ ) 2drop ;

::ssmo_kadd | pose ms c -- k
	-? ( 3drop -1 ; )
	16 dget >=? ( 3drop -1 ; )
	24 dget 104 dget >=? ( 4drop -1 ; ) drop
	ab[
	dup 4 << 56 dget +					| pose ms c ca
	dup 4 + d@ over 8 + d@				| pose ms c ca kf kn
	pick4 findins						| pose ms c ca kf kn j
	rot over + 3 << 64 dget + >a		| pose ms c ca kn j		A = lugar del key
	a> 8 24 dget 3 << 64 dget + a> - 3 >> shiftup
	>r 1+ swap 8 + d!					| pose ms c
	1 bumpkf							| pose ms
	a> 4 + d! a> d!
	24 dget 1+ 24 dset
	r> ]ba ;

::ssmo_kdel | k c --
	-? ( 2drop ; )
	16 dget >=? ( 2drop ; )
	over -? ( 3drop ; )
	over 4 << 56 dget + 8 + d@ >=? ( 3drop ; ) drop	| k c
	dup 4 << 56 dget +					| k c ca
	dup 8 + d@ 1- over 8 + d!
	4 + d@ rot +						| c pos
	3 << 64 dget + 8					| c a 8
	24 dget 3 << 64 dget + pick2 - 3 >> 1- shiftrecs
	24 dget 1- 24 dset
	-1 bumpkf ;

::ssmo_ckeys | c -- n
	4 << 56 dget + 8 + d@ ;
::ssmo_ckey@ | k c -- pose ms
	4 << 56 dget + 4 + d@ + 3 << 64 dget + dup d@ swap 4 + d@ ;
::ssmo_cloop! | loop c --
	4 << 56 dget + 12 + d! ;
::ssmo_cloop@ | c -- 0/1
	4 << 56 dget + 12 + d@ 1 and ;
::ssmo_cname@ | c -- adr
	4 << 56 dget + d@ ssmo_name ;
::ssmo_cname! | "nombre" c --
	>r addname r> 4 << 56 dget + d! ;

::ssmo_cdel | c --
	-? ( drop ; )
	16 dget >=? ( drop ; )
	( dup ssmo_ckeys 1? drop 0 over ssmo_kdel ) drop
	dup 4 << 56 dget + 16 16 dget pick3 - 1- shiftrecs
	drop 16 dget 1- 16 dset ;

:keypose | k c -- pose
	4 << 56 dget + 4 + d@ + 3 << 64 dget + d@ ;

:cleanpose | p c -- p c	; quita los keys de la pose p en el clip c (de atras hacia adelante)
	dup ssmo_ckeys ( 1? 1-			| p c k
		dup pick2 keypose
		pick3 =? ( over pick3 ssmo_kdel ) drop
		) drop ;

::ssmo_pdel | p -- 1/0
	-? ( drop 0 ; )
	8 dget >=? ( drop 0 ; )
	0 ( 16 dget <? cleanpose 1+ ) drop
	0 ( 24 dget <? dup 3 << 64 dget + dup d@ pick3 >? ( 1- over d! 0 ) drop drop 1+ ) drop
	dup 80 dget * 5 << 48 dget +		| p adr
	80 dget 5 << 8 dget pick3 - 1- shiftrecs
	drop 8 dget 1- 8 dset 1 ;

|---- archivo
#hdr * 48
::ssmo_save | "archivo.ssm" --
	'hdr 0 48 cfill
	"SSM1" d@ 'hdr d!
	0 dget 'hdr 4 + d! 8 dget 'hdr 8 + d! 16 dget 'hdr 12 + d! 24 dget 'hdr 16 + d!
	32 dget 'hdr 20 + d! 120 dget 'hdr 24 + d!
	'hdr 48 pick2 save
	40 dget 0 dget 48 * pick2 append
	0 ( 8 dget <? dup 80 dget * 5 << 48 dget + 0 dget 5 << pick3 append 1+ ) drop
	56 dget 16 dget 4 << pick2 append
	64 dget 24 dget 3 << pick2 append
	72 dget 32 dget pick2 append
	drop ;

| la imagen del archivo: cabecera (d): magic nnodos nposes nclips nkeys npool ssvname
:ldneed | base -- bytes
	dup 4 + d@ 48 * 48 +
	over 8 + d@ pick2 4 + d@ * 5 << +
	over 12 + d@ 4 << +
	over 16 + d@ 3 << +
	swap 20 + d@ + ;

:okpar | -- 1/0		; todo padre es -1 o menor que el nodo
	0 ( 0 dget <? dup 48 * 40 dget + 4 + d@ over >=? ( 2drop 0 ; ) drop 1+ ) drop 1 ;

:ldcp | dst n --		; copia n bytes desde A (el archivo) y avanza A
	a> over a+ swap cmove ;

::ssmo_load | "archivo.ssm" -- d
	here swap load here -				| bytes leidos
	48 <? ( drop 0 ; )
	here d@ "SSM1" d@ <>? ( 2drop 0 ; ) drop
	here ldneed <? ( drop 0 ; )
	here swap 'here +!					| base ; la imagen queda reservada, la descripcion es una copia
	dup 4 + d@ 256 + over 8 + d@ 8 + pick2 12 + d@ 8 + pick3 16 + d@ 64 + ssmo_new drop
	dup 20 + d@ 4096 + dup alloc 72 dset 112 dset
	ab[ dup 48 + >a
	40 dget over 4 + d@ 48 * ldcp
	0 ( over 8 + d@ <? dup 80 dget * 5 << 48 dget + pick2 4 + d@ 5 << ldcp 1+ ) drop
	56 dget over 12 + d@ 4 << ldcp
	64 dget over 16 + d@ 3 << ldcp
	72 dget over 20 + d@ ldcp ]ba
	dup 4 + d@ 0 dset dup 8 + d@ 8 dset dup 12 + d@ 16 dset
	dup 16 + d@ 24 dset dup 20 + d@ 32 dset 24 + d@ 120 dset
	okpar 0? ( ; ) drop
	cur ;

|---- copia en memoria de la descripcion actual (para undo)
| cabecera: nodos poses clips keys pool (d), relleno hasta 32 bytes, luego los bloques de ssmo_save
:snp | p src n -- p'	; agrega n bytes a la copia
	dup >r pick2 -rot cmove r> + ;
:rsp | p dst n -- p'	; lee n bytes de la copia
	dup >r pick2 swap cmove r> + ;

::ssmo_snapsize | -- bytes
	0 dget 48 * 32 +
	8 dget 0 dget * 5 << +
	16 dget 4 << +
	24 dget 3 << +
	32 dget + ;

::ssmo_snap | adr --
	dup 0 4 fill
	0 dget over d! 8 dget over 4 + d! 16 dget over 8 + d! 24 dget over 12 + d! 32 dget over 16 + d!
	32 +
	40 dget 0 dget 48 * snp
	0 ( 8 dget <? swap over 80 dget * 5 << 48 dget + 0 dget 5 << snp swap 1+ ) drop
	56 dget 16 dget 4 << snp
	64 dget 24 dget 3 << snp
	72 dget 32 dget snp
	drop ;

::ssmo_restore | adr -- ; una copia tomada de la descripcion actual
	dup d@ 0 dset dup 4 + d@ 8 dset dup 8 + d@ 16 dset dup 12 + d@ 24 dset dup 16 + d@ 32 dset
	32 +
	40 dget 0 dget 48 * rsp
	0 ( 8 dget <? swap over 80 dget * 5 << 48 dget + 0 dget 5 << rsp swap 1+ ) drop
	56 dget 16 dget 4 << rsp
	64 dget 24 dget 3 << rsp
	72 dget 32 dget rsp
	drop ;

|---- quaterniones 16.16
:qnorm | x y z w -- x y z w
	pick3 dup *. pick3 dup *. + pick2 dup *. + over dup *. + sqrt.	| x y z w n
	0? ( drop 4drop 0 0 0 1.0 ; )
	swap over /. >r swap over /. >r swap over /. >r /. r> r> r> ;

:qmulba | -- qx qy qz qw	; B * A normalizado (quaternions dword en +12 de cada registro)
	b> 24 + d@ a> 12 + d@ *. b> 12 + d@ a> 24 + d@ *. + b> 16 + d@ a> 20 + d@ *. + b> 20 + d@ a> 16 + d@ *. -
	b> 24 + d@ a> 16 + d@ *. b> 12 + d@ a> 20 + d@ *. - b> 16 + d@ a> 24 + d@ *. + b> 20 + d@ a> 12 + d@ *. +
	b> 24 + d@ a> 20 + d@ *. b> 12 + d@ a> 16 + d@ *. + b> 16 + d@ a> 12 + d@ *. - b> 20 + d@ a> 24 + d@ *. +
	b> 24 + d@ a> 24 + d@ *. b> 12 + d@ a> 12 + d@ *. - b> 16 + d@ a> 16 + d@ *. - b> 20 + d@ a> 20 + d@ *. -
	qnorm ;

| un quaternion suelto se guarda en la memoria libre (here .. here+15) con forma de registro
:>q | qx qy qz qw -- reg	; reg + 12 = donde quedo
	here 12 + d! here 8 + d! here 4 + d! here d!
	here 12 - ;

::ssmo_qmul | ax ay az aw bx by bz bw -- qx qy qz qw
	ab[
	here 28 + d! here 24 + d! here 20 + d! here 16 + d!
	here 12 + d! here 8 + d! here 4 + d! here d!
	here 4 + >a here 12 - >b qmulba
	]ba ;

::ssmo_trotate | ax ay az turnos adr --	; q = q * giro local (adr = x y z qx qy qz qw s)
	ab[ >b ssmo_qaxis >q >a qmulba
	b> 24 + d! b> 20 + d! b> 16 + d! b> 12 + d! ]ba ;
::ssmo_nrotate | ax ay az turnos i --	; q = q * giro local
	ssmo_nadr 8 + ssmo_trotate ;

| v + w*t + q x t   (t = 2 q x v) ; B = registro del quaternion ; conserva A y B
| usa here+32 .. here+79 : v (x y z) y t (x y z)
:qrot | x y z -- x y z
	a> >r here 32 + >a
	a> 16 + ! a> 8 + ! a> !
	b> 16 + d@ a> 16 + @ *. b> 20 + d@ a> 8 + @ *. - 2* a> 24 + !
	b> 20 + d@ a> @ *. b> 12 + d@ a> 16 + @ *. - 2* a> 32 + !
	b> 12 + d@ a> 8 + @ *. b> 16 + d@ a> @ *. - 2* a> 40 + !
	a> @ b> 24 + d@ a> 24 + @ *. + b> 16 + d@ a> 40 + @ *. + b> 20 + d@ a> 32 + @ *. -
	a> 8 + @ b> 24 + d@ a> 32 + @ *. + b> 20 + d@ a> 24 + @ *. + b> 12 + d@ a> 40 + @ *. -
	a> 16 + @ b> 24 + d@ a> 40 + @ *. + b> 12 + d@ a> 32 + @ *. + b> 16 + d@ a> 24 + @ *. -
	r> >a ;

:qpack | qx qy qz qw -- rp		; 4 x 16 bits (2.14), como ss3d packq
	2 >> $ffff and 48 << swap
	2 >> $ffff and 32 << or swap
	2 >> $ffff and 16 << or swap
	2 >> $ffff and or ;

|---- instancias: 0 desc | 8 loc | 16 wld | 24 x 32 y 40 z | 48 qx 56 qy 64 qz 72 qw | 80 escala
#im #td
:mcap td 80 + @ ;
:setim | m --
	dup 'im ! @ 'td ! ;
:mnn td @ ;
:mpn td 40 + @ ;
:mpp td 48 + @ ;
:mpc td 56 + @ ;
:mpk td 64 + @ ;
:mloc im 8 + @ ;
:mwld im 16 + @ ;

::ssmo_bind | m --
	setim
	0 ( mnn <? dup 5 << mloc + over 48 * mpn + 8 + 32 cmove 1+ ) drop ;

::ssmo_inst | d -- m
	112 alloc swap over ! dup setim
	td 80 + @ 5 << dup alloc im 8 + ! alloc im 16 + !
	1.0 im 72 + ! 1.0 im 80 + ! -1 im 88 + !
	im ssmo_bind ;

::ssmo_rpos | x y z m --
	setim im 40 + ! im 32 + ! im 24 + ! ;
::ssmo_rrot | qx qy qz qw m --
	setim im 72 + ! im 64 + ! im 56 + ! im 48 + ! ;
::ssmo_rscale | s m --
	setim im 80 + ! ;
::ssmo_hilite | nodo color m --
	setim im 96 + ! im 88 + ! ;
::ssmo_loc | nodo m -- adr
	setim 5 << mloc + ;
::ssmo_world | nodo m -- adr
	setim 5 << mwld + ;

|---- mundo
:upnode | i --				; usa A (local) y B (mundo del padre)
	dup 48 * mpn + 4 + d@			| i padre
	-? ( drop dup 5 << mwld + swap 5 << mloc + 32 cmove ; )
	5 << mwld + >b				| i
	dup 5 << mloc + >a			| i
	5 << mwld +					| wd
	a> d@ b> 28 + d@ *. a> 4 + d@ b> 28 + d@ *. a> 8 + d@ b> 28 + d@ *.
	qrot						| wd x y z
	b> 8 + d@ + pick3 8 + d!
	b> 4 + d@ + pick2 4 + d!
	b> d@ + over d!
	qmulba							| wd qx qy qz qw
	pick4 24 + d! pick3 20 + d! pick2 16 + d! over 12 + d!
	b> 28 + d@ a> 28 + d@ *. swap 28 + d! ;

::ssmo_update | m --
	setim ab[ 0 ( mnn <? dup upnode 1+ ) drop ]ba ;

|---- dibujo (ss3dset por puntero: la biblioteca no depende de GL)
#dxt #dnext #dk			| parametros de ssmo_draw para todos los nodos
:ncolor | i -- color			; color del nodo (o el de resaltado)
	dup im 88 + @ =? ( 2drop im 96 + @ ; ) drop
	48 * mpn + 40 + d@ ;

:rootq | -- reg			; quaternion de la raiz de la instancia
	im 48 + @ im 56 + @ im 64 + @ im 72 + @ >q ;

:worldq | wadr -- qx qy qz qw	; raiz * mundo del nodo ; usa A y B
	>a rootq >b qmulba ;

:nodepos | dk -- x y z			; posicion en el mundo; B = registro mundo del nodo
	dup b> 8 + d@ *. >r
	dup b> 4 + d@ *. >r
	b> d@ *. r> r>
	b> >r rootq >b qrot r> >b
	rot im 24 + @ + -rot swap im 32 + @ + swap im 40 + @ + ;

:drawnode | i --			; usa A (indice) y B (mundo del nodo)
	dup 48 * mpn + d@ -? ( 2drop ; ) drop
	dup >a 5 << mwld + >b
	dk nodepos
	im 80 + @ b> 28 + d@ *.				| x y z escala
	a> >r b> >a here 12 - >b qmulba qpack r> >a swap	| x y z rp escala ; nodepos dejo la raiz en here
	a> 48 * mpn + d@ a> ncolor
	dnext dxt ex
	1 'dnext +! ;

::ssmo_wpos | nodo m -- x y z		; posicion del nodo en el mundo (escala de ss3d)
	setim ab[ 5 << mwld + >b
	im 80 + @ 0.01 *. nodepos ]ba ;

:invq | qx qy qz qw --			; B = el quaternion inverso
	>r rot neg rot neg rot neg r> >q >b ;

:relpos | x y z px py pz -- dx dy dz
	>r >r >r rot r> - rot r> - rot r> - ;

:parentframe | x y z p -- dx dy dz s	; punto relativo al padre, B = su giro inverso, s = su escala
	-? ( drop
		im 24 + @ im 32 + @ im 40 + @ relpos
		im 48 + @ im 56 + @ im 64 + @ im 72 + @ invq
		1.0 ; )
	dup >r im ssmo_wpos relpos r> 5 << mwld +		| dx dy dz wadr
	dup 28 + d@ >r worldq invq r> ;

::ssmo_w2l | x y z nodo m -- lx ly lz
	setim
	48 * mpn + 4 + d@				| x y z padre
	ab[
	parentframe >r qrot r>
	im 80 + @ 0.01 *. *. 1 max >a	| A = divisor
	rot a> /. rot a> /. rot a> /.
	]ba ;

::ssmo_draw | 'set primero m -- siguiente
	dup ssmo_update setim 'dnext ! 'dxt !
	im 80 + @ 0.01 *. 'dk !
	ab[ 0 ( mnn <? dup drawnode 1+ ) drop ]ba
	dnext ;

|---- animacion: poses
::ssmo_pose! | pose m --
	setim mcap * 5 << mpp + mloc swap mnn 5 << cmove ;

#ft					| t de la mezcla, para todos los nodos
:lerp | a b t -- v
	>r over - r> *. + ;
:lst | d off --				; d[off] = lerp(A[off], B[off], t); usa A y B
	dup a> + d@ over b> + d@ ft lerp
	-rot + d! ;
:qd | off -- p				; usa A y B
	dup a> + d@ swap b> + d@ *. ;
:bq | f off -- f v			; f = t con el signo del quaternion ; usa A y B
	dup a> + d@ 1.0 ft - *. swap b> + d@ pick2 *. + ;
:sft | dot -- f
	-? ( drop ft neg ; ) drop ft ;
:blend8 | a b d --			; usa A y B
	rot >a swap >b
	dup 0 lst dup 4 lst dup 8 lst dup 28 lst
	12 qd 16 qd + 20 qd + 24 qd + sft
	12 bq swap 16 bq swap 20 bq swap 24 bq nip
	qnorm
	pick4 24 + d! pick3 20 + d! pick2 16 + d! swap 12 + d! ;

:blendnode | pa pb i -- pa pb i
	dup 5 << pick3 over + pick3 pick2 + rot mloc + blend8 ;

::ssmo_blend | pa pb t m --
	setim 'ft !
	mcap * 5 << mpp + swap mcap * 5 << mpp + swap
	ab[ 0 ( mnn <? blendnode 1+ ) 3drop ]ba ;

|---- animacion: clips
:wrapt | t dur loop -- t'	; repite o se queda en el final
	1? ( drop 0 >? ( mod ; ) min ; ) drop min ;

:findk | keys n t -- keys n t k
	0 ( pick2 1- <?
		dup 1+ 3 << pick4 + 4 + d@ pick2 >? ( drop ; ) drop
		1+ ) ;

::ssmo_play | clip ms m --
	setim
	0 max swap 4 << mpc +				| t clip
	dup 8 + d@ 0? ( 3drop ; ) drop
	dup 12 + d@ 1 and >r
	dup 4 + d@ 3 << mpk + swap 8 + d@	| t keys n
	rot									| keys n t
	pick2 pick2 1- 3 << + 4 + d@		| keys n t dur
	r> wrapt							| keys n t
	findk								| keys n t k
	dup 1+ pick3 >=? ( drop 3 << pick3 + d@ >r 3drop r> im ssmo_pose! ; ) drop
	3 << pick3 + rot drop rot drop		| t key
	dup d@ over 8 + d@ rot				| t pa pb key
	dup 4 + d@ swap 12 + d@ over -		| t pa pb t0 dur
	1 max swap pick4 swap -				| t pa pb dur t-t0
	16 << swap /						| t pa pb u
	>r >r nip r> r>
	im ssmo_blend ;
