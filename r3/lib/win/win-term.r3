| terminal words windows
| PHREDA 2021 - Updated 2025
| The console is in VT mode (ENABLE_VIRTUAL_TERMINAL_INPUT/PROCESSING): keys arrive as the same
| sequences as in the posix terminals, mouse and resize arrive as console events.

^r3/lib/mem.r3
^r3/lib/parse.r3

|-------terminal Handles -------
##stdin 
##stdout
##stderr

|------- Basic Output -------
#nwr 0	| bytes written (WriteFile needs the pointer when it is not overlapped)

::type | str cnt --
    stdout -rot 'nwr 0 WriteFile drop ;

::os.read | buf n -- len ; read up to n bytes from stdin (0 at the end of a pipe)
	0 'nwr ! stdin -rot 'nwr 0 ReadFile drop nwr ;

##rows ##cols
#eventBuffer * 32
#ne | number of events
#prevrc 0

|------- Console Information -------
| CONSOLE_SCREEN_BUFFER_INFO structure:
|   COORD      dwSize; (16.16)
|   COORD      dwCursorPosition;(16.16)
|   WORD       wAttributes;16
|   SMALL_RECT srWindow;16.16.16.16
|   COORD      dwMaximumWindowSize;16.16
::.getterminfo | -- ; update rows cols (80x24 if there is no console)
    stdout 'eventBuffer GetConsoleScreenBufferInfo 
	0? ( drop 80 'cols ! 24 'rows ! ; ) drop
    'eventBuffer 10 + @
    dup 32 >> $ffff and over $ffff and - 1+ 'cols !
    dup 48 >> $ffff and swap 16 >> $ffff and - 1+ 'rows ! ;

:getrc rows 16 << cols or ;

|------- Resize Detection -------
#on-resize 0 | callback address

::.onresize | 'callback --
    'on-resize !
	.getterminfo getrc 'prevrc ! ;

:evtsize | -- type ; 4 (and the callback) only if the size changed
	.getterminfo
	getrc prevrc =? ( drop 0 ; ) 'prevrc !
	on-resize 0? ( drop 4 ; ) ex 4 ;

|------- Keyboard Input -------
| INPUT_RECORD structure:
|   WORD  EventType; (1=key, 2=mouse, 4=size, 8=menu, 10=focus)
|   union of event data
| KEY_EVENT_RECORD:
|   BOOL  bKeyDown;        | WORD |2
|   WORD  wRepeatCount;    | 4
|   WORD  wVirtualKeyCode; | 8
|   WORD  wVirtualScanCode;| 12
|   WCHAR/CHAR UnicodeChar;| 14
|   DWORD dwControlKeyState;

::kbhit | -- n ; > 0 if there are input events waiting
	stdin 'ne GetNumberOfConsoleInputEvents ne ;

:getEvent
	stdin 'ne GetNumberOfConsoleInputEvents 
    ne 0? ( ; ) drop
    stdin 'eventBuffer 1 'ne ReadConsoleInput
    eventBuffer $ffff and ;

|--- UTF-16 (WCHAR of the key record) -> UTF-8 bytes, first byte in the low byte
:u16>u8 | w -- key ; w >= $80, not a surrogate
	$800 <? ( dup 6 >> $c0 or swap $3f and $80 or 8 << or ; )
	dup 12 >> $e0 or
	over 6 >> $3f and $80 or 8 << or
	swap $3f and $80 or 16 << or ;

:u16pair>u8 | hi lo -- key ; surrogate pair -> 4 bytes
	$dc00 - swap $d800 - 10 << + $10000 +
	dup 18 >> $f0 or
	over 12 >> $3f and $80 or 8 << or
	over 6 >> $3f and $80 or 16 << or
	swap $3f and $80 or 24 << or ;

:u16hi | hi -- key ; the low surrogate is in the next record
	stdin 'ne GetNumberOfConsoleInputEvents 
	ne 0? ( 2drop 0 ; ) drop
	stdin 'eventBuffer 1 'ne ReadConsoleInput
	'eventBuffer 14 + w@ u16pair>u8 ;

:u16key | w -- key
	$80 <? ( ; )
	$d800 $dbff in? ( u16hi ; )
	$dc00 $dfff in? ( drop 0 ; )
	u16>u8 ;

