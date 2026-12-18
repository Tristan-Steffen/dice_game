# Plan: Der BALANCE-SIMULATOR — Läufe ohne Tisch spielen und auszählen (2026-12-02)

Ziel: tausende ganze Läufe kopflos spielen lassen und je Charm, Karte, Modul, Seele, Material,
Rune und Deal-Klausel auszählen, wie oft es angeboten, genommen und wie weit damit gekommen
wurde. Ergebnis ist ein Bericht, der sagt: was trägt zu viel, was nimmt niemand, was liegt nie aus.

Kein Spielgefühl, keine Zeremonie, keine Körper: der Simulator kennt nur `core/` und `data/`.

Stand 2026-12-18: Deals, Leiterbahn und Schaltungen sind fort (`docs/plan_apparate_und_topf.md`). Wo unten `sign_deal`, `take_route`, `settle_block_deals`, `grant_stress_reward` oder Akte stehen, gilt heute: `begin_round` → bei Boss-Angebot `accept_boss`/`postpone_boss` → Hände → `finish_round` → Laden → `advance_round`; Boss-Sieg über `grant_boss_reward`. Die aktuelle Spiegel-Folge samt Expansions steht im Kopf von `scripts/core/round_engine.gd`.

## Befund (gelesen 2026-12-02)

Die Regeln liegen NICHT alle in `core/`. Zwei Stücke stehen im Weg:

1. **Der Ablauf einer Hand wohnt in `scene_root.gd`**, verwoben mit Zeremonie und `await`:
   `_on_throw_button_pressed` (Ziehen, Neuwurf, Pendel, Roter Knopf), `_on_roll_finished`
   (Fumble-Prüfung über `DiceScoring.is_strictly_better`, Anker, Löschgas, tote Hand),
   `_on_take_button_pressed` (Wertung, Nehmen-Effekte, alle Buchungen der Hand), `_on_farkle`
   (Schornsteinfeger, Ankerklausel, Flickenteppich, Standuhr, Phönixfeder, Trostgelder),
   `_round_should_end`, `_on_round_complete` (Auszahlung, Rundenende-Charms, Wetten, Boss-Prämie,
   Game Over bei 0 Stufen), `_start_new_round`/`_start_new_hand`, `_score_ctx` samt seinen
   Helfern (`_det_links`, `_essence_links`, `_material_levels`, `_slot_essences`, `_slot_runes`,
   `_effective_essence_sets`, `_phosphor_stores`, `_late_slots`, `_hand_slots`, `_shunt_widens`).
   Einige Buchungen hängen sogar IN der Zähl-Animation (`_pay_die_fees`, Straßenmusiker,
   Trinkgeld bei Ankunft, `_play_round_end_charm_ceremony`). Konstanten `HAND_SIZE` 6,
   `MONEY_PER_ROUND_CLEAR` 5, `MONEY_PER_UNUSED_DIE` 1 stehen ebenfalls dort.
2. **Die Laden-Auslage würfelt `ShopController`** (ui/, ein `Control`): `_build_spread`,
   `_roll_shop_pack`, `_price_of`/`_pack_price`/`_dice_pack_price`/`_charm_price`, die innere
   Klasse `MenuSpread`.

Alles andere ist schon rein: Deals (`roll_route_offers`, `take_route`, `stamp_preview`),
Paket-Kauf und -Wahl (`purchase_*_pack`, `confirm_pack_choice`, `confirm_dice_choice`,
`install_pending_part_at`), Prägen (`resolve_series`, `apply_series`, `buy_drum_slot`),
Schwarzmarkt (`buy_secret_offer`, `reroll_secret_offer`), Zwang (`exchange_pending_die`),
`advance_round`.

Zufall: `core/` und `data/` rufen den GLOBALEN Generator (rund 80 Stellen `randi`/`randf`/
`pick_random`/`shuffle`; die `rng`-Parameter sind fast überall `null`). Ein Lauf ist also über
`seed(n)` am Laufbeginn reproduzierbar, solange EIN Faden spielt. Das genügt.

## Entscheidungen

