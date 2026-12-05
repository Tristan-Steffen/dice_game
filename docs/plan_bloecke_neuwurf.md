# Plan: BLÖCKE zu sechs, NEUWURF derselben Würfel, ANSAGE am Chip (2026-12-04)

Spieler-Entscheid nach dem Spielfluß-Audit. Drei Änderungen, die zusammengehören:

1. **Der Vorrat sind feste BLÖCKE zu sechs.** Pool-Index i liegt in Block i / 6; ein Block ist
   eine Hand. Zusammensetzung und Reihenfolge bleiben über Runden stehen, bis der Spieler sie
   ändert.
2. **Ein Neuwurf wirft DIESELBEN Würfel neu** (die nicht gehaltenen des Blocks). Nachgezogen
   wird nie. Ohne Verbesserung ist es ein Fumble, und der Block wertet nicht.
3. **Verbesserung heißt: ranghöhere Kombination ODER mehr Punkte.** Vor dem Neuwurf zeigen die
   Kombinations-Chips, was zählt; ein Klick auf einen möglichen Chip sagt ihn an.

## 0. Was heute steht (gelesen, nicht geraten)

- `RoundEngine.throw(keep)` / `scene_root._on_throw_button_pressed`: beim Neuwurf ZIEHT jeder
  nicht gehaltene Slot einen neuen Würfel (`_draw_one`, `next_draw_index`), der alte geht in die
  Ablage (`_discard_kind`). Ein Neuwurf kostet also Stapel, und eine Runde hat darum weniger als
  fünf Hände.
- `DiceScoring.is_strictly_better` vergleicht nur den RANG (`hand_rank`), Punkte nie.
- Die Hand bilden NUR die ausgewählten Würfel (`scene_root._scoring_slots` → `best_hand` über
  die Auswahl). Eine rangniedrigere Kombination ist also heute schon spielbar, indem man Würfel
  abwählt — nur sagt das nichts im Spiel. Die Auswahl ist zugleich „gehalten beim Neuwurf“.
- `DiceTrayView` des Vorrats: `rows` 5 × `columns` 6, der Träger rückt reihenweise vor
  (`_sync_carrier_shift`), `PoolFeederSled` hat je Reihe eine Lamelle, `PoolFeederFrame` je Reihe
  eine Lampe (NÄCHSTER / DA). Die Reihe IST schon fast der Block.
- Rundenende: `_reorder_pool_from_pit` → `GameRun.reorder_pool_full([Rest][Kurzarbeit][Ablage])`,
  jede Ablage-Reihe einmal gemischt (`DiceTrayView.shuffle_row`). Das zerstört jede Ordnung.
- Umsortieren: `GameRun.reorder_pool(from, to)` nimmt EINEN Würfel heraus und schiebt alles
  dazwischen um einen Platz (zwei Aufrufer: `scene_root` 6403 Raster, 11187 Tray-Zug). Über
  Blockgrenzen verschöbe das jeden Block dazwischen.
- `GameRun.playable_pool()` läßt den Labor-Würfel aus und rückt auf — die Blöcke verrutschten.
- `RoundEngine` spiegelt `scene_root` (Regel aus `scripts/core/CLAUDE.md`): jede Änderung an
  der Hand wird in BEIDEN gemacht, samt Tabelle in `docs/plan_balance_simulator.md`.

## 1. Die neuen Regeln (verbindlich)

### 1a. Blöcke
- `GameRun.BLOCK_SIZE` 6 (= `HAND_SIZE`), `block_of(pool_index)`, `block_count()`,
  `block_dice(b)` (die spielbaren Würfel des Blocks in Sitz-Ordnung).
- Der Stapel der Runde ist die Liste der Blöcke in Pool-Ordnung. Hand k spielt Block k.
  Ein Würfel im LABOR läßt seinen Sitz leer: sein Block hat fünf Würfel, kein anderer rückt nach.
  KURZARBEIT legt den LETZTEN Block still (statt „die letzten 6 Würfel“ — dasselbe, solange
  kein Labor-Würfel fehlt).
