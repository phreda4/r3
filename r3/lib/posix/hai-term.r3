
| console words Haiku
| Adaptacion inicial para Haiku OS
| Basado en posix/lin-term.r3

^r3/lib/posix/posix.r3
^r3/lib/mem.r3
^r3/lib/parse.r3

::type 1 -rot libc-write drop ;

#sterm * 64
#twork * 30
#flgs * 8


| Haiku termios:
| c_iflag       0  (uint16)
| c_ispeed      2
| c_oflag       4
| c_ospeed      6
| c_cflag       8
| c_ispeed_high 10
| c_lflag       12
| c_ospeed_high 14
| c_line        16
| padding       17-18
| c_cc          19 (11 bytes)
| sizeof        30


::.reterm | --
  0 'sterm libc-tcgetattr
  'twork 'sterm 30 cmove
  'twork w@ $FACD and 'twork w!
  'twork 4 + w@ $FFFE and 'twork 4 + w!
  'twork 8 + w@ $20 or 'twork 8 + w!
  'twork 12 + w@ $FFF4 and 'twork 12 + w!
  127 'twork 21 + c!
  0 'twork 23 + c!
  1 'twork 24 + c!
  0 1 'twork libc-tcsetattr
  ;


#showc ( $1B $5B $3f $32 $35 $68 )

::.free | --
    'showc 6 type
    | Restaurar los 30 bytes originales
    0 1 'sterm libc-tcsetattr
    ;

|------- Console Information -------

##rows ##cols
#prevrc 0

::.getterminfo | --
   1 $800c 'flgs libc-ioctl
   'flgs w@ 'rows !
   'flgs 2 + w@ 'cols ! ;

#ret

:.getrc rows 16 << cols or ;

|------- Resize Detection -------

#on-resize 0

:.checksize | -- evt
    on-resize 0? ( ; )
    .getterminfo
    .getrc prevrc =? ( 2drop 0 ; ) 'prevrc !
    ex 4 ;

::.onresize | 'callback --
    'on-resize !
    ;

|------- Keyboard Input -------

#bufferin * 16

| The Terminal of Haiku sends some keys with other sequences than xterm (arrows: ESC O A instead of ESC [ A).
| They are translated here to the codes of console.r3 ([UP] [HOME] [F1] ...). Key codes are the bytes read, first byte at the right.
:hai.key | key -- key'
	$414f1b =? ( drop $415b1b ; )		| ESC O A  up     -> ESC [ A
	$424f1b =? ( drop $425b1b ; )		| ESC O B  down
	$434f1b =? ( drop $435b1b ; )		| ESC O C  right
	$444f1b =? ( drop $445b1b ; )		| ESC O D  left
	$7e315b1b =? ( drop $485b1b ; )		| ESC [ 1 ~  home -> ESC [ H
	$7e345b1b =? ( drop $465b1b ; )		| ESC [ 4 ~  end  -> ESC [ F
	$7e375b1b =? ( drop $485b1b ; )		| ESC [ 7 ~  home (rxvt)
	$7e385b1b =? ( drop $465b1b ; )		| ESC [ 8 ~  end  (rxvt)
	$7e31315b1b =? ( drop $504f1b ; )	| ESC [ 11 ~  F1 -> ESC O P
	$7e32315b1b =? ( drop $514f1b ; )	| ESC [ 12 ~  F2
	$7e33315b1b =? ( drop $524f1b ; )	| ESC [ 13 ~  F3
	$7e34315b1b =? ( drop $534f1b ; )	| ESC [ 14 ~  F4
	;

:buffin | -- len
    0 'bufferin 2dup ! 16 libc-read
    bufferin hai.key 'bufferin ! ;

#tv 0 0
#fds 0 0

::kbhit | -- n ; > 0 if there is input to read (0 on error; select returns a 32 bit int)
    1 'fds 2dup ! 0 0 'tv libc-select 32 << 32 >> -? ( drop 0 ) ;

::inkey | -- key
    kbhit 0? ( ; ) drop
    buffin drop
    bufferin ;

|------- Event System -------

##evtmx ##evtmy
##evtmb
##evtmw

::evtmxy evtmx evtmy ;

:btnmap
    dup 1 and over 2 and 1 << or swap 4 and 1 >> or ;

:dnbtn
    $40 and? ( $1 and 2* 1- neg 'evtmw ! ; )
    $20 and? ( $3 and 3 =? ( 0 'evtmb ! ) drop ; )
    $3 and 1 swap << btnmap
    evtmb or 'evtmb ! ;

:upbtn
    $40 and? ( $1 and 2* 1- 'evtmw ! ; )
    $3 and 1 swap << btnmap not
    evtmb and 'evtmb ! ;

:check6 | -- button x y
    0 'evtmw !
    'bufferin 3 +
    getnro swap 1+
    getnro 'evtmx ! 1+
    getnro 'evtmy !
    c@
    $20 nand? ( drop dnbtn ; )
    drop upbtn ;

::inevt | -- type
    kbhit 0? ( drop .checksize ; ) drop
    buffin
    6 >? ( drop
        bufferin $ffffff and
        $3c5b1b =? ( drop check6 2 ; )
        ) drop
    1 ;

::getevt | -- type
    ( inevt 0? drop 10 ms ) ;

::evtkey | -- key
    bufferin ;

#enable_sgr ( $1B $5B $3F $31 $30 $30 $36 $68 )
#enable_1002 ( $1B $5B $3F $31 $30 $30 $33 $68 )
#disable_sgr ( $1B $5B $3F $31 $30 $30 $36 $6C )
#disable_1002 ( $1B $5B $3F $31 $30 $30 $33 $6C )

::.enable-mouse
    'enable_1002 8 type
    'enable_sgr 8 type
    ;

::.disable-mouse
    'disable_sgr 8 type
    'disable_1002 8 type
    ;

:
    .reterm
    .getterminfo
    .getrc 'prevrc !
    ;
