| wapp: servidor http/app sobre netsock (Windows, Linux, Mac)
| uso: r3 wapp.r3 [puerto=8080] [ip=127.0.0.1]   (ip 0.0.0.0 para abrirlo a la red)
| carpeta "www" = sitio; peticiones .app = funciones internas (dir, load, save ...)
^r3/net/netutil.r3

#server_socket
#client_socket

|---------------------
#ctypetext "Content-Type: text/plain"
#ctypehtml "Content-Type: text/html"

#hmethod
#huri
#hversion
#hhost
#hreferer
#hcookie
#hbody

|---------------------
::,time
	time
	dup 16 >> $ff and ,d ":" ,s
	dup 8 >> $ff and ,2d ":" ,s
	$ff and ,2d ;

::,date
	date
	dup $ff and ,d "/" ,s
	dup 8 >> $ff and ,d "/" ,s
	16 >> $ffff and ,d ;
	
:slog | str --
	mark
	,date 32 ,c ,time 32 ,c
	,s
	13 ,c 10 ,c 0 ,c
	empty
	here count "wapp.log" append ;
	
|--------------------- socket
#sa
#sl
#stall

:sent | n --
	1 <? ( drop 5 ms 1 'stall +! stall 1000 >? ( 0 'sl ! ) drop ; )
	dup 'sa +! neg 'sl +! 0 'stall ! ;

:sendall | adr len --	; envia todo; abandona tras 5 s sin avanzar
	'sl ! 'sa ! 0 'stall !
	( sl 1? drop client_socket sa sl socket-write sent ) drop ;

:safepath | str -- str 0/1	; 0 si tiene .. \ o :
	dup ( c@+ 1?
		$5c =? ( 2drop 0 ; )
		$3a =? ( 2drop 0 ; )
		$2e =? ( over c@ $2e =? ( 3drop 0 ; ) drop )
		drop ) 2drop 1 ;

:dbname? | str -- str 0/1	; nombre de archivo permitido: relativo y sin ..
	dup c@ $2f =? ( drop 0 ; ) drop
	safepath ;

|--------------------- response
:http_bad_request
	hversion ,s " 400 Bad Request" ,s ,nl ,nl ;

:http_not_implemented
	hversion ,s " 501 Not Implemented" ,s ,nl ,nl ;

:http_forbidden
	hversion ,s " 403 Forbidden" ,s ,nl ,nl ;

:http_internal_server_error
	hversion ,s " 500 Internal Server Error" ,s ,nl ,nl ;

:http_relocate
	hversion ,s " 302 Found" ,s ,nl
	"Location: " ,s "../index.html" ,s ,nl ,nl ;
	
|--------------------- request
:>>field | adr -- adr'
	>>sp dup 1+ 0 rot c! ;
	
:getvar | adr pre -- 'adr var
	drop >>sp 1+ dup | var var
	>>cr dup 2 + 
	0 rot c! | | var 'adr
	swap ;
		
