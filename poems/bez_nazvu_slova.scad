// Václav Havel, Antikódy – bez názvu
// Source: https://eldar.cz/myf/txt/havel_-_antikody.html
// Untitled; follows BARIÉRA on the source page. CHUNK = 5 makes every tile 'slova' (plus one 'slovo').

include <../lib/poesie.scad>

POEM = [
    "slovaslovaslovaslovaslovaslovaslovaslovaslovaslova",
    "slovaslovaslovaslovaslovaslovaslovaslovaslovaslova",
    "slovaslovaslovaslovaslovaslovaslovaslovaslovaslova",
    "slovaslovaslovaslovaslovaslovaslovaslovaslovaslova",
    "slovaslovaslovaslovaslovaslovaslovaslovaslovaslova",
    "slovaslovaslovaslovaslovaslovaslovaslovaslovaslova",
    "slovaslovaslovaslovaslovaslova               slova",
    "slovaslovaslovaslovaslovaslova     slovo     slova",
    "slovaslovaslovaslovaslovaslova               slova",
    "slovaslovaslovaslovaslovaslovaslovaslovaslovaslova",
    "slovaslovaslovaslovaslovaslovaslovaslovaslovaslova",
];
CHUNK = 5;
LABEL = "";

poesie();
