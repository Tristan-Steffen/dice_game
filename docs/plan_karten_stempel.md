# Plan: Karten sind STEMPEL mit LADUNGEN

**UMGESETZT 2026-12-09** (Wellen 1–4; Stand und Offenes in Abschnitt 10).

Spieler-Entscheid 2026-12-09. Stand: Regeln, Layout (Abschnitt 6) und Karten-Fläche
(6b) beschlossen; Umsetzung in Wellen nach Abschnitt 8, Schnittstelle in Abschnitt 9.
Wo ein älterer Abschnitt Abschnitt 9 widerspricht, gilt Abschnitt 9.

## 1 · Warum

Die Serie der Walze ist fast immer kommutativ: Augen, Material und Runen addieren
sich, die Reihenfolge entscheidet nur bei Verdoppler, Spiegel und Sammler. Die Walze
ist damit eine Warteschlange, keine Entscheidung. Die Entscheidung des Spiels liegt
woanders: WELCHER Würfel, WELCHE Seite (End-Ziffern tragen die Kombinationen),
WELCHER Block (Hand k spielt Block k). Dorthin zieht das Aufwerten.

## 2 · Die Regel

Eine Karte ist **Form × Wirkung × Ladungen**.

- **Form**: ein Stempel aus 1–5 Zellen wie beim Boss-Stempel (`BossStamp.SHAPES`),
  je Zelle genau EINE Wirkung. Das volle Sechs-Seiten-Netz (`Pack.stamp_net` als
  `StampNet`) stirbt.
- **Ladungen**: 1 bis 3 je Karte (`Pack.charges`, neu). Die Karte bleibt im Magazin,
  bis die letzte verbraucht ist; dann brennt sie aus.
- Die Größe (`Pack.tier`, Standard/Groß/Kolossal) bleibt die Stärke der Form
  (Zellenzahl, Werte) und ist von den Ladungen unabhängig. Budget beim Würfeln einer
  Karte: Zellen × Ladungen — ein Punkt trägt eher drei, ein Fünfer eher eine.

Zwei Wege, eine Karte zu benutzen:

### 2a · EINZELN — genau

- Ziel: EIN Würfel, frei gewählt (jeder Block).
- Kosten: **1 Ladung** je Stempelung.
- Der Spieler legt den Stempel selbst: Seite, Zelle, Drehung — die Rechnung des
  Boss-Stempels (`faces_for(face, cell, turns)`, 24 Lagen, über jede Kante, nie
  gespiegelt). Geist, Anheften, Drehen wie auf der Seite BOSS-WÜRFEL.
- Derselbe Würfel darf mehrere Ladungen nehmen, auch derselben Karte.

### 2b · BLOCK — blind

- Ziel: EIN Block (eine Reihe des Ladestreifens).
- Kosten: **ALLE übrigen Ladungen** der Karte; sie brennt danach aus.
- Wirkung: **Ladungen² Stempelungen** (1 → 1, 2 → 4, 3 → 9).
- Jede Stempelung ist VOLLSTÄNDIG zufällig und unabhängig: Würfel gleichverteilt
  unter den Würfeln des Blocks, Lage gleichverteilt unter allen gültigen Lagen
  (`BossStamp.placements()`). Ein Würfel kann mehrfach getroffen werden, einer leer
  ausgehen. Der Spieler steuert nichts und sieht das Ergebnis erst nach der Buchung.
- Teilverbrauch ist erlaubt: eine 3er-Karte einmal genau (1 Ladung), dann blind mit
  den übrigen zwei (4 Stempelungen).

### Was die Zahlen heißen

| Ladungen | genau | blind | Würfel getroffen (Erwartung, Block zu 6) | Würfel ohne Treffer |
|---|---|---|---|---|
| 1 | 1 | 1 | 1,0 | 83 % je Würfel |
| 2 | 2 | 4 | 3,1 | 48 % je Würfel |
| 3 | 3 | 9 | 4,8 | 19 % je Würfel |

Der Tausch ist Breite gegen Genauigkeit: blind dreifache Menge bei drei Ladungen,
aber ohne Einfluß auf End-Ziffern und Überlagerung.

## 3 · Überlagerung

