| str2vox - make voxel with a string descr
| PHREDA 2026
|
| point in 12-12-12 format
| erosion+grow+color
|MEM 128
^r3/util/glgfx.r3
^r3/lib/svox/ss3d.r3
^r3/lib/svox/ssmulti.r3
^r3/lib/rand.r3
^r3/lib/color.r3

#eye 0 0 0
#to 0 0 0
#up 0 1.0 0
#giro 0.1 #alto 0.08
#mx #my	


#vsizex #vsizey #vsizez	| size
#vcolor1 #vcolor2 #vatr	| colors
#p0
#vm1 #vm2 #vm3 | modifications
#vmx #vmy #vmz	| espejo: copia = k - coordenada guardada ; -1 = sin espejo

:get32 | v -- x y z 
	dup 8 >> $1f and 
	over 16 >> $1f and 
	rot  24 >> $1f and ;

:get32p | v -- p ; $xxxzzzyyy
	dup 8 >> $1f and 24 <<
	over 16 >> $1f and vsizey 1- swap - 0 max 12 << or
	swap 24 >> $1f and vsizez 1- swap - 0 max or ;

:get32c | v -- color-rgbM
	dup 5 >> $f8 and dup 5 >> or 24 << swap
	dup 13 >> $f8 and dup 5 >> or 16 << swap
	21 >> $f8 and dup 5 >> or 8 << or or ;
	
:execol
	vm3 0? ( drop vcolor1 vatr or ; )
	vcolor1 8 >> vcolor2 8 >>
	rot randmax 3 << dup 5 >> or | 0 .. ff
	colmix | c1 c2 a -- c
	8 << vatr or ;

| ssm_fill   | color x0 z0 l0 --  
| ssm_erase  | x0 z0 l0 --        
| ssm_paint  | color x0 z0 l0 --  
:filvox >r >r >r execol r> r> r> ssm_fillv ;
:eravox ssm_erasev ;
:paivox >r >r >r execol r> r> r> ssm_paintv ;
	
#listype 'filvox 'eravox 'paivox 'filvox 
#vectype 'filvox
		
| escribe en x,y,z y en sus copias; lo que cae fuera de la caja se descarta
:put1 | x z y --
	vectype ex ;

:puty | x z y --
	pick2 pick2 pick2 put1
	vmy -? ( 4drop ; ) swap - put1 ;

:putz | x z y --
	pick2 pick2 pick2 puty
	vmz -? ( 4drop ; ) rot - swap puty ;

:putx | x z y --
	pick2 pick2 pick2 putz
	vmx -? ( 4drop ; ) >r rot r> swap - -rot putz ;

:vox1 | p --
	dup 24 >> $fff and	| x
	over $fff and		| z
	rot 12 >> $fff and	| y
	putx ;

:rand1- | v -- v
	rand $001001001 and 
	over $7ff7ff7ff + | add $7ff to every channel (only 0 give me a 0 in 11 pos)
	11 >> and - ; | when 0 then erase the chanel
	
| grow: bloque de 2x2x2, un bit de i por eje
:vox8 | p --
	rand1-
	0 ( 8 <?
		dup $4 and 22 <<
		over $2 and 11 << or
		over $1 and or	| p i ofs
		pick2 + vox1
		1+ ) 2drop ;

:exevox | p --
	vm1 1? ( 32 randmax >? ( 2drop ; ) ) drop | erosion
	vm2 1? ( 32 randmax >? ( drop vox8 ; ) ) drop | grow
	vox1 ;

#vecbox 'exevox
:exevvv vecbox ex ;
	
| DDA line
:ln-fix | p -- P		; 16 bits de fraccion por eje
	dup $1f000000 and 34 <<
	over $1f000 and 25 << or
	swap $1f and 16 << or
	| medio voxel +-32 : los empates suben en x,y,z del texto (y,z van invertidos)
	$8020 42 << $7fe0 21 << or $7fe0 or + ;

:ln-vox | P -- p
	dup 34 >> $1f000000 and
	over 25 >> $1f000 and or
	swap 16 >> $1f and or ;

:axd | p0 p1 sh -- p0 p1 d
	2dup >> $fff and pick3 rot >> $fff and - ;
	
:voxline | p0 p1
	0 axd >r 12 axd >r					| p0 p1		R: dl dz
	24 >> over 24 >> -					| p0 dx		(x: ultimo uso de p1, sin mascara)
	r> r>								| p0 dx dz dl
	pick2 abs pick2 abs max over abs max 1 max	| p0 dx dz dl n
	swap 16 << over /					| p0 dx dz n I
	rot 16 << pick2 / 21 << +			| p0 dx n I
	rot 16 << pick2 / 42 << +			| p0 n I
	-rot 1+ >r ln-fix r>				| I P n+1
	( 1? 1-
		over ln-vox exevox
		swap pick2 + swap ) 3drop ;

