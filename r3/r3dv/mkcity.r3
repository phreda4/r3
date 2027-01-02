|MEM 128
| mkcity.r3 -- genera media/ssv/city.ssv: los sprites de vox.ssv (0..5) y el 6, un bloque de edificio solido
| (16x16x16 con ventanas en las 4 caras). Los nombres estan en media/ssv/city.txt
^r3/lib/console.r3
^r3/lib/svox/ssmulti.r3

:CWALL $a8a09800 ;
:CWIN  $70b0ff0d ;		| ventana: metal 3, glow 1
:CROOF $5c585400 ;

#wx #wl
:win4 | --		; ventana de 2x2 voxeles en (wx,wl) en las 4 caras
	CWIN wx 0 wl wx 1+ 0 wl 1+ ssm_fill
	CWIN wx 15 wl wx 1+ 15 wl 1+ ssm_fill
	CWIN 0 wx wl 0 wx 1+ wl 1+ ssm_fill
	CWIN 15 wx wl 15 wx 1+ wl 1+ ssm_fill ;

:bloque
	16 16 16 ssm_add 6 <>? ( "el bloque no quedo en el sprite 6" .println ; ) drop
	6 ssm_edit
	CWALL 0 0 0 15 15 15 ssm_fill
	CROOF 0 0 15 15 15 15 ssm_fill
	2 'wl !
	4 ( 1? 1-
		2 'wx !
		3 ( 1? 1- win4 4 'wx +! ) drop
		3 'wl +!
		) drop ;

:main
	258 4194304 ssm_ini
	"media/ssv/vox.ssv" ssm_load
	ssm_err 1? ( "no pude cargar media/ssv/vox.ssv" .println .flush ; ) drop
	ssm_n "sprites en vox: %d" .println
	bloque
	ssm_flush
	"media/ssv/city.ssv" ssm_save
	ssm_err 1? ( "error al guardar" .println ) drop
	ssm_n "city.ssv: %d sprites" .println .flush ;
: main ;
