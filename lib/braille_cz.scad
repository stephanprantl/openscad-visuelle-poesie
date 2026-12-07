// Czech Braille (6-dot) lookup for single characters.
// Dot numbering:  1 4
//                 2 5
//                 3 6
// Capital and number signs are intentionally NOT emitted: every print character
// maps to exactly one Braille cell so print and Braille stay column-aligned.
// Please have a Czech Braille reader proof the diacritics before a public showing.

BRAILLE_CZ = [
    ["a", [1]],         ["b", [1,2]],       ["c", [1,4]],       ["d", [1,4,5]],
    ["e", [1,5]],       ["f", [1,2,4]],     ["g", [1,2,4,5]],   ["h", [1,2,5]],
    ["i", [2,4]],       ["j", [2,4,5]],     ["k", [1,3]],       ["l", [1,2,3]],
    ["m", [1,3,4]],     ["n", [1,3,4,5]],   ["o", [1,3,5]],     ["p", [1,2,3,4]],
    ["q", [1,2,3,4,5]], ["r", [1,2,3,5]],   ["s", [2,3,4]],     ["t", [2,3,4,5]],
    ["u", [1,3,6]],     ["v", [1,2,3,6]],   ["w", [2,4,5,6]],   ["x", [1,3,4,6]],
    ["y", [1,3,4,5,6]], ["z", [1,3,5,6]],
    // Czech diacritics
    ["á", [1,6]],       ["č", [1,4,6]],     ["ď", [1,4,5,6]],   ["é", [3,4,5]],
    ["ě", [1,2,6]],     ["í", [3,4]],       ["ň", [1,2,4,6]],   ["ó", [2,4,6]],
    ["ř", [1,2,4,5,6]], ["š", [1,5,6]],     ["ť", [1,2,5,6]],   ["ú", [3,4,6]],
    ["ů", [2,3,4,5,6]], ["ý", [1,2,3,4,6]], ["ž", [2,3,4,6]],
    // punctuation
    [".", [2,5,6]],     [",", [2]],         ["!", [2,3,5]],     ["?", [2,6]],
    ["-", [3,6]],       [":", [2,5]],       [";", [2,3]],       ["(", [2,3,6]],
    [")", [3,5,6]],     ["=", [2,3,5,6]],   ["'", [3]],
    // digits: the a-j patterns. The number sign (dots 3-4-5-6) is left out so that every
    // printed character keeps exactly one Braille cell under it.
    ["1", [1]],         ["2", [1,2]],       ["3", [1,4]],       ["4", [1,4,5]],
    ["5", [1,5]],       ["6", [1,2,4]],     ["7", [1,2,4,5]],   ["8", [1,2,5]],
    ["9", [2,4]],       ["0", [2,4,5]],
];

_UPPER = "ABCDEFGHIJKLMNOPQRSTUVWXYZÁČĎÉĚÍŇÓŘŠŤÚŮÝŽ";
_LOWER = "abcdefghijklmnopqrstuvwxyzáčďéěíňóřšťúůýž";

function cz_lower(c) = let(i = search(c, _UPPER)) i == [] ? c : _LOWER[i[0]];

// Characters that need more than one Braille cell. Each cell takes its own print column,
// so the print character gets wider instead of losing its Braille.
BRAILLE_CZ_MULTI = [
    ["%", [[3,4,5,6], [1,2,3,4]]],
];

// Dots for one character, or undef if the character has no Braille mapping.
function braille_dots(c) =
    let(i = search([cz_lower(c)], BRAILLE_CZ, 1, 0)[0])
    i == [] ? undef : BRAILLE_CZ[i][1];

// All Braille cells of one character: a list of dot lists, [] if it has no Braille.
function braille_cells(c) =
    let(m = search([c], BRAILLE_CZ_MULTI, 1, 0)[0])
    m != [] ? BRAILLE_CZ_MULTI[m][1] :
    let(d = braille_dots(c)) d == undef ? [] : [d];
