| net socket
| PHREDA 2025

^r3/lib/mem.r3
|LIN|^r3/lib/posix/posix.r3
|MAC|^r3/lib/mac/posix.r3
|WIN|^r3/lib/win/ws2.r3

| ============================================
| Constantes comunes
| ============================================

#AF_INET 2
#SOCK_STREAM 1
|LIN|#SOL_SOCKET 1
|WIN|#SOL_SOCKET $ffff
|MAC|#SOL_SOCKET $ffff
|LIN|#SO_REUSEADDR 2
|WIN|#SO_REUSEADDR 4
|MAC|#SO_REUSEADDR 4
#INVALID_SOCKET -1

|LIN|#FIONBIO $5421
|MAC|#FIONBIO $8004667E
|LIN|#F_SETFL 4
|LIN|#O_NONBLOCK $800
|MAC|#F_SETFL 4
|MAC|#O_NONBLOCK 4
|WIN|#FIONBIO $8004667E
|WIN|#FIONBIO_MODE 1

| ============================================
| Inicialización multiplataforma
| ============================================
|typedef struct WSAData {
|    WORD           wVersion;
|    WORD           wHighVersion;
|    unsigned short iMaxSockets;
|	 unsigned short iMaxUdpDg;
|    char           *lpVendorInfo;
|    char           szDescription[256+1];
|    char           szSystemStatus[128+1];
|#WSAData * 512
::socket-ini | Windows: inicializar Winsock2
|WIN| $0202 here ws2-WSAStartup drop | 'WSAData
	;

::socket-end | Windows: limpiar Winsock2
|WIN| ws2-WSACleanup drop
	;

| ============================================
| Abstracción: crear socket
| ============================================
::socket-create |( family type protocol -- sock )
|WIN| ws2-socket
|LIN| libc-socket
|MAC| libc-socket
	;

| ============================================
| Abstracción: establecer no-bloqueante
| ============================================
::socket-set-nonblock |( sock -- result )
|LIN| F_SETFL O_NONBLOCK libc-fcntl
|MAC| F_SETFL O_NONBLOCK libc-fcntl
|WIN| 1 here ! $8004667E here ws2-ioctlsocket
	;

| ============================================
| Abstracción: opciones de socket
| ============================================
::socket-set-reuseaddr |( sock -- result )
	1 here ! | Preparar valor (1) 	| setsockopt(sock, SOL_SOCKET, SO_REUSEADDR, &value, sizeof(int))
	SOL_SOCKET SO_REUSEADDR here 4 
|WIN| ws2-setsockopt
|LIN| libc-setsockopt
|MAC| libc-setsockopt
	;

| ============================================
| Abstracción: operaciones básicas
| ============================================
::socket-bind |( sock addr port -- result )
|WIN| ws2-bind
|LIN| libc-bind
|MAC| libc-bind
	;

::socket-listen |( sock backlog -- result )
|WIN| ws2-listen
|LIN| libc-listen
|MAC| libc-listen
	;
	
::socket-accept |( sock addr addrlen -- newsock )
|WIN| ws2-accept
|LIN| libc-accept
|MAC| libc-accept
	;

::socket-connect |( sock addr addrlen -- result )
|WIN| ws2-connect
|LIN| libc-connect
|MAC| libc-connect
	;

::socket-send |( sock data len flags -- bytes_sent )
|WIN| ws2-send
|LIN| libc-send 
|MAC| libc-send 
	;

::socket-recv |( sock buf len flags -- bytes_recv )
|WIN| ws2-recv
|LIN| libc-recv 
|MAC| libc-recv 
	;

| ============================================
| Abstracción: cerrar socket
| ============================================
::socket-close |( sock -- result )
|LIN| libc-close
|MAC| libc-close
|WIN| ws2-closesocket
	;

| ============================================
| Abstracción: utilidades de red
| ============================================
::net-addr-to-int |( "ip-string" -- addr )
|LIN| libc-inet_addr
|MAC| libc-inet_addr
|WIN| ws2-inet_addr
	;

::net-htons |( port -- network_port )
|LIN| libc-htons
|MAC| libc-htons
|WIN| ws2-htons
	;

::net-get-last-error |( -- error_code )
|LIN| 0 
|MAC| 0 
|WIN| ws2-WSAGetLastError
	;

| ============================================
| Funciones de alto nivel
| ============================================

#IPPROTO_TCP 6
|struct sockaddr_in {
|    short sin_family;         // Offset: 0, Size: 2 bytes
|    unsigned short sin_port;  // Offset: 2, Size: 2 bytes
|    struct in_addr sin_addr;  // Offset: 4, Size: 4 bytes
|    char sin_zero[8];         // Offset: 8, Size: 8 bytes
|};

#server_addr 0 0

    |struct sockaddr_in direccion;
    |direccion.sin_family = AF_INET;
    |direccion.sin_port = htons(puerto);
    |direccion.sin_addr.s_addr = INADDR_ANY;
	
::socket-final |( sock -- )
	socket-close drop ;

| sockaddr_in en 'server_addr: ip (dword, orden de red) y puerto
:sockaddr! |( ip port -- )
|LIN|    AF_INET 'server_addr w!
|WIN|    AF_INET 'server_addr w!
|MAC|    $210 'server_addr w!	| BSD sockaddr_in: sin_len=16, sin_family=AF_INET
	dup 8 << swap 8 >> or	'server_addr 2 + w!
	'server_addr 4 + d!
	0 'server_addr 8 + ! ;

:server-open | -- sock/-1	; usa 'server_addr ya cargada
	AF_INET SOCK_STREAM IPPROTO_TCP socket-create
	-? ( drop -1 ; )
	dup socket-set-reuseaddr drop
	dup 'server_addr 16 socket-bind
	-? ( drop socket-final -1 ; ) drop
	dup 16 socket-listen
	-? ( drop socket-final -1 ; ) drop
	dup socket-set-nonblock drop
	;

::server-socket |( port -- sock/-1 ) ; escucha en todas las interfaces, no bloqueante, con reuseaddr
	$0 swap sockaddr!	| INADDR_ANY
	server-open ;

::server-socket-ip |( "ip" port -- sock/-1 ) ; idem, solo en la interfaz "ip" (ej. "127.0.0.1")
	swap net-addr-to-int $ffffffff and swap sockaddr!
	server-open ;

::client-socket |( -- sock )
	AF_INET SOCK_STREAM IPPROTO_TCP socket-create
	dup socket-set-nonblock drop
	;

::client-connect |( "ip" port -- sock/-1 ) ; conecta (bloqueante) y deja el socket no bloqueante
	swap net-addr-to-int $ffffffff and swap sockaddr!
	AF_INET SOCK_STREAM IPPROTO_TCP socket-create
	-? ( drop -1 ; )
	dup 'server_addr 16 socket-connect
	-? ( drop socket-final -1 ; ) drop
	dup socket-set-nonblock drop
	;

| --- accept: deja el peer en peer-ip / peer-port
#acc_addr 0 0
#acc_len 16

::server-accept |( sock -- newsock/-1 ) ; no bloqueante: -1 si no hay conexion pendiente
	16 'acc_len !
	'acc_addr 'acc_len socket-accept
	-? ( ; )
	dup socket-set-nonblock drop ;	| en BSD/Mac hereda; en Linux/Windows no

::peer-ip | -- ip
	'acc_addr 4 + d@ ;
::peer-port | -- port
	'acc_addr 2 + w@ $ffff and dup 8 << swap 8 >> or $ffff and ;

| --- select() sobre un solo socket
#rdset * 136	| fd_set: LIN/MAC 128 bytes (bitmask); WIN count + fd_array en +8
#tmv 0 0		| timeval

::socket-ready |( sock msec -- 0/1 ) ; 1 si hay datos (o conexion pendiente en un socket de escucha) antes de msec
	1000 /mod 1000 * 'tmv 8 + ! 'tmv !
	'rdset 0 136 cfill
|LIN|	1 over $3f and << over 6 >> 3 << 'rdset + !
|MAC|	1 over $3f and << over 6 >> 3 << 'rdset + !
|LIN|	1+ 'rdset 0 0 'tmv libc-select 0 >? ( drop 1 ; ) drop 0 ;
|MAC|	1+ 'rdset 0 0 'tmv libc-select 0 >? ( drop 1 ; ) drop 0 ;
|WIN|	drop 10 ms 1 ;	| sin ws2-select: sondeo cada 10 ms (sin probar)

|LIN|#MSG_NOSIGNAL $4000	| evita SIGPIPE si el otro lado cerro
|WIN|#MSG_NOSIGNAL 0
|MAC|#MSG_NOSIGNAL 0

::socket-write |( sock buf len -- n ) ; envia (una llamada); <0 si falla
	MSG_NOSIGNAL socket-send ;

::socket-read |( sock buf len -- n ) ; >0 bytes leidos, 0 nada por ahora, -1 cerrado o error
|LIN|	pick2 0 socket-ready 0? ( 4drop 0 ; ) drop
|MAC|	pick2 0 socket-ready 0? ( 4drop 0 ; ) drop
	0 socket-recv
|LIN|	1 <? ( drop -1 ; )
|MAC|	1 <? ( drop -1 ; )
|WIN|	-? ( drop net-get-last-error 10035 <>? ( drop -1 ; ) drop 0 ; )
|WIN|	0? ( drop -1 ; )
	;
