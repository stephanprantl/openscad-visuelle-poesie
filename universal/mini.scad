// Miniature universal set: a test print of the real universal parts on one bed.
//
// Same channel, ridge, wall, dovetail, end-cap and tile geometry as universal.scad, only
// the modules are 4 columns x 2 rows instead of 28 x 8. Print it before the full set to check:
//   - module to module: left/right and front/back dovetails (2 x 2 modules)
//   - end caps on both sides, the orientation dot on the left caps
//   - tiles in the channel and their click onto the ridges, also across a module seam
//     (lay SVOBODA over the two upper modules, as in the preview)
//   - print and Braille on the critical glyphs: tall accented capitals (Ž, Ů), wide
//     letters (W, m), the two-column %, small punctuation
// Then tune clear / tile_gap / dovetail_clear / dot_d / dot_h in ../lib/poesie.scad.
//
// Modes: test (everything on one bed) | assembled | module | caps | plate

include <universal.scad>

mode = "test";  // [test, assembled, module, caps, plate]
MODULE = [4, 2];
// universal.scad cuts a module out of a 3 x 3 board; this bed makes that board's segments
// exactly MODULE (checked by the assert there). Plain numbers: an overridden value is
// evaluated where the variable was first assigned, before pitch & co. exist.
bed = [48, 60];
plate_bed = [240, 200];
// Braille dots at the top of the Marburg Medium / DIN 32976 range (diameter 1.3-1.6 mm),
// to feel the difference to the full set. Dot spacing (dot_pitch = 2.5) already matches;
// the cell spacing stays `pitch`, the tile width, so the tiles still match the real ones.
dot_d = 1.6;
dot_h = 0.7;
MODULES = 4;
CAP_ROWS = 2;
LETTERS = [
    ["S", 1], ["V", 1], ["O", 2], ["B", 1], ["D", 1], ["A", 1],   // SVOBODA
    ["Ž", 1], ["Ů", 1], ["W", 1], ["m", 1], ["ř", 1], ["%", 1],
    ["!", 1], [",", 1], ["0", 1],
];

if (mode == "test") {
    mod_dx = MODULE[0] * pitch + dovetail[2] + 4;
    mod_dy = mod_y1 - mod_y0 + dovetail[2] + 4;
    cap_dx = cap_w + dovetail[2] + 4;
    translate([0, -mod_y0, 0]) {
        for (c = [0 : 1], r = [0 : 1]) translate([c * mod_dx, r * mod_dy, 0]) board_module();
        for (i = [0 : CAP_ROWS - 1]) {
            translate([2 * mod_dx + i * cap_dx + cap_w, 0, 0]) end_cap(true);
            translate([2 * mod_dx + (CAP_ROWS + i) * cap_dx, 0, 0]) end_cap(false);
        }
    }
    translate([0, 2 * mod_dy + 2, 0]) letters_plate(0);
}
