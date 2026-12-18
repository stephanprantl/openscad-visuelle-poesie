// Universal set: one print run that can build every poem (and new ones).
//
//   - Board: identical modules of MODULE columns x rows that snap together (snap = true in
//     ../lib/poesie.scad) in any arrangement (e.g. 2 x 4 for Potouchlost, 3 x 1 for Rozvíjené
//     umění, 1 x 5 for Ideálně zorganizované umění). Channels run open through the left/right
//     seams, so a line can span several modules.
//   - Borders: close the board on all four sides and make it a full rectangle. A whole side is too
//     long for the printer, so it is made of pieces that are offset by half a module: a half at
//     each end (top and bottom: with the corner) and a full one across every module seam.
//   - Letters: single-character tiles that are pressed in. set.scad (written by
//     ../make_universal.py) holds how many of each character are needed so that every poem in
//     ../poems can be laid.
//
// Modes: module | borders (plate = 0 ..) | plate (letters, plate = 0 ..)
//        | assembled (preview: 2 x 2 modules with borders and a few tiles)
// mini.scad is a small test print of these same parts.

include <../lib/poesie.scad>
include <set.scad>

mode = "assembled";  // [assembled, module, borders, plate]
MODULE = [28, 8];    // columns x rows of one board module (largest that fits `bed`)
cap_w = 8;           // width of the left and bottom border
right_cap_w = 15;    // width of the right and top border, which hold the pockets
split_borders = true;  // borders in pieces (false: one piece per side, if it fits the bed)
piece_gap = 0.1;     // each border piece ends this much before the middle of the module

// Sizes of the snap fit, as tried out with mini.scad
snap = true;
floor_h = 2.45;
wall_h = 2.7;
tile_h = 5.15;       // = floor_h + wall_h; BODY_TOPS in ../make_3mf.py must match
wall_w = 2;          // catch grooves on both sides
clear = 0.15;
// Braille dots at the top of the Marburg Medium / DIN 32976 range (diameter 1.3-1.6 mm).
// Dot spacing (dot_pitch = 2.5) already matches; the cell spacing is `pitch`, the tile width.
dot_d = 1.6;
dot_h = 0.7;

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

mod_w = MODULE[0] * pitch;
mod_h = mod_y1 - mod_y0;

module _border_tongues(ps) for (i = [0 : len(ps) - 1]) translate([ps[i], 0, 0]) rotate(90) _tongue(b = _bump(i, len(ps)));

// left or right border of a board n modules high
module end_cap(left, n = 1) {
    ys = _tongue_ys(MODULE[1]);
    difference() {
        translate([left ? -cap_w : 0, mod_y0, 0]) cube([left ? cap_w : right_cap_w, n * mod_h, top]);
        if (!left) for (i = [0 : n - 1], y = ys)
            translate([0, i * mod_h + y, 0]) _tongue_pocket(tongue[1] + 2 * tongue_clear);
    }
    if (left) {
        for (i = [0 : n - 1], j = [0 : len(ys) - 1])
            translate([0, i * mod_h + ys[j], 0]) _tongue(b = _bump(j, len(ys)));
        // orientation dot on the top end of the left border: "this is the upper left"
        translate([-cap_w / 2, mod_y1 - border_w + (n - 1) * mod_h, top]) scale([1, 1, 0.5]) sphere(d = 2.6);
    }
}

// border along the top or bottom edge of a board n modules wide. It reaches around both corners
// past the left and right border, so that the board becomes a full rectangle.
module edge_cap(back, n) {
    d = back ? right_cap_w : cap_w;        // the back one holds the pockets
    xs = _tongue_xs(MODULE[0]);
    difference() {
        translate([-cap_w, back ? 0 : -d, 0]) cube([n * mod_w + cap_w + right_cap_w, d, top]);
        if (back) for (i = [0 : n - 1], x = xs)
            translate([i * mod_w + x, 0, 0]) rotate(90) _tongue_pocket(tongue[1] + 2 * tongue_clear);
    }
    if (!back) for (i = [0 : n - 1], j = [0 : len(xs) - 1])
        translate([i * mod_w + xs[j], 0, 0]) rotate(90) _tongue(b = _bump(j, len(xs)));
}

