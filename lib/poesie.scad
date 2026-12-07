// Tactile visual poetry kit: a channel board plus word tiles with raised print and Braille.
//
// Principle (borrowed from the prowadnica BrailleScrabble3d set): printed tiles drop into
// a board. Because visual poems are up to ~50 characters wide, each tile carries a whole
// word (or a single letter) on a fine 1-character grid instead of one 25 mm Scrabble square:
//   - the board has one channel per poem line;
//   - the channel floor has a small ridge at every character boundary;
//   - tiles have matching V-grooves underneath, so they snap onto exact columns and
//     vertical/diagonal letter arrangements line up across rows;
//   - a gap in the poem is simply an empty stretch of channel (you can feel the space).
//
// A poem file sets POEM (list of strings, one per line; spaces = empty cells), optionally
// CHUNK / LABEL, includes this file, and calls poesie(). See ../poems/*.scad.

use <braille_cz.scad>

/* [What to render] */
mode = "assembled";   // [assembled, board, segment, plate, tile]
segment = [0, 0];     // [col, row] of the board segment to render in mode "segment"
plate = 0;            // print plate index in mode "plate"
word = "slova";       // tile text in mode "tile"
part = "all";         // [all, body, raised] tiles only: split for two-colour printing (body + raised print/Braille)

/* [Printer] */
bed = [240, 200];     // usable bed size: Prusa MK3S+ (250 x 210) minus a margin

/* [Grid] */
pitch = 8;            // width of one character column
tile_d = 19.5;        // tile depth (front to back)
tile_h = 4.1;         // tile body height (= 0.2 + 26 x 0.15 layers, so the colour change falls on a layer)
tile_gap = 0.4;       // total play between neighbouring tiles in a row
clear = 0.3;          // play per side between tile and channel wall

/* [Board] */
floor_h = 1.6;        // base plate below the channel floor
wall_h = 2.5;         // channel wall height above the floor; board top = floor_h + wall_h = tile_h
wall_w = 1.6;         // wall between two channels
border_w = 3;         // outer wall
ridge_h = 0.8;        // positioning ridge on the channel floor (45 degree triangle)
label_d = 16;         // extra front strip for the title, when LABEL is set
dovetail = [6, 9, 5]; // neck width, head width, length of the base plate dovetails
dovetail_clear = 0.15;

/* [Raised print] */
font = "Liberation Sans:style=Bold";
letter_size = 8;
letter_squeeze = 0.8; // horizontal scale so wide letters (W, M) fit one column
letter_h = 0.8;       // raised height
baseline_y = 10;      // baseline position on the tile, from the front edge
letter_margin = 0.1;  // keep every letter this far inside the flat top face (not on the chamfer)

/* [Braille] */
dot_d = 1.5;
dot_h = 0.6;
dot_pitch = 2.5;      // standard dot spacing; cell-to-cell spacing is `pitch`
braille_y = 1.95;     // centre of the lowest dot row, from the front edge

/* [Hidden] */
$fn = 24;
eps = 0.01;

POEM = ["SVOBODA"];
CHUNK = 0;            // split runs of letters into tiles of at most CHUNK chars (0 = whole words, up to max_tile)
LABEL = "";           // title, shown in print + Braille on the front strip of the board
FLIP = false;         // print every tile upside down (rotated 180 degrees), e.g. for DADAISMUS
max_tile = 12;        // longest tile when CHUNK = 0; longer words are cut into pieces

ch_w = tile_d + 2 * clear;      // channel width
row_pitch = ch_w + wall_w;
ridge_w = 2 * ridge_h;

// ---------------------------------------------------------------- strings

function substr(s, a, n) = n <= 0 ? "" : str(s[a], substr(s, a + 1, n - 1));
function _run_end(s, i) = (i < len(s) && s[i] != " ") ? _run_end(s, i + 1) : i;
function _chunks(s, a, e, n) =
    let(step = n > 0 ? n : max_tile)
    [for (k = [a : step : e - 1]) [k, substr(s, k, min(step, e - k))]];
function _runs(s, n, i = 0) =
    i >= len(s) ? [] :
    s[i] == " " ? _runs(s, n, i + 1) :
    let(e = _run_end(s, i)) concat(_chunks(s, i, e, n), _runs(s, n, e));