| bittrick, order 12 bit x y z
:pminmax | p0 p1 -- min max	; por eje, campos 0..2047
	2dup swap $800800800 or swap - $800800800 and	| p0 p1 d	(bit 11 if p0>=p1)
	dup 11 >> -										| p0 p1 m	($7ff when p0>=p1)
	pick2 pick2 xor and								| p0 p1 t
	rot over xor -rot xor ;
	
#cntv
:every 
	cntv 24 >> $fff and ( 1? 1-
		over exevvv
		swap $1000000 + swap
		) 2drop	;
	
:everz | p0 cz p0' -- p0 cz
	cntv 12 >> $fff and ( 1? 1-
		over every
		swap $1000 + swap
		) 2drop	;

:voxbox | p0 p1 --
	pminmax | now p0 have mins and p1 have maxs
	over - $001001001 + 'cntv !
	cntv $fff and ( 1? 1- | traverse z
		over everz
		swap 1+ swap
		) 2drop ;
		
| calc center and rad
#esum
		
:distc | p sh -- q
	swap over >> $fff and 2*
	esum pick2 >> $fff and -
	16 << swap cntv swap >> $fff and / dup *.
	;
	
:elipse | p --
	dup 24 distc over 12 distc + over 0 distc +
	1.0 >? ( 2drop ; ) drop
	exevox ;

| cuna: triangulo punto0, XYZ y la esquina bajo/sobre XYZ a la altura de punto0
#wsh 	| eje del perfil (24=x 0=z) y punto0

:wedge | p --
	dup 12 >> $fff and p0 12 >> $fff and - abs cntv wsh >> $fff and *	| p dy*n
	over wsh >> $fff and p0 wsh >> $fff and - abs 1+ cntv 12 >> $fff and *
	>=? ( 2drop ; ) drop
	exevox ;

| cilindro: si dos lados son iguales el eje es el tercero, sino Y
#cax		| campo del eje (24=x 12=y 0=z)

:axsel | dx dy dz -- sh
	pick2 pick2 -
	0? ( drop nip =? ( drop 12 ; ) drop 0 ; ) drop
	=? ( 2drop 24 ; )
	2drop 12 ;

:cylaxis | p0 p1 -- p0 p1 sh
	24 axd abs >r 12 axd abs >r
	0 axd abs r> r> swap rot	| p0 p1 dx dy dz
	axsel ;

:dq | p q sh -- p q
	cax =? ( drop ; )
	pick2 swap distc + ;

:cylinder | p --
	0 24 dq 12 dq 0 dq
	1.0 >? ( 2drop ; ) drop
	exevox ;


| FORMATO: "v___" + ordenes de 4 caracteres: tipo a b c (valor = char & $1f, 0..31: @=0 A=1 .. _=31)
|   v___ : tamanio-1 en x,y,z (y = alto). La primera letra no se verifica.
|
| tipo:  columna = tipo & 7 , fila = (tipo >> 3) & 7
|      0    1    2    3    4    5    6    7
|      @    A    B    C    D    E    F    G	| agrega
|      H    I    J    K    L    M    N    O	| quita
|      P    Q    R    S    T    U    V    W	| pinta
|      mod  cunaX cunaZ cil punto linea caja esfera
| las minusculas (a..g i..o q..w) hacen lo mismo que las mayusculas
|
| columna 0, modificadores (aqui la fila elige el modificador):
|   @ rgb   color1
|   H rgb   color2
|   P abc   atributo: c&3 | (b&7)<<2 | (a&7)<<5
|   X egm   erosion e/32 , crecimiento 2x2x2 g/32 , m = rango de mezcla color1..color2
|           mezcla = randmax(m)*8 sobre 255 : m=0 o 1 color1 solo (sin variacion),
|           m=16 hasta la mitad , m=31 (_) casi todo el rango
|   ` xyz   punto0 sin dibujar
|   h xyz   espejo: copia = k - coordenada , por eje ; 0 = sin espejo (31 = simetrico en 32)
|   p x     libres
|
| columnas 1..7, xyz = punto
|   cuna    perfil triangular: de fino en punto0 a toda la altura en xyz, extruido en el otro eje
|   cil     en la caja punto0-xyz ; dos lados iguales: eje el tercero, sino Y
|   punto   dibuja xyz ; punto0 = xyz
|   linea   punto0 a xyz ; punto0 = xyz
|   caja    punto0 a xyz
|   esfera  elipsoide inscripto en la caja punto0-xyz
| cuna, cil, caja y esfera NO cambian punto0
:sett | v -- v
	dup 3 >> $3 and 3 << 'listype + @ 'vectype ! ;
	
:m0 | color1 | @
	get32c 'vcolor1 ! ;

:m1 | color2 | H
	get32c 'vcolor2 ! ;

:m2 | atrib | P
	get32 $3 and swap $7 and 2 << or swap $7 and 5 << or 'vatr ! ;

:m3 | modif | X
	get32 'vm3 ! 'vm2 ! 'vm1 ! ;

:m4 | punto0 | `
	get32p 'p0 ! ;

