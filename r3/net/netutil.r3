| netutil: helpers comunes de los ejemplos de r3/net (sobre netsock)
| PHREDA 2025
^r3/lib/console.r3
^r3/lib/args.r3
^r3/lib/parse.r3
^r3/lib/netsock.r3

::.ip | ip --		; imprime a.b.c.d (dword como esta en sockaddr_in)
	dup 24 >> $ff and swap
	dup 16 >> $ff and swap
	dup 8 >> $ff and swap
	$ff and "%d.%d.%d.%d" .print ;

::.peer | --		; imprime ip:puerto del ultimo cliente aceptado (server-accept)
	peer-ip .ip peer-port ":%d" .print ;

::argstr | n "def" -- "str"	; argumento n de la linea de comandos o el valor por defecto
	over arg dup c@ 0? ( 2drop nip ; ) drop nip nip ;

::argnum | n def -- nro	; idem, numerico
	over arg dup c@ 0? ( 2drop nip ; ) drop nip nip str>nro nip ;

|--- canal: sock(0) fill(8) buf(16..527); acumula bytes y entrega tramas completas
|--- trama: [largo][tipo][texto]  (largo = 1 + bytes de texto, maximo 255)
#curch
#hnd
#fl
#ft
#fn
#ftmp * 264
#fbuf * 264

::ch-init | sock ch --	; canal vacio para ese socket
	swap over ! 0 swap 8 + ! ;

::ch-read | ch -- n	; n>0 bytes nuevos, 0 nada, -1 cerrado o error
	'curch !
	curch @ curch 16 + curch 8 + @ + 512 curch 8 + @ - socket-read
	0 >? ( dup curch 8 + +! ) ;

:fready | -- 0/1
	curch 8 + @ 0? ( ; )
	curch 16 + c@ 1+ <? ( drop 0 ; ) drop 1 ;

:fdo
	curch 16 + c@ 1- 'fl !		| -1 si el largo es 0 (basura: se descarta 1 byte)
	curch 17 + c@ 'ft !
	fl 0 >=? ( 'ftmp curch 18 + fl cmove 0 'ftmp fl + c! ) drop
	fl 2 + 'fn !
	curch 8 + @ fn - dup curch 8 + !
	curch 16 + curch 16 + fn + pick2 cmove drop
	fl 0 <? ( drop ; ) drop
	ft 'ftmp fl hnd ex ;

::ch-frames | ch 'handler --	; handler: | tipo "texto" largo --
	'hnd ! 'curch !
	( fready 1? drop fdo ) drop ;

::frame-send | sock tipo "texto" -- n
	count 254 >? ( drop 254 ) 'fn !
	fn 1+ 'fbuf c!
	swap 'fbuf 1+ c!
	'fbuf 2 + swap fn cmove
	'fbuf fn 2 + socket-write ;