INNERHALB eines Stempels gilt die feste Folge des Boss-Stempels: Augen addieren,
dann Faktoren, zuletzt Pfeile. ZWISCHEN den Karten einer Prägung gilt die
Reihenfolge der Scheiben (1 → 2 → 3), jede Stempelung bucht auf den Stand, den die
vorige hinterließ: der Verdoppler gehört hinter die Augen-Karte, und ob ein blinder
Stempel vor oder nach dem genauen fällt, ist eine Entscheidung.

## 4 · Was stirbt, was bleibt

Stirbt (Regel):
- die Serie: `SeriesResolver.resolve` als Kartenfolge, `series_slots()`, Stecken in
  Scheiben, die Reihenfolge als Mechanik
- `StampNet` als Sechs-Seiten-Netz der Karte samt `StampNet.roll`, Muster, Jackpot
- die Verdichtung (`compress`, `compressed_card`) — schon ohne Erzeuger

Bleibt:
- Sorten, Träger, Magazin, Pakete, Öffnung, Preise der Pakete
- die Zell-Sorten (Augen, Material, Rune, Veredelung, Faktor, Pfeil) und ihre
  Verpuffer (`FIZZLE_*`)
- `BossStamp` als Rechenkern der Lage; Karten- und Boss-Stempel teilen ihn

Offen (siehe 7): Walze als Körper, PRÄGEN, UPGRADES-Chip, Umschalter, Scheiben-Kauf,
„eine Prägung je Runde“, Erdungsklemme.

## 5 · Core-Umbau (Skizze)

- `data/`: ein gemeinsamer Stempel-Record für Boss und Karte (heute `BossStamp`;
  Name und Schnitt in Welle 1 klären), `Pack.stamp` + `Pack.charges`, Würfeln je
  Sorte und Größe (`STAMP_RECIPES` um Karten-Rezepte erweitert).
- `core/`: `GameRun.stamp_card(pack, die_index, face, cell, turns)` (genau, prüft
  und bucht in EINEM Zug wie `take_route`), `GameRun.stamp_card_block(pack, row)`
  (blind, würfelt und bucht alle Stempelungen, meldet die Liste für die Zeremonie),
  `stamp_card_preview(...)` als dieselbe Rechnung ohne Buchung. Buchung vor dem Licht.
- Signale: je Stempelung die getroffenen Seiten (wie `boss_die_changed(faces)`).
- Simulator (`docs/plan_balance_simulator.md`): Kartenwerte, Ladungs-Verteilung und
  Blind-Kurve neu eichen; blind 9× ist für Augen-Karten fast voller Wert.

## 6 · Ort, Körper, Bedienung — PRÄGEBANK mit DREI Scheiben

Stand 2026-12-09: Layout und Ablauf vom Spieler am Mock-up bestätigt
(`tools/godot_praegebank_mock_probe.gd` → `E:/Generated Images/Fumble/praegebank_mock_2026-12-09/`).
Aufbau: rechts am Vorrat die Bank (3 × 2 Netze), darunter in EINEM Streifen die Walze
mit drei Scheiben, die Ziffern-Matrix und PRÄGEN samt Umschalter, darunter das Magazin.
Unter jeder Scheibe steht ihr Schalter: Aufforderung „Klick auf ein Netz“, angeheftet
„GENAU · Würfel n“, umgelegt „BLIND · n×“.

**EINE Prägung je Runde = bis zu DREI Karten auf EINEN Block.**

- Die WALZE bleibt, verkleinert: DREI Scheiben ab Lauf-Beginn, fest
  (`SERIES_SLOT_CAP` 3). Der Scheiben-Kauf (`buy_drum_slot`, Hauben, Preise 3–6 ⚡)
  stirbt.
- Jede Scheibe trägt eine Karte und EINEN Weg: GENAU (1 Ladung, Lage auf einem Netz
  des Blocks angeheftet) oder BLIND (alle Ladungen, Ladungen² Stempelungen auf den
  Block). Sonder-Karten nur genau. Je Scheibe eine Benutzung.
- PRÄGEN führt die Scheiben in ihrer Reihenfolge 1 → 2 → 3 aus. Die Reihenfolge
  zählt damit wieder, wo Stempel sich überlagern (Augen vor dem Verdoppler; ein
  blinder Stempel vor oder nach dem genauen).
