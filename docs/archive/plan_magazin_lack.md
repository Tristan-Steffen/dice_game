# Plan: Das MAGAZIN im Stil der LACK-WALZE (2026-12-04)

Spieler-Wahl aus `tools/blender_magazin_lack_variants.py` (Bilder
`E:/Generated Images/Fumble/magazin_lack_entwuerfe_2026-12-04/`): **A · LACK, dazu die LEISTE von B**.
Eine Karte reist Magazin → Walze → Magazin; ihr Halter sieht an beiden Orten gleich aus.

## Was gilt nach der Welle

### Die Lamellen und Plätze (`ShelfStackView`, `MagazinTrayDress`, table/)
- Jede LAMELLE (Platte, Lippen, Rippen) ist KLAVIERLACK wie der Walzen-Körper (dasselbe Material
  bzw. derselbe Shader `assets/shaders/drum_lacquer.gdshader`, sofern es dort paßt), an ihrer
  hinteren Oberkante eine feine STAHL-Linie (das Scharnier).
- Jeder PLATZ trägt die SEITE seiner Sorte wie die Walze (`DrumFaceDress`): gekeyter Umriß
  (Zahl gekappte Ecke, Material gefaste Ecken, Runen runde Ecken, Sonder Kontaktzunge), die
  Einlage in getöntem Metall, die GRAVUR im Muldengrund — gedimmt auf ~0,6 der Walzen-Stärke (viele
  leere Mulden nebeneinander) — und KEIN Sortenwort (die Leiste nennt die Sorte). Die Mulde ist so
  groß wie die liegende Karte plus wenig Luft; die Karte deckt die Gravur. Lage, Höhe und Maße der
  Karte ändern sich NICHT (`PROUD`, `read_drop`, `card_slot_width`, `across_z`).
  `DrumFaceDress` bekommt dafür einen Weg, Mulde/Einlage/Gravur FLACH auf eine Lamelle zu bauen
  (ohne Wort, mit Gravur-Faktor) und die LICHTKANTE flach statt auf der Rundung — EINE Quelle für
  Umriß, Gravur und Takt, kein zweiter Nachbau.
- Vorn an jedem Platz (Bild-unten, im Rand der Lamelle vor der Mulde) liegt die LICHTKANTE im TAKT
  der Sorte (Zahl 16 Striche, Material zwei Segmente + Doppelquadrat, Runen drei Segmente + zwei
  Rauten, Sonder 30 Stifte). Belegt leuchtet sie in der KARTENFARBE (unter der Bloom-Schwelle wie
  auf der Walze), leer schwach in der Sortenfarbe. Sie ERSETZT das Licht je Platz (`write_lamp`,
  `lamp_material`, `Platz<a>/Aufnahme`, die Lochraster-Dioden `build_dots`) — der Schreiber bleibt
  EINER (heute `ShelfStackView` Zeile ~628); auch eine hereinschwenkende Lamelle trägt ihr Licht
  schon beim Auftauchen.
- **Gestorben**: die HALTERUNGEN (`build_holder`, `_hold_punch`, `_hold_cassette` Studiospule,
  `_hold_clay` Korb, `_hold_module` ESD-Matte samt Raster/Lagewinkel/Erdungsknopf), `build_dots`
  samt `punch_spot`, die farbigen Muldenböden (`floor_material` je Gerät — der Boden ist der dunkle
  Muldengrund), der Schmuck der Fassungen je Gerät (`_dress_feeder` Haarlinien/Ziffern,
  `_dress_deck` Wickeldorne/Nabe/Tonkopf, `_dress_bed` Wulst/Zeichen/Einlage, `_dress_slot`
  Bolzen/Kontakte). Was danach ohne Aufrufer ist, fällt mit.
- Die MECHANIK bleibt unverändert: Umlaufregal, Kippfunktion, Achsen, Schacht, Rollschiene samt
  Schieber in Sortenfarbe, Rollen, Einrasten, Lieferung, Griff.
- Die LADEN-Mulden (`build_bay` aus `card_recess_view.gd`) bleiben unverändert.

### Fassung, Grube, Leiste
- FASSUNG: schwarzer Lack mit Stahl-Fase an der Lochkante (die Lippe ist weiter der Kragen); die
  Grubenwand dunkel, darunter knapp unter der Kante EINE Lichtlinie in der Sortenfarbe (wie der
  Graben der Walze, nur in der Sorte). Keine Holz-, Basalt-, Graphit-Unterschiede mehr.
- LEISTE: dunkler Lack statt Farbband; oben eine dünne Lichtlinie in der Sortenfarbe, darauf der
  Name samt Zahl in der Sortenfarbe (`set_bar`, `Label3D` wie bisher). `set_highlight(column)` hebt
  Linie und Schrift statt des ganzen Bands.
- Rechts auf der Leiste das GERÄT-DETAIL der Sorte (aus Entwurf B): Zahl eine Reihe gestanzter
  Stahl-Löcher (10), Material zwei Chrom-Naben an den Enden, Runen drei kleine Basalt-Steine mit je
  einem schwach leuchtenden Futhark-Zeichen (`Rune.glyph_lines`), Sonder eine goldene Kontaktleiste
  (10 Finger). Flach, nichts höher als die Fassung (`PackPitView.RIM_H`).

## Nicht-Ziele
- Kein Layout-Umbau: Maße von Feld, Gruben, Trays, Reihen-Teilung, Karte bleiben; die gemessenen
  Zahlen in den CLAUDE.md-Dateien bleiben gültig.
- Keine Änderung an GameRun, WorkshopView-Logik, Laden-Mulden, Walze.

## Abnahme
- Tests: `test/integration/test_shelf_stack_view.gd` angepaßt (keine Halterungen; je Platz Mulde
  im Umriß der Sorte; Lichtkante belegt hell in der Kartenfarbe, leer schwach; nichts ragt über das
  Deck oder aus der Mulde — der bestehende Test bleibt grün) plus ein Test für das Leisten-Detail je
  Sorte.
- Sichtprobe im Spiel (Werkstatt-Weitsicht und eine Nahsicht auf zwei Trays mit belegten UND leeren
  Plätzen) nach `E:/Generated Images/Fumble/magazin_lack_spiel_2026-12-04/`.
- Doku: Magazin-Absätze in `CLAUDE.md` (Wurzel: *Das MAGAZIN zeigt ALLE VIER SORTEN*) und
  `scripts/table/CLAUDE.md` (*DAS SORTEN-MAGAZIN*) knapp nachführen, Gestorbenes als gestorben
  nennen. Kommentare: knappe deutsche Einzeiler.
