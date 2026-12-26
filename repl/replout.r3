| replout - stack format and text of files/outputs to the transcript
^repl/repllog.r3

#zero 0

|---------------- stack display format: 0 decimal, 1 hex, 2 fixed point (16.16)
##fmt 0

##fmtn "dec" "hex" "fix" ( 0 )

#ffm "%d " "$%h " "%f " ( 0 )

##sbf "%d    $%h" "$%h    %d" "%f    %d" ( 0 )

::fmtname | -- "name"
	'fmtn fmt n>>0 ;

:fmtstr | -- "fmt "
	'ffm fmt n>>0 ;

::fmtcycle | --
	fmt 1+ 3 =? ( drop 0 ) 'fmt ! ;

::stack$ | -- 'str ; stack text in the current format (valid until the next write to here)
	mark
	"[ " ,s
	sn 12 - 0 max ( sn <? dup 3 << 'sstk + @ fmtstr ,print 1+ ) drop
	"]" ,s ,eol
	memsize drop empty ;

:tlx | style -- 0/1 ; the line in lo2 to the transcript if it is not blank
	'lo2 c@ 0? ( nip ; ) drop
	'lo2 swap tl+ 1 ;

::showtxt | adr style max -- n ; lines of the text to the transcript (blank lines are skipped), up to max ; n = lines shown
	-rot swap pick2
	( over c@ $ff and 1? drop
		over lcopy
		pick2 tlx -
		swap nextl swap
		0? ( swap drop 'zero swap ) )
	drop -rot 2drop - ;

::cutbanner | text -- text ; the output of the run without the r3 banner
	dup "r3vm - PHREDA" findstr 1? ( 0 over c! ) drop ;

::showfile | "file" style max -- ; the first lines of a file to the transcript (the memory is only used while it is shown)
	rot mark loadtxt cutbanner
	-rot showtxt drop
	lbig 1? ( lbig "%d bytes: the file is bigger than 1 MB, it is not shown" sprint 4 tl+ ) drop
	empty ;
