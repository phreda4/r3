| console mac
| PHREDA
^r3/lib/mac/posix.r3
^r3/lib/mem.r3
^r3/lib/parse.r3

::type 1 -rot libc-write drop ;

#sterm * 80		| termios structure copy
#flgs

|#define F_DUPFD 0 /* Duplicate file descriptor */
|#define F_GETFD 1 /* Get file descriptor flags */
|#define F_SETFD 2 /* Set file descriptor flags */
|#define F_GETFL 3 /* Get file status flags */
|#define F_SETFL 4 /* Set file status flags */
|#define OFF_IFLAG  0   // 4 bytes, uint32
|#define OFF_OFLAG  4   // 4 bytes, uint32
|#define OFF_CFLAG  8   // 4 bytes, uint32
|#define OFF_LFLAG  12  // 4 bytes, uint32
|#define OFF_LINE   16  // 1 byte
|#define OFF_CC     17  // 32 bytes
|------- Initialization -------
::.reterm | --
	sterm 0? ( 0 'sterm libc-tcgetattr ) drop
	0 here libc-tcgetattr		| raw = current settings
	here libc-cfmakeraw		| no echo/canon/ISIG/OPOST/IXON.., CS8
	0 here 48 + c!			| c_cc[VMIN=16] = 0
	1 here 49 + c!			| c_cc[VTIME=17] = 1 (0.1 s)
	0 0 here libc-tcsetattr 
	;

#showc ( $1B $5B $3f $32 $35 $68 )
::.free | --
	'showc 6 type
	|0 2 flgs libc-fcntl drop  ??
	0 0 'sterm libc-tcsetattr 
	0 'sterm !
	;

|------- Console Information -------
::os.size | -- rows cols
	0 'flgs ! 1 $40087468 'flgs libc-ioctl | TIOCGWINSZ (libc-ioctl already drops the result)
	flgs $ffff and flgs 16 >> $ffff and ;

|------- Keyboard Input (keys, mouse and resize are in vtin.r3, which includes this file) -------
#tv 0 0
#fds 0 0

::kbhit | -- n ; > 0 if there is input to read (0 on error; select returns a 32 bit int)
	1 'fds 2dup ! 0 0 'tv libc-select 32 << 32 >> -? ( drop 0 ) ;

::os.read | buf n -- len ; read up to n bytes from stdin (what kbhit says is waiting)
	0 -rot libc-read ;

:
	.reterm
| Set locale to UTF-8
	"en_US.UTF-8" "LC_ALL" libc-setlocale drop
	"en_US.UTF-8" "LC_CTYPE" libc-setlocale drop
	;
	