- **Die Pool-Ordnung ändert sich durch das Spielen nie.** `_reorder_pool_from_pit`, der Aufruf
  von `reorder_pool_full` am Rundenende und `DiceTrayView.shuffle_row` sterben. Nach der Runde
  steht jeder Würfel wieder auf seinem Sitz.
- Die Runde hat höchstens `block_count()` Hände (5). Rundenende wie bisher: volle Überladung,
  Hand-Deckel (All in), kein Block mehr.

### 1b. Neuwurf
- Erster Wurf: alle Würfel des Blocks. Neuwurf: die nicht gehaltenen Würfel DESSELBEN Blocks
  rollen neu; kein Ziehen, keine Ablage während der Hand. Beliebig oft — die Latte steigt mit
  jedem gelungenen Neuwurf von selbst.
- Ende der Hand (Nehmen ODER Fumble): der ganze Block geht in die Ablage, mit der zuletzt
  liegenden Seite je Würfel. `discarded`/`discarded_faces` wachsen also nur noch blockweise.
- Übrige Würfel (`unused_dice`): ungespielte Blöcke plus die liegende Grube, wie bisher.
- `REASON_DEAD` entfällt: ein Block ohne Kombination darf neu geworfen werden, jede Kombination
  ist dann eine Verbesserung; bleibt es bei keiner, ist es der normale Fumble.

### 1c. Verbesserung
- Neu `DiceScoring.hand_options(dice, charms, first_hand, materials, parts, ctx)` → je
  zutreffender, nicht gedrosselter Kategorie `{key, rank, score, participating}`. `best_hand`
  bleibt „ranghöchste zuerst“ und liest daraus.
- `is_strictly_better` wird: neue beste Hand wertet > 0 UND (`rank` der ranghöchsten neuen
  Option < der alten ODER höchster `score` der neuen Optionen > höchster der alten). Verglichen
  werden wie bisher ALLE liegenden Würfel vor und nach dem Wurf, die alte Seite mit ihrem
  `old_ctx` (die `pre_reroll_*`-Schnappschüsse bleiben, sie hängen an der oberen Seite).
- Die Punkte sind die der Vorschau (`score_category`, Module und Charms eingeschlossen) — die
  Zahl, die der Spieler sieht, ist die Latte.

### 1d. Ansage
- Nach jedem Wurf meldet `scene_root` je Chip seinen Zustand aus `hand_options` der liegenden
  Würfel: MÖGLICH (liegt, samt Punkten) / BESTE (die gewählte) / aus.
- Solange eine Hand liegt und ein Neuwurf erlaubt ist, tragen alle Chips mit HÖHEREM Rang als die
  beste liegende die Marke ZIEL („zählt als Verbesserung“), und die Wertungs-Anzeige nennt die
  zweite Bedingung: „oder mehr als N Punkte“ (N = höchster Score der liegenden Optionen).
- **Klick auf einen MÖGLICHEN Chip sagt ihn an**: die Auswahl wird auf `participating` dieser
  Option gesetzt (derselbe Schreibweg wie `_auto_select_best_combo`). Das ist nur ein bequemer
  Weg zu dem, was Abwählen schon kann — keine neue Wertungsregel. Der Klick gilt an Gruben- und
  Kombinationen-Station; an der Kombinationen-Station behalten Steckplätze ihren Vorrang.
- Neue Zustände am `ComboChipView`: `set_option(state, score)` (ein Schreiber, Endzustand
  zuerst). Farben: MÖGLICH Basis-Cyan gedimmt, BESTE Gold, ZIEL ein schmaler grüner Saum
  (`PREVIEW_NUMBER_COLOR` — Grün heißt überall „noch nicht da“).

