// Miniature universal set: a test print of the universal parts on one bed.
//
// Modules of 6 columns x 2 rows instead of 28 x 8, all sizes of the snap fit and the Braille are
// those of universal.scad. Only the borders differ: they are short enough for one piece per side.
// Check:
//   - board: push the 2 x 2 modules together, then the left and right border, then the top and
//     bottom border. Each border is one piece across both modules, which stiffens the seams.
//   - tiles: press straight down until they click, in either direction; push them sideways;
//     lift them by the front or back edge. Also across a module seam (SVOBODA, as in the preview)
//   - print and Braille on the critical glyphs: tall accented capitals (Ž, Ů), wide
//     letters (W, m), the two-column %, small punctuation
// Then tune, if needed (all in ../lib/poesie.scad):
//   tiles too tight / loose: clear, post_clear; click too hard / weak: catch, catch_out
//   modules too tight / loose: tongue_preload; they pull apart too hard / easily: tongue_bump
//
// Modes: test (everything on one bed) | fit (small sample: one piece of board, both kinds of
//        tongue, tiles with print and Braille; without colour change) | assembled | module | plate

include <universal.scad>

mode = "test";  // [test, fit, assembled, module, plate]
MODULE = [6, 2];
// universal.scad cuts a module out of a 3 x 3 board; this bed makes that board's segments
// exactly MODULE (checked by the assert there). Plain numbers: an overridden value is
// evaluated where the variable was first assigned, before pitch & co. exist.
bed = [64, 60];
plate_bed = [240, 200];
split_borders = false;
MODULES = 4;
MAX_COLS = 2;
MAX_ROWS = 2;
LETTERS = [
    ["S", 1], ["V", 1], ["O", 2], ["B", 1], ["D", 1], ["A", 1],   // SVOBODA
    ["Ž", 1], ["Ů", 1], ["W", 1], ["m", 1], ["ř", 1], ["%", 1],
    ["!", 1], [",", 1], ["0", 1],
];

if (mode == "test") {
    mod_dx = MODULE[0] * pitch + tongue[1] + 3;
    mod_dy = mod_y1 - mod_y0 + tongue[1] + 3;
    translate([0, -mod_y0, 0]) {
        for (c = [0 : 1], r = [0 : 1]) translate([c * mod_dx, r * mod_dy, 0]) board_module();
        translate([2 * mod_dx + cap_w, 0, 0]) end_cap(true, 2);
        translate([2 * mod_dx + cap_w + tongue[1] + 3, 0, 0]) end_cap(false, 2);
    }
    // bottom and top border, standing at the right edge of the bed
    for (i = [0, 1])
        translate([2 * mod_dx + 2 * cap_w + tongue[1] + right_cap_w + 6 + i * (tongue[1] + 3), right_cap_w + 2 * MODULE[0] * pitch, 0])
            rotate(-90) edge_cap(i == 1, 2);
    translate([0, 2 * mod_dy + 2, 0]) letters_plate(0);
}

if (mode == "fit") {
    intersection() {                       // 3 columns x 1 row with a left and a front pocket
        board_module();
        translate([0, mod_y0, 0]) cube([3 * pitch + post_w / 2, border_w + row_pitch, 50]);
    }
    translate([-tongue[1] - 4, 0, 0]) intersection() {      // end cap with one tongue
        end_cap(true);
        translate([-cap_w, mod_y0, 0]) cube([50, border_w + row_pitch, 50]);
    }
    translate([0, mod_y0 - tongue[1] - 4, 0]) intersection() {   // bottom border with one tongue
        edge_cap(false, 1);
        translate([2 * pitch - 4, -cap_w, 0]) cube([pitch + 8, 50, 50]);
    }
    for (i = [0 : 2]) translate([3 * pitch + 4 + i * tile_sx, 0, 0]) tile(expand(["S", "Ž", "%"][i]));
}
