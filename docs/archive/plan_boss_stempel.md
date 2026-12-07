# Plan: Die STEMPEL — der Lohn eines Deals wird aufs Würfelnetz GELEGT

Spieler-Entscheid 2026-12-01. Baut auf `docs/archive/plan_boss_wuerfel.md` auf und ersetzt
dort die EINE fertige Seite je Deal (`CARD_FACE`, `FACE_RECIPES`, „Deal k prägt
Seite k“, „n / 6 geprägt“). Block, Risiko-Stufen, Malus je Karte, Werbegeschenk,
Seele durch die Boss-Kondition und die Prämie bleiben.

## Regel

- **Der Rohwürfel beginnt mit 1 auf jeder Seite**, ohne Material, Rune und Seele.
- **Jeder Deal der Runden 1–5 trägt einen STEMPEL**: eine FORM aus 1–4 Zellen, und
  jede Zelle trägt GENAU EINE Wirkung — dieselben Zell-Sorten wie im Prägenetz
  (`StampNet`): Augen „+n“, ein Material, eine Rune, eine Veredelung. Die Karte
  zeigt Form und Zellen offen. Beispiel: eine Linie aus drei Zellen +3 / +5 / +2.
- **Die Formen** (ein Katalog, jede paßt mindestens einmal aufs Kreuz des Netzes):
  Punkt (1), Paar (2), Linie 3, Winkel 3, T-Stück 4, Linie 4.
- **Was die Stufe hergibt** (Tabelle `STAMP_RECIPES`, vorläufig; Augen im Rahmen der
  Fortschrittsstufe über `DiceOffer.tier_face_factor`):

  | Stufe | Zellen | Augen gesamt (Stufe 1) | Sonder-Zellen |
  |---|---|---|---|
  | Standard | 1–2 | 3–5 | keine |
  | Risiko | 2–3 | 7–10 | eine mit 50 % (Material) |
  | Knebel | 3–4 | 12–16 | eine sicher, eine zweite mit 50 % (Material, Rune, Veredelung) |

  Eine Sonder-Zelle ersetzt eine Augen-Zelle; die Augen verteilen sich auf den Rest.
- **Unterschrift**: der Stempel ist mit der Unterschrift GEWONNEN (gebucht in
  `pending_stamps`), aber noch nicht gelegt. Nichts daran ist bedingt.
- **Gelegt wird NACH der Runde, am Hub**: nach „Kassieren“ schlägt der Hub die Seite
  STEMPEL SETZEN auf — groß das Netz des Boss-Würfels, daneben der Stempel. Erst
  wenn er liegt, öffnet der Laden. Die Seite ist ein Halt wie der Kassieren-Halt
  (Schleife mit Phasen-Wache, nie ein nacktes Signal-await).
- **Legen**: der Stempel wird als Ganzes auf das FLACHE Netz gelegt — verschoben
  und in Vierteldrehungen gedreht, nicht gespiegelt; jede seiner Zellen muß auf
  einer Netz-Zelle liegen. Das Netz ist flach gemeint: Nachbarn über die
  Würfelkante hinweg zählen nicht.
- **Wirkung beim Legen** (dieselben Kanalregeln wie in der Serienschaltung, über
  die Schreibwege des Würfels): Augen ADDIEREN auf die Seite; ein Material
  übermalt das vorige, dasselbe Material zum zweiten Mal veredelt; eine Rune nimmt
  den Platz der Seite; eine Veredelung braucht ein Material und verpufft sonst
  (die Vorschau sagt es vorher). Stempel dürfen übereinander liegen — fünf Stempel
  auf sechs Seiten: bündeln oder verteilen ist die Entscheidung, und die
  Kombinationsziffer (Wert % 10) entscheidet mit.
- **Boss-Runde**: die drei Boss-Konditionen tragen nur noch je eine SEELE (drei
  verschiedene, garantiert) und KEINEN Stempel; die Seele sitzt mit der
  Unterschrift. Die Prämie nach dem Boss läuft wie heute.
- Buchung vor dem Licht: `GameRun` bucht Gewinn und Lage, die Ansicht zeigt.

## Daten (data/)

- `BossStamp` (Resource): `cells: Array[Dictionary]` aus `{at: Vector2i, cell:
  Dictionary}` (`cell` = eine `StampNet`-Zelle: `KIND_VALUE`/`KIND_MATERIAL`/
  `KIND_RUNE`/`KIND_DOPE`), `shape_id`, `tier`. Katalog `SHAPES` (id → Zell-Versätze),
  `rotated(turns)`, `roll(tier, frame_factor, rng)` nach `STAMP_RECIPES`, Material-
  und Runen-Wahl mit den Gewichten der Prägenetze.