// the part of a border from module position a to b, in halves: 0 .. 0.5 and n - 0.5 .. n are the
// end pieces, k + 0.5 .. k + 1.5 the pieces across a module seam
function _piece_from(a) = a == 0 ? -50 : piece_gap;
function _piece_to(b, n) = b == n ? 50 : -piece_gap;
module end_piece(left, a, b, n) intersection() {
    end_cap(left, n);
    y0 = mod_y0 + a * mod_h + _piece_from(a);
    translate([-50, y0, -1]) cube([100, mod_y0 + b * mod_h + _piece_to(b, n) - y0, 50]);
}
module edge_piece(back, a, b, n) intersection() {
    edge_cap(back, n);
    x0 = a * mod_w + _piece_from(a);
    translate([x0, -50, -1]) cube([b * mod_w + _piece_to(b, n) - x0, 100, 50]);
}
function _pieces(n) = split_borders ? concat([[0, 0.5]], [for (k = [1 : 1 : n - 1]) [k - 0.5, k + 0.5]], [[n - 0.5, n]]) : [[0, n]];

// all borders of a board of nx x ny modules, in place
module borders(nx, ny) {
    for (p = _pieces(ny)) {
        end_piece(true, p[0], p[1], ny);
        translate([nx * mod_w, 0, 0]) end_piece(false, p[0], p[1], ny);
    }
    for (p = _pieces(nx)) {
        translate([0, mod_y1 + (ny - 1) * mod_h, 0]) edge_piece(true, p[0], p[1], nx);
        translate([0, mod_y0, 0]) edge_piece(false, p[0], p[1], nx);
    }
}

// Print plates for the border pieces, enough for any board up to MAX_COLS x MAX_ROWS modules.
// One shelf per entry: ["half", tongues, end] = end half of a side border + corner half,
// ["edge", tongues] / ["end", tongues] = piece across a seam.
SHELVES = concat([for (t = [true, false], e = [0, 1]) ["half", t, e]],
                 [for (t = [true, false], i = [1 : 1 : MAX_COLS - 1]) ["edge", t]],
                 [for (t = [true, false], i = [1 : 1 : MAX_ROWS - 1]) ["end", t]]);
function _shelf_d(s) = (s[1] ? cap_w + tongue[1] : right_cap_w) + 3;
// [plate, y] of every shelf
function _shelve(i = 0, p = 0, y = 0) =
    i >= len(SHELVES) ? [] :
    let(d = _shelf_d(SHELVES[i]), new = y + d - 3 > plate_bed[1])
    concat([new ? [p + 1, 0] : [p, y]], _shelve(i + 1, new ? p + 1 : p, new ? d : y + d));
SHELF_POS = _shelve();
n_border_plates = SHELF_POS[len(SHELVES) - 1][0] + 1;

module borders_plate(p) for (i = [0 : len(SHELVES) - 1]) if (SHELF_POS[i][0] == p) {
    s = SHELVES[i]; t = s[1]; e = s[2] == undef ? 0 : s[2];
    translate([0, SHELF_POS[i][1] + (t ? cap_w : 0), 0]) {     // tongues point to the back
        if (s[0] == "edge") translate([-mod_w / 2, 0, 0]) edge_piece(!t, 0.5, 1.5, 2);
        if (s[0] == "end") translate([mod_y0 + 1.5 * mod_h, 0, 0]) rotate(90) end_piece(t, 0.5, 1.5, 2);
        if (s[0] == "half") {
            translate([mod_y0 + (e + 1) * mod_h / 2, 0, 0]) rotate(90) end_piece(t, e / 2, (e + 1) / 2, 1);
            translate([mod_h / 2 + 3 + (e == 0 ? cap_w : -mod_w / 2), 0, 0]) edge_piece(!t, e / 2, (e + 1) / 2, 1);
        }
    }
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
         n_border_plates, " border plate(s), ", len(TILES), " letter tiles on ", n_plates, " plate(s)"));

if (mode == "module") board_module();
else if (mode == "borders") borders_plate(plate);
else if (mode == "plate") letters_plate(plate);
else if (mode == "assembled") {
    w = mod_w; h = mod_h;
    for (c = [0 : 1], r = [0 : 1]) translate([c * w, r * h, 0]) color("lightsteelblue") board_module();
    color("lightsteelblue") borders(2, 2);
    // SVOBODA across the seam between the two upper modules
    for (i = [0 : 6]) translate([(MODULE[0] - 3 + i) * pitch, h + _rows_area(MODULE[1]) - ch_w + clear, floor_h])
        tile("SVOBODA"[i]);
}