- Die PRÄGEBANK rechts am Vorrat zeigt IMMER alle sechs Netze des gewählten Blocks,
  auch wenn nur ein Würfel gemeint ist. Sie ersetzt Vorschau, Info-Schirm, Podest
  samt Kammer, UPGRADES-Chip und Speicher-Bank. Der Umschalter „+“ bleibt als
  ORIGINAL/ERGEBNIS für die Netze der Bank.
- Ablauf (Spieler-Entscheid 2026-12-09): Reihe oder Würfel antippen (Bank zeigt den
  Block) → EINE Karte im Magazin wählen, sie legt sich auf die nächste Scheibe und
  führt sofort den GEIST ihres Stempels → Klick auf eine Zelle EINES der sechs Netze
  heftet ihn an (Rad dreht; angeheftete Stempel bleiben mit Scheiben-Nummer stehen)
  → nächste Karte, bis drei liegen oder der Spieler PRÄGEN drückt. Jede der drei
  Karten darf auf einen ANDEREN Würfel des Blocks (oder auf denselben). Statt
  anzuheften stellt der Schalter der Scheibe sie auf BLIND. Blinde Stempelungen
  schlagen nacheinander auf den Netzen ein, ein Klick springt ans Ende.
- Die Bank ist GENAU so hoch wie der Vorrat und oben bündig mit ihm (Symmetrie).
  Im Mock-up: 1026 × 487 Display-px, Netz-Zelle 68 (der Würfel-Name steht in der
  freien Kreuz-Ecke, sonst wären es 56).
- Eine Ziffern-Matrix (aus `BlockSummaryView`) zeigt vorher → nachher für alles
  Angeheftete; blinde Scheiben nennen nur ihre Zahl.

**Würfel wechseln ihren Block nicht mehr** (Spieler-Entscheid 2026-12-09):
`swap_pool` nur noch innerhalb eines Blocks; `swap_blocks` (Spielreihenfolge) bleibt.
Der Tausch aus dem Vorrat in der Block-Ansicht des Hubs (`_swap_into_block`,
Kandidat, Vergleich) stirbt; die Block-Ansicht kann ganz in die Bank aufgehen.
Ersetzen (Paket-Würfel, Zwang) bleibt.

Offen:
- Maße: Bank, Graben mit drei Scheiben, Matrix und Tasten im alten Raster.
- Wie zeigt die Karte ihre Ladungen (×n-Marke, Lichter am Träger)?
- Der Schalter GENAU/BLIND an der Scheibe als Körper.
- Tempo der blinden Zeremonie (bis 27 Stempelungen bei drei 3er-Karten).
- Wohin die Inspektion des einzelnen Würfels zieht (Doppelklick im Vorrat?).
- Blaupause kann mit der Walze ihre alte Bedeutung behalten (wiederholt die
  Scheibe vor ihr) statt „+1 Ladung“.
- Energie verliert mit dem Scheiben-Kauf eine Ausgabe.

## 6b · Die KARTEN-FLÄCHE

Spieler-Wahl 2026-12-09 am Mock-up (`tools/godot_karten_stempel_mock_probe.gd` →
`E:/Generated Images/Fumble/karten_stempel_mock_2026-12-09/karten.png`):

- Die Karte zeigt NUR die Form ihres Stempels, ZENTRIERT in der Fläche (Mitte des
  Umrisses der Form = Mitte der Karte), jede Zelle mit ihrer Wirkung wie heute.
  Das Sechs-Seiten-Kreuz und ein Punkt-Raster für leere Plätze gibt es nicht.
- EINE Zellgröße für alle Karten, gemessen am 4 × 3-Feld von heute (jede Form paßt
  hinein) — die Träger-Modelle bleiben, nur die Backung (`StampNetOven`) ändert sich.
- LADUNGEN: unten rechts in der Ecke je Ladung ein Punkt, gefüllt = übrig, hohl =
  verbraucht; gezeigt wird die ursprüngliche Zahl. Die Ecke ist bei jeder zentrierten
  Form frei (gerechnet für alle zehn Formen in Ausgangslage).

Offen: Punkte rechtsbündig setzen; Fassung je Träger (einheitlich oder im Stil des
Mediums); die ×n-Marke auf Einzelkarten; was eine ausgebrannte Karte tut.

## 7 · Offene Regel-Fragen