:kflip | v size -- k ; espejo en un eje que se guarda invertido
	swap 0? ( 2drop -1 ; ) swap
	1- 2* swap - ;

:m5 | espejo | h
	get32 vsizez kflip 'vmz !
	vsizey kflip 'vmy !
	0? ( drop -1 ) 'vmx ! ;

:m6 drop ; | libres: p x

#listm m0 m1 m2 m3 m4 m5 m6 m6

:i0 | modificador
	dup 3 >> $7 and 3 << 'listm + @ ex ;

:wbox | v sh --
	'wsh !
	'wedge 'vecbox !
	get32p p0 voxbox ;

:i1 | cuna en X | A
	24 wbox ;

:i2 | cuna en Z | B
	0 wbox ;

:i3 | cilindro | C
	'cylinder 'vecbox !
	get32p p0 cylaxis 'cax !
	2dup + 'esum !
	voxbox ;

:i4 | punto | D
	get32p dup exevox
	'p0 ! ;

:i5 | linea | E
	get32p
	p0 over voxline
	'p0 ! ;

:i6 | caja | F
	'exevox 'vecbox !
	get32p p0 voxbox ;

:i7	| esfera | G
	'elipse 'vecbox !
	get32p p0 2dup + 'esum !
	voxbox ;

#listj i0 i1 i2 i3 i4 i5 i6 i7

:check0 | v -- v fnand ; | check for any byte 0 in dword
	dup $01010101 - over nand $80808080 ;

:strbuild | str n --
	dup ssm_edit 
	dup ssm_clear
	>r
	$ffffff00 'vcolor1 !
	$00000000 'vcolor2 !	
	0 'vm3 ! 0 'vm2 ! 0 'vm1 ! 
	0 'vatr ! 
	-1 'vmx ! -1 'vmy ! -1 'vmz !
	0 'p0 !
	d@+ 
	|dup $ff and $76 <>? ( 3drop "no size" .println ; ) drop
	get32 1+ 'vsizez ! 1+ 'vsizey ! 1+ 'vsizex ! 
	vsizex vsizey vsizez r> ssm_size!  | sx layers rows n --
	( d@+ check0 nand? drop 
		sett
		dup $7 and 3 << 'listj + @ ex
		) 3drop	;

