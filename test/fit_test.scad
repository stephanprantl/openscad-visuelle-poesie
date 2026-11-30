// Smallest test print: a 5 x 2 board and three tiles.
// Checks the tile-in-channel fit, the click onto the column ridges, an empty column
// (between A and ŽÁ), the play between touching tiles ("slo" + "vo"), diacritics and Braille.
// Print, then tune clear / tile_gap / dot_d / dot_h in lib/poesie.scad.

include <../lib/poesie.scad>

POEM = [
    "A ŽÁ",
    "slovo",
];
CHUNK = 3;   // cuts "slovo" into two touching tiles

poesie();
