| Free mode: F1 runs. x y z from -16 to 15, y is the height. tic is the time (F2 plays).
| colors: 0 empty, 1..16 or white grey black darkbrown brown pink red orange yellow
| lightgreen green darkblue blue lightblue purple peach
: x dup * y dup * + z dup * +
	tic 12 mod 4 + dup * >? ( drop 0 ; ) drop
	x y z + + 1 and red + ;
