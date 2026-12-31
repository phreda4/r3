| r3ir - forward symbolic pass -> tape of ops -> backward register allocator ( spills to a frame )
| step 2 of the new r3comp2 ( same interface as r3vstk2: vs.tok vs.norm vs.reset vs.handled? ,sysfn )
| PHREDA 2026
|---------------------------------------------------------------
| PASS 1 ( forward , symbolic ): the stack of the program is a list of cells
|   VAL i  0  result i of an op of the tape
|   ENT j  1  entry cell j of the block ( [rbp+8*(1-j)] ; E0 = rax is spilled to [rbp+8] )
|   CTE n  2  constant
|   LBL    3  address of a word/var (w), a string (s) or a local label (l) + offset
|   VAR    4  the value of the variable ( qword[w] ), read when it is used
|   STG k  5  a scratch cell of the data stack ( staging of the entry cells )
|   SLOT s 7  a cell of the block exit that lives in the slot s of the spill frame
|   DUM    6  dummy top ( SYS with the function in a variable )
| the shuffles, the constants and the labels cost no code: they are renaming of cells.
| each op that needs code is recorded in the TAPE of the block ( descriptor row + inputs
| + ids of the outputs ). The block ends in vs.norm ( labels , calls , jumps , ret ... ).
|
| PASS 2 ( backward allocator ): the tape is scanned from the end; each value gets its register at its
| last use. The registers that an op uses by class ( A C D S I B E F ... ) or destroys ( clobbers ) are
| forbidden for the values that live across it. If a value has no register it is spilled: the tape is
| rewritten ( store after the definition , reload before each use ) in a frame of the data stack above
| rbp ( rbp moves over the frame around the calls: reentrant ). The block exits to the state of the
| label that follows ( window of cells in registers , the rest is the canonical stack in memory ).
| Words without ex , recursion or address taken are FAST: inputs and outputs in registers ( signature ).
|---------------------------------------------------------------
^r3/lib/mem.r3
^r3/lib/str.r3
^r3/d4/r3token.r3
^r3/d4/r3opt1.r3
^r3/d4/r3tkp.r3

|---------------------------------------------------------------
| CELLS
|---------------------------------------------------------------
#lreg * 4096			| register of each value ( -1 = none )

#vk * 256			| kind
#vv * 256			| value
#vn 0				| cells in V
#ve 0				| entry cells used
#hv 0				| 1 = there may be VAR cells
#nid 0				| ids of the values of the block
#nt 0				| ops in the tape
##jt 0				| label of the jump of the condition ( set by the caller )

:lget | i 'arr -- v ; cell i of an array
	swap 3 << + @ ;
:lset | v i 'arr --
	swap 3 << + ! ;

:bit | r -- m
	1 swap << ;

:eq? | a b -- f
	- 0? ( drop 1 ; ) drop 0 ;

:kv@ | i -- k v
	3 << dup 'vk + @ swap 'vv + @ ;

:kv! | k v i --
	3 << >a a> 'vv + ! a> 'vk + ! ;

:vpush | k v --
	vn kv! 1 'vn +! ;

#flg 0				| 1 = the flags are alive ( between the cmp and the jump of a condition ): no xor to clear a register
#ffast 0			| 1 = the word that is compiled is a fast word
#adapt 0			| 1 = the registers of the inputs of the fast word are not decided yet ( the allocator decides )
#fbad 0				| 1 = the signature of the fast word is wrong
#wmin 1				| cells of the entry window ( in registers ) of the block
#rin 0 0 0 0 0 0 0 0		| registers of the entry window ( top first )
#wmask 0			| registers that the word writes ( for its signature )
#spb 1				| first cell above rbp of the frame of the spills of the block
#nspill 0			| slots of the frame
#crowp 0			| used bytes of the rows of the calls to the words
#crow * 8192
#eid 0 0 0 0 0 0 0 0		| id of each entry value
#argr 0 3 4 5 6 7 0 0		| registers of the arguments and results of the fast words
#pin * 4096			| register+1 where an entry value arrives ( 0 = none )

:wm+ | r -- ; the word writes the register r
	bit wmask or 'wmask ! ;