### 1e. Sortieren
- Neu `GameRun.swap_pool(a, b)`: zwei Würfel TAUSCHEN die Plätze (Instanzen wandern, Inhalte
  bleiben — dieselbe Identitäts-Regel wie `reorder_pool`), Labor-Sitze sind tabu, EIN
  `pool_changed`. Beide Aufrufer von `reorder_pool` (Tray-Zug, Raster-Zug) rufen ab jetzt
  `swap_pool`; die Geister-Animation zeigt zwei Würfel statt einer rutschenden Reihe.
  `reorder_pool` und `_order_around` sterben, wenn kein Aufrufer bleibt.
- Neu `GameRun.swap_blocks(a, b)`: zwei ganze Blöcke tauschen die Plätze (Spielreihenfolge —
  erste Hand, letzter Block). Geste: Zug an der Reihen-Lampe des `PoolFeederFrame` auf eine
  andere Reihe. Gleiches Bearbeitungs-Fenster wie das Umsortieren (`_dice_editing_locked()`).
- Neuzugänge (Zwang, Paket-Zuordnung) schreiben weiter per `become` in ihren Sitz und bleiben
  damit in ihrem Block.

## 2. Inhalte, die mitziehen müssen

| Inhalt | heute | neu |
|---|---|---|
| Bodensatz („Letzte 6 Würfel des Nachziehstapels“, `_late_slots`, `slot_draw_positions`) | Zugposition je Slot | „Letzter Block: +4 Mult“ — alle Slots, wenn der letzte Block liegt; `slot_draw_positions` stirbt |
| „Nachziehstapel leer: Krit ×5“ | `remaining_in_pool() == 0` | unverändert wahr im letzten Block; Text „Letzter Block“ |
| Phönix / „Erste Hand geht unter den Stapel“ (`round_pool.append_array(active)`) | Würfel hinten an | der BLOCK wird für diese Runde hinten angehängt (eine sechste Hand), der Pool bleibt unberührt |
| Flickenteppich (`_keep_highest_die_and_continue`) | höchster bleibt, fünf neue ziehen | höchster bleibt, die übrigen fünf DESSELBEN Blocks rollen neu; die Bedingung `remaining_in_pool() > 0` fällt |
| Anker („Erster Neuwurf kann nicht fumblen“), Löschgas | unverändert | unverändert, aber stärker — Balance |
| Roter Knopf (`full_reroll_stacks`), Pendel (`pendulum_acc`) | je Neuwurf | unverändert, aber Neuwürfe kosten keinen Stapel mehr — Balance |
| Fuchsfeuer, Radioteleskop, Quintessenz-Charm, „+4 Mult je Essenz-Würfel in der Ablage“ | Ablage wächst je Neuwurf | wächst nur noch je Hand um einen Block; Texte stimmen weiter |
| Glückszahl („Abgelegter Würfel mit ihr oben: +$4“) | je ersetztem Würfel | am Hand-Ende über den ganzen Block |
| Knallgas, Sparprämie, „je übrigem Würfel“-Klauseln, Material-Karten-Charm | Stapelrest | ungespielte Blöcke; unverändert |
| Kurzarbeit | letzte 6 Würfel | letzter Block |
| Nebenwetten mit Würfel-/Hand-Zählern (`side_bet_stats`, Steuer je Würfel) | zählen gezogene Würfel | prüfen: „je Würfel“ zählt jetzt je Block-Würfel, Neuwürfe ziehen nichts mehr |

Jeder Text mit „Nachziehstapel“ oder „gezogen“ wird auf „Block“ umgeschrieben
(`scripts/data/charm.gd`, `essence.gd`, Lexikon). UI-Wort: **Block** (Code `block`).

## 3. Wellen

Jede Welle ist für sich lauffähig und testbar. Lauf-Regeln für jeden Agenten: nur `-gselect`
auf dem angefaßten Skript, die volle Suite EINMAL am Ende, jeder Godot-Start im Vordergrund mit
`--quit-after` und Bash-`timeout`, nie `run_in_background`; nach Änderungen an `scene_root.gd`
ein Boot (`--quit-after 200`).

