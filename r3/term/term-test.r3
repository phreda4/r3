| term-test.r3 - test de console.r3 portable (win, lin, mac, hai); no necesita terminal real
| uso: r3 r3/term/term-test.r3   (desde la raiz del repo; CI: sh r3/term/term-ci.sh <ejecutable>)
| salida: lineas PASS/FAIL/WARN/INFO y al final "TERMTEST DONE pass=.. fail=.. warn=.."
^r3/lib/console.r3

#cap * 256
#ex * 16
#big * 18100
#np #nf #nw

:pass | "name" --
	1 'np +! "PASS %s" .println ;
:fail | "name" --
	1 'nf +! "FAIL %s" .println ;
:warn | "name" --
	1 'nw +! "WARN %s" .println ;

:t.chk | "exp" "name" -- ; compara lo capturado en cap con exp
	swap 'cap swap cmpstr
	0? ( drop pass ; ) drop fail ;

:t.chkw | "exp" "name" -- ; como t.chk pero un desvio es solo WARN (comportamiento no garantizado)
	swap 'cap swap cmpstr
	0? ( drop pass ; ) drop warn ;

:t.eq | got exp "name" --
	-rot =? ( drop pass ; ) drop fail ;

:t.cap | -- ; captura el buffer de salida en cap (sin escribirlo)
	'cap strcpybuf ;

:esc | "fmt" -- str ; el formato recibe ESC como %k de primer argumento
	27 swap sprint ;

:os.name
|WIN|	"win"
|LIN|	"lin"
|MAC|	"mac"
|HAI|	"hai"
	;

|--- API: todas estas palabras deben existir en todos los backends (si falta alguna no compila)
:t.api
	'rows 'cols 'inkey 'inevt 'getevt 'evtkey 'evtmxy 'evtmx 'evtmy 'evtmb 'evtmw
	'.onresize '.reterm '.free '.enable-mouse '.disable-mouse 'getch 'waitkey 'waitesc
	'.flush '.cl '.type '.emit '.uemit '.print '.println '.input 'r3run
	'.getterminfo 'kbhit
	30 ( 1? 1- swap drop ) drop
	"api: palabras de consola presentes" pass ;

|--- ninguna palabra de entrada/tamano debe dejar la pila distinta (se comen o dejan valores del que llama)
:t.bal
	$1234 .getterminfo $1234 ".getterminfo deja la pila igual" t.eq
	$1234 inkey drop $1234 "inkey deja la pila igual" t.eq
	$1234 inevt drop $1234 "inevt deja la pila igual" t.eq
	$1234 kbhit drop $1234 "kbhit deja la pila igual" t.eq
	$1234 .enable-mouse .disable-mouse $1234 "enable/disable-mouse dejan la pila igual" t.eq
	$1234 .reterm $1234 ".reterm deja la pila igual" t.eq ;

|--- salida: secuencias exactas
:t.out
	.cl 5 3 .at t.cap "%k[3;5H" esc "at x=5 y=3 -> ESC[3;5H" t.chk
	.cl .home t.cap "%k[H" esc "home" t.chk
	.cl .cls t.cap 27 27 "%k[H%k[J" sprint "cls" t.chk
	.cl 7 .col t.cap "%k[7G" esc "col" t.chk
	.cl .eline t.cap "%k[K" esc "eline" t.chk
	.cl 4 .ndel t.cap "%k[4X" esc "ndel" t.chk
	.cl .hidec t.cap "%k[?25l" esc "hidec" t.chk
	.cl .showc t.cap "%k[?25h" esc "showc" t.chk
	.cl 20 .scrolloff t.cap "%k[1;20r" esc "scrolloff" t.chk
	.cl .Red t.cap "%k[31m" esc "Red" t.chk
	.cl .Redl t.cap "%k[31;1m" esc "Redl" t.chk
	.cl .BBlue t.cap "%k[44m" esc "BBlue" t.chk
	.cl 200 .fc t.cap "%k[38;5;200m" esc "fc 200" t.chk
	.cl 200 .bc t.cap "%k[48;5;200m" esc "bc 200" t.chk
	.cl 1 2 3 .fgrgb t.cap "%k[38;2;1;2;3m" esc "fgrgb r g b" t.chk
	.cl 1 2 3 .bgrgb t.cap "%k[48;2;1;2;3m" esc "bgrgb r g b" t.chk
	.cl $ff8040 .fg32 t.cap "%k[38;2;255;128;64m" esc "fg32 $rrggbb" t.chk
	.cl $010203 .bg32 t.cap "%k[48;2;1;2;3m" esc "bg32 $rrggbb" t.chk
	.cl .Bold t.cap "%k[1m" esc "Bold" t.chk
	.cl .Reset t.cap "%k[0m" esc "Reset" t.chk ;