#casa1 "v___@FQDHITEX@@_`@@@F_@_@]\YH[ZWX@@_`DAFF[NY`EAGNZNX@XFDHSDCX@@_`BODF]OE`BOZF]O[@]\YH[ZWX@@_`COFFCOY`\OFF\OY@XFDHSDCX@@_`BPEF]PF`BPYF]PZ@]\YH[ZWX@@_`CPGFCPX`\PGF\PX@XFDHSDCX@@_`BQFF]QG`BQXF]QY@]\YH[ZWX@@_`CQHFCQW`\QHF\QW@XFDHSDCX@@_`BRGF]RH`BRWF]RX@]\YH[ZWX@@_`CRIFCRV`\RIF\RV@XFDHSDCX@@_`BSHF]SI`BSVF]SW@]\YH[ZWX@@_`CSJFCSU`\SJF\SU@XFDHSDCX@@_`BTIF]TJ`BTUF]TV@]\YH[ZWX@@_`CTKFCTT`\TKF\TT@XFDHSDCX@@_`BUJF]UK`BUTF]UU@]\YH[ZWX@@_`CULFCUS`\ULF\US@XFDHSDCX@@_`BVKF]VL`BVSF]VT@]\YH[ZWX@@_`CVMFCVR`\VMF\VR@XFDHSDCX@@_`BWLF]WM`BWRF]WS@]\YH[ZWX@@_`CWNFCWQ`\WNF\WQ@XFDHSDCX@@_`BXMF]XN`BXQF]XR@]\YH[ZWX@@_`CXOFCXP`\XOF\XP@XFDHSDCX@@_`BYNF]YO`BYPF]YQ@XFDHSDCX@@_`BZOF]ZP`BZOF]ZP@IEBX@@@`MAYFQHY@_YEX@@@`PDZFPDZ@^^^X@@@`FDYFKIY@LW_HR[_X@@_`GEYFJHY@^^^X@@@`TDYFYIY@LW_HR[_X@@_`UEYFXHY@^^^X@@@`[DIF[IN@LW_HR[_X@@_`[EJF[HM@^^^X@@@`[DQF[IV@LW_HR[_X@@_`[ERF[HU@XFDHSDCX@@_`VRIFX]K@EEEX@@@`W]JFW]J" | clasica
#casa2 "v___@FQDHITEX@@_`@@@F_@_@JFBX@@@`EAGFZAX`FAHNYAW@MHCX@@@`EBGFZBX`FBHNYBW@JFBX@@@`ECGFZCX`FCHNYCW@MHCX@@@`EDGFZDX`FDHNYDW@JFBX@@@`EEGFZEX`FEHNYEW@MHCX@@@`EFGFZFX`FFHNYFW@JFBX@@@`EGGFZGX`FGHNYGW@MHCX@@@`EHGFZHX`FHHNYHW@JFBX@@@`EIGFZIX`FIHNYIW@MHCX@@@`EJGFZJX`FJHNYJW@JFBX@@@`EKGFZKX`FKHNYKW@MHCX@@@`ELGFZLX`FLHNYLW@HJEHFHDX@@_`CMEF\MF`CMYF\MZ@MHCX@@@`DMGFDMX`[MGF[MX@HJEHFHDX@@_`CNFF\NG`CNXF\NY@MHCX@@@`DNHFDNW`[NHF[NW@HJEHFHDX@@_`COGF\OH`COWF\OX@MHCX@@@`DOIFDOV`[OIF[OV@HJEHFHDX@@_`CPHF\PI`CPVF\PW@MHCX@@@`DPJFDPU`[PJF[PU@HJEHFHDX@@_`CQIF\QJ`CQUF\QV@MHCX@@@`DQKFDQT`[QKF[QT@HJEHFHDX@@_`CRJF\RK`CRTF\RU@MHCX@@@`DRLFDRS`[RLF[RS@HJEHFHDX@@_`CSKF\SL`CSSF\ST@MHCX@@@`DSMFDSR`[SMF[SR@HJEHFHDX@@_`CTLF\TM`CTRF\TS@MHCX@@@`DTNFDTQ`[TNF[TQ@HJEHFHDX@@_`CUMF\UN`CUQF\UR@MHCX@@@`DUOFDUP`[UOF[UP@HJEHFHDX@@_`CVNF\VO`CVPF\VQ@HJEHFHDX@@_`CWOF\WP`CWOF\WP@IEBX@@@`HAXFLHX@_YEX@@@`KDYFKDY@^^^X@@@`QDXFWIX@LW_HR[_X@@_`REXFVHX@^^^X@@@`ZDLFZIR@LW_HR[_X@@_`ZEMFZHQ@PPQHLLMX@@_`[AIF]ZL" | cabana
#casa3 "v___@FQDHITEX@@_`@@@F_@_@]\YH[ZWX@@_`CAEFVLV@HHIX@@@`BMDFWMX@]\YX@@@`JNGF]XT@HHIX@@@`IYFF^ZU@LW_HR[_X@@_`EBVFOJV`MPTF[VT`]PIF]VR@MHCHJFBX@@_`RAVFUJV`JOTFKWT@EEFX@@@`\ASF\MS@FR\HJW^X@@_`C@YFT@^" | moderna
#casa4 "v___@FQDHITEX@@_`@@@F_@_@^__H[]_X@@_`@@@F_@_`B@AG\N[@V[_X@@@`KAXFTH_`KEWGSK_`@@@N_@_@^__H[]_X@@_`@@@F_@_`MAVNRF_" | iglu
#casa5 "v___@FQDHITEX@@_`@@@F_@_@PPQHLLMX@@_`FAFFYOY`GAGNXOX@PPQHLLMX@@_`HPFFHQF@PPQHLLMX@@_`HPYFHQY@PPQHLLMX@@_`FPHFFQH@PPQHLLMX@@_`YPHFYQH@PPQHLLMX@@_`KPFFKQF@PPQHLLMX@@_`KPYFKQY@PPQHLLMX@@_`FPKFFQK@PPQHLLMX@@_`YPKFYQK@PPQHLLMX@@_`NPFFNQF@PPQHLLMX@@_`NPYFNQY@PPQHLLMX@@_`FPNFFQN@PPQHLLMX@@_`YPNFYQN@PPQHLLMX@@_`QPFFQQF@PPQHLLMX@@_`QPYFQQY@PPQHLLMX@@_`FPQFFQQ@PPQHLLMX@@_`YPQFYQQ@PPQHLLMX@@_`TPFFTQF@PPQHLLMX@@_`TPYFTQY@PPQHLLMX@@_`FPTFFQT@PPQHLLMX@@_`YPTFYQT@PPQHLLMX@@_`WPFFWQF@PPQHLLMX@@_`WPYFWQY@PPQHLLMX@@_`FPWFFQW@PPQHLLMX@@_`YPWFYQW@PPQHLLMX@@_`BABFHWH@EEFX@@@`EQHFESH`HQEFHSE@XFDHSDCX@@_`BXBFHXH`CYCFGYG`DZDFFZF`E[EFE[E`E\EFE]E@PPQHLLMX@@_`BAWFHW]@EEFX@@@`EQ]FES]`HQZFHSZ@XFDHSDCX@@_`BXWFHX]`CYXFGY\`DZYFFZ[`E[ZFE[Z`E\ZFE]Z@PPQHLLMX@@_`WABF]WH@EEFX@@@`ZQHFZSH`]QEF]SE@XFDHSDCX@@_`WXBF]XH`XYCF\YG`YZDF[ZF`Z[EFZ[E`Z\EFZ]E@PPQHLLMX@@_`WAWF]W]@EEFX@@@`ZQ]FZS]`]QZF]SZ@XFDHSDCX@@_`WXWF]X]`XYXF\Y\`YZYF[Z[`Z[ZFZ[Z`Z\ZFZ]Z@EDCX@@@`MAYFRIY`NJYFQJY" | castillo
#casa6 "v___@FQDHITEX@@_`@@@F_@_@PPQHLLMX@@_`CAEF\B[@]\YH[ZWX@@_`GCHFXKV@TECX@@@`ECXFEKX`JCXFJKX`OCXFOKX`PCXFPKX`UCXFUKX`ZCXFZKX@_^XX@@@`ICVFVJV@MHCHJFBX@@_`ICVFIJV`LCVFLJV`OCVFOJV`PCVFPJV`SCVFSJV`VCVFVJV@FHKHHJNX@@_`ALCF^L\`CMEF\MZ`ENGFZNX`GOIFXOV@]\YX@@@`IPJFVUU@TECX@@@`LQUFSSU`VQMFVSR@FHKHHJNX@@_`EVFFZVY`GWHFXWW`IXJFVXU`KYLFTYS`MZNFRZQ@_YEX@@@`L^OFS^P`K_OFK_P`T_OFT_P" | japonesa
#casa7 "v___@FQDHITEX@@_`@@@F_@_@VPHHRLFX@@_`E@DG[PZ`@@@N_@_@FQDHITEX@@_`@@@F_@_@\VHHVPDXC@_`AM@G_O^`BNAG^P]`COBG]Q\`DPCG\R[`EQDG[SZ`FREGZTY`GSFGYUX`HTGGXVW`IUHGWWV`JVIGVXU`KWJGUYT`LXKGTZS`MYLGS[R`NZMGR\Q`O[NGQ]P`P\OGP^O@ECAX@@@`MAVFRI[@MHCHJFBX@@_`LA[FLJ[`SA[FSJ[`LJ[FSJ[" | choza
#casa8 "v___@FQDHITEX@@_`@@@F_@_@FR\HJW^X@@_`@@@F_@_@MHCHJFBX@@_`EAFFFJG`EAOFFJP`EAXFFJY`OAFFPJG`OAOFPJP`OAXFPJY`YAFFZJG`YAOFZJP`YAXFZJY`CKDF\K]@HVVHGTTX@@_`FLFFYTV`GLGNXTU@XNCHTJBX@@_`DUDF[UE`DUWF[UX@HVVX@@@`EUFFEUV`ZUFFZUV@XNCHTJBX@@_`DVEF[VF`DVVF[VW@HVVX@@@`EVGFEVU`ZVGFZVU@XNCHTJBX@@_`DWFF[WG`DWUF[WV@HVVX@@@`EWHFEWT`ZWHFZWT@XNCHTJBX@@_`DXGF[XH`DXTF[XU@HVVX@@@`EXIFEXS`ZXIFZXS@XNCHTJBX@@_`DYHF[YI`DYSF[YT@HVVX@@@`EYJFEYR`ZYJFZYR@XNCHTJBX@@_`DZIF[ZJ`DZRF[ZS@HVVX@@@`EZKFEZQ`ZZKFZZQ@XNCHTJBX@@_`D[JF[[K`D[QF[[R@HVVX@@@`E[LFE[P`Z[LFZ[P@XNCHTJBX@@_`D\KF[\L`D\PF[\Q@HVVX@@@`E\MFE\O`Z\MFZ\O@XNCHTJBX@@_`D]LF[]M`D]OF[]P@HVVX@@@`E]NFE]N`Z]NFZ]N@XNCHTJBX@@_`D^MF[^N`D^NF[^O@XNCHTJBX@@_`D_NF[_O`D_MF[_N@IEBX@@@`HLVFLSV@^^^X@@@`PNVFVRV@LW_HR[_X@@_`QOVFUQV@^^^X@@@`YNJFYRP@LW_HR[_X@@_`YOKFYQO@MHCHJFBX@@_`CL]FCN]`HL]FHN]`ML]FMN]`RL]FRN]`WL]FWN]`\L]F\N]`CO]F\O]`T@_eTK^`W@_eWK^`TA_FWA_`TC_FWC_`TE_FWE_`TG_FWG_`TI_FWI_" | pilotes
#casa9 "v___@FQDHITEX@@_`@@@F_@_@]\YH[ZWX@@_`EAGFZIX`FAHNYIW@MHCX@@@`EJGFZJX`FJHNYJW@JFBX@@@`EKGFZKX`FKHNYKW@MHCX@@@`ELGFZLX`FLHNYLW@JFBX@@@`EMGFZMX`FMHNYMW@IECHMHDX@@_`O]DFO^\`P]DFP^\@MHCHJFBX@@_`P]GFO]X@IECHMHDX@@_`N\DFN]\`Q\DFQ]\@MHCHJFBX@@_`O\GFP\X@IECHMHDX@@_`M[DFM\\`R[DFR\\@MHCHJFBX@@_`N[GFQ[X@IECHMHDX@@_`LZDFL[\`SZDFS[\@MHCHJFBX@@_`MZGFRZX@IECHMHDX@@_`KYDFKZ\`TYDFTZ\@MHCHJFBX@@_`LYGFSYX@IECHMHDX@@_`JXDFJY\`UXDFUY\@MHCHJFBX@@_`KXGFTXX@IECHMHDX@@_`IWDFIX\`VWDFVX\@MHCHJFBX@@_`JWGFUWX@IECHMHDX@@_`HVDFHW\`WVDFWW\@MHCHJFBX@@_`IVGFVVX@IECHMHDX@@_`GUDFGV\`XUDFXV\@MHCHJFBX@@_`HUGFWUX@IECHMHDX@@_`FTDFFU\`YTDFYU\@MHCHJFBX@@_`GTGFXTX@IECHMHDX@@_`ESDFET\`ZSDFZT\@MHCHJFBX@@_`FSGFYSX@IECHMHDX@@_`DRDFDS\`[RDF[S\@MHCHJFBX@@_`ERGFZRX@IECHMHDX@@_`CQDFCR\`\QDF\R\@MHCHJFBX@@_`EQGFZQX@IECHMHDX@@_`BPDFBQ\`]PDF]Q\@MHCHJFBX@@_`EPGFZPX@IECHMHDX@@_`AODFAP\`^ODF^P\@MHCHJFBX@@_`EOGFZOX@IECHMHDX@@_`@NDF@O\`_NDF_O\@MHCHJFBX@@_`ENGFZNX@^__H[]_X@@_`N_DFQ_\@IEBX@@@`MAXFQHX@_YEX@@@`PDYFPDY@^^^X@@@`FCXFJGX@LW_HR[_X@@_`GDXFIFX@^^^X@@@`UCXFYGX@LW_HR[_X@@_`VDXFXFX@^^^X@@@`LPXFSUX@LW_HR[_X@@_`MQXFRTX@MHCHJFBX@@_`HLYFWL[`HO[FWO[`HM[FHN[`KM[FKN[`NM[FNN[`QM[FQN[`TM[FTN[`WM[FWN[" | chalet
#casa10 "v___@FQDHITEX@@_`@@@F_@_@][UHZWQX@@_`G@GGYSY`@@@N_@_@FQDHITEX@@_`@@@F_@_@[DCHVBBX@@_`AGAG___`@@@N_PF`@@@N_@@@FQDHITEX@@_`@@@F_@_@[DCHVBBX@@_`AKAG___@__]X@@@`N^NGR_R`EZTGI\X`WZSG[\W`ZULG^WP`NY[GR[_`DVGGHXK`U\GGY^K@IEBX@@@`MAXFRGZ`MFXGSJZ@_\HX@@@`VGRGZKV" | hongo
#arbol1 "v___@LGCHHEBX@@_`O@OFPIP@BKEHEQGXD@_`DEDG\G\`GGGGYIY`JIJGVKV`MKMGSMS`FJFGZLZ`HLHGXNX`KNKGUPU`MPMGSRS`HOHGXQX`JQJGVSV`LSLGTUT`NUNGRWR`JTJGVVV`KVKGUXU`MXMGSZS`NZNGR\R`LXLGTZT`MZMGS\S`N\NGR^R`O^OGQ_Q`OJOFP_P" | pino
#arbol2 "v___@LGCHHEBX@@_`N@NFQKQ`PIPeHRO`PIPeXSQ`PIPePVH`PIPeOTX`PCPeJ@P`PCPeV@O`PCPeO@J`PCPeP@V@DMCHKTDXG@_`FOFGZ_Z`AMHGOYV`QNJG_ZX`INAGWZO`HNQGVZ_" | roble
#arbol3 "v___@QLEHKGCX@@_`J@OeLHOeNPOeQXO`J@PeLHPeNPPeQXP`K@OeMHOeOPOeRXO`K@PeMHPeOPPeRXP@EQCHNXEX@@_`RYPeW]Pe[[Pe_UP`RXPeW\Pe[ZPe^VP`RYPeV]TeX[Ve[UY`RXPeV\TeXZVeZVX`RYPeR]UeR[YeRU]`RXPeR\UeRZYeRV\`RYPeN]TeL[VeIUY`RXPeN\TeLZVeJVX`RYPeM]PeI[PeEUP`RXPeM\PeIZPeFVP`RYPeN]LeL[JeIUG`RXPeN\LeLZJeJVH`RYPeR]KeR[GeRUC`RXPeR\KeRZGeRVD`RYPeV]LeX[Je[UG`RXPeV\LeXZJeZVH@KFAX@@@`PUMGRWO`SUPGUWR`OUPGQWR" | palmera
#arbol4 "v___@KHDHGEBX@@_`N@NFQPQ`PNPeIXK`PNPeWXT`PNPeTYI`PNPeKYV@MUFHT[IXF@_`EREG[^[`YZPe]XPe]JP`W[QeZYQeZGQ`U\QeXZReXKR`XZSe\XUe\EU`V[TeYYUeYFU`T\SeVZUeVMU`VZVeYXYeYFY`T[VeVYXeVJX`S\UeTZWeTEW`SZXeUX\eUM\`R[WeSYZeSHZ`Q\VeQZXeQEX`PZYePX]ePF]`O[WeOYZeOKZ`O\UeNZXeNKX`MZXeKX\eKF\`M[VeKYYeKHY`M\TeKZVeKFV`JZVeGXYeGMY`J[TeHYVeHKV`K\SeIZTeIET`HZSeDXUeDFU`I[ReFYSeFHS`J\QeHZQeHEQ`GZPeCXPeCKP`I[OeFYOeFEO`K\OeHZNeHHN`HZMeDXKeDEK`J[MeGYKeGMK`L\MeJZKeJGK`JZJeGXGeGIG`L[JeJYHeJKH`M\KeLZIeLGI`MZHeKXDeKMD`N[IeMYFeMFF`O\JeOZHeOIH`PZGePXCePMC`Q[IeQYFeQGF`Q\KeRZHeRFH`SZHeUXDeUHD`T[JeUYGeUJG`S\LeUZJeUFJ`VZJeYXGeYMG`V[LeXYJeXFJ`U\MeWZLeWEL`XZMe\XKe\HK`W[NeZYMeZLM`V\OeXZOeXMO" | sauce
#arbol5 "v___@IDDHFCCX@@_`O@OFQHQ`PGPeIQN`PHPeIRN`PGPeWSR`PHPeWTR`PGPeQVJ`PHPeQWJ`PGPeMUW`PHPeMVW@_RWH_[]XL@_`BOGGPYU`PQKG^[Y`JUCGX_Q`FSPGT]^`HSHGX_X@_TYH_]^X@@_dK@VdN@[dX@SdQ@WdM@EdP@UdX@[dG@UdS@^d]@UdH@[dB@RdE@IdG@IdO@CdR@UdQ@\d[@MdM@TdT@HdK@DdK@[dQ@Rd[@IdL@XdQ@IdY@QdH@WdH@Gd]@VdO@YdM@]dZ@SdU@]dN@YdG@IdF@GdD@WdQ@XdN@SdC@TdX@RdH@YdP@^d]@TdP@^dE@KdW@Ed^@PdK@C" | cerezo
#arbol6 "v___@LGCHHEBX@@_`O@OFPEP@AHEHCMGXCD_`KCKGU]U`MIMGS_S`O[OFP_P" | cipres
#arbol7 "v___@LGCHHEBX@@_`N@NFQLQ`PJPeIRN`PJPeWRR@EOCHIUDXC@_`CKCG]_]@]BBHW@AX@@_`SR[GUT]`MNEGOPG`CTKGEVM`\SPG^UR`FUFGHWH`V\RGX^T`Q\GGS^I`YRWG[TY`ZYRG\[T`MP[GOR]`G[TGI]V`TRDGVTF`U[WGW]Y`DXJGFZL`XOUGZQW`JTCGLVE`W[SGY]U`HYGGJ[I`XZTGZ\V`XZSGZ\U`CSSGEUU`F[LGH]N`NP[GPR]`CQMGESO`XPWGZRY`[QSG]SU`JR[GLT]`PRBGRTD" | manzano
#arbol8 "v___@SMIHNIFX@@_`G@GGYEY`K@KFUHU`LILFTST`PRPeD[N`QRPeE[N`PRPe\ZR`QRPe]ZR`PRPeQ\D`QRPeR\D`PRPeN[\`QRPeO[\`PRPeH]G`QRPeI]G`PRPeY]Y`QRPeZ]Y`PRPeP^P`QRPeQ^P@GOCHMTEXH@_`@YJGH]R`XXNG_\V`MZ@GU^H`JYXGR]_`D[CGL_K`U[UG]_]`L\LGT_T" | baobab
#arbol9 "v___@MHDHIFCX@@_`O@OePHPeISNeGWM`PHPeUQReXXS`O@PePJQeP[Q`P@OeQHPeJSNeHWM`QHPeVQReYXS`P@PeQJQeQ[Q@IPCHQUFXF@_`@VEGOZU`PWKG_[[`DZDG\^\`I]IGW_W" | acacia
#arbol10 "v___@MKIHHGFX@@_`O@OeOJOePRP`O@PeOJPePRQ`P@OePJOeQRP`P@PePJPeQRQ`PIPeHNQ`HNQeCQP`CQPe@TL`CQPeBTN`HNQeCSN`CSNeCWM`CSNeCWM`PLPeXRN`XRNe^XL`^XLe_\K`^XLe_\G`XRNeZVO`ZVOeYXL`ZVOe^ZQ`PQPeQXW`QXWeP]Z`P]ZeO_[`P]ZeM__`QXWeR]_`R]_eQ__`R]_eR__`PRPeOZK`OZKeL_D`L_DeH_@`L_DeG_@`OZKeL_H`L_HeM_H`L_HeN_E`PCPeH@N`PCPeX@Q`PCPeQ@H`PCPeN@W" | seco