### Welle 1 — core/ (keine Nodes)
- `GameRun`: `BLOCK_SIZE`, `block_of`, `block_count`, `block_dice`, `round_blocks()` (ersetzt
  `playable_pool()` als Stapel-Quelle; `playable_pool` bleibt für Aufrufer, die nur zählen),
  `swap_pool`, `swap_blocks`; `short_time_cut` in Blöcken.
- `DiceScoring`: `hand_options`, neues `is_strictly_better`; `best_hand` liest `hand_options`
  (Ergebnis byteweise wie bisher — Test).
- `RoundEngine`: Stapel = Blöcke, `throw(keep)` ohne Ziehen im Neuwurf, Hand-Ende legt den
  Block ab, `REASON_DEAD` fort, Flickenteppich/Phönix/Bodensatz nach Tabelle,
  `pool_order_after_round` stirbt.
- Tests: `test/unit/test_blocks.gd` (Blockbildung, Labor-Lücke, Kurzarbeit, `swap_pool`,
  `swap_blocks`, Pool-Ordnung nach einer ganzen Runde unverändert), `test_hand_options.gd`
  (Paar 2er → Paar 6er ist KEIN Fumble mehr; Dreierpasch → Paar mit mehr Punkten ist keiner;
  gleicher Rang und gleiche Punkte ist einer; Drossel), bestehende Farkle-Tests umschreiben.
- Danach den Balance-Simulator laufen lassen (`docs/plan_balance_simulator.md`) und die Zahlen
  vorher/nachher in diesen Plan schreiben: Hände je Runde, Fumble-Quote, Rundenschnitt gegen
  den Blind in Runde 1, 6, 12. Erwartet: deutlich mehr Punkte (fünf volle Hände, sichere
  Neuwürfe). Ob Blind-Start oder Wachstum nachziehen, entscheidet der Spieler an den Zahlen.

### Welle 2 — der Tisch spielt die neue Hand (`scene_root`)
- `_on_throw_button_pressed`: Neuwurf wirft die nicht gehaltenen Körper der Grube neu, statt sie
  zu schlucken und aus der Warteschlange zu ersetzen. Die Warteschlange zeigt immer den
  NÄCHSTEN Block; sie rückt nur am Hand-Ende.
- Hand-Ende: EIN Schluck für den ganzen Block (`_swallow_dice`), die Ablage-Reihe erscheint
  ungemischt; Rundenende ohne `_reorder_pool_from_pit` — der Träger steigt mit der alten Ordnung.
- `_on_farkle`, `_apply_short_time`, `_drawn_carrier_seats`, `_start_new_hand` nach Welle 1;
  Rückblick (`RoundLog`) schreibt keine Zug-Positionen mehr.
- Prüfen statt raten: Trägerschub, `_sync_pool_feeder` (NÄCHSTER = erster Sitz des nächsten
  Blocks), Labor-Sitz im Block, Paket-Zuordnung, Zwang.
- Boot plus eine Sichtprobe: eine Runde mit zwei Neuwürfen und einem Fumble.

### Welle 3 — Ansage und Sortieren (Bedienung)
- `ComboChipView.set_option`, der Abgleich `scene_root._sync_combo_options` (je Bild, aus
  `hand_options`; stumm während der Wertung), Chip-Klick als Ansage, die Zeile „oder mehr als
  N Punkte“ in der Wertungs-Anzeige.
- Tray-Zug und Raster-Zug auf `swap_pool`; Block-Tausch an der Reihen-Lampe; im Raster eine
  sichtbare Fuge zwischen den Blöcken und die Blocknummer am Reihenanfang.
- Ein neuer benannter Fall für *Sichtbar heißt bedienbar* in der Wurzel-CLAUDE.md (Chip-Klick
  von der Gruben-Station).
- Tests: `test_combo_chip_view` (Zustände), Integration für Tausch und Ansage.

