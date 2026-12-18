| DEMO 4/4 - chat-client: cliente del chat con una linea de edicion propia
| PHREDA 2023
|
| Que muestra: un cliente que a la vez lee la red y el teclado sin bloquearse
| (por eso no usa .input: arma la linea tecla por tecla con inkey). Los mensajes
| que llegan se escriben arriba y la linea que se esta tipeando se vuelve a dibujar.
| Usa el protocolo de tramas [largo][tipo][texto] descripto en chat-server.r3.
|
| Correr:   ./r3lin r3/net/chat-client.r3 [ip=127.0.0.1] [puerto=9999] [nombre=JCarlos]
| Escribi y Enter para enviar, backspace borra, ESC sale.   Anterior: base-client.r3
^r3/net/netutil.r3

#sock			| socket conectado al servidor
#done			| 1 = terminar
#rch * 576		| canal de entrada: sock fill buf
#line * 256		| linea que se esta escribiendo
#ll			| largo de la linea (en bytes)

:redraw			| borra la linea de la pantalla y la dibuja de nuevo con el prompt
	"^[2K" .printe 13 .emit
	"> " .write 'line .write .flush ;

|--- red -> pantalla
:onframe | tipo "texto" largo --	; tipo 1 = mensaje, tipo 3 = aviso del servidor
	drop swap
	"^[2K" .printe 13 .emit
	3 =? ( "* " .write )
	drop .write .cr
	redraw ;

|--- teclado -> linea
:addch | c --		; agrega un byte a la linea (si entra)
	ll 250 <? ( drop 'line ll + c! 1 'll +! 0 'line ll + c! ; ) 2drop ;

:back			| borra la ultima letra (una letra UTF-8 puede tener varios bytes)
	( ll 1? drop
		-1 'll +!
		'line ll + dup c@ swap 0 swap c!
		$c0 and $80 <>? ( drop ; ) drop
		) drop ;

:sendline		| Enter: manda la linea como mensaje (tipo 1)
	ll 0? ( drop ; ) drop
	sock 1 'line frame-send
	-? ( drop 1 'done ! ) drop
	0 'll ! 0 'line c!
	redraw ;

:onkey | key --
	[ENTER] =? ( drop sendline ; )
	[ESC] =? ( drop 1 'done ! ; )
	[BACK] =? ( drop back redraw ; )
	dup $ff and 32 <? ( 2drop ; ) drop		| teclas de control: se ignoran
	( dup $ff and 1? addch 8 >> ) 2drop		| los bytes de la tecla, de a uno
	redraw ;

:loop
	'rch ch-read
	-? ( drop .cr "[client] el servidor se desconecto" .println ; ) drop
	'rch 'onframe ch-frames				| red
	inkey 1? ( dup onkey ) drop			| teclado
	done 1? ( drop ; ) drop
	sock 15 socket-ready drop			| descansa hasta que llegue algo
	loop ;

:clientmain
	.cls
	1 "127.0.0.1" argstr 2 9999 argnum client-connect
	-? ( drop "[client] no pude conectar (esta corriendo el servidor?)" .println ; )
	dup 'sock ! 'rch ch-init
	sock 2 3 "JCarlos" argstr frame-send drop	| tipo 2: me presento
	"[client] conectado. Enter envia, ESC sale" .println
	redraw
	loop
	sock socket-final ;

:
	socket-ini
	clientmain
	socket-end
	"[client] fin" .println
	;
