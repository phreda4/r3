| r3ir - forward symbolic pass -> tape of ops -> trivial allocator ( all the values in memory )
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

|---------------------------------------------------------------
| CELLS
|---------------------------------------------------------------
#amode 0			| 1 = the block was allocated in registers ( lreg ) , 0 = the values are in their homes
#lreg * 4096			| register of each value ( -1 = none )

#vk * 256			| kind
#vv * 256			| value
#vn 0				| cells in V
#ve 0				| entry cells used
#hv 0				| 1 = there may be VAR cells
#nid 0				| ids of the values of the block
#ni1 0
#nt 0				| ops in the tape
##jt 0				| label of the jump of the condition ( set by the caller )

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
#min 1				| cells of the entry window ( in registers ) of the block
#rin 0 0 0 0 0 0 0 0		| registers of the entry window ( top first )
#wmask 0			| registers that the word writes ( for its signature )
#spb 1				| first cell above rbp of the frame of the spills of the block
#nspill 0			| slots of the frame
#crowp 0			| used bytes of the rows of the calls to the words
#crow * 8192
#eid 0 0 0 0 0 0 0 0		| id of each entry value
#pin * 4096			| register+1 where an entry value arrives ( 0 = none )

:pinval | j -- v ; register+1 where the entry j arrives ( 0 = the allocator decides )
	adapt 1? ( 2drop 0 ; ) drop
	3 << 'rin + @ 1+ ;

:nextent | -- k v
	ve min <? ( drop
		nid 'ni1 !
		ve pinval ni1 3 << 'pin + !
		ni1 ve 3 << 'eid + !
		1 've +! 1 'nid +!
		0 ni1 ; ) drop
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

:vtop | d -- k v
	dup need vn 1- swap - kv@ ;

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
	"qword[rbp" ,s min swap - 3 << ,off "]" ,s ;

:,stg | k -- ; scratch cell k of the data stack, above the frame of the spills ( only in the tail of a block )
	"qword[rbp+" ,s spb nspill + 1+ + 3 << ,d "]" ,s ;

:,cte | v --
	dup 32 << 32 >> <>? ( "$" ,s ,h ; ) ,d ;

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
	2 =? ( drop ,cte ; )
	4 =? ( drop "qword[" ,s ,lbl "]" ,s ; )
	5 =? ( drop ,stg ; )
	7 =? ( drop ,slot ; )
	drop ,lbl ;

