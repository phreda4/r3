| voxlevels.r3 - arena-vox puzzles
| PHREDA 2026
|
| Each level is the CODE that generates the target 3dsprite (32x32x32).
| The player does not see it: they have to write their own code to copy the shape.
| The amount of code (VM tokens) used by each one is compared.
|
| The code runs once per voxel. Words: x y z (0..31, y is the height)
| min max, and the usual r3 ones (arithmetic, stack, conditions).
| It must leave a color on the stack: 0 = empty, 1..15 = palette color.

^r3/lib/mem.r3

##nlevels 8

#lvnames
"Floor" "Block" "Sphere" "Checker" "Pyramid" "Tower" "City" "Ring" 0

#lvhints
"Two layers of color 3 at the bottom. Use y."
"A 16-wide cube in the corner, color 9."
"Center 16 16 16, radius 12: sum of squares."
"Alternate 7 and 8 by the parity of x+y+z."
"Max of |x-16| and |z-16|, plus the height."
"Cylinder of radius 10, the color grows with height."
"Height = x xor z. Color from x+z."
"Distance to the center minus 10, and the height."
0

#lvcodes
"| floor
: y 2 >=? ( drop 0 ; ) drop 3 ;
"
"| block
: x y or z or 16 and 1? ( drop 0 ; ) drop 9 ;
"
"| sphere
: x 16 - dup * y 16 - dup * + z 16 - dup * +
	144 >? ( drop 0 ; ) drop 12 ;
"
"| checker
: x y + z + 1 and 7 + ;
"
"| pyramid
: x 16 - abs z 16 - abs max y +
	16 >? ( drop 0 ; ) drop 10 ;
"
"| tower
: x 16 - dup * z 16 - dup * +
	100 >? ( drop 0 ; ) drop y 2 >> 8 + ;
"
"| city
: y x z xor 15 and >=? ( drop 0 ; ) drop
	x z + 3 and 12 + ;
"
"| ring
: x 16 - dup * z 16 - dup * + sqrt 10 - dup *
	y 16 - dup * + 16 >? ( drop 0 ; ) drop 14 ;
"
0

:nthstr | n 'list -- str
	swap ( 1? 1- swap >>0 swap ) drop ;

::lvname | n -- str
	'lvnames nthstr ;
::lvhint | n -- str
	'lvhints nthstr ;
::lvcode | n -- str
	'lvcodes nthstr ;
