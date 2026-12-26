| rcode vm
| PHREDA 2024
|-----------------
^r3/lib/mem.r3
^r3/lib/parse.r3
^r3/lib/console.r3

##terror | tipo error	

##syswordd	| data stack
##sysworde	| vectors
##syswords	| strings

| dicctionary
| code>(32) str(16) var/word(8) 
##dicc * 4096 | 512 entradas
##dicc>

#state	| imm/compiling
#tlevel	| tokenizer level

|--------- VM
##IP 			
##TOS ##NOS ##RTOS 
#REGA #REGB
##code ##data ##src

:iDUP		8 'NOS +! TOS NOS ! ;
:iOVER		iDUP NOS 8 - @ 'TOS ! ;
:iPICK2		iDUP NOS 16 - @ 'TOS ! ;
:iPICK3		iDUP NOS 24 - @ 'TOS ! ;
:iPICK4		iDUP NOS 32 - @ 'TOS ! ;
:i2DUP		iOVER iOVER ;
:i2OVER		iPICK3 iPICK3 ;
:iDROP		NOS @ 'TOS !	|iii
:iNIP		-8 'NOS +! ;
:i2NIP      -16 'NOS +! ;
:i2DROP		NOS 8 - @ 'TOS ! -16 'NOS +! ;
:i3DROP		NOS 16 - @ 'TOS ! -24 'NOS +! ;
:i4DROP		NOS 24 - @ 'TOS ! -32 'NOS +! ;
:i6DROP		NOS 40 - @ 'TOS ! -48 'NOS +! ;
:iSWAP		NOS @ TOS NOS ! 'TOS ! ;
:iROT		TOS NOS 8 - @ 'TOS ! NOS @ NOS 8 - !+ ! ;
:i-ROT		NOS 8 - dup @ TOS rot ! NOS @ 'TOS ! NOS ! ;
:i2SWAP		TOS NOS @ NOS 8 - dup 8 - @ NOS ! @ 'TOS ! NOS 16 - !+ ! ;

:pushinro	iDUP 'TOS ! ;
:atoken		dup 8 - @ ;

:jmpr		atoken 32 >> + ;

:i;		drop RTOS @ 8 'RTOS +! ;
:i(		;
:i)		jmpr ;
:i[		iDUP dup code - 32 << 'TOS ! jmpr ;
:i]		;
:iEX	-8 'RTOS +! RTOS ! TOS 32 >> code + iDROP ;

:NOSTOS	NOS @ 32 >> TOS 32 >> ;
:2NOTOS	NOS 8 - @ 32 >> NOS @ 32 >> TOS 32 >> ;
:TOS!	32 << TOS $ffffffff AND or 'TOS ! ;

|--- COND
:i0?	TOS 32 >> 1? ( drop jmpr ; ) drop ;
:i1?	TOS 32 >> 0? ( drop jmpr ; ) drop ;
:i+?	TOS 32 >> -? ( drop jmpr ; ) drop ;
:i-?	TOS 32 >> +? ( drop jmpr ; ) drop ;
:i=?	NOSTOS <>? ( drop jmpr iDROP ; ) drop iDROP ;
:i<?	NOSTOS >=? ( drop jmpr iDROP ; ) drop iDROP ;
:i>?	NOSTOS <=? ( drop jmpr iDROP ; ) drop iDROP ;
:i<=?	NOSTOS >? ( drop jmpr iDROP ; ) drop iDROP ;
:i>=?	NOSTOS <? ( drop jmpr iDROP ; ) drop iDROP ;
:i<>?	NOSTOS =? ( drop jmpr iDROP ; ) drop iDROP ;
:iAND?	NOSTOS nand? ( drop jmpr iDROP ; ) drop iDROP ;
:iNAND?	NOSTOS and? ( drop jmpr iDROP ; ) drop iDROP ;
:iIN?	2NOTOS in? ( drop i2DROP ; ) drop jmpr i2DROP ;

