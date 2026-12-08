| Checkerboard
| An 8x8 board, white and black like a chess board.
| grid 8 1 8
: y 0? ( drop x z + 1 and 0? ( drop white ; ) drop black ; ) drop 0 ;
