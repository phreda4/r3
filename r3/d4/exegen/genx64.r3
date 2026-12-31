| genx64 - ensambla un contenedor fasm ( x86-64 ) y escribe el ejecutable
| uso ( raiz del repo ):  ./r3lin r3/d4/exegen/genx64.r3 contenedor.asm [salida]
|   asm/r3fasm.asm      asm/r3fasm_t.asm      -> PE64   ( igual que fasm )
|   asm/r3fasm_lin.asm  asm/r3fasm_lin_t.asm  -> ELF64  ( sin ld )
| PHREDA 2026
|MEM 512
^r3/lib/args.r3
^./include.r3
^./x64enc.r3

#fmt 1			| 1 PE  0 ELF
#subsys 2
#entryv
#nsec
#secs * 320		| ( nombre , flags , inicio , init , fin ) x 8
#out

:sec | n -- adr
	40 * 'secs + ;
:closesec
	nsec 0? ( drop ; ) 1- sec a.init over 24 + ! pc swap 32 + ! ;

:secflag | f -- f'
	ident "code" is? 1? ( drop $20 or secflag ; ) drop
	"data" is? 1? ( drop $40 or secflag ; ) drop
	"readable" is? 1? ( drop $40000000 or secflag ; ) drop
	"writeable" is? 1? ( drop $80000000 or secflag ; ) drop
	"executable" is? 1? ( drop $20000000 or secflag ; ) drop
	"import" is? 1? ( drop secflag ; ) drop ;

:d.section
	ws p+ ident p+		| 'nombre'
	fmt 0? ( drop 16 ( pc over mod 1? drop 0 e1 ) 2drop ; ) drop
	closesec
	$1000 ( pc over mod 1? drop 0 e1 ) 2drop
	nsec sec >a
	a> 0 8 cfill a> tk tl cmove
	0 secflag a> 8 + !
	pc a> 16 + !
	pc 'a.init !
	1 'nsec +! ;

:d.format
	0 'nsec !
	ident "ELF64" is? 1? ( drop 0 'fmt ! ; ) drop
	1 'fmt !
	ws ident "GUI" is? 1? ( drop 2 'subsys ! ; ) drop
	"console" is? 1? ( drop 3 'subsys ! ; ) drop ;

:x64.dir | -- f
	"format" is? 1? ( drop d.format 1 ; ) drop
	"section" is? 1? ( drop d.section 1 ; ) drop
	"entry" is? 1? ( drop expr 'entryv ! 1 ; ) drop
	"public" is? 1? ( drop 1 ; ) drop
	"extrn" is? 1? ( drop 1 ; ) drop
	"library" is? 1? ( drop 1 ; ) drop
	0 ;

|------------- PE igual al de fasm
:al512 $1ff + $fffffe00 and ;
:raw | n -- tamano en archivo
	sec dup 24 + @ swap 16 + @ - al512 ;
:addraw | s i flag -- s' i
	over sec 8 + @ and 0? ( drop ; ) drop
	swap over raw + swap ;
:sumraw | flag -- n
	>a 0 0 ( nsec <? a> addraw 1+ ) drop ;

#dos [ $00805a4d $00000001 $00100004 $0000ffff $00000140 0 $00000040 0 0 0 0 0 0 0 0 $80
	$0eba1f0e $cd09b400 $4c01b821 $685421cd ]
#dosmsg "is program cannot be run in DOS mode."

:,n0 | n -- ; n bytes en cero
	( 1? 1- 0 ,c ) drop ;
:,dos
	'dos 80 ( 1? 1- swap c@+ ,c swap ) 2drop
	'dosmsg ( c@+ 1? ,c ) 2drop $0d ,c $0a ,c $24 ,c
	$80 here out - - ,n0 ;

:,sechdr | i ptr -- ptr'
	swap sec >r
	r@ 8 ( 1? 1- swap c@+ ,c swap ) 2drop
	r@ 32 + @ r@ 16 + @ - ,
	r@ 16 + @ $400000 - ,
	r@ 24 + @ r@ 16 + @ - al512 dup ,
	over , +
	0 , 0 , 0 ,
	r> 8 + @ , ;

:idatarva | -- rva size ; ultima seccion
	nsec 1- sec dup 16 + @ $400000 - swap dup 32 + @ swap 16 + @ - ;

:headers
	,dos
	$4550 ,
	$8664 ,w nsec ,w 0 , 0 , 0 , $f0 ,w $2f ,w
	$20b ,w 1 ,c 73 ,c
	$20 sumraw , $40 sumraw , 0 ,
	entryv $400000 - , $1000 ,
	$400000 ,q $1000 , $200 ,
	1 ,w 0 ,w 0 , 5 ,w 0 ,w 0 ,
	nsec 1- sec 32 + @ $400000 - $fff + $fffff000 and ,
	$200 , 0 , subsys ,w 0 ,w
	$1000 ,q $1000 ,q $10000 ,q 0 ,q
	0 , 16 ,
	0 ,q
	idatarva swap , ,
	112 ,n0
	$200 0 ( nsec <? swap over swap ,sechdr swap 1+ ) 2drop
	$200 here out - - ,n0 ;

:checksum | -- ; del archivo en out
	here out - >a
	0 out ( out a> + <? dup w@ $ffff and rot + dup 16 >> swap $ffff and + swap 2 + ) drop
	a> + out $80 + 88 + d! ;

:cleartail | n -- ; ceros despues del ultimo dato de la seccion
	sec dup 24 + @ $401000 - a.out + swap dup 24 + @ swap 16 + @ - dup al512 swap - 0 swap cfill ;
:pe.write | "salida" --
	>r closesec
	mark here 'out !
	headers
	0 ( nsec <? dup cleartail 1+ ) drop
	0 ( nsec <?
		dup raw over sec 16 + @ $401000 - a.out +		| i n src
		swap ( 1? 1- swap c@+ ,c swap ) 2drop
		1+ ) drop
	checksum
	out here out - r> save empty ;

|------------- ELF
:elf.write | "salida" --
	>r
	a.len ( 1- a.out over + c@ 0? drop ) drop 1+		| largo sin ceros finales
	dup a.out 96 + 56 + !								| p_filesz del PT_LOAD
	a.out swap r@ save
	mark "chmod +x '" ,s r> ,s "'" ,s 0 ,c empty here sys ;

|------------- principal
:outname | -- ""
	2 arg dup c@ 1? ( drop ; ) 2drop
	fmt 1? ( drop "r3fasm.exe" ; ) drop "r3forth" ;

:fail | "msg" -- 1
	.println .flush 1 ;
:build | -- code
	pp.build 0? ( drop .flush 1 ; ) drop
	'x64.ins 'a.ins ! 'x64.dir 'a.dir !
	pp.fmt 'fmt !
	outname delete			| nunca queda un ejecutable viejo
	pp.src pp.base here a.asm
	a.len $1000 + 'here +!
	a.ok? 0? ( drop "no se genero el ejecutable" fail ; ) drop
	fmt 0? ( outname elf.write ) 1? ( outname pe.write ) drop
	outname filexist 0? ( drop "no se pudo escribir la salida" fail ; ) drop
	"ok " .print outname .println .flush 0 ;
:main | -- code ; 0 ok , 1 error , 2 mal uso
	1 arg dup c@ 0? ( 2drop "uso: genx64.r3 contenedor.asm [salida]" .println .flush 2 ; ) drop
	2 arg dup c@ 1? ( over delete ) 2drop
	build ;

: main .bye ;