// A character whose Braille needs k cells takes k columns: it is followed by k - 1 FILL
// placeholders, which carry no print but their own Braille cell.
FILL = chr(160);
function cell_count(c) = max(1, len(braille_cells(c)));
function _join(l, i = 0) = i >= len(l) ? "" : str(l[i], _join(l, i + 1));
function expand(s) = _join([for (c = s) cell_count(c) == 1 ? c : _join([c, for (k = [2 : cell_count(c)]) FILL])]);

// [[row, col, word], ...] for the whole poem (columns after expand())
function poem_tiles(poem, n) =
    let(t = [for (r = [0 : len(poem) - 1]) for (t = _runs(expand(poem[r]), n)) [r, t[0], t[1]]])
    assert(len([for (x = t) if (x[2][0] == FILL) 1]) == 0, "a tile boundary splits a multi-cell character: change CHUNK")
    t;
// the board is at least as wide as its title
function poem_cols(poem) = max(concat([for (l = poem) len(expand(l))], [len(LABEL)]));

function _count(ws, w) = len([for (x = ws) if (x == w) 1]);
function _unique(ws, i = 0, acc = []) =
    i >= len(ws) ? acc : _unique(ws, i + 1, _count(acc, ws[i]) == 0 ? concat(acc, [ws[i]]) : acc);

// ---------------------------------------------------------------- tile

module braille_cell(c) {
    dots = braille_dots(c);
    if (dots == undef && c != " ") echo(str("WARNING: no Braille for '", c, "'"));
    if (dots != undef) braille_dots_cell(dots);
}

module braille_dots_cell(dots) {
        for (d = dots) {
            col = d > 3 ? 1 : 0;
            row = (d - 1) % 3;              // 0 = top
            translate([(col - 0.5) * dot_pitch, braille_y + (2 - row) * dot_pitch, 0])
                scale([1, 1, dot_h / (dot_d / 2)]) sphere(d = dot_d);
        }
}

module tile_body(n) {
    l = n * pitch - tile_gap;
    g = ridge_h + clear / 2;   // groove depth
    difference() {
        // body with 0.6 mm top chamfer
        hull() {
            translate([0, 0, 0]) cube([l, tile_d, tile_h - 0.6]);
            translate([0.6, 0.6, 0]) cube([l - 1.2, tile_d - 1.2, tile_h]);
        }
        // V-grooves over the inner ridges, half-grooves (chamfers) at both ends
        for (k = [0 : n])
            translate([k * pitch - tile_gap / 2, -eps, 0])
                rotate([-90, 0, 0]) linear_extrude(tile_d + 2 * eps)
                    polygon([[-g - clear / 2, eps], [g + clear / 2, eps], [0, -g - clear / 2]]);
    }
}

// Glyphs that would not fit their column at the default settings: [char, height above
// the baseline, half width], measured in Liberation Sans Bold at size 1 without
// letter_squeeze. Accented capitals rise past the back of the tile, W/w/m/% are too wide.
// Every other glyph used in poems/ fits; re-measure if you change the font.
GLYPH_EXT = [
    ["%", 0.966, 0.583], ["K", 0.955, 0.489], ["M", 0.955, 0.486], ["W", 0.955, 0.654],
    ["m", 0.748, 0.531], ["w", 0.734, 0.544], ["ď", 1.006, 0.500], ["ů", 1.115, 0.338],
    ["Á", 1.231, 0.467], ["É", 1.231, 0.409], ["Í", 1.231, 0.223],
    ["Ó", 1.231, 0.483], ["Ú", 1.231, 0.418], ["Ý", 1.231, 0.441], ["Č", 1.244, 0.463],
    ["Ď", 1.244, 0.443], ["Ě", 1.244, 0.409], ["Ň", 1.244, 0.409], ["Ř", 1.244, 0.473],
    ["Š", 1.244, 0.423], ["Ť", 1.244, 0.409], ["Ž", 1.244, 0.384], ["Ů", 1.341, 0.418],
];

// [x, y] scale for one glyph so it stays on the flat top face: too tall -> shrink the
// whole glyph (keeps accents in proportion), too wide -> narrow it further.
// k = number of columns the glyph spans.
function glyph_scale(c, k = 1) =
    let(i = search([c], GLYPH_EXT, 1, 0)[0])
    i == [] ? [letter_squeeze, 1] :
    let(e = GLYPH_EXT[i],
        s = min(1, (tile_d - 0.6 - letter_margin - baseline_y) / (e[1] * letter_size)),
        hw = (k * pitch - tile_gap) / 2 - 0.6 - letter_margin)
    [min(letter_squeeze * s, hw / (e[2] * letter_size)), s];

