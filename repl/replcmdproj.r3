| replcmdproj - commands on the project: /new /load /proj /save /open /find /run /edit /reset /undo
^repl/repltx.r3

#rdok 0

:resetdlg | -- ; dialogo de confirmacion (tui.r3: tuDlg + onTui)
	"Reset" 56 8 tuDlg
	fcr
	'pname "Empties stack, data and ALL the code of %s" sprint .cw
	'pname "(a copy is kept in %s.r3.bak)" sprint fMu .cw fTx
	fcr
	1 flxS fhome
	fMu "[ENTER] reset     [ESC] cancel" .cw
	flxRest
	tuDlgEnd
	uikey
	[esc] =? ( tuiexit )
	$d =? ( 1 'rdok ! tuiexit )
	drop ;

::cmd-reset | arg -- ; vacia todo: pila, datos y codigo del proyecto (pide confirmacion)
	drop 0 'rdok ! frame 'resetdlg onTui
	rdok 0? ( drop "reset cancelled" tsn ; ) drop
	proj-bak
	0 'sn ! data-clear proj-clear 0 'ninc0 ! psave
	'pname "stack, data and code cleared  (backup: %s.r3.bak)" sprint tsn ;

|---------------- comandos de proyecto
#ofile * 256

:switched | -- ; despues de cambiar de proyecto
	0 'sn ! data-clear proj-remember ;

:pwarns | -- ; warnings of the project words (the first 10 words that have them)
	0 0 ( m.count <?
		dup m.warns 1? ( rot 1+ -rot pick2 11 <? ( pick2 w.word ) drop ) drop
		1+ ) drop
	10 >? ( dup 10 - "...          %d more words with warnings" sprint 6 tl+ ) drop ;

:pinfo | --
	m.ready
	m.count ninc 'pname "project %s  -  %d includes, %d definitions" sprint 6 tl+
	m.ok 0? ( drop m.errline m.errmsg "the project does not compile: %s  (line %d)" sprint 4 tl+ 0 ) drop
	m.boots 1? ( dup 0 m.bootline swap "%d boot word(s) ignored when running  (first at line %d)" sprint 6 tl+ ) drop
	pwarns lnb ;

:ls-proj | --
|WIN|	"cmd /c ""dir /b repl\proj > mem/repl.ls 2>nul"""
|LIN|	"ls -1 repl/proj > mem/repl.ls 2>/dev/null"
|MAC|	"ls -1 repl/proj > mem/repl.ls 2>/dev/null"
|RPI|	"ls -1 repl/proj > mem/repl.ls 2>/dev/null"
|HAI|	"ls -1 repl/proj > mem/repl.ls 2>/dev/null"
	sys ;

::cmd-proj | arg --
	drop "Projects" 7 tl+
	ls-proj
	"mem/repl.ls" 8 14 showfile
	'pname "current: %s" sprint 6 tl+
	lnb ;

::cmd-save | arg --
	drop proj-save 0? ( drop savefail lnb ; ) drop
	'ppath "saved to %s" sprint 6 tl+
	lnb ;

:proj? | -- 0/1 ; existe el proyecto 'tk
	'tk 'tk 'pdir "%s%s/%s.r3" sprint filexist ;

::cmd-new | arg --
	trim tok drop
	'tk namecheck 0? ( drop "invalid name (a-z 0-9 _ -, up to 30)" lne ; ) drop
	proj? 1? ( drop "already exists: /load name" lne ; ) drop
	'tk setproj mkproj proj-clear psave switched
	pinfo ;

::cmd-load | arg --
	arg1 0? ( drop 0 cmd-proj ; ) drop
	proj? 0? ( drop "no such project (/proj lists them)" lne ; ) drop
	'tk setproj proj-load drop switched
	pinfo ;

:tryf | "fmt" -- 0/1 ; prueba una ruta candidata para 'tk
	'tk swap sprint
	dup filexist 0? ( 2drop 0 ; ) drop
	".r3" =pos 0? ( 2drop 0 ; ) drop
	'ofile strcpy 1 ;

:resolve | arg -- 0/1 ; 'ofile = archivo .r3 encontrado
	arg1 0? ( drop 0 ; ) drop
	"%s" tryf 1? ( ; ) drop
	"r3/%s" tryf 1? ( ; ) drop
	"%s.r3" tryf 1? ( ; ) drop
	"r3/%s.r3" tryf ;

:lastsep | str -- adr ; the last / or \ of str, 0 = none
	0 swap ( c@+ $ff and 1? $2f =? ( rot drop over 1- -rot ) $5c =? ( rot drop over 1- -rot ) drop ) 2drop ;

:projbase | -- ; 'tk = nombre del archivo sin ruta ni .r3
	'ofile lastsep 0? ( drop 'ofile 1- ) 1+
	'tk strcpy
	'tk ".r3" findstr dup 1? ( 0 over c! ) 2drop
	'tk sanit ;

