# r3forth Library Reference

API reference for the r3forth libraries in `r3/lib/`.

Other docs: [util/ libraries](r3forth-util.md) · [lib/gui/ (GUI)](r3forth-rimm.md)

**Conventions:**
- Words are case-insensitive
- `::word` — exported word (public API)
- `##var` — exported mutable global variable
- Stack notation: `( inputs -- outputs )` — `.` suffix = 48.16 fixed-point, `.d` = 32.32 fixed-point
- Binary angle (`bangle`): `0`=0° `0.25`=90° `0.5`=180°
- `|WIN|` Windows only, `|LIN|` Linux only, `|MAC|` macOS only, `|WEB|` browser only; unmarked = cross-platform
- `^path` — dependency (include before this file)

---

## Table of Contents

### lib/ — Core Libraries

**Base**

1. [math.r3](#mathr3) — Fixed-point math, trig, float conversion
2. [dmath.r3](#dmathr3) — Double-precision (32.32) math
3. [str.r3](#strr3) — String operations
4. [mem.r3](#memr3) — Heap memory and formatted output
5. [core.r3](#corer3) — Time, files, directories and processes
6. [parse.r3](#parser3) — String parsing and number parsing
7. [rand.r3](#randr3) — Random number generators
8. [vec2.r3](#vec2r3) — 2D vector operations
9. [vec3.r3](#vec3r3) — 3D vector and quaternion operations
10. [color.r3](#colorr3) — Color space conversions and blending
11. [jul.r3](#julr3) — Julian date calculations
12. [trace.r3](#tracer3) — Debug tracing tools
13. [crc32.r3](#crc32r3) — Checksums (CRC32, Adler32)
14. [base64.r3](#base64r3) — Base64 encode/decode
15. [clipboard.r3](#clipboardr3) — Clipboard (platform-provided)

**Terminal**

16. [console.r3](#consoler3) — Terminal I/O with ANSI colors

**SDL2**

17. [sdl2.r3](#sdl2r3) — SDL2 window, renderer, events (cross-platform base)
18. [sdl2gfx.r3](#sdl2gfxr3) — SDL2 drawing primitives and sprites
19. [sdl2image.r3](#sdl2imager3) — SDL2_image: PNG/JPG/SVG loading
20. [sdl2ttf.r3](#sdl2ttfr3) — SDL2_ttf: TrueType font rendering
21. [sdl2mixer.r3](#sdl2mixerr3) — SDL2_mixer: audio playback
22. [sdl2net.r3](#sdl2netr3) — SDL2_net: TCP/UDP networking
23. [sdl2poly.r3](#sdl2polyr3) — Polygon and thick-line drawing
24. [sdlkeys.r3](#sdlkeysr3) — SDL2 keyboard constants
25. [vdraw.r3](#vdrawr3) — Virtual (pixel-callback) drawing

**OpenGL and 3D**

26. [sdl2gl.r3](#sdl2glr3) — OpenGL access via SDL2
27. [sdl2gl-const.r3](#sdl2gl-constr3) — OpenGL constants (included by sdl2gl.r3)

28. [glutil.r3](#glutilr3) — OpenGL utility helpers
29. [3d.r3](#3dr3) — 3D camera and projection
30. [3dgl.r3](#3dglr3) — 4×4 matrix stack for OpenGL

**Old GUI (see rimm)**

31. [gui.r3](#guir3) — Base immediate-mode GUI (SDL2)
32. [input.r3](#inputr3) — Text input widget

**System**

33. [memshare.r3](#memsharer3) — Cross-process shared memory
34. [memavx.r3](#memavxr3) — AVX-accelerated buffer conversion |WIN|
35. [netsock.r3](#netsockr3) — High-level socket wrapper
36. [webcam.r3](#webcamr3) — Webcam capture (cross-platform)

### lib/win/ — Windows System Bindings
37. [win/kernel32.r3](#winkernel32r3) — Win32 API bindings
38. [win/clipboard.r3](#winclipboardr3) — Win32 clipboard
39. [win/win-term.r3](#winwin-termr3) — Windows console terminal
40. [win/inet.r3](#wininetr3) — WinInet HTTP download
41. [win/winhttp.r3](#winwinhttpr3) — WinHTTP HTTP client
42. [win/winsock.r3](#winwinsockr3) — Winsock2 raw bindings
43. [win/ws2.r3](#winws2r3) — Winsock2 with ws2- prefix
44. [win/urlmon.r3](#winurlmonr3) — URL download helper
45. [win/ffmpeg.r3](#winffmpegr3) — FFmpeg video playback |WIN|
46. [win/debugapi.r3](#windebugapir3) — Windows debug API

### lib/posix/ — Linux System Bindings
47. [posix/posix.r3](#posixposixr3) — POSIX syscall bindings
48. [posix/args.r3](#posixargsr3) — Command line arguments and environment |LIN|
49. [posix/lin-term.r3](#posixlin-termr3) — Linux terminal

### lib/mac/ — macOS System Bindings
50. [mac/posix.r3](#macposixr3) — macOS system calls |MAC|
51. [mac/mac-term.r3](#macmac-termr3) — macOS terminal |MAC|

### lib/web/ — Web (WASM) Bindings
52. [web/sdl2-web.r3](#websdl2-webr3) — SDL2 for the browser (Canvas2D) |WEB|
53. [web/web-term.r3](#webweb-termr3) — Terminal for the browser (xterm.js) |WEB|

> **util/ libraries** are in [r3forth-util.md](r3forth-util.md). **lib/gui/ (GUI)** is in [r3forth-rimm.md](r3forth-rimm.md).

---

## lib/ — Core Libraries

---

### math.r3

Fixed-point (48.16) arithmetic, trigonometry, statistics, and float32 conversion. Foundation library included by almost everything.

**No dependencies.**

#### Size Constants
```
##cell 8              -- cell size in bytes
```

#### Integer Helpers
```
::cell+ ( n -- n' )         add the cell size (8)
::ncell+ ( adr n -- adr' )  adr + n * 8 (address of cell n of a table)
::1+ ( n -- n+1 )           increment
::1- ( n -- n-1 )           decrement
::2/ ( n -- n/2 )           arithmetic shift right by 1 (rounds toward minus infinity)
::2* ( n -- n*2 )           shift left by 1
```

#### 48.16 Fixed-Point Arithmetic
All values with `.` suffix are 48.16 fixed-point (integer × 65536).
```
::*.s ( a b -- c )     fixed point multiply (a*b >> 16), only for small numbers: the product must fit in 64 bits
::*. ( a b -- c )      fixed point multiply (a*b >> 16 with a 128-bit product), rounds toward minus infinity
::*.f ( a b -- c )     like *. but rounds toward zero
::/. ( a b -- c )      fixed point divide ((a << 16) / b with a 128-bit intermediate)
::2/. ( a -- a/2 )     divide by 2 rounding toward zero
::ceil ( fix -- int )  round up to an integer
::int. ( fix -- int )  integer part (shift right 16, rounds toward minus infinity)
::fix. ( int -- fix )  integer to 48.16 fixed point (shift left 16)
::sign ( v -- v s )    s = 1 if v >= 0, -1 if v < 0
```

#### Trigonometry (binary angles)
Binary angle: `0`=0°, `0.25`=90°, `0.5`=180°, `1.0`≈360°. Results are 48.16 fixed-point in range -1.0..1.0.
```
::sin ( bangle -- r )                    sine of a binary angle (1.0 = full turn); r is fixed point -1.0..1.0
::cos ( bangle -- r )                    cosine of a binary angle (1.0 = full turn); r is fixed point -1.0..1.0
::tan ( bangle -- r )                    tangent of a binary angle (fixed point)
::sincos ( bangle -- sin cos )           sine and cosine (cos on top)
::atan2 ( x y -- bangle )                angle of the vector (x,y) as binary angle: 0 for +x, 0.25 for +y; fast, low precision
::polar ( bangle len -- dx dy )          dx = sin*len, dy = cos*len
::polar2 ( len bangle -- dx dy )         like polar with len and bangle swapped
::xy+polar ( x y bangle r -- x' y' )     move the point by r in the direction bangle: x += sin*r, y += cos*r
::xy+polar2 ( x y r bangle -- x' y' )    like xy+polar with r and bangle swapped
::ar>xy ( xc yc bangle r -- xc yc x y )  point at distance r and direction bangle from the center xc yc (the center is kept)
```

#### Distance and Geometry
```
::distfast ( dx dy -- dist )  approximate distance: max*31/32 + min*3/8 (rough for small integers)
::average ( x y -- v )        (x+y)/2 rounded down, without overflow
```

#### Min/Max/Clamp
```
::min ( a b -- m )            the smaller one
::max ( a b -- m )            the larger one
::clamp0max ( v max -- v )    v limited to 0..max
::clamps16 ( v -- v )         v limited to -32768..32767
::between ( v min max -- n )  n < 0 if v is outside min..max, n >= 0 if inside
```

#### Advanced Math
```
::msb ( x -- n )             index (0-63) of the most significant bit; undefined for 0
::sqrt. ( x -- r )           square root of a fixed point number (0 if x <= 0)
::log2. ( y -- r )           base 2 logarithm of a fixed point number (0 if y <= 0)
::pow2. ( y -- r )           2 to the power y (fixed point)
::pow. ( x y -- r )          x to the power y (fixed point; 0 if x = 0)
::root. ( x n -- r )         nth root of x (fixed point); n is fixed point too: 3.0 for the cube root
::ln. ( x -- r )             natural logarithm (fixed point)
::exp. ( x -- r )            e to the power x (fixed point)
::tanh. ( x -- r )           hyperbolic tangent (fixed point)
::fastanh. ( x -- r )        fast approximation of tanh (piecewise polynomial)
::gamma. ( x -- r )          gamma function, approximation (fixed point)
::beta. ( x y -- r )         beta function, approximation (fixed point; 0 if x or y < 0)
::cubicpulse ( c w x -- v )  smooth bump (Inigo Quilez): 1.0 at x = c, 0 when |x-c| >= w (fixed point)
::pow ( base exp -- r )      integer power (exp >= 0)
```

#### Bit Utilities
```
::bswap32 ( v -- vs )   swap the 4 low bytes; the upper bits of the result are garbage (mask with $ffffffff)
::bswap64 ( v -- vs )   swap the 8 bytes
::nextpow2 ( v -- p2 )  smallest power of 2 that is >= v (0 for 0)
```

#### Integer Multiply/Divide Shortcuts
```
::6*  ::6/  ::6mod ::10* :10/  ::10/mod 
```

#### Float32 Conversions
```
::i2fp ( i -- fp )                 integer to float32 bits (in the low 32 bits)
::f2fp ( fix -- fp )               48.16 fixed point to float32 bits (in the low 32 bits)
::fp2f ( fp -- fix )               float32 bits to 48.16 fixed point; negative values need fp sign-extended to 64 bits (as d@ reads it)
::fp2i ( fp -- int )               float32 bits to integer, truncated; negative values need fp sign-extended like in fp2f
::fp16f ( fp16 -- fix )            half float (16 bits) to 48.16 fixed point; negative values need the 16 bits sign-extended (as w@ reads it)
::f2fp24 ( f -- fp )               40.24 fixed point to float32 bits
::fp2f24 ( fp -- f )               float32 bits to 40.24 fixed point; negative values need fp sign-extended like in fp2f
::byte>float32N ( byte -- float )  byte 0..255 to float32 normalized 0..1
::float32N>byte ( f32 -- byte )    float32 normalized 0..1 to byte 0..255, rounded (negative gives 0, >= 1.0 gives 255)
```

---

```
::ndword+ ( adr n -- adr' )          adr + n * 4 (address of dword n of a table)
::nword+ ( adr n -- adr' )           adr + n * 2 (address of word n of a table)
::dir2vec ( dx dy -- vx vy )         unit vector (length 1.0, fixed point) of the direction dx dy; 0 0 gives 0 0
::sdir2vec ( scale dx dy -- vx vy )  like dir2vec multiplied by scale (fixed point)
::atan2x ( x y -- bangle )           like atan2 but more precise
::ctz ( x -- n )                     number of trailing zero bits (64 if x = 0)
::10/ ( n -- n/10 )                  divide by 10 (multiplies by the reciprocal, rounds toward minus infinity)
::1000000/ ( n -- n/1000000 )        divide by one million (multiplies by the reciprocal)
::memfloat ( cnt adr -- )            convert in place cnt 32-bit fixed point values at adr to float32
::mem2float ( cnt src dst -- )       convert cnt 64-bit fixed point values at src to float32 (4 bytes each) at dst
::memd2float ( cnt src dst -- )      convert cnt 32-bit fixed point values at src to float32 (4 bytes each) at dst
```

---

### dmath.r3

Double-precision 32.32 fixed-point math. Higher precision version of math.r3.

**Dependencies:** `^r3/lib/math.r3`, `^r3/lib/str.r3`

All `.d` words operate on 32.32 fixed-point values (integer × 2^32).

```
::*.d ( a b -- c )        32.32 fixed point multiply (rounds toward minus infinity)
::*.df ( a b -- c )       like *.d but rounds toward zero
::/.d ( a b -- c )        32.32 fixed point divide
::ceil.d ( a -- int )     round up to an integer (the result is an integer, not 32.32)

-- Conversions --
::.d>i ( a -- int )       integer part (shift right 32, rounds toward minus infinity)
::i>.d ( int -- a )       integer to 32.32 fixed point
::f>.d ( fix -- a )       48.16 fixed point (math.r3) to 32.32
::.d>f ( a -- fix )       32.32 fixed point to 48.16 (math.r3)

-- Trig --
::sin.d ( bangle -- r )   sine of a binary angle in 32.32 (1.0 = full turn); error under 2e-10 (1 LSB)
::cos.d ( bangle -- r )   cosine of a binary angle in 32.32 (1.0 = full turn); error under 2e-10 (1 LSB)
::tan.d ( bangle -- r )   tangent, rough approximation
::tan.dc ( bangle -- r )  tangent as sin/cos

-- Higher math --
::sqrt.d ( x -- r )       square root in 32.32 (all 32 fractional bits, rounded to nearest; 0 if x <= 0)
::log2.d ( x -- r )       base 2 logarithm in 32.32 (0 if x <= 0)
::pow2.d ( y -- r )       2 to the power y in 32.32
::pow.d ( x y -- r )      x to the power y (0 if x = 0)
::root.d ( x n -- r )     nth root of x (n in 32.32, 3.0 for the cube root); 0 if x <= 0
::ln.d ( x -- r )         natural logarithm in 32.32
::exp.d ( x -- r )        e to the power x in 32.32
::tanh.d ( x -- r )       hyperbolic tangent in 32.32
::gamma.d ( x -- r )      gamma function (BUG: the Stirling step adds x instead of subtracting it and the x <= 0 branch lacks exp.d; gamma 5 gives 3.73 instead of 24)
::beta.d ( x y -- r )     beta function (BUG: same Stirling problem as gamma.d; beta 2 3 gives 0.0129 instead of 0.0833)

```

---

```
::str>f.d ( adr -- adr' fix )  skip blanks and read a decimal number with sign and fraction (-43.04) as 32.32; 0 if there is no number
::f32! ( "str" 'var -- )       read the decimal number of the text and store it (32.32) at 'var
```

---

### str.r3

String manipulation words. Strings are zero-terminated (C style).

**Dependencies:** `^r3/lib/math.r3`

```
-- Copy and Concatenate --
::strcpyl ( src des -- ndes )         copy string src (with its 0) to des, ndes = address after the final 0
::strcpy ( src des -- )               copy string src (with its 0) to des
::strcat ( src des -- )               append string src to the end of string des
::strcpylnl ( src des -- ndes )       copy src to des up to CR, LF or 0, add a 0; ndes = address after it
::strcpyln ( src des -- )             copy a line of src to des (up to CR, LF or 0), add a 0
::copynom ( dst src -- )              copy the first word of src (up to a char <= 32) to dst, add a 0
::copystr ( dst src -- )              copy src to dst up to the first " (not included), add a 0
::strpath ( src dst -- )              copy the path of src to dst (all before the last /, without it)

-- Case --
::toupp ( c -- C )                    clear bit 5: a-z to A-Z, no range check (only for letters)
::tolow ( C -- c )                    set bit 5: A-Z to a-z, no range check (only for letters)

-- Length / Count --
::count ( s1 -- s1 cnt )              string length in bytes, reading 8 bytes at a time
::utf8count ( str -- str count )      number of UTF-8 characters of str
::utf8ncpy ( str 'dst cnt -- 'end )   copy cnt UTF-8 chars of str to 'dst; 'end is after the last byte, no 0 added
::utf8bytes ( str cnt -- str bytes )  byte length of the first cnt UTF-8 chars of str (up to the final 0)

-- Comparison --
::= ( s1 s2 -- 1/0 )                  1 if s1 equals s2 ignoring case; s2 may continue after a blank
::=s ( s1 s2 -- 1/0 )                 1 if the first word of s1 equals the first word of s2, ignoring case
::=w ( s1 s2 -- 1/0 )                 like =s but ASCII only: a byte >= 128 ends the word (use =s for UTF-8)
::cmpstr ( a b -- n )                 compare strings (case-sensitive): <0 if a<b, 0 if equal, >0 if a>b
::=pre ( adr "str" -- adr 1/0 )       1 if the string at adr starts with "str", ignoring case
::=pos ( s1 ".pos" -- s1 1/0 )        1 if s1 ends with ".pos", ignoring case
::=lpos ( lstr ".pos" -- str 0/1) ends-with, lstr is end pointer

-- Search --
::findchar ( adr char -- adr'/0 )     address of the first char in the string at adr, 0 if not found
::findstr ( adr "text" -- adr'/0 )    address of the first "text" in the string at adr, 0 if not found
::findstri ( adr "text" -- adr'/0 )   like findstr ignoring case

-- Number Formatting --
::.d ( val -- str )                   signed integer to decimal string
::.b ( bin -- str )                   binary string of val, unsigned
::.h ( hex -- str )                   hexadecimal string of val, uppercase, no prefix, unsigned
::.o ( oct -- str )                   octal string of val, unsigned
::.f ( fix -- str )                   48.16 fixed point to decimal string with 4 decimals, rounded
::.fd ( fix -- str )                  32.32 fixed point to decimal string with 8 decimals, rounded
```

---

```
::utf8c? ( c -- flag )                      0 if c is a UTF-8 continuation byte (10xxxxxx), else not 0
::utf8len ( c -- n )                        length (1-4) of the UTF-8 sequence that starts with byte c, 0 if invalid
::utf8skip ( adr -- adr' )                  skip the continuation bytes at adr
::utf8next ( adr -- adr' )                  address of the next UTF-8 character (stays at the final 0)
::utf8lead ( adr -- adr' )                  go back to the first byte of the character that contains adr
::utf8prev ( adr -- adr' )                  address of the previous UTF-8 character
::utf8@+ ( adr -- adr' cp )                 read the UTF-8 character at adr as a code point; an invalid byte is returned as is
::utf8!+ ( cp adr -- adr' )                 write code point cp as UTF-8 (1 to 4 bytes) at adr, no 0
::rfindstri ( start "text" adr -- adr'/0 )  search "text" backwards from adr down to start, ignoring case; 0 if none
::.f2 ( fix -- str )                        48.16 fixed point to decimal string with 2 decimals, rounded
::.f1 ( fix -- str )                        48.16 fixed point to decimal string with 1 decimal, rounded
::.r. ( str width -- str' )                 pad on the left with spaces up to width chars; str comes from .d .h .f ...
::trim ( adr -- adr' )                      skip chars <= 32; adr' is the first one > 32 or the final 0
::trimc ( char adr -- adr' )                address of the first char found, or of the final 0 if none
::trimcar ( adr -- adr' c )                 skip chars <= 32 and read the next char c (0 at the end); adr' is after c
::trimstr ( adr -- adr' )                   address of the closing " of the string text at adr ("" is escaped quote)
::>>cr ( adr -- adr' )                      address of the next CR or LF, or of the final 0
::>>0 ( adr -- adr' )                       address after the next 0 (the next string of a list of strings)
::l0count ( list -- cnt )                   number of strings of a list of 0-terminated strings (the list ends with an empty string)
::n>>0 ( adr n -- adr' )                    skip n strings of a list of 0-terminated strings
::only10 ( adr -- 'end )                    in place, change CRLF, CR and LFCR to LF; 'end is after the final 0
::only13 ( adr -- 'end )                    in place, change CRLF, LF and LFCR to CR; 'end is after the final 0
::>>sp ( adr -- adr' )                      address of the next char <= 32 (blank), or of the final 0
::>>str ( adr -- adr' )                     address after the closing " of the string text at adr ("" is escaped quote)
```

---

### mem.r3

Heap memory management and formatted print words. Provides `here` as a bump-pointer allocator with mark/empty for temporary use.

`here` is a value; change it with `'here !` or `'here +!`. Library start words reserve from `here`, so it is normally above `mem` when the program starts. `empty` without a mark goes back to `mem` and releases those reservations too. `align8`, `align16`, `align32` round an address up. See *Dynamic Memory* in `r3forth-manual.md`.

**Dependencies:** `^r3/lib/str.r3`, `^r3/lib/core.r3`

```
##here ( 'addr )            current heap top pointer

-- Store to Heap --
::, ( d -- )                write a 32-bit value at here, advance here by 4
::,c ( c -- )               write a byte at here, advance here by 1
::,w ( w -- )               write a 16-bit value at here, advance here by 2
::,q ( q -- )               write a 64-bit value at here, advance here by 8
::,s ( str -- )             write the string str at here, without its final 0
::,word ( str -- )          write the first word of str (up to a char <= 32) at here, no 0

-- Formatted Append to Heap --
::,2d ( n -- )              write n as decimal text; if n < 10 a 0 is written first (use for 2-digit fields)
::,d ( n -- )               write n as decimal text (see .d)
::,h ( n -- )               write n as hexadecimal text, uppercase (see .h)
::,b ( n -- )               write n as binary text (see .b)
::,f ( fix -- )             write the 48.16 fixed point as decimal text with 4 decimals (see .f)
::,ifp ( i -- )             write the integer i as a float32 (4 bytes)
::,ffp ( fix -- )           write the 48.16 fixed point as a float32 (4 bytes)
::,cr ( -- )                write a CR (13)
::,eol ( -- )               write a 0 byte (end of string)
::,sp ( -- )                write a space
::,nl ( -- )                write CR LF
::,nsp ( n -- )             write n spaces

-- Alignment --
::align32 ( mem -- mem' )   round mem up to a multiple of 32
::align16 ( mem -- mem' )   round mem up to a multiple of 16
::align8 ( mem -- mem' )    round mem up to a multiple of 8

-- Heap Management --
::mark ( -- )               save here on the memory stack (64 levels at most); undo it with empty
::empty ( -- )              restore here to the last mark and drop it (to the start of free memory if none)
::savemem ( "file" -- )     save to file the memory written since the last mark
::sizemem ( -- size )       bytes written since the last mark
::memsize ( -- mem size )   address of the last mark and bytes written since it
::savememinc ( "file" -- )  append to file what was written since the previous call (the first time, since the last mark)
::cpymem ( 'dst -- )        copy to 'dst the memory written since the last mark
```

---

```
::,line ( str -- )               write the first line of str (up to CR or LF, not included) at here, no 0
::appendmem ( "file" -- )        append to file the memory written since the last mark
::,print ( p p .. "" -- )        write formatted text at here (no 0); the first % takes the last value pushed. %d %h %b %o number, %s str, %w word, %l line, %k char, %f %m %a fixed point 4/2/1 decimals, %p 32.32 8 decimals, %i %j fixed int/frac part, %% percent, %. CR
::sprint ( p p .. "" -- adr )    like ,print into a shared 4 KB buffer, with a final 0; valid until the next sprint/sprintln
::sprintln ( p p .. "" -- adr )  like sprint, ending with CR LF
```

---

### core.r3

Time, files, directories and processes for all platforms. The platform code is selected with `|WIN|`, `|LIN|` and `|MAC|`.

**Dependencies:** `^r3/lib/str.r3`, `^r3/lib/posix/posix.r3` |LIN|, `^r3/lib/win/kernel32.r3` |WIN|, `^r3/lib/mac/posix.r3` |MAC|

```
-- Time --
::ms ( ms -- )      sleep for ms milliseconds
::msec ( -- msec )  milliseconds counter (monotonic clock; Windows: since the system start)

-- Date and time --
::time ( -- hms )           current local time as hour<<16 | minute<<8 | second
::date ( -- ymd )           current local date as year<<16 | month<<8 | day
::sysdate ( -- 'timedate )  current local date and time (read it with date.* and time.*; shared buffer)
::date.d ( adr -- day )     day of the month (1..31) of a timedate (from filetimeD, sysdate, FWRITEDT ...)
::date.dw ( adr -- dw )     day of the week of a timedate (0 = Sunday)
::date.m ( adr -- month )   month (1..12) of a timedate
::date.y ( adr -- year )    year (4 digits) of a timedate
::time.ms ( adr -- ms )     milliseconds of a timedate (always 0 on Linux/Mac)
::time.s ( adr -- sec )     seconds of a timedate
::time.m ( adr -- min )     minutes of a timedate
::time.h ( adr -- hour )    hours of a timedate

-- Files --
::load ( 'from "filename" -- 'to )    read the whole file into memory at 'from; 'to = address after the last byte read ('from if it can't be opened), no 0 added
::save ( 'from cnt "filename" -- )    write cnt bytes from 'from to a file (created or truncated)
::append ( 'from cnt "filename" -- )  append cnt bytes from 'from to a file (created if missing)
::delete ( "filename" -- )            delete the file
::filexist ( "file" -- 0=no )         not 0 if the file exists, 0 if it does not

-- File information --
::fileinfo ( "file" -- 0=not exist )  load the information of a file (for fileisize, fileijul, file*time); 0 if it does not exist
::fileisize ( -- size )               size in bytes of the file of the last fileinfo
::fileijul ( -- jul )                 julian day number of the last write date (UTC) of the file of the last fileinfo
::filecreatetime ( -- 'time )         address of the creation time of the last fileinfo (status change time on Linux); use filetimeD
::filelastactime ( -- 'time )         address of the last access time of the last fileinfo; use filetimeD
::filelastwrtime ( -- 'time )         address of the last write time of the last fileinfo; use filetimeD
::filetimeD ( 'time -- 'timedate )    convert a time address (file*time) to local date and time, read it with date.* and time.* (shared buffer)

-- Directory listing --
::ffirst ( "path" -- entry/0 )   start a directory listing, returns the first entry or 0 if none; Windows needs "path//*", the other systems the plain path
::fnext ( -- entry/0 )           next entry of the directory listing, 0 at the end
::findata ( -- adr )             address of the data of the directory search
::FNAME ( adr -- adrname )       address of the name of a directory entry (from ffirst/fnext)
::FDIR ( adr -- 1/0 )            1 if the directory entry is a directory
::FSIZEF ( adr -- sizebytes )    size in bytes of a directory entry (Linux/Mac: only of the current entry, until the next fnext)
::FCREADT ( adr -- 'timedate )   creation date of a directory entry (Linux: status change date; only the current entry)
::FLASTDT ( adr -- 'timedate )   last access date of a directory entry (Linux/Mac: only the current entry)
::FWRITEDT ( adr -- 'timedate )  last write date of a directory entry (Linux/Mac: only the current entry)

-- Processes --
::sys ( "" -- )       run a command line and wait for it to end
::sysnew ( "" -- )    run a command line (Windows: in a new console)
::sysdebug ( "" -- )  run a program as a debugged process (Windows only)
```

---

### parse.r3

Parse numbers and tokens from strings.

**Dependencies:** `^r3/lib/math.r3`, `^r3/lib/str.r3`

```
::str$>nro ( adr -- adr' nro )      hexadecimal digits at adr (no $ prefix), stops at the first other char; adr' = that char
::str%>nro ( adr -- adr' nro )      binary digits at adr (no % prefix; also . counts as 0 and / as 1), stops at the first other char
::str>nro ( adr -- adr' nro )       number at adr: 1234 $12f %101 -12 (no leading blanks); adr' = first char after it, nro = 0 if there is none
::?sint ( adr -- adr' nro )         signed decimal integer at adr (+ or - optional); adr' = first char after the digits
::?numero ( str -- str' nro flag )  like str>nro, flag = 1 if the number ends at a blank or the end of the string, else 0
::str>fix ( adr -- adr' fix )       same as str>fnro: 48.16 fixed point (-43.04 gives $ffffffffffd4f5c3)
::getnro ( adr -- adr' nro )        skip blanks, then a decimal integer (+ or - optional); no $ or % forms
::str>fnro ( adr -- adr' fix )      skip blanks, then a decimal number with optional fraction (-43.04) as 48.16 fixed point
::str>anro ( adr -- adr' n )        any number: an integer (decimal, $hex, %bin) if it ends at a blank, else a decimal with fraction as 48.16 fixed point
::getfenro ( adr -- adr' fix )      skip blanks, decimal with fraction and optional exponent (1.5e3, the . is required before the e) as 48.16 fixed point
::isHex ( adr -- 3/0 )              3 if the chars at adr (just after the $) are hex digits up to a blank or the end, else 0
::isBin ( adr -- 2/0 )              2 if the chars at adr (just after the %) are binary digits up to a blank or the end, else 0
::isNro ( adr -- type/0 )           type of the number at adr (up to a blank or the end): 1 decimal, 2 binary, 3 hexadecimal, 4 fixed point, 0 not a number
::scanp ( adr "str" -- adr'/0 )     adr' = address after "str" if the text at adr starts with it, 0 if not
::scanstr ( adr 'str -- adr' )      copy the chars at adr to 'str up to a control char (<= 31), no 0 added; adr' = that char; 0 if adr is 0
::scannro ( adr 'nro -- adr' )      skip blanks, read a number (see ?numero) and store it at 'nro; adr' = address after it, adr itself if there is no number
::scanc ( c adr -- adr'/0 )         address of the first char c found at adr, 0 if not found (or adr is 0)
::scann ( adr "str" -- adr'/0 )     address after "str" found at adr; only the first occurrence of the first char of str is tried; 0 if not found
```

---

### rand.r3

Random number generators. Two independent generators: a fast 8-bit one and a full 64-bit one.

**No dependencies.**

```
##seed8 ( initial seed )          seed for 8-bit generator
##seed ( initial seed )           seed for 64-bit generator

::rand8 ( -- r8 )                 fast 8-bit random number 0..255 (shift register on seed8)
::rerand ( s1 s2 -- )             set the seed of rand, rnd and rndmax from two values
::rand ( -- rand )                64-bit random number (multiply-add generator on seed), can be negative
::randmax ( max -- rand )         random number 0..max-1 (max itself is never returned)
::randminmax ( min max -- rand )  random number min..max-1 (max itself is never returned)
::rnd ( -- rand )                 64-bit random number (from the seed variable), can be negative
::rndmax ( max -- rand )          like randmax but using rnd: 0..max-1
::rndminmax ( min max -- rand )   like randminmax but using rnd: min..max-1
::rnd128 ( -- n )                 64-bit random number (xorshift128+, its own state)
::loopMix128 ( -- rand )          64-bit random number (LoopMix128 generator by Daniel Cota, its own state)
```

---

### vec2.r3

2D vector math. Vectors are 2-cell structures `{x y}` (48.16 fixed-point).

**Dependencies:** `^r3/lib/math.r3`

```
::v2= ( 'v1 'v2 -- )        v1 = v2 (copy)
::v2+ ( 'v1 'v2 -- )        v1 = v1 + v2
::v2- ( 'v1 'v2 -- )        v1 = v1 - v2
::v2+* ( m 'v1 'v2 -- )     v1 = v1 + v2 * m (m fixed point)
::v2-* ( m 'v1 'v2 -- )     v1 = v1 - v2 * m (m fixed point)
::v2* ( 'v1 n -- )          v1 = v1 * n (n fixed point)
::v2/ ( 'v1 n -- )          v1 = v1 / n (n fixed point; n = 0 crashes)
::v2len ( 'v -- m )         length of the vector (fixed point)
::v2nor ( 'v -- )           scale the vector to length 1.0 (a zero vector crashes)
::v2lim ( 'v lim -- )       limit the length of the vector to lim (fixed point)
::v2rot ( 'v bang -- )      x' = x*sin - y*cos, y' = x*cos + y*sin
::v2dot ( 'v1 'v2 -- dot )  dot product (fixed point)
::v2perp ( 'dst 'src -- )   dst = (-src.y, src.x): src turned 90 degrees counter-clockwise
```

---

### vec3.r3

3D vector math and quaternion operations. Vectors are 3-cell structures `{x y z}`.

**Dependencies:** `^r3/lib/math.r3`

```
-- 3D Vectors --
::v3len ( 'v -- l )                  length of the 3d vector (fixed point)
::v3nor ( 'v -- )                    scale the vector to length 1.0 (a zero vector stays 0 0 0)
::v3ddot ( 'v1 'v2 -- r )            dot product v1.v2 (fixed point)
::v3vec ( 'v1 'v2 -- )               v1 = v1 x v2 (cross product)
::v3- ( 'v1 'v2 -- )                 v1 = v1 - v2
::v3+ ( 'v1 'v2 -- )                 v1 = v1 + v2
::v3* ( 'v1 s -- )                   v1 = v1 * s (s fixed point)
::v3= ( 'v1 'v2 -- )                 v1 = v2 (copy)

::normInt2Fix ( x y z -- xf yf zf )  normalize the integer vector x y z (values on the stack) to a fixed point unit vector (0 0 0 stays 0 0 0)
::normFix ( x y z -- x y z )         normalize the fixed point vector x y z (values on the stack) to length 1.0 (0 0 0 stays 0 0 0)

-- Quaternions (4-cell: x y z w) --
::q4= ( 'q1 'q2 -- )                 q1 = q2 (copy of the 4 cells x y z w)
::q4W ( 'q 'dest -- )                copy x y z of q to dest and set w = -sqrt(|1 - x*x - y*y - z*z|)
::q4dot ( 'q1 'q2 -- dot )           4d dot product of two quaternions (fixed point)
::q4inv ( 'q 'dest -- )              dest = inverse of q (its conjugate divided by dot(q,q))
::q4conj ( 'q 'dest -- )             dest = conjugate of q (-x -y -z w)
::q4len ( 'q -- len )                length of the quaternion (fixed point)
::q4nor ( 'q -- )                    normalize the quaternion to length 1.0 (a zero quaternion becomes the identity 0 0 0 1.0)
```

---

```
::v3+* ( 'v1 'v2 s -- )                   v1 = v1 + v2 * s (s fixed point)
::v3rotX ( 'dst 'src angle -- )           dst = src rotated around the X axis (angle: 1.0 = full turn): y' = y*cos - z*sin, z' = y*sin + z*cos
::v3rotY ( 'dst 'src angle -- )           dst = src rotated around the Y axis (angle: 1.0 = full turn): x' = x*cos + z*sin, z' = z*cos - x*sin
::v3rotZ ( 'dst 'src angle -- )           dst = src rotated around the Z axis (angle: 1.0 = full turn): x' = x*cos - y*sin, y' = x*sin + y*cos
::v3rotAxis ( 'dst 'src 'axis angle -- )  dst = src rotated around the vector axis, which must be a unit vector (angle: 1.0 = full turn)
::q4lenf ( 'q -- 1/len )                  fast approximation of 1/length, only good for lengths near 1
::q4norf ( 'q -- )                        fast normalization with q4lenf, only for quaternions already near unit length
::q4integrate ( 'q 'omega dt -- )         advance quaternion q by the angular velocity vector omega during dt (fixed point), then renormalize with q4norf
```

---

### color.r3

Color space conversions, blending, and manipulation. Colors are packed 32-bit ARGB.

**Dependencies:** `^r3/lib/math.r3`

```
-- Byte Order --
::swapcolor ( color -- swapcolor )   swap the red and blue channels of a 32-bit color ($AARRGGBB to $AABBGGRR)
::bgr2rgb ( BGR -- RGB )             swap the red and blue channels of a 24-bit color (the alpha byte is dropped)

-- Mixing --
::colavg ( a b -- c )                per-byte average of two 32-bit colors, rounded up
::col50% ( c1 c2 -- c )              50% mix of two 24-bit colors
::col25% ( c1 c2 -- c )              75% of c1 plus 25% of c2 (24-bit colors)
::col33% ( c1 c2 -- c )              roughly 67% of c1 plus 33% of c2 (24-bit colors), made with bit masks
::colmix ( c1 c2 a -- c )            mix 24-bit colors: c1 + (c2-c1)*a/256, a = 0..255; the result is in the low 24 bits (upper bits have garbage)
::colmix4 ( c1 c2 a -- c )           like colmix for 12-bit colors $RGB: a = 0..255 (only its high 4 bits count); the result is in the low 12 bits
::blend2 ( c1 c2 i -- c )            per channel, high nibble only: (c1 >> i) + (c2 >> 1); i = 1 gives the 50% average
::diffrgb2 ( a b -- v )              sum of the absolute differences of the red, green and blue channels of two 24-bit colors

-- Color Shading --
::shadow8 ( color shadow -- color )  24-bit color scaled by shadow/256 per channel (shadow 0..255)
::light8 ( color light -- color )    add light to each channel of a 24-bit color, saturating at 255

-- Color Space Conversions --
::yuv2rgb ( y u v -- r g b )         video YUV (y 16..235, u v around 128) to RGB 0..255
::yuv32 ( y u v -- col )             like yuv2rgb but returns the packed color $RRGGBB
::hsv2rgb ( h s v -- rgb )           h s v in fixed point 0..1.0 (h: 1.0 is a full circle) to a packed color $RRGGBB
::rgb2hsv ( argb -- h s v )          packed color to h 0..1.0, s 0..1.0 and v = largest channel << 8 (0..$ff00); alpha is ignored
::rgb2ycocg ( r g b -- y co cg )     reversible YCoCg-R transform of 0..255 values (co and cg can be negative)
::ycocg2rgb ( y co cg -- r g b )     inverse of rgb2ycocg
::rgb2ycc ( RGB -- y co cg )         like rgb2ycocg from a packed color $RRGGBB
::rgb2yuv2 ( g b r -- y u v )        y = g + (b+r-2g)/4, u = b-g, v = r-g (note the order of the arguments)
::yuv2rgb2 ( y u v -- g b r )        inverse of rgb2yuv2
::RGB>Gbr ( R G B -- G b r )         G, B-G and R-G (the differences wrap to 0..255)
::Gbr>RGB ( G b r -- R G B )         inverse of RGB>Gbr

-- Packed Color Helpers --
::b2color ( col -- color )           12-bit color $RGB to 24-bit $RRGGBB (each nibble repeated)
::4bcol ( col -- color )             16-bit color $ARGB (4 bits per channel) to 32-bit $AARRGGBB (each nibble repeated)
::4bicol ( col -- color )            like 4bcol but the three color nibbles are read in reverse order (red and blue swapped)
```

---

```
::colmul ( c1 a -- c )   24-bit color scaled by a/256, a = 0..255; the result is in the low 24 bits (upper bits have garbage)
::colmul4 ( c1 a -- c )  like colmul for 12-bit colors $RGB: a = 0..15; the result is in the low 12 bits
```

---

### jul.r3

Julian day number calculations for date arithmetic.

**No dependencies.**

```
::date2jul ( d m y -- jul )  calendar date to Julian day
::jul2date ( jul -- d m y )  Julian day to calendar date
::date2day ( d m y -- num )  day of week number
::jul2day ( jul -- num )     Julian day to day of week
::date2daystr ( d m y -- )   print day name
::jul2daystr ( jul -- )      print day name from Julian
```

---

### trace.r3

Debug tracing and memory dump utilities. Outputs to console.

**Dependencies:** `^r3/lib/console.r3`

```
::<<trace ( -- )             print stack contents
::<<traceh ( -- )            print stack in hex
::<<memdump ( adr cnt -- )   hex dump of memory region
::<<memdumpc ( adr cnt -- )  hex dump with ASCII
::clearlog ( -- )            clear log
::filelog ( .. str -- )      write formatted data to log file
::<<memmap ( inimem -- )     display memory map from base
```

---

### crc32.r3

Checksum algorithms.

**No dependencies.**

```
::crc32 ( a n -- u )     a n - u
::crc32n ( a n p -- u )  a n p - u
::adler32 ( a n -- u )   a n - u
```

---

### base64.r3

Base64 encoding and decoding.

**Dependencies:** `^r3/lib/math.r3`

```
::base64decode ( src dest -- 'dest )      decode base64 string to binary
::base64encode ( len src dest -- 'dest )  encode binary to base64 string
```

---

### clipboard.r3

Clipboard access. Includes the platform bindings (`win/clipboard.r3`, `posix/posix.r3` or `mac/posix.r3`).

**Dependencies:** `^r3/lib/str.r3`

```
::copyclipboard ( 'mem cnt -- )   copy cnt bytes of text to the clipboard
::pasteclipboard ( 'mem -- )      paste the clipboard into 'mem
```

---

### console.r3

Terminal I/O with ANSI escape sequences. Uses buffered output for performance. All `.` prefix words output to the console buffer.

**Dependencies:** `^r3/lib/vtin.r3` |LIN| |MAC| |HAI| (it includes the backend of the system), `^r3/lib/win/win-term.r3` |WIN|, `^r3/lib/mem.r3`, `^r3/lib/parse.r3`

#### Key Code Constants
Named constants for ANSI/VT key sequences: `[ESC]`, `[ENTER]`, `[BACK]`, `[TAB]`, `[DEL]`, `[INS]`, `[UP]`, `[DN]`, `[RI]`, `[LE]`, `[PGUP]`, `[PGDN]`, `[HOME]`, `[END]`, `[F1]`..`[F12]`, `[SHIFT+*]` variants.

#### Output Buffer
```
::.cl ( -- )                 empty the output buffer without writing it
::.flush ( -- )              write the output buffer to the terminal and empty it
::.type ( str cnt -- )       add cnt bytes of str to the output buffer (it is flushed first if they do not fit)
::.emit ( char -- )          add a byte to the output buffer (flushes when full)
::.cr ( -- )                 add a new line (emits LF then CR)
::.sp ( -- )                 add a space
::.nch ( n char -- )         add char repeated n times, with the terminal repeat sequence (n >= 2, one-byte chars only)
::.write ( str -- )          add the string str to the output buffer
::.print ( p p .. "" -- )    add formatted text to the output buffer (same format codes as ,print; no flush)
::.println ( p p .. "" -- )  like .print, then a new line and a flush
::.lf ( -- )                  add a LF only (for pipes and scripts; .cr adds CR LF)
::.printlf ( p p .. "" -- )   like .print, then LF (no flush; end the program with .bye or .flush)
::.fwrite ( str -- )         like .write and flush
::.fprint ( p p .. "" -- )   like .print and flush
::.rep ( cnt "car" -- )      add the string car cnt times (multibyte safe)
```

#### Pipes and Exit
```
::.bye ( code -- )               flush the output, restore the terminal and end the program with that exit code
::.readline ( 'buf max -- 'buf/0 )  next line of stdin without the LF, up to max-1 bytes (the rest comes in the next call); 0 at the end of the input
::.readall ( -- str )            all the rest of stdin in free memory, ends with 0 (the memory is reserved)
```

#### Cursor Movement
```
::.home ( -- )       move the cursor to the top left corner
::.cls ( -- )        clear the screen and move the cursor to the top left corner
::.at ( x y -- )     move the cursor to column x, row y (1 is the first)
::.col ( x -- )      move the cursor to column x (1 is the first)
::.savec ( -- )      save the cursor position
::.restorec ( -- )   restore the saved cursor position
::.eline ( -- )      erase from the cursor to the end of the line
::.escreen ( -- )    erase from the cursor to the end of the screen
::.escreenup ( -- )  erase from the cursor to the beginning of the screen
::.nsp ( n -- )      add n spaces (n >= 2: it uses the repeat sequence)
```

#### Cursor Style
```
::.showc ( -- )   show the cursor
::.hidec ( -- )   hide the cursor
::.blc ( -- )     enable cursor blinking
::.unblc ( -- )   disable cursor blinking
::.ovec ( -- )    default cursor shape (blinking block)
::.insc ( -- )    cursor shape: blinking underscore
::.blockc ( -- )  cursor shape: steady block
::.underc ( -- )  cursor shape: steady underscore
```

#### Screen Buffers and Scrolling
```
::.alsb ( -- )            switch to the alternate screen buffer and flush
::.masb ( -- )            go back to the main screen buffer and flush
::.scrolloff ( rows -- )  limit the scrolling region to lines 1..rows
::.scrollon ( -- )        scrolling region back to the whole screen
```

#### ANSI Colors
Standard foreground: `.Black` `.Red` `.Green` `.Yellow` `.Blue` `.Magenta` `.Cyan` `.White` (and bright variants with `l` suffix).
Standard background: `.BBlack` `.BRed` `.BGreen` `.BYellow` `.BBlue` `.BMagenta` `.BCyan` `.BWhite`.
```
::.fc ( n -- )         set the foreground color n of the 256 color palette
::.bc ( n -- )         set the background color n of the 256 color palette
::.fgrgb ( r g b -- )  set the foreground true color (each 0..255)
::.bgrgb ( r g b -- )  set the background true color (each 0..255)
```

#### Text Attributes
`.Bold` `.Dim` `.Ital` `.Under` `.Blink` `.Rev` `.NRev` `.Hidden` `.Strike` `.Reset`

#### Input
```
::getch ( -- key )          flush the output and wait for a key, returns its code (see [ESC], [UP] ...)
::waitesc ( -- )            wait until the ESC key is pressed
::waitkey ( -- )            wait until any key is pressed
::.free ( -- )              restore the terminal: flush, mouse off, leave the alternate screen, reset colors, show the cursor, original modes (can be called twice)
##pad                       128-byte input scratch buffer
::.input ( -- )             read a line of text into pad (echo, UTF-8, up to 120 bytes); Enter accepts, ESC cancels leaving pad empty
::.printe ( p p .. "" -- )  like .print but each ^ is sent as ESC (to write control sequences)
::strcpybuf ( 'mem -- )     copy the output buffer (with a final 0) to 'mem and empty it
```

---

```
::.uemit ( cp -- )        add the Unicode code point cp, encoded as UTF-8, to the output buffer (invalid ones are ignored)
::.^[ ( -- )              add ESC [ (start of a terminal control sequence)
::.[w ( str -- )          add ESC [ and the string str (control sequence)
::.[p ( p p .. "" -- )    add ESC [ and formatted text (control sequence)
::.ndel ( n -- )          erase n characters from the cursor, the cursor does not move
::.Blackl ( -- )          set the bright foreground color black
::.Redl ( -- )            set the bright foreground color red
::.Greenl ( -- )          set the bright foreground color green
::.Yellowl ( -- )         set the bright foreground color yellow
::.Bluel ( -- )           set the bright foreground color blue
::.Magental ( -- )        set the bright foreground color magenta
::.Cyanl ( -- )           set the bright foreground color cyan
::.Whitel ( -- )          set the bright foreground color white
::.BBlackl ( -- )         set the bright background color black
::.BRedl ( -- )           set the bright background color red
::.BGreenl ( -- )         set the bright background color green
::.BYellowl ( -- )        set the bright background color yellow
::.BBluel ( -- )          set the bright background color blue
::.BMagental ( -- )       set the bright background color magenta
::.BCyanl ( -- )          set the bright background color cyan
::.BWhitel ( -- )         set the bright background color white
::.fg32 ( rgb -- )        set the foreground true color rrggbb
::.bg32 ( rgb -- )        set the background true color rrggbb
::.NBold ( -- )           text attribute: bold off
::.NItal ( -- )           text attribute: italic off
::.NUnder ( -- )          text attribute: underline off
::.Rev ( -- )             text attribute: reverse video
::.NRev ( -- )            text attribute: reverse video off
::.ukey ( key -- key n )  n = bytes (1-4) of the UTF-8 character coded in key, 0 if it is not valid text
::r3run ( "" -- )         run the program "" with the r3 executable of the system and wait for it to end
```

---

### sdl2.r3

SDL2 window creation, renderer, textures, events, and audio. Core SDL2 binding — all graphics libraries depend on this.

**Dependencies:** `^r3/lib/core.r3`, `^r3/lib/console.r3`, `^r3/lib/sdlkeys.r3`

#### Global State
```
##SDL_windows      window handle
##SDLrenderer      renderer handle
##sw ##sh          screen width and height (fixed-point friendly)
##SDLevent * 56    event buffer
##SDLkey           last key from event
##SDLchar          last character from event
##SDLx ##SDLy      mouse x, y
##SDLb             mouse button state
##SDLw             mouse wheel
##.exit 0          set non-zero to quit
```

#### Initialization
```
::SDLinit ( "title" w h -- )             initialize SDL, create a centered window w x h with its renderer (SDL_windows, SDLrenderer, sw, sh) and raise it
::SDLmini ( "title" w h -- )             like SDLinit without raising the window
::SDLinitScr ( "title" display w h -- )  like SDLinit on the display number given
::sdlinitR ( "title" w h -- )            like SDLinit with a resizable window
::SDLfullw ( "title" display -- )        borderless window with the size of the display (sets sw sh)
::SDLfull ( -- )                         switch the window to fullscreen
::SDLquit ( -- )                         destroy the renderer and the window and quit SDL
```

#### Main Loop
```
::SDLshow ( 'word -- )    main loop: SDLupdate and execute 'word every frame until exit is called
::SDLeventR ( 'vec -- )   word to execute when the window is resized (sw and sh are updated first)
::SDLupdate ( -- )        wait 10 ms and process the pending events, updating SDLkey, SDLchar, SDLx, SDLy, SDLb and SDLw
::SDLredraw ( -- )        show the frame (SDL_RenderPresent of the renderer)
::SDLClick ( 'event -- )  execute 'event once when the mouse button is released after being pressed (call it every frame)
::exit ( -- )             end the SDLshow loop
::sdlbreak ( -- )         debug stop: redraw and wait until F12 or ESC is pressed
::%w ( frac -- px )       fixed point fraction of the screen width (1.0 = sw) in pixels
::%h ( frac -- px )       fixed point fraction of the screen height (1.0 = sh) in pixels
```

#### Texture and Surface Management
```
::SDLframebuffer ( w h -- texture )  streaming texture w x h in ARGB8888 format, to draw pixels
::SDLblend ( -- )                    enable alpha blending for the renderer drawing
::SDLTexwh ( tex -- w h )            width and height of a texture (reads the SDL_Texture structure)
```

#### Raw SDL2 Bindings
Direct wrappers for: `SDL_Init`, `SDL_Quit`, `SDL_CreateWindow`, `SDL_CreateRenderer`, `SDL_CreateTexture`, `SDL_DestroyTexture`, `SDL_DestroyRenderer`, `SDL_UpdateTexture`, `SDL_RenderClear`, `SDL_RenderCopy`, `SDL_RenderCopyEx`, `SDL_RenderPresent`, `SDL_SetRenderDrawColor`, `SDL_PollEvent`, `SDL_GetTicks`, `SDL_Delay`, `SDL_GL_*`, `SDL_OpenAudioDevice`, `SDL_QueueAudio`, `SDL_GetClipboardText`, `SDL_SetClipboardText`, and many more.

---

```
::SDLdfullsw ( display -- sw sh )  current resolution of the display
```

---

### sdl2gfx.r3

SDL2 2D drawing primitives, sprite/tileset system.

**Dependencies:** `^r3/lib/sdl2.r3`, `^r3/lib/sdl2image.r3`

#### Color and State
```
::color ( rgb -- )    set the draw color from $RRGGBB (alpha 255)
::colorA ( argb -- )  set the draw color from $AARRGGBB
::cls ( rgb -- )      clear the target with the color $RRGGBB
```

#### Drawing Primitives
```
::point ( x y -- )                   draw a point
::getpixel ( x y -- rgb )            color $RRGGBB of the pixel
::line ( x1 y1 x2 y2 -- )            draw a line
::lineH ( x1 y x2 -- )               horizontal line from x1 to x2 (both included) at y
::lineV ( x y1 y2 -- )               vertical line from y1 to y2 (both included) at x
::rect ( x y w h -- )                rectangle outline (same area as frect)
::frect ( x y w h -- )               filled rectangle (it covers x..x+w-1, y..y+h-1)
::ellipse ( rx ry x y -- )           ellipse outline with radii rx ry centered at x y
::fellipse ( rx ry x y -- )          filled ellipse with radii rx ry centered at x y
::triangle ( x1 y1 x2 y2 x3 y3 -- )  filled triangle
::round ( r x y w h -- )             outline of a rectangle x y w h with rounded corners of radius r
::fround ( r x y w h -- )            filled rectangle x y w h with rounded corners of radius r
::circle ( r x y -- )                circle outline of radius r centered at x y
::fcircle ( r x y -- )               filled circle of radius r centered at x y
```

#### Image and Texture Drawing
```
::image ( x y img -- )          draw the texture at x y with its own size
::images ( x y w h img -- )     draw the texture scaled to the rectangle x y w h
::imageb ( 'dst img -- )        draw the whole texture into the box 'dst (x y w h, four int32)
::imagebb ( 'src 'dst img -- )  draw the box 'src of the texture into the box 'dst (x y w h, four int32 each)
```

#### Tileset System
Tileset: a single image divided into equal-sized tiles. Each tile has an index `n`.
```
::tsload ( w h "file" -- ts )  load an image as a tileset of tiles w x h (left to right, top to bottom); the table is kept in memory at here
::tscolor ( rgb ts -- )        color modulation $RRGGBB of the tileset texture
::tsalpha ( alpha ts -- )      alpha modulation (0..255) of the tileset texture
::tsdraw ( n ts x y -- )       draw tile n of the tileset at x y (its own size)
::tsdraws ( n ts x y w h -- )  draw tile n scaled to the rectangle x y w h
::tsbox ( 'box n ts -- )       fill the 'box (x y w h, four int32) with the source rectangle of tile n
::tsfree ( ts -- )             free the texture of the tileset (the table stays in memory)
```

#### Single-Image Sprite Drawing
Draw textures with optional rotation and zoom, centered on the given point.
```
::sprite ( x y img -- )             draw the texture centered at x y
::spriteZ ( x y zoom img -- )       draw the texture centered at x y with zoom (fixed point, 1.0 = normal size)
::spriteR ( x y ang img -- )        draw the texture centered at x y rotated by ang (1.0 = full turn)
::spriteRZ ( x y ang zoom img -- )  draw the texture centered at x y rotated by ang (1.0 = full turn) with zoom (fixed point)
```

#### Sprite-Sheet (ssload) System
Sprite-sheet: all frames packed into one image in a grid. Frames are addressed by index `n` inside the sheet. UV coordinates are pre-computed at load time for GPU efficiency.
```
::ssload ( w h "file" -- ssprite )         load an image as a spritesheet of frames w x h (left to right, top to bottom) for the ssprite words; the table is kept in memory at here
::sspritewh ( ssprite -- w h )             size of a frame
::ssprite ( x y n ssprite -- )             draw frame n of the spritesheet centered at x y
::sspriter ( x y ang n ssprite -- )        draw frame n centered at x y rotated by ang (1.0 = full turn)
::sspritez ( x y zoom n ssprite -- )       draw frame n centered at x y with zoom (fixed point, 1.0 = normal size)
::sspriterz ( x y ang zoom n ssprite -- )  draw frame n centered at x y rotated by ang (1.0 = full turn) with zoom
::sstint ( argb -- )                       tint color $AARRGGBB (with alpha) used by the ssprite words
::ssnotint ( -- )                          no tint for the ssprite words ($ffffffff)
```

#### Surface and Texture Composition
```
::createSurf ( w h -- surface )           create a 32-bit ARGB surface
::Surf>pix ( surface -- surface pixels )  also leave the address of the pixels
::Surf>wha ( surface -- surface 'wh )     also leave the address of w and h (two int32)
::Surf>wh ( surface -- surface w h )      also leave the width and the height
::Surf>pixpi ( surface -- pixels pitch )  address of the pixels and bytes per row (the surface is consumed)
::texIni ( w h -- )                       create a target texture w x h and draw into it (instead of the window) until texEnd; only one at a time
::texEnd ( -- texture )                   stop drawing into the texture, back to the window, and return the texture
::texEndAlpha ( -- texture )              like texEnd with alpha blending enabled on the texture
::Tex2Surface ( tex -- tex surface )      copy the pixels of a target texture into a new surface
::Tex2Static ( tex -- newtex )            convert a target texture into a static one (the original texture is freed)
```
---

```
::polyop ( x y -- )               start a filled polygon with its first point
::sscnt ( ssprite -- ssprite n )  number of frames (only right after ssload, while here has not changed)
```

---

### sdl2image.r3

SDL2_image bindings: load PNG, JPG, SVG, and animated images.

**Dependencies:** `^r3/lib/sdl2.r3`

```
::IMG_Load ( "file" -- surface )              load image as surface
::IMG_LoadTexture ( rend "file" -- texture )  load directly as texture
::IMG_LoadSizedSVG_RW ( src w h -- surface )  load SVG at size
::IMG_LoadAnimation ( "file" -- anim )        load animated image
::IMG_FreeAnimation ( anim -- )
::IMG_SavePNG ( surface "file" -- )
::IMG_SaveJPG ( surface "file" quality -- )

-- High-level helpers --
::loadimg ( "" -- texture )                   load image as texture
::unloadimg ( adr -- )                        free texture
::loadsvg ( w h "" -- tex )                   load SVG as texture
```

---

### sdl2ttf.r3

SDL2_ttf bindings for TrueType font rendering.

**Dependencies:** `^r3/lib/core.r3`

Direct wrappers: `TTF_Init`, `TTF_Quit`, `TTF_OpenFont`, `TTF_CloseFont`, `TTF_SetFontStyle`, `TTF_SetFontSize`, `TTF_SetFontSDF`, `TTF_SetFontOutline`, `TTF_SetFontLineSkip`, `TTF_SizeText`, `TTF_SizeUTF8`, `TTF_MeasureUTF8`, `TTF_RenderText_Solid`, `TTF_RenderUTF8_Solid`, `TTF_RenderUTF8_Blended`, `TTF_RenderUTF8_Blended_Wrapped`, `TTF_RenderUNICODE_Blended`.

---

### sdl2mixer.r3

SDL2_mixer bindings for audio playback.

**Dependencies:** `^r3/lib/sdl2.r3`

```
-- Raw bindings --
::Mix_Init          ::Mix_Quit
::Mix_OpenAudio ( freq format channels chunksize -- )  open the audio device (for example 44100 $8010 2 4096)
::Mix_CloseAudio ( -- )                       close the audio device
::Mix_LoadWAV ( "file" -- chunk )             load a sound effect file (WAV, and OGG, MP3... depending on the loaders) as a chunk; 0 on error
::Mix_LoadMUS ( "file" -- music )             load a music file; 0 on error
::Mix_FreeChunk ( chunk -- )                  free a chunk loaded with Mix_LoadWAV
::Mix_FreeMusic ( music -- )                  free a music loaded with Mix_LoadMUS
::Mix_PlayChannelTimed ( channel chunk loops ticks -- channel )  play the chunk: channel -1 = the first free one, loops 0 = once and -1 = forever, ticks -1 = no time limit; returns the channel used or -1
::Mix_HaltChannel ( channel -- )              stop the channel (-1 = all channels)
::Mix_FadeOutChannel ( channel ms -- )        fade out the channel in ms milliseconds (-1 = all channels)
::Mix_PlayMusic ( music loops -- )            play the music (loops -1 = forever)
::Mix_HaltMusic ( -- )                        stop the music
::Mix_FadeOutMusic ( ms -- )                  fade out the music in ms milliseconds
::Mix_VolumeMusic ( volume -- )               set the music volume (0..128)
::Mix_PlayingMusic ( -- bool )                1 if the music is playing
::Mix_Playing ( channel -- n )                1 if the channel is playing (channel -1: number of channels playing)
::Mix_MasterVolume ( volume -- )              set the master volume (0..128; needs SDL_mixer 2.6 or newer)

-- High-level helpers --
::SNDInit ( -- )                              open the audio at 44100 Hz, 16 bit signed, stereo, 4096 samples per buffer (it is called when the library is loaded)
::SNDplay ( chunk -- )                        play the chunk once in the first free channel
::SNDplayn ( channel chunk -- )               play the chunk once in the given channel
::SNDQuit ( -- )                              close the audio
```

---

### sdl2net.r3

SDL2_net bindings for TCP and UDP networking.

**Dependencies:** `^r3/lib/core.r3`

Direct wrappers: `SDLNet_Init`, `SDLNet_Quit`, `SDLNet_ResolveHost`, `SDLNet_ResolveIP`, `SDLNet_TCP_Open`, `SDLNet_TCP_OpenServer`, `SDLNet_TCP_OpenClient`, `SDLNet_TCP_Accept`, `SDLNet_TCP_Send`, `SDLNet_TCP_Recv`, `SDLNet_TCP_Close`, `SDLNet_UDP_Open`, `SDLNet_UDP_Send`, `SDLNet_UDP_Recv`, `SDLNet_UDP_Close`, `SDLNet_AllocPacket`, `SDLNet_FreePacket`.

---

### sdl2poly.r3

Polygon and thick-line drawing (on top of sdl2gfx).

**Dependencies:** `^r3/lib/sdl2gfx.r3`

```

-- Thick lines --
::linegr! ( grosor -- )  set line thickness (in pixels)
::linegr ( -- grosor )   get line thickness
::gop ( x y -- )         start thick polyline
::gline ( x y -- )       extend thick polyline
```

---

```
::fngon ( ang n r x y -- )
::ngon ( ang n r x y -- )
```

---

### sdlkeys.r3

SDL2 keyboard scancode constants.

**No dependencies.**

⚠️ Runtime binding — constants defined via SDL2 event system. Used by `sdl2.r3` and `input.r3`. Provides named constants for all SDL_Scancode values.

---

### vdraw.r3

Virtual drawing surface with pluggable set/get pixel callbacks. Used for off-screen rendering into arbitrary buffers.

**Dependencies:** `^r3/lib/mem.r3`, `^r3/lib/math.r3`

```
::vset! ( 'set -- )           set pixel callback: ( x y color -- )
::vget! ( 'get -- )           get pixel callback: ( x y -- color )
::vsize! ( w h -- )           set virtual canvas dimensions

::vop ( x y  -- )             set current pen position
::vline ( x y -- )            draw line from pen to x,y
::vfill ( c x y -- )          fill region with color c from x,y
::vrect ( x1 y1 x2 y2 -- )    hollow rectangle
::vfrect ( x1 y1 x2 y2 -- )   filled rectangle
::vellipse ( rx ry x y -- )   hollow ellipse
::vellipseb ( rx ry x y -- )  filled ellipse
```

---

### sdl2gl.r3

OpenGL bindings accessed via SDL2's GL context.

**Dependencies:** `^r3/lib/sdl2.r3`, `^r3/lib/sdl2gl-constv.r3`

Direct wrappers for: `glCreateProgram`, `glCreateShader`, `glShaderSource`, `glCompileShader`, `glGetShaderiv`, `glAttachShader`, `glGetAttribLocation`, `glGenBuffers`, `glBindBuffer`, `glBufferData`, `glBufferSubData`, `glClearColor`, `glClear`, `glUseProgram`, `glValidateProgram`, `glEnableVertexAttribArray`, `glVertexAttribPointer`, `glDrawElements`, `glDrawArrays`, `glDrawArraysInstanced`, `glMapBuffer`, `glUnmapBuffer`, `glGetUniformBlockIndex`, `glUniformBlockBinding`, `glBindBufferBase`, `glGetTexImage`, and more.

---

```
::SDLinitGL ( "title" w h -- )
::SDLinitSGL ( "title" w h -- )
::GLpaper ( $ffffff -- )
::GlDepth ( deeph -- )
::GLIni ( w h -- )
::GLIniFull ( -- )
```

---

### sdl2gl-const.r3

OpenGL constant definitions, included by `sdl2gl.r3`. Not called directly — just a table of `$`-prefixed GL enum values (booleans, buffer bits, etc.).

---

### glutil.r3

OpenGL helper words layered on `sdl2gl.r3`: shader loading/compilation, uniform setters, texture loading from images, and a ready-made textured cube.

**Dependencies:** `^r3/lib/mem.r3`, `^r3/lib/sdl2.r3`, `^r3/lib/sdl2gl.r3`, `^r3/lib/sdl2image.r3`

```
-- Shader Loading --
::loadShaderv ( "shader" -- idprogram )  compile+link a combined vertex/fragment/geometry
                                              shader source (marked with @V/@F/@G section tags);
                                              0 on failure
::loadShader ( "shader" -- idprogram )   load a shader file by name and call loadShaderv

-- Uniforms --
::shadera!i ( int shader "name"  -- )    set an attribute location to an int (via glUniform1i)
::shader!i ( int shader "name"  -- )     set a uniform int
::shader!v3 ( 'v3 shader "name" -- )     set a uniform vec3
::shader!v4 ( 'v4 shader "name" -- )     set a uniform vec4
::shader!m4 ( 'm4 shader "name" -- )     set a uniform mat4
::shader!f1 ( 'f shader "name" -- )      set a uniform float

-- Textures --
::glImgFnt ( "" -- t )                   load image → GL texture, GL_NEAREST filtering (for fonts)
::glImgTex ( "" -- texid )               load image → GL texture, GL_LINEAR filtering;
                                              also sets ##glimgw/##glimgh to the image size
::glColorTex ( col -- texid )            make a 1×1 solid-color texture

-- Cube Primitive --
::initcube ( -- )                        build the VAO/VBO for a unit textured cube (position+normal+UV)
::rendercube ( -- )                      draw the cube built by initcube
```

`##glimgw`/`##glimgh` hold the pixel size of the last texture loaded via `glImgTex`.

---

### 3d.r3

3D camera projection system. Works with 3dgl.r3 matrix stack.

**Dependencies:** `^r3/lib/sdl2.r3`, `^r3/lib/3dgl.r3`

```
##xf ##yf     focal distances (x, y)
##ox ##oy     screen offset (center)

-- Camera Modes --
::2dmode ( -- )                  2d mode: put the origin ox oy at the center of the screen
::3dmode ( fov -- )              perspective mode: xf = yf = fov * screen height (fixed point), origin at the screen center, matrix reset (matini)
::Omode ( -- )                   orthogonal mode: 1.0 unit = the smaller side of the screen (xf = yf = min(sw, sh)), origin at the center, matrix reset
::whmode ( w h -- )              like Omode for an area of w x h pixels: origin at its center, xf = yf = min(w, h), matrix reset
::o3dmode ( w h -- )             same as whmode

-- Projection Words --
::p3d ( x y z -- x y )           perspective projection: x*xf/z + ox, y*yf/z + oy (z = 0 crashes)
::p3dz ( x y z -- x y z )        like p3d, keeping z
::p3di ( x y z -- z y x )        like p3d but returns z y' x' (x' on top)
::project ( x y z -- u v )       project an already transformed point (no matrix): x*xf/z + ox, y*yf/z + oy; the center if z = 0
::projectv ( x y z -- u v )      like project without the z = 0 check
::invproject3d ( x y z -- x y )  screen point x y at depth z back to the 3d plane: (x-ox)*z/xf, (y-oy)*z/yf
::project3d ( x y z -- u v )     transform the point with the current matrix and project it (the center ox oy if the transformed z is 0)
::project3dz ( x y z -- z x y )  like project3d, also returns the transformed z (y' on top)
::projectdim ( x y z -- u v )    project a size (no ox oy): transform with the current matrix, then x*xf/z', y*yf/z'; 0 0 if z' = 0
::proyect2d ( x y z -- x y )     no projection: x+ox, y+oy (z is dropped)
::inscreen ( -- x y )            screen position of the origin of the current matrix (the center if its z is 0)
::aspect ( -- a )                screen aspect ratio sw/sh (fixed point)

-- Transform Matrix Helpers --
::mtrans ( x y z -- )            translate the current matrix by x y z along the parent (world) axes: adds to its translation
::mtransi ( x y z -- )           translate the current matrix by x y z along its own (local) axes
::mrotxi ( x -- )                rotate the current matrix around X by x (1.0 = full turn), translation unchanged; at 0.25 (0,1,0) goes to (0,0,-1)
::mrotyi ( y -- )                rotate the current matrix around Y by y (1.0 = full turn), translation unchanged; at 0.25 (1,0,0) goes to (0,0,1)
::mrotzi ( z -- )                rotate the current matrix around Z by z (1.0 = full turn), translation unchanged; at 0.25 (1,0,0) goes to (0,-1,0)
```

---

### 3dgl.r3

4×4 matrix stack for OpenGL transformations. Stack depth: 20 matrices.

**Dependencies:** `^r3/lib/vec3.r3`

```
##mat>    current matrix pointer (into matrix stack 'mats)

-- Stack Management --
::matini ( -- )                            reset the matrix stack: one identity matrix as the current one
::matinim ( 'mat -- )                      reset the matrix stack: a copy of 'mat (16 cells) as the only matrix
::mpush ( -- )                             push a copy of the current matrix on the matrix stack (20 levels)
::mpushi ( -- )                            push a new identity matrix on the matrix stack
::mpop ( -- )                              pop the current matrix (there is no check for the bottom of the stack)
::nmpop ( n -- )                           pop n matrices (there is no check for the bottom of the stack)

-- Float Export --
::getfmat ( -- fmat )                      convert the current matrix to 16 float32 values written just after it in the stack; returns their address
::gettfmat ( -- )                          like getfmat but transposed; the values are at mat> 128 + (the address is not returned)
::mcpyf ( fmat -- )                        write the current matrix as 16 float32 values at fmat
::mcpyft ( fmat -- )                       like mcpyf but transposed
::midf ( fmat -- )                         write the identity matrix as 16 float32 values at fmat

-- Projection Setup --
::mperspective ( near far cot aspect -- )  make the current matrix an OpenGL perspective projection: m0 = cot*aspect, m5 = cot (cot = cotangent of half the field of view; aspect acts as height/width)
::mortho ( r l t b f n -- )                make the current matrix an OpenGL orthographic projection (right left top bottom far near)
::mlookat ( eye to up -- )                 make the current matrix an OpenGL view matrix looking from eye toward to; eye, to and up are addresses of vec3

-- Translations --
::mtran ( x y z -- )                       translate the current OpenGL matrix by x y z along its local axes (changes m12 to m15)
::mtranx ( x -- )                          like mtran along the local x axis only
::mtrany ( y -- )                          like mtran along the local y axis only
::mtranz ( z -- )                          like mtran along the local z axis only

-- Rotations --
::mrotx ( rx -- )                          rotate the current OpenGL matrix around its local X axis (1.0 = full turn)
::mroty ( ry -- )                          rotate the current OpenGL matrix around its local Y axis (1.0 = full turn)
::mrotz ( rz -- )                          rotate the current OpenGL matrix around its local Z axis (1.0 = full turn)

-- Scale --
::mscale ( x y z -- )                      multiply the four values of row 0 by x, of row 1 by y and of row 2 by z (translation included)
::mscalei ( x y z -- )                     scale the local axes: multiply the columns of the 3x3 part by x y z (translation unchanged)
::muscalei ( s -- )                        uniform scale of the 3x3 part of the matrix by s (translation unchanged)

-- Transform Points --
::transform ( x y z -- x y z )             transform a point by the current matrix: x' = x*m0 + y*m1 + z*m2 + m3, y' = x*m4 + y*m5 + z*m6 + m7, z' = x*m8 + y*m9 + z*m10 + m11
::transformr ( x y z -- x y z )            like transform without the translation (for directions)
::ztransform ( x y z -- z )                only the z of transform
::oztransform ( -- z )                     z of the transformed origin (m11)
::oxyztransform ( -- x y z )               the transformed origin (m3 m7 m11)

-- Matrix Operations --
::matinv ( -- )                            push the inverse of the current 4x4 matrix as a new matrix; nothing is pushed if it has no inverse
::mcpy ( 'mat -- )                         copy the current matrix (16 cells) to 'mat
::m* ( -- )                                multiply the two top matrices (previous * current) and push the result as a new matrix
::mm* ( 'mat -- )                          push current * 'mat as a new matrix
::mmi* ( 'mat -- )                         push 'mat * current as a new matrix

-- Convenience Aliases --
::mtra ( x y z -- )                        set the current matrix to an identity with the translation x y z (m12 m13 m14)
::mrot ( rx ry rz -- )                     set the current matrix to the rotation of three angles (1.0 = full turn), no translation
::mpos ( x y z -- )                        set the translation m12 m13 m14 of the current matrix, the rest is unchanged
::mrpos ( r16 x y z -- )                   set the current matrix to a rotation and the position x y z; r16 packs the angles as $xxxxyyyyzzzz (16 bits each, $10000 = full turn)

-- Packed Rotation/Position --
::packrota ( rx ry rz -- rp )              pack three angles of 16 bits: rx<<32 | ry<<16 | rz (for mrpos)
::+rota ( ra rb -- rr )                    add two packed rotations (the lowest bit of each 16 bit field is lost)
::pack21 ( vx vy vz -- vp )                pack three 21-bit values: vx<<42 | vy<<21 | vz
::+p21 ( va vb -- vr )                     add two pack21 values (the lowest bit of each 21 bit field is lost)
```

---

```
::mview ( eye to up -- )            mpush, mlookat and m*: pushes the view matrix and the product previous * view (arguments of mlookat)
::mproj ( near far cot aspect -- )  mpush, mperspective and m*: pushes the projection and the product previous * projection (the arguments are the ones of mperspective, not fov asp zn zf)
```

---

### gui.r3

Base immediate-mode GUI framework for SDL2. Handles hot/focused state and input routing.

**Dependencies:** `^r3/lib/sdl2.r3`

```
##xr1 ##yr1 ##xr2 ##yr2   current widget rect (set by guiBox/guiRect)
##foco                     keyboard-focused widget ID
##clkbtn                   last clicked button
##idf                      current keyboard focus ID
##idl                      last focus ID
##guin?                    mouse-in-rect predicate (for custom checks)

-- Widget Region Setup --
::gui ( -- )                   start of a gui frame: call it once per frame before the widgets (resets the widget ids)
::guiBox ( x1 y1 w h -- )      start a widget with the rectangle x1 y1 w h: takes the next id and tests the mouse (sets guin?)
::guiRect ( x1 y1 x2 y2 -- )   like guiBox but with the two corners of the rectangle
::guiPrev ( -- )               the next guiBox or guiRect reuses the id of the last widget (several regions with the same id)

-- Event Handlers (call after guiBox/guiRect) --
::onClick ( 'click -- )        execute 'click when the mouse button is released over the widget that was pressed (clkbtn = the button)
::onClickFoco ( 'click -- )    like onClick and also gives the keyboard focus to the widget
::onMove ( 'move -- )          execute 'move while the button is pressed and the mouse is over the widget
::onMoveA ( 'move -- )         execute 'move while the button is held after pressing over the widget, even if the mouse leaves it
::onDnMove ( 'dn 'move -- )    execute 'dn when the button is pressed over the widget and 'move while it is held there
::onDnMoveA ( 'dn 'move -- )   like onDnMove but it keeps calling 'move after the mouse leaves the widget
::onMap ( 'dn 'move 'up -- )   'dn when pressed over the widget, 'move while held, 'up when released
::onMapA ( 'dn 'move 'up -- )  like onMap but it keeps tracking after the mouse leaves the widget

-- Input/Output Vectors --
::guiI ( 'vector -- )          execute 'vector if the mouse is inside the widget
::guiO ( 'vector -- )          execute 'vector if the mouse is outside the widget
::guiIO ( 'vi 'vo -- )         execute 'vi if the mouse is inside the widget, else 'vo

-- Focus Management --
::nextfoco ( -- )              move the keyboard focus to the next focusable widget (wraps to the first) and clear sdlkey
::prevfoco ( -- )              move the keyboard focus to the previous focusable widget (wraps to the last) and clear sdlkey
::setfoco ( nro -- )           give the keyboard focus to the focusable widget number nro (1 = the first)
::clickfoco ( -- )             give the keyboard focus to the last registered focusable widget (call it after its w/foco, for example when it is clicked)
::refreshfoco ( -- )           clear the keyboard focus: the first focusable widget takes it in the next frame
::focovoid ( -- )              register a focusable widget without code (it takes a place in the focus order)
::esfoco? ( -- n )             -1 if the next focusable widget to be registered has the keyboard focus, another nonzero value if not (compare with -1)
::w/foco ( 'in 'start -- )     focusable widget: with the keyboard focus it executes 'start the first frame and 'in in the next ones; without focus it only registers itself
::in/foco ( 'in -- )           focusable widget that executes 'in while it has the keyboard focus
::lostfoco ( 'acc -- )         focusable widget: when it has the focus it executes 'acc and moves the focus to the next widget
```

---

```
::clickfoco1 ( -- )  give the keyboard focus to the next focusable widget to be registered
```

> Old GUI base. For new programs use [rimm](r3forth-rimm.md).

---

### input.r3

Text input line editor widget (uses bfont for display).

**Dependencies:** `^r3/util/bfont.r3`, `^r3/lib/sdlkeys.r3`, `^r3/lib/gui.r3`

```
::input ( 'var max -- )             single-line text input
::inputex ( 'vector 'var max  -- )  input with external event handler
::inputdump ( -- )                  print current input state
::inputint ( 'var -- )              integer input field
::tbtn ( 'ev "text" -- )            text button with keyboard activation
```

> Old input widget. For new programs use `uiInputLine` in [rimm](r3forth-rimm.md).

---

### memshare.r3

Cross-process shared memory mapping (Windows and Linux).

**Dependencies:** `^r3/lib/mem.r3`

Structure layout: `offset 0`=map handle, `8`=file handle, `16`=size, `24`=filename.

```
::inisharev ( 'varshare -- )  open or create shared memory mapping
::endSharev ( 'varshare -- )  close shared memory mapping
```

---

### memavx.r3

AVX-accelerated buffer conversions between float32, fixed-point 48.16, and packed RGB. |WIN| only.

**Dependencies:** `^r3/lib/win/kernel32.r3`

⚠️ Loads `memavx.dll` at runtime. Specific exported word names depend on DLL version. Used for high-speed image data type conversion (e.g., float arrays to/from pixel buffers).

---

### netsock.r3

High-level cross-platform TCP socket wrapper.

**Dependencies:** `^r3/lib/mem.r3`, `^r3/lib/posix/posix.r3` |LIN|, `^r3/lib/mac/posix.r3` |MAC|, `^r3/lib/win/ws2.r3` |WIN|

```
::socket-ini ( -- )                           Windows: inicializar Winsock2
::socket-end ( -- )                           Windows: limpiar Winsock2
::socket-create ( family type protocol -- sock )
::socket-set-nonblock ( sock -- result )
::socket-set-reuseaddr ( sock -- result )
::socket-bind ( sock addr port -- result )
::socket-listen ( sock backlog -- result )
::socket-accept ( sock addr addrlen -- newsock )
::socket-connect ( sock addr addrlen -- result )
::socket-send ( sock data len flags -- bytes_sent )
::socket-recv ( sock buf len flags -- bytes_recv )
::socket-close ( sock -- result )
::net-addr-to-int ( "ip-string" -- addr )
::net-htons ( port -- network_port )
::net-get-last-error ( -- error_code )
::server-socket ( port -- sock/-1 )  listening socket on all interfaces (non-blocking, SO_REUSEADDR); -1 on error
::server-socket-ip ( "ip" port -- sock/-1 )  same, only on interface "ip" (e.g. "127.0.0.1")
::client-socket ( -- sock )  create client socket
::client-connect ( "ip" port -- sock/-1 )  blocking connect, returns a non-blocking socket
::socket-final ( sock -- )  close and cleanup
::server-accept ( sock -- newsock/-1 )  non-blocking accept (-1 = nothing pending); sets peer-ip / peer-port
::peer-ip ( -- ip )  ip (network order dword) of the last accepted client
::peer-port ( -- port )  port of the last accepted client
::socket-ready ( sock msec -- 0/1 )  select() on one socket: 1 if data (or a pending connection) arrives within msec
::socket-read ( sock buf len -- n )  >0 bytes read, 0 nothing yet, -1 closed or error
::socket-write ( sock buf len -- n )  one send() (MSG_NOSIGNAL on Linux), <0 on error
```

---

### webcam.r3

Cross-platform webcam capture via `webcam.dll`/`.so`.

**No dependencies.**

```
-- Format Constants --
##WEBCAM_FMT_RGB24  ##WEBCAM_FMT_RGB32  ##WEBCAM_FMT_YUYV
##WEBCAM_FMT_YUV420  ##WEBCAM_FMT_MJPEG

-- Parameter Constants --
##WEBCAM_PARAM_BRIGHTNESS  ##WEBCAM_PARAM_CONTRAST  ##WEBCAM_PARAM_SATURATION
##WEBCAM_PARAM_EXPOSURE  ##WEBCAM_PARAM_FOCUS  ##WEBCAM_PARAM_ZOOM
##WEBCAM_PARAM_GAIN  ##WEBCAM_PARAM_SHARPNESS

-- API --
::webcam_list_devices ( 'count -- 'devlist )
::webcam_free_list ( 'devlist -- )
::webcam_query_capabilities ( devname -- 'caps )
::webcam_free_capabilities ( 'caps -- )
::webcam_find_best_format ( 'caps w h fmt -- 'format )
::webcam_open ( devname w h fmt -- handle )
::webcam_capture ( handle 'frame -- 0/1 )
::webcam_release_frame ( handle -- )
::webcam_close ( handle -- )
::webcam_get_actual_width ( handle -- w )
::webcam_get_actual_height ( handle -- h )
::webcam_get_format ( handle -- fmt )
::webcam_get_parameter ( handle param -- value )
::webcam_set_parameter ( handle param value -- )
::webcam_set_auto ( handle param auto -- )
::webcam_set_conversion_size ( handle w h -- )
::webcam_get_converted_frame ( handle 'buf sz -- 'frame )
```

---

## lib/win/ — Windows System Bindings

---

### win/kernel32.r3

Raw Win32 kernel32.dll bindings. Includes: Console management (`AllocConsole`, `FreeConsole`, `GetConsoleMode`, `SetConsoleMode`, `SetConsoleTitle`, `ReadConsoleInput`, `WriteConsole`), File operations (`CreateFile`, `CloseHandle`, `ReadFile`, `WriteFile`, `SetFilePointer`, `SetEndOfFile`, `DeleteFile`, `MoveFile`, `GetFileAttributes`, `GetFileSize`), Memory (`GetProcessHeap`, `HeapAlloc`, `HeapFree`, `HeapReAlloc`, `GlobalAlloc`, `GlobalLock`, `GlobalFree`), Process/Thread (`CreateProcess`, `Sleep`, `WaitForSingleObject`, `GetLastError`), File Mapping (`OpenFileMappingA`, `CreateFileMappingA`, `MapViewOfFile`, `UnmapViewOfFile`), Directory (`CreateDirectory`, `RemoveDirectory`, `SetCurrentDirectory`, `FindFirstFile`, `FindNextFile`, `FindClose`), System (`GetLocalTime`, `GetTickCount`, `FileTimeToSystemTime`, `SetConsoleOutputCP`).

---

### win/clipboard.r3

Windows clipboard raw bindings, used by `lib/clipboard.r3`.

```
-- Raw Win32 --
::OpenClipboard ( hwnd -- )
::CloseClipboard ( -- )
::EmptyClipboard ( -- )
::IsClipboardFormatAvailable ( fmt -- 0/1 )
::GetClipboardData ( fmt -- handle )
::SetClipboardData ( fmt handle -- )
```

---

### win/win-term.r3

Windows terminal event handling — keyboard, mouse, resize.

```
##stdin ##stdout ##stderr    standard handle globals

::type ( str cnt -- )         write to stdout
::os.read ( buf n -- len )    read up to n bytes from stdin (0 at the end of a pipe)
##rows ##cols                terminal size

::.onresize ( 'callback -- )  'callback -
::.getterminfo ( -- )         read terminal size (80x24 if there is no console)
::kbhit ( -- n )              > 0 if there are input events waiting
::evtkey ( -- key )           key of the last event (UTF-8 bytes, ESC sequences as in xterm)
##evtmx ##evtmy   mouse coords
##evtmb              mouse buttons
##evtmw              mouse wheel
::evtmxy ( -- x y )           push mouse coordinates
::inevt ( -- type )           check for event (no wait; 0=none)
::getevt ( -- type )          wait for any event
::inkey ( -- key )            0 if no key pressed

::.enable-mouse ( -- )        enable mouse reporting
::.disable-mouse ( -- )       disable mouse reporting
::os.free ( -- )             restore the console modes and code pages saved by .reterm (the console stays open; `.free` of console.r3 calls it)
::.reterm ( -- )              set console modes for ANSI/VT + window events
```

---

### win/inet.r3

WinInet HTTP download.

```
::InternetOpen ( agent flags proxy bypass ctx -- handle )
::InternetOpenUrl ( net url headers hlen flags ctx -- handle )
::InternetReadFile ( h buf len 'read -- )
::InternetCloseHandle ( h -- )
::DeleteUrlCacheEntry ( url -- )

::openurl ( url header buff -- buff )         open URL and read to buffer
```

---

### win/winhttp.r3

WinHTTP HTTP client bindings.

```
::WinHttpOpen ( agent proxy bypass flags -- session )
::WinHttpConnect ( session host port flags -- conn )
::WinHttpOpenRequest ( conn verb url ver refer accept flags -- req )
::WinHttpSendRequest ( req headers hlen opt olen ctx -- )
::WinHttpReceiveResponse ( req reserved -- )
::WinHttpQueryDataAvailable ( req 'num -- )
::WinHttpReadData ( req buf len 'read -- )
::WinHttpCloseHandle ( h -- )

::loadurl ( buff url -- buff )                load URL content to buffer
```

---

### win/winsock.r3

Raw Winsock2 bindings (Windows-specific names).

```
::WSAStartup ( ver 'wsadata -- )
::WSACleanup ( -- )
::socket ( family type proto -- sock )
::bind ( sock 'addr addrlen -- )
::listen ( sock backlog -- )
::accept ( sock 'addr 'addrlen -- newsock )
::select ( nfds 'rset 'wset 'eset 'timeout -- n )
::closesocket ( sock -- )
::shutdown ( sock how -- )
::send ( sock 'buf len flags -- n )
::recv ( sock 'buf len flags -- n )
::getaddrinfo ( node svc 'hints 'res -- )
::ioctlsocket ( sock cmd 'arg -- )
```

---

### win/ws2.r3

Winsock2 bindings with `ws2-` prefix to avoid collision with posix names.

All words are `ws2-*` versions: `ws2-WSAStartup`, `ws2-socket`, `ws2-bind`, `ws2-listen`, `ws2-accept`, `ws2-connect`, `ws2-send`, `ws2-recv`, `ws2-closesocket`, `ws2-setsockopt`, `ws2-ioctlsocket`, `ws2-inet_addr`, `ws2-htons`, `ws2-getaddrinfo`, `ws2-freeaddrinfo`, `ws2-gethostbyname`, `ws2-gethostbyaddr`, `ws2-gethostname`, `ws2-WSAGetLastError`, `ws2-WSASetLastError`, etc.

---

### win/urlmon.r3

URL file download via urlmon.dll.

```
::URLDownloadToFile ( caller url file res callback -- )
::URLOpenBlockingStreamA ( caller url 'stream flags cb -- )

::url2file ( url file -- )                    download URL to file (no cache)
::url2filec ( url file -- )                   with cache
```

---

### win/ffmpeg.r3

FFmpeg video playback via FFmpeg DLL. |WIN| only.

```
-- Video Flags --
##LOADING     $20     video still loading
##VID_NO_AUDIO $10   no audio
##VID_LOOP    $8      loop video
##VID_WAIT    $4      wait for sync

-- API --
::IniVideo ( dllpath -- )              load FFmpeg DLL
::LoadVideo ( flags "file" -- video )  load video file
::VideoBox ( video 'box -- )           set render target box
::VideoPoly ( v x1 y1 x2 y2 -- )       render to polygon
::VideoFlag ( video -- flags )         get video flags
::VideoTex ( video -- tex )            get current frame texture
::PlayVideo ( video -- )               start playback
::StopVideo ( video -- )               stop playback
::VideoTime ( video -- len )           video duration
::VideoSize ( video -- w h )           video dimensions

-- Render Helpers --
::vshow ( x y img -- )                 show frame at position
::vshowZ ( x y zoom img -- )           show with zoom
::vshowR ( x y ang img -- )            show with rotation
::vshowRZ ( x y ang zoom img -- )      show with rotation and zoom
```

---

### win/debugapi.r3

Windows Debug API bindings.

```
::IsDebuggerPresent ( -- 0/1 )
::OutputDebugStringA ( str -- )               send string to debugger
::OutputDebugStringW ( str -- )               wide string version
::DebugBreak ( -- )                           trigger breakpoint
::ContinueDebugEvent ( pid tid cont -- )
::WaitForDebugEvent ( 'event timeout -- )
::DebugActiveProcess ( pid -- )
::DebugActiveProcessStop ( pid -- )
::CheckRemoteDebuggerPresent ( proc 'present -- )
```

---

## lib/posix/ — Linux System Bindings

---

### posix/posix.r3

Raw POSIX syscall bindings. All words are `libc-*` prefixed.

Includes: `libc-open`, `libc-close`, `libc-read`, `libc-write`, `libc-lseek`, `libc-fork`, `libc-wait`, `libc-waitpid`, `libc-mmap`, `libc-munmap`, `libc-malloc`, `libc-free`, `libc-realloc`, `libc-usleep`, `libc-ftruncate`, `libc-fsync`, `libc-mprotect`, `libc-signal`, `libc-chdir`, `libc-mkdir`, `libc-rmdir`, `libc-opendir`, `libc-closedir`, `libc-readdir`, `libc-fstatat`, `libc-clock_gettime`, `libc-fcntl`, `libc-tcgetattr`, `libc-tcsetattr`, `libc-system`, `libc-select`, `libc-stat`, `libc-access`, `libc-setlocale`, `libc-popen`, `libc-pclose`, `libc-getenv`, `libc-socket`, `libc-bind`, `libc-listen`, `libc-accept`, `libc-connect`, `libc-send`, `libc-recv`, `libc-setsockopt`, `libc-inet_addr`, `libc-htons`, `libc-getaddrinfo`, `libc-gethostbyname`, plus: `shm_open`, `shm_unlink`, `msync`.

---

### posix/args.r3

Command line arguments and environment variables, read from `/proc/self/cmdline` (Linux). The arguments are the same under the interpreter (`./r3lin prog.r3 a b`) and in a compiled program (`./prog a b`).

**Dependencies:** `^r3/lib/str.r3`, `^r3/lib/posix/posix.r3`

```
##argc                        number of arguments, counting arg 0
::arg ( n -- "str" )          argument n (0 = script or program name); "" if it does not exist
::getenv ( "name" -- val/0 )  value of the environment variable, 0 if it is not defined
```

---

### posix/lin-term.r3

Linux terminal event handling.

```
::type ( str cnt -- )         write to stdout
::.reterm ( -- )              set terminal raw mode (saves the original termios the first time; keeps A and B)
::os.free ( -- )             restore the termios saved by .reterm (nothing if there is none; `.free` of console.r3 calls it)
::kbhit ( -- n )              > 0 if there is input to read (0 on error)
::os.read ( buf n -- len )    read up to n raw bytes from stdin (what kbhit says is waiting)
::os.size ( -- rows cols )    size of the terminal, 0 if it cannot be read
```

The same 6 words are all that `mac/mac-term.r3` and `posix/hai-term.r3` define. Keys, mouse,
size and resize are in `lib/vtin.r3`, which includes the backend of the system.

---

### vtin.r3

Terminal input shared by Linux, macOS and Haiku: turns the bytes of stdin (VT/xterm) into keys
and mouse events. It includes `lin-term`, `mac-term` or `hai-term` by the `|LIN|`, `|MAC|`, `|HAI|` tags.

```
##rows ##cols                 terminal dimensions
::.getterminfo ( -- )         read the size (80x24 if the terminal does not tell)
::.onresize ( 'callback -- )  call 'callback when the size changes (checked by inevt/inkey)
::inkey ( -- key )            0 if no key; the mouse events only update evtmx evtmy evtmb evtmw
::inevt ( -- type )           0 none, 1 key (evtkey), 2 mouse, 4 resize
::getevt ( -- type )          wait for event
::evtkey ( -- key )           key of the last event
##evtmx ##evtmy ##evtmb ##evtmw
::evtmxy ( -- x y )
::.enable-mouse ( -- )
::.disable-mouse ( -- )
::vt.feed ( addr n -- )       add bytes to the pending input (tests)
::vt.clear ( -- )             discard the pending input
```

A key is the bytes of its sequence, first byte in the low byte (`$415b1b` = ESC [ A). Equivalent
sequences (`ESC O A`, `ESC [ 1 ~`, `ESC [ 11 ~`, linux console `ESC [ [ A` ...) are translated to the codes of
`[UP]`, `[HOME]`, `[F1]` ... Several keys in one read come out one by one. A lone ESC is the ESC key;
an unfinished sequence waits for the rest and after 100 ms comes out byte by byte.

---

## lib/mac/ — macOS System Bindings

---

### mac/posix.r3

System calls for macOS (libSystem, arm64 Apple). Used by `mac/mac-term.r3`.

---

### mac/mac-term.r3

Terminal for macOS. `type` writes to the console; the keyboard is read in raw mode (termios).

**Dependencies:** `^r3/lib/mac/posix.r3`, `^r3/lib/mem.r3`, `^r3/lib/parse.r3`

---

## lib/web/ — Web (WASM) Bindings

---

### web/sdl2-web.r3

SDL2 port for the browser (WASM), drawing with Canvas2D. It keeps the names of `sdl2.r3` (`SDLinit`, `SDLmini`, `SDLupdate`, `SDLredraw`, `SDLshow`, `changews`).

Covers the core: 2D render, events and timing. The JavaScript side is `web/sdl2-shim.js`.

**Dependencies:** `^r3/lib/console.r3`, `^r3/lib/sdlkeys.r3`

---

### web/web-term.r3

Terminal for the browser, using xterm.js. Port of `win/win-term.r3`: `console.r3` works with no changes.

Gives `type` (write to the terminal), `inkey` (0 if no key, does not block), `rows` and `cols`. The JavaScript side is `web/term-shim.js`.