|--- salida: texto, UTF-8 y repeticiones
:t.txt
	.cl .cr t.cap 13 'ex c! 10 'ex 1+ c! 0 'ex 2 + c! 'ex "cr = CR LF" t.chk
	.cl .sp t.cap " " "sp" t.chk
	.cl 7 "n=%d" .print "ab" .write t.cap "n=7ab" "print + write" t.chk
	.cl "ab" 3 swap .rep t.cap "ababab" "rep" t.chk
	.cl 3 .nsp t.cap " %k[2b" esc "nsp 3 (REP: 1 espacio + ESC[2b)" t.chk
	.cl 4 120 .nch t.cap "x%k[3b" esc "nch 4 x (REP: x + ESC[3b)" t.chk
	.cl 1 .nsp t.cap " " "nsp 1 (n<2 no soportado con REP)" t.chkw
	.cl 0 .nsp t.cap "" "nsp 0 (n<2 no soportado con REP)" t.chkw
	.cl "^[31mA" .printe t.cap "%k[31mA" esc "printe ^ = ESC" t.chk
	0 'ex !
	.cl $e9 .uemit t.cap $a9c3 'ex ! 'ex "uemit U+00E9" t.chk
	.cl $20ac .uemit t.cap $ac82e2 'ex ! 'ex "uemit U+20AC" t.chk
	.cl $1f600 .uemit t.cap $80989ff0 'ex ! 'ex "uemit U+1F600" t.chk
	.cl $d800 .uemit $110000 .uemit t.cap "" "uemit invalidos no emiten" t.chk
	$41 .ukey nip 1 "ukey ascii" t.eq
	$a9c3 .ukey nip 2 "ukey 2 bytes" t.eq
	$ac82e2 .ukey nip 3 "ukey 3 bytes" t.eq
	$80989ff0 .ukey nip 4 "ukey 4 bytes" t.eq
	$80 .ukey nip 0 "ukey invalido" t.eq ;

|--- buffer: un .type mayor que el buffer no pisa memoria
:t.buf
	'big 32 18000 cfill
	$5aa5 here 1000 + !
	.cl 'big 18000 .type .cr .flush
	here 1000 + @ $5aa5 "type grande: memoria intacta" t.eq
	.cl 'big 12000 + "%s" .print .cr .flush
	.cl 5 "n=%d" .print t.cap "n=5" "print 6000 bytes y luego print normal" t.chk ;

|--- .print / .fc no deben tocar la memoria en here (tuTree arma ahi el nombre antes de .fc)
:t.here
	$4342 here !
	.cl 11 .fc 5 "n=%d" .print .cl
	here @ $4342 ".print no pisa here" t.eq ;

|--- entrada y tamano: no bloquea, no necesita tty
:t.nb | "name" xt --
	msec swap ex msec swap - 2000 <? ( drop pass ; ) drop fail ;

:t.rs ;
:t.k inkey drop ;
:t.e inevt drop ;
:t.in
	"inkey no bloquea" 't.k t.nb
	"inevt no bloquea" 't.e t.nb
	't.rs .onresize
	"inevt con .onresize no bloquea" 't.e t.nb
	.enable-mouse .disable-mouse .cr .flush
	"enable/disable-mouse" pass
	rows cols "INFO tamano %dx%d (cols x rows)" .println
	.getterminfo
	rows 0 >? ( drop cols 0 >? ( drop "tamano > 0 (80x24 si no hay terminal)" pass ; ) ) drop
	"tamano > 0 (80x24 si no hay terminal)" fail ;

:
	os.name "TERMTEST os=%s" .println
	.reterm
	t.api t.bal t.out t.txt t.buf t.here t.in
	nw nf np "TERMTEST DONE pass=%d fail=%d warn=%d" .println
	.flush ;
