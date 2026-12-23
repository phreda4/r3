| voxhist - deshacer / rehacer de varios niveles para un sprite de ssmulti
| PHREDA 2026
|
| Anillo de HMAX copias completas (ssm_snap). Deshacer y rehacer intercambian
| el sprite abierto con su copia, sin memoria extra por nivel.
|
|   h_ini      una vez, despues de ssm_ini: reserva la memoria en here
|   h_reset    olvida el historial (al cambiar de sprite)
|   h_push     -- adr   antes de modificar el sprite abierto; adr = la copia
|   h_undo     h_redo
|   hnu hnr    niveles que se pueden deshacer / rehacer
^./ssmulti.r3

#HMAX 32		| potencia de 2
##hnu ##hnr
#hbase			| posicion en el anillo de la entrada mas vieja
#hbuf #htmp

:hadr | i -- adr
	hbase + HMAX 1 - and ssm_snapsz * hbuf + ;

::h_ini | --
	here 'htmp ! ssm_snapsz 'here +!
	here 'hbuf ! HMAX ssm_snapsz * 'here +! ;

::h_reset | --
	0 'hnu ! 0 'hnr ! 0 'hbase ! ;

::h_push | -- adr
	hnu HMAX >=? ( 1 'hbase +! -1 'hnu +! ) drop
	hnu hadr dup ssm_snap
	1 'hnu +!  0 'hnr ! ;

:hswap | adr --		; intercambia el sprite abierto con la copia
	htmp ssm_snap
	dup ssm_rest
	htmp ssm_snapsz cmove ;

::h_undo | --
	hnu 0? ( drop ; ) drop
	-1 'hnu +!  hnu hadr hswap  1 'hnr +! ;

::h_redo | --
	hnr 0? ( drop ; ) drop
	hnu hadr hswap  1 'hnu +!  -1 'hnr +! ;
