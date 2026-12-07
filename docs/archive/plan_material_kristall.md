# Plan: Der Datenträger der MATERIAL-Karten wird der QUARZ-KRISTALL (2026-12-05)

Spieler-Wahl „A · KRISTALL“ aus `tools/blender_material_medium_variants.py` (Bilder
`E:/Generated Images/Fumble/material_medium_2026-12-05/`: `vergleich_schraeg.png`, `nah_kristall.png`,
`reihe_kristall.png`). Die Klavierlack-KASSETTE stirbt: sie war der vierte schwarze Block und sagte
nichts über Materialien.

## Was gilt nach der Welle

### Die Karte (`DataCellView`, `assets/models/hardware/data_crystal.glb`)
- Neues Blender-Modell aus `tools/blender_data_media_export.py` (die Funktion `cassette()` weicht
  einer `crystal()` nach dem Entwurf, Export nach `data_crystal.glb`; `data_cassette.glb` fällt, wenn
  nichts mehr darauf zeigt; danach einmal `--import`): dunkler, klarer Quarz-Block im Umriß der Karte
  mit GEFASTEN Ecken (der Umriß der Material-Mulde auf Walze und im Magazin hat schon gefaste
  Ecken — Maße angleichen, damit Karte und Mulde zusammenpassen), Spiegelboden mit Roségold-Kante,
  ein polierter Facetten-Grat um die Oberkante, im Inneren das gelaserte PUNKTGITTER in Pink in drei
  Lagen (Netz-Feld frei) und ein feiner Innenrahmen in halber Höhe, die Gravur „SiO2 · 5D“.
  Das Netz bleibt die Kreuz-Platte mit Saum (`SaumPlatte`/`DunkelPlatte`, `StampNetOven` unverändert).
- Dicke wie bisher (`CARRIER_TOPS[1]` 0,126), Umriß/Netz-Lage/`opening_size`/`net_size` unverändert.
- Im Spiel beleuchtet nichts die Karte und gl_compatibility hat keine Brechung: der Kristall liest
  über DUNKLES, halb durchsichtiges Glas (Alpha, der Spiegelboden darunter), den hellen Facetten-Grat
  und das leuchtende Punktgitter (Rolle in der Sortenfarbe, `tier_tint`/`tier_energy` gelten, unter
  der Bloom-Schwelle; das Gitter leiser als das Netz — es darf ihm keine Konkurrenz machen).
  Achtung bei Sortierung durchsichtiger Flächen (Netz über Glas): das Netz muß immer sauber oben
  liegen.
- Code-Wort: `CARRIER_CASSETTE` → `CARRIER_CRYSTAL` (alle Verweise), UI-Wort KRISTALL statt Kassette,
  wo die Sorte als Datenträger benannt wird (nicht die alten Lexikon-Texte, in denen „Kassette“ die
  Karte allgemein meint — die bleiben).

### Walze und Magazin (`DrumFaceDress`)
- Die GRAVUR der Material-Seite (Spulenringe, Naben, Bandweg, Roségold-Schrauben) weicht dem Bild des
  Kristalls: ein gelasertes Punktgitter mit Innenrahmen und Facetten-Marken an den Ecken. Der Umriß
  (gefaste Ecken) und der Lichtkanten-Takt der Sorte bleiben.
- Das GERÄT-DETAIL der Magazin-Leiste für Material (`LeistenNabe%d`, zwei Chrom-Naben) wird ein
  kleiner liegender Kristall (gefaster Glasblock mit Facetten-Grat und ein paar leuchtenden Punkten).

## Nicht-Ziele
- Das KARTEN-PAKET der Sorte (das KASSETTENFACH, `card_pack_material_*.glb`) bleibt in dieser Welle —
  sein Ersatz bekommt erst einen eigenen Blender-Entwurf.
- Keine Maß-, Layout- oder Regeländerung.

## Abnahme
- Tests der Data-Cells (`test/integration/test_data_cell_view.gd` o. ä.), der Walze
  (`test_drum_view`) und des Magazins (`test_shelf_stack_view`) angepaßt bzw. grün; Vollpass einmal
  am Ende samt `Ignoring|Parse Error`-Grep.
- Sichtprobe im Spiel: eine Material-Karte im Magazin, auf der Walze und als Option einer
  Paket-Auswahl, dazu Nahsicht auf Kristall neben Lochkarte/Runenstein/Service-Modul, nach
  `E:/Generated Images/Fumble/material_kristall_spiel_2026-12-05/`.
- Doku: Wurzel-`CLAUDE.md` (*EINE Größe je Ding*: der Datenträger-Absatz; *UI-Wort vs. Code-Wort*),
  `scripts/table/CLAUDE.md` (*Die Data-Cells*, Magazin-Leiste) und das Gedächtnis-Stichwort
  bleiben Sache der Session; Gestorbenes als gestorben nennen.