// Tile for an expand()ed word, with its front-left-bottom corner at the left edge of its
// first column. A multi-cell character is printed centred over all of its columns.
module tile(w) {
    n = len(w);
    translate([tile_gap / 2, 0, 0]) {
        if (part != "raised") color("ivory") tile_body(n);
        if (part != "body") color("black")
            translate([(n * pitch - tile_gap) / 2, tile_d / 2, 0]) rotate(FLIP ? 180 : 0)
            translate([-(n * pitch - tile_gap) / 2, -tile_d / 2, 0])
            for (i = [0 : n - 1]) if (w[i] != FILL) {
                cells = braille_cells(w[i]);
                k = max(1, len(cells));
                if (cells == []) echo(str("WARNING: no Braille for '", w[i], "'"));
                translate([(i + k / 2) * pitch - tile_gap / 2, baseline_y, tile_h - eps]) linear_extrude(letter_h + eps)
                    scale(glyph_scale(w[i], k)) text(w[i], size = letter_size, font = font, halign = "center");
                for (j = [0 : 1 : len(cells) - 1])
                    translate([(i + j + 0.5) * pitch - tile_gap / 2, 0, tile_h]) braille_dots_cell(cells[j]);
            }
    }
}

// ---------------------------------------------------------------- board

function _rows_area(n) = n * ch_w + (n - 1) * wall_w;
function _label_d() = LABEL == "" ? 0 : label_d;

// Columns / rows per board segment, chosen so every segment fits the bed.
function seg_cols(cols) = let(fit = floor((bed[0] - 2 * border_w - dovetail[2]) / pitch))
    let(n = ceil(cols / fit)) ceil(cols / n);
function seg_rows(rows) = let(fit = floor((bed[1] - 2 * border_w - _label_d() - dovetail[2] + wall_w) / row_pitch))
    let(n = ceil(rows / fit)) ceil(rows / n);

module _dovetail(c = 0) {
    // points along +x, neck centred on y = 0
    polygon([[-eps, -dovetail[0] / 2 - c], [dovetail[2] + c, -dovetail[1] / 2 - c],
             [dovetail[2] + c, dovetail[1] / 2 + c], [-eps, dovetail[0] / 2 + c]]);
}

// Board segment [sc, sr]. Local origin: x = 0 at the segment's first column,
// y = 0 at the front edge of its lowest channel. Poem row 0 is the top channel.
module board_segment(sc, sr, cols, rows) {
    sx = seg_cols(cols); sy = seg_rows(rows);
    nsx = ceil(cols / sx); nsy = ceil(rows / sy);
    c0 = sc * sx; c1 = min(cols, c0 + sx);
    r0 = sr * sy; r1 = min(rows, r0 + sy);
    nr = r1 - r0;
    first_c = sc == 0; last_c = sc == nsx - 1;
    front = sr == nsy - 1;    // bottom segment carries the label
    x0 = first_c ? -border_w : 0;
    x1 = (c1 - c0) * pitch + (last_c ? border_w : 0);
    y0 = -border_w - (front ? _label_d() : 0);
    y1 = _rows_area(nr) + border_w;
    top = floor_h + wall_h;
    w = c1 - c0;

    difference() {
        union() {
            // base + walls
            difference() {
                translate([x0, y0, 0]) cube([x1 - x0, y1 - y0, top]);
                for (r = [0 : nr - 1])
                    translate([first_c ? 0 : -eps, r * row_pitch, floor_h])
                        cube([w * pitch + (first_c ? 0 : eps) + (last_c ? 0 : eps), ch_w, wall_h + eps]);
            }
            // positioning ridges at every column boundary
            for (r = [0 : nr - 1], k = [0 : w])
                translate([k * pitch, r * row_pitch, floor_h - eps])
                    rotate([-90, 0, 0]) linear_extrude(ch_w)
                        polygon([[-ridge_h, 0], [ridge_h, 0], [0, -ridge_h - eps]]);
            // male dovetails on the right and back seams
            if (!last_c) for (y = _dt_pos(y0, y1))
                translate([w * pitch, y, 0]) linear_extrude(floor_h) _dovetail();
            if (sr > 0) for (x = _dt_pos(x0, x1))
                translate([x, y1, 0]) rotate(90) linear_extrude(floor_h) _dovetail();
            // tactile orientation mark: raised dot in the top-left corner of the whole board
            if (first_c && sr == 0)
                translate([-border_w / 2, y1 - border_w / 2, top]) scale([1, 1, 0.5]) sphere(d = 2.6);
        }
        // trim ridges that stick out of the segment
        translate([x1, -50, -1]) cube([50, 1000, 50]);
        translate([x0 - 50, -50, -1]) cube([50, 1000, 50]);
        // female dovetails on the left and front seams
        if (!first_c) for (y = _dt_pos(y0, y1))
            translate([0, y, -eps]) linear_extrude(floor_h + 2 * eps) _dovetail(dovetail_clear);
        if (!front) for (x = _dt_pos(x0, x1))
            translate([x, y0, -eps]) rotate(90) linear_extrude(floor_h + 2 * eps) _dovetail(dovetail_clear);
    }
    // male dovetails need to be re-added after the trim on the right side
    if (!last_c) for (y = _dt_pos(y0, y1))
        translate([w * pitch, y, 0]) linear_extrude(floor_h) _dovetail();

