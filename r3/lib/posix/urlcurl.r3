| url2file con curl (Linux, Mac)
| PHREDA 2026
|
| Si la descarga falla queda el archivo anterior: se baja a file.part y se renombra.
| Las url o nombres con comilla simple se rechazan (van a la linea de comandos).
^r3/lib/console.r3
^r3/lib/mem.r3

#urlb * 2048
#filb * 1024
#cmd * 8192

:comilla? | "" -- 0/1
	( c@+ 1? $27 =? ( 2drop 1 ; ) drop ) 2drop 0 ;

::DeleteUrlCacheEntry | url -- ; curl no tiene cache
	drop ;

::url2file | url file --
	'filb strcpy 'urlb strcpy		| copias: pueden venir de sprint o de here
	'urlb comilla? 1? ( drop "url2file: url con comilla" .println ; ) drop
	'filb comilla? 1? ( drop "url2file: nombre con comilla" .println ; ) drop
	mark
	'cmd 'here !
	"curl -sSfL --connect-timeout 15 --max-time 120 -A 'Mozilla/5.0' -o '" ,s
	'filb ,s ".part' '" ,s
	'urlb ,s "' && mv -f '" ,s
	'filb ,s ".part' '" ,s
	'filb ,s "' || rm -f '" ,s
	'filb ,s ".part'" ,s
	0 ,c
	empty
	.flush
	'cmd sys ;

::url2filec | url file --
	url2file ;