::evtkey | -- key 
	'eventBuffer dup 4 + c@ 0? ( nip ; ) drop
	14 + w@ $1b <>? ( u16key ; ) 
	56 << ( 8 >> 
	    stdin 'ne GetNumberOfConsoleInputEvents 
		ne 1? drop
		stdin 'eventBuffer 1 'ne ReadConsoleInput
		'eventBuffer 14 + c@ 1? 56 << or ) drop
	( $ff nand? 8 >> ) ;

##evtmx ##evtmy
##evtmb
##evtmw
::evtmxy evtmx evtmy ;

| MOUSE_EVENT_RECORD:
|   COORD dwMousePosition;  | 2
|   DWORD dwButtonState;    | 6
|   DWORD dwControlKeyState;| 10
|   DWORD dwEventFlags;     | 14

| Mouse event flags:
| MOUSE_MOVED 0x0001
| DOUBLE_CLICK 0x0002    
| MOUSE_WHEELED 0x0004
| MOUSE_HWHEELED 0x0008

:evnmouse
	'eventBuffer 16 + c@ 
	1 =? ( drop 'eventBuffer 4 + w@+ 1+ 'evtmx !  w@ 1+ 'evtmy ! ; )
	4 =? ( drop 'eventBuffer 8 + d@ 23 >> 1 or 'evtmw ! ; )
	drop 'eventBuffer 8 + d@ 'evtmb ! ;

::inevt | -- type | check for event (no wait)
	0 'evtmw !
	getEvent
    4 =? ( drop evtsize ; ) | Handle resize event
	2 >? ( drop inevt ; ) 
	2 =? ( evnmouse )
	;	

::getevt | -- type | wait for any event
	( inevt 0? drop 20 ms ) ;

::inkey | -- key | 0 if no key pressed
	inevt 1 =? ( drop evtkey ; ) drop 0 ;
	

|------- Console Mode Management -------
| Input Modes:
| ENABLE_ECHO_INPUT 0x0004
| ENABLE_INSERT_MODE 0x0020
| ENABLE_LINE_INPUT 0x0002
| ENABLE_MOUSE_INPUT 0x0010
| ENABLE_PROCESSED_INPUT 0x0001
| ENABLE_QUICK_EDIT_MODE 0x0040
| ENABLE_WINDOW_INPUT 0x0008
| ENABLE_VIRTUAL_TERMINAL_INPUT 0x0200

| Output Modes:
| ENABLE_PROCESSED_OUTPUT 0x0001
| ENABLE_WRAP_AT_EOL_OUTPUT 0x0002
| ENABLE_VIRTUAL_TERMINAL_PROCESSING 0x0004
| DISABLE_NEWLINE_AUTO_RETURN 0x0008
| ENABLE_LVB_GRID_WORLDWIDE 0x0010

::.enable-mouse | the mouse events are always on (see .reterm)
::.disable-mouse
	;
	
|------- Cleanup -------
#smin #smout #scp #socp #sok	| console modes and code pages before .reterm, sok = 1 if saved

::os.free | -- | restore the console modes and code pages (the console stays open)
	sok 1? ( 
		stdin smin SetConsoleMode drop 
		stdout smout SetConsoleMode drop 
		scp SetConsoleCP
		socp SetConsoleOutputCP
		0 'sok ! ) drop
	stdin FlushConsoleInputBuffer ;

|------- Initialization -------
::.reterm  | Set console modes for ANSI/VT sequences, UTF-8 and window events
	sok 0? ( 
		stdin 'smin GetConsoleMode drop 
		stdout 'smout GetConsoleMode drop
		GetConsoleCP 'scp !
		GetConsoleOutputCP 'socp !
		1 'sok ! ) drop
	stdin $298 SetConsoleMode drop | VT input + mouse + window input
	stdout $7 SetConsoleMode drop 
	65001 SetConsoleOutputCP  | Output UTF-8
	65001 SetConsoleCP | Input UTF-8
	stdin FlushConsoleInputBuffer ;
	
: 
	AllocConsole 
	-10 GetStdHandle 'stdin ! | STD_INPUT_HANDLE
    -11 GetStdHandle 'stdout ! | STD_OUTPUT_HANDLE
    -12 GetStdHandle 'stderr ! | STD_ERROR_HANDLE
	.reterm
	.getterminfo
	getrc 'prevrc ! 
	;
