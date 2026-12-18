| DEMO 4/4 - chat-server: un chat con varios clientes
| PHREDA 2023
|
| Que muestra: un protocolo propio sobre TCP. TCP es un flujo de bytes (no guarda
| donde termina cada mensaje), asi que cada mensaje viaja en una "trama":
|     [largo][tipo][texto]       largo = 1 + cantidad de bytes del texto (maximo 255)
| Los canales (ch-read / ch-frames, ver netutil.r3) juntan los bytes que llegan y
| entregan solo tramas completas, aunque lleguen pegadas o partidas.
|
|   cliente -> servidor:  tipo 2 = "hola, me llamo <texto>"     tipo 1 = mensaje
|   servidor -> clientes: tipo 1 = "nombre: mensaje"            tipo 3 = aviso del server
|
| Correr:   ./r3lin r3/net/chat-server.r3 [puerto=9999]
| Cliente:  ./r3lin r3/net/chat-client.r3 [ip=127.0.0.1] [puerto=9999] [nombre]
| ESC para salir.   Anterior: base-server.r3
^r3/net/netutil.r3

#MAXP 16
#srv			| socket que escucha
#people * 9216		| MAXP canales de 576 bytes: sock fill buf   (sock 0 = lugar libre)
#names * 512		| MAXP nombres de 32 bytes
#who			| cliente que se esta atendiendo
#newsock
#btype
#bstr

:]p | n -- adr		; canal del cliente n
	576 * 'people + ;
:]n | n -- adr		; nombre del cliente n
	5 << 'names + ;

:bcast | tipo "str" --	; manda una trama a todos los conectados
	'bstr ! 'btype !
	0 ( MAXP <?
		dup ]p @ 1? ( dup btype bstr frame-send drop ) drop
		1+ ) drop ;

:showpeople		| lista los conectados
	"[server] conectados:" .println
	0 ( MAXP <?
		dup ]p @ 1? ( over dup ]n swap "   %d. %s" .println ) drop
		1+ ) drop ;

|--- lo que llega de un cliente (cada trama completa llama a onframe)
:dohello | name --	; tipo 2: el cliente dice como se llama
	0 over 23 + c!				| nombre de hasta 23 letras
	who ]n strcpy
	who ]n "%s se unio" sprint
	dup "[server] " .print .println
	3 swap bcast
	showpeople ;

:domsg | text --	; tipo 1: mensaje para todos
	who ]n "%s: %s" sprint
	dup "[server] " .print .println
	1 swap bcast ;

:onframe | tipo "texto" largo --
	drop swap
	2 =? ( drop dohello ; )
	1 =? ( drop domsg ; )
	2drop ;					| tipo desconocido: se ignora

:droppeer		| el cliente who se fue
	who ]p @ socket-final
	0 who ]p !
	0 who ]p 8 + !
	who ]n "%s salio" sprint
	dup "[server] " .print .println
	3 swap bcast ;

:poll1 | n --		; mira si el cliente n mando algo
	'who !
	who ]p @ 0? ( drop ; ) drop		| lugar libre
	who ]p ch-read
	-? ( drop droppeer ; ) drop		| se desconecto
	who ]p 'onframe ch-frames ;		| procesa las tramas completas

|--- clientes nuevos
:addpeer | sock --
	'newsock !
	0 ( MAXP <?
		dup ]p @ 0? ( drop 'who !		| lugar libre
			newsock who ]p ch-init
			"anon" who ]n strcpy		| hasta que mande su nombre
			; ) drop
		1+ ) drop
	newsock 3 "servidor lleno" frame-send drop
	newsock socket-final ;

:accept
	srv server-accept -? ( drop ; )
	"[server] llego un cliente desde " .print .peer .cr .flush
	addpeer ;

:servermain
	( inkey [ESC] <>? drop
		0 ( MAXP <? dup poll1 1+ ) drop	| atiende a los conectados
		srv 50 socket-ready 1? ( accept ) drop	| y a los que llaman
		) drop ;

:initnet
	1 9999 argnum server-socket
	-? ( drop "[server] no pude abrir el puerto" .println ; )
	'srv !
	"[server] chat escuchando (ESC para salir)" .println
	servermain
	0 ( MAXP <? dup ]p @ 1? ( dup socket-final ) drop 1+ ) drop
	srv socket-final ;

:
	socket-ini
	initnet
	socket-end
	"[server] fin" .println
	;
