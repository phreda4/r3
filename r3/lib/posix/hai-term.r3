
| console words Haiku
| Adaptacion inicial para Haiku OS
| Basado en posix/lin-term.r3

^r3/lib/posix/posix.r3
^r3/lib/mem.r3
^r3/lib/parse.r3

::type 1 -rot libc-write drop ;

#sterm * 64
#sok 0		| 1 = sterm has the original termios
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
  sok 0? ( 0 'sterm libc-tcgetattr 1 'sok ! ) drop	| only the first time, then .free restores the original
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


::os.free | -- ; restore the termios saved by .reterm (nothing if there is none)
    sok 0? ( drop ; ) drop
    | Restaurar los 30 bytes originales
    0 1 'sterm libc-tcsetattr
    0 'sok !
    ;

|------- Console Information -------

::os.size | -- rows cols
   0 'flgs ! 1 $800c 'flgs libc-ioctl
   'flgs w@ 'flgs 2 + w@ ;

|------- Keyboard Input (keys, mouse and resize are in vtin.r3, which includes this file) -------
#tv 0 0
#fds 0 0

::kbhit | -- n ; > 0 if there is input to read (0 on error; select returns a 32 bit int)
	1 'fds 2dup ! 0 0 'tv libc-select 32 << 32 >> -? ( drop 0 ) ;

::os.read | buf n -- len ; read up to n bytes from stdin (what kbhit says is waiting)
	0 -rot libc-read ;

:
    .reterm
    ;