:pinval | j -- v ; register+1 where the entry j arrives ( the fast words : the one of the arguments )
	adapt 1? ( drop 'argr lget 1+ ; ) drop
	'rin lget 1+ ;

:nextent | -- k v
	ve wmin <? ( drop
		ve pinval nid 'pin lset
		nid ve 'eid lset
		0 nid 1 've +! 1 'nid +! ; ) drop
	ffast 1? ( 1 'fbad ! ) drop			| a fast word that reads more than its inputs: wrong signature
	ve 1 've +! 1 swap ;

:shup | --
	vn ( 1? dup 1- kv@ pick2 kv! 1- ) drop ;

:insb | k v --
	shup 0 kv! 1 'vn +! ;

:need | n --
	( vn >=? nextent insb ) drop ;

:vpop | -- k v
	0 need vn 1- dup kv@ rot 'vn ! ;

:vix | d -- i ; depth ( 0 = top ) -> index of V
	vn 1- swap - ;

:vtop | d -- k v
	dup need vix kv@ ;

|---------------------------------------------------------------
| X64 : names and operands
|---------------------------------------------------------------
#rq "rax" "rcx" "rdx" "rbx" "rsi" "rdi" "r8" "r9" "r10" "r11" "r12" "r13"
#rd "eax" "ecx" "edx" "ebx" "esi" "edi" "r8d" "r9d" "r10d" "r11d" "r12d" "r13d"
#rw "ax" "cx" "dx" "bx" "si" "di" "r8w" "r9w" "r10w" "r11w" "r12w" "r13w"
#rb "al" "cl" "dl" "bl" "sil" "dil" "r8b" "r9b" "r10b" "r11b" "r12b" "r13b"
#lpre "w" "s_" "l_"

:nth | n 'list -- str
	swap ( 1? 1- swap >>0 swap ) drop ;

:,reg | r --
	'rq nth ,s ;

:,regw | r w --
	8 =? ( drop ,reg ; )
	4 =? ( drop 'rd nth ,s ; )
	2 =? ( drop 'rw nth ,s ; )
	drop 'rb nth ,s ;

:,off | n --
	0? ( drop ; )
	+? ( $2b ,c ) ,d ;

:,ent | j -- ; entry cell j >= min : [rbp+8*(min-j)]
	"qword[rbp" ,s wmin swap - 3 << ,off "]" ,s ;

:,stg | k -- ; scratch cell k of the data stack, above the frame of the spills ( only in the tail of a block )
	"qword[rbp+" ,s spb nspill + 1+ + 3 << ,d "]" ,s ;

::,num | n -- ; decimal if it is an int32, else hex
	dup 32 << 32 >> <>? ( "0x" ,s ,h ; ) ,d ;

:,lbl | v --		| value = offset<<34 | class<<32 | index
	dup 32 >>> $3 and 'lpre nth ,s
	dup $ffffffff and ,h
	34 >> ,off ;

:lbl+ | v n -- v'		| label + constant, the offset goes in the cell
	34 << + ;

:,slot | s -- ; slot s of the frame of the spills: [rbp+8*(spb+s)]
	"qword[rbp+" ,s spb + 3 << ,d "]" ,s ;

:,opn | k v --
	swap 0? ( drop ,reg ; )
	1 =? ( drop ,ent ; )
	2 =? ( drop ,num ; )
	4 =? ( drop "qword[" ,s ,lbl "]" ,s ; )
	5 =? ( drop ,stg ; )
	7 =? ( drop ,slot ; )
	drop ,lbl ;

:,srcn | k v -- ; a cell of V ( VAL = its register )
	swap 0? ( drop 'lreg lget ,reg ; )
	swap ,opn ;

:imm32? | v -- f
	dup 32 << 32 >> eq? ;

:immw | v w -- v'
	8 =? ( drop ; ) 4 =? ( drop $ffffffff and ; ) 2 =? ( drop $ffff and ; ) drop $ff and ;

|---------------------------------------------------------------
| SIZE of the block
:nreset | --
	0 ( nid <? 0 over 'pin lset 1+ ) drop
	0 'vn ! 0 've ! 0 'hv ! 0 'nid ! 0 'nt ! 0 'crowp ! ;

#ik * 64	| input cells ( 0 = top )
#iv * 64
#ni 0
#tcl * 16	| class of each input ( deepest first )
#tlo * 128
#thi * 128
#rp #pc #rclob #rout #rtpl #rcomm
#tp #no #po
#orr * 64

:ik@ 'ik lget ;
:iv@ 'iv lget ;
:ikv@ | i -- k v
	dup ik@ swap iv@ ;
:iset | k v i --
	3 << >a a> 'iv + ! a> 'ik + ! ;

:ixchg | i j -- ; exchange the inputs i j
	over ikv@ >r >r
	dup ikv@ pick3 iset
	nip r> r> rot iset ;

:ci | i -- j ; input ( 0 = top ) -> its class in the row ( deepest first )
	ni 1- swap - ;
:cls | i -- c
	ci 'tcl + c@ ;
:clo | i -- v
	ci 'tlo lget ;
:chi | i -- v
	ci 'thi lget ;

|--- parse a row
:pbrace | -- ; pc is at {
	1 'pc +! pc str>nro swap 'pc !
	dup ni 'tlo lset ni 'thi lset
	pc c@ $2c <>? ( drop 1 'pc +! ; ) drop
	1 'pc +!
	pc c@ $7d =? ( drop 99999999 ni 'thi lset 1 'pc +! ; ) drop
	pc str>nro swap 'pc ! ni 'thi lset
	1 'pc +! ;

:pcl1 | -- ; one class
	pc c@ ni 'tcl + c!
	-99999999 ni 'tlo lset
	99999999 ni 'thi lset
	1 'pc +!
	pc c@ $7b =? ( pbrace ) drop
	1 'ni +! ;

:skipbar | --
	( pc c@ 1? $7c =? ( drop 1 'pc +! ; ) drop 1 'pc +! ) drop ;

:parse.row | --
	rp 'pc ! 0 'rcomm ! 0 'ni !
	pc c@ $7e =? ( 1 'rcomm ! 1 'pc +! ) drop
	( pc c@ 1? $7c <>? drop pcl1 ) drop
	1 'pc +! pc 'rclob ! skipbar
	pc 'rout ! skipbar
	pc 'rtpl ! ;

:row! | "row" -- ; parse the row
	'rp ! parse.row ;

:nextrow | --
	rtpl ( c@+ 1? $5e =? ( drop 'rp ! ; ) drop ) drop 1- 'rp ! ;

|--- the row fits ?
:guard? | i -- f ; a constant in the range of the class K
	dup ik@ 2 <>? ( 2drop 0 ; ) drop
	dup iv@ swap dup clo swap chi in? ( drop 1 ; ) drop 0 ;

:rowok? | -- f
	0 ( ni <?
		dup cls $4b =? ( over guard? 0? ( 3drop 0 ; ) drop ) drop
		1+ ) drop 1 ;


|--- template
:pdig | -- i ; the digit of the placeholder
	tp c@ $30 - 1 'tp +! ;

:pw | c -- w ; suffix of width B W D ( 0 = none )
	$42 =? ( drop 1 ; ) $57 =? ( drop 2 ; ) $44 =? ( drop 4 ; ) drop 0 ;

:,narrow | i w --
	over ik@ 0? ( drop swap iv@ swap ,regw ; ) drop
	swap iv@ swap immw ,d ;

:ph# | --
	pdig tp c@ pw 0? ( drop ikv@ ,opn ; )
	1 'tp +! ,narrow ;

:skipn | --
	tp str>nro drop 'tp ! ;
:skipsfx | --
	tp c@ $26 =? ( drop 1 'tp +! skipn ; )
	$2b =? ( drop skipn ; ) $2d =? ( drop skipn ; ) drop ;

:ph$ | --
	pdig dup ik@ 0? ( 2drop "cl" ,s skipsfx ; ) drop
	iv@
	tp c@ $2d =? ( $2b nip )
	$2b =? ( drop tp str>nro swap 'tp ! + ,d ; )
	$26 =? ( drop 1 'tp +! tp str>nro swap 'tp ! and ,d ; )
	drop ,d ;

:ph@ | --
	pdig 'orr lget ,reg ;

:tpl1 | -- f
	tp c@ 0? ( ; ) $5e =? ( drop 0 ; )
	1 'tp +!
	$3b =? ( drop ie opt.ins ib 1 ; )
	$23 =? ( drop ph# 1 ; )
	$24 =? ( drop ph$ 1 ; )
	$40 =? ( drop ph@ 1 ; )	| @ : not % , a literal with % counts as a print format
	,c 1 ;

:tpl | --
	rtpl c@ 0? ( drop ; ) $5e =? ( drop ; ) drop
	rtpl 'tp ! ib
	( tpl1 1? drop ) drop
	ie opt.ins ;


|---------------------------------------------------------------
| TAPE : the ops of the block, 48 qwords each
|   0 row ( pointer to the descriptor row )   1 ni   2 no
|   3.. inputs ( k , v ) x ni ( up to 6 )   15..20 ids of the outputs ( up to 6 )
|   21 mask of the registers the op uses ( fixed classes , clobbers )
|   22..27 class of each input ( raw char )    28..33 class of each output   34 the op is a call
|---------------------------------------------------------------
:f.row 0 ;	| descriptor row of the op
:f.ni 1 ;	| number of inputs
:f.no 2 ;	| number of outputs
:f.oid 15 ;	| ids of the outputs ( up to 6 )
:f.mask 21 ;	| registers that the op uses ( fixed classes , clobbers )
:f.icl 22 ;	| class of each input ( raw char )
:f.ocl 28 ;	| class of each output
:f.call 34 ;	| 1 = a call ( the block moves rbp around it )
:f.dies 36 ;	| registers ( bit mask ) whose value is not used after the op
:f.com 35 ;	| 1 = the two deepest inputs can be exchanged
:f.in | i -- n ; field of the kind of the input i ( the value is the next )
	1 << 3 + ;

:ins1 | "text" --
	ib ,s ie opt.ins ;

#tape * 196608
#rec 0
#mm 0

:op@ | i -- adr
	384 * 'tape + ;
:rf! | v n --
	rec lset ;
:rf@ | n -- v
	rec lget ;

:cl>reg | c -- r ; the fixed register of a class , -1 = none
	$df and
	$41 =? ( drop 0 ; ) $43 =? ( drop 1 ; ) $44 =? ( drop 2 ; ) $42 =? ( drop 3 ; )
	$53 =? ( drop 4 ; ) $49 =? ( drop 5 ; ) $45 =? ( drop 6 ; ) $46 =? ( drop 7 ; )
	$4f =? ( drop 8 ; ) $50 =? ( drop 9 ; ) $4a =? ( drop 10 ; ) $4c =? ( drop 11 ; )
	drop -1 ;

:lc>bit | c -- bit ; a letter of the clobbers a c d s i
	$df and
	$41 =? ( drop 1 ; ) $43 =? ( drop 2 ; ) $44 =? ( drop 4 ; ) $53 =? ( drop 16 ; ) $49 =? ( drop 32 ; )
	drop 0 ;

:clobmask | -- m
	0 rclob 'po !
	( po c@ 1? $7c <>? lc>bit or 1 'po +! ) drop ;

:mm+ | r -- ; the op uses the register r
	+? ( bit mm or 'mm ! ; ) drop ;

:t.out1 | c --
	$2d =? ( drop ; )
	dup no f.ocl + rf!
	cl>reg mm+
	nid no f.oid + rf!
	0 nid vpush
	1 'nid +! 1 'no +! ;

:t.outs | -- ; ids for the outputs of the row, pushed to V
	0 'no ! rout 'po !
	( po c@ 1? $7c <>? drop po c@ t.out1 1 'po +! ) drop ;

:ldrow | k v -- k v "row" ; the constant 0 is a xor
	over 2 =? ( over 0? ( 2drop "Z||n|xor @0,@0" ; ) drop ) drop
	"Z||n|mov @0,#0" ;

| a load op: mov reg,cell  ( input class Z , output n ) -> id of the new value
:t.ld | k v -- id
	nt op@ 'rec ! 1 'nt +!
	ldrow f.row rf! 4 rf! 3 rf!
	1 f.ni rf! 1 f.no rf!
	0 f.mask rf! $5a f.icl rf! $6e f.ocl rf! 0 f.call rf! 0 f.com rf!
	nid dup f.oid rf! 1 'nid +! ;

| the input of class c with the cell k v needs a register ?
#cv
:big? | -- f ; the constant cv does not fit in 32 bits
	cv imm32? 1 xor ;

:ldneed | c k v -- f
	'cv ! swap $df and
	$52 =? ( drop 0 <>? ( drop 1 ; ) ; )			| R: not a register
	$48 =? ( drop 2 3 in? ( drop 1 ; ) drop 0 ; )		| H: constant or label
	$47 =? ( drop 3 =? ( drop 1 ; ) 2 =? ( drop big? ; ) drop 0 ; )
	$56 =? ( drop 0? ( ; ) 2 =? ( drop big? ; ) drop 1 ; )
	$4d =? ( drop 0? ( ; ) 3 =? ( drop 0 ; ) 2 =? ( drop big? ; ) drop 1 ; )
	2drop 0 ;

:canon1 | i --
	dup cls over ikv@ ldneed 0? ( 2drop ; ) drop
	dup ikv@ t.ld 0 swap rot iset ;

:t.canon | -- ; every input that needs a register is a VAL ( load op )
	0 ( ni <? dup canon1 1+ ) drop ;

:t.meta | -- ; mask of the registers and classes of the inputs
	0 ( ni <?
		dup cls
		dup pick2 f.icl + rf!
		dup cl>reg mm+
		$df and $4e =? ( over ik@ 2 <>? ( mm 2 or 'mm ! ) drop ) drop
		1+ ) drop
	mm f.mask rf! wmask mm or 'wmask ! ;

:t.rec | -- ; record the row at rp with the inputs ik/iv ( ni )
	t.canon
	nt op@ 'rec ! 1 'nt +!
	clobmask 'mm !
	rp f.row rf!  ni f.ni rf!  0 f.call rf!  rcomm f.com rf!
	0 ( ni <?
		dup ikv@ pick2 f.in 1+ rf! over f.in rf!
		1+ ) drop
	t.outs no f.no rf!
	t.meta ;

|---------------------------------------------------------------
| ENTRIES OF THE RECORD
|---------------------------------------------------------------
:t.in | -- ; the inputs of the record to ik/iv
	0 ( ni <?
		dup f.in rf@ over f.in 1+ rf@ pick2 iset
		1+ ) drop ;




|---------------------------------------------------------------
| PASS 2b : backward allocator for the straight block
| each value gets its register at its last use ( the scan goes from the end of the block
| to the start ). The registers that an op uses by class ( A C D S I ) or destroys ( clobbers )
| are forbidden for the values that live across it. An input R takes the register of the output R.
| if there is no register for a value it is spilled ( PASS 2c ).
|---------------------------------------------------------------
#keepid -1		| id of the value that goes to rcx ( EX )
#ldef * 4096
#lend * 4096
#rbusy * 128
#apool ( 3 6 7 11 10 4 5 1 2 0 )		| rbx r8 r9 r13 r12 rsi rdi rcx rdx rax
#afail 0
#af 0 #af0 0 #aid 0 #au 0 #adef 0 #ai 0 #ob 0 #bm 0 #om 0 #oid 0
#dd 0 #did 0 #dr 0 #ou 0 #ok 0 #cu2 0 #cid 0 #cn 0 #rk2 0 #ad2 0
#perm 0 #used 0 #taken 0 #farg 0 0 0 0 0 0 0 0
#onf 0 #maxw 3 #failv -1 #nl 0 #sv2 0 #sslot 0 #sk2 0 #nt2 0 #vid 0 #vv2 0 #vbest 0 #ci3 0 #dlt 0
#ltmp * 512		| 1 = value created by the spill code ( it is not spilled again )
#tape2 * 196608

:lreg@ | id -- r
	'lreg lget ;
:lreg! | r id --
	'lreg lset ;

:tf@ | n k -- v ; field n of the op k
	op@ lget ;
:opmask | j -- m
	f.mask swap tf@ ;
:ink | i k -- kind
	swap f.in swap tf@ ;
:inv | i k -- v
	swap f.in 1+ swap tf@ ;
:inid | i k -- id|-1
	2dup ink 0? ( drop inv ; ) drop 2drop -1 ;
:incl | i k -- c
	swap f.icl + swap tf@ ;
:oucl | j k -- c
	swap f.ocl + swap tf@ ;
:ouid | j k -- id
	swap f.oid + swap tf@ ;

|--- intervals
:scan1 | k --
	'ob !
	0 ( f.no ob tf@ <?
		ob over ob ouid 'ldef lset
		1+ ) drop
	0 ( f.ni ob tf@ <?
		dup ob ink 0? ( ob pick2 ob inv 'lend lset ) drop
		1+ ) drop ;

:scanend | i --
	kv@ swap 0 =? ( drop nt swap 'lend lset ; ) 2drop ;

:passA | --
	0 ( nid <?
		-1 over 'lreg lset
		-1 over 'ldef lset
		-1 over 'lend lset
		1+ ) drop
	0 ( nt <? dup scan1 1+ ) drop
	0 ( vn <? dup scanend 1+ ) drop
	keepid +? ( dup nt swap 'lend lset ) drop ;

|--- forbidden registers of the interval of a value
:busymask | -- m
	0 'bm !
	0 ( 12 <? dup 'rbusy lget +? ( over bit bm or 'bm ! ) drop 1+ ) drop
	bm ;

:defreg | id d -- r ; fixed register of the class of the output id of the op d
	'dd ! 'did ! -1 'dr !
	dd -1 =? ( drop did 'pin lget 1- ; ) drop
	0 ( f.no dd tf@ <?
		dup dd ouid did =? ( over dd oucl cl>reg 'dr ! ) drop
		1+ ) drop
	dr ;

:ownuse | id u -- m ; fixed registers of the inputs of the op u that are this value ( 0 if it is also an input of another class )
	'ou ! 'oid ! 0 'om ! 0 'onf !
	0 ( f.ni ou tf@ <?
		dup ou inid oid =? ( over ou incl cl>reg +? ( dup bit om or 'om ! ) -? ( 1 'onf ! ) drop ) drop
		1+ ) drop
	onf 1? ( drop 0 ; ) drop
	om ;

:defex | m r -- m' ; r is allowed
	+? ( bit nand ; ) drop ;

:af+ | m -- ; forbidden registers
	af or 'af ! ;

:calcF | id u -- ; af = forbidden registers in the life of the value ( def .. use u )
	'au ! dup 'aid ! 'ldef lget 'adef !
	0 'af !
	adef 1+ ( au <? dup opmask af+ 1+ ) drop
	busymask af+
	au nt <? ( au opmask aid au ownuse nand af+ ) drop
	adef +? ( adef opmask aid adef defreg defex af+ ) drop
	perm af+ ;

:bm+ | r -- ; r>=0 to the mask bm
	+? ( bit bm or 'bm ! ; ) drop ;

#ox
:outbits | k 'xt -- m ; registers ( j k -- r ) of the outputs of the op k
	'ox ! 'ok ! 0 'bm !
	0 ( f.no ok tf@ <? dup ok ox ex bm+ 1+ ) drop
	bm ;

:outmask | k -- m ; registers of the outputs
	[ ouid lreg@ ; ] outbits ;

:fixout | k -- m ; registers of the outputs of fixed class
	[ oucl cl>reg ; ] outbits ;

|--- choose
:okr? | r -- f ; r is not forbidden
	bit af and 0 eq? ;

:p.try | r -- r|-1
	+? ( dup okr? 1? ( drop ; ) drop ) drop -1 ;

:poolscan | -- r|-1
	0 ( 10 <? dup 'apool + c@ dup okr? 1? ( drop nip ; ) 2drop 1+ ) drop -1 ;

:cntuse | id u -- n
	'cu2 ! 'cid ! 0 'cn !
	0 ( f.ni cu2 tf@ <? dup cu2 inid cid =? ( 1 'cn +! ) drop 1+ ) drop
	cn ;

:rregout | k -- r ; register of the first output R ( -1 = none )
	'rk2 !
	0 ( f.no rk2 tf@ <? dup rk2 oucl $52 =? ( drop rk2 ouid lreg@ ; ) drop 1+ ) drop -1 ;

:firstR | k -- i ; first input ( from the top ) of class R ( -1 = none )
	'rk2 !
	0 ( f.ni rk2 tf@ <? dup rk2 incl $52 =? ( drop ; ) drop 1+ ) drop -1 ;

:setreg | r id --
	2dup lreg! over 'rbusy lset wm+ ;

:rel | id --
	lreg@ +? ( -1 swap 'rbusy lset ; ) drop ;

| the register of the output R is also the one of the input R that dies here
:inpl | -- r
	ai au incl $52 <>? ( drop -1 ; ) drop
	au firstR ai <>? ( drop -1 ; ) drop
	aid au cntuse 1 <>? ( drop -1 ; ) drop
	au rregout
	+? ( dup bit af0 and 0? ( drop ; ) 2drop -1 ; ) drop -1 ;

:spillable? | id -- f
	dup 'ltmp + c@ 1? ( 2drop 0 ; ) drop
	dup 'lend lget swap 'ldef lget >? ( drop 1 ; ) drop 0 ;

:vc1 | r --
	'rbusy lget 'vid !
	vid -? ( drop ; ) drop
	vid spillable? 0? ( drop ; ) drop
	vid 'ldef lget vbest >=? ( drop ; ) drop
	vid 'vv2 ! vid 'ldef lget 'vbest ! ;

:victim | -- id ; the value that goes to memory: the one that failed or the busy one with the longest life
	aid spillable? 1? ( drop aid ; ) drop
	-1 'vv2 ! 99999999 'vbest !
	0 ( 12 <? dup vc1 1+ ) drop
	vv2 ;

:afl | -- ; the value aid has no register
	1 'afail ! failv -1 =? ( victim 'failv ! ) drop ;

:asgn | r|-1 -- ; the register of aid ( -1 = the first free of the pool )
	-1 =? ( drop poolscan )
	-1 =? ( drop afl ; )
	aid setreg ;

:asguse | id u i -- ; the last use of the value
	'ai ! 'au ! 'aid !
	aid au calcF
	af 'af0 !
	au outmask aid au ownuse au fixout and nand af+		| the outputs , except a fixed register that is input and output
	inpl
	-1 =? ( drop ai au incl cl>reg p.try )
	-1 =? ( drop aid adef defreg p.try )
	asgn ;

:asgdead | id d -- ; an output that nobody uses
	'ad2 ! 'aid !
	aid ad2 calcF
	aid adef defreg
	af over defex 'af !		| its own register of definition is allowed: nobody reads it
	p.try asgn ;

:asgend | id pref -- ; a value that goes out of the block
	over lreg@ +? ( 3drop ; ) drop
	swap 'aid !
	aid nt calcF
	p.try -1 =? ( drop aid adef defreg p.try )
	asgn ;

:endcell | i pref -- ; a VAL cell that goes out of the block
	swap kv@ swap 0 <>? ( 3drop ; ) drop swap asgend ;

#tdef 0			| 1 = the target state is known
#tm 1			| window of the target state
#tr 0 0 0 0 0 0 0 0	| registers of the window ( top first )
#tlab -1		| label whose state is defined by this exit

:prefp | p -- r ; register that the position p ( from the top ) has in the target state
	tdef 0? ( 2drop -1 ; ) drop
	tm >=? ( drop -1 ; )
	'tr lget ;

:endcell2 | i --
	dup vix prefp endcell ;

:endassign | --
	keepid +? ( dup 1 asgend ) drop
	0 ( vn <? dup endcell2 1+ ) drop ;

:in.back | i --
	dup ob inid 'oid !
	oid -? ( 2drop ; ) drop
	oid lreg@ +? ( 2drop ; ) drop
	oid ob rot asguse ;

#cmr 0 #cmi 0 #cmv0 0 #cmv1 0

:comreg | -- r ; the register that the input cmi wants ( -1 = none )
	cmi ob incl $df and
	$52 =? ( drop ob rregout ; )		| R : the register of the output
	$41 =? ( drop 0 ; )					| A : rax
	drop -1 ;

:comscore | id -- n ; 0 = it can't take cmr , 1 = it can , 3 = and it is born there
	dup lreg@ +? ( 2drop 0 ; ) drop		| it lives after this op
	dup ob calcF
	cmr bit af and 1? ( 2drop 0 ; ) drop
	adef defreg cmr =? ( drop 3 ; ) drop 1 ;

| a op b = b op a : now the registers are known , choose which input shares the one of the result.
| the inputs are numbered from the top : a is the deepest , cmi = ni-1 , and b is cmi-1
:commute | --
	f.com ob tf@ 0? ( drop ; ) drop
	f.ni ob tf@ 2 <? ( drop ; ) 1- 'cmi !
	cmi ob ink 1? ( drop ; ) drop
	cmi 1- ob ink 1? ( drop ; ) drop
	comreg -? ( drop ; ) 'cmr !
	cmi ob inv 'cmv0 ! cmi 1- ob inv 'cmv1 !
	cmv0 cmv1 =? ( drop ; ) drop
	cmv1 comscore cmv0 comscore			| n1 n0
	<=? ( drop ; ) drop
	cmv1 cmi f.in 1+ ob op@ lset
	cmv0 cmi 1- f.in 1+ ob op@ lset ;

#dyi		| inputs of the op ob that nobody uses later

:dying? | i --
	dup ob ink 1? ( 2drop ; ) drop
	dup ob inv lreg@ +? ( 2drop ; ) drop
	1 swap << dyi or 'dyi ! ;

:adddie | m i -- m i ; add the register of the input i , when it dies here
	1 over << dyi and 0? ( drop ; ) drop
	dup ob inv lreg@ -? ( drop ; )
	1 swap << rot or swap ;

:op.back | k --
	'ob !
	0 ( f.no ob tf@ <?
		dup ob ouid 'oid !
		oid lreg@ -? ( oid ob asgdead ) drop
		1+ ) drop
	0 ( f.no ob tf@ <? dup ob ouid rel 1+ ) drop
	commute
	0 'dyi ! 0 ( f.ni ob tf@ <? dup dying? 1+ ) drop
	0 ( f.ni ob tf@ <? dup in.back 1+ ) drop
	0 0 ( f.ni ob tf@ <? adddie 1+ ) drop
	f.dies ob op@ lset ;

|---------------------------------------------------------------
| PASS 2c : spill of a value ( the tape is copied to tape2 with the store and the reloads , and back )
|---------------------------------------------------------------
:op2@ | i -- adr
	384 * 'tape2 + ;
:t2@ | n k -- v
	op2@ lget ;
:t2! | v n k --
	op2@ lset ;

:slotoff | s -- bytes ; place of the slot s above rbp
	spb + 3 << ;

:n.op | slot "row" -- ; a new op at the end of tape2 , the input 0 is the slot
	nt2 op2@ 'rec ! 1 'nt2 +!
	f.row rf! slotoff 4 rf! 2 3 rf!
	0 f.mask rf! $4b f.icl rf! 0 f.call rf! 0 f.com rf! ;

:n.ld | slot id -- ; reload : id = qword[rbp+slot]
	swap "K||n|mov @0,qword[rbp+$0]" n.op
	f.oid rf! 1 f.ni rf! 1 f.no rf! $6e f.ocl rf! ;

:n.st | slot id -- ; store : qword[rbp+slot] = id
	swap "rK||-|mov qword[rbp+$0],#1" n.op
	6 rf! 0 5 rf! 2 f.ni rf! 0 f.no rf! $72 f.icl 1+ rf! ;

:cp.op | k -- ; copy the op k of the tape to the end of tape2
	nt2 op2@ swap op@ 48 move 1 'nt2 +! ;

:nl.get | -- id ; the value reloaded ( created the first time )
	nl -? ( nid 'nl ! 1 'nid +! 1 nl 'ltmp + c! sslot nl n.ld ) drop nl ;

:patch.in | i -- ; the inputs of the copy that are the spilled value use the reload
	dup f.in nt2 1- t2@ 0 <>? ( 2drop ; ) drop
	dup f.in 1+ nt2 1- t2@ sv2 <>? ( 2drop ; ) drop
	nl swap f.in 1+ nt2 1- t2! ;

:spill.op | k --
	'sk2 !
	-1 'nl !
	sv2 sk2 cntuse 1? ( nl.get drop ) drop
	sk2 cp.op
	nl +? ( 0 ( f.ni sk2 tf@ <? dup patch.in 1+ ) drop ) drop
	0 ( f.no sk2 tf@ <? dup sk2 ouid sv2 =? ( sslot sv2 n.st ) drop 1+ ) drop ;

:wmax | -- n ; cells of the window of a label ( the fast words keep all their cells in registers )
	ffast 1? ( drop 6 ; ) drop maxw ;

:tmax | -- n ; cells of the window of the exit ( the label that is not defined yet has at most maxw )
	tdef 1? ( drop tm ; ) drop wmax ;

:spill.cell | i -- ; a cell that goes out of the block: in the window takes the reload , in the memory part it stays in its slot
	dup 'ci3 ! kv@ swap 0 <>? ( 2drop ; ) drop
	sv2 <>? ( drop ; ) drop
	ci3 vix tmax >=? ( drop 7 sslot ci3 kv! ; ) drop
	0 nl.get ci3 kv! ;

:spill.end | --
	-1 'nl !
	0 ( vn <? dup spill.cell 1+ ) drop
	keepid sv2 =? ( nl.get 'keepid ! ) drop ;

:spill.do | id -- ; the value goes to a slot : store after its definition , reload before each use
	'sv2 ! nspill 'sslot ! 1 'nspill +!
	1 sv2 'ltmp + c!		| what remains of the value ( definition and store ) is not spilled again
	0 'nt2 !
	sv2 'ldef lget -1 =? ( sslot sv2 n.st ) drop
	0 ( nt <? dup spill.op 1+ ) drop
	spill.end
	'tape 'tape2 nt2 48 * move
	nt2 'nt ! ;

:alloc.try | -- f
	0 'afail ! -1 'failv ! 0 'perm !
	passA
	0 ( 12 <? -1 over 'rbusy lset 1+ ) drop
	endassign
	nt ( 1? 1- dup op.back ) drop
	afail 0? ( drop 1 ; ) drop 0 ;

:alloc.block | -- f
	0 'nspill !
	dlt -? ( drop 0 ) 1+ 'spb !
	0 ( nid <? 0 over 'ltmp + c! 1+ ) drop
	0 ( 40 <?
		alloc.try 1? ( 2drop 1 ; ) drop
		failv -1 =? ( 2drop 0 ; ) drop
		failv spill.do
		1+ ) drop 0 ;

|---------------------------------------------------------------
| PASS 2d : emission with the registers
|---------------------------------------------------------------
#oreg #rir #ri #rc #rk #rv #lr #lk #lv

:,movrr | d s -- ; mov reg,reg
	ib "mov " ,s swap ,reg "," ,s ,reg ie opt.ins ;

:,rbp+ | n -- ; rbp += n
	0? ( drop ; )
	+? ( ib "add rbp," ,s ,d ie opt.ins ; )
	neg ib "sub rbp," ,s ,d ie opt.ins ;

:ldx | r k v -- ; mov reg,cell ( nothing if the value is already there , xor for 0 when the flags are dead )
	'lv ! 'lk ! 'lr !
	lk 0? ( lv lreg@ lr =? ( 2drop ; ) drop ) drop
	lk 2 =? ( lv flg or 0? ( 2drop ib "xor " ,s lr dup ,reg "," ,s ,reg ie opt.ins ; ) drop ) drop
	ib "mov " ,s lr ,reg "," ,s lk lv ,srcn ie opt.ins ;

:toF | i r -- ; the input i to the register r
	dup pick2 ikv@ ldx
	0 swap rot iset ;

:inR | -- i ; the first input R ( -1 = none )
	0 ( ni <? dup cls $52 =? ( drop ; ) drop 1+ ) drop -1 ;

:outR | -- r ; the register of the first output R ( -1 = none )
	0 ( no <? dup f.ocl + rf@ $52 =? ( drop f.oid + rf@ lreg@ ; ) drop 1+ ) drop -1 ;

:calcrin | --
	inR 'rir ! outR 'oreg ! ;

:rtg | i -- r ; target register of an input R
	rir =? ( drop oreg -? ( drop 9 ) ; ) drop
	oreg -? ( drop 8 ; ) drop 9 ;

:resolve2 | i --
	dup 'ri ! cls 'rc ! ri ik@ 'rk ! ri iv@ 'rv !
	rc cl>reg +? ( ri swap toF ; ) drop
	rc $df and
	$4e =? ( drop rk 2 =? ( drop ; ) drop ri 1 toF ; )
	$52 =? ( drop rc $72 =? ( drop 0 rv lreg@ ri iset ; ) drop ri ri rtg toF ; )
	drop
	rk 0 =? ( drop 0 rv lreg@ ri iset ; ) drop ;

:o2.one | j -- ; register of the output j ( the fixed one of its class or the one of its value )
	dup f.ocl + rf@ cl>reg
	-? ( drop dup f.oid + rf@ lreg@ )
	swap 'orr lset ;

:o2.copy | j -- ; an output of fixed class goes to the register of its value
	dup f.ocl + rf@ cl>reg -? ( 2drop ; )
	swap f.oid + rf@ lreg@
	over =? ( 2drop ; ) swap ,movrr ;

:callop? | -- f ; a call in a block with slots
	nspill 0? ( drop 0 ; ) drop
	f.call rf@ ;

:frame | -- n ; bytes of the frame of the spills that rbp jumps over in a call ( 0 = none )
	callop? 0? ( ; ) drop spb nspill + 3 << ;

:emit2.op | k --
	op@ 'rec !
	f.row rf@ row!
	f.no rf@ 'no !
	t.in calcrin
	0 ( ni <? dup resolve2 1+ ) drop
	0 ( no <? dup o2.one 1+ ) drop
	frame ,rbp+
	f.row rf@ 59 findchar 0? ( f.dies rf@ 'opt.dies ! ) drop	| one instruction only
	tpl 0 'opt.dies !
	frame neg ,rbp+
	0 ( no <? dup o2.copy 1+ ) drop ;

:emit2.all | --
	0 ( nt <? dup emit2.op 1+ ) drop ;

##irok 0
##irfail 0
##irwin 0
##irlab 0
##ircall 0
##irfw 0

|---------------------------------------------------------------
| PARALLEL MOVE of registers ( r10 breaks the cycles )
|---------------------------------------------------------------
#pd 0 0 0 0 0 0 0 0
#ps 0 0 0 0 0 0 0 0
#np 0 #pi 0 #pdv 0 #pe 0

:pd@ | i -- d
	'pd lget ;
:ps@ | i -- s
	'ps lget ;
:pm.add | d s --
	np 'ps lset np 'pd lset 1 'np +! ;

:pm.reads? | j -- f ; the pair j ( pending , not pi ) reads the destination of pi
	pi =? ( drop 0 ; )
	dup pd@ -? ( 2drop 0 ; ) drop
	ps@ pdv eq? ;

:pm.busy? | i -- f ; the destination of the pair i is still read
	dup 'pi ! pd@ 'pdv !
	0 ( np <? dup pm.reads? 1? ( 2drop 1 ; ) drop 1+ ) drop 0 ;

:pm.try | i -- f
	dup pd@ -? ( 2drop 0 ; ) drop
	pm.busy? 1? ( drop 0 ; ) drop
	pi pd@ pi ps@ ,movrr
	pi pd@ wm+
	-1 pi 'pd lset 1 ;

:pm.any? | -- f ; a pair is pending
	0 ( np <? dup pd@ +? ( 2drop 1 ; ) drop 1+ ) drop 0 ;

:pm.pass | -- f
	0 'pe ! 0 ( np <? dup pm.try pe or 'pe ! 1+ ) drop pe ;

:pm.cyc1 | i -- ; breaks a cycle: the source of the first pending pair goes to r10
	np >=? ( drop ; )
	dup pd@ -? ( drop 1+ pm.cyc1 ; ) drop
	'pi !
	ib "mov r10," ,s pi ps@ ,reg ie opt.ins
	8 pi 'ps lset ;

:pm.run | --
	( pm.any? 1? drop pm.pass 0? ( 0 pm.cyc1 ) drop ) drop
	0 'np ! ;

|---------------------------------------------------------------
| ENTRY OF THE BLOCK
|---------------------------------------------------------------
:fresh | -- r
	0 ( 10 <? dup 'apool + c@ dup bit used taken or and 0? ( drop nip ; ) 2drop 1+ ) drop 0 ;

:fin.default | -- ; the inputs of the word arrive in the registers of the policy
	0 ( wmin <? dup 'argr lget dup wm+ over 'rin lset 1+ ) drop
	'farg 'rin wmin move
	0 'adapt ! ;

:fin.dead | j -- ; an input that nobody uses: any free register
	dup 'rin lget -? ( drop fresh dup bit used or 'used ! swap 'rin lset ; ) 2drop ;

:fin.alloc | -- ; the inputs of the word arrive where the allocator put them
	0 'used ! 0 'taken !
	0 ( wmin <? dup 'eid lget lreg@ dup pick2 'rin lset
		+? ( dup bit used or 'used ! ) drop 1+ ) drop
	0 ( wmin <? dup fin.dead 1+ ) drop
	'farg 'rin wmin move
	used wmask or 'wmask !
	0 'adapt ! ;

:prol.pair | j -- ; the entry j goes from its register of the state to the one of the allocator
	dup 'eid lget lreg@ -? ( 2drop ; )
	swap 'rin lget over =? ( 2drop ; ) pm.add ;

:prol.reg | --
	0 'np !
	0 ( wmin <? dup prol.pair 1+ ) drop
	pm.run ;

:emit.all | -- ; the ops of the block
	alloc.block 1? ( drop 1 'irok +! adapt 1? ( fin.alloc ) drop prol.reg emit2.all ; ) drop
	1 'irfail +!
	"ERROR: register allocation failed" ins1 ;

|---------------------------------------------------------------
| STATES OF THE LABELS : window of cells in registers ( the rest is the canonical stack in memory )
| packed: 1<<24 | m<<20 | reg0 | reg1<<4 | reg2<<8 | reg3<<12      0 = not defined
|---------------------------------------------------------------
##lstate 0
#pk #uv #li #lkd #deadf #uf

|--- the R stack is an auxiliary of the data stack
| rh cells are on the x86 stack , rn virtual cells ( kind , value ) are on top of them : >r r> r@ write no code.
| In a jump or a label the virtual cells go on top of the data cells , so they use the window of registers;
| before a call they are pushed. The state of a label keeps trm ( bit 32 ) and th ( bit 36 )
##sysclob $fff	| registers that a call to C can change ( the target sets it , bit = index in rq )
##rvirt 0		| 1 = the R stack of this word is virtual
##rfail 0		| 1 = it does not fit in this word : generate it again without
#rh #rn
#rkk * 128
#rvv * 128
#erm #eh		| virtual and x86 cells at the entry of the block
#trm #th		| and in the target state ( th -1 = all on the x86 stack )
#xrexit 0		| the word that places the R cells before an exit

:lst@ | idx -- v
	lstate lget ;
:lst! | v idx --
	lstate lset ;

:packst | -- v
	1 28 << tm 24 << or 'pk !	| cell i : 4 bits at 4*i ( up to 6 ) , tm at bit 24 , a mark at 28
	0 ( tm <? dup 'tr lget over 2 << << pk or 'pk ! 1+ ) drop
	pk trm 32 << or th 36 << or ;

:unpackst | v --
	'uv !
	uv 24 >> 7 and 'tm !
	uv 32 >> 15 and 'trm !	uv 36 >> 'th !
	0 ( 6 <? dup 2 << uv swap >> 15 and over 'tr lset 1+ ) drop ;

:canon.pack | -- v
	1 28 << 1 24 << or rh rn + 36 << or ;

:canon.set | -- ; the target is the canonical state ( m=1 , rax )
	1 'tm ! 0 'tr ! 1 'tdef ! -1 'tlab ! wmask 1 or 'wmask !
	0 'trm ! -1 'th ! ;

:ent.canon | --
	1 'wmin ! 0 'rin ! 0 'rn ! 0 'erm ! rh 'eh ! ;

:r.unfold | n -- ; the n cells on the top of the entry are virtual R cells
	0? ( drop ; )
	dup 1- need
	vn over - 'uf !		| n
	0 ( over <?
		dup uf + kv@ 		| n i k v
		pick2 'rvv lset over 'rkk lset
		1+ ) drop
	'rn ! uf 'vn ! ;

:ent.fromT | -- ; the entry of the next block is the target state
	tm 'wmin ! 'rin 'tr 8 move 0 'rn ! th 'rh ! th 'eh ! trm 'erm ! trm r.unfold ;

:entry>T | -- ; the target is the state of the entry
	wmin 'tm ! 'tr 'rin 8 move erm 'trm ! eh 'th ! ;

:lt.set | idx -- ; the target is the state of the label idx ( if it is defined )
	dup 'tlab ! lst@ 0? ( drop 0 'tdef ! ; ) unpackst 1 'tdef ! ;

:def.save | -- ; the state of the target is the one of this exit
	tlab -? ( drop ; )
	1 'irlab +! tm 1 >? ( 1 'irwin +! ) drop
	packst swap lst! ;

:state.same? | -- f ; the entry has the state of the target
	tdef 0? ( drop 0 ; ) drop
	wmin tm <>? ( drop 0 ; ) drop
	erm trm <>? ( drop 0 ; ) drop
	eh th <>? ( drop 0 ; ) drop
	0 ( tm <? dup 'rin lget over 'tr lget <>? ( 2drop 0 ; ) drop 1+ ) drop 1 ;

|---------------------------------------------------------------
| EXIT OF THE BLOCK : the cells go to the target state
|---------------------------------------------------------------
#nn #ne #isret #fnin #fnout #sm #so #sn #sgv
##wsigs 0
#si #sk #sv #hi #hz #nstg #dp #cr

:ndep | idx -- p ; index of the exit cell -> position from the top ( p < tm is the window )
	nn 1- swap - ;

:slot | idx -- ; the place in memory of the V cell idx : [rbp+8*(min-ne+idx+1)]
	"qword[rbp" ,s ne - wmin + 1+ 3 << ,off "]" ,s ;

| the entry cell is already in its final place in memory
:inplace? | idx -- f
	dup ndep tm <? ( 2drop 0 ; ) drop
	dup kv@ swap 1 <>? ( 3drop 0 ; ) drop
	swap ne swap - 1 - eq? ;

:hazard? | idx -- f ; a store overwrites the source of the entry cell before it is read
	'hi !
	hi kv@ swap 1 <>? ( 2drop 0 ; ) drop
	ne swap - 1 - 'hz !
	hz nn >=? ( drop 0 ; ) drop
	hz -? ( drop 0 ; ) drop
	hz ndep tm <? ( drop 0 ; ) drop
	hz inplace? 1? ( drop 0 ; ) drop
	hi ndep tm <? ( drop 1 ; ) drop
	hz hi <? ( drop 1 ; ) drop 0 ;

:stage1 | idx -- ; entry cell that would be overwritten: staged ( r11 or its stage home )
	dup 'si !
	inplace? 1? ( drop ; ) drop
	si kv@ swap 1 <>? ( 2drop ; ) drop 'sv !
	si hazard? 0? ( drop ; ) drop
	nstg 0? ( drop nid 'sk ! 1 'nid +!
		9 sk lreg!
		ib "mov r11," ,s 1 sv ,opn ie opt.ins
		0 sk si kv! 1 'nstg +! ; ) drop
	ib "mov r10," ,s 1 sv ,opn ie opt.ins
	ib "mov " ,s si ,stg "," ,s "r10" ,s ie opt.ins
	5 si si kv! ;

:storeM | idx -- ; a cell of the memory part of the target
	dup ndep tm <? ( 2drop ; ) drop
	dup inplace? 1? ( 2drop ; ) drop
	dup 'si ! kv@ 'sv ! 'sk !
	sk 2 eq? sv imm32? and 1? ( drop
		ib "mov " ,s si slot "," ,s sv ,num ie opt.ins ; ) drop
	sk 0? ( drop
		ib "mov " ,s si slot "," ,s sk sv ,srcn ie opt.ins ; ) drop
	ib "mov r10," ,s sk sv ,srcn ie opt.ins
	ib "mov " ,s si slot "," ,s "r10" ,s ie opt.ins ;

:wcell | p -- k v ; the cell at the position p ( an entry of memory if it is below the V cells )
	nn >=? ( nn - ne + 1 swap ; )
	ndep kv@ ;

:win.A | p -- ; a value in a register goes to its register of the window
	dup wcell swap 0 <>? ( 3drop ; ) drop lreg@
	swap 'tr lget over =? ( 2drop ; ) swap pm.add ;

:win.B | p -- ; the rest of the cells ( constant , memory ) load their register of the window
	dup wcell swap 0? ( 3drop ; ) swap
	rot 'tr lget dup wm+ -rot ldx ;

:keep.A | -- ; the value of EX goes to rcx
	keepid -? ( drop ; )
	lreg@ 1 =? ( drop ; )
	1 swap pm.add ;

:st.wins | --
	0 'np !
	0 ( tm <? dup win.A 1+ ) drop
	keep.A
	pm.run
	0 ( tm <? dup win.B 1+ ) drop
	-1 'keepid ! ;

:adjrbp | -- ; rbp of the target state
	wmin ne - nn + tm - 3 << ,rbp+ ;

|--- definition of the state of a label from the first exit that arrives
:cand | p -- r ; the register of the value of the position p
	nn >=? ( drop -1 ; )
	ndep kv@ swap 0 <>? ( 2drop -1 ; ) drop lreg@ ;

:usedreg | i --
	kv@ swap 0 <>? ( 2drop ; ) drop
	lreg@ -? ( drop ; ) bit used or 'used ! ;

:defw1 | p --
	'dp !
	dp cand 'cr !
	cr +? ( bit taken and 1? ( -1 'cr ! ) ) drop
	cr -? ( fresh 'cr ! ) drop
	cr bit taken or 'taken !
	cr wm+
	cr dp 'tr lset ;

:wlim | -- n ; the window of a label , with room for the R cells
	wmax trm + 6 min ;

:defstate | --
	nn wlim min 0? ( drop ffast 1 xor ) 'tm !	| a fast word may have no cells here
	0 'used ! 0 'taken !
	0 ( nn <? dup usedreg 1+ ) drop
	0 ( tm <? dup defw1 1+ ) drop
	1 'tdef ! ;

:matwin | -- ; all the entries of the window are cells of V
	( ve wmin <? drop nextent insb ) drop ;

:mat.op | v "row" -- id ; the deferred cell ( id , n ) is computed now
	row!
	dup $ffffffff and swap 32 >>
	2 swap 0 iset
	0 swap 1 iset
	t.rec vpop nip ;

:mat.scale | v -- id ; ( id , shift )
	"RK||R|shl #1,$0" mat.op ;
:mat.off | v -- id ; ( id , k )
	"RK||R|add #1,$0" mat.op ;

#mk #mv		| the deferred cell that was just computed: kind and value

:matrep | id i -- id
	dup kv@ mv <>? ( 3drop ; ) drop
	mk <>? ( 2drop ; ) drop
	0 pick2 rot kv! ;

:matshare | id -- ; every copy of the cell mk,mv is now the value id
	0 ( vn <? swap over matrep swap 1+ ) 2drop ;

:mat8c | i --
	dup kv@ swap 8 <>? ( 3drop ; ) drop
	8 'mk ! dup 'mv ! mat.scale matshare drop ;

:mat9c | i --
	dup kv@ swap 9 <>? ( 3drop ; ) drop
	9 'mk ! dup 'mv ! mat.off matshare drop ;

:vs.mat8 | -- ; no scaled cell is left in the stack
	0 ( vn <? dup mat8c 1+ ) drop ;

:vs.mat9 | -- ; no cell base+k is left in the stack
	0 ( vn <? dup mat9c 1+ ) drop ;

::vs.matall | -- ; no scaled cell and no base+k cell is left in the stack
	vs.mat9 vs.mat8 ;

:exit.full | --
	vs.matall
	xrexit 1? ( dup ex ) drop
	matwin
	vn 'nn ! ve 'ne ! 0 'nstg !
	wmin ne - nn + tm - 'dlt !
	isret 1? ( dlt 0 <>? ( 1 'fbad ! ) drop ) drop
	emit.all
	tdef 0? ( defstate def.save ) drop
	0 ( nn <? dup stage1 1+ ) drop
	0 ( nn <? dup storeM 1+ ) drop
	st.wins adjrbp nreset ;

:exit.empty | --
	adapt 1? ( fin.default ) drop
	tdef 0? ( drop entry>T def.save ; ) drop
	state.same? 1? ( drop ; ) drop
	exit.full ;

:exit.run | --
	vn ve or nt or rn or 0? ( drop exit.empty ; ) drop
	exit.full ;

|---------------------------------------------------------------
| API
|---------------------------------------------------------------
::vs.norm | -- ; canonical state ( calls , ret , ... )
	canon.set exit.run ent.canon ;

::vs.reset | --
	0 'rh ! 0 'rfail !
	nreset -1 'keepid ! ent.canon 0 'deadf ! ;

::vs.dead | f --
	'deadf ! ;

::vs.lpre | idx kind -- ; before the label: the state of the label ( defined here if it is the first )
	'lkd ! 'li !
	deadf 1? ( drop nreset
		li lst@ 0? ( canon.pack li lst! ) drop ; ) drop
	lkd 2 =? ( drop canon.set canon.pack li lst! exit.run ; ) drop
	li lt.set exit.run ;

::vs.lpost | idx kind -- ; after the label: the entry of the block is the state of the label
	drop lst@ unpackst ent.fromT 0 'deadf ! ;

##bkst 0			| for each token: the state that the closing of a loop has naturally ( pass 1 of the word )
##lpass 0			| 1 = first pass of a word with loops: the closings record their natural state
#tli

::vs.exitto | idx -- ; jump to the label idx ( the closing of a loop )
	lpass 0 eq? deadf or 1? ( drop lt.set exit.run ent.canon ; ) drop
	'tli ! 0 'tdef ! -1 'tlab !
	exit.run packst tli bkst lset ent.canon ;

|---------------------------------------------------------------
| SIGNATURES : fast words get their inputs and give their outputs in registers
|---------------------------------------------------------------
::vs.fast | nin nout -- ; the word that starts is a fast word
	'fnout ! 'fnin ! 1 'ffast ! 0 'fbad ! $300 'wmask !
	fnin 'wmin ! 1 'adapt !
	'rin 0 8 fill
	0 ( fnout <? dup 'argr lget wm+ 1+ ) drop ;

::vs.nofast | --
	0 'ffast ! 0 'fbad ! 0 'wmask ! 0 'adapt ! ent.canon ;

::vs.ret | -- ; the ; of the word
	ffast 0? ( drop vs.norm ; ) drop
	fnout 'tm ! 'tr 'argr fnout move
	1 'tdef ! -1 'tlab ! 1 'isret !
	0 'trm ! 0 'th !		| a fast word ends with the R stack empty
	exit.run 0 'isret ! ent.canon ;

::vs.fbad | -- f
	fbad ;
::vs.wmask | -- m
	wmask ;
::vs.clob | m --
	wmask or 'wmask ! ;

::vs.sigset | idx nin nout mask --
	'sm ! 'so ! 'sn !
	sm sn 16 << or so 20 << or 1 24 << or 'sgv !
	0 ( sn <? dup 'farg lget over 2 << 32 + << sgv or 'sgv ! 1+ ) drop
	sgv swap wsigs lset ;
::vs.isfast | idx -- f
	wsigs lget 24 >> 1 and ;

|---------------------------------------------------------------
| SHUFFLES  ( no code )
|---------------------------------------------------------------
#ak #av #bk #bv #sw #lmn

:vxchg | d1 d2 -- ; exchange the cells at the depths d1 d2 ( 0 = top )
	vix swap vix
	over kv@ pick2 kv@ >r >r	| i2 i1 k2 v2
	pick2 kv! drop r> r> rot kv! ;

:vdrops | n -- ; n>0
	dup 1- need neg 'vn +! ;

:v.dup 0 vtop vpush 1 ;
:v.over 1 vtop vpush 1 ;
:v.pick2 2 vtop vpush 1 ;
:v.pick3 3 vtop vpush 1 ;
:v.pick4 4 vtop vpush 1 ;
:v.drop 1 vdrops 1 ;
:v.nip 1 need 0 1 vxchg 1 vdrops 1 ;
:v.swap 1 need 0 1 vxchg 1 ;
:v.rot | a b c -- b c a
	2 need 2 1 vxchg 1 0 vxchg 1 ;
:v.-rot | a b c -- c a b
	2 need 1 0 vxchg 2 1 vxchg 1 ;
:v.2dup 1 vtop vpush 1 vtop vpush 1 ;
:v.2drop 2 vdrops 1 ;
:v.3drop 3 vdrops 1 ;
:v.4drop 4 vdrops 1 ;
:v.2over 3 vtop vpush 3 vtop vpush 1 ;
:v.2swap | a b c d -- c d a b
	3 need 3 1 vxchg 2 0 vxchg 1 ;


:popin | --
	0 ( ni <? vpop pick2 iset 1+ ) drop ;

:pushback | --
	ni ( 1? 1- dup ikv@ vpush ) drop ;

:swapin | -- ; the constant to the top
	1 ik@ 2 <>? ( drop ; ) drop
	0 ik@ 2 =? ( drop ; ) drop
	0 1 ixchg ;


|---------------------------------------------------------------
| VAR cells : read the variables now ( before the code that writes memory )
|---------------------------------------------------------------
:cell2val | i -- ; the cell i is read now : a new value ( mov reg,cell )
	"H||n|mov @0,#0" row!
	dup kv@ 0 iset
	t.rec
	vpop pick2 kv! drop ;

:var2val | i --
	dup kv@ drop 4 <>? ( 2drop ; ) drop cell2val ;

:c2v | i -- ; a cell of the stack ( entry or variable ) is read now , so the condition does not read it again
	dup kv@ drop
	1 =? ( drop cell2val ; )
	4 =? ( drop cell2val ; )
	2drop ;

::vs.vars | --
	0 ( vn <? dup var2val 1+ ) drop 0 'hv ! ;

:vars? | -- ; before the code that writes memory
	hv 1? ( drop vs.vars ; ) drop ;


|--- a row without a memory operand in its code and without calls can not write memory: the
|    cells VAR ( a variable that is not read yet ) stay, and an input VAR is a memory operand
:impure? | "rows" -- f
	dup $5b findchar 1? ( 2drop 1 ; ) drop
	dup "call" findstr 1? ( 2drop 1 ; ) drop
	dup "rep" findstr 1? ( 2drop 1 ; ) drop
	dup "push" findstr 1? ( 2drop 1 ; ) drop
	dup "pop" findstr 1? ( 2drop 1 ; ) drop
	dup "std" findstr 1? ( 2drop 1 ; ) drop
	dup "xchg" findstr 1? ( 2drop 1 ; ) drop
	drop 0 ;

::vop | "rows" -- f
	dup impure? 1? ( vars? ) drop row!
	popin
	rcomm 1? ( swapin ) drop
	( rp c@ 1?
		drop parse.row rowok? 1? ( drop t.rec 1 ; ) drop
		nextrow ) drop
	pushback 0 ;


|---------------------------------------------------------------
| ARITHMETIC
|---------------------------------------------------------------
:vcte | n --
	2 swap vpush ;

:peek2 | -- ; ak av = NOS , bk bv = TOS ( not popped )
	0 vtop 'bv ! 'bk !
	1 vtop 'av ! 'ak ! ;

:cte2? | -- f
	ak 2 eq? bk 2 eq? and ;

:comm | -- ; the constant to the right
	ak 2 <>? ( drop ; ) drop
	bk 2 =? ( drop ; ) drop
	ak bk 'ak ! 'bk !
	av bv 'av ! 'bv ! ;

:lblc? | -- f ; a is a label and b a small constant: w+k, no code
	ak 3 <>? ( drop 0 ; ) drop
	bk 2 <>? ( drop 0 ; ) drop
	bv abs $fffffff >? ( drop 0 ; ) drop 1 ;

:pop2 vpop 2drop vpop 2drop ;

|--- cells base+k ( kind 9 ): the value is id | k<<32 ( k signed ) , no code until it is used:
|    the memory words put the k in the operand ( [reg+k] ) , the others compute it ( add )
:off9 | id k -- ; push the cell id+k
	0? ( drop 0 swap vpush ; ) 32 << or 9 swap vpush ;

#osg
:off? | sg -- f ; a is a value ( or value+k ) and b a small constant: value+k , no code
	'osg !
	bk 2 <>? ( drop 0 ; ) drop
	bv abs $fffffff >? ( drop 0 ; ) drop
	ak 0? ( drop pop2 av bv osg * off9 1 ; ) drop
	ak 9 <>? ( drop 0 ; ) drop
	av 32 >> bv osg * + abs $fffffff >? ( drop 0 ; ) drop
	pop2 av $ffffffff and av 32 >> bv osg * + off9 1 ;

:mat9ab | -- ; the cells base+k of the top two cells are computed
	vn 1- mat9c vn 2 - mat9c peek2 ;

|--- SCALED cells ( kind 8 ): x<<1 x<<2 x<<3 , the value is id | shift<<32 ; they are fused by the + in a lea
:learow | sh -- "row"
	1 =? ( drop "rM||n|lea @0,[#0+#1*2]" ; )
	2 =? ( drop "rM||n|lea @0,[#0+#1*4]" ; )
	drop "rM||n|lea @0,[#0+#1*8]" ;

:lea.go | k v sv -- f ; base + index*scale
	dup 32 >> learow row!
	$ffffffff and 0 swap 1 iset
	0 iset t.rec 1 ;

:lea.add | -- f
	ak 8 xor bk 8 xor or 0? ( drop vs.matall "~RG||R|add #1,#0" vop ; ) drop
	bk 8 =? ( drop vpop nip vpop rot lea.go ; ) drop
	vpop vpop nip lea.go ;

:fold2? | 'op -- f ; NOS and TOS constants: the result is a constant
	peek2 cte2? 0? ( nip ; ) drop
	pop2 av bv rot ex vcte 1 ;

:fold1? | 'op -- f ; TOS constant
	0 vtop 'bv ! 2 <>? ( 2drop 0 ; ) drop
	vpop 2drop bv swap ex vcte 1 ;

:bin | 'op "row" -- f
	swap fold2? 1? ( nip ; ) drop vop ;

:un | 'op "row" -- f
	swap fold1? 1? ( nip ; ) drop vop ;

:v.add
	[ + ; ] fold2? 1? ( ; ) drop
	comm lblc? 1? ( drop pop2 3 av bv lbl+ vpush 1 ; ) drop
	1 off? 1? ( drop 1 ; ) drop
	mat9ab
	ak 8 eq? bk 8 eq? or 1? ( drop lea.add ; ) drop
	"~RG||R|add #1,#0" vop ;
:v.sub
	[ - ; ] fold2? 1? ( ; ) drop
	lblc? 1? ( drop pop2 3 av bv neg lbl+ vpush 1 ; ) drop
	-1 off? 1? ( drop 1 ; ) drop
	mat9ab
	"RG||R|sub #1,#0" vop ;
:mul35 | c -- row|0
	3 =? ( drop "r||n|lea @0,[#0+#0*2]" ; )
	5 =? ( drop "r||n|lea @0,[#0+#0*4]" ; )
	9 =? ( drop "r||n|lea @0,[#0+#0*8]" ; )
	drop 0 ;

:mul.lea | row -- f ; x*3 x*5 x*9 in a lea
	row!
	vpop 2drop vpop 0 iset t.rec 1 ;

:v.mul
	[ * ; ] fold2? 1? ( ; ) drop
	bk 2 xor ak or 0? ( drop bv mul35 1? ( mul.lea ; ) drop 0 ) drop
	"~RG||R|imul #1,#0" vop ;
:v.and [ and ; ] "~RG||R|and #1,#0" bin ;
:v.or [ or ; ] "~RG||R|or #1,#0" bin ;
:v.xor [ xor ; ] "~RG||R|xor #1,#0" bin ;
:v.nand [ nand ; ] "RR||R|not #0;and #0,#1" bin ;

:v.not [ not ; ] "R||R|not #0" un ;
:v.neg [ neg ; ] "R||R|neg #0" un ;
:v.abs [ abs ; ] "R||R|mov r10,#0;neg #0;cmovs #0,r10" un ;

|---------------------------------------------------------------
| CONDITIONS  ( compare the cells and jump, a stays in the stack )
|---------------------------------------------------------------
:vjump | -- f ; the state of the label, then jump when the condition fails
	1 'flg !
	jt lt.set exit.run
	0 'flg !
	ib lmn ,s " l_" ,s jt ,h ie opt.ins
	ent.fromT 1 ;

#rlb #rrg

:vcond2 | "row" "jcc" -- f
	'lmn ! 1 vtop 2drop vn 2 - c2v row!
	vpop 0 iset 0 vtop 1 iset
	t.rec vjump ;

:vcond1 | "jcc" -- f
	'lmn ! 0 vtop 2drop vn 1- c2v "r||-|test #0,#0" row!
	0 vtop 0 iset
	t.rec vjump ;

:v.lt "rG||-|cmp #1,#0" "jge" vcond2 ;
:v.gt "rG||-|cmp #1,#0" "jle" vcond2 ;
:v.eq "rG||-|cmp #1,#0" "jne" vcond2 ;
:v.ge "rG||-|cmp #1,#0" "jl" vcond2 ;
:v.le "rG||-|cmp #1,#0" "jg" vcond2 ;
:v.ne "rG||-|cmp #1,#0" "je" vcond2 ;
:v.andq "rG||-|test #1,#0" "jz" vcond2 ;
:v.nandq "rG||-|test #1,#0" "jnz" vcond2 ;
:v.z "jnz" vcond1 ;
:v.nz "jz" vcond1 ;
:v.pos "js" vcond1 ;
:v.negq "jns" vcond1 ;

|---------------------------------------------------------------
| MEMORY
|---------------------------------------------------------------
#rowo
:stm | -- ; the value of a store is not base+k ( only the address can be )
	1 vtop 2drop vn 2 - mat9c ;

:moff | "row" -- f ; the address ( TOS ) is base+k: the row has the base and the k as inputs
	0 vtop drop 9 <>? ( 2drop 0 ; ) drop
	'rowo !
	vpop nip dup $ffffffff and 0 swap vpush 32 >> 2 swap vpush
	rowo vop ;

:v.fq | -- f
	0 vtop drop 3 =? ( drop vpop nip 4 swap vpush 1 'hv ! 1 ; ) drop
	"rK||n|mov @0,qword[#1+$0]" moff 1? ( ; ) drop
	"M||n|mov @0,qword[#0]" vop ;
:v.fb "rK||n|movsx @0,byte[#1+$0]" moff 1? ( ; ) drop "M||n|movsx @0,byte[#0]" vop ;
:v.fw "rK||n|movsx @0,word[#1+$0]" moff 1? ( ; ) drop "M||n|movsx @0,word[#0]" vop ;
:v.fd "rK||n|movsxd @0,dword[#1+$0]" moff 1? ( ; ) drop "M||n|movsxd @0,dword[#0]" vop ;

:v.st8 stm "VrK||-|mov qword[#1+$0],#2" moff 1? ( ; ) drop "VM||-|mov qword[#0],#1" vop ;
:v.st4 stm "VrK||-|mov dword[#1+$0],#2D" moff 1? ( ; ) drop "VM||-|mov dword[#0],#1D" vop ;
:v.st2 stm "VrK||-|mov word[#1+$0],#2W" moff 1? ( ; ) drop "VM||-|mov word[#0],#1W" vop ;
:v.st1 stm "VrK||-|mov byte[#1+$0],#2B" moff 1? ( ; ) drop "VM||-|mov byte[#0],#1B" vop ;
:v.ad8 stm "VrK||-|add qword[#1+$0],#2" moff 1? ( ; ) drop "VM||-|add qword[#0],#1" vop ;
:v.ad4 stm "VrK||-|add dword[#1+$0],#2D" moff 1? ( ; ) drop "VM||-|add dword[#0],#1D" vop ;
:v.ad2 stm "VrK||-|add word[#1+$0],#2W" moff 1? ( ; ) drop "VM||-|add word[#0],#1W" vop ;
:v.ad1 stm "VrK||-|add byte[#1+$0],#2B" moff 1? ( ; ) drop "VM||-|add byte[#0],#1B" vop ;

| fetch and increment   a -- a+n [a]
:vloadp | "rowreg" "rowlbl" n -- f
	'sw ! 'rlb ! 'rrg !
	0 vtop 'av ! 3 =? ( drop
		rlb vop drop
		vpop 3 av sw lbl+ vpush vpush 1 ; ) drop
	rrg vop ;

:v.fp8 "R||Rn|mov @1,qword[#0];add #0,8" "M||n|mov @0,qword[#0]" 8 vloadp ;
:v.fp1 "R||Rn|movsx @1,byte[#0];add #0,1" "M||n|movsx @0,byte[#0]" 1 vloadp ;
:v.fp2 "R||Rn|movsx @1,word[#0];add #0,2" "M||n|movsx @0,word[#0]" 2 vloadp ;
:v.fp4 "R||Rn|movsxd @1,dword[#0];add #0,4" "M||n|movsxd @0,dword[#0]" 4 vloadp ;

| store and increment   v a -- a+n
:vstorep | "rowreg" "rowlbl" n -- f
	'sw ! 'rlb ! 'rrg !
	0 vtop 'av ! 3 =? ( drop
		rlb vop drop
		3 av sw lbl+ vpush 1 ; ) drop
	rrg vop ;

:v.sp8 "VR||R|mov qword[#0],#1;add #0,8" "VM||-|mov qword[#0],#1" 8 vstorep ;
:v.sp1 "VR||R|mov byte[#0],#1B;add #0,1" "VM||-|mov byte[#0],#1B" 1 vstorep ;
:v.sp2 "VR||R|mov word[#0],#1W;add #0,2" "VM||-|mov word[#0],#1W" 2 vstorep ;
:v.sp4 "VR||R|mov dword[#0],#1D;add #0,4" "VM||-|mov dword[#0],#1D" 4 vstorep ;


|---------------------------------------------------------------
| CALL OF A WORD AT RUNTIME, IN?
|---------------------------------------------------------------
:v.ex | -- f
	$fff vs.clob					| the called code is a stack word : it can use any register
	0 vtop 'bv ! 3 =? ( drop vpop 2drop vs.norm ib "call " ,s bv ,lbl ie opt.ins 1 ; ) drop
	"H||C|mov @0,#0" vop drop
	vpop nip 'keepid !
	vs.norm
	"call rcx" ins1 1 ;

:v.in | -- f
	"rGG||-|mov r11,#2;sub r11,#1;mov r10,#0;sub r10,#1;cmp r11,r10" row!
	vpop 0 iset vpop 1 iset 0 vtop 2 iset
	t.rec "ja" 'lmn ! vjump ;

|---------------------------------------------------------------
| SYS0..SYS10 : the function is a variable ( w0 SYS1 ) , call qword[w0]
|---------------------------------------------------------------
#sysv 0		| 1 = the function of the SYS is the variable sysfn
#sysfn 0

::,sysfn | -- ; the target of the call in the fragments of the SYS ( ^ )
	sysv 0? ( drop "rax" ,s ; ) drop
	"qword[" ,s sysfn ,lbl "]" ,s ;

:v.sys | -- f ; the VAR cell is not moved to rax, the stack is canonical with a dummy top
	0 'sysv !
	0 vtop swap 4 <>? ( 2drop 0 ; ) drop
	'sysfn ! 1 'sysv !
	vpop 2drop 6 0 vpush 0 ;



| LITERALS AND ADDRESSES
|---------------------------------------------------------------
:vtkv 8 >> $ffffffff and ;
:vtks 24 << 32 >> ;

:vt0 40 >>> src + str>anro nip vcte ;
:vt1 vtks vcte ;
:vt3 vtkv 3 swap vpush ;
:vt4 vtkv 4 swap vpush 1 'hv ! ;
:vt6 vtkv $100000000 or 3 swap vpush ;

|---------------------------------------------------------------
| THE TOKENS : a vector for each token ( the type of the token is the index )
|   0..6 literals and words  7.. the base words, in the order of #r3base ( r3map.r3 )
|   the handler | -- f   1 = the token is made with the virtual stack , 0 = it is not
|   the token is in vtk. No initialization: test/checkvtab.py verifies the order
|   ( the comment of a row has a space after the | : |MEM |WIN| |LIN| ... are directives of the tokenizer )
|---------------------------------------------------------------
#vtk 0		| the token that is being made

:v.no 0 ;
:v.nop 1 ;
:v.close vtk vtkv 0? ( drop 1 ; ) drop 0 ;		| ) of a block has code only if it jumps
:v.l0 vtk vt0 1 ;
:v.l1 vtk vt1 1 ;
:v.l3 vtk vt3 1 ;
:v.l4 vtk vt4 1 ;
:v.l6 vtk vt6 1 ;

|--- words with a descriptor ( the first row that fits is used )
|--- the R stack
:r.push "G|-|-|push #0" vop ;
:r.pop "|-|n|pop @0" vop ;

:r.harden | -- ; the deepest virtual cell goes to the x86 stack
	'rkk @ 'rvv @ vpush r.push drop
	'rkk dup 8 + rn move
	'rvv dup 8 + rn move
	-1 'rn +! 1 'rh +! ;

:r.soften | -- ; the top of the x86 stack is a virtual cell , the deepest one
	r.pop drop
	'rkk dup 8 + swap rn move>
	'rvv dup 8 + swap rn move>
	vpop 'rvv ! 'rkk !
	1 'rn +! -1 'rh +! ;

:r.flush | -- ; all on the x86 stack
	( rn 1? drop r.harden ) drop ;

:r.deft | -- ; the first exit of a label defines its R cells
	rn 4 min 'trm ! rh rn + trm - 'th ! ;

:r.all | -- ; the target has all on the x86 stack
	rh rn + 'th ! 0 'trm ! ;

:r.bad | -- ; the label and this exit do not have the same R depth
	1 'rfail ! r.all ;

:r.exit | -- ; before the exit: rh and the virtual cells as the target has them
	rvirt 0? ( drop 0 'trm ! 0 'th ! ; ) drop
	tdef 0? ( r.deft ) drop
	th -? ( r.all ) drop
	th trm + rh rn + <>? ( r.bad ) drop
	( rh th <? drop r.harden ) drop
	( rh th >? drop r.soften ) drop
	0 ( rn <? dup 'rkk lget over 'rvv lget vpush 1+ ) drop
	0 'rn ! ;

:r.cell | k -- k f ; f: the cell can be kept: a value , a constant or a label
	0? ( 1 ; ) 2 3 in? ( 1 ; ) 0 ;

:v.>r | -- f
	rvirt 0? ( drop r.push ; ) drop
	rn 12 >=? ( r.harden ) drop
	0 vtop drop r.cell 0? ( "G|-|n|mov @0,#0" vop drop ) 2drop
	vpop rn 'rvv lset rn 'rkk lset
	1 'rn +! 1 ;

:v.r> | -- f
	rvirt 0? ( drop r.pop ; ) drop
	rn 0? ( drop -1 'rh +! rh -? ( 1 'rfail ! ) drop r.pop ; ) drop
	-1 'rn +!
	rn 'rkk lget rn 'rvv lget vpush 1 ;

:v.r@ | -- f
	rvirt 0? ( drop "|-|n|mov @0,[rsp]" vop ; ) drop
	rn 0? ( drop "|-|n|mov @0,[rsp]" vop ; ) drop
	rn 1- dup 'rkk lget swap 'rvv lget vpush 1 ;
:v./ "AH|d|A|cqo;idiv #0" vop ;
:v.<< "RK{0}||R|^RK||R|shl #1,$0&63^RN||R|shl #1,$0" vop ;
:v.>> "RK{0}||R|^RK||R|sar #1,$0&63^RN||R|sar #1,$0" vop ;
:v.>>> "RK{0}||R|^RK||R|shr #1,$0&63^RN||R|shr #1,$0" vop ;
:v.mod "AH|d|D|cqo;idiv #0" vop ;
:v./mod "AH|d|AD|cqo;idiv #0" vop ;
:v.*/ "AHH|d|A|imul #1;idiv #0" vop ;
:newa | -- ; a*b : the newest value goes to a , it is probably in rax
	vn 3 <? ( drop ; ) drop
	vn 3 - kv@ swap 1? ( 2drop ; ) drop
	vn 2 - kv@ swap 1? ( 3drop ; ) drop
	>=? ( drop ; ) drop
	2 1 vxchg ;

:v.*>> newa "AHK{0}|d|A|imul #1^AHK{1,63}|d|A|imul #1;shrd rax,rdx,$0^AHK{64}|d|D|imul #1^AHK{65,}|d|D|imul #1;sar rdx,$0-64^AHN|d|A|imul #1;shrd rax,rdx,$0;sar rdx,$0;and ecx,64;cmovne rax,rdx" vop ;
:v.<</ "AHN|d|A|cqo;shld rdx,rax,$0;shl rax,$0;idiv #1" vop ;
:v.sqrt "R||R|cvtsi2sd xmm0,#0;sqrtsd xmm0,xmm0;cvttsd2si #0,xmm0" vop ;
:v.clz [ clz ; ] "R||R|lzcnt #0,#0" un ;
:v.ctz [ ctz ; ] "R||R|tzcnt #0,#0" un ;
:v.min [ min ; ] "~Rr||R|cmp #1,#0;cmovg #1,#0" bin ;
:v.max [ max ; ] "~Rr||R|cmp #1,#0;cmovl #1,#0" bin ;

|:v.i2fp [ i2fp ; ] "R|c|R|mov r10,#0;push rcx;mov r11,r10;sar r11,63;xor r10,r11;sub r10,r11;shl r11,63;shr r11,32;bsr rcx,r10;xor ecx,63;shl r10,cl;shr r10,40;and r10d,8388607;neg rcx;add rcx,190;shl rcx,23;or r10,rcx;or r10,r11;pop rcx;mov r11d,0;test #0,#0;cmovz r10,r11;mov #0,r10" un ;
|:v.f2fp [ f2fp ; ] "R|c|R|mov r10,#0;push rcx;mov r11,r10;sar r11,63;xor r10,r11;sub r10,r11;shl r11,63;shr r11,32;bsr rcx,r10;xor ecx,63;shl r10,cl;shr r10,40;and r10d,8388607;neg rcx;add rcx,174;shl rcx,23;or r10,rcx;or r10,r11;pop rcx;mov r11d,0;test #0,#0;cmovz r10,r11;mov #0,r10" un ;
|:v.fp2i [ fp2i ; ] "R|c|R|mov r10,#0;push rcx;mov rcx,r10;mov r11d,r10d;and r11d,8388607;or r11d,8388608;shr rcx,23;and ecx,255;cmovz r11d,ecx;sub rcx,150;mov r10d,39;cmp rcx,r10;cmovg rcx,r10;mov r10,-63;cmp rcx,r10;cmovl rcx,r10;mov r10,r11;shl r10,cl;neg rcx;shr r11,cl;test rcx,rcx;cmovg r10,r11;pop rcx;mov r11,r10;neg r11;bt #0,31;cmovc r10,r11;mov #0,r10" un ;
|:v.fp2f [ fp2f ; ] "R|c|R|mov r10,#0;push rcx;mov rcx,r10;mov r11d,r10d;and r11d,8388607;or r11d,8388608;shr rcx,23;and ecx,255;cmovz r11d,ecx;sub rcx,134;mov r10d,39;cmp rcx,r10;cmovg rcx,r10;mov r10,-63;cmp rcx,r10;cmovl rcx,r10;mov r10,r11;shl r10,cl;neg rcx;shr r11,cl;test rcx,rcx;cmovg r10,r11;pop rcx;mov r11,r10;neg r11;bt #0,31;cmovc r10,r11;mov #0,r10" un ;

:v.i2fp [ i2fp ; ] "R||R|pxor xmm0,xmm0;cvtsi2ss xmm0,#0;movd r10d,xmm0;mov #0,r10" un ;
:v.f2fp [ f2fp ; ] "R||R|pxor xmm0,xmm0;cvtsi2ss xmm0,#0;mov r10,0x37800000;movd xmm1,r10d;mulss xmm0,xmm1;movd r10d,xmm0;mov #0,r10" un ;
:v.fp2i [ fp2i ; ] "R||R|mov r10,#0;movd xmm0,r10d;cvttss2si #0,xmm0" un ;
:v.fp2f [ fp2f ; ] "R||R|mov r10,#0;movd xmm0,r10d;mov r10,0x47800000;movd xmm1,r10d;mulss xmm0,xmm1;cvttss2si #0,xmm0" un ;

:v.>a "G|-|-|mov r14,#0" vop ;
:v.a> "|-|n|mov @0,r14" vop ;
:v.a+ "G|-|-|add r14,#0" vop ;
:v.a@ "|-|n|mov @0,qword[r14]" vop ;
:v.a! "V|-|-|mov qword[r14],#0" vop ;
:v.a@+ "|-|n|mov @0,qword[r14];add r14,8" vop ;
:v.a!+ "V|-|-|mov qword[r14],#0;add r14,8" vop ;
:v.ca@ "|-|n|movsx @0,byte[r14]" vop ;
:v.ca! "V|-|-|mov byte[r14],#0B" vop ;
:v.ca@+ "|-|n|movsx @0,byte[r14];add r14,1" vop ;
:v.ca!+ "V|-|-|mov byte[r14],#0B;add r14,1" vop ;
:v.da@ "|-|n|movsxd @0,dword[r14]" vop ;
:v.da! "V|-|-|mov dword[r14],#0D" vop ;
:v.da@+ "|-|n|movsxd @0,dword[r14];add r14,4" vop ;
:v.da!+ "V|-|-|mov dword[r14],#0D;add r14,4" vop ;
:v.>b "G|-|-|mov r15,#0" vop ;
:v.b> "|-|n|mov @0,r15" vop ;
:v.b+ "G|-|-|add r15,#0" vop ;
:v.b@ "|-|n|mov @0,qword[r15]" vop ;
:v.b! "V|-|-|mov qword[r15],#0" vop ;
:v.b@+ "|-|n|mov @0,qword[r15];add r15,8" vop ;
:v.b!+ "V|-|-|mov qword[r15],#0;add r15,8" vop ;
:v.cb@ "|-|n|movsx @0,byte[r15]" vop ;
:v.cb! "V|-|-|mov byte[r15],#0B" vop ;
:v.cb@+ "|-|n|movsx @0,byte[r15];add r15,1" vop ;
:v.cb!+ "V|-|-|mov byte[r15],#0B;add r15,1" vop ;
:v.db@ "|-|n|movsxd @0,dword[r15]" vop ;
:v.db! "V|-|-|mov dword[r15],#0D" vop ;
:v.db@+ "|-|n|movsxd @0,dword[r15];add r15,4" vop ;
:v.db!+ "V|-|-|mov dword[r15],#0D;add r15,4" vop ;
:v.ab[ r.flush "|-|-|push r14;push r15" vop ;
:v.]ba r.flush "|-|-|pop r15;pop r14" vop ;
:v.move "ISC|-|-|rep movsq" vop ;
:v.move> "ISC|-|-|lea rsi,[rsi+rcx*8-8];lea rdi,[rdi+rcx*8-8];std;rep movsq;cld" vop ;
:v.fill "IAC|-|-|rep stosq" vop ;
:v.cmove "ISC|-|-|rep movsb" vop ;
:v.cmove> "ISC|-|-|lea rsi,[rsi+rcx-1];lea rdi,[rdi+rcx-1];std;rep movsb;cld" vop ;
:v.cfill "IAC|-|-|rep stosb" vop ;
:v.dmove "ISC|-|-|rep movsd" vop ;
:v.dmove> "ISC|-|-|lea rsi,[rsi+rcx*4-4];lea rdi,[rdi+rcx*4-4];std;rep movsd;cld" vop ;
:v.dfill "IAC|-|-|rep stosd" vop ;
:v.mem "|-|n|mov @0,[FREE_MEM]" vop ;


|---------------------------------------------------------------
| CALL OF A FAST WORD : an op of the tape with inputs and outputs in fixed registers and
| the registers that the word writes as clobbers ( the live values avoid them )
|---------------------------------------------------------------
#cst #cs #cw #cni #cno

:crow,c | c --
	'crow crowp + c! 1 'crowp +! ;

:crow,s | "str" --
	( c@+ 1? crow,c ) 2drop ;

:crow,h | n -- ; hex without leading zeros
	dup 4 >> 1? ( dup crow,h ) drop
	15 and "0123456789ABCDEF" + c@ crow,c ;

:reg>cl | r -- c
	"ACDBSIEFOPJL" + c@ ;

:v.call | -- f
	vtk vtkv dup wsigs lget 'cs !
	cs 24 >> 1 and 0? ( 2drop 0 ; ) drop
	'cw !
	crowp 'cst !
	cs 16 >> 15 and 'cni !
	cs 20 >> 15 and 'cno !
	cni ( 1? 1- dup 2 << 32 + cs swap >> 15 and reg>cl crow,c ) drop
	$7c crow,c $7c crow,c
	cno 0? ( $2d crow,c ) drop
	cno ( 1? 1- dup 'argr lget reg>cl crow,c ) drop
	$7c crow,c
	"callf w" crow,s cw crow,h 0 crow,c
	cst 'crow + vop drop
	nt 1- op@ 'rec ! f.mask rf@ cs $ffff and or f.mask rf!
	1 f.call rf!
	cs $ffff and wmask or 'wmask !
	1 'ircall +! 1 ;

|---------------------------------------------------------------
| << with a constant 1 2 3 on a value: scaled cell , no code until it is used
|---------------------------------------------------------------
:sh13? | n -- f
	1 3 in? ( drop 1 ; ) drop 0 ;

:v.shlx | -- f
	peek2
	bk 2 eq? ak 0 eq? and bv sh13? and 1? ( drop
		vpop 2drop vpop nip bv 32 << or 8 swap vpush 1 ; ) drop
	vs.matall v.<< ;

|---------------------------------------------------------------
| SYS0..SYS5 , LOADLIB , GETPROC as ops of the tape: the arguments go to the registers of the
| call ( no flush to the stack ). Linux: rdi rsi rdx rcx r8 . Windows ( sysw = 1 ): rcx rdx r8 r9
| the function is rax or a variable ; all the registers are written and the callbacks need the
| data stack above the frame ( the op is a call )
|---------------------------------------------------------------
##sysw 0			| 1 = SYS/LOADLIB/GETPROC as ops also in Windows ( not tested by the author )
#fvar #fvv #nsa

:sysn | -- n
	vtk $ff and t.sys0 - ;

:oss | win other -- x ; by the target
	osgen 0? ( 2drop ; ) drop nip ;

:fv | x0 x1 -- x ; x1 if the function is a variable
	fvar 1? ( drop nip ; ) 2drop ;

:osmax | -- n ; arguments of the SYS in registers ( with the function the op has at most 6 inputs )
	4 5 oss ;

:libops? | -- f
	sysw 1 oss ;

:sysops? | -- f
	sysn osmax >? ( drop 0 ; ) drop libops? ;

::vs.sysok | tok -- f ; this SYS/LOADLIB/GETPROC token is an op of the tape
	$ff and
	t.loadlib <? ( drop 0 ; )
	t.sys0 <? ( drop libops? ; )
	t.sys0 - osmax >? ( drop 0 ; ) drop libops? ;

:sys.cls | k -- c ; class of the argument k
	"CDEF" "ISDCEF" oss + c@ ;

:sysfin | -- f
	nt 1- op@ 'rec ! f.mask rf@ sysclob or f.mask rf! 1 f.call rf!
	sysclob vs.clob 1 ;

:v.sysop | -- f
	sysops? 0? ( drop v.sys ; ) drop
	0 vtop 'fvv ! 4 eq? 'fvar !
	fvar 1? ( 3 fvv vn 1- kv! ) drop
	crowp 'cst !
	sysn 'nsa !
	0 ( nsa <? dup sys.cls crow,c 1+ ) drop
	$41 $4d fv crow,c
	$7c crow,c $7c crow,c $41 crow,c $7c crow,c
	"mov r12,rsp;and rsp,-16;" crow,s
	"sub rsp,32;call " "call " oss crow,s
	"rax" "qword[#0]" fv crow,s
	";mov rsp,r12" crow,s 0 crow,c
	cst 'crow + vop drop
	sysfin ;

:v.loadlib | -- f
	libops? 0? ( drop 0 ; ) drop
	"B||A|cinvoke64 LoadLibraryA,rbx" "I||A|mov rsi,2;acall dlopen" oss vop drop sysfin ;

:v.getproc | -- f
	libops? 0? ( drop 0 ; ) drop
	"BS||A|cinvoke64 GetProcAddress,rbx,rsi" "IS||A|acall dlsym" oss vop drop sysfin ;

|--- ?? ( S nip ) and ?? ( drop S ) : the top changes to S if the condition holds , with no jump
| S is on the top : a register or memory as it is ( class H ) , a constant or an address in a register
:c.z "RH||R|test #1,#1;cmovz #1,#0" vop drop ;
:c.nz "RH||R|test #1,#1;cmovnz #1,#0" vop drop ;
:c.pos "RH||R|test #1,#1;cmovns #1,#0" vop drop ;
:c.neg "RH||R|test #1,#1;cmovs #1,#0" vop drop ;
:c.lt "RGH||R|cmp #2,#1;cmovl #2,#0" vop drop ;
:c.gt "RGH||R|cmp #2,#1;cmovg #2,#0" vop drop ;
:c.eq "RGH||R|cmp #2,#1;cmove #2,#0" vop drop ;
:c.ge "RGH||R|cmp #2,#1;cmovge #2,#0" vop drop ;
:c.le "RGH||R|cmp #2,#1;cmovle #2,#0" vop drop ;
:c.ne "RGH||R|cmp #2,#1;cmovne #2,#0" vop drop ;
:c.and "RGH||R|test #2,#1;cmovnz #2,#0" vop drop ;
:c.nand "RGH||R|test #2,#1;cmovz #2,#0" vop drop ;

#cselv 'c.z 'c.nz 'c.pos 'c.neg 'c.lt 'c.gt 'c.eq 'c.ge 'c.le 'c.ne 'c.and 'c.nand

::vs.cpick | d -- ; a copy of the cell at the depth d
	vs.matall vtop vpush ;

::vs.csel | cond -- ; cond : the token of the condition , 13..24
	t.0? - 3 << 'cselv + @ ex ;

#vw
'v.l0 'v.l1 'v.call 'v.l3 'v.l4 'v.l3 'v.l6 		| .lits .lit .word .wadr .var .vadr .str
'v.no 'v.nop 'v.close 'v.no 'v.no 'v.ex 'v.z 'v.nz 'v.pos 'v.negq 		| ; ( ) [ ] EX 0? 1? +? -?
'v.lt 'v.gt 'v.eq 'v.ge 'v.le 'v.ne 'v.andq 'v.nandq 'v.in 		| <? >? =? >=? <=? <>? AND? NAND? IN?
'v.dup 'v.drop 'v.over 'v.pick2 'v.pick3 'v.pick4 'v.swap 'v.nip 		| DUP DROP OVER PICK2 PICK3 PICK4 SWAP NIP
'v.rot 'v.-rot 'v.2dup 'v.2drop 'v.3drop 'v.4drop 'v.2over 'v.2swap 		| ROT -ROT 2DUP 2DROP 3DROP 4DROP 2OVER 2SWAP
'v.>r 'v.r> 'v.r@ 'v.and 'v.or 'v.xor 'v.nand 'v.add 'v.sub 'v.mul 'v./ 'v.shlx 'v.>> 'v.>>> 		| >R R> R@ AND OR XOR NAND + - * / << >> >>>
'v.mod 'v./mod 'v.*/ 'v.*>> 'v.<</ 'v.not 'v.neg 'v.abs 'v.sqrt 'v.clz 'v.ctz 'v.min 'v.max 'v.i2fp 'v.f2fp 'v.fp2i 'v.fp2f 		| MOD /MOD */ *>> <</ NOT NEG ABS SQRT CLZ CTZ MIN MAX I2FP F2FP FP2I FP2F
'v.fq 'v.fb 'v.fw 'v.fd 'v.fp8 'v.fp1 'v.fp2 'v.fp4 		| @ C@ W@ D@ @+ C@+ W@+ D@+
'v.st8 'v.st1 'v.st2 'v.st4 'v.sp8 'v.sp1 'v.sp2 'v.sp4 		| ! C! W! D! !+ C!+ W!+ D!+
'v.ad8 'v.ad1 'v.ad2 'v.ad4 		| +! C+! W+! D+!
'v.>a 'v.a> 'v.a+ 'v.a@ 'v.a! 'v.a@+ 'v.a!+ 'v.ca@ 'v.ca! 'v.ca@+ 'v.ca!+ 'v.da@ 'v.da! 'v.da@+ 'v.da!+ 		| >A A> A+ A@ A! A@+ A!+ CA@ CA! CA@+ CA!+ DA@ DA! DA@+ DA!+
'v.>b 'v.b> 'v.b+ 'v.b@ 'v.b! 'v.b@+ 'v.b!+ 'v.cb@ 'v.cb! 'v.cb@+ 'v.cb!+ 'v.db@ 'v.db! 'v.db@+ 'v.db!+ 		| >B B> B+ B@ B! B@+ B!+ CB@ CB! CB@+ CB!+ DB@ DB! DB@+ DB!+
'v.ab[ 'v.]ba 		| AB[ ]BA
'v.move 'v.move> 'v.fill 'v.cmove 'v.cmove> 'v.cfill 'v.dmove 'v.dmove> 'v.dfill 		| MOVE MOVE> FILL CMOVE CMOVE> CFILL DMOVE DMOVE> DFILL
'v.mem 'v.loadlib 'v.getproc 		| MEM LOADLIB GETPROC
'v.sysop 'v.sysop 'v.sysop 'v.sysop 'v.sysop 'v.sysop 'v.sysop 'v.sysop 'v.sysop 'v.sysop 'v.sysop 		| SYS0 SYS1 SYS2 SYS3 SYS4 SYS5 SYS6 SYS7 SYS8 SYS9 SYS10

::vs.handled? | i -- f ; the base word i has a handler
	7 + 'vw lget 'v.no <>? ( drop 1 ; ) drop 0 ;

|--- V is full: normalize, but the constants and labels of the top 3 cells stay as such
| ( the value is also stored by vs.norm, so the cell and its place in memory agree )
#kks * 24
#kvs * 24

:ksave | d --
	0 over 'kks lset
	vn >=? ( drop ; )
	dup vix kv@ 		| d k v
	pick2 'kvs lset swap 'kks lset ;

:krest | d --
	dup 'kks lget 2 <? ( 2drop ; ) 3 >? ( 2drop ; )
	over need 			| d k
	over 'kvs lget		| d k v
	rot vix kv! ;

:vs.over | --
	0 ( 3 <? dup ksave 1+ ) drop
	vs.norm
	0 ( 3 <? dup krest 1+ ) drop ;

::vs.tok | tok -- f
	'r.exit 'xrexit !
	vn 12 >? ( vs.over ) drop | 8
	nt 250 >? ( vs.over ) drop
	nid 200 >? ( vs.over ) drop
	dup tp.scaled tk? 0? ( vs.mat8 ) drop
	dup tp.scaled tp.offset or tk? 0? ( vs.mat9 ) drop
	dup 'vtk ! $ff and 'vw lget ex ;
