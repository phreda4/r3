| replcmdzone - commands on the code: /list /redef /del /format /src /init /done
^repl/repltx.r3

#srcmax 256

:src-all | -- ; all the definitions, up to srcmax lines
	defs 6 srcmax showtxt
	0? ( "(no definitions)" 6 tl+ ) drop
	defl srcmax >? ( defl srcmax - "...  %d more lines" sprint 6 tl+ ) drop
	lnb ;

:zone-show | i -- ; the lines of zone i (the text is cut for a moment at its end)
	z[ 6 srcmax showtxt drop ]z lnb ;

:kch | kind -- "mark"
	1 =? ( drop ":" ; ) 2 =? ( drop "#" ; ) 3 =? ( drop "|" ; ) drop "-" ;

:zmatch? | i -- 0/1 ; the name has the text of the argument
	'tk c@ $ff and 0? ( 2drop 1 ; ) drop
	z.name 'tk findstr 1? ( drop 1 ; ) drop 0 ;

:zrow | i --
	dup z.nl swap dup z.name swap dup z.kind kch swap 1+
	"%d  %s  %s   (%d)" sprint 6 tl+ ;

:zshow | cnt i -- cnt' i ; one zone of the list: cnt = zones that match so far (only 60 are shown)
	dup zmatch? 0? ( drop ; ) drop
	swap 1+ swap
	over 60 >? ( drop ; ) drop
	dup zrow ;

::cmd-list | arg --
	arg1 drop z.build
	0 0 ( zn <? zshow 1+ ) drop			| cnt
	0? ( "(no zones)" 6 tl+ )
	60 >? ( dup 60 - "...  %d more" sprint 6 tl+ )
	drop lnb ;

::cmd-redef | arg -- ; a zone goes to the box, to replace it when the box is taken
	arg1 drop z.build zarg
	-? ( drop "no such zone  -  see /list" lne ; )
	dup z.len 7900 >=? ( 2drop "zone too big for the box, use /edit" lne ; ) drop
	dup bx.zone
	dup z.name over 1+ "zone %d  %s  is in the box  -  enter takes it, esc cancels" sprint 6 tl+ drop
	lnb ;

::cmd-del | arg --
	arg1 0? ( drop "usage: /del word|n" lne ; ) drop
	z.build zarg
	-? ( drop "no such zone  -  see /list" lne ; )
	dup z.name 'tk strcpy
	tx[ swap z.delete drop
	tx? 0? ( drop "not deleted" lne ; ) drop ]tx
	'tk "deleted  %s" sprint 6 tl+ lnb ;

::cmd-format | arg -- ; the code of the project is formatted and the zones are separated by a blank line
	drop tx[
	defs-fmt-all
	tx? 0? ( drop "not formatted" lne ; ) drop ]tx
	z.build zn "formatted  %d zones" sprint 6 tl+ lnb ;

::rz-commit | -- ok ; the text of the box replaces the zone bxrz
	z.build bxrz zn >=? ( drop "the zone is not there any more" lne 0 ; ) drop
	tx[
	bxrz bx.out z.replace 0? ( drop tx-undo "the text of the project is full" lne 0 ; ) drop
	tx? 0? ( ; ) drop
	z.build bxrz fmt-zone z.norm drop
	]tx m.ready
	bxrz z.name m.find -? ( drop "replaced" 6 tl+ lnb 1 ; )
	dup m.eff effstr over m.name "replaced  %s  ( %s )" sprint 6 tl+ w.word lnb 1 ;

::cmd-src | arg -- ; /src: the definitions of the project ; /src word: only that one
	arg1 0? ( drop src-all ; ) drop
	z.build 'tk z.find -? ( drop "word not found in the project" lne ; )
	zone-show ;

#hname * 32

:hook-show | --
	z.build 'hname z.find -? ( drop "(none)" 6 tl+ ; )
	zone-show ;

:hook-del | -- ; every definition of the hook, as a whole zone
	( z.build 'hname z.find +? z.delete drop ) drop ;

:hook-check | -- ok ; compiles the project (no hooks, no line) to validate it
	gen-proj
	chk-run 0? ( drop 1 ; ) drop
	show-chk 0 ;

:hook-cmd | arg "name" -- ; /init and /done: one-line hook definition in the project
	'hname strcpy
	trim
	dup c@ 0? ( 2drop hook-show lnb ; ) drop
	"off" over = 1? ( 2drop proj-bak hook-del psave "hook removed" lnn ; ) drop
	ninc 'ninc0 !
	tx[ swap
	hook-del
	'hname ":%s %s ;" sprint 'lo2 strcpy
	'lo2 defs+
	hook-check 0? ( drop tx-undo ninc0 'ninc ! "hook rejected" lnn ; ) drop
	]tx hook-show lnb ;

::cmd-init | arg --
	"repl-init" hook-cmd ;

::cmd-done | arg --
	"repl-done" hook-cmd ;