### Welle 4 — die Block-SCHALEN als Körper (eigene Entwurfs-Runde)
Der Vorrat soll lesen wie fünf kleine Schalen zu sechs, von denen der Spieler eine aufnimmt.
Mechanisch steht das nach Welle 2 schon (Lamelle = Block). Form und Aufnahme-Geste gehen den
üblichen Weg: Blender-Entwürfe (`tools/blender_pool_variants.py` erweitern), Spieler-Wahl, dann
`PoolFeederSled`. Nicht Teil der Wellen 1–3.

#### Entwürfe (2026-12-05) — Spieler-Wahl: S2 · REITER
Skript `tools/blender_pool_block_variants.py` (eigene Datei, baut auf Rahmen F1 und Riegel R4
des Spiels), Bilder `E:/Generated Images/Fumble/vorrat_block_schalen_2026-12-05/`
(`s<n>_laden`, `_tausch`, `_runde`, `_oben`, `vergleich`).
- **S1 · GRIFFBÜGEL**: Stahl-Lamellen wie heute, je Reihe links und rechts ein Bügelgriff auf
  dem Rahmen mit Lampe darunter, Messing-Fugen zwischen den Reihen.
- **S2 · REITER**: Lack-Schalen mit Messing-Lippen an beiden Langseiten, links je Reihe ein
  Leuchtfenster mit der Blocknummer (= Spielreihenfolge), rechts die Reihen-Lampe.
- **S3 · LICHTKANTE**: Lack-Schalen mit durchgehender Lichtkante vorn im Zustand des Blocks
  (wie Walze und Magazin), Rändelknöpfe als Griff, Nummer als Druck.
- Allen gemeinsam die GESTE: die gegriffene Schale hebt samt Würfeln und Riegeln ab (gold),
  ihr Platz steht leer, die Zielreihe leuchtet; losgelassen tauschen beide.
- Befund: zwischen den Reihen bleiben 0,18 Welt, seitlich 0,45 — die Schale liest fast nur
  über das ABHEBEN, nicht über ihre Form. Die Lichtkante von S3 verdecken die Würfel der
  Reihe davor (sichtbar nur vorn und hinter leeren Reihen).

#### Gebaut (2026-12-05): S2 · REITER
- `PoolFeederSled`: die Lamelle ist Klavierlack (`MagazinTrayDress.lacquer()`), ihre Lippen
  Messing (`LIP_TOP` 0,15). Je Schale eine Lage gegen ihren Sitz (`row_pose(row)`: x längs der
  Reihen, y Hub). `carry(row, over, hard)` ist der EINE Schreiber des Griffs: die gegriffene
  steigt auf `CARRY_HEIGHT` 2,2 (über jeder sitzenden Reihe, Würfel bis 2,014) und fährt dann
  quer über die Zielreihe; heim erst quer, dann hinab. `swap_rows(a, b, hard)` spielt den Tausch
  NACH der Buchung als Kran (`swap_poses(t, …)` rein, `SWAP_TIME` 0,72 s): die gegriffene steigt
  auf `OVER_HEIGHT` 4,4, die verdrängte hebt sich auf 2,2, fährt unter ihr heim und setzt sich,
  dann sinkt die gegriffene. Nie kreuzen zwei Schalen auf einer Höhe (Test).
  `swapping()` sperrt einen neuen Griff, `settle_rows_hard()` ist der harte Weg, `row_posed`
  meldet jede Lage.
- `PoolFeederFrame`: je Reihe und Seite ein REITER (Glas, Stahlrand, Blocknummer in der Farbe
  der Reihe, `number(row, right)`) zwischen zwei Lampen-Stücken (`LAMP_PART`). Der Zustand
  trägt `shift`: die Nummer ist Reihe + shift + 1, hinter dem letzten Block leer. Abweichung
  vom Entwurf: die Nummer steht auf BEIDEN Seiten — die Würfel der Randspalte verdecken aus
  schrägem Blick eine Seite.
