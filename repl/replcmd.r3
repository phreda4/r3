| replcmd - session commands and the command table (docmd)
^repl/replcmdhelp.r3
^repl/replcmdzone.r3
^repl/replcmdproj.r3
^repl/replinst.r3

::cmd-clear | arg --
	drop 0 'ntl ! tp 'tp> ! 0 'scroll ! ;

:showfmt | --
	fmtname "format: %s" sprint 6 tl+
	stack$ 5 tl+
	lnb ;

:fmtidx | -- i ; the format named in 'tk (dec hex fix), -1 = none
	0 ( 3 <? dup 'fmtn swap n>>0 'tk swap =pre nip 1? ( drop ; ) drop 1+ ) drop -1 ;

:cmd-fmt | arg --
	arg1 0? ( drop fmtcycle showfmt ; ) drop
	fmtidx -? ( drop "usage: /fmt dec|hex|fix" lne ; )
	'fmt ! showfmt ;

::cmd-term | arg -- ; shows the output terminal of the last run (raw, in the normal screen)
	drop mark "mem/repl.log" loadtxt cutbanner
	tout[
	dup c@ 0? ( " (no output yet)" .write ) drop
	lbig 1? ( " (bigger than 1 MB, not shown: mem/repl.log)" .write ) drop
	.write
	.cr " -- end of output, press any key --" ]tout
	empty ;

:trace-msg | --
	trace 1? ( drop "trace on   -  stack at the exit of each project word, shown after the run" 5 tstep tsb ; ) drop
	"trace off" 5 tstep tsb ;

:cmd-trace | arg --
	arg1 0? ( drop trace 1 xor 'trace ! trace-msg ; ) drop
	"on" 'tk = 1? ( drop 1 'trace ! trace-msg ; ) drop
	"off" 'tk = 1? ( drop 0 'trace ! trace-msg ; ) drop
	"usage: /trace on|off" lne ;

:cmd-stack | arg --
	drop stack$ 5 tstep tsb ;

:cmd-exit | arg --
	drop tuiexit ;

| name and word together: the order does not matter
#cmdv
"/stack" 'cmd-stack
"/fmt" 'cmd-fmt
"/term" 'cmd-term
"/src" 'cmd-src
"/list" 'cmd-list
"/redef" 'cmd-redef
"/del" 'cmd-del
"/format" 'cmd-format
"/trace" 'cmd-trace
"/clear" 'cmd-clear
"/reset" 'cmd-reset
"/save" 'cmd-save
"/new" 'cmd-new
"/load" 'cmd-load
"/proj" 'cmd-proj
"/open" 'cmd-open
"/find" 'cmd-find
"/edit" 'cmd-edit
"/run" 'cmd-run
"/init" 'cmd-init
"/done" 'cmd-done
"/help" 'cmd-help
"/words" 'cmd-words
"/lib" 'cmd-lib
"/exit" 'cmd-exit
"/undo" 'cmd-undo
( 0 )

::docmd | adr -- ; the command goes to its word with the rest of the line
	'cmdv
	( dup c@ $ff and 1? drop
		dup pick2 = 1? ( drop >>0 @ swap >>sp swap ex ; ) drop
		>>0 8 + )
	3drop "unknown command  -  /help" tse ;
