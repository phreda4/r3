|MEM 128
| r3repl - REPL environment for R3Forth with a text box of several lines  (folder repl/)  TUI version (util/tui.r3)
| The box edits a zone as a whole: a definition (:), a data (#), a block of comments (|) or a line to run.
| What is typed is classified while it is typed: the color of the bar and of the words tells what it is.
|   immediate (blue)  it is run, it goes to the history and not to the code
|   code (violet)     a definition: enter takes it when it is closed ; ctrl+j new line
|   data (green) / comments (gray)
|   redefinition (yellow)  /redef loads a zone in the box, enter puts it back in its place
| The text of the project is a list of zones (replzone.r3), the box is replbox.r3, the formatter replfmt.r3.
| The session, the generation and the model are the libraries of repl.r3 (replcore replgen replchk replmodel).
| modules (each one includes what it needs):
|   repllog replout replpop replview repltx repleval replcmdhelp replcmdzone replcmdproj replcmd replinput
^repl/replinput.r3

|---------------- pantalla (tui): tecla -> dibujo
:replscr | --
	onkey drawscr ;

:initmem | -- ; big buffers (>8192) are reserved in the boot: tp recs ppool
	here
	dup 'tp ! $20000 +
	dup 'recs ! 65536 +
	dup 'ppool ! 131072 +
	'here !
	tp 'tp> ! ;

:main | --
	core-init m.init initmem hw.load drop
	0 'fparen ! bx.clear
	data-clear proj-boot hist-load
	.alsb
	'replscr onTui 
	.masb .showc .Reset .flush ;

: main ;
