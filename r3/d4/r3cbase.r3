| r3cbase - what the generators of assembler text (r3comp, r3comp4) share
| PHREDA 2026
|
| input : mem/plain.r3 (made by r3plain.r3)
| output: asm/code.asm asm/data.asm asm/set.asm  (the generators only write text:
|         r3build assembles it, see asm/compile*.bat|sh and r3backend.r3)
| log   : mem/asm.log mem/asm.sum  (see blog.r3)
|
| the words of the files (filecode, filedata) call the generator, so they stay in each one

^r3/lib/console.r3
^r3/d4/r3token.r3
^r3/d4/buildopt.r3
^r3/d4/blog.r3

##filename "mem/plain.r3"

::,lf 10 ,c ;

::savefile | "file" --
	savemem empty ;

::fileset
	mark
	"; r3 simple compiler - settings" ,s ,lf
	switchmem 20 << "MEMSIZE equ 0x%h" ,print ,lf
	"VEROPT equ 1" ,s ,lf
	"asm/set.asm" savefile ;

|---------------------------------------------------------------
| the target is in the header of plain.r3 ( | target LIN )
::targetplain
	src "| target " findstr 0? ( drop ; )
	9 + 0
	( 5 <?
		over over bo.osname =pre
		1? ( pick2 'osgen ! ) 2drop
		1+ ) 2drop ;