:testconvert
	'casa1 0 strbuild
	'casa2 1 strbuild
	'casa3 2 strbuild
	'casa4 3 strbuild
	'casa5 4 strbuild
	'casa6 5 strbuild
	'casa7 6 strbuild
	'casa8 7 strbuild
	'casa9 8 strbuild
	'casa10 9 strbuild
	'arbol1 10 strbuild
	'arbol2 11 strbuild
	'arbol3 12 strbuild
	'arbol4 13 strbuild
	'arbol5 14 strbuild
	'arbol6 15 strbuild
	'arbol7 16 strbuild
	'arbol8 17 strbuild
	'arbol9 18 strbuild
	'arbol10 19 strbuild
	
	'ss3dupcols 'ss3duppal 'ss3dupspr ssm_sync 
	;
	
:init
	32 
	dup $fffff ssm_ini
	( 1? 1- 1 1 1 ssm_add drop ) drop
	ssm_image
|-----	
	32 ss3dmem
	ss3dreset
	
	0 >a
	-4.0 ( 4.0 <=? 
		-4.0 ( 4.0 <=? 
				over 0 pick2 0 0 0 1.0 packq 4.0 a> $ffffff00 a> ss3dset 
				1 a+
			2.0 + ) drop
		2.0 + ) drop

	|0 0 0 0 0 0 1.0 packq 4.0 0 $ffffff00 0 ss3dset 
	;

:cam
	alto sincos 4.0 *. swap 4.0 *. 'eye 8 + !
	giro sincos pick2 *. 'eye 16 + ! *. 'eye !
	'eye 'to 'up rl_camera ;

:raton
	sdlb 1? (
		sdlx mx - 130 * neg 'giro +!
		sdly my - 130 * alto + -0.2 max 0.2 min 'alto !
		cam
		) drop
	sdlx 'mx ! sdly 'my ! ;

:main
	raton
	rl_frame_begin
	SS3Ddraw
	6.0 1.0 1.0 1.0 
	'eye @+ swap @+ swap @ 
	rl_point_light
	rl_frame_end
	GLUpdate
	SDLkey
	<f1> =? ( testconvert )
	>esc< =? ( exit )
	drop ;

:
	"ss3d minimo" 800 600 GLini
	glgfx
	init
	rl_init
	sw sh rl_resizewin
	cam
	'main SDLshow
	rl_shutdown
	SS3Dshutdown
	GLend ;