:iAND	NOSTOS and iNIP TOS! ;
:iOR	NOSTOS or iNIP TOS! ;
:iXOR	NOSTOS xor iNIP TOS! ;
:iNAND	NOSTOS nand iNIP TOS! ;
:iNOT	TOS 32 >> not TOS! ;
:i+		NOSTOS + iNIP TOS! ;
:i-		NOSTOS - iNIP TOS! ;
:i*		NOSTOS * iNIP TOS! ;
:i/		NOSTOS 1? ( / iNIP TOS! ; ) 2drop 9 'terror ! ; | div0 error
:i*/	2NOTOS 1? ( */ i2NIP TOS! ; ) 3drop 9 'terror ! ; | div0 error
:i*>>	2NOTOS *>> i2NIP TOS! ;  | need LSB (TOS is 32bits)
:i<</	2NOTOS 1? ( <</ i2NIP TOS! ; ) 3drop 9 'terror ! ; | need LSB (TOS is 32bits)
:i/MOD	NOSTOS 1? ( /mod 32 << 'TOS ! 32 << NOS ! ; ) 2drop 9 'terror ! ;
:iMOD	NOSTOS 1? ( mod iNIP TOS! ; ) 2drop 9 'terror ! ;
:iMIN	NOSTOS min iNIP TOS! ;
:iMAX	NOSTOS max iNIP TOS! ;
:iABS	TOS 32 >> abs TOS! ;
:iNEG	TOS 32 >> neg TOS! ;
:iCLZ	TOS 32 >> clz TOS! ;
:iSQRT	TOS 32 >> sqrt TOS! ;
:i<<	NOSTOS << iNIP TOS! ;     | need LSB (TOS is 32bits)
:i>>	NOSTOS >> iNIP TOS! ;     | need LSB (TOS is 32bits)
:i>>>	NOSTOS >>> iNIP TOS! ;    | need LSB (TOS is 32bits)

|--- R
:i>R	-8 'RTOS +! TOS RTOS ! iDROP ;
:iR>	iDUP RTOS @ 'TOS ! 8 'RTOS +! ;
:iR@	iDUP RTOS @ 'TOS ! ;

|--- REGA
:i>A	TOS 32 >> 'REGA ! iDROP ;
:iA>	'REGA @ 32 << PUSHiNRO ;
:iA+	TOS 32 >> 'REGA +! iDROP ;
:iA@	REGA data + @ PUSHiNRO ;
:iA!	TOS REGA data + ! iDROP ;
:iA@+	REGA dup 8 + 'REGA ! data + @ PUSHiNRO ;
:iA!+	TOS REGA dup 8 + 'REGA ! data + ! iDROP ;

|--- REGB
:i>B	TOS 32 >> 'REGB ! iDROP ;
:iB>	'REGB @ 32 << PUSHiNRO ;
:iB+	TOS 32 >> 'REGB +! iDROP ;
:iB@	REGB data + @ PUSHiNRO ;
:iB!	TOS REGB data + ! iDROP ;
:iB@+	REGB dup 8 + 'REGB ! data + @ PUSHiNRO ;
:iB!+	TOS REGB dup 8 + 'REGB ! data + ! iDROP ;


:i@		TOS 32 >> data + @ 'TOS ! ;
:iC@	TOS 32 >> data + c@ 32 << 'TOS ! ;
:i@+	TOS 32 >> data + @+ 'TOS ! data - 32 << 8 'NOS +! NOS ! ;
:iC@+	TOS 32 >> data + c@+ 32 << 'TOS ! data - 32 << 8 'NOS +! NOS ! ;
:i!		NOS @ TOS 32 >> data + ! NOS dup 8 - @ 'TOS ! 16 - 'NOS ! ;
:iC!	NOS @ 32 >> TOS 32 >> data + c! NOS dup 8 - @ 'TOS ! 16 - 'NOS ! ;
:i!+	NOS @ TOS 32 >> data + !+ data - 32 << 'TOS ! -8 'NOS +! ;
:iC!+	NOS @ 32 >> TOS 32 >> data + c!+ data - 32 << 'TOS ! -8 'NOS +! ;
:i+!	NOS @ $ffffffff00000000 and TOS 32 >> data + +! NOS dup 8 - @ 'TOS ! 16 - 'NOS ! ;
:iC+!	NOS @ 32 >> TOS 32 >> data + c+! NOS dup 8 - @ 'TOS ! 16 - 'NOS ! ;

:iMOVE		NOS 8 - @ NOS @ TOS move i3DROP ;
:iMOVE>		NOS 8 - @ NOS @ TOS move> i3DROP ;
:iFILL		NOS 8 - @ NOS @ TOS fill i3DROP ;
:iCMOVE		NOS 8 - @ NOS @ TOS cmove i3DROP ;
:iCMOVE>	NOS 8 - @ NOS @ TOS cmove> i3DROP ;
:iCFILL		NOS 8 - @ NOS @ TOS cfill i3DROP ;
:iDMOVE		NOS 8 - @ NOS @ TOS dmove i3DROP ;
:iDMOVE>	NOS 8 - @ NOS @ TOS dmove> i3DROP ;
:iDFILL		NOS 8 - @ NOS @ TOS dfill i3DROP ;

:iMEM	mem pushinro ;

:iLITd :iLITh :iLITb :iLITf	:iLITs
	iDUP atoken 'TOS ! ;	

:iWORD	atoken 32 >> code + swap -8 'RTOS +! RTOS ! ;		| 32 bits
:iAWORD	8 'NOS +! TOS NOS ! atoken 'TOS ! ;	| 32 bits (iLIT)
:iVAR	8 'NOS +! TOS NOS ! atoken 32 >> data + @ 'TOS ! ;	| 32 bits
:iAVAR	8 'NOS +! TOS NOS ! atoken 'TOS ! ;	| 32 bits (iLIT)


:iCA@	REGA data + c@ 32 << PUSHiNRO ;
:iCA!	TOS 32 >> REGA data + c! iDROP ;
:iCA@+	REGA dup 1+ 'REGA ! data + c@ 32 << PUSHiNRO ;
:iCA!+	TOS 32 >> REGA dup 1+ 'REGA ! data + c! iDROP ;
:iCB@	REGB data + c@ 32 << PUSHiNRO ;
:iCB!	TOS 32 >> REGB data + c! iDROP ;
:iCB@+	REGB dup 1+ 'REGB ! data + c@ 32 << PUSHiNRO ;
:iCB!+	TOS 32 >> REGB dup 1+ 'REGB ! data + c! iDROP ;
:iAB[	-16 'RTOS +! REGA RTOS 8 + ! REGB RTOS ! ;
:i]BA	RTOS @ 'REGB ! RTOS 8 + @ 'REGA ! 16 'RTOS +! ;

#tokenx
iLITd iLITb iLITh iLITf iLITs 
iWORD iAWORD iVAR iAVAR |0-8

| isys
i; i( i) i[ i] iEX i0? i1? i+? i-? 				|9-18
i<? i>? i=? i>=? i<=? i<>? iAND? iNAND? iIN? 	|19-27
iDUP iDROP iOVER iPICK2 iPICK3 iPICK4 iSWAP iNIP 	|28-35
iROT i2DUP i2DROP i3DROP i4DROP i2OVER i2SWAP 	|36-42
i@ iC@ i@+ iC@+ i! iC! i!+ iC!+ i+! iC+! 		|43-52
i>A iA> iA@ iA! iA+ iA@+ iA!+ 					|53-59
i>B iB> iB@ iB! iB+ iB@+ iB!+ 					|60-66
iNOT iNEG iABS iSQRT iCLZ						|67-71
iAND iOR iXOR i+ i- i* i/ iMOD					|72-79
i<< i>> i>>> i/MOD i*/ i*>> i<</				|80-86
iMOVE iMOVE> iFILL iCMOVE iCMOVE> iCFILL			|87-92
i>R iR> iR@ i-ROT iNAND iDMOVE iDMOVE> iDFILL	|93-100
iCA@ iCA! iCA@+ iCA!+ iCB@ iCB! iCB@+ iCB!+ iAB[ i]BA	|101-110
iMIN iMAX										|111-112

#toknames 
";" "(" ")" "[" "]" "ex" "0?" "1?" "+?" "-?"				|9-18
"<?" ">?" "=?" ">=?" "<=?" "<>?" "and?" "nand?" "in?"		|19-27
"dup" "drop" "over" "pick2" "pick3" "pick4" "swap" "nip"	|28-35
"rot" "2dup" "2drop" "3drop" "4drop" "2over" "2swap"		|36-42
"@" "c@" "@+" "c@+" "!" "c!" "!+" "c!+" "+!" "c+!"			|43-52
">a" "a>" "a@" "a!" "a+" "a@+" "a!+"						|53-59
">b" "b>" "b@" "b!" "b+" "b@+" "b!+"						|60-66
"not" "neg" "abs" "sqrt" "clz"								|67-71
"and" "or" "xor" "+" "-" "*" "/" "mod"						|72-79
"<<" ">>" ">>>" "/mod" "*/" "*>>" "<</"						|80-86
"move" "move>" "fill" "cmove" "cmove>" "cfill"				|87-92
">r" "r>" "r@" "-rot" "nand" "dmove" "dmove>" "dfill"	|93-100
"ca@" "ca!" "ca@+" "ca!+" "cb@" "cb!" "cb@+" "cb!+" "ab[" "]ba"	|101-110
"min" "max"													|111-112
0

#INTWORDS 9

|iLITd iLITb iLITh iLITf iLITs iWORD iAWORD iVAR iAVAR |0-8
#tokmov (
$10 $10 $10 $10 $10 -1 $10 $10 $10
0 0 0 $10 0 $f1 $1 $1 $1 $1
$f2 $f2 $f2 $f2 $f2 $f2 $f2 $f2 $e3
$11 $f1 $12 $13 $14 $15 $02 $f2
$03 $24 $e2 $d3 $c4 $24 $04
$01 $01 $11 $11 $e2 $e2 $f2 $f2 $e2 $e2
$f1 $20 $10 $f1 $f1 $10 $f0
$f1 $20 $10 $f1 $f1 $10 $f0
$01 $01 $01 $01 $01
$f2 $f2 $f2 $f2 $f2 $f2 $f2 $f2
$f2 $f2 $f2 $02 $e3 $e3 $e3
$d3 $d3 $d3 $d3 $d3 $d3
$f1 $10 $10 $03 $f2 $d3 $d3 $d3
$10 $f1 $10 $f1 $10 $f1 $10 $f1 $00 $00
$f2 $f2
0 )