1. **Budget je Runde**: ENTSCHIEDEN 2026-12-09 — EINE Prägung je Runde, mit bis zu
   DREI Karten (drei feste Scheiben, siehe Abschnitt 6). Je Karte entweder EINE
   genaue Stempelung (1 Ladung) oder die blinde Entladung (alle Ladungen, Ladungen²).
   Daß blind mehr stempelt, ist der gewollte Tausch gegen die Genauigkeit.
2. **Blind mit EINER Ladung** ist eine Stempelung an zufälliger Stelle und damit
   schlechter als genau. Erlauben und so stehen lassen, oder erst ab zwei Ladungen?
3. **Blind und Material/Runen**: ENTSCHIEDEN 2026-12-09 — eine zufällige Stempelung
   darf ersetzen, was von Hand gelegt wurde. Das ist der Preis des blinden Wegs.
4. **Sonderbestand**: ENTSCHIEDEN 2026-12-09 (vorerst) — Sonder-Karten gehen NUR
   genau auf einen einzelnen Würfel, nie blind auf einen Block. Vorschlag je Karte
   (noch nicht bestätigt): Veredelung und Prisma unverändert; Pointer als Pfeil-Zelle
   des Boss-Stempels; Verdoppler als Faktor-Zelle; Spiegel kopiert die ganze Seite
   auf die Gegenseite; Raster rundet nur die getroffenen Seiten und bekommt Formen;
   Blaupause gibt einer Karte im Magazin +1 Ladung; Erdungsklemme schenkt eine
   weitere Prägung in dieser Runde; Sammler stirbt.
5. **Unvollständiger Block** (Vorrat nicht durch sechs teilbar): die Stempelungen
   verteilen sich auf die vorhandenen Würfel.
6. **Rohling und Service-Module** der Werkstatt: wer liest heute die Serie?

## 8 · Wellen

1. **Regel-Kern** (data/, core/, Tests): rein ADDITIV neben der alten Serie, damit
   die Suite zwischen den Wellen grün bleibt. Parallel dazu ein Inventar dessen,
   was in ui/, table/ und scene_root an der alten Werkstatt hängt
   (`docs/archive/plan_karten_stempel_inventar.md`).
2. Parallel: **(a) Karten-Fläche** (Backung, Träger, Texte, Laden/Öffnung/Wetten
   zeigen Form und Ladungen) und **(b) Prägebank als Fenster** (`WorkshopView`
   neu geschnitten, reine Layout- und Zustands-Logik samt Tests).
3. **Körper und scene_root**: Walze mit drei Scheiben, Bank-Körper, Geist und
   Anheften, blinde Zeremonie, Kamera, Klickzonen; Vorrat tauscht nur im Block.
4. **Abriß**: alte Serie, Podest/Kammer, Vorschau, Info-Schirm, UPGRADES, Speicher,
   Scheiben-Kauf, Block-Tausch im Hub; CLAUDE.md der Ordner; Simulator.

**Stand Welle 3 (2026-12-09):** Die Prägebank steht im Spiel: rechts am Pool, so hoch wie er,
darunter EIN Streifen (Walze mit drei Scheiben ohne Hauben, Ziffern-Matrix, PRÄGEN mit Umschalter),
das Magazin unverändert. Ein Tipp auf einen Pool-Würfel, das Seitenband oder eine Raster-Zelle ohne
Neuzugang legt seinen Block auf die Bank; eine Magazin-Karte fliegt im Trage-Bogen auf die nächste
Scheibe. Geist, Anheften, Rad dreht, Rechtsklick auf Scheibe/Schalter gibt die Karte zurück, Klick
und Zug nur an der Werkstatt-Station. PRÄGEN bucht zuerst (`press_cards`), verbrauchte Karten
brennen aus, übrige fliegen mit `set_pack` heim, die Bank spielt die Schritte, der Vorrat zeigt bis
zum Ende den alten Stand. Gestorben: Vorschau, Info-Schirm, Podest/Kammer/Brücke, UPGRADES, Speicher,
Gleichungs-Körper, Scheiben-Kauf, die Einzelwürfel-Wahl samt Inspektion, Tausch und Kandidat in der
Block-Ansicht des Hubs. Tausch im Vorrat nur im eigenen Block. Die Serien-API von `GameRun` bleibt
vorerst stehen. Offen: Zell-Hinweise der Karten (`cell_hint_at`) haben ohne Info-Schirm keinen
Anzeigeort; die CLAUDE.md der Ordner sind noch nicht nachgezogen (Welle 4). Probe
`tools/godot_press_bench_game_probe.gd` → `E:/Generated Images/Fumble/praegebank_spiel_2026-12-09/`.

