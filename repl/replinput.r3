| replinput - keyboard: history, what enter does with the box, keys
^repl/repleval.r3
^repl/replcmd.r3

|---------------- historial (no se guarda con el proyecto)
#hist * 8192

#hcnt 0 #hp 0

:hslot | n -- adr
	31 and 8 << 'hist + ;

:hist+ | str --
	hcnt hslot strcpy 1 'hcnt +! 0 'hp ! ;

:hist-save | --
	mark
	hcnt 32 - 0 max ( hcnt <? dup hslot ,s ,nl 1+ ) drop
	"mem/repl.hist" savemem
	empty ;

::hist-load | --
	mark "mem/repl.hist" loadtxt
	( dup c@ $ff and 1? drop
		dup lcopy
		'lo2 255 + 0 swap c!
		'lo2 c@ 1? ( 'lo2 hist+ ) drop
		nextl )
	2drop empty 0 'hp ! ;

:hup | -- ; recorre el historial hacia atras
	hp 1+ dup hcnt >? ( 2drop ; ) drop
	dup 32 >? ( 2drop ; ) drop
	dup 'hp !
	hcnt swap - hslot bx.set popup! ;

:hdn | --
	hp 0? ( drop ; ) drop
	hp 1- dup 'hp !
	0? ( drop bx.clear popup! ; )
	hcnt swap - hslot bx.set popup! ;

|---------------- entrada de teclado
:fin | --
	0 'busy ! popup! ;

|---------------- the box: enter takes it, ctrl+j new line
:echo-box | -- ; the lines of the box to the transcript
	1 'bx ( dup c@ $ff and 1? drop
		dup lcopy 'lo2 c@ 1? ( 'lo2 pick3 tl+p drop rot drop 9 -rot ) drop
		nextl ) 3drop ;

:hist-box | -- ; the first line goes to the history
	'bx lcopy 'lo2 255 + 0 swap c! 'lo2 hist+ hist-save ;

:lead | s -- n ; spaces at the start of the line s
	0 swap ( dup 'bx + c@ $ff and 32 =? drop swap 1+ swap 1+ ) 2drop ;

:spaces | n --
	( 1? 1- 32 bx.ins ) drop ;

:indent | -- ; the new line has the indentation of the line above (2 spaces under a : line)
	bxc 1- bx.ls
	dup 'bx + c@ $ff and $3a =? ( 2drop 2 spaces ; ) drop
	lead spaces ;

:nlin | -- ; new line
	10 bx.ins indent popup! ;

:take | -- ; the box is a line to run or a new zone
	bx.mode 1 =? ( hist-box ) 5 =? ( hist-box ) drop
	echo-box
	bx.out dup c@ $ff and $2f =? ( drop bx.clear docmd ; ) drop
	real-eval 0? ( bx.mode 1 =? ( bx.clear ) 5 =? ( bx.clear ) drop ) 1? ( bx.clear ) drop ;

:unclosed | -- "msg" ; in a line or a data the compiler would report it in another place
	bx.first c@ $ff and $2f =? ( drop 0 ; ) drop
	bx.mode 1 =? ( drop bx.open ; ) 3 =? ( drop bx.open ; ) drop 0 ;

:submit | --
	bx.mode 0? ( drop ; ) drop
	unclosed 1? ( tse ; ) drop
	0 'scroll !
	bxrz 0 >=? ( drop rz-commit 1? ( bx.clear ) drop fin ; ) drop
	bx.mode 2 =? ( drop bx.complete? 0? ( drop bx.err tse ; ) ) drop
	take fin ;

:kenter | -- ; a line is taken at once, a zone when it is complete and the cursor is at its end
	bx.mode 0? ( drop ; ) 1 =? ( drop submit ; ) 5 =? ( drop submit ; ) drop
	bxc bx.len <? ( drop nlin ; ) drop
	bx.complete? 1? ( drop submit ; ) drop
	'bx bxc + 1- c@ $ff and 10 =? ( drop submit ; ) drop
	nlin ;

:kup | --
	pn 1? ( drop psel 1- 0 max 'psel ! selvis ; ) drop
	bx.up 1? ( drop popup! ; ) drop
	bx.nl 1 =? ( drop bxrz -? ( drop hup ; ) ) drop ;

:kdn | --
	pn 1? ( drop psel 1+ nc 1- min 'psel ! selvis ; ) drop
	bx.down 1? ( drop popup! ; ) drop
	bx.nl 1 =? ( drop bxrz -? ( drop hdn ; ) ) drop ;

:ktab | --
	pn 1? ( drop accept popup! ; ) drop
	32 bx.ins 32 bx.ins popup! ;

:kesc | --
	pn 1? ( drop 0 'pn ! ; ) drop
	bx.len 1? ( drop bxrz 0 >=? ( drop "redefinition canceled" lnn 0 ) drop bx.clear popup! ; ) drop
	tuiexit ;

::onkey | -- ; the key (uiKey) goes to its action
	uiKey
	12 =? ( drop 0 cmd-clear ; )
	6 =? ( drop fmtcycle ; )
	20 =? ( drop 0 cmd-term ; )
	10 =? ( drop nlin ; )
	[enter] =? ( drop kenter ; )
	[back] =? ( drop bx.back popup! ; )
	[del] =? ( drop bx.del popup! ; )
	[le] =? ( drop bx.left popup! ; )
	[ri] =? ( drop bx.right popup! ; )
	[home] =? ( drop bx.home popup! ; )
	[end] =? ( drop bx.end popup! ; )
	[tab] =? ( drop ktab ; )
	[up] =? ( drop kup ; )
	[dn] =? ( drop kdn ; )
	[pgup] =? ( drop 5 'scroll +! clampscroll ; )
	[pgdn] =? ( drop -5 'scroll +! clampscroll ; )
	32 126 in? ( bx.ins popup! ; )
	$3 =? ( 1+ ) $4 =? ( tuiexit ) | ctrl+c +d
	[esc] =? ( drop kesc ; )
	drop ;
