| r3backend - how the assembler text of a target becomes an executable
| PHREDA 2026
|
| the generators (r3comp, r3comp4) only write asm/code.asm asm/data.asm asm/set.asm.
| the rest is a script of asm/ that takes the container (the asm file that includes those three:
| entry point, memory, imports of the system) and the name of the executable.
|
| one row for each target ( bo.osname ), 5 strings:
|   container, container terminal-safe, command, executable, command to run it
| "" in the command = there is no backend for the target
|
| to add a generator of machine code ( an assembler, or r3forth itself ) add a column or a table
| with the same words: r3build only uses bk.* to assemble and to run

^r3/d4/buildopt.r3

#bk.tab
"asm/r3fasm.asm" "asm/r3fasm_t.asm" "asm\compile.bat" "r3fasm.exe" "r3fasm.exe"				| WIN  fasm
"asm/r3fasm_lin.asm" "asm/r3fasm_lin_t.asm" "./asm/compilelin.sh" "r3forth" "./r3forth"		| LIN  fasm + ld
"" "" "" "" ""																				| MAC
"" "" "" "" ""																				| RPI
"asm/r3nasm_haiku.asm" "asm/r3nasm_haiku_t.asm" "./asm/compilehai.sh" "r3forth" "./r3forth"	| HAI  nasm + gcc

:bk.f | target n -- str ; string n of the row of the target
	swap 0 max 4 min 5 * + 'bk.tab swap n>>0 ;

|------- genx64 ( r3/d4/exegen/ ): ensambla el mismo contenedor sin fasm ni ld
::bk.gen | target -- "script"/0 ; solo WIN y LIN
	2 <? ( drop "r3/d4/exegen/genx64.r3" ; ) drop 0 ;

|WIN| #bk.r3 "r3"
|LIN| #bk.r3 "./r3lin"
|MAC| #bk.r3 "./r3mac"
|RPI| #bk.r3 "./r3rpi"
|HAI| #bk.r3 "./r3hai"

|WIN| ##bk.genlog ""		| sys has no shell in Windows: no redirection
|LIN| ##bk.genlog "> mem/genx64.log 2>&1"
|MAC| ##bk.genlog "> mem/genx64.log 2>&1"
|RPI| ##bk.genlog "> mem/genx64.log 2>&1"
|HAI| ##bk.genlog "> mem/genx64.log 2>&1"

::bk.ok? | target -- 0/1 ; there is a backend for the target
	2 bk.f c@ 0? ( ; ) drop 1 ;

::bk.container | target term -- str ; asm file of the container
	1 and? ( drop 1 bk.f ; ) drop 0 bk.f ;

::bk.gencmd | suffix target term out -- str/0 ; command line of genx64
	>r over bk.gen 0? ( r> drop nip nip nip ; )
	>r bk.container r> r> -rot 'bk.r3 "%s %s %s %s%s" sprint ;

::bk.cmd | target -- str
	2 bk.f ;

::bk.out | target -- str ; executable that the script makes
	3 bk.f ;

::bk.run | target -- str ; command that runs it
	4 bk.f ;
