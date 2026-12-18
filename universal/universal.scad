// Universal set: one print run that can build every poem (and new ones).
//
//   - Board: identical modules of MODULE columns x rows, joined with dovetails in any
//     arrangement (e.g. 2 x 4 for Potouchlost, 3 x 1 for Rozvíjené umění, 1 x 5 for
//     Ideálně zorganizované umění). Channels run open through the left/right seams, so a
//     line can span several modules. End caps close the channels on the left and right.
//   - Letters: single-character tiles. set.scad (written by ../make_universal.py) holds how
//     many of each character are needed so that every poem in ../poems can be laid.
//
// Modes: module | caps | plate | assembled (preview: 2 x 2 modules with caps and a few tiles)
// mini.scad is a small test print of these same parts.

include <../lib/poesie.scad>
include <set.scad>

mode = "assembled";  // [assembled, module, caps, plate]
MODULE = [28, 8];    // columns x rows of one board module (largest that fits `bed`)
cap_w = 8;           // width of an end cap
right_cap_w = cap_w; // the right cap holds the pockets, which are longer with snap = true

LABEL = "";
POEM = [""];

// flat list of every letter tile, in the order of LETTERS
// (a character with several Braille cells, like '%', is a tile several columns wide)
TILES = [for (e = LETTERS) for (k = [1 : e[1]]) expand(e[0])];
plate_bed = bed;                           // bed for the letter plates
tile_sx = pitch - tile_gap + 2;            // tile spacing on a plate (2 mm apart)
tile_sy = tile_d + 2;
plate_nx = floor((plate_bed[0] + 2) / tile_sx);
plate_ny = floor((plate_bed[1] + 2) / tile_sy);
per_plate = plate_nx * plate_ny;
// first plate slot of every tile; a wide tile that would not fit the rest of a row starts the next one
function _fit(s, w) = (s % plate_nx) + w > plate_nx ? ceil(s / plate_nx) * plate_nx : s;
SLOTS = [for (i = 0, s = _fit(0, len(TILES[0])); i < len(TILES);
              i = i + 1, s = i < len(TILES) ? _fit(s + len(TILES[i - 1]), len(TILES[i])) : 0) s];
n_plates = floor(SLOTS[len(SLOTS) - 1] / per_plate) + 1;

// a middle segment of a 3 x 3 board is exactly a module: open left/right,
// male dovetails right + back, female left + front, own walls front and back
module board_module() board_segment(1, 1, 3 * MODULE[0], 3 * MODULE[1]);

mod_y0 = -border_w;
mod_y1 = _rows_area(MODULE[1]) + border_w;
top = floor_h + wall_h;

// n = number of modules the cap spans (n > 1 only with snap = true)
module end_cap(left, n = 1) {
    h = mod_y1 - mod_y0;
    difference() {
        translate([left ? -cap_w : 0, mod_y0, 0]) cube([left ? cap_w : right_cap_w, n * h, top]);
        if (!left && snap) for (i = [0 : n - 1], y = _tongue_ys(MODULE[1]))
            translate([0, i * h + y, 0]) _tongue_pocket(tongue[1] + 2 * tongue_clear);
        if (!left && !snap) for (y = _dt_pos(mod_y0, mod_y1))
            translate([0, y, -eps]) linear_extrude(floor_h + 2 * eps) _dovetail(dovetail_clear);
    }
    if (left) {
        if (snap) for (i = [0 : n - 1], y = _tongue_ys(MODULE[1])) translate([0, i * h + y, 0]) _tongue();
        else for (y = _dt_pos(mod_y0, mod_y1)) linear_extrude(floor_h) translate([0, y]) _dovetail();
        // orientation dot on the top end of every left cap: "this is the upper left"
        translate([-cap_w / 2, mod_y1 - border_w + (n - 1) * h, top]) scale([1, 1, 0.5]) sphere(d = 2.6);
    }
}

// border along the top or bottom edge of a board n modules wide, only with snap = true: there the
// tongues stick out of the top edge and the pockets in the bottom edge are open. It reaches
// around both corners past the end caps, so that the board becomes a full rectangle. Being one
// piece, it also splints the seams between the modules.
module edge_cap(back, n) {
    w = MODULE[0] * pitch;
    d = back ? right_cap_w : cap_w;        // the back one holds the pockets
    difference() {
        translate([-cap_w, back ? 0 : -d, 0]) cube([n * w + cap_w + right_cap_w, d, top]);
        if (back) for (i = [0 : n - 1], x = _tongue_xs(MODULE[0]))
            translate([i * w + x, 0, 0]) rotate(90) _tongue_pocket(tongue[1] + 2 * tongue_clear);
    }
    if (!back) for (i = [0 : n - 1], x = _tongue_xs(MODULE[0])) translate([i * w + x, 0, 0]) rotate(90) _tongue();
}

module letters_plate(p) {
    for (i = [0 : len(TILES) - 1]) if (floor(SLOTS[i] / per_plate) == p) {
        k = SLOTS[i] - p * per_plate;
        translate([(k % plate_nx) * tile_sx, floor(k / plate_nx) * tile_sy, 0]) tile(TILES[i]);
    }
}

assert(seg_cols(3 * MODULE[0]) == MODULE[0] && seg_rows(3 * MODULE[1]) == MODULE[1],
       "MODULE does not fit the bed");

echo(str("UNIVERSAL: ", MODULES, " module(s) of ", MODULE[0], " x ", MODULE[1], ", ",
         CAP_ROWS, " pair(s) of end caps, ", len(TILES), " letter tiles on ", n_plates, " plate(s)"));

if (mode == "module") board_module();
else if (mode == "caps")
    for (i = [0 : CAP_ROWS - 1]) {
        translate([i * (cap_w + dovetail[2] + 4) + cap_w, 0, 0]) end_cap(true);
        translate([(CAP_ROWS + i) * (cap_w + dovetail[2] + 4), 0, 0]) end_cap(false);
    }
else if (mode == "plate") letters_plate(plate);
else if (mode == "assembled") {
    w = MODULE[0] * pitch; h = mod_y1 - mod_y0;
    for (c = [0 : 1], r = [0 : 1]) translate([c * w, r * h, 0]) color("lightsteelblue") board_module();
    if (snap) color("lightsteelblue") {
        end_cap(true, 2);
        translate([2 * w, 0, 0]) end_cap(false, 2);
        translate([0, mod_y1 + h, 0]) edge_cap(true, 2);
        translate([0, mod_y0, 0]) edge_cap(false, 2);
    } else for (r = [0 : 1]) {
        translate([0, r * h, 0]) color("lightsteelblue") end_cap(true);
        translate([2 * w, r * h, 0]) color("lightsteelblue") end_cap(false);
    }
    // SVOBODA across the seam between the two upper modules
    for (i = [0 : 6]) translate([(MODULE[0] - 3 + i) * pitch, h + _rows_area(MODULE[1]) - ch_w + clear, floor_h])
        tile("SVOBODA"[i]);
}