- **Die Hand bekommt eine reine Maschine in core/** (`RoundEngine`), die dieselben Funktionen
  ruft wie `scene_root`. `scene_root` bleibt in dieser Welle UNBERÜHRT — der Simulator spielt
  über die neue Maschine, das Spiel über die alte. Das ist eine bewußte Dopplung; der Umzug von
  `scene_root` auf die Maschine ist Welle 5 und ein eigener Entscheid.
- **Die Laden-Auslage zieht nach core/** (`ShopStock`), `ShopController` ruft sie nur noch. Das
  ist klein, risikoarm und nimmt die zweite Dopplung gleich weg.
- **Der Wurf ist ein Zufalls-Index je Würfel** (`randi() % faces.size()`), keine Physik. Die
  Wertung liest ohnehin nur Seiten-Index, Wert, Material und Rune.
- **Ausgabe außerhalb des Repos**: `E:/Generated Images/Fumble/balance_sim/<Lauf>/`
  (`runs.jsonl`, `report.html`). Nichts davon wird eingecheckt.
- **Auswertung in Python** (`tools/sim/report.py`, Python 3.10 liegt vor), nicht in GDScript.

## Was „überstark“ heißt — die Kennzahlen

Je Ding X (Charm-Id, Karten-Art, Modul-Id, Seele, Material, Rune, Klausel-Id), je Bot getrennt:

| Kennzahl | Rechnung | liest als |
|---|---|---|
| Angebots-Quote | Läufe, in denen X auslag ÷ Läufe | 0 = liegt nie aus (Fehler in Gewichten oder Sperren) |
| Nahme-Quote | genommen ÷ angeboten | niedrig beim gierigen Bot = zu schwach oder zu teuer |
| Reichweite mit/ohne | mittlere erreichte Runde der Läufe MIT X minus OHNE X | groß = trägt den Lauf |
| Punkt-Anteil | Anteil von X an Basis bzw. Mult der gewerteten Hände (aus `ScoreBreakdown`-Schritten) | direkter Beitrag, unabhängig vom Lauf-Ausgang |
| Ablation (Welle 4) | dieselben Seeds, X aus dem Topf genommen: Δ Reichweite | die saubere Antwort, teuer |

„Reichweite mit/ohne“ ist verzerrt (wer weit kommt, sieht mehr Läden und besitzt darum mehr).
Darum zählt der Bericht den Besitz nur bis zu einer festen Runde (Schnitt bei Runde 6 und 12),
und die Ablation ist der Schiedsrichter für alles, was auffällt.

Lauf-Ende: Game Over (Rundenende mit 0 gefüllten Stufen) oder die Obergrenze `--max-rounds`
(Vorgabe 30 = fünf Blöcke). „Reichweite“ = letzte bestandene Runde.

## Welle 1 — `ShopStock` nach core/ (Vorarbeit, klein)

Neu `scripts/core/shop_stock.gd` (`class_name ShopStock`, `RefCounted`, alles `static`):

- `class Spread` — die Felder der heutigen `MenuSpread` (`charm_options`, `charm_bought`,
  `packs`, `pack_prices`, `pack_bought`, `presented`).
- `roll(run) -> Spread` — der Rumpf von `ShopController._build_spread` samt `_roll_shop_pack`,
  `_without_owned`, `_common_only`, `_charms_at_least`, `_charm_rank`.
- `pack_price(run, pack)`, `charm_price(run, charm)` — die vier Preis-Funktionen.

`ShopController` behält `MenuSpread` als Namen (`const MenuSpread := ShopStock.Spread` oder
schlicht umbenannt — was weniger Stellen anfaßt) und ruft `ShopStock`. Verhalten unverändert;
die bestehenden Laden-Tests müssen ohne Änderung grün bleiben. Die Reihenfolge der
Zufalls-Aufrufe NICHT umstellen.

Test: `test/unit/test_shop_stock.gd` (Platz-Zahl, Leere Regale, Sonderposten ersetzt belegten
Platz, kein besessener Charm in der Auslage, Preise = die alten Formeln).

## Welle 2 — `RoundEngine` in core/ (der Kern der Arbeit)

Neu `scripts/core/round_engine.gd` (`class_name RoundEngine`, `RefCounted`, keine Nodes, kein
`await`). Sie hält genau den Hand-Zustand, den heute `scene_root` hält, und bucht über `GameRun`.

**Zustand** (Namen aus `scene_root` übernehmen): `round_pool`, `next_draw_index`, `active`
(Defs je Slot), `faces` (Seiten-Index je Slot), `lying` (liegt ein Würfel im Slot),
`slot_draw_positions`, `discarded`/`discarded_faces`, `hand_total`, `hands_taken`,
`has_rolled`, `last_throw_was_reroll`, `rerolls_this_hand`, `pendulum_acc` (überlebt Runden),
`full_reroll_stacks`, `momentum_streak`, `first_hand_after_farkle`, die Einmal-Marken der Runde
(`chimney_sweep_used`, `anchor_clause_used`, `phoenix_used`, `recycling_used`), die
Wett-Bilanz der Runde (für spätere Wellen, v1 nur mitgeführt), `player_order` (v1 immer leer).

**Schnittstelle**:

- `begin_round()` — `_start_new_round` + `_apply_round_start_effects` + Kurzarbeit. Der Stapel
  ist `run.playable_pool()` in Pool-Reihenfolge (gemischt wird nicht, Spielregel 2026-08-30).
- `throw(keep: Array[int]) -> Dictionary` — erster Wurf (`keep` leer) oder Neuwurf: nicht
  gehaltene Slots ZIEHEN einen neuen Würfel vom Stapel (kein Nachwürfeln desselben Würfels),
  würfeln, dann die Prüfung aus `_on_roll_finished`. Ergebnis: `{fumble, forgiven, reason}`.
- `best_selection() -> Array[int]` — was `_auto_select_best_combo` vorschlägt.
- `preview(slots) -> Dictionary` — Kombination und Punkte der Auswahl, ohne zu buchen.
- `take(slots) -> Dictionary` — der ganze Rumpf von `_on_take_button_pressed` ohne Licht;
  liefert den `ScoreBreakdown` zurück (der Simulator liest daraus die Punkt-Anteile).
- `can_bank()`, `round_over()`, `finish_round() -> Dictionary` — `_on_round_complete` bis vor
  den Laden: `{won, stages, money, energy, reward_dice}`; bei `won` falsch ist der Lauf vorbei.
  Ruft NICHT `advance_round` — wann die Runde weiterzählt, übernimmt der Simulator an derselben
  Stelle wie das Spiel (die Stelle in `scene_root` suchen, nicht raten).
- `score_ctx()` / `score_ctx_for(slots)` — die Ports von `_score_ctx` und seinen Helfern.

**Vollständigkeit — die harte Abnahme dieser Welle.** Der Agent legt im Kopf der Datei NICHTS
ab, sondern in dieser Plan-Datei unten eine Tabelle „scene_root → RoundEngine“ an und füllt sie:

1. Jede Stelle in `scene_root.gd`, die während Wurf, Hand, Fumble oder Rundenende über `run.`
   etwas BUCHT oder ZÄHLT (`add_money`, `add_energy`, `spend_energy`, `book_*`, `note_*`,
   `apply_*`, `claim_spotlight`, `scar_fumble_dice`, `destroy_*`, `settle_block_deals`,
   `grant_stress_reward`, `resolve_side_bets`, `tax_side_bets`, …) — auch die in
   `_play_take_animation`, `_pay_die_fees`, `_play_round_clear_payout`,
   `_play_round_end_charm_ceremony`, `_leftover_die_payouts`, `_play_bet_*_payouts`.
2. Je Stelle: Zeile in `scene_root`, Gegenstück in `RoundEngine`, oder „v1 ausgelassen, weil …“.
3. Auch `CharmEffects.*`-Einkünfte, die `scene_root` selbst addiert (Lumpensammler,
   Jackpotglocke, Goldrausch, Scherbengericht, Kristallkugel, Standuhr).

Eine Buchung ohne Zeile in der Tabelle ist ein Fehler der Welle.

**v1 ausgelassen (benannt, nicht vergessen)**: Nebenwetten (keine Einsätze; `tax_side_bets`
und `resolve_side_bets` laufen trotzdem, sie tun ohne Wetten nichts), `player_order`
(Reihenfolge legen), das Umsortieren des Vorrats, Rückblick/Chronik.

Tests `test/unit/test_round_engine.gd`: erste Hand zieht sechs in Pool-Reihenfolge; Neuwurf
zieht nur für nicht gehaltene Slots; Neuwurf ohne Verbesserung = Fumble, mit Anker verziehen;
tote Hand bei leerem Stapel = Fumble; `take` bucht `hand_total` und legt alle liegenden Würfel
ab; Rundenende bei leerem Stapel, voller Überladung, `max_hands_this_round`; `finish_round`
mit 0 Stufen = verloren, mit ≥ 1 Stufe Grundgeld + Würfelgeld + Energie je Stufe; Boss-Runde
bestanden = Boss-Würfel in `pending_dice`; derselbe `seed` zweimal = identischer Verlauf.

Notiz in `scripts/core/CLAUDE.md` (drei Zeilen, kein Aufsatz): `RoundEngine` spiegelt die
Hand-Regeln von `scene_root`; wer dort eine Buchung der Hand ändert, zieht sie hier nach.

## Welle 3 — der Simulator, zwei Bots, das Protokoll

Alles unter `tools/sim/` (kein Spielcode, keine `class_name`-Registrierung nötig — per
`preload` verdrahten, dann entfällt der `--import`).

**`sim_main.gd`** (`extends SceneTree`, alles synchron in `_initialize`, am Ende `quit()`):
Argumente nach `--`: `--runs N`, `--seed S` (Lauf i spielt `seed(S + i)`), `--bot name`,
`--max-rounds R`, `--out pfad`, `--ban art:id,art:id` (Ablation, Welle 4). Hängt an `runs.jsonl` AN,
damit mehrere Aufrufe einen Datensatz füllen.

**Der Lauf** (`sim_run.gd`): `GameRun.new_run()` → je Runde: Deal wählen und unterschreiben
(`take_route` samt Stempel-Lage aus `route_view_state()["placements"]`) → `RoundEngine` spielt
die Hände → `finish_round` → Zwang auflösen (`pending_dice` per `exchange_pending_die`) →
Laden (`begin_shop_visit`, `ShopStock.roll`, Käufe, Paket-Wahlen, Module einbauen) →
Schwarzmarkt → Werkstatt (Scheibe kaufen, Karten stecken, `apply_series` auf einen Würfel) →
`advance_round`. Die genaue Reihenfolge der GameRun-Aufrufe zwischen Runden aus `scene_root`
ablesen (`_on_shop_closed`, `_on_deal_signed`), nicht erfinden.

**Entscheidungen des Bots** (`sim_bot.gd`, eine Basisklasse mit je einer Methode je Frage):
`pick_deal`, `place_stamp`, `after_throw` (nehmen / halten + neu werfen / kassieren),
`shop_buys`, `pick_cards`, `assign_dice` (Option → Pool-Sitz), `install_module`,
`workshop_press`, `secret_buys`, `resolve_forced_die`.

- **`zufall`** — jede Frage gleichverteilt unter den LEGALEN Antworten (auch „nichts“). Er ist
  der Maßstab und der Finder für nie Ausliegendes und für Abstürze.
- **`gierig`** — nimmt, was die erwartete Punktzahl am meisten hebt: Hand-Entscheid per
  Stichprobe (K = 24 Würfe: jetzt nehmen gegen beste Auswahl halten und neu werfen; kassiert,
  sobald die nächste Hand im Mittel weniger bringt als das Fumble-Risiko kostet — erste Fassung
  schlicht: nie freiwillig kassieren); Käufe und Karten per Vorher/Nachher-Vergleich einer
  Schätzfunktion `estimate(run)` = mittlere Rundenpunkte aus M = 8 gespielten Probe-Runden auf
  einer KOPIE des Laufs. Braucht `GameRun` dafür eine tiefe Kopie, gibt es keine: dann schätzt
  v1 billiger (Mittel der besten Hand über Stichproben-Würfe aus dem Vorrat mit den Charms und
  Modulen von jetzt) und der Plan vermerkt es. Keine Kopier-Maschine für GameRun in dieser Welle
  bauen.

**Protokoll** (`runs.jsonl`, eine Zeile je Lauf): `seed`, `bot`, `banned`, `reached_round`,
`ended` (`game_over`/`max_rounds`/`error`), je Runde `{blind, points, stages, hands, fumbles,
money, energy}`, und die Ereignis-Listen `offered`/`taken` als `{round, kind, id}` (kind =
`charm`, `card`, `dice_pack`, `module`, `soul`, `clause`, `secret`, …; Karten nach
`Pack`-Art, Würfel nach Seele und Sorte), dazu `score_share`: je Quelle (Kombination, Würfel,
Material, Rune, Seele, Charm-Id, Modul-Id) die Summe ihrer Basis- und Mult-Schritte aus den
`ScoreBreakdown`s des Laufs. Die Schritt-Arten dort ablesen (`RoundLog.flatten` zerlegt sie
schon nach Quelle).

Ein Skriptfehler in einem Lauf darf den Stapel nicht beenden: je Lauf prüfen, was prüfbar ist,
und einen Lauf mit unmöglichem Zustand als `error` samt Seed protokollieren — das sind die
wertvollsten Zeilen (Reproduktion: derselbe Seed, `--runs 1`).

**Lauf-Regeln** (wie jede Probe): im VORDERGRUND, `--headless`, mit `--quit-after` als Netz
und Bash-`timeout` 600 s; nie `run_in_background`. Die Stapelgröße so wählen, daß ein Aufruf
unter 5 Minuten bleibt — erst 20 Läufe messen, dann hochrechnen und die gemessene Zeit je Lauf
hier eintragen.

```bash
E:/Godot/Godot_v4.7-stable_win64_console.exe --headless --path . --quit-after 100000 --script res://tools/sim/sim_main.gd -- --runs 200 --seed 1 --bot gierig --out "E:/Generated Images/Fumble/balance_sim/erster_lauf/runs.jsonl"
```

Test `test/unit/test_sim_run.gd`: ein Lauf mit `zufall` und einer mit `gierig` enden ohne
`error`; derselbe Seed zweimal ergibt dieselbe Protokoll-Zeile; nach jedem Schritt gelten die
Invarianten (Geld ≥ 0, Energie in `0..energy_cap()`, Charms ≤ `charm_capacity()`,
`pending_dice` leer vor der nächsten Runde, Vorrat = `POOL_SIZE`).

### Stand Welle 3 (2026-12-02)

Gebaut: `tools/sim/sim_main.gd`, `sim_run.gd`, `sim_bot.gd` (Basis samt legalen Antworten),
`sim_bot_zufall.gd`, `sim_bot_gierig.gd`; Test `test/unit/test_sim_run.gd` (Höchstrunde 3).
Reihenfolge je Runde wie im Spiel: `begin_round` → `sign_deal` → Hände → `finish_round` →
(die Pool-Ordnung bleibt seit den Blöcken stehen, `docs/plan_bloecke_neuwurf.md`) →
`begin_shop_visit` → Zwang → Laden → Schwarzmarkt → Werkstatt → `advance_round`.

**Gemessene Zeit je Lauf** (Höchstrunde 30, 2026-12-02): `zufall` 0,2–0,36 s (200 Läufe in
72 s, ein Aufruf genügt); `gierig` 8–24 s, im Mittel ≈ 15 s (wächst mit der erreichten Runde, die
Hand-Stichprobe K = 24 ist rund die Hälfte davon) - Stapel zu 6–8 Läufen bleiben unter 3 Minuten,
200 Läufe brauchen ≈ 50 Minuten. Erste Messung (20 Läufe, Seeds 1000–1019): 0,21 s bzw. 11,4 s.

**Erster Lauf** (`E:/Generated Images/Fumble/balance_sim/erster_lauf/`, Seeds 1–200 je Bot):
`zufall` erreicht im Mittel Runde 2,6 (Median 2, höchstens 16), `gierig` 16,1 (Median 17,
7 Läufe bis zur Obergrenze 30); kein `error`. Auffällig: der gierige Bot nimmt mit seiner
Deal-Regel (niedrigster Blind) oft Knebel-Karten (Hitzestau, Ladenschluss, Blackout,
Pechvogel-Pakt unter den meistgenommenen Klauseln) - eine Eigenheit des Bots, kein Befund.
Nie ausgelegen (beide Bots zusammen): 17 Charms - fast alle Essenz-Charms, deren Seele nie im
Pool stand, dazu `free_spin` (Automaten abgebaut, gewollt) -, 4 Seelen (`antimatter`,
`background_radiation`, `gamma_burst`, `radon`); alle 22 Module und 84 Klauseln lagen aus.

**Die Schätzung des gierigen Bots ist die billige**: `GameRun` hat keine tiefe Kopie, also schätzt
`estimate(run)` das Mittel der besten Hand über M = 24 Stichproben-Würfe (6 Würfel aus dem Vorrat,
eigener Generator mit fester Saat = gemeinsame Zufallszahlen für Vorher/Nachher) mit den Charms
und Modulen von jetzt. Käufe vergleichen Vorher/Nachher (Charm vorübergehend im Dock, Würfel
vorübergehend im Sitz, Prägung auf einer Kopie). Folge: Charms, die Geld, Energie oder nur
späte/bedingte Hände bringen, schätzt er mit 0 und kauft sie nie. Der Hand-Entscheid tastet
K = 24 Neuwürfe mit dem globalen Generator ab (feste Zahl an Aufrufen, darum je Seed gleich);
ein Neuwurf ohne Rang-Gewinn zählt 0. Kassiert wird nie freiwillig.

**Weitere Auslassungen in v1** (über die Liste oben hinaus): Blättern im Laden (nur die erste
Doppelseite) und die Sortiment-Sperre; Neu mischen von Karten-Paketen; Schwarzmarkt-Neuwurf beim
gierigen Bot; Würfel-Wahl beim Nehmen ist immer `best_selection()` (keine kleinere Auswahl);
Paket-Module, die keiner steckt, werden am Ende des Ladens verworfen; ein nicht aus einem Paket
stammendes Modul ohne freien Platz bleibt in `pending_parts` liegen; `--ban` wurde in
Welle 3 nur protokolliert (wirkt seit Welle 4). Der gierige Bot kauft Pakete schlicht vom billigsten an, solange Geld da ist,
und steckt Module in die meistgenommene Kombination mit freiem Platz.

**Punkt-Anteile** (`score_share`): je Quelle die Zuwächse von Basis und Mult entlang der
Schrittliste des `ScoreBreakdown` (wie `RoundLog.flatten` sie ordnet). Eine Zündung teilt sich in
Augen (`dice`, höchstens der gezählte Wert) und den Rest (Material der Seite, sonst Seele, sonst
`dice`); Krits zählen mit dem Mult-Zuwachs, den sie dem laufenden Mult geben (Würfel-Krit → Material
der Seite bzw. Seele - Material- und Essenz-Krit sind im Breakdown nicht getrennt); Röntgen-Glieder
→ Seele, Kehrseiten-Glieder → `rune:reverse`. Nachglühen und andere Runen-Wirkungen stecken in den
Zündungen und erscheinen nicht eigens.

## Welle 4 — Bericht und Ablation

**`tools/sim/report.py`** liest eine oder mehrere `runs.jsonl` und schreibt `report.html`
(eine Datei, keine Abhängigkeiten außer der Standardbibliothek; Tabellen sortierbar):

- Kopf: Läufe je Bot, Verteilung der erreichten Runde, Anteil `error`.
- Je Art eine Tabelle mit den Kennzahlen oben, auffällige Zeilen markiert: Angebots-Quote 0,
  Nahme-Quote des gierigen Bots im untersten Zehntel, Reichweiten-Δ außerhalb ± 2 Standardfehler.
- Kurve: mittlere Rundenpunkte gegen Blind je Runde (zeigt, wo der Blind die Bots überholt).
- Jede Zahl mit ihrem n; unter n = 30 grau und ohne Markierung.

**Ablation** (`tools/sim/ablate.py`): für eine Liste von Ids je Id dieselben Seeds noch einmal
mit `--ban id` spielen und Δ Reichweite samt Vertrauensbereich in den Bericht hängen. `--ban`
filtert im Simulator an den Angebots-Stellen (Charm-Topf, Karten-Art, Modul-Topf, Seelen-Topf);
dafür bekommt `GameRun` EIN Feld `sim_banned: Array[String]`, das im Spiel immer leer ist und
das die betroffenen Töpfe lesen — nur wenn es ohne dieses Feld nicht geht; lieber im Simulator
nach dem Würfeln aussortieren und nachwürfeln.

### Stand Welle 4 (2026-12-02)

Gebaut: `tools/sim/sim_ban.gd` (die Sperre), `--ban`, `--resume` und `--catalog` in
`sim_main.gd`, `tools/sim/report.py` (Bericht), `tools/sim/ablate.py` (Ablation); Test
`test_banned_ids_never_show_and_stay_reproducible` in `test/unit/test_sim_run.gd`. Spielcode unter
`scripts/` ist unberührt — das Feld `sim_banned` in `GameRun` war nicht nötig.

**Aufrufe** (aus dem Repo; Godot nur im Vordergrund, ein Prozess zur Zeit):

```bash
# Katalog aller Ids (für "liegt nie aus"), einmal je Lauf-Ordner
E:/Godot/Godot_v4.7-stable_win64_console.exe --headless --path . --quit-after 600 --script res://tools/sim/sim_main.gd -- --catalog "E:/Generated Images/Fumble/balance_sim/erster_lauf/catalog.json"
# Bericht (catalog.json und ablation/ablation.jsonl daneben werden von selbst gefunden)
python tools/sim/report.py "E:/Generated Images/Fumble/balance_sim/erster_lauf/runs_zufall.jsonl" "E:/Generated Images/Fumble/balance_sim/erster_lauf/runs_gierig.jsonl"
# Läufe häppchenweise: --resume überspringt Seeds, die mit Bot und Sperren schon in der Datei stehen
E:/Godot/Godot_v4.7-stable_win64_console.exe --headless --path . --quit-after 100000 --script res://tools/sim/sim_main.gd -- --runs 6 --seed 201 --bot gierig --out "E:/Generated Images/Fumble/balance_sim/erster_lauf/runs_gierig.jsonl" --resume
# Ablation: je Aufruf höchstens ein Häppchen (--budget 1), so oft wiederholen, bis "LEFT 0"
python tools/sim/ablate.py --baseline "E:/Generated Images/Fumble/balance_sim/erster_lauf/runs_gierig.jsonl" --bot gierig --ids charm:free_drink,module:starter --seeds 1-20 --out "E:/Generated Images/Fumble/balance_sim/erster_lauf/ablation" --chunk 5 --budget 1
```

Ein Häppchen von 5 gierigen Läufen braucht 30–100 s. `ablate.py` schreibt je Sperre
`runs_ban_<art_id>.jsonl`, die Auswertung `ablation.jsonl` (eine Zeile je Sperre) und
`ablation.html`; `--summary-only` wertet nur aus, `--ids-file` nimmt eine Sperre je Zeile. Der
Bericht hängt `ablation/ablation.jsonl` als eigenen Abschnitt an.

**Die Sperre** heißt `art:id` wie im Protokoll (`charm:top_hat`, `soul:argon`, `module:starter`,
`clause:quota_shock`, `card:number:t1`, `card_pack:rune:q0`, `dice_pack:normal:q0`,
`module_pack:grade0`, `secret:powerbank`); dieselbe Sache unter anderer Art zählt mit (eine
Seelen-Sperre trifft auch Boss-Seele, Zwangs-Würfel und Schwarzmarkt-Würfel, eine Charm-Sperre den
Schwarzmarkt-Charm, eine Modul-Sperre das Schwarzmarkt-Modul, eine Karten-Sperre Sonderposten und
Schwarzmarkt-Karten). Gefiltert wird im Simulator NACH dem Würfeln des Spiels, nachgewürfelt NUR wo
eine Sperre trifft (höchstens 30-mal, globaler Generator): ein Lauf ohne Treffer zieht dieselben
Zufallszahlen und ergibt exakt die Zeile des Grundlaufs (gemessen: 11/11 und 13/13 Seeds gierig,
38/38 und 21/21 zufall). Die Stellen und was sie verzerren:
- **Deal-Auslage**: liegt eine gesperrte Klausel oder Boss-Seele aus, wird die ganze Auslage neu
  gewürfelt (`roll_route_offers`) — die bedingte Verteilung „ohne X“, also sauber; reißt das Netz,
  fällt die Karte bzw. die Klausel heraus.
- **Laden-Charm**: der Platz zieht gewichtet aus dem übrigen Topf nach, OHNE Raritäts-Schub und
  Kennerblick der Auslage (ein gesperrter Legendärer wird darum oft durch einen gewöhnlichen ersetzt).
- **Paket-Platz**: dieselbe Art neu würfeln, sonst bleibt der Platz leer wie verkauft.
- **Paket-Option** (Karte, Seele): neu gewürfelt mit den Regeln des Pakets (Karte: dieselbe Sorte und
  Größe, ohne Garantie-Prüfung); sonst fällt die Option heraus und die Wahlen schrumpfen mit.
  Sperrt man eine ganze Karten-Art (`card:number:t0`), fallen viele Optionen weg statt ersetzt zu werden.
- **Paket-Modul**: ein frisches aus demselben Beutel kommt dazu, das gesperrte wird verworfen.
- **Schwarzmarkt**: der Platz würfelt gratis neu (`_secret_offer_for`), sonst gilt er als verkauft.

Nach dem ersten Treffer laufen die Zufallszahlen auseinander — der gesperrte Lauf ist ab da ein
anderer Lauf, nicht derselbe ohne X. Die Zeile trägt bei Sperren `ban_hits` (was wie oft geschah) und
`ban_leaks` (Gesperrtes, das doch ins Protokoll kam — muß leer sein; 0 in allen Läufen bisher).

**Der Bericht** (`report.html`, eine Datei, Tabellen sortierbar): Kopf je Bot (Läufe, Mittel/Median/
Höchstes, Enden, Fehler, Histogramm), Kurve Median-Punkte gegen Median-Blind je Runde, Listen (nie
ausgelegen — gegen `catalog.json` —, ausgelegen aber nie genommen, Top/Bottom 10), je Art eine
Tabelle mit Angebots-Quote, Nahme-Quote, Reichweite mit/ohne samt Δ, zwei LANDMARKEN (wer bis
Runde 3 bzw. 6 genommen hat gegen wer nicht, unter den Läufen, die die Runde spielten: Anteil, der
Runde 6 bzw. 12 schafft) und Punkt-Anteil. Jede Zahl mit n, unter n = 15 grau (die Brief-Vorgabe
statt der 30 oben); grün/rot = Δ jenseits 2 Standardfehler. Die Top/Bottom-Listen stehen zweimal:
nach Landmarke R6 → R12 und roh. Der **Punkt-Anteil ist je Lauf gerechnet und dann gemittelt**:
gepoolt fraß ein einziger Lauf (gierig Seed 10, Glas-Krits, 6,29 Mio. von 6,5 Mio. Mult) die Summe.

**Ablations-Beweis** (gierig, Seeds 1–20, Grundlauf = dieselben Seeds aus `runs_gierig.jsonl`):

| Sperre | n | getroffen | Grundlauf | gesperrt | Δ Reichweite | R6 | R12 |
|---|---|---|---|---|---|---|---|
| `charm:free_drink` | 20 | 9 | 15,55 | 15,35 | −0,20 ± 2,30 | 75 % → 65 % | 60 % → 55 % |
| `module:starter` | 20 | 7 | 15,55 | 14,45 | −1,10 ± 1,75 | 75 % → 75 % | 60 % → 60 % |

Freigetränk ist der meistgenommene Charm des gierigen Bots (55-mal, 5,8 % der Basis je Lauf, roh
+7,3 Runden bei n = 53/147, Landmarke +14 Punkte bei n = 28/151); der Anlasser das meistgesteckte
Modul (roh +10,2 bei n = 68/132). Beide Ablationen zeigen bei n = 20 nichts Meßbares — die Läufe
divergieren chaotisch (Δ je Seed bis ±13 Runden), eine Aussage braucht n in den Hunderten.

**Befunde aus dem ersten Bericht** (200 Läufe je Bot, vorläufig):
- Die rohe Reichweite mit/ohne ist für den gierigen Bot fast überall positiv (Überleben): Zahlen-
  Karten Standard roh +14,8 Runden (n = 155/45), an der Landmarke R6 → R12 aber −13 Punkte (n = 51/128).
- Die Hälfte der Game Overs des gierigen Bots fällt in Boss-Runden (97 von 193; Boss-Runden sind
  ein Sechstel), oft mit 0 oder wenigen Punkten — die Boss-Konditionen, nicht die Blind-Kurve, sind
  die Wand. Sonst liegen seine Median-Punkte weit über dem Blind (R7: 2410 gegen 275).
- Nie ausgelegen beim gierigen Bot: 17 Charms (Essenz-Charms ohne ihre Seele, `free_spin`),
  8 Seelen in Würfel-Paketen und die 8 Schwarzmarkt-Module in Modul-Paketen (gewollt,
  `ComboPart.pool(false)`); die Schwarzmarkt-Module liegen dort aus, werden aber von keinem Bot
  gekauft (nur `afterburner` einmal von `zufall`).
- Knebel-Klauseln: Nahme-Quote ≈ 95 % beim gierigen Bot (seine Deal-Regel, kein Befund).
- Punkt-Anteile (gierig, je Lauf gemittelt): Augen 32,5 % der Basis, Full House 15,4 % Basis /
  20,4 % Mult; stärkste Charms Schutzfolie 6,3 %, Freigetränk 5,8 %, Metronom 4,3 % der Basis.

**Auslassungen und Fehler, die auffielen**: die Kurve zeigt Mediane über die Läufe, die die Runde
spielten (Überlebende); `score_share` kennt eine Quelle `charm:?` (0,4 % der Basis — ein
Charm-Index, den `_charm_source` nicht auflöst; Welle 3, nicht untersucht); die Abnahme „1000 Läufe
je Bot, drei Ablationen“ ist NICHT erfüllt — die großen Stapel sind dem Spieler überlassen.

## Welle 5 — später, eigener Entscheid

- Archetyp-Bots (`charms_zuerst`, `faktor_karten`, `runen`, `seelen`, `geiz`): zeigen
  dominante STRATEGIEN statt einzelner Dinge.
- Nebenwetten, Labor, `player_order`, Vorrat umsortieren in die Bots.
- `scene_root` spielt die Hand über `RoundEngine` (die Dopplung fällt, die Zeremonie liest nur
  noch deren Ergebnisse). Groß, berührt jede Zeremonie — erst wenn die Maschine sich bewährt hat.

## Abnahme

- Welle 1–2: die genannten Tests grün, die Tabelle „scene_root → RoundEngine“ unten gefüllt,
  das Spiel bootet kopflos (`--quit-after 200`), EIN Suiten-Pass am Ende mit dem
  `Ignoring|Parse Error`-Grep.
- Welle 3: 200 Läufe je Bot ohne `error`; der gierige Bot kommt im Mittel deutlich weiter als
  der zufällige (sonst mißt er nichts); gemessene Zeit je Lauf steht hier.
- Welle 4: ein Bericht aus mindestens 1000 Läufen je Bot liegt in
  `E:/Generated Images/Fumble/balance_sim/`, und drei auffällige Dinge sind per Ablation geprüft.

## Agenten-Brief (für jede Welle wörtlich mitgeben)

Während der Arbeit nur das EINE Testskript per `-gselect`; die volle Suite genau EINMAL am
Schluß. Jeder Godot-Start im Vordergrund mit `--quit-after` und Bash-`timeout`, nie
`run_in_background`, kein `sleep`-Polling. `--import` nur einmal nach dem Anlegen von
`ShopStock` bzw. `RoundEngine`. Kommentare: kurze deutsche Einzeiler. Keine Regel erfinden —
jede Regel der Hand aus `scene_root.gd` ablesen und die Zeile in die Tabelle schreiben.

## Tabelle „scene_root → RoundEngine“ (füllt Welle 2)

Zeilennummern und Deal-Zeilen sind vom Stand vor dem Umbau 2026-12-17; maßgeblich ist der Kopf von `round_engine.gd`.

| Was | `scene_root.gd` | `RoundEngine` | Stand |
|---|---|---|---|
| Rundenstart: Zustand leeren, `run.round_points` = 0 | 15582–15645 `_start_new_round` (15637) | `begin_round` | portiert |
| Stapel = `run.playable_pool()` | 15632 | `begin_round` | portiert |
| Stapel nachziehen, solange nicht gezurrt (`pool_changed`) | 16725 `_on_pool_changed` | `refresh_pool` (auch in `sign_deal` und `throw`) | portiert; der Simulator ruft es nach Werkstatt-Arbeit vor der Unterschrift |
| `run.apply_round_start_charms()` ohne Auslage | 15576 (über 15621) | `begin_round` | portiert |
| Deal: `run.take_route(...)` | 15443 `_on_deal_signed` | `sign_deal` | portiert (bei der Zwangsversteigerung ist nur die Diskette Anzeige) |
| `run.last_scrapped_part = null` nach der Unterschrift | 15449 | `sign_deal` | portiert |
| Kurzarbeit `run.short_time_blocks()` | `_apply_short_time` | `_apply_short_time` | portiert: der letzte Block ruht |
| `run.apply_round_start_charms()` nach der Unterschrift | 15469 → 15576 | `sign_deal` | portiert |
| Nebenwetten-Auslage `SideBet.roll_offers` (verbraucht Zufall) | 15644 → 16045 `_open_side_bet_betting` | — | v1 ausgelassen, weil keine Einsätze gesetzt werden; der globale Zufallsstrom läuft darum anders als im Spiel |
| Ziehen beim ersten Wurf / Neuwurf, Bodensatz-Positionen | 13340–13372 | `throw` | portiert; Wurf = `randi() % faces.size()` statt Physik |
| Pendel +2 je geworfenem Würfel, Roter Knopf bei 6 neuen | 13374–13377 | `throw` | portiert (Engine-Zustand, kein `run.`) |
| Ablage der ersetzten Würfel (`discarded_this_round`) | 13580–13581 (`_play_shell_roll`) | `throw` → `_discard_kind` | portiert |
| Fumble-Prüfung `DiceScoring.is_strictly_better` | 13603 | `_on_roll_finished` | portiert |
| Anker `CharmEffects.anchor_saves` | 13605 | `_on_roll_finished` | portiert |
| Löschgas `run.smother_slot` | 13612 | `_on_roll_finished` | portiert |
| Tote Hand = Fumble ohne Verzeihen | 13629–13631 | `_on_roll_finished` | portiert |
| Aufreihung schreibt `player_order` | 13489 `_line_up_settled_dice` | `_line_up` | portiert (die automatische Reihe; Umlegen durch den Spieler v1 ausgelassen) |
| Schornsteinfeger / Ankerklausel (`run.deal_anchor_active`) | 13662 / 13670 | `_on_farkle` | portiert |
| Flickenteppich | 13679 → 13780 | `_keep_highest_die_and_continue` | portiert |
| `run.note_fumble(volcanic)` (Lauf/Block/Runde, Trostpreis-Energie, Hitzestau, Nachbrenner, Pechsträhne) | 13699 | `_on_farkle` | portiert |
| Strafgebühr `run.fumble_charm_loss()` + `run.destroy_charm` | 13702 → 13760/13765 | `_on_farkle` | portiert |
| `run.scar_fumble_dice` | 13706 | `_on_farkle` | portiert |
| Scherbengericht `CharmEffects.farkle_shard_income` → `add_money` | 13718/13721 → 16354 | `_on_farkle` | portiert (EINE Buchung statt Chip-Paketen; gleich, weil `money_gain_factor` ganzzahlig ist) |
| Standuhr: `run.round_points` ×2 | 13728 | `_on_farkle` | portiert |
| Phönixfeder: Würfel zurück in den Stapel | 13736 | `_on_farkle` | portiert |
| Ablage der Grube nach dem Fumble | 13739 → 13072 | `_discard_pit` | portiert |
| Versicherungsbetrug `run.farkle_consolation()` → `add_money` | 13742–13744 | `_on_farkle` | portiert |
| Kristallkugel `CharmEffects.farkle_survival_income` → `add_money` | 13752–13754 | `_on_farkle` | portiert |
| `run.book_combo_scored` (Zählwerk, Schwingkreis, Münzprüfer) | 13854 | `take` | portiert |
| `run.book_part_energy` (Stromabnehmer) | 13855 | `take` | portiert |
| Servicegebühr `run.hand_fee()` | 13863–13865 | `take` | portiert |
| Lohnfortzahlung `run.hand_wage()` | 13866–13868 | `take` | portiert |
| Steuerwetten `run.tax_side_bets` | 13869 → 7017 | `take` | portiert (ohne Einsätze wirkungslos) |
| Abzocke je gezähltem Würfel `run.scored_die_fee()` | 14139 → 14248 `_pay_die_fees` | `_book_take_ceremony` | portiert |
| Straßenmusiker $1 je Würfel-Schritt | 14138 → 14241 → 16354 | `_book_take_ceremony` | portiert |
| Zündungs-Geld (Gold, Seelen-Geld) je Puls und Glied | 14287 → 16387 → 16354 | `_die_step_money` | portiert |
| Trinkgeld der Würfel-Krits | 14344 → 16354 | `_pulse_money` | portiert |
| Trinkgeld der statischen Krits | 14583 → 16354 | `_book_take_ceremony` | portiert |
| Schutzgeld am Charm-Schritt | 14164 | `_book_take_ceremony` | portiert |
| Rampenlicht (Charm) `run.claim_spotlight` | 14167 → 1958 | `_book_take_ceremony` | portiert |
| Rampenlicht (Klausel) `run.claim_spotlight` | 14202 → 1967 | `_book_take_ceremony` | portiert |
| Münzprüfer-Geld und Stromabnehmer-Licht in der Zähl-Animation | 14673 → 14682 `_play_part_money`, 14677 `_play_rune_energy_volley` | — | nur Anzeige, gebucht in 13854/13855 |
| `run.round_points` = neue Summe | 13873 | `take` | portiert |
| Wett-Bilanz der Runde | 13877–13878, 13890 → 16106 | `take` → `_note_hand_for_side_bets` | portiert (mitgeführt) |
| `MaterialEffects.apply_take_effects` (schreibt Knochen, Glas, Miasma, Radon … in die Defs) | 13897 | `take` | portiert |
| `run.note_dice_scored` | 13906 | `take` | portiert |
| `run.note_bare_dice` | 13907 | `take` | portiert |
| `run.note_phosphor_stores` | 13911 | `take` | portiert |
| `run.note_hand_counters` | 13912 | `take` | portiert |
| `run.apply_glaze_brush` | 13915 | `take` | portiert |
| Funkenflug `run.add_energy(report.energy)` | 13919 | `take` | portiert |
| `run.spend_energy(energy_spent)` (Brücken, Parallelschaltung, Tscherenkow) | 13925 | `take` | portiert |
| Kupfer `run.book_copper_energy` | 13931 | `take` | portiert |
| `run.note_pool_changed()` | 13947 | `take` | portiert |
| Midashandschuh `run.apply_midas_glove` | 13951 | `take` | portiert |
| Goldener Handschlag `run.apply_golden_handshake` | 13961 | `take` | portiert |
| Lumpensammler `CharmEffects.rag_collector_income` | 13969 | `take` | portiert |
| Jackpotglocke `CharmEffects.jackpot_income` | 13971–13974 | `take` | portiert |
| Zug-Geld `run.add_money(take_money)` (report.money + Lumpensammler + Jackpot) | 13980 | `take` | portiert |
| Goldrausch `CharmEffects.gold_rush_income` → `add_money` | 13988/13990 → 16354 | `take` | portiert |
| Schwungrad, Pendel −6, Roter Knopf, `taken_dice += dice.count()` | 13996–14000 | `take` | portiert (zählt wie das Spiel 6, nicht die Hand) |
| `run.note_hand_taken` (Boss-Drossel) | 14003 → 13774 | `take` | portiert |
| Bumerang: erste Hand zurück in den Stapel | 14010 | `take` | portiert |
| Ablage der Grube nach dem Nehmen | 14012 → 13072 | `_discard_pit` | portiert |
| Rundenende-Prüfung | 15704 `_round_should_end` | `_round_should_end`, `round_over` | portiert |
| Bank-Knopf | 15696 | `can_bank` + `finish_round` | portiert |
| Nebenwetten auflösen `run.resolve_side_bets(stats)` | 15761 → 15926 | `finish_round` | portiert (läuft nur mit gesetzten Wetten) |
| Rückversicherung zurücksetzen `run.last_side_bet_refund = {}` | 16007 | `finish_round` | portiert; das Zurückfliegen der Kassetten ist Anzeige |
| Grundgeld `MONEY_PER_ROUND_CLEAR` × `run.round_payout_factor()` | 15769–15770 | `finish_round` | portiert |
| Würfelgeld (`unused_dice_pay`, `CharmEffects.unused_die_bonus`, `deal_unused_die_bonus`) | 15772–15774 | `finish_round` | portiert |
| Knallgas `EssenceEffects.leftover_die_payouts` | 15780 → 16573 | `finish_round` | portiert; Grubenwürfel in Reihen-Ordnung statt nach Welt-Z |
| Schmuckkästchen `run.apply_jewelry_box` | 15786 | `finish_round` | portiert |
| Füllhorn `run.apply_encore` | 15789 | `finish_round` | portiert |
| `run.energy_split`, `interest_income`, `exchange_income` | 15793–15798 | `finish_round` | portiert |
| Blind + Zinsen + Wechselstube `add_money` | 16148 | `finish_round` | portiert |
| Bank-Entladung: Energie je Stufe | 16502 → 16534 | `_book_bank_discharge` | portiert |
| Bank-Entladung: Speicher voll → Geld | 16504 | `_book_bank_discharge` | portiert |
| Goldader je Stufe | 16508 | `_book_bank_discharge` | portiert |
| Übrige Würfel je Würfel `add_money` | 16168 | `finish_round` | portiert |
| Geld-Charms `CharmEffects.round_end_income_entries` (Zinsgroschen, Überflieger, Glücksgroschen, Notgroschen, Pfandregal, Fumble-Rente) | 16186/16196 → 16354 | `_book_round_end_charms` | portiert |
| Frankiermaschine `run.roll_stamp_pack` + `run.grant_pack` | 16418, 16437/16442/16457 | `_book_round_end_charms` | portiert |
| Dynamo `CharmEffects.round_end_energy_at` → `add_energy` | 16200 → 16292 | `_book_round_end_charms` | portiert |
| Schmuckkästchen-/Füllhorn-Meteore | 16202/16205 | — | nur Anzeige, gebucht in 15786/15789 |
| Glücksgroschen `run.old_penny_payouts += 1` | 15809 | `finish_round` | portiert |
| Wett-Gewinne zählen (`_play_bet_money_payouts`/`_play_bet_goods_payouts`) | 7073/7086 | — | nur Anzeige, gebucht in `resolve_side_bets` |
| Boss: `run.settle_block_deals()` + `run.grant_stress_reward()` | 15832–15833 | `finish_round` | portiert |
| `run.begin_shop_visit()` | 15880 | — | Laden, nicht Runde: der Simulator ruft es beim Öffnen des Ladens |
| Pool der nächsten Runde | keiner: die Ordnung bleibt (Blöcke, `docs/plan_bloecke_neuwurf.md`) | keiner | gleich |
| `run.advance_round()` | 16759 `_on_shop_closed` (erstes Schließen des Ladens) | — | bewusst nicht in `finish_round`: der Simulator ruft es nach dem Laden |
| Game Over (0 Stufen) | 15888–15894 | `finish_round` → `won` falsch | portiert, bucht nichts |

**Befunde aus der Übertragung (Welle 2)** — (1) und (2) sind mit den Blöcken (2026-12-05) gegenstandslos: (1) Ein Neuwurf mit zu kleinem Stapel verbirgt die
nicht gehaltenen Würfel, läßt sie aber in `active_kinds` - `_discard_pit` legt sie beim Nehmen ein
ZWEITES Mal ab (RoundEngine spiegelt das). (2) Banken mit liegender Grube: die Grubenwürfel fehlen
in `_reorder_pool_from_pit`, `reorder_pool_full` weist die Reihenfolge ab und läßt den Pool stehen.
(3) Bumerang legt die erste Hand in den Stapel UND in die Ablage - am Rundenende stehen sie doppelt
in der Reihenfolge, `reorder_pool_full` weist ebenfalls ab. (4) Zeitpunkte: im Spiel landen
Zündungs-Geld, Straßenmusiker und Trinkgeld erst bei Ankunft ihres Lichts, die Abzocke sofort;
RoundEngine bucht je Würfel-Schritt Abzocke, dann Musiker, dann Zündungs-Geld. Weil Gebühren an der
Kasse klemmen, kann ein knapper Geldstand anders ausgehen als im Spiel.

## Tempo (gemessen 2026-12-03)

- **Mehrere Prozesse**: `ablate.py --jobs N` und `tools/sim/batch.py` (Grundläufe) spielen Seed-Blöcke in N Godot-Prozessen nebeneinander, jeder in eine eigene Teil-Datei. Gemessen auf 4 Kernen: je Prozess rund 30 % langsamer, also etwa 3-facher Durchsatz bei `--jobs 4`; die Zeilen der Seeds 1–8 sind bytegleich mit dem Grundlauf. Vorgabe `--jobs 3`.
- **Wo die Zeit liegt** (gierig, Seed 1: 17,2 s): 9,5 s Neuwurf-Stichprobe, 5,2 s Schätzung, 2,5 s das Spiel selbst. Beides ist `RoundEngine.preview` zu rund 4 ms je Hand: `DiceScoring.best_hand` 1,6 ms, `ScoreBreakdown.build` 1,4 ms, `score_ctx_for` 0,5 ms.
- **Summe ohne Zerlegung** (`sim_bot_gierig.gd` `quick`): der Bot liest Schlüssel und Summe direkt aus `DiceScoring.best_hand` statt über `RoundEngine.preview` samt `ScoreBreakdown.build`. Seeds 1–12 bytegleich mit dem Grundlauf; je Lauf unter vier Prozessen rund 10 s statt 30 s, zusammen mit `--jobs 4` etwa 4 s je Lauf Wandzeit (12 Läufe in 46 s) gegen 23 s zuvor.
- **Offen**: `best_hand` rechnet neben der Punktzahl noch `_total_mult` - schneller ginge es nur im Spielcode.

## Karten-Stempel (2026-12-09, Plan `docs/plan_karten_stempel.md`)

Die Bots prägen über `GameRun.press_cards` (Scheiben kauft niemand mehr, es gibt keine): bis zu drei
Karten mit Stempel und Ladung je Prägung. `zufall` legt sie BLIND auf einen zufälligen Block
(Sonderkarten genau auf eine zufällige Lage), `gierig` GENAU: je Karte die Lage (Würfel × Stempel-Lage
aus `stamp.placements()`) mit der größten Augensumme des Blocks nach `press_preview`, geprägt wird der
Block mit dem größten Zuwachs. Katalysator und Blaupause legt kein Bot. Nicht nachgeeicht.

Kurzlauf Seeds 1–24 je Bot (Höchstrunde 30): `gierig` im Mittel Runde 12,4 (Median 11, höchstens 24,
90 Prägungen), `zufall` 3,5 (Median 3, höchstens 13, 6 Prägungen); kein `error`. Davor (erster
Lauf, 200 Läufe, vor Blöcken und Stempeln): 16,1 bzw. 2,6 - wegen anderer Seeds, Stichprobe und der
Regeländerungen dazwischen nicht direkt vergleichbar.
