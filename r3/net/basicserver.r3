| DEMO 2/4 - basicserver: un cliente a la vez, mensajes de texto
| PHREDA 2024
|
| Que muestra: atender una conexion que dura (varios mensajes), sin trabarse:
| mientras espera datos sigue mirando el teclado (ESC) y la red.
|
| Protocolo: cada mensaje es un texto.  "q" = cerrar esta conexion
|                                       "Q" = apagar el servidor
| Correr:   ./r3lin r3/net/basicserver.r3 [puerto=1234]
| Cliente:  ./r3lin r3/net/basicclient.r3 [ip=127.0.0.1] [puerto=1234]
| ESC para salir.   Anterior: nbsock.r3   Siguiente: base-server.r3
^r3/net/netutil.r3

#srv			| socket que escucha
#cli			| socket del cliente conectado
#done			| 1 = apagar el servidor
#message * 1024

:recmsg | -- fin?	; mira si llego un mensaje. fin = 1 si hay que cerrar la conexion
	cli 'message 1023 socket-read
	0? ( ; )					| nada todavia
	-? ( drop "[server] el cliente se desconecto" .println 1 ; )
	dup 'message + 0 swap c!			| n  (cierra la cadena)
	dup 'message swap "[server] recibi %d bytes: %s" .println
	1 =? ( drop 'message c@				| mensaje de 1 letra: es una orden?
		$51 =? ( drop "[server] orden Q: apago el servidor" .println 1 'done ! 1 ; )
		$71 =? ( drop "[server] orden q: cierro esta conexion" .println 1 ; )
		drop 0 ; )
	drop 0 ;

:clientloop		| atiende al cliente hasta que cierre
	recmsg 1? ( drop ; ) drop
	inkey [ESC] =? ( drop 1 'done ! ; ) drop
	cli 100 socket-ready drop			| espera datos hasta 100 ms
	clientloop ;

:waitclient		| si alguien llama, lo atiende
	srv 100 socket-ready 0? ( drop ; ) drop
	srv server-accept -? ( drop ; )
	'cli !
	"[server] llego un cliente desde " .print .peer .cr .flush
	clientloop
	cli socket-final
	"[server] esperando otro cliente..." .println ;

:runserver
	1 1234 argnum server-socket
	-? ( drop "[server] no pude abrir el puerto" .println ; )
	'srv !
	"[server] escuchando, esperando un cliente (ESC para salir)" .println
	( done 0? drop
		inkey [ESC] =? ( drop 1 'done ! ) drop
		waitclient ) drop
	srv socket-final ;

:
	socket-ini
	runserver
	socket-end
	"[server] fin" .println
;