- `scene_root`: `_sync_pool_feeder` → `carry(block_drag_row, block_drag_over)` (sinkt der Vorrat,
  hart heim), `_swap_block_rows` bucht und ruft `swap_rows`. Die Würfel folgen im SELBEN Bild
  (`row_posed` → `_on_feeder_row_posed` → `_write_block_pose` und `DiceTrayView.seat_now`;
  `slot_slide`/`set_slot_slide` ist der Versatz längs der Reihen, nur sitzend) — ein Bild später
  standen sie bei langen Bildern sichtbar neben ihrer Schale. Die Riegel bleiben zu.
- Probe `tools/godot_block_tray_probe.gd` → `…/vorrat_block_schalen_2026-12-05/spiel/`.
- OFFEN: Griff und Tausch sind nur per Probe gefahren (Griff-Zustand gesetzt), nicht per
  Maus-Zug geprüft; ein Labor-Hub in derselben Reihe würde vom Block-Hub überschrieben; aus
  der Schräge der Pool-Station verdeckt die hohe Schale die verdrängte, solange beide über
  derselben Reihe stehen.

## 4. Doku, die am Ende umgeschrieben wird
Wurzel-CLAUDE.md (*Der VORRAT hat ZWEI ANSICHTEN*, *Der LADESTREIFEN*, Bewegungs-Gesetz: der
Schluck je Block), `scripts/core/CLAUDE.md` (*Hand choice & Farkle*, *Replacement vs.
arrangement*, *The last dice are played out*), `scripts/dice/CLAUDE.md`, `test/CLAUDE.md`.
Gestorbenes wird gestrichen, nicht als Geschichte angehängt.
Erledigt (2026-12-05): Wurzel *Der VORRAT spielt in BLÖCKEN* (neu, samt Ansage, Tausch und
Kran), *Der LADESTREIFEN* (Schale, Reiter); core *Replacement vs. arrangement*, *Hand choice &
Farkle*, *A hand is a block*, Labor; table Schluck, Ablage, Warteschlange, Rundenende; dice
`slot_slide`/`seat_now`; ui Raster-Tausch. `test/CLAUDE.md` nannte nichts davon.

## 5. Offene Stellschrauben (Vorschlag gesetzt, Spieler kann drehen)
- **Neuwürfe je Hand**: unbegrenzt. Alternative, falls die Simulation zu leicht ausfällt: zwei.
- **Punkte-Gleichstand** bei gleichem Rang: Fumble.
- **Fumble-Trost**: unverändert — der Block wertet nicht, sonst kostet er nichts.

## 6. Stand

### Welle 1 — gebaut (2026-12-04)
`GameRun`: `BLOCK_SIZE`, `block_of`, `block_count`, `block_dice`, `round_blocks`,
`short_time_blocks`, `swap_pool`, `swap_blocks`. `DiceScoring`: `hand_options`, `top_score`,
`is_strictly_better` nach 1c (neuer letzter Parameter `is_first_hand`). `RoundEngine`: Stapel aus
Blöcken (`block_sizes`, `next_block`, `_load_blocks`, `_append_block`), Neuwurf derselben Würfel,
`REASON_DEAD`, `slot_draw_positions` und `pool_order_after_round` fort. Simulator-Bots angepaßt.
Tests: `test/unit/test_blocks.gd`, `test_round_engine.gd`, `test_dice_scoring.gd`,
`test_material_effects.gd`, `test_rune_effects.gd`.

Abweichungen vom Plan:
- `best_hand` liest NICHT `hand_options` (es bricht beim ersten Treffer ab und wird sehr oft
  gerufen); ein Test hält `hand_options[0]` gegen `best_hand`.
- **Flickenteppich und Löschgas vergeben nur noch EINMAL je Hand** (`patchwork_used`,
  `smother_used`). Ohne Stapelkosten vergäben sie sonst jeden Fumble, die Hand könnte nie
  scheitern. Die Texte beider müssen das in Welle 2 sagen.