:,srcn | k v -- ; a cell of V ( VAL = its register )
	swap 0? ( drop 3 << 'lreg + @ ,reg ; )
	swap ,opn ;

:imm32? | v -- f
	dup 32 << 32 >> eq? ;

:immw | v w -- v'
	8 =? ( drop ; ) 4 =? ( drop $ffffffff and ; ) 2 =? ( drop $ffff and ; ) drop $ff and ;

|---------------------------------------------------------------
| SIZE of the block
:nreset | --
	0 ( nid <? 0 over 3 << 'pin + ! 1+ ) drop
	0 'vn ! 0 've ! 0 'hv ! 0 'nid ! 0 'nt ! 0 'amode ! 0 'crowp ! ;

#ik * 64	| input cells ( 0 = top )
#iv * 64
#ni 0
#tcl * 16	| class of each input ( deepest first )
#tlo * 128
#thi * 128
#rp #pc #rclob #rout #rtpl #rcomm
#tx #ty #ti #tc #tkk #tvv #pii #pi #nw #tp #no #po
#orr * 64

:ik@ 3 << 'ik + @ ;
:iv@ 3 << 'iv + @ ;
:iset | k v i --
	3 << >a a> 'iv + ! a> 'ik + ! ;

:cls | i -- c
	ni 1- swap - 'tcl + c@ ;
:clo | i -- v
	ni 1- swap - 3 << 'tlo + @ ;
:chi | i -- v
	ni 1- swap - 3 << 'thi + @ ;

|--- parse a row
:pbrace | -- ; pc is at {
	1 'pc +! pc str>nro swap 'pc !
	dup ni 3 << 'tlo + ! ni 3 << 'thi + !
	pc c@ $2c <>? ( drop 1 'pc +! ; ) drop
	1 'pc +!
	pc c@ $7d =? ( drop 99999999 ni 3 << 'thi + ! 1 'pc +! ; ) drop
	pc str>nro swap 'pc ! ni 3 << 'thi + !
	1 'pc +! ;

:pcl1 | -- ; one class
	pc c@ ni 'tcl + c!
	-99999999 ni 3 << 'tlo + !
	99999999 ni 3 << 'thi + !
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

:nextrow | --
	rtpl ( c@+ 1? $5e =? ( drop 'rp ! ; ) drop ) drop 1- 'rp ! ;

|--- the row fits ?
:guard? | i -- f
	dup ik@ 2 <>? ( 2drop 0 ; ) drop
	dup iv@ 'tvv !
	dup clo tvv >? ( 2drop 0 ; ) drop
	chi tvv <? ( drop 0 ; ) drop 1 ;

:rowok? | -- f
	0 ( ni <?
		dup cls $4b =? ( over guard? 0? ( 3drop 0 ; ) drop ) drop
		1+ ) drop 1 ;


|--- template
:,narrow | i w --
	'nw ! 'ti !
	ti ik@ 0 =? ( drop ti iv@ nw ,regw ; )
	drop ti iv@ nw immw ,d ;

:ph# | --
	tp c@ $30 - 'pi ! 1 'tp +!
	tp c@ $42 =? ( drop 1 'tp +! pi 1 ,narrow ; )
	$57 =? ( drop 1 'tp +! pi 2 ,narrow ; )
	$44 =? ( drop 1 'tp +! pi 4 ,narrow ; )
	drop pi ik@ pi iv@ ,opn ;

:skipn | --
	tp str>nro drop 'tp ! ;
:skipsfx | --
	tp c@ $26 =? ( drop 1 'tp +! skipn ; )
	$2b =? ( drop skipn ; ) $2d =? ( drop skipn ; ) drop ;

:ph$ | --
	tp c@ $30 - 'pi ! 1 'tp +!
	pi ik@ 0 =? ( drop "cl" ,s skipsfx ; ) drop
	pi iv@
	tp c@ $2d =? ( drop tp str>nro swap 'tp ! + ,d ; )
	$2b =? ( drop tp str>nro swap 'tp ! + ,d ; )
	$26 =? ( drop 1 'tp +! tp str>nro swap 'tp ! and ,d ; )
	drop ,d ;

:ph% | --
	tp c@ $30 - 'pi ! 1 'tp +!
	pi 3 << 'orr + @ ,reg ;

:tpl1 | -- f
	tp c@ 0? ( ; ) $5e =? ( drop 0 ; )
	1 'tp +!
	$3b =? ( drop ie opt.ins ib 1 ; )
	$23 =? ( drop ph# 1 ; )
	$24 =? ( drop ph$ 1 ; )
	$25 =? ( drop ph% 1 ; )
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

:ins1 | "text" --
	ib ,s ie opt.ins ;

#tape * 196608
#rec 0
#mm 0
#ldrow 0

:op@ | i -- adr
	384 * 'tape + ;
:rf! | v n --
	3 << rec + ! ;
:rf@ | n -- v
	3 << rec + @ ;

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

:t.out1 | c --
	$2d =? ( drop ; )
	dup no f.ocl + rf!
	dup cl>reg +? ( dup 1 swap << mm or 'mm ! ) drop
	drop
	nid no f.oid + rf!
	0 nid vpush
	1 'nid +! 1 'no +! ;

:t.outs | -- ; ids for the outputs of the row, pushed to V
	0 'no ! rout 'po !
	( po c@ 1? $7c <>? drop po c@ t.out1 1 'po +! ) drop ;

| a load op: mov reg,cell  ( input class Z , output n ) -> id of the new value
:t.ld | k v -- id
	nt op@ 'rec ! 1 'nt +!
	"Z||n|mov %0,#0" 'ldrow !
	2dup 0 eq? swap 2 eq? and 1? ( "Z||n|xor %0,%0" 'ldrow ! ) drop
	4 rf! 3 rf!
	ldrow f.row rf!
	1 f.ni rf! 1 f.no rf!
	0 f.mask rf! $5a f.icl rf! $6e f.ocl rf! 0 f.call rf!
	nid dup f.oid rf! 1 'nid +! ;

| the input of class c with the cell k v needs a register ?
#cv #ck
:ldneed | c k v -- f
	'cv ! 'ck ! $df and
	$52 =? ( drop ck 0 <>? ( drop 1 ; ) drop 0 ; )
	$48 =? ( drop ck 2 =? ( drop 1 ; ) 3 =? ( drop 1 ; ) drop 0 ; )
	$47 =? ( drop ck 3 =? ( drop 1 ; ) 2 =? ( drop cv imm32? 0? ( drop 1 ; ) drop 0 ; ) drop 0 ; )
	$56 =? ( drop ck 0 =? ( drop 0 ; ) 2 =? ( drop cv imm32? 0? ( drop 1 ; ) drop 0 ; ) drop 1 ; )
	$4d =? ( drop ck 0 =? ( drop 0 ; ) 3 =? ( drop 0 ; ) 2 =? ( drop cv imm32? 0? ( drop 1 ; ) drop 0 ; ) drop 1 ; )
	drop 0 ;

#ci2
:canon1 | i --
	'ci2 !
	ci2 cls ci2 ik@ ci2 iv@ ldneed 0? ( drop ; ) drop
	ci2 ik@ ci2 iv@ t.ld 'tx !
	0 tx ci2 iset ;

:t.canon | -- ; every input that needs a register is a VAL ( load op )
	0 ( ni <? dup canon1 1+ ) drop ;

:t.meta | -- ; mask of the registers and classes of the inputs
	0 ( ni <?
		dup cls 'tc !
		tc over f.icl + rf!
		tc cl>reg +? ( dup 1 swap << mm or 'mm ! ) drop
		tc $df and $4e =? ( over ik@ 2 <>? ( mm 2 or 'mm ! ) drop ) drop
		1+ ) drop
	mm f.mask rf! wmask mm or 'wmask ! ;

:t.rec | -- ; record the row at rp with the inputs ik/iv ( ni )
	t.canon
	nt op@ 'rec ! 1 'nt +!
	clobmask 'mm !
	rp f.row rf!  ni f.ni rf!  0 f.call rf!
	0 ( ni <?
		dup ik@ over 1 << 3 + rf!
		dup iv@ over 1 << 4 + rf!
		1+ ) drop
	t.outs no f.no rf!
	t.meta ;

|---------------------------------------------------------------
| ENTRIES OF THE RECORD
|---------------------------------------------------------------
:t.in | -- ; the inputs of the record to ik/iv
	0 ( ni <?
		dup 1 << 3 + rf@ over 1 << 4 + rf@ pick2 iset
		1+ ) drop ;




|---------------------------------------------------------------
| PASS 2b : backward allocator for the straight block
| each value gets its register at its last use ( the scan goes from the end of the block
| to the start ). The registers that an op uses by class ( A C D S I ) or destroys ( clobbers )
| are forbidden for the values that live across it. An input R takes the register of the output R.
| if there is no register for a value, the block uses the trivial allocator ( homes ).
|---------------------------------------------------------------
#keepid -1		| id of the value that goes to rcx ( EX )
#ldef * 4096
#lend * 4096
#rbusy * 128
#apool ( 3 6 7 11 10 4 5 1 2 0 )		| rbx r8 r9 r13 r12 rsi rdi rcx rdx rax
#afail 0
#af 0 #af0 0 #aid 0 #au 0 #adef 0 #ai 0 #bk 0 #bm 0 #om 0 #oid 0
#p1 0 #p2 0 #ep 0 #dd 0 #did 0 #dr 0 #ou 0 #ok 0 #cu2 0 #cid 0 #cn 0 #rk2 0 #rr 0 #ad2 0
#sid 0 #sr 0 #perm 0 #used 0 #taken 0 #farg 0 0 0 0 0 0 0 0
#onf 0 #maxw 3 #failv -1 #nl 0 #sv2 0 #sslot 0 #sk2 0 #nt2 0 #rec2 0 #cps 0 #cpd 0 #vid 0 #vv2 0 #vbest 0 #ci3 0 #nd 0 #dlt 0
#ltmp * 512		| 1 = value created by the spill code ( it is not spilled again )
#tape2 * 196608
#argr 0 3 4 5 6 7 0 0		| registers of the arguments and results of the fast words

:lget | id 'arr -- v
	swap 3 << + @ ;
:lset | v id 'arr --
	swap 3 << + ! ;
:lreg@ | id -- r
	'lreg lget ;
:lreg! | r id --
	'lreg lset ;

:tf@ | n k -- v ; field n of the op k
	384 * 'tape + swap 3 << + @ ;
:opmask | j -- m
	f.mask swap tf@ ;
:ink | i k -- kind
	swap 1 << 3 + swap tf@ ;
:inv | i k -- v
	swap 1 << 4 + swap tf@ ;
:inid | i k -- id|-1
	over over ink 0? ( drop inv ; ) drop 2drop -1 ;
:incl | i k -- c
	swap f.icl + swap tf@ ;
:oucl | j k -- c
	swap f.ocl + swap tf@ ;
:ouid | j k -- id
	swap f.oid + swap tf@ ;

|--- intervals
:scan1 | k --
	'bk !
	0 ( f.no bk tf@ <?
		bk over bk ouid 'ldef lset
		1+ ) drop
	0 ( f.ni bk tf@ <?
		dup bk ink 0? ( bk pick2 bk inv 'lend lset ) drop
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
	0 ( 12 <? dup 3 << 'rbusy + @ +? ( 1 pick2 << bm or 'bm ! ) drop 1+ ) drop
	bm ;

:defreg | id d -- r ; fixed register of the class of the output id of the op d
	'dd ! 'did ! -1 'dr !
	dd -1 =? ( drop did 3 << 'pin + @ 1- ; ) drop
	0 ( f.no dd tf@ <?
		dup dd ouid did =? ( over dd oucl cl>reg 'dr ! ) drop
		1+ ) drop
	dr ;

:ownuse | id u -- m ; fixed registers of the inputs of the op u that are this value ( 0 if it is also an input of another class )
	'ou ! 'oid ! 0 'om ! 0 'onf !
	0 ( f.ni ou tf@ <?
		dup ou inid oid =? ( over ou incl cl>reg +? ( dup 1 swap << om or 'om ! ) -? ( 1 'onf ! ) drop ) drop
		1+ ) drop
	onf 1? ( drop 0 ; ) drop
	om ;

:defex | m r -- m'
	+? ( 1 swap << not and ; ) drop ;

:calcF | id u --
	'au ! dup 'aid ! 'ldef lget 'adef !
	0 'af !
	adef 1+ ( au <? dup opmask af or 'af ! 1+ ) drop
	busymask af or 'af !
	au nt <? ( aid au ownuse 'om ! au opmask om not and af or 'af ! ) drop
	adef 0 >=? ( adef opmask aid adef defreg defex af or 'af ! ) drop
	perm af or 'af ! ;

:outmask | k -- m
	'ok ! 0 'bm !
	0 ( f.no ok tf@ <?
		dup ok ouid lreg@ +? ( dup 1 swap << bm or 'bm ! ) drop
		1+ ) drop
	bm ;

|--- choose
:okr? | r -- f
	1 swap << af and 0? ( drop 1 ; ) drop 0 ;

:p.try | r -- r|-1
	+? ( dup okr? 1? ( drop ; ) drop ) drop -1 ;

:poolscan | -- r|-1
	0 ( 10 <? dup 'apool + c@ dup okr? 1? ( drop nip ; ) drop drop 1+ ) drop -1 ;

:cntuse | id u -- n
	'cu2 ! 'cid ! 0 'cn !
	0 ( f.ni cu2 tf@ <? dup cu2 inid cid =? ( 1 'cn +! ) drop 1+ ) drop
	cn ;

:rregout | k -- r ; register of the first output R
	'rk2 ! -1 'rr !
	0 ( f.no rk2 tf@ <?
		dup rk2 oucl $52 =? ( rr -1 =? ( pick2 rk2 ouid lreg@ 'rr ! ) drop ) drop
		1+ ) drop
	rr ;

:firstR | k -- i ; first input ( from the top ) of class R
	'rk2 ! -1 'rr !
	0 ( f.ni rk2 tf@ <?
		dup rk2 incl $52 =? ( rr -1 =? ( pick2 'rr ! ) drop ) drop
		1+ ) drop
	rr ;

:setreg | r id --
	'sid ! 'sr ! sr sid lreg! sid sr 3 << 'rbusy + ! 1 sr << wmask or 'wmask ! ;

:rel | id --
	lreg@ +? ( -1 swap 3 << 'rbusy + ! ; ) drop ;

| the register of the output R is also the one of the input R that dies here
:inpl | -- r
	ai au incl $52 <>? ( drop -1 ; ) drop
	au firstR ai <>? ( drop -1 ; ) drop
	aid au cntuse 1 <>? ( drop -1 ; ) drop
	au rregout
	+? ( dup 1 swap << af0 and 0? ( drop ; ) drop drop -1 ; ) drop -1 ;

:spillable? | id -- f
	dup 'ltmp + c@ 1? ( 2drop 0 ; ) drop
	dup 'lend lget swap 'ldef lget >? ( drop 1 ; ) drop 0 ;

:vc1 | r --
	3 << 'rbusy + @ 'vid !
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

:fixout | k -- m ; registers of the outputs of fixed class of the op k
	'ok ! 0 'bm !
	0 ( f.no ok tf@ <? dup ok oucl cl>reg +? ( dup 1 swap << bm or 'bm ! ) drop 1+ ) drop
	bm ;

:asguse | id u i -- ; the last use of the value
	'ai ! 'au ! 'aid !
	aid au calcF
	af 'af0 !
	au outmask aid au ownuse au fixout and not and af or 'af !		| the outputs , except a fixed register that is input and output
	ai au incl cl>reg 'p1 !
	aid adef defreg 'p2 !
	inpl -1 =? ( drop p1 p.try -1 =? ( drop p2 p.try -1 =? ( drop poolscan ) ) )
	-1 =? ( drop afl ; )
	aid setreg ;

:asgdead | id d -- ; an output that nobody uses
	'ad2 ! 'aid !
	aid ad2 calcF
	aid adef defreg 'p2 !
	p2 +? ( 1 p2 << not af and 'af ! ) drop		| its own register of definition is allowed: nobody reads it
	p2 p.try -1 =? ( drop poolscan )
	-1 =? ( drop afl ; )
	aid setreg ;

:asgend | id pref -- ; a value that goes out of the block
	'p1 ! 'aid !
	aid lreg@ +? ( drop ; ) drop
	aid nt calcF
	aid adef defreg 'p2 !
	p1 p.try -1 =? ( drop p2 p.try -1 =? ( drop poolscan ) )
	-1 =? ( drop afl ; )
	aid setreg ;

:endcell | i pref --
	'ep ! kv@ swap 0 <>? ( 2drop ; ) drop ep asgend ;

#tdef 0			| 1 = the target state is known
#tm 1			| window of the target state
#tr 0 0 0 0 0 0 0 0	| registers of the window ( top first )
#tlab -1		| label whose state is defined by this exit

:prefp | p -- r ; register that the position p ( from the top ) has in the target state
	tdef 0? ( 2drop -1 ; ) drop
	tm >=? ( drop -1 ; )
	3 << 'tr + @ ;

:endcell2 | i --
	dup vn 1- swap - prefp endcell ;

:endassign | --
	keepid +? ( dup 1 asgend ) drop
	vn 0? ( drop ; ) drop
	0 ( vn <? dup endcell2 1+ ) drop ;

:in.back | i --
	dup bk inid 'oid !
	oid -? ( 2drop ; ) drop
	oid lreg@ +? ( 2drop ; ) drop
	oid bk rot asguse ;

:op.back | k --
	'bk !
	0 ( f.no bk tf@ <?
		dup bk ouid 'oid !
		oid lreg@ -? ( oid bk asgdead ) drop
		1+ ) drop
	0 ( f.no bk tf@ <? dup bk ouid rel 1+ ) drop
	0 ( f.ni bk tf@ <? dup in.back 1+ ) drop ;

:t2@ | n k -- v
	384 * 'tape2 + swap 3 << + @ ;
:t2! | v n k --
	384 * 'tape2 + swap 3 << + ! ;
:r2! | v n -- ; field n of the record that is built at the end of tape2
	3 << rec2 + ! ;

:slotoff | s -- bytes ; place of the slot s above rbp
	spb + 3 << ;

:n.ld | slot id -- ; reload : id = qword[rbp+slot]
	'nd !
	nt2 384 * 'tape2 + 'rec2 !
	"K||n|mov %0,qword[rbp+$0]" f.row r2!
	1 f.ni r2! 1 f.no r2!
	2 3 r2! slotoff 4 r2!
	nd f.oid r2!
	0 f.mask r2! $4b f.icl r2! $6e f.ocl r2! 0 f.call r2!
	1 'nt2 +! ;

:n.st | slot id -- ; store : qword[rbp+slot] = id
	'nd !
	nt2 384 * 'tape2 + 'rec2 !
	"rK||-|mov qword[rbp+$0],#1" f.row r2!
	2 f.ni r2! 0 f.no r2!
	2 3 r2! slotoff 4 r2!
	0 5 r2! nd 6 r2!
	0 f.mask r2! $4b f.icl r2! $72 23 r2! 0 f.call r2!
	1 'nt2 +! ;

:cp.op | k -- ; copy the op k of the tape to the end of tape2
	op@ 'cps !
	nt2 384 * 'tape2 + 'cpd !
	0 ( 48 <? dup 3 << dup cps + @ swap cpd + ! 1+ ) drop
	1 'nt2 +! ;

:nl.get | -- id ; the value reloaded ( created the first time )
	nl -? ( nid 'nl ! 1 'nid +! 1 nl 'ltmp + c! sslot nl n.ld ) drop nl ;

:patch.in | i -- ; the inputs of the copy that are the spilled value use the reload
	dup 1 << 3 + nt2 1- t2@ 0 <>? ( 2drop ; ) drop
	dup 1 << 4 + nt2 1- t2@ sv2 <>? ( 2drop ; ) drop
	nl swap 1 << 4 + nt2 1- t2! ;

:spill.op | k --
	'sk2 !
	-1 'nl !
	sv2 sk2 cntuse 1? ( nl.get drop ) drop
	sk2 cp.op
	nl +? ( 0 ( f.ni sk2 tf@ <? dup patch.in 1+ ) drop ) drop
	0 ( f.no sk2 tf@ <? dup sk2 ouid sv2 =? ( sslot sv2 n.st ) drop 1+ ) drop ;

:tmax | -- n ; cells of the window of the exit ( the label that is not defined yet has at most maxw )
	tdef 1? ( drop tm ; ) drop maxw ;

:spill.cell | i -- ; a cell that goes out of the block: in the window takes the reload , in the memory part it stays in its slot
	dup 'ci3 ! kv@ swap 0 <>? ( 2drop ; ) drop
	sv2 <>? ( drop ; ) drop
	ci3 vn 1- swap - tmax >=? ( drop 7 sslot ci3 kv! ; ) drop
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
	0 ( nt2 48 * <? dup 3 << dup 'tape2 + @ swap 'tape + ! 1+ ) drop
	nt2 'nt ! ;

:alloc.try | -- f
	0 'afail ! -1 'failv ! 0 'perm !
	passA
	0 ( 12 <? -1 over 3 << 'rbusy + ! 1+ ) drop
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
| PASS 2b : emission with the registers
|---------------------------------------------------------------
#oreg #rin #ri #rc #rk #rv #lr #lk #lv #cj #cf #cl2

:ldx | r k v -- ; mov reg,cell ( nothing if the value is already there )
	'lv ! 'lk ! 'lr !
	lk 0? ( lv lreg@ lr =? ( drop drop ; ) drop ) drop
	lk 2 eq? lv 0 eq? and flg 0 eq? and 1? ( drop
		ib "xor " ,s lr dup ,reg "," ,s ,reg ie opt.ins ; ) drop
	ib "mov " ,s lr ,reg "," ,s lk lv ,srcn ie opt.ins ;

:toF | i f --
	'ty ! 'ti !
	ty ti ik@ ti iv@ ldx
	0 ty ti iset ;

:chkrin | i --
	dup cls $52 <>? ( 2drop ; ) drop
	rin -1 <>? ( 2drop ; ) drop
	'rin ! ;

:calcrin | --
	-1 'rin !
	0 ( ni <? dup chkrin 1+ ) drop
	-1 'oreg !
	0 ( no <? dup f.ocl + rf@ $52 =? ( oreg -1 =? ( pick2 f.oid + rf@ lreg@ 'oreg ! ) drop ) drop 1+ ) drop ;

:rtg | i -- r ; target register of an input R
	rin =? ( drop oreg -? ( drop 9 ) ; ) drop
	oreg -? ( drop 8 ; ) drop 9 ;

:resolve2 | i --
	dup 'ri ! cls 'rc ! ri ik@ 'rk ! ri iv@ 'rv !
	rc cl>reg +? ( ri swap toF ; ) drop
	rc $df and
	$4e =? ( drop rk 2 =? ( drop ; ) drop ri 1 toF ; )
	$52 =? ( drop rc $72 =? ( drop 0 rv lreg@ ri iset ; ) drop ri ri rtg toF ; )
	drop
	rk 0 =? ( drop 0 rv lreg@ ri iset ; ) drop ;

:o2.one | j --
	dup f.ocl + rf@ cl>reg
	-? ( drop dup f.oid + rf@ lreg@ )
	over 3 << 'orr + !
	drop ;

:o2.copy | j --
	'cj ! cj f.ocl + rf@ cl>reg 'cf !
	cf -? ( drop ; ) drop
	cj f.oid + rf@ lreg@ 'cl2 !
	cl2 cf =? ( drop ; ) drop
	ib "mov " ,s cl2 ,reg "," ,s cf ,reg ie opt.ins ;

:callop? | -- f ; a call in a block with slots
	nspill 0? ( drop 0 ; ) drop
	f.call rf@ ;

:bump.up | --
	callop? 1? ( ib "add rbp," ,s spb nspill + 3 << ,d ie opt.ins ) drop ;
:bump.dn | --
	callop? 1? ( ib "sub rbp," ,s spb nspill + 3 << ,d ie opt.ins ) drop ;

:emit2.op | k --
	op@ 'rec !
	f.row rf@ 'rp ! parse.row
	f.no rf@ 'no !
	t.in calcrin
	0 ( ni <? dup resolve2 1+ ) drop
	0 ( no <? dup o2.one 1+ ) drop
	bump.up tpl bump.dn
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
#np 0 #pi 0 #pdv 0 #pb 0 #pe 0

:pd@ | i -- d
	3 << 'pd + @ ;
:ps@ | i -- s
	3 << 'ps + @ ;
:pm.add | d s --
	np 3 << 'ps + ! np 3 << 'pd + ! 1 'np +! ;

:pm.reads? | j -- ; the pair j ( pending , not pi ) reads the destination of pi
	dup pi =? ( 2drop ; ) drop
	dup pd@ -? ( 2drop ; ) drop
	ps@ pdv =? ( 1 'pb ! ) drop ;

:pm.busy? | i -- f
	'pi ! pi pd@ 'pdv ! 0 'pb !
	0 ( np <? dup pm.reads? 1+ ) drop
	pb ;

:pm.try | i -- f
	dup pd@ -? ( 2drop 0 ; ) drop
	dup pm.busy? 1? ( 2drop 0 ; ) drop
	drop
	ib "mov " ,s pi pd@ ,reg "," ,s pi ps@ ,reg ie opt.ins
	1 pi pd@ << wmask or 'wmask !
	-1 pi 3 << 'pd + ! 1 ;

:pm.any? | -- f
	0 'pb ! 0 ( np <? dup pd@ +? ( 1 'pb ! ) drop 1+ ) drop pb ;

:pm.pass | -- f
	0 'pe ! 0 ( np <? dup pm.try pe or 'pe ! 1+ ) drop pe ;

:pm.cyc1 | i -- ; breaks a cycle: the source of the first pending pair goes to r10
	np >=? ( drop ; )
	dup pd@ -? ( drop 1+ pm.cyc1 ; ) drop
	'pi !
	ib "mov r10," ,s pi ps@ ,reg ie opt.ins
	8 pi 3 << 'ps + ! ;

:pm.run | --
	( pm.any? 1? drop pm.pass 0? ( 0 pm.cyc1 ) drop ) drop
	0 'np ! ;

|---------------------------------------------------------------
| ENTRY OF THE BLOCK
|---------------------------------------------------------------
#pj #pv

:fresh | -- r
	0 ( 10 <? dup 'apool + c@ dup 1 swap << used taken or and 0? ( drop nip ; ) drop drop 1+ ) drop 0 ;

:fin.default | -- ; the inputs of the word arrive in the registers of the policy
	0 ( min <? dup 3 << 'argr + @ dup 1 swap << wmask or 'wmask ! over 3 << 'rin + ! 1+ ) drop
	0 ( min <? dup 3 << 'rin + @ over 3 << 'farg + ! 1+ ) drop
	0 'adapt ! ;

:fin.dead | j -- ; an input that nobody uses: any free register
	dup 3 << 'rin + @ -? ( drop fresh dup 1 swap << used or 'used ! swap 3 << 'rin + ! ; ) 2drop ;

:fin.alloc | -- ; the inputs of the word arrive where the allocator put them
	0 'used ! 0 'taken !
	0 ( min <? dup 3 << 'eid + @ lreg@ dup pick2 3 << 'rin + !
		+? ( 1 over << used or 'used ! ) drop 1+ ) drop
	0 ( min <? dup fin.dead 1+ ) drop
	0 ( min <? dup 3 << 'rin + @ over 3 << 'farg + ! 1+ ) drop
	used wmask or 'wmask !
	0 'adapt ! ;

:prol.pair | j -- ; the entry j goes from its register of the state to the one of the allocator
	'pj !
	pj 3 << 'eid + @ lreg@ 'pv !
	pv -? ( drop ; ) drop
	pv pj 3 << 'rin + @ =? ( drop ; ) drop
	pv pj 3 << 'rin + @ pm.add ;

:prol.reg | --
	0 'np !
	0 ( min <? dup prol.pair 1+ ) drop
	pm.run ;

:emit.all | -- ; the ops of the block
	1 'amode !
	alloc.block 1? ( drop 1 'irok +! adapt 1? ( fin.alloc ) drop prol.reg emit2.all ; ) drop
	1 'irfail +!
	"ERROR: register allocation failed" ins1 ;

|---------------------------------------------------------------
| STATES OF THE LABELS : window of cells in registers ( the rest is the canonical stack in memory )
| packed: 1<<24 | m<<20 | reg0 | reg1<<4 | reg2<<8 | reg3<<12      0 = not defined
|---------------------------------------------------------------
##lstate 0
#pk #uv #li #lk #deadf

:lst@ | idx -- v
	3 << lstate + @ ;
:lst! | v idx --
	3 << lstate + ! ;

:packst | -- v
	1 24 << tm 20 << or 'pk !
	0 ( tm <? dup 3 << 'tr + @ over 2 << << pk or 'pk ! 1+ ) drop
	pk ;

:unpackst | v --
	'uv !
	uv 20 >> 7 and 'tm !
	0 ( 4 <? dup 2 << uv swap >> 15 and over 3 << 'tr + ! 1+ ) drop ;

:canon.pack | -- v
	1 24 << 1 20 << or ;

:canon.set | -- ; the target is the canonical state ( m=1 , rax )
	1 'tm ! 0 'tr ! 1 'tdef ! -1 'tlab ! wmask 1 or 'wmask ! ;

:ent.canon | --
	1 'min ! 0 'rin ! ;

:ent.fromT | -- ; the entry of the next block is the target state
	tm 'min !
	0 ( 8 <? dup 3 << 'tr + @ over 3 << 'rin + ! 1+ ) drop ;

:entry>T | -- ; the target is the state of the entry
	min 'tm !
	0 ( 8 <? dup 3 << 'rin + @ over 3 << 'tr + ! 1+ ) drop ;

:lt.set | idx -- ; the target is the state of the label idx ( if it is defined )
	dup 'tlab ! lst@ 0? ( drop 0 'tdef ! ; ) unpackst 1 'tdef ! ;

:def.save | -- ; the state of the target is the one of this exit
	tlab -? ( drop ; )
	1 'irlab +! tm 1 >? ( 1 'irwin +! ) drop
	packst swap lst! ;

:state.same? | -- f ; the entry has the state of the target
	tdef 0? ( drop 0 ; ) drop
	min tm <>? ( drop 0 ; ) drop
	1 'pb !
	0 ( tm <? dup 3 << 'rin + @ over 3 << 'tr + @ <>? ( 0 'pb ! ) drop 1+ ) drop
	pb ;

|---------------------------------------------------------------
| EXIT OF THE BLOCK : the cells go to the target state
|---------------------------------------------------------------
#nn #ne #isret #fnin #fnout #sm #so #sn #sgv
##wsigs 0
#si #sk #sv #hi #hz #nstg #dp #cr #wp #wk #wv #ws #tv

:slot | idx -- ; the place in memory of the V cell idx : [rbp+8*(min-ne+idx+1)]
	"qword[rbp" ,s ne - min + 1+ 3 << ,off "]" ,s ;

| the entry cell is already in its final place in memory
:inplace? | idx -- f
	dup nn 1- swap - tm <? ( 2drop 0 ; ) drop
	dup kv@ swap 1 <>? ( 3drop 0 ; ) drop
	swap ne swap - 1 - eq? ;

:hazard? | idx -- f ; a store overwrites the source of the entry cell before it is read
	'hi !
	hi kv@ swap 1 <>? ( 2drop 0 ; ) drop
	ne swap - 1 - 'hz !
	hz nn >=? ( drop 0 ; ) drop
	hz -? ( drop 0 ; ) drop
	hz nn 1- swap - tm <? ( drop 0 ; ) drop
	hz inplace? 1? ( drop 0 ; ) drop
	hi nn 1- swap - tm <? ( drop 1 ; ) drop
	hz hi <? ( drop 1 ; ) drop 0 ;

:stage1 | idx -- ; entry cell that would be overwritten: staged ( r11 or its stage home )
	dup 'si !
	inplace? 1? ( drop ; ) drop
	si kv@ swap 1 <>? ( 2drop ; ) drop 'sv !
	si hazard? 0? ( drop ; ) drop
	amode 1? ( nstg 0 =? ( drop drop nid 'sk ! 1 'nid +!
			9 sk lreg!
			ib "mov r11," ,s 1 sv ,opn ie opt.ins
			0 sk si kv! 1 'nstg +! ; ) drop ) drop
	ib "mov r10," ,s 1 sv ,opn ie opt.ins
	ib "mov " ,s si ,stg "," ,s "r10" ,s ie opt.ins
	5 si si kv! ;

:storeM | idx -- ; a cell of the memory part of the target
	dup nn 1- swap - tm <? ( 2drop ; ) drop
	dup inplace? 1? ( drop drop ; ) drop
	dup 'si ! kv@ 'sv ! 'sk !
	sk 2 eq? sv imm32? and 1? ( drop
		ib "mov " ,s si slot "," ,s sv ,cte ie opt.ins ; ) drop
	sk 0 eq? amode and 1? ( drop
		ib "mov " ,s si slot "," ,s sk sv ,srcn ie opt.ins ; ) drop
	ib "mov r10," ,s sk sv ,srcn ie opt.ins
	ib "mov " ,s si slot "," ,s "r10" ,s ie opt.ins ;

:wcell | p -- k v ; the cell at the position p ( an entry of memory if it is below the V cells )
	nn >=? ( nn - ne + 1 swap ; )
	nn 1- swap - kv@ ;

:win.A | p -- ; a value in a register goes to its register of the window
	'wp ! wp wcell 'wv ! 'wk !
	amode 0? ( drop ; ) drop
	wk 0 <>? ( drop ; ) drop
	wv lreg@ 'ws !
	ws wp 3 << 'tr + @ =? ( drop ; ) drop
	wp 3 << 'tr + @ ws pm.add ;

:win.B | p -- ; the rest of the cells ( constant , memory ) load their register of the window
	'wp ! wp wcell 'wv ! 'wk !
	amode wk 0 eq? and 1? ( drop ; ) drop
	1 wp 3 << 'tr + @ << wmask or 'wmask !
	wk 2 eq? wv 0 eq? and flg 0 eq? and 1? ( drop
		ib "xor " ,s wp 3 << 'tr + @ dup ,reg "," ,s ,reg ie opt.ins ; ) drop
	ib "mov " ,s wp 3 << 'tr + @ ,reg "," ,s wk wv ,srcn ie opt.ins ;

:keep.A | -- ; the value of EX goes to rcx
	keepid -? ( drop ; )
	amode 0? ( 2drop ; ) drop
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
	min ne - nn + tm - 3 << 0? ( drop ; )
	+? ( ib "add rbp," ,s ,d ie opt.ins ; )
	neg ib "sub rbp," ,s ,d ie opt.ins ;

|--- definition of the state of a label from the first exit that arrives
:cand | p -- r ; the register of the value of the position p
	amode 0? ( 2drop -1 ; ) drop
	nn >=? ( drop -1 ; )
	nn 1- swap - kv@ swap 0 <>? ( 2drop -1 ; ) drop lreg@ ;

:usedreg | i --
	kv@ swap 0 <>? ( 2drop ; ) drop
	lreg@ -? ( drop ; ) 1 swap << used or 'used ! ;

:defw1 | p --
	'dp !
	dp cand 'cr !
	cr +? ( 1 cr << taken and 1? ( -1 'cr ! ) drop ) drop
	cr -? ( fresh 'cr ! ) drop
	1 cr << taken or 'taken !
	1 cr << wmask or 'wmask !
	cr dp 3 << 'tr + ! ;

:defstate | --
	nn maxw >? ( drop maxw ) 0? ( drop 1 ) 'tm !
	0 'used ! 0 'taken !
	amode 1? ( 0 ( nn <? dup usedreg 1+ ) drop ) drop
	0 ( tm <? dup defw1 1+ ) drop
	1 'tdef ! ;

:matwin | -- ; all the entries of the window are cells of V
	( ve min <? drop nextent insb ) drop ;

:mat.scale | v -- id ; the scaled cell ( id , shift ) is computed now
	dup $ffffffff and swap 32 >>
	"RK||R|shl #1,$0" 'rp ! parse.row
	2 swap 0 iset
	0 swap 1 iset
	t.rec vpop nip ;

:matc | i --
	dup kv@ swap 8 <>? ( 3drop ; ) drop mat.scale 0 swap rot kv! ;

::vs.matall | -- ; no scaled cell is left in the stack
	0 ( vn <? dup matc 1+ ) drop ;

:exit.full | --
	vs.matall matwin
	vn 'nn ! ve 'ne ! 0 'nstg !
	min ne - nn + tm - 'dlt !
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
	vn ve or nt or 0? ( drop exit.empty ; ) drop
	exit.full ;

|---------------------------------------------------------------
| API
|---------------------------------------------------------------
::vs.norm | -- ; canonical state ( calls , ret , ... )
	canon.set exit.run ent.canon ;

::vs.reset | --
	nreset -1 'keepid ! ent.canon 0 'deadf ! ;

::vs.dead | f --
	'deadf ! ;

::vs.lpre | idx kind -- ; before the label: the state of the label ( defined here if it is the first )
	'lk ! 'li !
	deadf 1? ( drop nreset
		li lst@ 0? ( canon.pack li lst! ) drop ; ) drop
	lk 2 =? ( drop canon.set canon.pack li lst! exit.run ; ) drop
	li lt.set exit.run ;

::vs.lpost | idx kind -- ; after the label: the entry of the block is the state of the label
	drop lst@ unpackst ent.fromT 0 'deadf ! ;

##bkst 0			| for each token: the state that the closing of a loop has naturally ( pass 1 of the word )
##lpass 0			| 1 = first pass of a word with loops: the closings record their natural state
#tli

::vs.exitto | idx -- ; jump to the label idx ( the closing of a loop )
	lpass 0? ( drop lt.set exit.run ent.canon ; ) drop
	deadf 1? ( drop lt.set exit.run ent.canon ; ) drop
	'tli ! 0 'tdef ! -1 'tlab !
	exit.run packst tli 3 << bkst + ! ent.canon ;

|---------------------------------------------------------------
| SIGNATURES : fast words get their inputs and give their outputs in registers
|---------------------------------------------------------------
::vs.fast | nin nout -- ; the word that starts is a fast word
	'fnout ! 'fnin ! 1 'ffast ! 0 'fbad ! $300 'wmask !
	fnin 'min ! 1 'adapt !
	0 ( 8 <? 0 over 3 << 'rin + ! 1+ ) drop
	0 ( fnout <? dup 3 << 'argr + @ 1 swap << wmask or 'wmask ! 1+ ) drop ;

::vs.nofast | --
	0 'ffast ! 0 'fbad ! 0 'wmask ! 0 'adapt ! ent.canon ;

::vs.ret | -- ; the ; of the word
	ffast 0? ( drop vs.norm ; ) drop
	fnout 'tm !
	0 ( fnout <? dup 3 << 'argr + @ over 3 << 'tr + ! 1+ ) drop
	1 'tdef ! -1 'tlab ! 1 'isret !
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
	0 ( sn <? dup 3 << 'farg + @ over 2 << 32 + << sgv or 'sgv ! 1+ ) drop
	sgv swap 3 << wsigs + ! ;
::vs.isfast | idx -- f
	3 << wsigs + @ 24 >> 1 and ;

|---------------------------------------------------------------
| SHUFFLES  ( no code )
|---------------------------------------------------------------
#ak #av #bk #bv #ck #cv #dk #dv #sw #lmn

:v.dup 0 need 0 vtop vpush 1 ;
:v.over 1 need 1 vtop vpush 1 ;
:v.pick2 2 need 2 vtop vpush 1 ;
:v.pick3 3 need 3 vtop vpush 1 ;
:v.pick4 4 need 4 vtop vpush 1 ;
:v.drop vpop 2drop 1 ;
:v.nip
	vpop 'bv ! 'bk ! vpop 2drop bk bv vpush 1 ;
:v.swap
	vpop 'bv ! 'bk ! vpop 'av ! 'ak !
	bk bv vpush ak av vpush 1 ;
:v.rot | a b c -- b c a
	vpop 'cv ! 'ck ! vpop 'bv ! 'bk ! vpop 'av ! 'ak !
	bk bv vpush ck cv vpush ak av vpush 1 ;
:v.-rot | a b c -- c a b
	vpop 'cv ! 'ck ! vpop 'bv ! 'bk ! vpop 'av ! 'ak !
	ck cv vpush ak av vpush bk bv vpush 1 ;
:v.2dup
	1 need 1 vtop vpush 1 vtop vpush 1 ;
:v.2drop
	vpop 2drop vpop 2drop 1 ;
:v.3drop
	vpop 2drop vpop 2drop vpop 2drop 1 ;
:v.4drop
	vpop 2drop vpop 2drop vpop 2drop vpop 2drop 1 ;
:v.2over
	3 need 3 vtop vpush 3 vtop vpush 1 ;
:v.2swap | a b c d -- c d a b
	vpop 'dv ! 'dk ! vpop 'cv ! 'ck ! vpop 'bv ! 'bk ! vpop 'av ! 'ak !
	ck cv vpush dk dv vpush ak av vpush bk bv vpush 1 ;


:popin | --
	0 ( ni <? vpop pick2 iset 1+ ) drop ;

:pushback | --
	ni ( 1? 1- dup ik@ over iv@ vpush ) drop ;

:swapin | -- ; the constant to the top
	1 ik@ 2 <>? ( drop ; ) drop
	0 ik@ 2 =? ( drop ; ) drop
	0 'pii ! pii ik@ 'tkk ! pii iv@ 'tvv !
	1 'pi !
	pi ik@ pi iv@ pii iset
	tkk tvv pi iset ;


|---------------------------------------------------------------
| VAR cells : read the variables now ( before the code that writes memory )
|---------------------------------------------------------------
:var2val | i --
	dup kv@ swap 4 <>? ( 3drop ; ) drop
	'tv !
	"H||n|mov %0,#0" 'rp ! parse.row
	4 tv 0 iset
	t.rec
	vpop pick2 kv! drop ;

::vs.vars | --
	0 ( vn <? dup var2val 1+ ) drop 0 'hv ! ;

:vars? | -- ; before the code that writes memory
	hv 1? ( drop vs.vars ; ) drop ;


::vop | "rows" -- f
	vars? 'rp ! parse.row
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
	ak 2 =? ( drop bk 2 =? ( drop 1 ; ) drop 0 ; ) drop 0 ;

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

|--- SCALED cells ( kind 8 ): x<<1 x<<2 x<<3 , the value is id | shift<<32 ; they are fused by the + in a lea
#lsv #lbv #lbk #lxv #lxk
:learow | sh -- "row"
	1 =? ( drop "rM||n|lea %0,[#0+#1*2]" ; )
	2 =? ( drop "rM||n|lea %0,[#0+#1*4]" ; )
	drop "rM||n|lea %0,[#0+#1*8]" ;

:lea.go | bk bv sv -- f ; base + index*scale
	'lsv ! 'lbv ! 'lbk !
	lsv 32 >> learow 'rp ! parse.row
	lbk lbv 0 iset
	0 lsv $ffffffff and 1 iset
	t.rec 1 ;

:lea.add | -- f
	ak 8 eq? bk 8 eq? and 1? ( drop vs.matall "~RG||R|add #1,#0" vop ; ) drop
	bk 8 eq? 1? ( drop vpop nip 'lsv ! vpop 'lbv ! 'lbk ! lbk lbv lsv lea.go ; ) drop
	vpop 'lbv ! 'lbk ! vpop nip 'lsv ! lbk lbv lsv lea.go ;

:v.add
	peek2 cte2? 1? ( drop pop2 av bv + vcte 1 ; ) drop
	ak 8 eq? bk 8 eq? or 1? ( drop lea.add ; ) drop
	comm lblc? 1? ( drop pop2 3 av bv lbl+ vpush 1 ; ) drop
	"~RG||R|add #1,#0" vop ;
:v.sub
	peek2 cte2? 1? ( drop pop2 av bv - vcte 1 ; ) drop
	lblc? 1? ( drop pop2 3 av bv neg lbl+ vpush 1 ; ) drop
	"RG||R|sub #1,#0" vop ;
:mul35 | c -- row|0
	3 =? ( drop "r||n|lea %0,[#0+#0*2]" ; )
	5 =? ( drop "r||n|lea %0,[#0+#0*4]" ; )
	9 =? ( drop "r||n|lea %0,[#0+#0*8]" ; )
	drop 0 ;

:mul.lea | row -- f ; x*3 x*5 x*9 in a lea
	'rp ! parse.row
	vpop 2drop vpop 'lxv ! 'lxk !
	lxk lxv 0 iset
	t.rec 1 ;

:v.mul
	peek2 cte2? 1? ( drop pop2 av bv * vcte 1 ; ) drop
	bk 2 eq? ak 0 eq? and 1? ( drop bv mul35 1? ( mul.lea ; ) drop 0 ) drop
	"~RG||R|imul #1,#0" vop ;
:v.and
	peek2 cte2? 1? ( drop pop2 av bv and vcte 1 ; ) drop
	"~RG||R|and #1,#0" vop ;
:v.or
	peek2 cte2? 1? ( drop pop2 av bv or vcte 1 ; ) drop
	"~RG||R|or #1,#0" vop ;
:v.xor
	peek2 cte2? 1? ( drop pop2 av bv xor vcte 1 ; ) drop
	"~RG||R|xor #1,#0" vop ;
:v.nand
	peek2 cte2? 1? ( drop pop2 av bv not and vcte 1 ; ) drop
	"RR||R|not #0;and #0,#1" vop ;

:peek1 | -- ; bk bv = TOS
	0 vtop 'bv ! 'bk ! ;

:v.not
	peek1 bk 2 =? ( drop vpop 2drop bv not vcte 1 ; ) drop
	"R||R|not #0" vop ;
:v.neg
	peek1 bk 2 =? ( drop vpop 2drop bv neg vcte 1 ; ) drop
	"R||R|neg #0" vop ;
:v.abs
	peek1 bk 2 =? ( drop vpop 2drop bv abs vcte 1 ; ) drop
	"R||R|mov r10,#0;sar r10,63;add #0,r10;xor #0,r10" vop ;

|---------------------------------------------------------------
| CONDITIONS  ( compare the cells and jump, a stays in the stack )
|---------------------------------------------------------------
:vjump | -- f ; the state of the label, then jump when the condition fails
	1 'flg !
	jt lt.set exit.run
	0 'flg !
	ib lmn ,s " l_" ,s jt ,h ie opt.ins
	ent.fromT 1 ;

#lrow #rlb #rrg

:vcond2 | "row" "jcc" -- f
	'lmn ! 'lrow !
	vpop 'bv ! 'bk !
	0 vtop 'av ! 'ak !
	lrow 'rp ! parse.row
	bk bv 0 iset ak av 1 iset
	t.rec vjump ;

:vcond1 | "jcc" -- f
	'lmn !
	0 vtop 'av ! 'ak !
	"r||-|test #0,#0" 'rp ! parse.row
	ak av 0 iset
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
:v.fq | -- f
	0 vtop drop 3 =? ( drop vpop nip 4 swap vpush 1 'hv ! 1 ; ) drop
	"M||n|mov %0,qword[#0]" vop ;
:v.fb "M||n|movsx %0,byte[#0]" vop ;
:v.fw "M||n|movsx %0,word[#0]" vop ;
:v.fd "M||n|movsxd %0,dword[#0]" vop ;

:v.st8 "VM||-|mov qword[#0],#1" vop ;
:v.st4 "VM||-|mov dword[#0],#1D" vop ;
:v.st2 "VM||-|mov word[#0],#1W" vop ;
:v.st1 "VM||-|mov byte[#0],#1B" vop ;
:v.ad8 "VM||-|add qword[#0],#1" vop ;
:v.ad4 "VM||-|add dword[#0],#1D" vop ;
:v.ad2 "VM||-|add word[#0],#1W" vop ;
:v.ad1 "VM||-|add byte[#0],#1B" vop ;

| fetch and increment   a -- a+n [a]
:vloadp | "rowreg" "rowlbl" n -- f
	'sw ! 'rlb ! 'rrg !
	0 vtop 'av ! 3 =? ( drop
		rlb vop drop
		vpop 'bv ! 'bk !
		3 av sw lbl+ vpush bk bv vpush 1 ; ) drop
	rrg vop ;

:v.fp8 "R||Rn|mov %1,qword[#0];add #0,8" "M||n|mov %0,qword[#0]" 8 vloadp ;
:v.fp1 "R||Rn|movsx %1,byte[#0];add #0,1" "M||n|movsx %0,byte[#0]" 1 vloadp ;
:v.fp2 "R||Rn|movsx %1,word[#0];add #0,2" "M||n|movsx %0,word[#0]" 2 vloadp ;
:v.fp4 "R||Rn|movsxd %1,dword[#0];add #0,4" "M||n|movsxd %0,dword[#0]" 4 vloadp ;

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
	0 vtop 'bv ! 3 =? ( drop vpop 2drop vs.norm ib "call " ,s bv ,lbl ie opt.ins 1 ; ) drop
	"H||C|mov %0,#0" vop drop
	vpop 'bv ! drop
	bv 'keepid !
	vs.norm
	"test rcx,rcx" ins1 "jz @f" ins1 "call rcx" ins1 "@@:" ins1 1 ;

:v.in | -- f
	vpop 'cv ! 'ck ! vpop 'bv ! 'bk !
	0 vtop 'av ! 'ak !
	"rGG||-|mov r11,#2;sub r11,#1;mov r10,#0;sub r10,#1;cmp r11,r10" 'rp ! parse.row
	ck cv 0 iset bk bv 1 iset ak av 2 iset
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
:v.>r "G|-|-|push #0" vop ;
:v.r> "|-|n|pop %0" vop ;
:v.r@ "|-|n|mov %0,[rsp]" vop ;
:v./ "AH|d|A|cqo;idiv #0" vop ;
:v.<< "RK{0}||R|^RK||R|shl #1,$0&63^RN||R|shl #1,$0" vop ;
:v.>> "RK{0}||R|^RK||R|sar #1,$0&63^RN||R|sar #1,$0" vop ;
:v.>>> "RK{0}||R|^RK||R|shr #1,$0&63^RN||R|shr #1,$0" vop ;
:v.mod "AH|d|D|cqo;idiv #0" vop ;
:v./mod "AH|d|AD|cqo;idiv #0" vop ;
:v.*/ "AHH|d|A|imul #1;idiv #0" vop ;
:v.*>> "AHK{0}|d|A|imul #1^AHK{1,63}|d|A|imul #1;shrd rax,rdx,$0^AHK{64}|d|D|imul #1^AHK{65,}|d|D|imul #1;sar rdx,$0-64^AHN|d|A|imul #1;shrd rax,rdx,$0;sar rdx,$0;and ecx,64;cmovne rax,rdx" vop ;
:v.<</ "AHN|d|A|cqo;shld rdx,rax,$0;shl rax,$0;idiv #1" vop ;
:v.sqrt "R||R|cvtsi2sd xmm0,#0;sqrtsd xmm0,xmm0;cvttsd2si #0,xmm0" vop ;
:v.clz "R||R|bsr #0,#0;xor #0,63" vop ;
:v.>a "G|-|-|mov r14,#0" vop ;
:v.a> "|-|n|mov %0,r14" vop ;
:v.a+ "G|-|-|add r14,#0" vop ;
:v.a@ "|-|n|mov %0,qword[r14]" vop ;
:v.a! "V|-|-|mov qword[r14],#0" vop ;
:v.a@+ "|-|n|mov %0,qword[r14];add r14,8" vop ;
:v.a!+ "V|-|-|mov qword[r14],#0;add r14,8" vop ;
:v.ca@ "|-|n|movsx %0,byte[r14]" vop ;
:v.ca! "V|-|-|mov byte[r14],#0B" vop ;
:v.ca@+ "|-|n|movsx %0,byte[r14];add r14,1" vop ;
:v.ca!+ "V|-|-|mov byte[r14],#0B;add r14,1" vop ;
:v.da@ "|-|n|movsxd %0,dword[r14]" vop ;
:v.da! "V|-|-|mov dword[r14],#0D" vop ;
:v.da@+ "|-|n|movsxd %0,dword[r14];add r14,4" vop ;
:v.da!+ "V|-|-|mov dword[r14],#0D;add r14,4" vop ;
:v.>b "G|-|-|mov r15,#0" vop ;
:v.b> "|-|n|mov %0,r15" vop ;
:v.b+ "G|-|-|add r15,#0" vop ;
:v.b@ "|-|n|mov %0,qword[r15]" vop ;
:v.b! "V|-|-|mov qword[r15],#0" vop ;
:v.b@+ "|-|n|mov %0,qword[r15];add r15,8" vop ;
:v.b!+ "V|-|-|mov qword[r15],#0;add r15,8" vop ;
:v.cb@ "|-|n|movsx %0,byte[r15]" vop ;
:v.cb! "V|-|-|mov byte[r15],#0B" vop ;
:v.cb@+ "|-|n|movsx %0,byte[r15];add r15,1" vop ;
:v.cb!+ "V|-|-|mov byte[r15],#0B;add r15,1" vop ;
:v.db@ "|-|n|movsxd %0,dword[r15]" vop ;
:v.db! "V|-|-|mov dword[r15],#0D" vop ;
:v.db@+ "|-|n|movsxd %0,dword[r15];add r15,4" vop ;
:v.db!+ "V|-|-|mov dword[r15],#0D;add r15,4" vop ;
:v.ab[ "|-|-|push r14;push r15" vop ;
:v.]ba "|-|-|pop r15;pop r14" vop ;
:v.move "ISC|-|-|rep movsq" vop ;
:v.move> "ISC|-|-|lea rsi,[rsi+rcx*8-8];lea rdi,[rdi+rcx*8-8];std;rep movsq;cld" vop ;
:v.fill "IAC|-|-|rep stosq" vop ;
:v.cmove "ISC|-|-|rep movsb" vop ;
:v.cmove> "ISC|-|-|lea rsi,[rsi+rcx-1];lea rdi,[rdi+rcx-1];std;rep movsb;cld" vop ;
:v.cfill "IAC|-|-|rep stosb" vop ;
:v.dmove "ISC|-|-|rep movsd" vop ;
:v.dmove> "ISC|-|-|lea rsi,[rsi+rcx*4-4];lea rdi,[rdi+rcx*4-4];std;rep movsd;cld" vop ;
:v.dfill "IAC|-|-|rep stosd" vop ;
:v.mem "|-|n|mov %0,[FREE_MEM]" vop ;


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
	vtk vtkv dup 3 << wsigs + @ 'cs !
	cs 24 >> 1 and 0? ( 2drop 0 ; ) drop
	'cw !
	crowp 'cst !
	cs 16 >> 15 and 'cni !
	cs 20 >> 15 and 'cno !
	cni ( 1? 1- dup 2 << 32 + cs swap >> 15 and reg>cl crow,c ) drop
	$7c crow,c $7c crow,c
	cno 0? ( $2d crow,c ) drop
	cno ( 1? 1- dup 3 << 'argr + @ reg>cl crow,c ) drop
	$7c crow,c
	"call w" crow,s cw crow,h 0 crow,c
	cst 'crow + vop drop
	nt 1- op@ 'rec ! f.mask rf@ cs $ffff and or f.mask rf!
	1 f.call rf!
	cs $ffff and wmask or 'wmask !
	1 'ircall +! 1 ;

|---------------------------------------------------------------
| << with a constant 1 2 3 on a value: scaled cell , no code until it is used
|---------------------------------------------------------------
:sh13? | n -- f
	1 =? ( drop 1 ; ) 2 =? ( drop 1 ; ) 3 =? ( drop 1 ; ) drop 0 ;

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
#fvar #fvv #sn

:sysn | -- n
	vtk $ff and 130 - ;

:osmax | -- n ; arguments of the SYS in registers ( with the function the op has at most 6 inputs )
	osgen 0? ( drop 4 ; ) drop 5 ;

:libops? | -- f
	osgen 0? ( drop sysw ; ) drop 1 ;

:sysops? | -- f
	sysn osmax >? ( drop 0 ; ) drop
	osgen 0? ( drop sysw ; ) drop 1 ;

::vs.sysok | tok -- f ; this SYS/LOADLIB/GETPROC token is an op of the tape
	$ff and
	128 <? ( drop 0 ; )
	130 <? ( drop libops? ; )
	130 - osmax >? ( drop 0 ; ) drop
	osgen 0? ( drop sysw ; ) drop 1 ;

:sys.cls | k -- c ; class of the argument k
	osgen 0? ( drop "CDEF" + c@ ; ) drop
	"ISDCEF" + c@ ;

:sysfin | -- f
	nt 1- op@ 'rec ! f.mask rf@ $fff or f.mask rf! 1 f.call rf!
	$fff vs.clob 1 ;

:v.sysop | -- f
	sysops? 0? ( drop v.sys ; ) drop
	0 vtop 'fvv ! 4 eq? 'fvar !
	fvar 1? ( 3 fvv vn 1- kv! ) drop
	crowp 'cst !
	sysn 'sn !
	0 ( sn <? dup sys.cls crow,c 1+ ) drop
	fvar 1? ( $4d crow,c ) drop
	fvar 0? ( $41 crow,c ) drop
	$7c crow,c $7c crow,c $41 crow,c $7c crow,c
	"mov r12,rsp;and rsp,-16;" crow,s
	osgen 0? ( "sub rsp,32;" crow,s ) drop
	"call " crow,s
	fvar 1? ( "qword[#0]" crow,s ) drop
	fvar 0? ( "rax" crow,s ) drop
	";mov rsp,r12" crow,s 0 crow,c
	cst 'crow + vop drop
	sysfin ;

:v.loadlib | -- f
	libops? 0? ( drop 0 ; ) drop
	osgen 0? ( drop "B||A|cinvoke64 LoadLibraryA,rbx" vop drop sysfin ; ) drop
	"I||A|mov rsi,2;acall dlopen" vop drop sysfin ;

:v.getproc | -- f
	libops? 0? ( drop 0 ; ) drop
	osgen 0? ( drop "BS||A|cinvoke64 GetProcAddress,rbx,rsi" vop drop sysfin ; ) drop
	"IS||A|acall dlsym" vop drop sysfin ;

#vw
'v.l0 'v.l1 'v.call 'v.l3 'v.l4 'v.l3 'v.l6 		| .lits .lit .word .wadr .var .vadr .str
'v.no 'v.nop 'v.close 'v.no 'v.no 'v.ex 'v.z 'v.nz 'v.pos 'v.negq 		| ; ( ) [ ] EX 0? 1? +? -?
'v.lt 'v.gt 'v.eq 'v.ge 'v.le 'v.ne 'v.andq 'v.nandq 'v.in 		| <? >? =? >=? <=? <>? AND? NAND? IN?
'v.dup 'v.drop 'v.over 'v.pick2 'v.pick3 'v.pick4 'v.swap 'v.nip 		| DUP DROP OVER PICK2 PICK3 PICK4 SWAP NIP
'v.rot 'v.-rot 'v.2dup 'v.2drop 'v.3drop 'v.4drop 'v.2over 'v.2swap 		| ROT -ROT 2DUP 2DROP 3DROP 4DROP 2OVER 2SWAP
'v.>r 'v.r> 'v.r@ 'v.and 'v.or 'v.xor 'v.nand 'v.add 'v.sub 'v.mul 'v./ 'v.shlx 'v.>> 'v.>>> 		| >R R> R@ AND OR XOR NAND + - * / << >> >>>
'v.mod 'v./mod 'v.*/ 'v.*>> 'v.<</ 'v.not 'v.neg 'v.abs 'v.sqrt 'v.clz 		| MOD /MOD */ *>> <</ NOT NEG ABS SQRT CLZ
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
	7 + 3 << 'vw + @ 'v.no <>? ( drop 1 ; ) drop 0 ;

:keepsc? | tok -- f ; tokens that keep the scaled cells: pushes , shuffles , + and <<
	$ff and
	1 <=? ( drop 1 ; )
	3 <? ( drop 0 ; )
	6 <=? ( drop 1 ; )
	26 <? ( drop 0 ; )
	41 <=? ( drop 1 ; )
	49 =? ( drop 1 ; ) 53 =? ( drop 1 ; )
	drop 0 ;

::vs.tok | tok -- f
	vn 8 >? ( vs.norm ) drop
	nt 250 >? ( vs.norm ) drop
	nid 200 >? ( vs.norm ) drop
	dup keepsc? 0? ( vs.matall ) drop
	dup 'vtk ! $ff and 3 << 'vw + @ ex ;
