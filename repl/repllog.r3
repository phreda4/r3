| repllog - transcript: the lines shown on screen (text + style), no drawing
^r3/util/tui.r3
^repl/replcore.r3

|---------------- transcript
##tp 0

##tp> 0

##tl * $2000

##ntl 0

##scroll 0

#tlk 0 #tlb 0 #tld 0

:tlmove | i -- i
	dup tlk + 3 << 'tl + @ tld -
	over 3 << 'tl + ! ;

:tlhalf | -- ; drops the older half of the lines
	ntl 1+ 2/ 'tlk !
	tlk ntl >=? ( drop 0 'ntl ! tp 'tp> ! ; ) drop
	tlk 3 << 'tl + @ 8 >> 'tlb !
	tp tlb tp> tlb - cmove
	tlb tp - dup 8 << 'tld ! neg 'tp> +!
	ntl tlk - 'ntl !
	0 ( ntl <? tlmove 1+ ) drop ;

:tlfull? | -- 0/1
	ntl 1000 >=? ( drop 1 ; ) drop
	tp> tp - $1f000 >? ( drop 1 ; ) drop 0 ;

::tl+p | "txt" style -- 'guardado
	( tlfull? 1? drop tlhalf ) drop
	tp> 8 << or
	ntl 3 << 'tl + !
	tp> swap over strcpyl 'tp> !
	1 'ntl +! ;

::tl+ | "txt" style --
	tl+p drop ;

::lnb | --
	"" 0 tl+ ;			| linea en blanco

::lne | "txt" --
	4 tl+ lnb ;		| error + blanco

::lnn | "txt" --
	6 tl+ lnb ;		| nota + blanco
