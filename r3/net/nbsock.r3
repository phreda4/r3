| DEMO 1/4 - nbsock: el servidor mas simple, sin bloqueo
| PHREDA 2025
|
| Que muestra: el ciclo basico de un servidor con netsock
|   server-socket -> (socket-ready -> server-accept -> socket-read -> socket-final)*
| Cada vez atiende UN cliente: lo acepta, lee lo que mande y lo cierra.
|
| Correr:  ./r3lin r3/net/nbsock.r3 [puerto=9999]
| Probar:  en otra consola   echo hola | nc 127.0.0.1 9999
| ESC para salir.   Siguiente demo: basicserver.r3 / basicclient.r3
^r3/net/netutil.r3

#srv			| socket que escucha
#rbuf * 256		| lo que manda el cliente

:leer | sock --		; espera hasta 100 ms un mensaje y lo muestra
	dup 100 socket-ready 0? ( 2drop "   (no mando nada)" .println ; ) drop
	'rbuf 255 socket-read
	1 <? ( drop "   (cerro sin mandar nada)" .println ; )
	'rbuf + 0 swap c!			| cierra la cadena con 0
	'rbuf "   recibido: %s" .println ;

:atender | sock --
	"[server] cliente conectado: " .print .peer .cr .flush
	dup leer
	socket-final
	"[server] conexion cerrada" .println ;

:esperar			| se repite hasta ESC
	inkey [ESC] =? ( drop ; ) drop
	srv 100 socket-ready 0? ( drop esperar ; ) drop	| nadie llamo: vuelve a mirar
	srv server-accept -? ( drop esperar ; )
	atender
	esperar ;

:main
	1 9999 argnum server-socket
	-? ( drop "[server] no pude abrir el puerto" .println ; )
	'srv !
	"[server] escuchando (ESC para salir)" .println
	esperar
	srv socket-final ;

:
	socket-ini
	main
	socket-end
	;
