| genARM - ensambla ARM64 ( Raspberry Pi 64 , Linux ) y escribe un ELF estatico
| uso ( raiz del repo ):  ./r3lin r3/d4/exegen/genARM.r3 fuente.asm [salida]
| base para un generador ARM de r3 : hoy no existe quien emita este asm
| PHREDA 2026
|MEM 256
^r3/lib/args.r3
^./include.r3
^./a64enc.r3

#head "db 0x7f,69,76,70,2,1,1,0
dq 0
dw 2,183
dd 1
dq start,64,0
dd 0
dw 64,56,2,0,0,0
dd 1,7
dq 0,0x400000,0x400000,_end-0x400000,_end-0x400000,0x10000
dd 0x6474e551,6
dq 0,0,0,0,0,16
"
#src

:a64.dir | -- f
	"format" is? 1? ( drop 1 ; ) drop
	"entry" is? 1? ( drop 1 ; ) drop
	"public" is? 1? ( drop 1 ; ) drop
	"section" is? 1? ( drop 1 ; ) drop
	0 ;

:,s0 | "s" -- ; copia en here
	( c@+ 1? ,c ) 2drop ;

:source | cuerpo --
	here 'src !
	'head ,s0 ,s0 10 ,c "_end:" ,s0 10 ,c 0 ,c ;

:outname | -- ""
	2 arg dup c@ 1? ( drop ; ) 2drop "r3arm" ;

:elf.write | "salida" --
	a.out a.len pick2 save
	mark "chmod +x '" ,s ,s "'" ,s 0 ,c empty here sys ;

:main
	1 arg dup c@ 0? ( 2drop "uso: genARM.r3 fuente.asm [salida]" .println .flush ; ) drop
	pp.raw 0? ( drop "no se pudo leer la fuente" .println .flush ; )
	source
	'a64.ins 'a.ins ! 'a64.dir 'a.dir !
	src $400000 here a.asm
	a.len 'here +!
	a.ok? 0? ( drop "no se genero el ejecutable" .println .flush ; ) drop
	outname elf.write
	"ok " .print outname .println .flush ;

: main ;
