# Poesie – taktile visuelle Poesie (Havel, *Antikódy*)

Ein Baukasten, mit dem man visuelle Gedichte als taktile 3D-Modelle aufbaut. Jede Kachel trägt
erhabene Druckbuchstaben **und** Braille (tschechisch). Die Kacheln werden in ein Brett gesteckt.
So lassen sich einzelne Gedichte nach Bedarf auf- und wieder abbauen, z. B. für Schulen oder
Kulturzentren.

Das Prinzip kommt vom Braille-Scrabble von prowadnica
([BrailleScrabble3d](https://github.com/prowadnica/BrailleScrabble3d)). Dort fallen die Kacheln
in Vertiefungen eines Spielbretts. Weil Havels Gedichte bis zu ~50 Zeichen breit sind, gibt es hier
statt 25-mm-Feldern ein feines Zeichenraster:

* **Brett:** eine Rinne pro Gedichtzeile. Am Rinnenboden sitzt an jeder Zeichengrenze eine kleine
  Rippe.
* **Kachel:** ein Wort oder ein einzelner Buchstabe. Unten hat sie V-Nuten und rastet damit
  spaltengenau ein. So stimmen senkrechte und diagonale Anordnungen über alle Zeilen hinweg.
* **Leerstelle:** einfach leere Rinne, die man ertasten kann.
* **Spaltenbreite:** 8 mm (Braille in Standardmaß: Punkt 1,5 mm, Abstand 2,5 mm).
* **Große Bretter:** werden automatisch in druckbare Segmente zerlegt (Bettgröße `bed`), die mit
  Schwalbenschwänzen verbunden werden.
* **Orientierungspunkt:** ein Tastpunkt markiert die Ecke oben links.
* **Titel:** steht in Druck und Braille auf der vorderen Leiste.

## Dateien

| Datei | Inhalt |
|---|---|
| `lib/poesie.scad` | Brett, Kacheln, Zerlegung in Segmente, Druckplatten-Layout |
| `lib/braille_cz.scad` | tschechische Braille-Tabelle (ohne Groß-/Zahlzeichen; `%` hat 2 Zellen) |
| `poems/*.scad` | alle 68 Gedichte bzw. Teilgedichte aus *Antikódy* (siehe unten) |

### Gedichte

* **Eine Datei pro Gedicht:** Der Dateiname ist der Titel ohne Diakritika, z. B.
  `bariera.scad`, `kult_osobnosti.scad`, `valka.scad`.
* **Ohne Titel:** Gedichte, die auf der Quellseite keinen eigenen Titel haben, heißen
  `bez_nazvu_*.scad`, z. B. `bez_nazvu_slova.scad` (die Wand aus „slova“ mit „slovo“) oder
  `bez_nazvu_vpred.scad`. Ausnahme ist `svoboda.scad` (das SVOBODA-Gitter), weil es unter diesem
  Namen bekannt ist.
* **Nummerierte Sammlungen:** Sie sind in Einzelteile aufgeteilt, z. B. `slovnicek_01` … `_15`
  (Nr. 12 fehlt in der Quelle), `ismy_01` … `_11`, `napisy_01` … `_05`, `alternativa_01` und `_02`.
* **Anmerkungen von Dan Franc:** Die „(pozn. DF: …)“-Zeilen der Quelle sind nicht im Gedicht,
  sondern als Kommentar in der Datei.
* **Gestürzter Druck:** `ismy_11` (DADAISMUS) wird mit `FLIP = true` kopfüber gedruckt.
* **Brettgröße:** Jedes Brett ist mindestens so breit wie sein Titel. Zu lange Wörter werden in
  Kacheln mit höchstens `max_tile` Zeichen (Standard 12) zerlegt.

## Neues Gedicht

`poems/svoboda.scad` kopieren und `POEM` ersetzen: eine Zeichenkette pro Zeile, Leerzeichen =
leere Zelle. `CHUNK` legt fest, wie Buchstabenfolgen in Kacheln zerlegt werden:

* `0`: ganze Wörter (höchstens `max_tile` Zeichen)
* `1`: Einzelbuchstaben (nötig, wenn Wörter sich kreuzen)
* `n`: Stücke mit höchstens n Zeichen

Die Gitter stehen in `<pre>`-Blöcken auf
<https://eldar.cz/myf/txt/havel_-_antikody.html>.

## Universal-Set

Einmal drucken, dann jedes Gedicht (und eigene) frei legen: `universal/universal.scad`.

**Fertig gerendert herunterladen:**
[neuestes Release](https://github.com/stephanprantl/openscad-visuelle-poesie/releases/latest)
(Zip mit allen STLs und PrusaSlicer-Projekten).

* **Brett aus Modulen:** 8 gleiche Module mit je 28 Spalten × 8 Zeilen. Sie rasten beliebig
  aneinander, z. B. 2 × 4 für *Potouchlost*, 3 × 1 für *Rozvíjené umění* oder 1 × 5 für *Ideálně
  zorganizované umění*. Die Rinnen laufen links und rechts offen durch, eine Zeile kann also über
  mehrere Module gehen.
* **Randleisten:** schließen das Brett auf allen vier Seiten zu einem Rechteck. Jede Seite besteht
  aus zwei halben Stücken an den Enden (oben und unten mit den Ecken) und einem ganzen Stück über
  jeder Modulnaht. Die Stöße liegen so immer in der Mitte eines Moduls, und die Leisten versteifen
  die Nähte. Das Set enthält genug für ein Brett mit bis zu 3 Modulen Breite und 5 Modulen Höhe.
  Das Stück oben links trägt einen Tastpunkt.
* **Buchstaben:** 2559 Einzelzeichen-Kacheln auf 12 Platten. Von jedem Zeichen gibt es so viele,
  wie das Gedicht braucht, das es am häufigsten verwendet. Dazu kommen mindestens 2 von jedem
  Buchstaben (klein und groß), jeder Ziffer und jedem Satzzeichen. Die `%`-Kacheln sind zwei
  Spalten breit.
* **Stückliste:** `make_universal.py` zählt die Zeichen in `poems/*.scad` und schreibt
  `universal/set.scad`. Dort steht auch, wie viele Module jedes Gedicht braucht.
  `python make_universal.py --skip potouchlost,bez_nazvu_slova` lässt einzelne Gedichte weg und
  macht das Set kleiner.
* **Drucken:** `./export_stl.ps1 -Poems universal` schreibt `out/universal/` mit 22 Betten
  (2 × Randleisten, 8 × Modul, 12 Buchstabenplatten), verteilt auf `universal_1.3mf` … `universal_3.3mf`.
* **Testdruck vorab:** `universal/mini.scad` ist ein Mini-Set mit Modulen von 6 Spalten × 2 Zeilen:
  4 Module, 4 Randleisten (je eine pro Seite) und 16 Testbuchstaben, alles auf einem Bett
  (ca. 205 × 147 mm, knapp 6 Stunden). `./export_stl.ps1 -Poems universal_mini` schreibt
  `out/universal_mini/universal_mini.3mf`; das Release-Zip enthält es im Ordner `mini/`. Maße der
  Rastverbindung und Braille sind dieselben wie im großen Set.
* **Braillepunkte:** 1,6 mm Durchmesser und 0,7 mm Höhe, also die Höchstwerte von Marburg Medium /
  DIN 32976 (größer als bei den einzelnen Gedichten).
* **Passprobe:** `./export_stl.ps1 -Poems universal_mini_fit` schreibt eine kleine Probe daraus
  (ein Stück Brett, zwei Zungen, drei Kacheln mit Schrift und Braille; ca. 50 Minuten, ohne
  Farbwechsel). Damit zuerst prüfen, ob alles richtig einrastet.
* **Rastverbindung (`snap = true`, im großen und im Mini-Set):** Im ersten Druck hielt das Brett
  beim Hochheben nicht zusammen, und die Kacheln kippten beim seitlichen Berühren heraus. Deshalb:
  * **Brett:** Statt der Schwalbenschwänze werden geschlitzte, federnde Zungen waagrecht in das
    Nachbarteil geschoben, bis sie einrasten. Erst die Module einer Zeile zusammenstecken, dann die
    Zeilen, dann die linken und rechten, zuletzt die oberen und unteren Randleisten. Zum Trennen
    gerade auseinanderziehen. An den langen Nähten rastet nur jede zweite Zunge ein, die anderen
    halten die Teile auf gleicher Höhe; sonst ließen sie sich kaum von Hand trennen.
  * **Halbe Randleisten:** Das untere und das obere Stück sind nicht vertauschbar. Steht eine Leiste
    am Ende 2 mm über, gehört sie ans andere Ende.
  * **Große Bretter** beim Tragen von unten stützen (z. B. auf einer Platte), nicht nur an zwei
    Enden anheben.
  * **Kacheln:** Gerade von oben hineindrücken, bis es klickt. Eine bestimmte Kante zuerst ist
    nicht nötig, die Kachel passt auch um 180° gedreht. Zum Herausnehmen an der Vorder- oder
    Hinterkante anheben. Pfosten halten die Spalte.
  * **Nachstellen** in `lib/poesie.scad`: `clear` und `post_clear` (Spiel der Kacheln), `catch` und
    `catch_out` (Haltekraft der Kacheln), `tongue_preload` (Spiel der Module), `tongue_bump`
    (Haltekraft der Module).
  * Teile aus früheren Drucken passen nicht dazu.
* **Fertige Dateien:** Bei jeder Änderung am Modell auf `main` rendert GitHub Actions das Set neu
  (`.github/workflows/universal-release.yml`) und legt es als Release `vX.Y.Z` ab: ein Zip mit
  allen STLs, `copies.txt` und den PrusaSlicer-Projekten. Die Version zählt vom letzten `v*`-Tag
  aus die Patch-Stelle hoch. Für eine Minor- oder Major-Version den Workflow von Hand starten
  (Actions → *Universal set release* → *Run workflow*, `bump` wählen). Weil dort kein
  PrusaSlicer läuft, nimmt `make_3mf.py` die Profile aus `prusa_profile.ini` (0,15 mm)
  und `prusa_profile_020.ini` (0,20 mm). Lokal mit installiertem PrusaSlicer wird die benutzte Datei
  bei jedem Lauf aufgefrischt.

## Rendern / Exportieren

Den Modus wählt man im Customizer oder per `-D`. Die Konsole zeigt die Größe des Gedichts, die
Anzahl der Segmente und Druckplatten sowie eine Stückliste der Kacheln.

```sh
openscad poems/svoboda.scad                                                   # Vorschau, zusammengebaut
openscad -o svoboda_brett.stl  -D 'mode="segment"' -D 'segment=[0,0]' poems/svoboda.scad
openscad -o svoboda_platte0.stl -D 'mode="plate"' -D 'plate=0' poems/svoboda.scad
# zweifarbig: Körper und erhabene Schrift/Punkte getrennt
openscad -o p0_body.stl   -D 'mode="plate"' -D 'part="body"'   poems/svoboda.scad
openscad -o p0_raised.stl -D 'mode="plate"' -D 'part="raised"' poems/svoboda.scad
```

## Drucken (PrusaSlicer, Original Prusa MK3S+)

`./export_stl.ps1` erzeugt in `out/<gedicht>/` die STLs und ein PrusaSlicer-Projekt
`<gedicht>.3mf` (über `make_3mf.py`).

* **Ein Bett pro Teil:** Jedes Brettsegment und jede Kachelplatte liegt auf einem eigenen
  PrusaSlicer-Druckbett (ab PrusaSlicer 2.9). Die Bretter kommen zuerst, dann die Kacheln.
  PrusaSlicer zeigt höchstens 9 Betten. Größere Sätze werden deshalb auf `<gedicht>_1.3mf`,
  `<gedicht>_2.3mf` … aufgeteilt (`MAX_BEDS` in `make_3mf.py`).
* **Profile:** „Original Prusa i3 MK3S & MK3S+“, „Prusament PLA“ (weiß) und „0.15mm QUALITY @MK3“,
  beim Universal- und Mini-Set „0.20mm QUALITY @MK3“ (damit wurde die Rastverbindung erprobt).
  Die Profile stehen oben in `make_3mf.py`.
* **Farbwechsel:** Auf jedem Bett mit erhabener Schrift, Braille, Titel oder Orientierungspunkt
  wird bei Z = 4,25 mm (Universal- und Mini-Set: 5,4 mm) ein Farbwechsel (M600) auf Schwarz gesetzt.
* **Schichtgrenze:** Körper und Brettoberfläche enden bei 4,1 mm (0,2 + 26 × 0,15 mm). Der Wechsel
  liegt deshalb genau auf einer Schichtgrenze. Wer `tile_h`, `floor_h` oder `wall_h` ändert, muss
  `BODY_TOP` bzw. `BODY_TOPS` in `make_3mf.py` anpassen.
* **Bettgröße:** `bed = [240, 200]` passt zum MK3S+ (250 × 210 mm).

## Hinweise

* **Braille-Tabelle:** Die tschechischen Diakritika bitte von einer Person prüfen lassen, die
  Braille liest, bevor das Modell öffentlich gezeigt wird.
* **Ziffern:** Sie bekommen die Muster a–j, aber ohne Zahlzeichen, damit unter jedem Druckzeichen
  genau eine Braillezelle steht.
* **Zu große Buchstaben:** Großbuchstaben mit Akzent (Á, Č, Ů …) sowie `ů` und `ď` werden
  verkleinert, `W`, `w`, `m`, `M` und `K` schmaler gemacht. So bleibt jedes Zeichen auf der
  flachen Oberseite der Kachel und wird nicht in die Luft oder auf die Fase gedruckt. Die Maße
  stehen in `GLYPH_EXT` in `lib/poesie.scad` und gelten für Liberation Sans Bold.
* **Jedes Zeichen hat Braille:** Braucht ein Zeichen mehrere Braillezellen, bekommt es ebenso viele
  Spalten. Das Druckzeichen steht mittig darüber (`BRAILLE_CZ_MULTI` in `lib/braille_cz.scad`).
  Bisher betrifft das nur `%` = ⠼⠏ (Punkte 3456 + 1234) in „Konstruktivní satira“; die Zeilen dort
  werden dadurch breiter (41 statt 34 Spalten). Das `ĺ` aus der Quelle (in `bez_nazvu_e_mc2`, wohl
  ein Kodierungsfehler) ist weggelassen. Ein Zeichen ohne Braille gibt eine Warnung in der Konsole.
* **Lizenz von prowadnica:** CC BY-NC-SA 4.0. Hier wird nur das Prinzip übernommen, kein Code.
* **Rechte an den Gedichten:** Havels Texte sind urheberrechtlich geschützt. Für öffentliche
  Ausstellungen sollten die Rechte geklärt werden (Nachlass / DILIA).