- Die Inhalts-Texte („Nachziehstapel“ → „Block“) wandern in Welle 2: bis dahin spielt der TISCH
  noch nach den alten Zieh-Regeln, nur der Vergleich „Rang ODER Punkte“ gilt schon überall.
- `GameRun.reorder_pool`/`reorder_pool_full`/`short_time_cut` bleiben stehen, bis `scene_root`
  sie in Welle 2/3 nicht mehr ruft. **`RoundEngine` und `scene_root` laufen bis Welle 2
  auseinander.**

Simulator (Bot `gierig`, Höchstrunde 18, dieselben Seeds 1–24;
`E:/Generated Images/Fumble/balance_sim/bloecke_2026-12-04/`):

| | vorher | nachher |
|---|---|---|
| erreichte Runde (Mittel / Median) | 12,2 / 14 | 16,6 / 18 |
| Läufe bis zur Höchstrunde | 7 von 24 | 20 von 24 |
| Runde 1: Hände · Fumbles · Punkte/Blind (Median) | 2,83 · 1,46 · 3,8 | 3,54 · 1,42 · 5,8 |
| Runde 6 | 1,85 · 1,30 · 3,4 | 2,30 · 1,91 · 4,9 |
| Runde 12 | 1,94 · 1,39 · 2,4 | 2,50 · 1,95 · 3,7 |

Das Spiel ist deutlich leichter geworden (Punkte je Runde rund +50 %). Der Bot sortiert seine
Blöcke nicht und sagt nichts an — ein Spieler holt mehr heraus. Ein Simulator-Lauf dauert jetzt
gut dreimal so lang (der Bot wägt jeden Neuwurf ab): 40 Läufe passen nicht mehr in 600 s,
künftig in Blöcken zu 15 Seeds oder über `tools/sim/batch.py`.

### Welle 2 — gebaut (2026-12-05)

Der Tisch spielt die Block-Regeln; `RoundEngine` und `scene_root` stimmen wieder überein.

- `scene_root`: `round_block_sizes`/`next_block` aus `run.round_blocks()` (`_load_round_blocks`),
  der erste Wurf zieht den ganzen nächsten Block, ein Neuwurf wirft die ungehaltenen Würfel
  DESSELBEN Blocks (`_reroll_slots`; sie fliegen von ihrem Liegeplatz in die Hülle), abgelegt
  wird erst am Hand-Ende (`_discard_pit`). Das Warteschlangen-Fenster ist der nächste Block
  (`_queue_display_capacity`). Flickenteppich und Löschgas einmal je Hand, Phönix und Bumerang
  über `_append_block`, Bodensatz und Feierabendbier = letzter Block, Kurzarbeit = letzter Block ruht.
- Gestorben: `_reorder_pool_from_pit`, `GameRun.reorder_pool_full`, `short_time_cut`,
  `SHORT_TIME_DICE`, `DiceTrayView.shuffle_row`, `slot_draw_positions`, `_short_time_dice`,
  die tote Hand (`_on_farkle(false)`), der Schluck mitten in der Hand.
- Texte: Feierabendbier, Phönixfeder, Flickenteppich, Bumerang, Bodensatz, Kurzarbeit, Kohlendioxid.
- Spielprobe `tools/godot_block_round_probe.gd` → `E:/Generated Images/Fumble/bloecke_2026-12-05/`
  (zwei Neuwürfe, ein Fumble, Pool-Ordnung danach unverändert). Suite 3622 grün.

OFFEN: liegt ein Würfel im LABOR, spielt die Hand den Block mit Lücke (5 Würfel), der gezurrte
Träger zeigt den Stapel aber weiter OHNE Lücke - seine Reihen decken sich dann nicht mit den
Blöcken.

### Welle 3 — gebaut (2026-12-05)

