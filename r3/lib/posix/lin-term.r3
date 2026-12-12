| console words linux - Enhanced and Consistent
| PHREDA 2022 - Updated 2025
^r3/lib/posix/posix.r3
^r3/lib/mem.r3
^r3/lib/parse.r3

::type 1 -rot libc-write drop ;

#sterm * 64		| termios structure copy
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
#twork * 64	| work copy of the termios (the memory at here is not used)
#sok 0			| 1 = sterm has the original termios

::.reterm | -- ; raw mode (the original termios is saved the first time)
	ab[
	sok 0? ( 0 'sterm libc-tcgetattr 1 'sok ! ) drop
	'sterm >a 'twork >b
	da@+ $FFFFFACD and db!+	| iflag: no BRKINT ISTRIP ICRNL IXON ..
	da@+ $FFFFFFFE and db!+	| oflag: no OPOST
	da@+ $30 or db!+		| cflag: CS8
	da@+ $FFFF7FF4 and db!+	| lflag: no ISIG ICANON ECHO IEXTEN
	ca@+ cb!+ | line
	b> a> 43 cmove | c_cc[32] + padding + c_ispeed + c_ospeed
	$7f 'twork 19 + c!	| cc[2]  VERASE
	1 'twork 22 + c!	| cc[5]  VTIME = 1 (0.1 s)
	0 'twork 23 + c!	| cc[6]  VMIN = 0
	0 0 'twork libc-tcsetattr 
	]ba ;

::os.free | -- ; restore the termios saved by .reterm (nothing if there is none)
	sok 0? ( drop ; ) drop
	0 0 'sterm libc-tcsetattr
	0 'sok ! ;

|------- Console Information -------
::os.size | -- rows cols
	0 'flgs ! 1 $5413 'flgs libc-ioctl | TIOCGWINSZ (libc-ioctl already drops the result)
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
	
