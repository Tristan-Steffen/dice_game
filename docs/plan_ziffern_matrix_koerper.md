# Ziffern-Matrix als Körper (2026-12-21)

Die Ziffern-Matrix der Werkstatt (`BlockSummaryView`, unter dem Vorrat) ist heute ein 2D-Bild auf einem
ruhigen, mustergeschliffenen Fleck des Decks: sie liest sich wie ein Bildschirm in einem Fenster.
Sie wird ein MÖBEL auf der Platine, aus Körpern, wie die Prägebank.

## Was der Spieler bemängelt hat
1. Der dunklere Grund, der wie ein Fenster um den Inhalt liegt → fort.
2. Keine Körperlichkeit, sieht aus wie ein Schirm → echte 3D-Körper.
3. Hover nur über einer Zelle → auch über der ZIFFER einer Zeile: alle Seiten dieser Ziffer leuchten.
4. Ungenutzte Ziffern (Summe 0, z. B. die 7) sind zu sichtbar → treten fast ganz zurück.
5. „Häufigste Ziffer“ ist nutzlos → entfällt, samt der Kachel-Reihe.

## Entscheidungen
- **ui/ meldet, table/ baut.** `BlockSummaryView` wird ein MELDENDES Fenster: es malt nichts mehr
  (`_draw` fort), bleibt aber die EINE Quelle des Grundrisses (`columns_rect`, `cell_rect`,
  `digit_rect`, `die_rect`, neu `label_rect(digit)` für die Ziffer links und `total_rect(digit)`
  rechts, `foot_rect()` für die Zeile darunter) und der Zustände (`cell(row, digit)`,
  `column_total`, neu `body_state()`: alles, was der Körper je Bild braucht, in Display-Pixeln bzw.
  Werten). Die Tests auf Grundriß und Zustand bleiben headless.
- **Der Körper `DigitMatrixBody`** (`scripts/table/digit_matrix_body.gd`, `class_name`; einmal
  `--import`): niedriger Sockel aus Lack mit Messing-Rahmen, wie die übrigen Möbel (Farben/Maße wie
  `PressBenchBody`: `BRASS`, `BED_COLOR`, Fasen). Darauf je Zelle eine erhabene GLAS-TASTE (6 × 10),
  die von innen leuchtet: unbelegt dunkel und flach (bündig, kaum sichtbar), belegt cyan nach der Zahl
  ihrer Seiten (`COUNT_GLOW` 1/2/3+), ab zwei Seiten die Zahl dunkel auf der Taste (`Label3D`). Kopf
  (Würfelnummern), Ziffern-Spalte links und Summen-Spalte rechts sind gravierte `Label3D` auf dem
  Rahmen/Sockel, nicht Bildschirm-Schrift. Unbeleuchtet wie die Bank; Leuchten über Emission.
- **Ungenutzte Zeilen** (Summe 0 im gezeigten Block): Tasten flach und lichtlos, Ziffer stark gedämpft
  (etwa Alpha 0.2), Summe LEER statt „0“. Der Grundriß bleibt fest (Wurzel-Regel: kein Platz hängt am
  Inhalt), nur das Aussehen tritt zurück.
- **Kein Fenster mehr**: `"matrix"` raus aus den ruhigen Feldern in `scene_root` (heute Zeile ~1091,
  `for part in ["keys", "band", "matrix", "info"]`). Die Platine läuft bis an den Sockel; prüfen,
  ob `PcbDeckView` ihn als Möbel umrouten soll (`deck_furniture`-Extras), sonst laufen Adern unter
  dem Körper durch (unschädlich, er deckt).
- **Unten EINE Zeile** statt zwei Kacheln und Fußzeile: „Augen 126 · Ø 3,5 · Seelen 0 · Material 0“,
  graviert auf der Vorderkante des Sockels. `tiles()`, `tile_rect`, `tile_sizes`, `TILES_SHARE`,
  `NOTE_SHRINK`, die Häufigste-Ziffer-Zeile in `lines()` entfallen; die Matrix bekommt die Höhe.
  `BlockCardView.best_digit` bleibt nur, falls es noch jemand braucht (heute niemand außer der Matrix:
  dann löschen).
- **Hover einer ZEILE**: der Zeiger über der Ziffer links (`label_rect`) oder der Summe rechts
  (`total_rect`) einer Zeile wählt die ganze Zeile. In der Matrix heben sich alle belegten Tasten dieser
  Ziffer (hell, leicht hoch), auf dem Brett leuchten ALLE Seiten aller sechs Würfel mit dieser
  End-Ziffer (`bay_state["linked"]` für jede Spalte). Umsetzung im bestehenden EINEN Zustand
  `PressBenchView._follow_link`/`_set_link`: Sitz −1 mit Ziffer ≥ 0 und `from_matrix` heißt „ganze
  Zeile“; `matrix_cell_at` meldet dafür `{die: -1, digit}`; `linked_faces` antwortet dann für jede
  Spalte. Die Zelle (Sitz + Ziffer) bleibt wie heute. Dasselbe in der Gegenrichtung ist NICHT gefragt.
- **Zeiger in der Höhe**: der Sockel ist niedrig (≈0.25 Welt); `table_screen.set_raised_floor`
  für sein Rechteck, damit der Zeiger auf Tastenhöhe mißt, wie bei der Bank (`&"bench"` →
  eigener Schlüssel `&"matrix"`).
- **EIN Schreiber**: `DigitMatrixBody.setup(rects, to_world)` baut nur bei neuem Grundriß
  (schlüssel-geschützt wie `PressBenchBody.setup`), `seat(state, hard := false)` schreibt
  idempotent je Bild aus `scene_root` (neues `_sync_matrix_body`, neben `_sync_bench_body`
  gerufen), `settle_hard()` springt ans Ende. Heben/Senken der Tasten darf weich laufen (kurzer
  Lerp in `_process`), der Endzustand steht sofort fest.
- **Wahl/Kandidat** (`pick`, `candidate`, Gold/Grün) bleiben im Zustand und werden im Körper als
  Tastenfarbe gezeigt; im Spiel reicht sie heute niemand.
- Sichtbar wie heute: der Körper steht, solange die Werkstatt ihn trägt (dieselbe Sichtbarkeit wie
  das Matrix-Fenster bisher).

## Tests
- `test/integration/test_block_summary_view.gd`: Kacheln-Asserts raus, `lines()` hat 2 Einträge;
  neu: `label_rect`/`total_rect` treffen ihre Zeile, `body_state()` nennt leere Zeilen als
  gedämpft und Summe leer.
- Neu `test/integration/test_digit_matrix_body.gd`: `setup` baut 60 Tasten + Beschriftungen, `seat`
  zweimal mit demselben Zustand baut nichts neu, unbenutzte Zeile lichtlos, Zeilen-Hover hebt genau
  die belegten Tasten der Ziffer.
- `test/integration/test_press_bench_view.gd` (oder wo `linked_faces` geprüft wird): Zeilen-Hover
  meldet für jede Spalte die Seiten mit dieser End-Ziffer.

## Offen
- ~~Ob die Platine den Sockel umroutet~~ — entschieden: ja, die Matrix steht in `deck_furniture` als Möbel „ZIFFERN“ (`KIND_MARKET`, wie Prägebank und Lager); der Sichtblick steht noch aus.
