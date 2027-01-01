| repltx - safe changes of the project text: save, backup/restore, model errors, zone of an argument
^repl/replview.r3

|---------------- guardar el proyecto (core devuelve ok)
::savefail | --
	pro 1? ( drop "not saved: the project file is too big, it was not loaded whole" 4 tl+ ; ) drop
	'ppath "could not save %s  (paths are relative to where r3 runs; mkdir failed?)" sprint 4 tl+ ;

::psave | --
	proj-save 0? ( drop savefail ; ) drop ;

::arg1 | arg -- c ; the first word of the arguments goes to 'tk, c = its first char
	trim tok drop 'tk c@ $ff and ;

|---------------- zones: /list /redef /del /format and the replacement of a zone
#bdl 0		| lines of the project text in the backup

::defs-backup | -- adr ; a copy of the text of the project (the caller does mark before and empty after)
	defl 'bdl ! here defs ,s 0 ,c ;

::defs-restore | adr -- ; the text of the project is the copy again
	dup count 1+ defs -rot cmove
	count nip defs + 'defs> !
	bdl 'defl ! 1 'mdirty ! ;

:zline | l -- i ; last zone that starts at or before the line l of the project text (-1 none)
	zn ( 1? 1- dup z.line pick2 <=? ( drop nip ; ) drop ) 2drop -1 ;

::zerr | -- ; why the model does not accept the project
	m.errmsg "the project would not compile: %s" sprint tse
	m.errline ghead - 1- zline -? ( drop ; )
	dup z.name swap 1+ "in zone %d  %s" sprint 4 tl+ lnb ;

|--- a change that the model has to accept:  mark defs-backup ... tx? ... tx-done
::tx[ | -- adr ; copy of the file (.bak) and of the text
	proj-bak mark defs-backup ;
::tx-undo | adr -- ; the text is the copy again
	defs-restore empty ;
::tx? | adr -- adr 1 | 0 ; 0 = the project would not compile: the error is shown and the text restored
	m.ready m.ok 1? ( drop 1 ; ) drop zerr tx-undo 0 ;
::]tx | adr -- ; the change stays and is saved
	drop empty psave ;

:zok | i -- i/-1
	-? ( drop -1 ; ) zn >=? ( drop -1 ; ) ;

:zlast | -- i ; the last code or data zone
	zn ( 1? 1- dup z.kind 3 <? ( drop ; ) drop ) drop -1 ;

::zarg | -- i ; the zone of the argument in 'tk: a number of /list, a name, nothing = the last one (-1 = none)
	'tk c@ $ff and 0? ( drop zlast ; ) drop
	'tk isNro 1? ( drop 'tk str>nro nip 1- zok ; ) drop
	'tk z.find ;

|--- warnings of r3token
#wname 0

::w.report | bits "name" --
	'wname !
	1 ( 4 <?
		over 4 pick2 << and 1? ( over r3warnmsg wname "warning      %s: %s" sprint dup 6 bx.note 6 tl+ ) drop
		1+ ) 2drop ;

::w.word | i -- ; the warnings of the project word i
	dup m.warns swap m.name w.report ;
