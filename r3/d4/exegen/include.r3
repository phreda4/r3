| exegen/include.r3 - expande include y arma el texto a ensamblar
| omite los macro ( acall , cinvoke64 estan en el ensamblador )
| y genera las importaciones de KERNEL32 y de las extrn
| PHREDA 2026
^./asmcore.r3

##pp.src		| texto final
##pp.base
##pp.fmt
##body ##bp		| texto expandido
##dir * 256
#path * 256
#err
#q				| cursor de lectura
#ext * 1024		| nombres extrn ( 64 bytes c/u )
#next
##used * 8192	| nombres usados por el codigo ( 64 bytes c/u )
##nused
#r3f			| texto de r3f.inc

::,line | src -- src' ; copia una linea
	c@+ 0? ( drop 1- 10 bp c!+ 'bp ! ; )
	dup bp c!+ 'bp ! 10 <>? ( drop ,line ; ) drop ;
#sep
:after | src -- src' ; despues del proximo sep
	c@+ 0? ( drop 1- ; ) sep =? ( drop ; ) drop after ;
:cpto | dst src -- ; copia hasta sep
	c@+ 0? ( 2drop 0 swap c! ; ) sep =? ( 2drop 0 swap c! ; )
	rot c!+ swap cpto ;
:skipline | src -- src'
	10 'sep ! after ;
::spaces | src -- src'
	dup c@ 32 =? ( drop 1+ spaces ; ) 9 =? ( drop 1+ spaces ; ) drop ;

::dirof | "path" -- ; directorio con / final
	'dir swap ( c@+ 1? rot c!+ swap ) 2drop drop
	'dir dup ( c@+ 1? $2f =? ( drop nip dup 0 ) $5c =? ( drop nip dup 0 ) drop ) 2drop
	0 swap c! ;

#inc.file
::readfile | "path" -- adr/0 ; carga en here
	here dup rot load | ini fin
	over =? ( 2drop 0 ; ) 0 swap c!+ 'here ! ;

#f.name * 256
:fullname | -- "" ; dir + nombre
	'path 'dir ( c@+ 1? rot c!+ swap ) 2drop
	'f.name ( c@+ 1? rot c!+ swap ) 2drop
	0 swap c! 'path ;

|------------- salida de texto
:o1c | c -- ; agrega un caracter
	bp c!+ 'bp ! ;
:o | "s" --
	( c@+ 1? o1c ) 2drop ;
:on | adr len --
	( 1? 1- swap c@+ o1c swap ) 2drop ;
:ol | "s" -- ; linea
	o 10 o1c ;

|------------- listas de nombres
::upper? | -- f
	tl 0? ( ; ) 62 >? ( drop 0 ; ) drop
	tk c@ 65 <? ( drop 0 ; ) 90 >? ( drop 0 ; ) drop 1 ;
:match1 | adr -- f ; entrada [largo nombre] igual al token
	dup c@ tl <>? ( 2drop 0 ; ) drop 1+ tk tl a.same ;
:inlist | adr n -- f
	0? ( 2drop 0 ; )
	1- over match1 1? ( 3drop 1 ; ) drop
	swap 64 + swap inlist ;
::isused | -- f
	'used nused inlist ;
:full | "msg" --
	.println 1 'err ! ;
::adduse | --
	upper? 0? ( drop ; ) drop
	isused 1? ( drop ; ) drop
	tl 62 >? ( drop "nombre de importacion muy largo" full ; ) drop
	nused 127 >? ( drop "mas de 128 importaciones usadas" full ; ) drop
	nused 6 << 'used + tl over c! 1+ tk tl cmove 1 'nused +! ;

:ident64 | -- ; salta el 64 de cinvoke64
	ident tk c@ 57 >? ( drop ; ) drop ident ;
::scan1 | adr -- adr
	dup c@ 91 =? ( drop dup 1+ 'p ! ident adduse ; ) drop
	dup "invoke" a.starts 1? ( drop dup 6 + 'p ! ident64 adduse ; ) drop ;
::scanuse
	0 'nused !
	body ( bp <? scan1 1+ ) drop ;

|------------- importaciones como fasm
#sel * 512		| lineas de r3f.inc elegidas
#nsel

:name | n --
	3 << 'sel + @ 'p ! ident tk tl on ;
:cpout | src -- ; hasta la comilla
	c@+ 39 =? ( 2drop ; ) o1c cpout ;
:str | n -- ; cadena entre comillas
	3 << 'sel + @ 39 'sep ! after cpout ;

:selline | adr -- ; si el nombre se usa, lo agrega
	dup 'p ! ident ws ch 44 <>? ( 2drop ; ) drop
	isused 0? ( 2drop ; ) drop
	nsel 63 >? ( 2drop "mas de 64 importaciones de KERNEL32" full ; ) drop
	nsel 3 << 'sel + ! 1 'nsel +! ;

:nextline | adr -- adr'
	10 'sep ! after ;

:selall | adr --
	( dup c@ 1? drop dup selline nextline ) 2drop ;
:selimp
	0 'nsel !
	r3f ( dup c@ 1? drop
		dup "macro r3f_kernel32" a.starts 1? ( drop nextline selall ; ) drop
		nextline ) 2drop ;

:each | 'word --
	>b 0 ( nsel <? dup b> ex 1+ ) drop ;
:e.ilt "dq _" o name "-0x400000" ol ;
:e.iat name ":" ol e.ilt ;
:dup.iat dup name ":" ol dup e.ilt drop ;
:e.hint "_" o dup name ":" ol "dw 0" ol "db '" o str "',0" ol "align 2" ol ;
:i.ilt | n -- ; "dq _X-0x400000"
	"dq _" o name "-0x400000" ol ;
:i.iat | n --
	dup name ":" ol i.ilt ;
:i.hint | n --
	"_" o dup name ":" ol "dw 0" ol "db '" o str "',0" ol "zalign 2" ol ;

:genimp
	scanuse selimp
	"dd _lk-0x400000,0,0,_kn-0x400000,_ad-0x400000" ol
	"dd 0,0,0,0,0" ol
	"_kn:" ol "db 'KERNEL32',0" ol "zalign 2" ol "zalign 8" ol
	"_lk:" ol 0 ( nsel <? dup i.ilt 1+ ) drop "dq 0" ol
	"_ad:" ol 0 ( nsel <? dup i.iat 1+ ) drop "dq 0" ol
	0 ( nsel <? dup i.hint 1+ ) drop ;

|------------- expansion
:addext | src -- src
	dup 6 + 'p ! ident
	next 15 >? ( drop "mas de 16 extrn" full ; ) drop
	tl 62 >? ( drop "nombre extrn muy largo" full ; ) drop
	next 6 << 'ext + tl over c! 1+ tk tl cmove 1 'next +! ;

:incname | src -- ; nombre entre comillas a f.name
	39 'sep ! after 'f.name swap cpto ;

##expand.v
:include | src --
	incname
	"r3f.inc" 'f.name a.str= 1? ( drop fullname readfile 0? ( 1 'err ! ) 'r3f ! ; ) drop
	fullname readfile 0? ( drop "no existe " .print 'path .println 1 'err ! ; )
	dup expand.v ex 'here ! ;

:chkext | src -- src
	dup "extrn" a.word 0? ( drop ; ) drop addext ;
:chkfmt | src -- src
	dup "format" a.word 0? ( drop ; ) drop
	dup 7 + "ELF64" a.starts 1? ( 0 'pp.fmt ! ) drop ;

::line1 | src -- src'
	spaces
	dup "include" a.word 1? ( drop dup include skipline ; ) drop
	dup "macro" a.word 1? ( drop 125 'sep ! after skipline ; ) drop
	dup "r3f_kernel32" a.word 1? ( drop genimp skipline ; ) drop
	chkext chkfmt ,line ;

::expand | adr --
	( dup c@ 1? drop line1 ) 2drop ;

|------------- cabecera ELF
:ename | n -- ; nombre de la extrn n
	6 << 'ext + c@+ $ff and on ;
:e.str | n -- ; "s_X: db 'X',0"
	"s_" o dup ename ":" ol "db '" o ename "',0" ol ;
:e.sym | n --
	"dd s_" o ename "-dynstr" ol "db 0x12,0" ol "dw 0" ol "dq 0,0" ol ;
:e.num | n -- ; decimal
	10 <? ( $30 + o1c ; ) dup 10 / e.num 10 mod $30 + o1c ;
:e.rela | n --
	"dq got_" o dup ename "," o 1+ $100000000 * 6 + e.num ",0" ol ;
:e.stub | n --
	"got_" o dup ename ":" ol "dq 0" ol
	dup ename ":" ol "jmp qword[got_" o ename "]" ol ;

#h1 "db 0x7f,69,76,70,2,1,1,0
dq 0
dw 2,62
dd 1
dq start,64,0
dd 0
dw 64,56,4,0,0,0
dd 3,4
dq interp-0x400000,interp,interp,interp_end-interp,interp_end-interp,1
dd 1,7
dq 0,0x400000,0x400000,_end-0x400000,_end-0x400000,0x1000
dd 2,6
dq dyn-0x400000,dyn,dyn,dyn_end-dyn,dyn_end-dyn,8
dd 0x6474e551,6
dq 0,0,0,0,0,16
interp:
db '/lib64/ld-linux-x86-64.so.2',0
interp_end:
dynstr:
db 0
s_libc:
db 'libc.so.6',0
"
#h2 "dynstr_end:
align 8
dynsym:
dq 0,0,0
"

:elfhead
	'h1 o
	0 ( next <? dup e.str 1+ ) drop
	'h2 o
	0 ( next <? dup e.sym 1+ ) drop
	"hash:" ol "dd 1," o next 1+ e.num ",0" o next 1+ ( 1? 1- ",0" o ) drop 10 o1c
	"zalign 8" ol "rela:" ol
	0 ( next <? dup e.rela 1+ ) drop
	"dyn:" ol "dq 1,s_libc-dynstr,4,hash,5,dynstr,6,dynsym,10,dynstr_end-dynstr,11,24" ol
	"dq 7,rela,8," o next 24 * e.num ",9,24,0,0" ol "dyn_end:" ol
	0 ( next <? dup e.stub 1+ ) drop ;

::pp.build | "contenedor" -- f ; 0 si falla
	here 'body ! $800000 'here +!
	body 'bp !
	0 'err ! 0 'next ! 1 'pp.fmt !
	dup dirof
	'expand 'expand.v !
	readfile 0? ( "no existe el contenedor" .println ; )
	dup expand 'here !
	bp body - $7ff000 >? ( "fuente demasiado grande" full ) drop
	err 1? ( drop 0 ; ) drop
	| texto final
	here 'pp.src ! $800000 'here +!
	bp body - >r
	pp.src 'bp !
	pp.fmt 0? ( elfhead ) drop
	body r> on
	10 o1c "align 0x1000" pp.fmt 0? ( drop ol "_end:" ol 0 o1c $400000 'pp.base ! 1 ; )
	2drop 0 o1c $401000 'pp.base ! 1 ;

::pp.raw | "archivo" -- adr ; solo expande include , 0 si falla
	here 'body ! $800000 'here +!
	body 'bp ! 0 'err ! 0 'next !
	dup dirof 'expand 'expand.v !
	readfile 0? ( ; )
	dup expand 'here !
	err 1? ( drop 0 ; ) drop
	0 o1c bp 'here ! body ;
