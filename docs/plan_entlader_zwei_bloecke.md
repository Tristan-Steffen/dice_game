# Plan: Entlader als Expansion, zwei Blöcke auf der Bank

Stand 2026-12-18. Ersetzt `plan_stationen.md` (Stationen fallen ganz). Alle Zahlen sind
geschätzt und ungemessen.

## 1. Idee

- Die neun Stationen samt Stations-Münze, Wahl aus drei und Bucht sind zu viel System für zu
  seltenen Gebrauch. Sie fallen. Was trägt, lebt als EINE neue Expansion weiter: der ENTLADER.
- Spieler veredeln heute nur einen Block. Die Bank trägt darum immer ZWEI Blöcke, die der Tisch
  wählt; jede Prägung gilt beiden gleich.

## 2. Zwei Blöcke auf der Bank

### Regel
- Zu jedem Rundenbeginn legt der Tisch zwei Blöcke auf die Bank (`bench_blocks()`, zwei Reihen).
  Der Spieler wählt sie nicht.
- **Rotation:** Runde n trägt die Blöcke n und n + 1 (mod 5). Jeder Block liegt zwei Runden in
  Folge auf der Bank, jedes Mal mit einem anderen Nachbarn. Vorhersehbar, also planbar.
- EIN Plan, zwei Bretter: jeder Abdruck liegt in Block A und B auf derselben Spalte, Reihe und
  Drehung. Die Lage ist reine Geometrie des 6 × 6-Bretts, also in beiden gleich gültig.
- Kosten bleiben: 1 Ladung je Stempel für BEIDE Blöcke, eine Prägung je Runde.
- Pfeil, Faktor, Operatoren und Veredelung spiegeln wie jeder andere Stempel.
- **Seele:** eine Seele bleibt eine Karte für EINEN Würfel. Sie wird in die Spalte
  des Bretts geheftet, auf das der Spieler klickt, und spiegelt nicht.
- Die Erdungsklemme gilt der Prägung, nicht einem Block; unverändert.

### Core (`GameRun`)
- `bench_blocks() -> Array[int]`, gezogen in `advance_round`; Signal `press_changed`.
- `press_plan_error(plan)`, `press_preview(plan)`, `press_cards(plan)` verlieren `row` und
  rechnen über beide Reihen. `press_preview` liefert je Block ein Brett. Gebucht wird alles oder
  nichts, Block A vor Block B, je Block in Planfolge.
- Plan-Eintrag einer Seele trägt zusätzlich `block` (0 oder 1).

### Bank (`PressBenchView`, `PressBenchBody`, `DieBloom`)
- Zwei Bretter nebeneinander, dazwischen eine schmale Fuge; darunter EIN Leser-Band mit den vier
  Lesern, mittig unter beiden Brettern. Lager spaltengenau unter beiden Brettern, also doppelt so
  breit und halb so hoch.
- Der Geist des aktiven Stempels folgt dem Zeiger auf dem Brett, über dem er steht, und liegt
  zugleich als Spiegel-Geist auf dem anderen. Ein Klick heftet auf beiden.
- `bay_state(block, slot)` statt `bay_state(slot)`; `_sync_bench_plates` schreibt zwölf Spalten.
- Im Vorrat bleiben BEIDE Reihen leer (ein Würfel wird nie zweimal gezeigt).
- Rechte Spalte: Tasten und Info-Schirm; der Platz der Stations-Bucht fällt an den Info-Schirm.

### Was fällt
- Jede Geste, die einen Block auf die Bank legt: Tipp auf Vorrats-Würfel, Nummernschild und
  `DeckGlassView`. Sie fahren nur noch an die Werkstatt. `show_block`, `peek_block` für die Bank
  entfallen; die Matrix zeigt weiter den überfahrenen Block.
- Die Ausnahme „legt dessen Block auf die Bank“ in der Haupt-CLAUDE.md.

