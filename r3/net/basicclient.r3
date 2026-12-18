| DEMO 2/4 - basicclient: escribe lineas y las manda al servidor
| PHREDA 2024
|
| Que muestra: client-connect -> socket-write por cada linea -> socket-final
| Escribi un texto y Enter para enviarlo.  "q" = termina (el server cierra la conexion)
| Para apagar el servidor mandale "Q".
|
| Correr:   ./r3lin r3/net/basicclient.r3 [ip=127.0.0.1] [puerto=1234]
| Servidor: basicserver.r3.   Anterior: nbsock.r3   Siguiente: base-client.r3
^r3/net/netutil.r3

#sock			| socket conectado al servidor

:loopcl			| pide una linea, la manda, y repite
	"> " .print .input .cr
	'pad c@ 0? ( drop loopcl ; ) drop		| linea vacia: no manda nada
	'pad "[client] envio: %s" .println
	sock 'pad count socket-write
	-? ( drop "[client] el servidor cerro la conexion" .println ; ) drop
	'pad count 1 =? ( drop c@ tolow $71 =? ( drop ; ) drop loopcl ; ) 2drop	| "q" = salir
	loopcl ;

:client
	1 "127.0.0.1" argstr 2 1234 argnum client-connect
	-? ( drop "[client] no pude conectar (esta corriendo el servidor?)" .println ; )
	'sock !
	"[client] conectado. Escribi un texto y Enter; q para salir" .println
	loopcl
	sock socket-final ;

|-----------------
:
	socket-ini
	client
	socket-end
	"[client] fin" .println
;
