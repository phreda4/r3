| colisiones AABB: empaquetado 21 bits por eje (20 de valor + 1 de guarda) + sort and sweep
| registro: min | top (= max + H - L) | id        requisito: pos+tam <= $fffff
| H = $4000020000100000  L = $40000200001  x en bit 42, y en 21, z en 0
^r3/lib/console.r3
^r3/lib/rand.r3

#n 2000
#boxes * 48096		| centinela + 2000 cajas + centinela
#kmin #ktop #kid
#hits #tests #sum

:rec | i -- adr
	24 * 'boxes + 24 + ;

:pack | x y z -- v
	swap 21 << or swap 42 << or ;

:onhit | a b --
	16 + @ swap 16 + @ + 'sum +!	| aqui va la respuesta a la colision (ids)
	1 'hits +! ;

:pair | a b -- a b
	1 'tests +!
	over 8 + @ over @ -			| amax - bmin - 1
	pick2 @ pick2 8 + @ swap -	| bmax - amin - 1
	and $4000020000100000 and
	$4000020000100000 =? ( pick2 pick2 onhit ) drop ;

|---- sweep: ordenado por min, x manda en la comparacion
:sweep1 | a -- a
	dup 8 + @ $4000020000100000 - $40000200001 + $3ffffc0000000000 and	| a xlim
	over 24 +									| a xlim b
	( dup @ pick2 <? drop
		pick2 over pair 2drop
		24 + ) drop 2drop ;

:sweep
	0 rec ( n rec <? sweep1 24 + ) drop ;

|---- insercion: casi O(n) si los objetos se mueven poco
:sink | hueco -- hueco'
	( dup 24 - @ kmin >? drop
		dup dup 24 - 3 move
		24 - ) drop ;

:isort
	1 ( n <?
		dup rec dup @ 'kmin ! dup 8 + @ 'ktop ! 16 + @ 'kid !
		dup rec sink
		kmin over ! ktop over 8 + ! kid swap 16 + !
		1+ ) drop ;

|---- prueba
:newbox | i --
	dup rec >a
	1000 randmax 1000 randmax 1000 randmax pack dup a!+
	40 randmax 1+ 40 randmax 1+ 40 randmax 1+ pack +
	$4000020000100000 + $40000200001 - a!+
	a! ;

:brute
	0 rec ( n rec <?
		dup 24 + ( n rec <? pair 24 + ) drop
		24 + ) drop ;

:report
	sum tests hits "colisiones=%d pruebas=%d suma=%d" .println .flush
	0 'hits ! 0 'tests ! 0 'sum ! ;

:
	-1 'boxes !						| centinela inicial
	0 ( n <? dup newbox 1+ ) drop
	$7fffffffffffffff n rec !		| centinela final
	"fuerza bruta: " .print brute report
	isort
	"sort+sweep:   " .print sweep report
	;
