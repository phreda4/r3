| Planet with two turning moons: noise, sphere, hsv. from 0 to 31 loops
:land x y z 5 noise ;

: 0 0 0 11 sphere 0 <=? ( drop
		land 135 >? ( drop 70 200 land 2 / 60 + hsv ; ) drop
		150 220 land 80 + hsv 1 1 0 mat ; ) drop
	tic 8 * 14 cos  0  tic 8 * 14 sin  2 sphere
	0 <=? ( drop 30 40 240 hsv ; ) drop
	tic 8 * 128 + 14 cos  0  tic 8 * 128 + 14 sin  2 sphere
	0 <=? ( drop 180 120 250 hsv ; ) drop
	1 ;
