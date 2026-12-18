| DEMO 3/4 - base-server: varios clientes a la vez, contesta "ok"
| PHREDA 2024
|
| Que muestra: atender varios clientes SIN hilos. En cada vuelta del lazo:
|   1) mira si hay un cliente nuevo   2) mira a cada cliente guardado: si mando algo, contesta
| Ningun socket espera de mas: socket-ready con poco tiempo y socket-read sin bloqueo.
|
| Correr:   ./r3lin r3/net/base-server.r3 [puerto=1234]
| Cliente:  ./r3lin r3/net/base-client.r3 [ip=127.0.0.1] [puerto=1234]  (abrilo varias veces)
| ESC para salir.   Anterior: basicserver.r3   Siguiente: chat-server.r3
^r3/net/netutil.r3

#MAXC 4			| clientes simultaneos
#srv			| socket que escucha
#cl * 32		| MAXC sockets de clientes (0 = lugar libre)
#buf * 1024		| mensaje recibido

:]cl | n -- adr		; direccion del lugar n
	3 << 'cl + ;

:guardar | sock --	; lo pone en un lugar libre; si no hay, lo rechaza
	0 ( MAXC <?
		dup ]cl @ 0? ( drop			| lugar libre
			dup "[server] queda como cliente %d" .println
			]cl ! ; ) drop
		1+ ) drop
	socket-final
	"[server] lleno: rechazo al cliente" .println ;

:nuevo			| llego un cliente?
	srv server-accept -? ( drop ; )
	"[server] llego un cliente desde " .print .peer .cr .flush
	guardar ;

:atender | n --		; mira si el cliente n mando algo
	dup ]cl @ 0? ( 2drop ; )			| lugar vacio
	'buf 1023 socket-read
	0? ( 2drop ; )					| no mando nada
	-? ( drop					| se fue
		dup ]cl @ socket-final
		0 over ]cl !
		"[server] cliente %d se desconecto" .println ; )
	'buf + 0 swap c!				| cierra la cadena con 0
	dup "[server] cliente %d dice: " .print 'buf .println
	dup ]cl @ "ok" 2 socket-write drop		| contesta
	"[server]   -> le contesto ok" .println
	drop ;

:loop
	0 ( MAXC <? dup atender 1+ ) drop		| todos los clientes
	srv 20 socket-ready 1? ( nuevo ) drop		| y la puerta de entrada
	inkey [ESC] =? ( drop ; ) drop
	loop ;

:runserver
	1 1234 argnum server-socket
	-? ( drop "[server] no pude abrir el puerto" .println ; )
	'srv !
	MAXC "[server] escuchando, hasta %d clientes (ESC para salir)" .println
	loop
	0 ( MAXC <? dup ]cl @ 1? ( dup socket-final ) drop 1+ ) drop
	srv socket-final ;

|-----------------
:
	socket-ini
	runserver
	socket-end
	"[server] fin" .println
;