#tokname * 1024
	
|--------- token 2 string	
#auxstr * 16

:strcpyn | src cnt dest -- 
	>a ( 1? 1- swap c@+ 
		34 =? ( 0 nip )
		0? ( ca! 2drop ; ) ca!+ swap ) ca! drop ;
	
:ilitd 32 >> "%d" sprint ;
:ilitb 32 >> "%%%b" sprint ;
:ilith 32 >> "$%h" sprint ;
:ilitf 32 >> "%f" sprint ;

:ilits 32 >> data + 7 'auxstr strcpyn 'auxstr ; | limit in str

:iword |16 >> $ffff and src + "%w" sprint ;
:iaword |16 >> $ffff and src + "%w" sprint ;
:ivar |16 >> $ffff and src + "%w" sprint ;
:iavar 16 >> $ffff and src + "%w" sprint ;
	
#tokbig ilitd ilitb ilith ilitf ilits iword iaword ivar iavar  

::vmtokstr | tok -- ""
	$80 and? ( $7f and 3 << syswords + @ ; ) 
	dup $7f and 
	INTWORDS >=? ( nip INTWORDS - 3 << 'tokname + @ ; )
	3 << 'tokbig + @ ex ;

|---------- full
:ilitsf 32 >> data + ; 

#tokbigf ilitd ilitb ilith ilitf ilitsf iword iaword ivar iavar

::vmtokstrf | tok -- ""
	$80 and? ( $7f and 3 << syswords + @ ; ) 
	dup $7f and 
	INTWORDS >=? ( nip INTWORDS - 3 << 'tokname + @ ; )
	3 << 'tokbigf + @ ex ;
	
	
::vmcell | tok -- ""
	dup $f and 3 << 'tokbig + @ ex ;

#tokcol ( $f $f $f $f $e $d $5 $c $2 )

::vmcellcol	| tok -- tok col
	dup $f and 'tokcol + c@ ;

|------ RUN
::stack 
	data 512 - ;
	
::vmdeep | -- stack
	NOS stack - 3 >> ;
	
::vmtokmov | tok -- usr
	$80 and? ( $7f and syswordd + c@ ; ) 
	dup $7f and 
	5 =? ( drop 8 >> $ff and ; ) | WORD
	nip 'tokmov + c@ ;

::vmchecktok
	tokmov $f and
	vmdeep >? ( 6 'terror ! )
	drop
	;

::vmstep | ip -- ip'
	@+
	$80 and? ( $7f and 3 << sysworde + @ ex ; ) 
	$7f and 3 << 'tokenx + @ ex ;

::vmstepck | ip -- ip'
	@+
	dup vmtokmov $f and 
	vmdeep >? ( 6 'terror ! 2drop ; ) 
	drop
	NOS 24 + RTOS >=? ( 15 'terror ! 2drop ; )	| stack overflow (datos y retorno comparten data-512..data-8)
	drop
	$80 and? ( $7f and 3 << sysworde + @ ex ; ) 
	$7f and 3 << 'tokenx + @ ex ;

::vmstepip
	ip vmstepck 'ip ! ;
	
::vmrun | to ip -- ip'
	( over <>? vmstep ) ;

::vm2src | code --src
	@ 16 >> $ffff and src + ;
	
|------- IO
::vmpop | -- t
	TOS 
	NOS dup @ 'TOS ! 8 - 'NOS ! ;

::vmpush | v --
	8 'NOS +! TOS NOS ! 'TOS ! ;

::vmcpuio | 'words 'exwords 'skwords -- 
	'syswordd ! | data stack
	'sysworde ! | vectors
	'syswords ! | strings
	;

|--------- TOKENIZER / COMPILER
#code> 
#data>
#vlast

#blk * 64
#blk> 'blk

:pushbl code - blk> w!+ 'blk> ! ;	| store diff with code
:popbl -2 'blk> +! blk> w@ code + ;

:,i		code> !+ 'code> ! ;
:,m		data> !+ 'data> ! ;
	
:endef
	tlevel 1? ( 2 'terror ! ) drop
	
|	dicc> @ 32 >> code> code - =? ( 
|		over src - 16 <<  | #v1 #v2
|		,m
|		) drop
	
	'blk 'blk> !
	0 'tlevel !
	;

:dicc+ | v --	; agrega entrada al diccionario (error 16 si esta lleno)
	dicc> 'dicc 4096 + >=? ( 16 'terror ! 2drop ; ) drop
	dicc> !+ 'dicc> ! ;

:.def | adr -- adr' | : ::
	1+ dup c@ $3a =? ( swap 1+ swap ) drop
	endef
	code> code - 32 << 
	over src - 16 << or  
	dicc+
	>>sp 
	1 'state ! ;

:varend | --		; variable sin valores: reserva una celda en 0
	vlast data> <>? ( drop ; ) drop
	0 ,m ;

:.var | adr -- adr' | # ##
	varend
	1+ dup c@ $23 =? ( swap 1+ swap ) drop
	endef
	data> data - 32 << 
	over src - 16 << or  
	$1 or dicc+
	data> 'vlast !
	>>sp 
|	swap trim "* " =pre 1? ( rot $2 or -rot ) drop	
	2 'state ! ;

:.lit | adr type -- adr 	| falta hex/bin/fix
	1- >r 
	dup str>anro 32 << 
	rot src - 16 << or r> or
	state 2 =? ( drop ,m ; ) drop ,i ;		

:.com | adr -- adr'
	>>cr ; | don't save comment

|-- str
:,ds | adr -- adr'	
	1+ | "
	data> ( swap c@+ 1?
		34 =? ( drop c@+ 34 <>? ( drop 0 rot c!+ 'data> ! ; ) )
		rot c!+ ) 
	rot c!+ 'data> ! 
	13 'terror ! ; | src --

:.str | adr -- adr'
	state 2 =? ( drop ,ds ; ) drop
	dup src - 16 <<
	data> data - 32 << or
	4 or ,i
	,ds ;

:?dicc | adr dicc -- nro+1/0
	swap over | dicc adr dicc
	( @+ 1?
		pick2 =w 1? ( drop rot - 3 >> nip ; )
		drop ) 
	4drop 0 ;

:?core	'tokname ?dicc ;
:?sys	syswords ?dicc ;

:?word | adr -- adr/0
	dicc>
	( 8 - 'dicc >=?
		dup @ 	| adr dic entry
		16 >> $ffff and src + pick2 
		=w 1? ( drop nip ; )
		drop ) 2drop 0 ;
	
|---------------------------------
| static analisys
#sana * 64
#sana> 'sana

#lev
#usoD
#delD

:pushvar 
	delD 8 << usoD $ff and or
	sana> w!+ 'sana> ! ;	| store diff with code
	
:popvar 
	-2 'sana> +! sana> w@ 
	dup $ff and 'usoD ! 8 >> 'delD ! ;
	
:dropvar
	sana> 'sana =? ( drop ; ) drop | error!!
	-2 'sana> +! ;

|****** falta calcular multiple ; 
|";" "(" ")" "[" "]" "ex" "0?" "1?" "+?" "-?"				|9-18
|"<?" ">?" "=?" ">=?" "<=?" "<>?" "and?" "nand?" "in?"		|19-27
:checkword | --
	0 'lev ! 0 'usod ! 0 'deld !
	'sana 'sana> ! 
	dicc> 8 - @ 32 >> code +
	( code> <? @+
		dup vmtokmov dup	| calc mov stack
		$f and deld swap - neg 0 max usod max 'usod !
		56 << 60 >> 'deld +!
		$1ff and 			| check level
		10 =? ( 1 'lev +! pushvar )
		11 =? ( -1 'lev +! popvar ) | check IF prev=next
		$10f $11b in? ( dropvar pushvar ) | while dropvar pushvar
		drop
		) drop 
|	lev "lev:%d" .println usod "uso D:%d" .println deld "delta D:%d" .println
	;

:core;
	tlevel 1? ( drop ; ) drop
|	dicc> 8 - @ 16 >> $ffff and src + "::%w " .println
	checkword
	
	deld 4 << usod or $ff and 8 << |dup ">>%h<<" .println
	dicc> 8 - +!	| stack delta-use
	
	0 'state !
	;

#iswhile

:core(  | --
	1 'tlevel +!
	code> pushbl ;

:cond?? | adr t -- adr 
	$ffffff00 nand						| remove src
	15 <? ( drop ; ) 27 >? ( drop ; )	| cond without fix
	drop
	code> over - 32 << 
	$100 or | mark while
	over 8 - +!
	1 'iswhile ! ;

:core) | --
	-1 'tlevel +!
	0 'iswhile !
	popbl dup
	( code> <? @+ cond??  ) drop	| search ??
	iswhile 1? ( drop				| patch WHILE
		code> - 32 << code> 8 - +!  | marca while
		; ) drop
	|dup 8 - 	( ) drop				| patch REPEAT
	code> over - 8 + 32 << swap 16 - +!	| path IF
	;

:core[
	1 'tlevel +!
	code> pushbl
	;

:core]
	-1 'tlevel +!
	popbl code> over - 32 <<
	over 8 - @ $ffffffff and or
	swap 8 - ! ;
	
:.core	| nro --
	state
	2 =? ( 2drop 3 'terror ! ; )
	drop
	1-
	dup INTWORDS + 
	pick2 src - 16 << or
	,i
	0? ( drop core; >>sp ; )
	1 =? ( drop core( >>sp ; )
	2 =? ( drop core) >>sp ; )
	3 =? ( drop core[ >>sp ; )
	4 =? ( drop core] >>sp ; )
	drop 
	>>sp ; 

:.sys
	1- $80 or 
	over src - 16 << or 
	,i >>sp ;
	
:.word
	state
	2 =? ( drop @ ,m ; )	| data **
	drop
	@ dup $ffff00ff nand
	pick2 src - 16 << or
	swap $1 and? ( drop 7 or ,i >>sp ; ) drop	| var
	5 or ,i >>sp ; 					| code
	
:.adr
	state
	2 =? ( drop @ ,m ; )	| data **
	drop
	@ dup $ffff00ff nand
	pick2 src - 16 << or
	swap $1 and? ( drop 8 or ,i >>sp ; ) drop	| var
	6 or ,i >>sp ;					| code
	
:wrd2token | str -- str'
	( dup c@ $ff and 
		33 <? 
		0? ( drop 1 'terror ! ; ) drop 1+ )	| trim0

	$7c =? ( drop .com ; )	| $7c |	 Comentario
	$3A =? ( drop .def ; )	| $3a :  Definicion
	$23 =? ( drop .var ; )	| $23 #  Variable
	$22 =? ( drop .str ; )	| $22 "	 Cadena
	$27 =? ( drop 			| $27 ' Direccion
		dup 1 + ?word 1? ( .adr ; ) drop
		3 'terror ! ; )
	drop
	dup isNro 1? ( .lit ; ) drop	| number
	dup ?core 1? ( .core ; ) drop	| core
	dup ?word 1? ( .word ; ) drop	| word
	dup ?sys 1? ( .sys ; ) drop
 	5 'terror ! ;

	
::vmcompile | str -- 'str terror 
	here 						| s h
	0 over !+					| s h c
	dup 'code ! dup 'code> !	| s h c 
	$7fff + 	| 32 kb max code  s h c+
	dup 'data ! 'data> !		| s h 
	swap dup 'src !				| h s
	'dicc 'dicc> !
	-1 'vlast !
	0 'terror !
	( terror 0? drop wrd2token ) | h s e
	varend
			|... empty hole
	code> data data> over - cmove | move:d s c
	data> data - code> + 'data> !
	code> 'data !
	data> 'here !				| h s e
	rot
			|... write header | #data(32) #code(16) #boot(16)
	data> data - 32 <<			| h s e #data
	code> code - 3 >> 16 << or	| h s e #code
	dicc> 8 - @ 32 >> 3 >> or 	| #boot
	swap ! | header
	
	1 >? ( ; ) | ya hay error
	dicc> 
	'dicc =? ( 2drop 12 dup 'terror ! ; ) | no dicc
	8 - @ 16 >> $ffff and src +
	c@ 32 >? ( 2drop 12 dup 'terror ! ; ) | last dicc is : boot
	drop 
	code> 8 - @ $ff and
	9 <>? ( 2drop 14 dup 'terror ! ; ) | unfinish boot
	drop
	;
	
::vmcode2src | tok -- src
	16 >> $ffff and src + ;
	
|--------- CHECK CODE
::vmcheckjmp | cnt 'adr --
	>a
	0 ( over <?
		a@+ dup 
		$7f and 15 27 in? ( swap 32 >> 0? ( 7 'terror ! ) )
		2drop
		1+ ) 2drop ;

::vmlistok | 'list 'str --
	swap >a ( dup c@ 1? drop dup a!+ >>0 ) a! drop ;

|--------- CPU
|#IP #TOS #NOS #RTOS #REGA #REGB
|#code #data #src

::vm@ | 'vm --	; get vm current
    'IP swap 9 move	;
	
::vm! | 'vm --	; store vm
	'IP 9 move ; | d s c

|--- reset cpu
::vmreset
	0 'REGA ! 0 'REGB !
	data 512 - 'NOS ! 0 'TOS !
	data 8 - 0 over ! 'RTOS !  

	code 8 - @ | header
	dup 32 >> 				|dup "data: %d" .println
	
	over 16 >> $ffff and	|dup "code: %d" .println
	rot $ffff and 3 <<		|dup "boot: %d" .println	
	code + 'ip ! 			| boot -> ip
	3 << code +			| cntdata startdata
	data swap rot cmove		| copy var
	;

|--- create cpu
::vmcpu | -- cpu	; nuevo cpu (9 celdas de estado, pila, datos) en here; queda como cpu actual
	here dup 9 ncell+ 512 + 'data !
	vmreset
	dup vm!			| guarda el estado en el bloque del cpu
	data code 8 - @ 32 >> + 'here ! ;
	
::vmstart | ip --	; like vmreset, but the variables are kept
	0 'REGA ! 0 'REGB !
	data 512 - 'NOS ! 0 'TOS !
	data 8 - 0 over ! 'RTOS !
	'ip ! ;

::vmboot
	code 8 - @ | header
	$ffff and 3 <<		|dup "boot: %d" .println	
	code + ;

|--------- ERROR 	
#msgerror 
"Ok"
"Block bad close"
"Core word without address"
"Addr not exist"
"Word not found"

"stack empty"		|6
"conditional alone"	|7
"unbalanced stack"	|8
"div by 0"			|9
"no data address"	|10
"no code address"	|11

"no boot word"		|12
"bad string"		|13
"unfinish boot"		|14
"stack overflow"		|15
"dictionary full"		|16

::vmerror | -- str
	terror 0? ( ; )
	1- 'msgerror 
	( swap 1? 1- swap >>0 ) drop ;

::vmdicc
	"----------" .println
	IP code - 3 >> TOS NOS RTOS "rtos:%h nos:%h tos:%h ip:%h | " .print 
|REGA REGB
	code data "d:%h c:%h | " .print
	vmerror .println 
	'dicc ( dicc> <?
		@+ |"%h" .println 
		dup "%h " .print
		dup 16 >> $ffff and src + "%w " .print		
		8 >> $ff and |up "(%h)" .print
		dup $f and swap 56 << 60 >>  " d:%d u:%d" .print
		.cr
		) drop
	"----CODE----" .println
	code ( code> <?
		ip =? ( ">" .print )
		@+ dup "[%h]" .print 
		vmtokstr .print .sp
		) drop
	.cr
	"----DATA----" .println
	data 
	4 ( 1? 1 - swap
		@+ dup "%h " .print 
		vmtokstr .print .sp
		swap ) 2drop	
	.cr		
	;
	
|--------- INIT
: 'tokname 'toknames vmlistok ;
