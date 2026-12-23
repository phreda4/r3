| r3tkp - properties of the tokens of plain.r3 ( the type of a token is its low byte )
| PHREDA 2026
| The numbers of the tokens are written only here: the order of the words in r3base.
|---------------------------------------------------------------

|--- tokens that are alone
::t.lits 0 ;		| number as written
::t.lit 1 ;			| number folded
::t.call 2 ;		| call of a word
::t.adr 3 ;			| 'word
::t.vadr 5 ;		| 'var
::t.str 6 ;			| string , the last of the literals
::t.; 7 ;
::t.( 8 ;
::t.) 9 ;
::t.[ 10 ;
::t.] 11 ;
::t.ex 12 ;
::t.0? 13 ;			| the first condition , the order of the conditions is the one of r3ir
::t.dup 26 ;
::t.drop 27 ;
::t.over 28 ;
::t.pick4 31 ;
::t.nip 33 ;
::t.r@ 44 ;
::t.+ 49 ;
::t.- 50 ;
::t.* 51 ;			| in data : a buffer
::t.<< 53 ;
::t.@ 66 ;			| 66..69 the sizes , the same for ! and +!
::t.! 74 ;
::t.+! 82 ;
::t.a> 87 ;
::t.b> 102 ;
::t.loadlib 128 ;
::t.sys0 130 ;		| SYS0..SYS10 follow

|--- properties
::tp.cond $01 ;		| condition : 0? .. in?
::tp.sel $02 ;		| condition that can be a cmov : 0? .. nand?
::tp.two $04 ;		| condition with a comparand : <? .. nand?
::tp.push $08 ;		| only pushes a value : number var address string r@ a> b>
::tp.scaled $10 ;	| keeps the scaled cells : pushes , shuffles , + and <<
::tp.offset $20 ;	| keeps the cells base+k : - and the memory words ( with tp.scaled )

#tkp * 256

:tk1+ | p tok --
	'tkp + dup c@ rot or swap c! ;

:tk+ | p lo hi -- ; the property for the tokens lo..hi
	1+ swap ( over <? pick2 over tk1+ 1+ ) 3drop ;

::tk.init
	tp.cond t.0? 25 tk+
	tp.sel t.0? 24 tk+
	tp.two 17 24 tk+
	tp.push t.lits t.lit tk+
	tp.push t.adr t.str tk+
	tp.push t.r@ t.r@ tk+
	tp.push t.a> t.a> tk+
	tp.push t.b> t.b> tk+
	tp.scaled t.lits t.lit tk+
	tp.scaled t.adr t.str tk+
	tp.scaled t.dup 41 tk+		| dup .. 2swap
	tp.scaled t.+ t.+ tk+
	tp.scaled t.<< t.<< tk+
	tp.offset t.- t.- tk+
	tp.offset t.@ t.@ 3 + tk+
	tp.offset t.! t.! 3 + tk+
	tp.offset t.+! t.+! 3 + tk+ ;

::tk? | tok p -- f ; the token has one of the properties
	swap $ff and 'tkp + c@ and ;