- `BossStamp.NET_CELLS`: das Kreuz des Würfelnetzes als Gitterplätze je Seite — der
  Spiegel von `DieNetView.cell_position`; ein Test hält beide gleich (Muster
  `CLUSTER_COLUMNS`).
- `placements(stamp)`: alle gültigen Lagen `{anchor: Vector2i, turns: int,
  faces: Array[int]}` (je Stempel-Zelle die getroffene Seite). Ein Test verlangt für
  JEDE Form mindestens eine Lage.

## GameRun (core/)

- Weg: `CARD_FACE`, `FACE_RECIPES`, `_roll_card_face`, `_stamp_boss_face`,
  `boss_die_stamped`, `boss_faces_stamped`, `next_boss_face`, die sechste Seite der
  Boss-Karten, `BOSS_FACE_TIER`; die Ziffern-Regel der Auslage.
- `_new_boss_die()`: sechs Seiten mit 1.
- Karte: `CARD_STAMP` (BossStamp) statt `CARD_FACE`; Boss-Karten nur `CARD_SOUL`.
- `pending_stamps: Array[BossStamp]`, Signal `stamps_changed`. `take_route` legt den
  Stempel dort ab (Boss-Karte: Seele sofort).
- `stamp_preview(index, anchor, turns) -> Dictionary` (Seiten danach samt
  `fizzled`), `place_stamp(index, anchor, turns) -> bool` (prüft die Lage, bucht,
  nimmt den Stempel aus der Liste, meldet `boss_die_changed`).
- `grant_stress_reward`: liegt wider Erwarten noch ein Stempel (nur Test oder
  harter Abbruch), wird er auf seine erste gültige Lage gebucht — keiner verfällt.
  Derselbe Rückfall im Laufwechsel entfällt (neuer Lauf, neuer Rohling).
- Ansichtsdaten: `route_view_state()` je Karte `stamp` = `{cells: [{at, kind,
  value, material, rune}], size}`; `boss_die_state()` = `{faces: [{value, material,
  doped, rune}], soul, sum}`; `stamp_view_state()` = wartende Stempel samt ihren
  gültigen Lagen.

## Ansicht (ui/)

- **Deal-Karte** (`RouteChoiceView`): statt der Würfelseite die FORM als kleines
  Zell-Gitter — Augen-Zelle „+3“ in der Würfel-Schrift, Material-Zelle als echte
  Material-Seite (`FaceCardView.face_texture`), Rune mit ihrem Zeichen, Veredelung
  mit der Plakette der Netze. Darunter eine Zeile „3 Zellen · +10 Augen · Rubin“.
- **`StampPlaceView`** (neue Hub-Seite): links das Netz des Boss-Würfels in großer
  Zelle, rechts der Stempel in derselben Zellgröße und der Knopf „Drehen“ (ein
  Klick auf den Stempel dreht ebenso). Der Zeiger über dem Netz zeigt die nächste
  gültige Lage als GEIST: neue Augen grün (`DieFaceDisplay.PREVIEW_NUMBER_COLOR`,
  wie die Vorschau der Werkstatt), Material und Rune schon im neuen Zustand, eine
  verpuffende Zelle grau mit Grund. Ein Klick legt. Liegen mehrere Stempel (nur
  nach einem Abbruch möglich), kommen sie nacheinander. Kopfzeile „Stempel setzen“.
  Meldet `stamp_placed(index, anchor, turns)`; gebucht wird in scene_root über
  `GameRun.place_stamp`.
- **`BossDieView`** (Hub-Startseite): zeigt alle sechs Seiten als Zellen (keine
  gestrichelten Leerplätze mehr), darunter „Summe 14“ und die Seele. Eine frisch
  belegte Zelle blitzt weiter (`flash_face`).
- `BlockStripView` unverändert.

## scene_root

- `_on_round_complete`: nach dem Kassieren und VOR `phase = SHOP` der Halt
  „Stempel setzen“, falls `pending_stamps` nicht leer ist (Seite aufschlagen,
  Schleife mit Phasen-Wache, Seite ausblenden). Die Boss-Runde hat keinen.
- `_on_stamp_placed` → `run.place_stamp`; danach blitzen die getroffenen Zellen.
- Der Komet Grube → Hub nach der Unterschrift bleibt (er meldet den Gewinn),
  blitzt aber keine Zelle mehr.