:parseline
	dup c@ 13 <=? ( drop ; ) drop
	"Host:" =pre 1? ( getvar 'hhost ! parseline ; ) drop
	"Referer:" =pre 1? ( getvar 'hreferer ! parseline ; ) drop
	"Cookie:" =pre 1? ( getvar 'hcookie ! parseline ; ) drop
	>>cr 2 + |dup "%l" .println
	parseline ;
	
:parseheader | mem --
	dup 'hmethod ! >>field 
	dup 'huri ! >>field
	dup 'hversion ! >>field
	>>cr trim | request headers
	"" dup 'hhost ! dup 'hreferer ! dup 'hcookie ! 'hbody !
	parseline
	>>cr
	trim
	dup 'hbody !
	( c@+ $ff and 31 >? drop ) drop 0 swap 1- c!
	;
	
|-------------------------- parse vars
| = $3d
| & $26
|
:char>6 | char -- 6bitchar
	$20 - dup $40 and 1 >> or $3f and ;

:6>char | 6bc -- char
	$3f and $20 + ;

#appn

:name2q | str -- v
	0 ( swap c@+ 
		$2e <>? 31 >?
		char>6 rot 6 << or
		) 2drop ;
	
:parsen | -- vv | a->string
	0 ( ca@+ 1?
		$3d =? ( drop ; )
		char>6 swap 6 << or
		) nip ;

:dighex | c -- dig 
	$3A <? ( $30 - ; ) tolow $57 - ;

:parsev	| -- vv
	a> >b
	( ca@+ 1?
		$26 =? ( drop 0 cb!+ ; ) | =
		$25 =? ( drop ca@+ dighex 4 << ca@+ dighex or ) | %ff
		cb!+
		) cb!+ ;
	
|.. put in list name,value, last name=0	
|.. here body arrayvar 'here ! 
::arrayvar | 'list str -- 'list+
	>a 
	( parsen 1?
		swap !+ a> swap !+
		parsev )
	swap !+ ;

|.. here "val1" searchvar .println
::searchvar | 'list str -- str/0
	>a parsen swap
	( @+ 1?
		over =? ( drop @ ; ) 
		drop 8 + 
		) nip ;
	
#varget
#varpost

:getvars | -- 
	here 
	dup 'varget ! huri arrayvar
	dup 'varpost ! hbody arrayvar
	'here !
	;	

|--------------------------
#filename * 1024
#filemime * 32
#basedir "www"
	
:mimeURL | strl -- strl
|	".html"	=lpos 1? ( drop "text/html" 'filemime strcpy ; ) drop
|	".htm"	=lpos 1? ( drop "text/html" 'filemime strcpy ; ) drop
	".app"	=lpos 1? ( drop huri 1+ name2q 'appn ! 0 'filemime ! ; ) drop | interna	
	".css"	=lpos 1? ( drop "text/css" 'filemime strcpy ; ) drop
	".scss" =lpos 1? ( drop "text/x-scss" 'filemime strcpy ; ) drop
	".txt"	=lpos 1? ( drop "text/plain" 'filemime strcpy ; ) drop
	".jpg"	=lpos 1? ( drop "image/jpeg" 'filemime strcpy ; ) drop
	".jpeg" =lpos 1? ( drop "image/jpeg" 'filemime strcpy ; ) drop
	".bmp"	=lpos 1? ( drop "image/bmp" 'filemime strcpy ; ) drop
	".gif"	=lpos 1? ( drop "image/gif" 'filemime strcpy ; ) drop
	".png"	=lpos 1? ( drop "image/png" 'filemime strcpy ; ) drop
	".ico"	=lpos 1? ( drop "image/x-icon" 'filemime strcpy ; ) drop	
	".mp4"	=lpos 1? ( drop "video/mp4" 'filemime strcpy ; ) drop
	".m4v"	=lpos 1? ( drop "video/mp4" 'filemime strcpy ; ) drop
	".js"	=lpos 1? ( drop "application/js" 'filemime strcpy ; ) drop
	".json"	=lpos 1? ( drop "application/json" 'filemime strcpy ; ) drop
	".pdf"	=lpos 1? ( drop "application/pdf" 'filemime strcpy ; ) drop	
	".woff2" =lpos 1? ( drop "font/woff2" 'filemime strcpy ; ) drop
	".woff"	=lpos 1? ( drop "font/woff" 'filemime strcpy ; ) drop
	".ttf"	=lpos 1? ( drop "font/ttf" 'filemime strcpy ; ) drop
	"text/html" 'filemime strcpy 
	|"application/octet-stream" 'filemime strcpy 
	;
	
:remove? | ladr -- ladr
	dup ( 'filename =? ( drop ; )
		dup c@ $3f <>? drop 1- ) drop |?
	nip	
	0 over c! ;
	
:fileURL
	'basedir 'filename strcpyl 1-	| base
	huri swap strcpyl 1-			| filename
	remove?
	dup 1- c@ $2f =? ( "index.html" rot strcpyl swap ) drop
	mimeURL drop
|'filemime 'filename "file: %s mime: %s" .println
	;
	
:http_not_found
	mark
	hversion ,s " 404 File Not Found" ,s ,nl ,nl 
	memsize sendall
	empty
	;

:http_forbidden_send
	mark
	http_forbidden
	memsize sendall
	empty
	;

|---------- APP
:loadfile
	here swap load 'here ! ;

:sendokplain
	sizemem | len body
	mark
	hversion ,s " 200 OK" ,s ,nl
	"Content-Type: text/plain" ,s ,nl
	"Content-Length: " ,s ,d ,nl ,nl
	memsize sendall
	empty
	memsize sendall
	;
	
|--------- FILES
:getname | str -- name str 
	dup ( c@+ 1? $7e <>? drop ) drop | name~str
	0 over 1- c! ;
	
:dbload
	hbody dbname? 0? ( 2drop http_forbidden_send ; ) 2drop
	mark
	here hbody load 'here !
	sendokplain empty ;

:dbsave
	hbody getname | name str
	over dbname? 0? ( 4drop http_forbidden_send ; ) 2drop
	mark
	count rot save |::save | 'from cnt "filename" -- 	
	"ok" ,s sendokplain empty ;

:dbremove
	hbody dbname? 0? ( 2drop http_forbidden_send ; ) 2drop
	mark
	hbody delete
	"ok" ,s sendokplain empty ;
	
:DT2str | adr --	; Windows: 2 qwords con los campos empaquetados; Linux/Mac: struct tm
|WIN|	@+	dup date.y ,d "-" ,s dup date.m ,2d "-" ,s date.d ,2d " " ,s
|WIN|	@	dup time.h ,2d ":" ,s dup time.m ,2d ":" ,s time.s ,2d
|LIN|	dup date.y ,d "-" ,s dup date.m ,2d "-" ,s dup date.d ,2d " " ,s
|LIN|	dup time.h ,2d ":" ,s dup time.m ,2d ":" ,s time.s ,2d
|MAC|	dup date.y ,d "-" ,s dup date.m ,2d "-" ,s dup date.d ,2d " " ,s
|MAC|	dup time.h ,2d ":" ,s dup time.m ,2d ":" ,s time.s ,2d
	;
	
:fileadd | fn --
	dup FNAME 
	dup ".." = 1? ( 3drop ; ) drop
	dup "." = 1? ( 3drop ; ) drop
	,s "{" ,s | NAME
	dup FDIR ,h "{" ,s | file/dir
	dup FSIZEF ,d "{" ,s | size
	dup FWRITEDT DT2str "{" ,s | dt last write
	dup FCREADT DT2str "{" ,s | dt create
	"^" ,s drop ;
		
:filedir
	hbody dbname? 0? ( 2drop http_forbidden_send ; ) 2drop
	mark
	"name{type{size{dtwrite{dtcreate{^" ,s
	hbody ffirst 
	( 1? fileadd fnext ) drop	
	sendokplain empty ;
	
:makedir
	hbody dbname? 0? ( 2drop http_forbidden_send ; ) 2drop
|WIN|	hbody 0 CreateDirectory drop
|LIN|	hbody $1ed libc-mkdir drop
|MAC|	hbody $1ed libc-mkdir drop
	mark sendokplain empty ;
	
:removedir
	hbody dbname? 0? ( 2drop http_forbidden_send ; ) 2drop
|WIN|	hbody RemoveDirectory drop
|LIN|	hbody libc-rmdir drop
|MAC|	hbody libc-rmdir drop
	mark sendokplain empty ;

|-----	APP
:checkprog
	;
	
:genprog
	;
	
|----------
#nstaten * 256
#nstatex 
'filedir 'makedir 'removedir  	
'dbload 'dbsave 'dbremove
'checkprog 'genprog
0
#nstates 
"dir" "makedir" "remdir" 
"load" "save" "remove"
"checkprog" "genprog"
0

:buildnames
	'nstaten >a
	'nstates ( 
		dup c@ 1? drop
		dup name2q a!+
		>>0 ) 2drop
	0 a! ;
	
:execstate
	'nstaten ( @+ 0? ( 2drop "no app" .println http_not_found ; )
		appn <>? drop ) drop
	'nstaten - 8 -
	'nstatex + @ ex ;
	
|----------------------------------------	
:sendOK
	sizemem | len body
	mark
	hversion ,s " 200 OK" ,s ,nl
	"Content-Type: " ,s 'filemime ,s ,nl 
	"Content-Length: " ,s ,d ,nl ,nl | len body
	memsize sendall
	empty
	memsize sendall
	;
	
:sendresponse
	huri 1+ safepath 0? ( 2drop http_forbidden_send ; ) 2drop
	fileURL
	filemime 0? ( drop execstate ; ) drop
	'filename filexist 0? ( drop http_not_found ; ) drop
	mark
	here 'filename load 'here !	
|	'filename " load %s " .print
	sendOK empty ;
	
|--------------------------	
:dumpreq
|	client_addr "[%h] <<<< " .println
	huri .print "|" .print hmethod .print "|" .print
	|hversion .print "|" .print
	|hhost .print "|" .print 
	|hreferer .print "|" .print 
	hcookie .print "|" .print 
	|hbody .print
	.cr
	;

|---------------- lectura de la peticion
#rq0
#rqn
#rqt
#he
:MAXREQ $fff0 ;

:hdrend | -- adr/0	; direccion despues de la linea en blanco
	rq0 ( rq0 rqn + 3 - <?
		dup d@ $0a0d0a0d =? ( drop 4 + ; )
		drop 1+ ) drop 0 ;

:clen | -- n	; Content-Length (0 si no esta)
	rq0 ( he <?
		dup c@ 10 =? ( drop
			1+ "content-length:" =pre 1? ( drop 15 + getnro nip ; ) drop 1- 10 )
		drop 1+ ) drop 0 ;

:rqcomplete | -- 0/1
	he 0? ( drop hdrend 'he ! he ) 0? ( ; ) drop
	he rq0 - clen + rqn <=? ( drop 1 ; ) drop 0 ;

:rqmore
	msec rqt - 5000 >? ( drop ; ) drop
	client_socket 1000 socket-ready 0? ( drop rqmore ; ) drop
	client_socket rq0 rqn + MAXREQ rqn - socket-read
	0? ( drop rqmore ; )
	1 <? ( drop ; )
	'rqn +!
	0 rq0 rqn + c!
	rqn MAXREQ >=? ( drop ; ) drop
	rqcomplete 0? ( drop rqmore ; ) drop ;

:recvreq | adr -- len	; lee la peticion completa (cabecera + Content-Length), max MAXREQ
	'rq0 ! 0 'rqn ! 0 'he ! msec 'rqt !
	0 rq0 c!
	rqmore rqn ;

|----------------------------------------			
:handlerequest
	mark
	here dup recvreq
	0? ( 2drop client_socket socket-final empty ; )
	over + 1+ 'here !
	
	dup slog
	
	parseheader
	
	dumpreq
	getvars
	sendresponse
	client_socket socket-final
	empty
	;
	
|---------------	
:webserver
	inkey [ESC] =? ( drop ; ) drop
	server_socket 100 socket-ready 0? ( drop webserver ; ) drop
	server_socket server-accept -? ( drop webserver ; )
	'client_socket !
	handlerequest
	webserver ;
	
:serverini
	socket-ini
	2 "127.0.0.1" argstr 1 8080 argnum server-socket-ip
	-? ( drop "no se pudo abrir el puerto" .println ; )
	'server_socket !
	1 8080 argnum "App port:%d" .println
	"******" slog
	webserver
	server_socket socket-final
	;
	
:serverend	
	"End App" .println
	socket-end ;
	
: |<<<<< BOOT <<<<<<<
	buildnames
	serverini
	serverend
	;
