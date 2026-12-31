| r3build - build center: options, and the two processes of the build
| the code is the one selected in main.r3 (mem/menu.mem)
| PHREDA 2026
|
| compile = two processes. each one is a program of r3/d4 that r3build runs, they talk with files:
|
|   1 PLAIN          r3plain.r3         source -> mem/plain.r3
|   2 MACHINE CODE   plain.r3 -> executable
|     a generate asm   r3comp4.r3   -> asm/code.asm asm/data.asm asm/set.asm
|     b assemble       script of asm/, or genx64 (see r3backend.r3)  -> executable
|     c run
|
| options (buildopt.r3) are saved in mem/build.mem
| every process leaves its log in mem/plain.log mem/asm.log mem/bin.log and its summary in .sum

^r3/util/tui.r3
^r3/d4/r3token.r3
^r3/d4/buildopt.r3
^r3/d4/r3backend.r3

#bfile * 1024		| source file
#hostos 0			| the system where r3build runs

|---- info of the loaded code
#ncode #ndata #nshort
#lastinl -1

:statword | nro --
	nro>dic @+ swap @ 32 >>>		| info1 len
	swap 1 and? ( 2drop 1 'ndata +! ; )
	drop bo.inline <=? ( bo.inline 1? ( 1 'nshort +! ) drop )
	drop 1 'ncode +! ;

:calcstats
	0 'ncode ! 0 'ndata ! 0 'nshort !
	0 ( cntdef <? dup statword 1+ ) drop
	bo.inline 'lastinl ! ;

|---- output viewer: plain.r3, code.asm, data.asm, log
#vtab 0				| 0 plain.r3  1 code.asm  2 data.asm  3 log
#vwmark 0			| here after loading the code: the text of the viewer is made over it
#vlist 0			| the lines: after the text
#vview 0 0			| tuList: selected line, first line

:vtext | n -- 'to ; the text of the tab, loaded at here
	here swap
	0? ( drop "mem/plain.r3" load ; )
	1 =? ( drop "asm/code.asm" load ; )
	2 =? ( drop "asm/data.asm" load ; )
	drop "mem/genx64.log" load "mem/bin.log" load "mem/asm.log" load "mem/plain.log" load ;	| the last stage first

#pcr 0

:vline | c -- ; a char of the text: CR, LF or CRLF end a line ( 0 ), a tab is 4 spaces
	13 =? ( drop 0 ca!+ 1 'pcr ! ; )
	10 =? ( drop pcr 0? ( 0 ca!+ ) drop 0 'pcr ! ; )
	0 'pcr !
	9 =? ( drop $20 ca!+ $20 ca!+ $20 ca!+ $20 ca!+ ; )
	ca!+ ;

:vlines | from to -- ; text -> lines ended with 0 after the text, the list ends with 0
	dup 'vlist ! dup >a swap 0 'pcr !
	( over <? c@+ vline ) 2drop
	0 ca!+ 0 ca!+ ;

:vopen | n --
	dup 'vtab !
	vwmark 'here !
	vtext
	here =? ( drop "(not generated yet)" here strcpyl 1- )
	here swap vlines
	a> 'here !
	0 'vview ! 0 'vview 8 + ! ;

|---- load
:loadinfo
	0 0 error!
	'bfile r3load
	0 'ncode ! 0 'ndata ! 0 'nshort !
	here 'vwmark !
	error 1? ( drop ; ) drop
	calcstats ;

:reload
	empty empty mark
	loadinfo
	vtab vopen ;

|---- the stages: 0 plain  1 generate asm  2 assemble  3 run
#sst 0 0 0 0		| state: 0 pending, 1 ok, 2 failed, 3 stale ( an input changed )
#stm 0 0 0 0		| ms of the last run
#ssum * 1024		| summary of each stage ( 256 bytes )
#t0 0

:st@ | n -- v
	3 << 'sst + @ ;

:st! | v n --
	3 << 'sst + ! ;

:ssum@ | n -- str
	8 << 'ssum + ;

:sum! | "text" n --
	ssum@ strcpy ;

:stale1 | n --
	dup st@ 1 =? ( drop 3 swap st! ; ) 2drop ;

:stale | from -- ; the stages that were ok from n on are stale
	( 4 <? dup stale1 1+ ) drop ;

:fail | n -- 0
	2 over st! 1+ stale 0 ;

:okst | n -- 1
	1 over st! 1+ stale 1 ;

:tstart
	msec 't0 ! ;

:tdone | n --
	msec t0 - swap 3 << 'stm + ! ;

:getsum | "file" n -- ; the summary line of the stage
	ssum@ 0 over c!
	swap load 0 swap c! ;

:sysrun | -- ; the child uses the normal screen
	.masb .reset .cls .flush ;

:backtui
	.reterm .alsb .flush tuR! ;

:dplain | -- ok
	bo.save
	"mem/plain.r3" delete "mem/plain.sum" delete
	tstart sysrun
	"r3/d4/r3plain.r3" r3run
	.reterm
	0 tdone
	"mem/plain.sum" 0 getsum
	"mem/plain.r3" filexist 0? ( drop 0 fail ; ) drop
	0 okst ;

:genprog | -- str
	"r3/d4/r3comp4.r3" ;

:allexist | -- 0/1
	"asm/code.asm" filexist 0? ( ; ) drop
	"asm/data.asm" filexist 0? ( ; ) drop
	"asm/set.asm" filexist 1? ( drop 1 ; ) ;

:dgen | -- ok
	"asm/code.asm" delete "asm/data.asm" delete "asm/set.asm" delete "mem/asm.sum" delete
	tstart sysrun
	genprog r3run
	.reterm
	1 tdone
	"mem/asm.sum" 1 getsum
	allexist 0? ( drop 1 fail ; ) drop
	1 okst ;

:binfail | "message" -- 0
	2 sum! 2 fail ;

#genok 0

:asmgen | -- ok ; assemble with genx64 if the option is on
	bo.genx64 0? ( ; ) drop
	'bk.genlog bo.target bo.term bo.target bk.out bk.gencmd 0? ( ; )
	sys
	bo.target bk.out filexist ;

:asmscript
	bo.target bk.out bo.target bo.term bk.container bo.target bk.cmd "%s %s %s" sprint sys ;

:usegen? | -- 0/1 ; genx64 is on and works for the target
	bo.genx64 0? ( ; ) drop bo.target bk.gen 1? ( drop 1 ; ) ;

:asmvia | -- str
	usegen? 0? ( drop "" ; ) drop
	genok 1? ( drop "  genx64" ; ) drop "  (genx64 failed, used the script)" ;

:dbin | -- ok
	bo.target bk.ok? 0? ( drop bo.target bo.osname "no assembler for the target %s" sprint binfail ; ) drop
	bo.target bo.term bk.container filexist 0? ( drop
		bo.target bo.term bk.container "container not found: %s" sprint binfail ; ) drop
	bo.target bk.out delete "mem/bin.log" delete "mem/genx64.log" delete
	tstart sysrun
	asmgen dup 'genok ! 0? ( asmscript ) drop
	.reterm
	2 tdone
	bo.target bk.out fileinfo 0? ( drop "the assembler failed, see the log" binfail ; ) drop
	fileisize 10 >> asmvia swap bo.target bk.out "%s  %d KB%s" sprint 2 sum!
	2 okst ;

:drun | -- ok
	bo.target hostos <>? ( drop "the target is not this system" 3 sum! 3 fail ; ) drop
	bo.target bk.out filexist 0? ( drop "there is no executable: assemble first" 3 sum! 3 fail ; ) drop
	tstart sysrun
	bo.target bk.run sys
	.reterm
	3 tdone
	"" 3 sum!
	3 okst ;

:stage | n -- ok ; run the stage
	0? ( drop dplain ; )
	1 =? ( drop dgen ; )
	2 =? ( drop dbin ; )
	drop drun ;

:prereq | n -- ok ; make the stages before n that are not ok
	0 ( over <?
		dup st@ 1 <>? ( drop dup stage 0? ( 3drop 0 ; ) )
		drop 1+ ) 2drop 1 ;

:build | n -- ; the stage n ( always ) and what it needs
	dup prereq 0? ( 2drop ; ) drop
	stage drop ;

:anyfail? | -- 0/1
	0 ( 4 <? dup st@ 2 =? ( 2drop 1 ; ) drop 1+ ) drop 0 ;

:act | n -- ; run, then show the output of the stage ( the log if something failed )
	error 1? ( 2drop ; ) drop
	dup build
	anyfail? 1? ( 2drop 3 vopen backtui ; ) drop
	3 =? ( drop vtab vopen backtui ; )
	0? ( drop 0 vopen backtui ; ) drop
	1 vopen backtui ;

:actall | -- ; plain, asm and executable again
	error 1? ( drop ; ) drop
	0 0 st! 0 1 st! 0 2 st!
	2 act ;

:dvm | -- ; plain.r3 runs in the vm of r3
	"mem/plain.r3" filexist 0? ( drop ; ) drop
	sysrun "mem/plain.r3" r3run backtui ;

|---- options changed: the stages that depend on them are stale
#lopt 0 0 0 0 0 0 0 0 0	| the options of the last frame ( same order as bo.* )

:lcopy
	0 ( 9 <? dup 3 << dup 'bo.target + @ swap 'lopt + ! 1+ ) drop ;

:chg? | 'var 'last -- 0/1 ; the option changed ( remember it )
	over @ over @ =? ( 3drop 0 ; )
	swap ! drop 1 ;

:chkopts
	bo.target osgen <>? ( 'osgen ! reload ) drop
	'bo.target 'lopt chg?		1? ( 0 stale tuR! ) drop
	'bo.inline 'lopt 8 + chg?	1? ( 0 stale calcstats tuR! ) drop
	'bo.budget 'lopt 16 + chg?	1? ( 0 stale tuR! ) drop
	'bo.unroll 'lopt 24 + chg?	1? ( 0 stale tuR! ) drop
	'bo.bigbuf 'lopt 56 + chg?	1? ( 0 stale tuR! ) drop
	'bo.align 'lopt 48 + chg?	1? ( 1 stale tuR! ) drop
	'bo.term 'lopt 40 + chg?	1? ( 2 stale tuR! ) drop
	'bo.genx64 'lopt 64 + chg?	1? ( 2 stale tuR! ) drop ;

|---- focus by panel: Tab / Shift+Tab change panel, up / down move inside the first four
|     widgets of each panel, in draw order: Target 0-4, Inline 5-9, Budget 10-14, Machine code 15-17, Output 18
#pstart 0 5 10 15 18 19

:pstart@ | n -- id
	3 << 'pstart + @ ;

:curpanel | -- n
	0 ( dup 1+ pstart@ tuFocus <=? drop 1+ ) drop ;

:gopanel | n --
	pstart@ tuFocus! ;

:ptab | dir --
	curpanel +
	-? ( drop 4 gopanel ; )
	5 >=? ( drop 0 gopanel ; )
	gopanel ;

:pstep | dir --
	curpanel 4 >=? ( 2drop ; )
	dup pstart@ swap 1+ pstart@ rot tuFocus +
	pick2 <? ( drop 1- nip tuFocus! ; )
	over >=? ( 2drop tuFocus! ; )
	nip nip tuFocus! ;

|---- screen
:cntlines | -- line
	1 src ( lerror <? c@+ 13 =? ( rot 1+ -rot ) drop ) drop ;

:errinfo
	fRd error .write fcr
	fTx "line " .write cntlines .d .write
	"  near: " .write lerror "%w" .print fcr ;

:panelTarget
	.wborde tuWin $1 " Target " .wtitle
	1 1 flpad
	0 'bo.target "Windows (WIN)" tuRadio
	1 'bo.target "Linux   (LIN)" tuRadio
	2 'bo.target "Mac     (MAC)" tuRadio
	3 'bo.target "RPi     (RPI)" tuRadio
	4 'bo.target "Haiku   (HAI)" tuRadio ;

:panelInline
	.wborde tuWin $1 " 1 Plain: inline " .wtitle
	1 1 flpad
	0 'bo.inline "0   none" tuRadio
	4 'bo.inline "4   low" tuRadio
	7 'bo.inline "7   normal" tuRadio
	12 'bo.inline "12  high" tuRadio
	20 'bo.inline "20  max" tuRadio ;

:panelBudget
	.wborde tuWin $1 " 1 Plain: budget " .wtitle
	1 1 flpad
	1 'bo.budget "1   tight" tuRadio
	2 'bo.budget "2   normal" tuRadio
	4 'bo.budget "4   loose" tuRadio
	'bo.unroll "unroll formats" tuCheck
	'bo.bigbuf "big buffers out" tuCheck ;

:panelMachine
	.wborde tuWin $1 " 2 Machine code " .wtitle
	1 1 flpad
	'bo.term "terminal safe" tuCheck
	'bo.align "align loops" tuCheck
	'bo.genx64 "genx64 (no fasm)" tuCheck
	fDi fhome
	bo.target bk.ok? 0? ( drop "no assembler for this target" tuLabel fTx ; ) drop
	bo.target bo.term bk.container tuLabel
	fTx ;

|--- pipeline
#cn 0		| stage of the row
#hnt 0		| what the stage will do

:stcolor | n --
	st@ 1 =? ( drop fGr ; ) 2 =? ( drop fRd ; ) 3 =? ( drop fYe ; ) drop fDi ;

:sname | n -- str
	st@ 1 =? ( drop "ok" ; ) 2 =? ( drop "FAILED" ; ) 3 =? ( drop "stale" ; ) drop "-" ;

:srow | "label" "key" "hint" n -- ; a row: key, label, state, time, summary
	'cn ! 'hnt !
	fx .col fPr .write fTx
	fx 4 + .col .write
	fx 26 + .col cn stcolor cn sname .write
	fx 35 + .col
	cn st@ 1? ( fMu cn 3 << 'stm + @ "%d ms" .print ) drop
	fx 45 + .col fw 46 - 1 max
	cn st@
	1 =? ( drop fTx cn ssum@ lwrite fcr ; )
	2 =? ( drop fRd cn ssum@ lwrite fTx fcr ; )
	3 =? ( drop fDi cn ssum@ lwrite fTx fcr ; )
	drop fDi hnt lwrite fTx fcr ;

:rowasm | -- ; the row of the assembler
	"  b  assemble" "F4"
	bo.target bk.ok? 0? ( drop "no assembler for this target" 2 srow ; ) drop
	usegen? 1? ( drop bo.target bo.term bk.container "genx64  via %s" sprint 2 srow ; ) drop
	bo.target bk.cmd bo.target bo.term bk.container "%s  via %s" sprint 2 srow ;

:panelPipeline
	.wborde tuWin $1 " Build " .wtitle
	1 1 flpad fhome
	error 1? ( drop errinfo ; ) drop
	"1  PLAIN" "F2" "source -> mem/plain.r3  ( constants, inline, dead code )" 0 srow
	fx 4 + .col fMu "2  MACHINE CODE" .write fDi "   plain.r3 -> executable" .write fTx fcr
	"  a  generate asm" "F3" genprog "%s -> asm/code.asm data.asm set.asm" sprint 1 srow
	rowasm
	"  c  run" "F5" bo.target bk.run 3 srow ;

:vtabone | n "name" --
	over vtab =? ( .rev ) drop
	swap 1+ " %d " .print .write " " .write .reset fTx "  " .write ;

:vtabs
	fhome
	0 "plain.r3" vtabone 1 "code.asm" vtabone 2 "data.asm" vtabone 3 "log" vtabone ;

:panelView
	.wborde tuWin $1 " Output " .wtitle
	1 1 flpad
	vtabs
	1 'fy +! -1 'fh +!
	'vview vlist tuList ;

:head
	fhome bg3 fPr .Bold " BUILD " .write .NBold fTx 'bfile .write
	error 1? ( drop .eline ; ) drop
	fMu nshort cnttok cntdef cntinc "   files %d  defs %d  tokens %d  short words %d" .print
	.eline ;

:foot
	fhome bg3
	fPr " TAB" .write fTx " Panel " .write
	fPr "F2" .write fTx " Plain " .write
	fPr "F3" .write fTx " Asm " .write
	fPr "F4" .write fTx " Assemble " .write
	fPr "F5" .write fTx " Run " .write
	fPr "F6" .write fTx " All " .write
	fPr "F7" .write fTx " Run plain " .write
	fPr "1-4" .write fTx " Output " .write
	fPr "ESC" .write fTx " Exit" .write .eline ;

:keys
	uikey
	[tab] =? ( 1 ptab ) [shift+tab] =? ( -1 ptab )
	[dn] =? ( 1 pstep ) [up] =? ( -1 pstep )
	[f2] =? ( 0 act ) [f3] =? ( 1 act ) [f4] =? ( 2 act ) [f5] =? ( 3 act )
	[f6] =? ( actall ) [f7] =? ( dvm )
	$31 =? ( 0 vopen tuR! ) $32 =? ( 1 vopen tuR! ) $33 =? ( 2 vopen tuR! ) $34 =? ( 3 vopen tuR! )
	[esc] =? ( tuiexit )
	drop
	chkopts ;

:screen
	.reset bg0 fTx .cls
	1 flxN head
	1 flxS foot
	8 flxN flxpush
	22 flxO panelTarget
	20 flxO panelInline
	22 flxO panelBudget
	flxRest panelMachine
	flxpop
	10 flxN panelPipeline
	flxRest panelView
	keys ;

|-----------------------------------
:
	'bfile "mem/menu.mem" load drop
	osgen 'hostos !
	osgen 'bo.target !
	bo.load
	bo.target 'osgen !
	lcopy
	mark
	loadinfo
	0 vopen
	.alsb
	'screen onTui
	bo.save ;
