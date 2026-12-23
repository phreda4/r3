| Full color: leave $RRGGBBuma, 1 = empty. r g b rgb, col rough metal glow mat
: x dup * y dup * + z dup * +
	225 >? ( drop 1 ; ) drop
	x 8 * 128 +  y 8 * 128 +  z tic + 8 * 255 and  rgb
	y 6 >? ( drop 1 6 0 mat ; ) drop ;