    // the title may run across several front segments: draw it whole and clip it to this one
    if (front && LABEL != "") intersection() {
        translate([-c0 * pitch, y0 + 2, top]) label(LABEL);
        translate([x0, y0, 0]) cube([x1 - x0, y1 - y0, 50]);
    }
}

function _dt_pos(a, b) = [a + (b - a) / 4, a + 3 * (b - a) / 4];

module label(t) {
    color("black") for (i = [0 : len(t) - 1]) {
        x = (i + 0.5) * pitch;
        translate([x, 0, 0]) braille_cell(t[i]);
        translate([x, 7.6, -eps]) linear_extrude(letter_h + eps)
            scale([letter_squeeze, 1]) text(t[i], size = 5.5, font = font, halign = "center");
    }
}

// ---------------------------------------------------------------- layout

// Greedy shelf packing of words onto plates: [[plate, x, y, word], ...]
function _pack(ws, i = 0, x = 0, row = 0, acc = []) =
    i >= len(ws) ? acc :
    let(l = len(ws[i]) * pitch, nx = (x > 0 && x + l > bed[0]) ? 0 : x,
        nrow = (x > 0 && x + l > bed[0]) ? row + 1 : row,
        rpp = floor((bed[1] + 3) / (tile_d + 3)))
    _pack(ws, i + 1, nx + l + 3, nrow, concat(acc, [[floor(nrow / rpp), nx, (nrow % rpp) * (tile_d + 3), ws[i]]]));

module poesie() {
    tiles = poem_tiles(POEM, CHUNK);
    cols = poem_cols(POEM);
    rows = len(POEM);
    sx = seg_cols(cols); sy = seg_rows(rows);
    nsx = ceil(cols / sx); nsy = ceil(rows / sy);

    words = [for (t = tiles) t[2]];
    packed = _pack(words);
    plates = max([for (p = packed) p[0]]) + 1;

    echo(str("POEM: ", cols, " columns x ", rows, " rows, ", len(tiles), " tiles on ", plates, " plate(s)"));
    echo(str("BOARD: ", nsx, " x ", nsy, " segment(s) of max ", sx, " columns x ", sy, " rows"));
    for (u = _unique(words)) echo(str("TILE \"", u, "\" x ", _count(words, u)));

    if (mode == "tile") tile(expand(word));
    else if (mode == "plate") {
        for (p = packed) if (p[0] == plate) translate([p[1], p[2], 0]) tile(p[3]);
    }
    else if (mode == "segment") board_segment(segment[0], segment[1], cols, rows);
    else {
        ex = mode == "board" ? 5 : 0;   // explode segments a little in mode "board"
        for (sc = [0 : nsx - 1], sr = [0 : nsy - 1])
            translate([sc * (sx * pitch + ex), _seg_oy(sr, sy, nsy, rows) - sr * ex, 0])
                color("lightsteelblue") board_segment(sc, sr, cols, rows);
        if (mode == "assembled")
            for (t = tiles) {
                sr = floor(t[0] / sy);
                nr = min(rows, (sr + 1) * sy) - sr * sy;
                lr = nr - 1 - (t[0] - sr * sy);      // channel index from the front of the segment
                translate([t[1] * pitch, _seg_oy(sr, sy, nsy, rows) + lr * row_pitch + clear, floor_h]) tile(t[2]);
            }
    }
}

// y offset of segment row sr (0 = top) in the assembled board
function _seg_oy(sr, sy, nsy, rows) =
    sr == nsy - 1 ? 0 :
    let(below = _seg_oy(sr + 1, sy, nsy, rows),
        nr_below = min(rows, (sr + 2) * sy) - (sr + 1) * sy)
    below + _rows_area(nr_below) + 2 * border_w;
