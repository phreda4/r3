| Boxes and spheres with a rainbow: box, sphere, hsv. from 0 to 31 loops
: 0 -14 0  15 1 15 box 0 <=? ( drop 0 0 70 hsv ; ) drop
	-7 -8 -7  4 4 4 box 0 <=? ( drop tic 8 * 220 255 hsv ; ) drop
	7  tic 8 * 4 sin 4 -  7  6 sphere 0 <=? ( drop tic 8 * 128 + 220 255 hsv 1 6 0 mat ; ) drop
	0 2 0  2 12 2 box 0 <=? ( drop y 8 * tic 8 * + 200 255 hsv 0 0 1 mat ; ) drop
	1 ;
