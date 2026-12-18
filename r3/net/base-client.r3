| DEMO 3/4 - base-client: manda un mensaje cada tanto y muestra la respuesta
| PHREDA 2024
|
| Que muestra: un cliente que no se queda trabado esperando: manda, espera la
| respuesta hasta 500 ms (socket-ready) y sigue; asi puede mirar el teclado (ESC)
| y darse cuenta si el servidor se cae.
|
| Correr:   ./r3lin r3/net/base-client.r3 [ip=127.0.0.1] [puerto=1234]
| Servidor: base-server.r3 (el cliente manda la hora en hexa y el server contesta "ok")
| ESC para salir.   Anterior: basicclient.r3   Siguiente: chat-client.r3
^r3/net/netutil.r3

#sock			| socket conectado al servidor
#done			| 1 = terminar
#rbuf * 1024		| respuesta

:recibir		| llego la respuesta
	sock 'rbuf 1023 socket-read
	0? ( drop ; )
	-? ( drop "[client] el servidor se desconecto" .println 1 'done ! ; )
	'rbuf + 0 swap c!
	'rbuf "[client]   el server contesta: %s" .println ;

:enviar | -- n		; manda un mensaje con el contador de milisegundos
	msec ":%h:" sprint
	dup "[client] envio: %s" .println
	count sock -rot socket-write ;			| adr cnt sock -> sock adr cnt

:juego
	enviar -? ( drop "[client] no pude enviar" .println ; ) drop
	sock 500 socket-ready 1? ( recibir ) drop	| espera la respuesta hasta 500 ms
	done 1? ( drop ; ) drop
	inkey [ESC] =? ( drop ; ) drop
	300 ms
	juego ;

:client
	1 "127.0.0.1" argstr 2 1234 argnum client-connect
	-? ( drop "[client] no pude conectar (esta corriendo el servidor?)" .println ; )
	'sock !
	"[client] conectado (ESC para salir)" .println
	juego
	sock socket-final ;

|-----------------
:
	socket-ini
	client
	socket-end
	"[client] fin" .println
	;