#odir * 256

#onm * 64

#oinc * 256

:dirof | -- ; 'odir = the folder of 'ofile
	'ofile 'odir strcpy
	'odir lastsep 0? ( 'odir + ) 0 swap c! ;

:reinc | i -- ; "^./x" is relative to the folder of the file that is opened
	incnth
	dup "^./" =pre nip 0? ( 2drop ; ) drop
	dup 3 + 'odir "^%s/%s" sprint 'oinc strcpy
	'oinc swap strcpy ;

:fixincs | --
	dirof 0 ( ninc <? dup reinc 1+ ) drop ;

::cmd-open | arg --
	resolve 0? ( drop "file not found (/find text)" lne ; ) drop
	projbase
	'tk namecheck 0? ( drop "invalid project name" lne ; ) drop
	proj? 1? ( drop "a project with that name already exists (/load)" lne ; ) drop
	'tk 'onm strcpy
	mark 'ofile loadtxt proj-parse empty
	lbig pro or 1? ( drop proj-load drop "the file is too big for the REPL, not opened" lne ; ) drop
	fixincs
	'onm setproj mkproj
	psave switched
	'ofile "base code: %s" sprint 6 tl+
	pinfo ;

::cmd-find | arg --
	arg1 0? ( drop "usage: /find text" lnn ; ) drop
	'tk findcheck 0? ( drop "only letters, digits, _ - ." lne ; ) drop
	'tk
|WIN|	"cmd /c ""dir /s /b r3\*%s*.r3 > mem/repl.ls 2>nul"""
|LIN|	"find r3 -iname ""*%s*.r3"" | sort > mem/repl.ls 2>/dev/null"
|MAC|	"find r3 -iname ""*%s*.r3"" | sort > mem/repl.ls 2>/dev/null"
|RPI|	"find r3 -iname ""*%s*.r3"" | sort > mem/repl.ls 2>/dev/null"
|HAI|	"find r3 -iname ""*%s*.r3"" | sort > mem/repl.ls 2>/dev/null"
	sprint sys
	"mem/repl.ls" fsize 0? ( drop "no results" lnn ; ) drop
	"mem/repl.ls" 8 14 showfile
	"/open path   opens it as a project" 6 tl+
	lnb ;

:runerr | -- ; muestra error.log como main.r3
	"error.log" filexist 0? ( drop ; ) drop
	.cr .bred .white " * ERROR * " .write .reset .cr
	mark "error.log" loadtxt .write empty .cr
	"error.log" delete ;

::cmd-run | arg --
	drop psave
	tout[
	'ppath r3run
	.reterm
	runerr
	" -- done, press any key --" ]tout
	"project launched" lnn ;

::cmd-edit | arg --
	drop psave
	'ppath 'menubuf strcpy
	'menubuf 1024 "mem/menu.mem" save
	.masb .flush
	"r3/d4/r3ide.r3" r3run
	.reterm .alsb .flush
	proj-load drop data-clear
	pinfo ;

::cmd-undo | arg --
	drop proj-undo 0? ( drop "nothing to undo" lne ; ) drop
	"undone  (/undo again redoes it)" lnn ;

::proj-boot | -- ; abre el ultimo proyecto (o scratch)
	'tk mark "mem/repl.last" loadtxt trim copynom empty
	'tk namecheck 0? ( "scratch" 'tk strcpy ) drop
	'tk setproj proj-ensure 0? ( savefail ) drop proj-load drop proj-remember ;
