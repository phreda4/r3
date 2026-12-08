voxlevels - puzzles of arena-vox
================================

Every *.r3 file in this folder is a puzzle (the file name sets the order). The file is the code, for
the rcodevm, that generates the hidden 3dsprite; the player writes their own code to copy it.

  | Name of the puzzle                 line 1: comment with the name (menu)
  | A hint for the player              line 2: comment with the hint (button Hint)
  | grid 7 7 7                         line 3 (optional): size of the grid in x y z (default 32 32 32)
  : y -2 >=? ( drop 0 ; ) drop green ;

The code runs once per voxel of the grid and must leave a color on the stack (0 = empty).
Words: x y z (centered on the grid: 7 goes from -3 to 3, 8 from -3 to 4), min max sign, the color
names and the usual r3 ones. The 3d view scales each puzzle so its grid fills the same space.

Colors (the numbers of Replicube): white 1, grey 2, black 3, darkbrown 4, brown 5, pink 6, red 7,
orange 8, yellow 9, lightgreen 10, green 11, darkblue 12, blue 13, lightblue 14, purple 15, peach 16.
17..28 are extra colors, 29..31 are used to mark the differences.

The puzzles r001 .. r076 are translations to r3forth of the solutions of the collection
"Replicube Solutions" for the game Replicube (levels 001 to 076). They were checked voxel by voxel
against the original Lua code. Notes:
 - The collection does not include the size of the grid of each level: they were chosen to fit the
   code (even sizes go from -(n/2-1) to n/2, as in the game).
 - The numbers of the colors that are used with arithmetic (red + y, x + y + 10 ...) follow the
   order above, which was deduced from the solutions.
 - 068-burger uses two variables that the collection does not define: r = 6 and d = round(sqrt(x^2+z^2)).
 - The files 01 .. 08 are original warm-up puzzles.