## 9 · Schnittstelle (verbindlich für alle Wellen)

Entscheide der Session für das, was offen war (der Spieler hat „ohne Rückfrage“
bestellt): blind mit EINER Ladung ist erlaubt; ein unvollständiger Block verteilt
auf die vorhandenen Würfel; `press_limit()` samt Probelauf/Meisterprägung/
Werkstattsperre bleibt; die Zwinge läßt mit ihrer Chance die LETZTE Ladung stehen.

**data/**
- `BossStamp` bleibt der gemeinsame Stempel-Record (kein Umbenennen).
  `BossStamp.roll_card(category, tier, rng) -> BossStamp`: Zellen nach Größe
  (Standard 1–2, Groß 2–4, Kolossal 3–5), je Zelle eine Wirkung der Sorte (Zahl:
  Augen; Material: Material-Zellen; Runen: Runen-Zellen), Werte aus den alten
  Tabellen von `StampNet` abgeleitet.
- `Pack.stamp: BossStamp` (null beim Katalysator), `Pack.charges`, `Pack.charges_max`
  (1–3; je mehr Zellen, desto eher wenige: Budget Zellen × Ladungen),
  `Pack.blind_allowed()` (falsch für jeden Sonderbestand), `Pack.needs_placement()`
  (falsch für Katalysator und Blaupause). `Pack.stamp_net` bleibt bis Welle 4
  befüllt wie heute.
- Sonderbestand, je EINE Ladung, nur genau: Veredelung = Punkt mit Veredelungs-Zelle;
  Pointer = Punkt mit Pfeil-Zelle (`BossStamp.pointer_cell`, dreht mit); Verdoppler =
  Punkt mit Faktor ×2; Spiegel = Punkt, kopiert die Augen seiner Seite auf die
  Gegenseite; Raster = Punkt, rundet seine Seite auf die Ziffer; Prisma = Punkt mit
  seiner heutigen Wirkung auf die getroffene Seite; Blaupause = ohne Lage,
  wiederholt die Scheibe VOR ihr (genau: dieselbe Lage noch einmal; blind: eine
  weitere zufällige Stempelung); Erdungsklemme = ohne Lage, diese Prägung verbraucht
  die Prägung der Runde nicht (wie heute). Der SAMMLER stirbt (aus den Gewichten).

**core/**
- `CardStamping` (neu, static): die EINE Buchung eines Stempels auf einen Würfel
  (`apply(die, stamp, face, cell, turns, terms) -> {valid, faces, targets, fizzled}`),
  herausgezogen aus `GameRun._apply_stamp`; Boss-Stempel und Karte teilen sie.
- `GameRun.PRESS_SLICES := 3`, `static blind_count(charges) -> int` (= Ladungen²).
- Ein PLAN ist ein Array je Scheibe: `{uid, mode, die, face, cell, turns}` mit
  `mode` `PRESS_PRECISE`/`PRESS_BLIND` (Konstanten in GameRun), `die` = Pool-Index.
  Leere Scheiben fehlen einfach. Alle Würfel gehören zu EINEM Block `row`.
- `press_plan_error(plan, row) -> String` ("" = gültig; sonst ein Grund-Schlüssel),
  `press_preview(plan, row) -> {dice: [Kopien der Block-Würfel nach allen GENAUEN
  Scheiben in Reihenfolge], steps}` (blinde Scheiben übersprungen),
  `press_cards(plan, row, rng := null) -> {steps, free, burned, kept}`: bucht ALLES
  atomar in Scheiben-Reihenfolge; `steps` je Stempelung `{slice, uid, mode, die,
  face, cell, turns, faces, fizzled}` für die Zeremonie. Ungültig = leeres
  Dictionary, nichts gebucht. Zählt `presses_this_round` (außer mit Erdungsklemme),
  zieht Ladungen ab (genau 1, blind alle), ausgebrannte Karten verlassen
  `owned_packs`; `packs_changed`, `press_changed`, `note_pool_changed`.
- `swap_pool(a, b)` nur innerhalb eines Blocks (sonst false) — erst in Welle 3,
  zusammen mit dem Tisch.

**Stand Welle 1** (2026-12-09, gebaut): `CardStamping.apply(die, stamp, face, cell, turns,
terms)` liefert zusätzlich `touched` (jede berührte Seite, auch Spiegel-, Pfeil- und
Prisma-Ziele); `terms` = `{extra_rune_slots, pointer_add}` (`GameRun.card_stamp_terms()`,
Glasglocke und Lötkolben — der Pfeil einer Karte LÖTET mit dem Lötkolben die Augen dazu,
statt nur anzuheben). Folge im Stempel: Kanalregeln, dann Faktor und Verdoppler, dann
Spiegel/Raster/Prisma, zuletzt Pfeile; eine Rune folgt der Serienregel (Duplikat weicht
in einen freien Platz). PRISMA: das Material der getroffenen Seite samt Veredelung liegt
danach auf ihren vier Nachbarn (nackte Seite verpufft, `FIZZLE_NAKED`) — die Serienwirkung,
nur auf die getroffene Seite bezogen. SPIEGEL kopiert die Augen ohne Schild (er darf
senken; er geht nur genau). Sammler und Blaupause als Stempel-Zelle verpuffen
(`CardStamping.FIZZLE_OPERATOR`); der Sammler liegt nur noch über die Nebenwette
(`StampNet.OPERATORS`) aus — Abriß in Welle 4. Ein PLAN-Eintrag darf `slice` tragen, sonst
zählt sein Index; Grund-Schlüssel von `press_plan_error`: `row`, `empty`, `too_many`,
`slice`, `duplicate`, `unknown_card`, `no_charges`, `mode`, `blind_forbidden`,
`blueprint_nothing`, `no_stamp`, `die`, `placement`, `banned`, `spent`. Eine Blaupause
hinter einem Katalysator oder als erste Scheibe ist ein Fehler (nicht verpufft); sie
kostet nur ihre eigene Ladung. `press_cards` liefert `burned`/`kept` als uid-Listen
(`kept` = von der Zwinge gerettet, `charges` 1), je Schritt zusätzlich `targets` und
`touched`. Stempel und Ladungen würfeln mit einem NEBEN-Zufall aus dem Stand des
übergebenen rng (`Pack._side_rng`), damit geseedete Netze bis Welle 4 gleich bleiben.
Rezepte (`BossStamp.CARD_RECIPES`, je Größe): Zellen 1–2 / 2–4 / 3–5, Augen je Zelle
1–2 / 1–3 / 2–5 (`StampNet.NUMBER_VALUES`), Material-Monolith nur Kolossal 30 %; Runen
und Material eine Wirkung je Zelle. Ladungen (`Pack.CHARGE_WEIGHTS`, Gewichte für 1/2/3)
je Zellzahl: 1 → 20/35/45, 2 → 30/45/25, 3 → 45/40/15, 4 → 60/32/8, 5 → 75/22/3.
Sonderbestand und Fixinhalte Veredelung/Pointer: eine Ladung; Fixinhalte aus Material
oder Rune: Form aus so vielen Zellen, wie ihr Netz Seiten trägt (`BossStamp.filled`),
Ladungen nach Zellzahl, blind erlaubt.

**Stand Welle 2b** (2026-12-09, gebaut, noch nicht eingebaut): `PressBenchView` (ui/, Control).
Layout: `static layout(pool: Rect2, u: float, width := 0.0) -> Dictionary` (bench, bays, nets,
names, cell, strip, drum, slices, cards, switches, matrix, keys, press, toggle, area),
`place(pool, u, width := 0.0)`, `part_rect(name)`, `bay_rect(i)`, `net_rect(i)`, `name_rect(i)`,
`cell_size()`, `net_cell_rect(i, face)`, `slice_rect(k)`, `card_rect(k)`, `switch_rect(k)`,
`matrix_rect()`, `press_rect()`, `toggle_rect()`, `hit_rects() -> Array[Rect2]`,
`cell_at(pixel) -> {die, face}`, `hit_at(pixel) -> {kind, index, face}` (alles Display-Pixel).
Zustand: `set_run(run)`, `show_block(row)` (ein neuer Block löst alle Lagen), `block_row()`,
`clear()`, `lay_card(uid) -> int`, `take_card(k) -> bool`, `slice_of(uid)`, `slice_pack(k)`,
`slice_state(k)`, `active_slice()`, `activate(k)`, `set_mode(k, mode) -> bool`,
`slice_ready(k)`, `hover_cell(die_slot, face)`, `rotate(dir := 1)`, `ghost() -> {slice, die, face,
cell, turns, faces, valid, hover}`, `pin() -> bool`, `plan() -> Array`, `plan_error()`,
`error_text()`, `plan_ready()`, `switch_text(k)`, `set_toggle(on)`, `showing_result()`,
`shown_dice()`, `changed_faces(slot)`. Zeremonie: `request_press() -> bool` (merkt den Stand und
die Stempel je Scheibe, meldet `press_requested`), `play_steps(steps, done := Callable())`,
`skip()`, `ceremony_running()`, `ceremony_progress() -> Vector2i`, `static ceremony_time(steps)`
(genau 0,22 s, blind höchstens 0,3 s und zusammen ≤ 5 s, Nachlauf 0,3 s). `play_steps` leert die
Scheiben (die Karten sind verbraucht). Eingabe: `click(pixel)` bzw. `_gui_input` (links:
anheften/Scheibe/Schalter/PRÄGEN/Umschalter, während der Zeremonie springt jeder Klick ans Ende;
rechts auf Scheibe oder Schalter: Karte zurück; Rad: drehen). Signale `plan_changed`,
`press_requested`, `card_returned(uid)`, `slice_activated(k)`, `toggle_changed(on)`.
Lücke: `BlockSummaryView` vergleicht nur EINEN Würfel (Wahl + Kandidat); bei ERGEBNIS zeigt die
Matrix den Stand nach der Vorschau, ohne „vorher → nachher“ je Spalte.

**Stand Welle 2a** (2026-12-09, Karten-Fläche gebaut): die Fläche einer Karte zeigt ihren STEMPEL
mittig im 4 × 3-Feld (Umriß-Mitte = Feld-Mitte, EINE Zellgröße für alle Formen, Backung `CELL`
34 px, Feld 146,2 × 108,8 px wie das alte Kreuz) und unten rechts die Ladungen als Punkte
(gefüllt = übrig, Ring = verbraucht, `charges_max` Punkte auf einer dunklen Leiste). Katalysator
und Blaupause behalten ihr Zeichen als einzelne Zelle mit einer Ladung. EINE Layout-Quelle für
Backung und 2D: `StampShapeView` (ui/): `face_of(pack)`, `face_from(stamp, charges,
charges_max)`, `blank_face()`, `cell_count`, `entry`, `has_operator`, `field_size(cell)`,
`cell_rects(face, area)`, `pip_rects(total, area)`, `cell_at(face, area, point)`,
`upright_cell_at(face, share)`, `cell_hint(cell)`, `build(face, cell, accent, dim)`,
`build_upright(…)`, `pip_marks`, `filled_pips`. `StampNetOven`: `face_texture(face, accent,
carrier)`, `bake_face(face, accent, carrier, dim)`, `dress_face`, `face_signature` (enthält
Ladungen und jede Zelle). `DataCellView`: `setup(sort, tier, net, blank, pack = null)`,
`set_pack(pack) -> bool` (backt nur beim Wechsel neu, z. B. nach einer verbrauchten Ladung),
`stamped()`, `card_face()`, `stamp_cell_at(camera, screen)`, `cell_hint_at(camera, screen)`;
`net_face_at` liefert auf einer gestempelten Karte −1. Texte: `Pack.net_line` = `stamp_line`
(Katalysator: Wirkung · Ladung), `Pack.charge_text`, Schwarzmarkt-Fach „Wirkung · n Zellen ·
Ladungen“, die Paket-Auskunft nennt „Zelle n“. Umgestellt: Paket-Auswahl (2D samt Chip-Fenstern
und Zell-Hinweis), Schwarzmarkt-Fach, Wett-Gewinne (`BetCardStack`, `BetRewardBody`), vorderste
Karte im Karten-Paket. NICHT umgestellt (Grenze der Welle): alle `scene_root`-Aufrufe von
`DataCellView.setup` (Magazin, Walze, Wurf, Öffnung) reichen kein Paket — sie zeigen weiter das
alte Kreuz (Rückfall, solange ein Netz mitkommt; ohne Netz eine leere Fläche); Welle 3 reicht
`pack` bzw. ruft `set_pack` nach jeder Ladungs-Änderung und fragt `cell_hint_at` statt
`net_face_at` + `StampNet.cell_hint`. Werkstatt (`workshop_view.gd`) unberührt. Sichtprobe
`tools/godot_card_face_probe.gd` → `E:/Generated Images/Fumble/karten_flaeche_spiel_2026-12-09/`.

## 10 · Stand und Offenes

Welle 4 (2026-12-09) hat die alte Serie abgerissen: `SeriesResolver` (die Verpuffer und
`round_to_digit` wohnen in `CardStamping`), `apply_series`/`resolve_series`/`series_press_allowed`,
`series_terms`/`catalyst_terms`, Scheiben-Kauf (`drum_slots`, `START_DRUM_SLOTS`, `SERIES_SLOT_CAP`,
`buy_drum_slot`, `series_slots`; es gilt `GameRun.PRESS_SLICES` 3), `Pack.stamp_net`, das
Sechs-Seiten-Netz in `StampNet` (dort leben nur noch die Zell-Sorten, Bauer, `cell_hint`, `kind_of`),
der Neben-Zufall `Pack._side_rng`, die Verdichtung (`compress`, `compressed_card`, `is_compressed`)
und der SAMMLER ganz (kein Operator, keine Lexikon-Zeile; die Nebenwette „Sammler“ ist etwas anderes
und bleibt). `CardPack.content_key` vergleicht den Stempel. In der Block-Ansicht des Hubs sind
Kandidat, Tausch-Netz und `PICK_HINT` fort. Die Prägebank trägt unten eine HINWEIS-ZEILE
(`PressBenchView.set_hint`, `next_step_text`, `net_hint_at`; geschrieben je Bild von
`scene_root._write_press_bench_hint`: Karte unter dem Zeiger mit `Pack.stamp_line` bzw. ihrer
Stempel-Zelle, sonst die Netz-Zelle der Bank, sonst der nächste Schritt). Der Geist liest in der
Weitsicht deutlicher (Zellen in der Scheibenfarbe gefüllt, Saum stärker). Der Kristall zeigt unter
einem Stempel keine Kreuz-Platte mehr (`DataCellView._sync_cross_plates`). Gemessen (1280 × 720):
Bank samt Streifen 1691,4 × 813,2 Display-px, Netz-Zelle 71,7 Display-px = 47,1 Bildschirm-px an
der Werkstatt-Weitsicht, 30,6 in der Übersicht.

Offen bzw. bewußt so gelassen:
- **Blind mit EINER Ladung** ist erlaubt: eine Stempelung an zufälliger Stelle, also schlechter
  als genau. Ob das so bleibt, entscheidet der Spieler.
- **Sonderkarten**: Verdoppler ist ein Punkt mit Faktor ×2 (kein Operator mehr), Spiegel, Raster
  und Prisma sind Operator-Zellen, Blaupause hat keinen Stempel und wiederholt die Scheibe vor ihr,
  Erdungsklemme läßt die Prägung der Runde stehen. Veredelung und Pointer des Schwarzmarkts sind
  immer ein PUNKT mit einer Ladung — ihre Güte („auf n Seiten“) ändert nur Preis und Text, nicht
  die Form. Das ist eine Lücke, kein Entscheid.
- **Zwinge**: rettet mit ihrer Chance die LETZTE Ladung (`kept`, die Karte bleibt mit 1 Ladung).
- **Die SCHALE** (Ausgabefach) steht rechts neben der Bank, oben bündig mit dem Vorrat
  (`scene_root._fach_spot_px`, eine `STREET_GAP` hinter der Bank).
- **Keine Inspektion des einzelnen Würfels** mehr: mit Podest und Einzelwahl ist der Doppelklick
  auf den gewählten Würfel gestorben; einen neuen Ort hat sie nicht.
- **Energie** verliert mit dem Scheiben-Kauf eine Ausgabe; ein Ersatz ist nicht gebaut.
- **Balance**: der Simulator prägt über `press_cards` (zufall blind, gierig genau); ein Kurzlauf
  (24 Seeds) ist in `docs/plan_balance_simulator.md` notiert. Nicht nachgeeicht.