- **Ansage am Chip**: `ComboChipView.set_option(state, score)` (`Option.OFF/POSSIBLE/BEST/GOAL`,
  Marke oben rechts: Punkte bzw. „ZIEL“, die Drossel „AUS“ gewinnt), geschrieben vom EINEN Abgleich
  `scene_root._sync_combo_options` aus `DiceScoring.hand_options` über die liegende Grube
  (`_pit_options`); still während der Wertung und vor dem Wurf. Ein Klick auf einen Chip mit
  liegender Kombination sagt sie an (`_try_declare_combo` → `_declare_combo`: Auswahl = ihre Würfel),
  an der Gruben- und der Kombinationen-Station.
- **Die Neuwurf-Zeile** (`scene_root.reroll_line`): „Neuwurf: eine höhere Kombination oder mehr als
  N Punkte – sonst Fumble.“, solange die Grube liegt.
- **Tauschen statt Einfügen**: Tray-Zug (`_animate_tray_swap`, zwei Ghosts) und Raster-Zug
  (`_on_deck_glass_reordered`) buchen `GameRun.swap_pool`; `reorder_pool` samt
  `test_pool_reorder.gd` ist gestorben (`_order_around` lebt für die Charms weiter).
- **Block-Tausch**: ein Zug am SEITENBAND der Fassung (`PoolFeederFrame.grip_row`/`row_at`) von
  Reihe zu Reihe bucht `swap_blocks` (`_try_start_block_drag`, `_handle_block_drag_input`,
  `_swap_block_rows`; unter `_block_swap_live`). Die Lampen der gegriffenen Reihe leuchten gold, die
  der Ziel-Reihe hell; schon der Zeiger über dem Band zeigt den Griff. Der Tausch selbst ist ohne
  Fahrt - die Reihen stehen sofort neu.
- **Raster**: je Reihe links die Block-Nummer (`DeckGlassView.block_marks`, `BLOCK_BAND_UNITS`),
  zwischen den Reihen die breitere Fuge `BLOCK_GAP` 1,5 statt 0,6.
- Tests: `test_combo_chip_view.gd` (neu), `test_pool_feeder.gd` (Griff), `test_deck_glass_view.gd`
  (Block-Nummern, Block-Tausch). Probe `tools/godot_block_round_probe.gd` (Block-Tausch, Ansage,
  Neuwurf-Zeile; Bild `02_ansage.png`). Suite 3619 grün.

OFFEN: Ansage und Block-Tausch sind nur über die Probe am echten Tisch geprüft (kein Test parst
`scene_root`), der Block-Tausch dort nur als Buchung, nicht als Maus-Geste. Im RASTER gibt es
keinen Block-Tausch. Die Zeile nennt nach einer Ansage weiter die höchste liegende Punktzahl.

### Blind-Kurve nachgezogen (2026-12-05)
Ziel: dieselbe Reichweite wie vor den Blöcken (Bot `gierig`, Seeds 1–24, Höchstrunde 18).
Läufe in `E:/Generated Images/Fumble/balance_sim/blind_2026-12-05/`.

| Start · Wachstum | Runde Mittel / Median | bis Höchstrunde | Punkte/Blind R1 |
|---|---|---|---|
| vor den Blöcken: 150 · 10 % + 5 % | 12,2 / 14 | 7 | 3,8 |
| Blöcke, alte Kurve: 150 · 10 % + 5 % | 16,8 / 18 | 20 | 5,75 |
| 225 · 10 % + 5 % | 13,8 / 18 | 13 | 3,83 |
| 225 · 10 % + 7 % | 13,6 / 17 | 10 | 3,83 |
| 225 · 13 % + 5 % | 13,1 / 17 | 8 | 3,83 |
| 225 · 13 % + 7 % | 13,0 / 17 | 7 | 3,83 |
| **225 · 15 % + 5 %** (gewählt) | 12,7 / 16,5 | 7 | 3,83 |

Der Start allein stellt Runde 1 wieder her, das Spätspiel blieb zu leicht; ein steileres
Grundwachstum greift stärker als ein steilerer Block-Zuschlag. Der Bot sortiert keine Blöcke und
sagt nichts an — ein Spieler holt mehr heraus, die Kurve ist also für ihn eher etwas milder.