### Risiko
- **Breite.** Die Bank wird um ein Brett breiter; die ganze Kette (`WorkshopView.drum_layout`)
  rückt. Gemessen (Display 5094 px breit, rechter Rand 5074, Zelle 86,25 px): ein Brett 517,5 px,
  Fuge 0,6 Welt = 22,5 px, Tasten ab 4788 px, Info-Spalte 286 statt 382 px breit (Mindestmaß
  229). Paßt also nebeneinander; Übereinander hätte 2 × 560 px + Band in 1186 px Höhe gebraucht.
  Die Werkstatt-Kamera rahmt dadurch rund 20 % weiter (Brett A 305 → 245 Bildschirm-px).
- **Stärke.** Jeder Stempel zählt doppelt. Blind-Wachstum oder Stempel-Preise müssen danach neu
  geschätzt werden.

## 3. Stationen fallen

- Weg: `Station` (data/), `StationView`, `DebugStationsView` (ui/), `StationBayBody`,
  `StationCoinBody` (table/), in `GameRun` alles `station_*`, `insert_station_coin`,
  `choose_station`, `STATION_*`, `PRESS_SEAT_DOCK`, `PRESS_DOCK_SLOTS`; in `scene_root`
  `_throw_station_coin`, `_on_station_coin` und der Abgleich der Bucht; das Loch der Bucht in
  `TableScreen` (`PERMANENT_PITS`).
- Topf: `Pot.coins` und die Münz-Sorte in `Pot.DRAW_CHANCE` fallen, ihr Anteil geht an Ware.
  `PotFloorBody`, `PotReadoutView`, `PotDecisionView` verlieren die Münze.
- `BossStamp`: die Umbau-Helfer (`of_offsets`, `add_spots`, `remove_spots`, `effect_options`,
  `roll_class_shape`, `CUSTOM`) fallen, soweit sonst ungenutzt.
- Lexikon: Einträge Station und Stations-Münze. Patch `LIVE_SYSTEM`: der Halbsatz über Münzen
  fällt.
- Tests `test_station*`, `test_debug_stations_view`; Simulator (`tools/sim/sim_run.gd`,
  `sim_bot*.gd`) wird nur angepaßt, nicht gefahren.
- `StationParts` (Stahl-Helfer) bleibt, es dient auch anderen Körpern.
- Bewegungs-Gesetz: die Ausnahme „Stations-Münze“ wird gestrichen.

## 4. Die Expansion ENTLADER

`Expansion.ENTLADER`, zehnte Maschine im Angebot nach Boss 1 und 2.

> Taste ENTLADEN an der Prägebank: jeder Stempel gibt alle Ladungen
> und prägt Ladungen² mal an zufälliger Stelle. 1 Energie je Stempel.

(Gebaut gekürzt: „alle vier Leser entladen.“ fiel weg, sonst paßte die Regel nicht lesbar auf die Wahl-Karte.)

- Ohne die Expansion gibt es weder Taste noch Entladen.
- Die Taste schaltet die GANZE Prägung um (`PressBenchView.set_discharge`, Plan-Feld
  `discharge`): genau oder entladen, nie gemischt. Sie verbraucht die Prägung der Runde.
- Sonder-Stempel, Seele und Erdungsklemme entladen nie (`Pack.blind_allowed`); stecken sie, ist
  die Taste gesperrt und nennt den Grund.
- **Ein Wurf für beide Blöcke:** die zufälligen Lagen werden einmal gezogen und
  treffen Block A und B gleich. So bleibt auch das Entladen symmetrisch.
- Eine PRÄGUNG ist ein Abdruck der ganzen Form an einer gültigen Lage.

### Patches

| Id | Name | Text | Werte |
|---|---|---|---|
| `capacitor` | Kondensator | Entladen: +{v} Prägungen je Stempel. | 1, 2, 3, 4, 6 |
| `residual` | Restladung | Entladen: {v} % Chance, daß der Stempel 1 Ladung behält. | 10, 15, 20, 30, 40 |
| `recovery` | Rückgewinnung | Entladener Stempel: +${v}. | 1, 2, 3, 4, 6 |
| `flashover` | Überschlag | {v} % der Prägungen treffen zusätzlich einen zufälligen dritten Block. | 10, 20, 30, 45, 60 |
| `afterglow` | Nachglühen | Schon getroffene Seite erneut getroffen: Wert +{v} je früherem Treffer. | 1, 2, 3, 4, 6 |
| `reignition` | Nachzündung | Jede Prägung: {v} % Chance auf eine weitere. | 10, 15, 20, 30, 40 |