- Laufwechsel: die Seite schließt hart, `pending_stamps` ist mit dem Lauf fort.
- Danach einmal kopflos booten.

## Tests

- `test/unit/test_boss_stamp.gd`: Katalog (jede Form hat eine Lage), Drehung,
  Netz-Spiegel gegen `DieNetView`, Wurf je Stufe über viele Würfe (Zellzahl,
  Augen-Summe, Sonder-Zellen), nie eine Lage außerhalb des Kreuzes.
- `test/unit/test_boss_die.gd`: Rohling mit sechs Einsen; Unterschrift legt den
  Stempel in `pending_stamps` und ändert den Würfel NICHT; `place_stamp` bucht
  genau die Vorschau; Augen addieren, Material übermalt, zweimal dasselbe
  veredelt, Veredelung ohne Material verpufft; ungültige Lage bucht nichts;
  Boss-Karte setzt nur die Seele; Prämie = der gelegte Würfel; kopfloser Lauf über
  drei Blöcke.
- `test/integration/test_stamp_place_view.gd`, `test_route_choice_view.gd`,
  `test_boss_die_view.gd` angepaßt.

## Doku

Der Punkt „Der BOSS-WÜRFEL“ in der Wurzel-`CLAUDE.md` und die Absätze in
`scripts/core/CLAUDE.md`, `scripts/ui/CLAUDE.md`, `scripts/data/CLAUDE.md`.
Probe: `tools/godot_boss_stamp_probe.gd` →
`E:/Generated Images/Fumble/boss_stempel_2026-12-01/` (Deal-Karten, Setz-Seite mit
Geist, Hub-Netz).

## Aufwand

Eine echte Welle (data, GameRun, drei Ansichten, eine neue Hub-Seite, der Halt in
scene_root, Tests, Doku): Opus-Agent mit diesem Plan, NACH der Lösch-Welle der
Bonus-Klauseln (dieselben Dateien). Lauf-Regeln im Brief wie immer.

## OFFEN

- Legen über die Würfelkante hinweg (echte Nachbarschaft statt flachem Netz).
- Spiegeln erlauben.
- Balance von `STAMP_RECIPES`; größere Formen ab höherer Fortschrittsstufe.
- Der Rohwürfel als KÖRPER, auf den der Stempel sichtbar niedergeht.
- Ein zweiter Würfel für einen Block aus lauter harten Deals.

## Umgesetzt am 2026-12-01

Abweichungen vom Plan:

- `placements()` ist eine Methode des Stempels (`stamp.placements()`), keine statische
  Funktion; eine Lage gilt je Drehung genau einmal (Zelle 0 sitzt auf einer Netz-Zelle).
- `boss_die_changed` trägt jetzt die Liste der getroffenen Seiten (`Array[int]`, leer =
  neuer Rohling oder nur die Seele); scene_root läßt genau diese Zellen blitzen.
- `block_log` merkt nur noch `{tier}`, `block_strip_state` trägt statt `boss_stamped` die
  Augensumme `boss_sum`; die Auskunft der Ansicht WERTE nennt „Summe n“.
- Der Stempel auf der Deal-Karte steht über der vollen Kartenbreite (unter dem Kopf), nicht
  in der linken Spalte - dort waren die Zellen einer Linie 4 nur ~2,5 u groß. Die linke
  Spalte trägt nur noch die Seele der Boss-Karten.
- `StampPlaceView` liest `GameRun` direkt (`stamp_view_state`, `stamp_preview` - beides
  bucht nichts), wie `WorkshopView` die Vorschau der Serie; gebucht wird in scene_root.
  Seine Zell-Bausteine (`stamp_grid`, `stamp_cell`, `fit_side`) liest auch die Deal-Karte.
- Ein Material auf einer Seite, deren Einbrand-Rune das Übermalen sperrt, verpufft mit
  `FIZZLE_BURNED` (die Serien-Regel); sonst verpufft nur die Veredelung (nackt oder schon
  veredelt).
- Ohne Hub-Seite (2D-Rückfall) legt `place_pending_stamps()` jeden Stempel auf seine erste
  gültige Lage.
- `TableScreen.boss_face_comet` heißt `boss_stamp_comet`.

Nachtrag: auf der Setz-Seite liegt der Stempel kleiner neben dem Netz (`StampPlaceView.STAMP_SCALE` 0,6), das Netz bekommt dafür die Seite (Zelle 138,9 statt 106,9 Display-px).