- **Nachglühen:** jede Seite zählt ihre Treffer aus Entladungen (`DieDefinition`, neues Feld je
  Seite, lebt mit dem Würfel). Der erste Treffer wirkt normal; der zweite hebt den Wert um v, der
  dritte um 2 v, der vierte um 3 v. Seiten ohne Zahl zählen mit, steigen aber nicht.
- **Nachzündung:** die Zusatz-Prägung zieht eine neue Lage und zündet nicht weiter.
- **Überschlag:** der dritte Block bekommt dieselbe Lage; er ist keiner der beiden auf der Bank.

### Firmware

- **Flächenbrand** (`wildfire`): Entladen trifft alle fünf Blöcke. Jeder Stempel prägt
  Ladungen × 2 mal statt Ladungen². Schaltet Überschlag ab (`ABOLISHED_BY`).
- **Überspannung** (`overvoltage`): Stempel prägen Ladungen³ mal. Der erste der beiden
  Bank-Blöcke setzt in der nächsten gespielten Runde aus (vier Hände statt fünf).

### Core
- `Expansion`: Id, Name, Regel. `Patch.CATALOG`: sechs Patches, zwei Firmwares, Glyphen
  (`expansion_entlader` und je Patch) in `Patch.glyph_lines`.
- `ExpansionRig`: `discharge_allowed()`, `discharge_shots(pack)` (zieht aus `GameRun` um und
  rechnet Kondensator, Flächenbrand, Überspannung), `discharge_blocks(bench, rng)`,
  `afterglow_bonus(hits)`, Chancen für Restladung und Nachzündung.
- `GameRun.press_cards`: Zweig `discharge`; bucht Energie, Geld (Rückgewinnung), Treffer-Zähler
  und den ausgesetzten Block. `press_preview` nennt beim Entladen nur Zahl der Prägungen und
  Blöcke, kein Brett.

### UI und Körper
- Taste ENTLADEN in der Tasten-Reihe der Bank (violett wie Energie, nur mit Expansion sichtbar).
  Entladen zeigt die Leser violett und auf den Brettern keinen Geist.
- Die Entladung fährt wie heute als Folge von Abdrücken (`BLIND_STEP_MAX`, `BLIND_BUDGET`), auf
  beiden Brettern zugleich; ein Klick springt ans Ende. Treffer im dritten Block und bei
  Flächenbrand blitzen im Vorrat an der Reihe.
- `ExpansionBody`: ein Körper für die Maschine am Feld neben der Wertung.
- Lexikon: Entlader, Entladen; `ExpansionSheetView` und `ExpansionChoiceView` lesen den Katalog.

## 5. Wellen

1. **Stationen raus** (Abschnitt 3). Reines Löschen; danach Boot-Probe und Suite grün. Der
   Kern des Entladens (`discharge_shots`, `discharge_refusal`, die Schleife der zufälligen
   Abdrücke in `press_cards`, die Blind-Fahrt der Bank) BLEIBT als unerreichbarer Zweig stehen,
   bis Welle 4 ihn an die Taste hängt; nur Dock-Sitz und Station fallen.
2. **Zwei Blöcke, Core**: `bench_blocks`, Prägung über beide, Tests in `test_press_cards`.
3. **Zwei Blöcke, Bank**: Sichtprobe der Breite, dann View, Körper, Abgleich in `scene_root`.
4. **Entlader, Core**: Expansion, Patches, Firmware, `ExpansionRig`, Tests je Patch.
5. **Entlader, Tisch**: Taste, Fahrt, Körper, Glyphen, Lexikon.
6. CLAUDE.md-Dateien umschreiben (Haupt, core, data, table, ui), `plan_stationen.md` ins Archiv.

Getestet wird je Welle per `-gselect`, die volle Suite einmal am Ende; nach jeder Änderung an
`scene_root.gd` ein Boot. Der Simulator läuft nicht.

## 6. Offen

- Nachglühen hat keinen Deckel; beobachten.
- Blind und Preise nach der Verdopplung.
