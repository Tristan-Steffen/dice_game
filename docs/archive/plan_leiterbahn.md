# Plan: Die LEITERBAHN und das SCHALTFELD

Spieler-Entscheide 2026-12-11/12. Ein Akt ist ein WEG: fünf Runden auf einer senkrechten
Leiterbahn im Hub, oben der Boss. Jeder Knoten zahlt eine SCHALTUNG — eine Wirkung, die den
ganzen Akt gilt. Der Boss lötet EINE davon dauerhaft fest. Schaltungen liegen als Kartuschen
(Fassung „A · Glas“) im SCHALTFELD, einer neuen Station zwischen Wetten und Chip-Tray.

Entwürfe: `tools/godot_leiterbahn_mock_probe.gd` → `E:/Generated Images/Fumble/runden_pfad_mock_2026-12-11/leiterbahn_hochkant.png`,
`tools/blender_schaltfeld_variants.py` → `E:/Generated Images/Fumble/schaltfeld_reihe_2026-12-11/a_glas_*.png`.

## 1. Regel

- **Karte**: je Akt 5 Reihen × 3 Bahnen = 15 Knoten, darüber der Boss. Gewürfelt am Aktbeginn,
  ganz sichtbar. Reihe r ist Runde r des Akts.
- **Wege**: aus dem Start sind alle drei Knoten der Reihe 1 frei. Jeder Knoten führt
  geradeaus nach oben, dazu mit 50 % je Seite schräg zum Nachbarn; Wege kreuzen nie
  (von zwei kreuzenden Schrägen fällt eine). Jeder Knoten der Reihe 5 führt zum Boss.
  Jeder Knoten ist von unten erreichbar (sonst bekommt er eine Schräge).
- **Knoten** = EINE Schaltung + höchstens EIN Malus der Runde + Blind danach.
  Die Bahn sagt die Stufe (links Standard, Mitte Risiko, rechts Knebel — wie heute
  `OFFER_TIERS`): die Stufe zieht den Malus (`DealClause.Tier`) und die Klasse der Schaltung
  (Abschnitt 2). Der Malus ist eine heutige Malus-Klausel, unverändert, gilt nur seine Runde
  und liegt NIE im Schaltfeld.
- **Wählen**: Klick auf einen erreichbaren Knoten wählt, „Unterschreiben“ bucht: Malus wirkt,
  Schaltung liegt sofort im Schaltfeld (Platz R der Runde), die Runde beginnt.
  Der Blind bleibt in JEDER Runde Pflicht (unverändert `blind_value`, `effective_goal`).
- **Boss-Runde**: die drei Boss-Konditionen wie heute (`RouteChoiceView`, Seelen-Karte als
  Prämie unverändert). Bestanden: der Spieler wählt EINE seiner bis zu fünf Akt-Schaltungen,
  sie wird DAUERHAFT (Platz B des Akts, 4 Plätze für 4 Bosse vor dem letzten). Die übrigen
  verfallen mit dem Akt.
- **Keine Dinge als Lohn**: Deals zahlen keine Belohnungs-Karte mehr. Karten kommen aus
  Laden, Schwarzmarkt und Wetten.
- Eine dauerhaft besessene Schaltung liegt auf keiner Karte mehr aus; auf EINER Karte liegt
  jede höchstens einmal.

## 2. Die Schaltungen

`Circuit` (data/, Resource, Ids als `const`): `id`, `name`, `text`, `kind` (Farbe nach
Wertungsart: Geld, Energie, Mult, Basis, neutral weiß), `glyph`, `klass` (0–2 = Bahn),
`param` (für Familien), `needs_port`.

Erster Satz (Welle 1), mit der EINEN Stelle, an der jede wirkt:

| Id | Wirkung | Haken |
|---|---|---|
| `second_press` | Zweite Prägung je Runde | `GameRun.press_limit()` +1 |
| `ash_pays` | Ausgebrannte Karte zahlt $3 | `press_cards`: je `burned` `add_money(3)`, Ergebnis `ash` |
| `block_twice` | Block 1 wird zweimal gespielt, Block 5 gar nicht | neue `GameRun.hand_block(k)`, jede Stelle „Hand k = Block k“ fragt sie |
| `free_restock` | Erster Nachschub je Besuch gratis | `ShopController.next_restock_fee()` |
| `free_reroll` | Ein Schwarzmarkt-Neuwurf je Runde gratis | `GameRun.secret_reroll_cost()`, Zähler je Runde |
| `overshoot` | Je Überladungs-Stufe +1 Energie, Blind +10 % | `energy_per_stage()`, `_round_goal_factor()` |
| `bet_bonus` | Nebenwetten zahlen 25 % mehr | `side_bet_payout_factor()` |
| `overload` | Entladen: +1 Ladung je Karte, +1 Energie je Karte | `blind_count`-Aufruf in `press_cards`, `discharge_cost()` |
| `combo_mult:<key>` | Kombination X: +n Mult | Familie, je Kombination eine; `DiceScoring`-ctx |
| `combo_base:<key>` | Kombination X: +n Basis | Familie |
| `wage:<action>` | Geld für eine Handlung (Hand genommen, Neuwurf, Fumble überlebt …) | Familie, an den bestehenden Buchungen |

Die Familien füllen den Topf (15 Knoten je Akt). Zahlen sind vorläufig; geeicht wird mit
`tools/sim` nach Welle 1.

Später (Welle 4): `double_port` — „Der Charm an diesem Port löst zweimal aus, der Port
daneben bleibt leer.“ Braucht einen Port (`needs_port`), je Charm die Definition von
„zweimal“ und die Sperre in `charm_capacity()`/Kauf.

## 3. GameRun (core/)

- `path_map: Dictionary` — `nodes[row][lane]` = {circuit, malus, links: [lanes oben]},
  `path_at: Vector2i` (zuletzt genommener Knoten, Reihe −1 = Start).
- `roll_path_map(rng)` am Lauf- und Aktbeginn (in `advance_round`, wo heute `block_log.clear()`
  steht). `path_reachable()` → Lanes der nächsten Reihe. `path_view_state()` → alles fertig
  für die Ansicht (Namen, Texte, Farbe, Malus, Blind danach über die Rechnung von
  `blind_after_offer`, Zustand genommen/erreichbar/gesperrt/kommend).
- `take_path(lane) -> bool`: prüft Erreichbarkeit, `sign_clauses([malus])`,
  `akt_circuits[row] = id`, `block_log`, Signal `circuits_changed`. Ungültig = nichts gebucht.
- `akt_circuits: Array[String]` (5 Plätze, "" = leer), `permanent_circuits: Array[String]`
  (4 Plätze). `circuit_active(id)`, `circuit_param(id)`, `circuit_board_state()`.
- `solder_candidates()`, `solder(row) -> bool` nach bestandener Boss-Runde; danach
  `akt_circuits` leeren. `solder_pending` hält den Ladenbeginn auf, bis gewählt ist.
- Runden 1–5: `roll_route_offers` legt nichts mehr aus; `route_pending` wird zu „Knoten
  offen“. Boss-Runde unverändert `_roll_boss_offers`/`take_route`.
- Stirbt: `CARD_REWARD`, `roll_deal_reward`, `grant_deal_reward`, `signed_reward`,
  `DEAL_CARD_TIERS`, Bonus-Klauseln in der Auslage (`_draw_bonus`, `STANDARD_BONUSES`,
  `RISK_BONUSES`), Werbegeschenk (`TREAT_*`). Die Klausel-MECHANIKEN der Boni bleiben vorerst
  im Code, liegen nur nicht mehr aus. Winkeladvokat und Werbetrommel verlieren ihren Sinn →
  `Charm.NOT_OFFERED`, bis sie neu gedacht sind.
- Tests: `test/unit/test_path_map.gd` (Erreichbarkeit, keine Kreuzung, jeder Knoten erreichbar,
  keine Doppelten, dauerhafte fehlen), `test/unit/test_circuits.gd` (je Schaltung ihr Haken,
  Löten, Verfall am Aktwechsel).

## 4. Die LEITERBAHN im Hub (ui/)

- `PathMapView` (ui/): Hub-Seite wie die ÖFFNUNG (Platzhalter in `HubView`, Eine-Seite-Regel),
  steht, solange in Runde 1–5 ein Knoten offen ist. Kennt `GameRun` nur lesend
  (`open(path_view_state())`), meldet `node_selected(lane)` und `node_signed(lane)`.
- Bild wie der Entwurf: Start unten, Boss oben, Knoten 3 je Reihe, zweispurige Adern mit
  Fasen (genommene hell, erreichbare atmend, gesperrte dunkel). Knoten: Kartuschen-Zeichen
  in der Farbe der Schaltung, Name, darunter der Malus rot (Zeichen `DealIconView`).
  Unten die Auskunft „Unter dem Zeiger“ (voller Text, Blind danach samt Ampel) und die Taste
  „Unterschreiben“.
- Die Schaltungs-Zeichen: `CircuitIconView` (ui/, gezeichnet wie `DealIconView`), EINE
  Quelle für Karte, Kartusche (gebacken) und Auskunft.
- scene_root: `_sync_path_page` als EINER Abgleich je Bild; Kamera an die HUB-Station beim
  Aufschlagen; `_on_path_signed` bucht `take_path` und geht den Weg von `_on_route_signed`
  (Zurren, Rundenbeginn). `_fly_reward_cards`, `_sync_round_reward`,
  `HubView.set_round_reward` sterben. Die Hub-Startseite zeigt statt „Diese Runde: …“ die
  Schaltung der Runde; `BlockStripView` bleibt (Punkte je Runde).
- Tests: `test/integration/test_path_map_view.gd`. Probe `tools/godot_path_map_probe.gd`.

## 5. Das SCHALTFELD (ui/ meldet, table/ baut)

- Platz: zwischen Wett-Tresen und Chip-Tray, oben bündig und so hoch wie das Tray,
  10,8 Welt breit (405 Display-px). In `scene_root._setup_table_screen`: nach
  `place_side_bet_window` das Feld stellen, `TreasureChestView.placed_beside` mißt am Feld
  statt am Tresen; Tray und Akku-Bank rücken um Feld + Fuge (~12,2 Welt ≈ 460 px) nach
  rechts. Vorher messen, daß die Akku-Bank vor dem Anzeigerand endet (`_station_limit_x`
  klemmt sie sonst still schmaler) und was rechts davon steht.
- `CircuitBoardView` (ui/): malt nichts, meldet `PARTS` in Stations-Einheiten (Kopf, je
  Sockel R1–R5 links und B1–B4 rechts, Nummern, Zustandslichter, Kontaktleiste), `socket_at`,
  Hover. `CircuitBoardBody` (table/): Lackplatte, Stahl-Fase, Messingkante, Sockel mit
  Kontakten, Trennlicht, Schrift; `seat(state, hard)` ist der EINE Schreiber, `settle_hard`.
- `CircuitCartBody` (table/): die Kartusche „A · Glas“ (3,2 × 2,2 × 0,72): Lackkörper,
  Stahlrahmen, Zeichen unter Glas, Lichtsaum und Frontlicht in der Farbe; dauerhaft mit
  Messingklammern und Lötpunkten. Geteilte Meshes, Zeichen als gebackene Textur.
- Deck: neues ruhiges Feld bzw. `PcbDeckView`-Art für die Station; Ader Hub → Kontaktleiste
  (`LedStripView`, von Bild-unten).
- Lieferung (Buchung vor dem Licht): nach der Unterschrift läuft ein Komet Hub → Schaltfeld,
  an der Ankunft steigt die Kartusche aus ihrem Sockel. Löten: nach der Boss-Runde wählt
  der Spieler am Schaltfeld (Kamera fährt hin, modal wie eine Öffnung) eine Akt-Kartusche;
  sie fährt im Trage-Bogen auf ihren B-Platz, die Klammern schließen; die übrigen sinken.
- Auskunft: Hover über einer Kartusche schreibt Name und Wirkung in eine Zeile am Feld
  (überall, wo es steht); Klick aus der Ferne zoomt (Station CHIPS rahmt Feld ∪ Tray ∪ Bank).
- Harte Wege: Laufwechsel setzt hart; Lieferung und Löten mit Lauf-Marke.
- Tests: `test_circuit_board_view`, `test_circuit_board_body`. Probe `tools/godot_circuit_board_probe.gd`.

## 6. Echos am Wirkungsort (Welle 4)

Wo eine Schaltung wirkt, steht ein kleines Zeichen: PRÄGEN-Taste „2×“, NACHSCHUB „GRATIS“,
Neuwurf-Taste des ersten Fachs „0“, Kassette 1 „2×“ und Kassette 5 dunkel, Wett-Gewinn mit
„+25 %“, Entladen-Taste mit den neuen Kosten. Jedes Echo fragt `circuit_active`, kein
zweiter Zustand.

## 7. Wellen

1. **Kern** — `Circuit`, Karte, Buchung, Haken des ersten Satzes, Tests; Simulator-Lauf für
   Blind-Kurve und Karten-Einkommen ohne Belohnungs-Karten. Noch ohne Ansicht: die alte
   Deal-Wahl bleibt bis Welle 2 stehen (Schalter in `advance_round`).
2. **Leiterbahn** — `PathMapView`, `CircuitIconView`, scene_root-Weg, alte Deal-Wahl der
   Runden 1–5 samt Belohnungs-Karten entfernen.
3. **Schaltfeld** — Reihe verschieben, Feld, Kartuschen, Lieferung, Löten.
4. **Echos, `double_port`, Aufräumen** — tote Bonus-Auslage, Lexikon-Einträge
   („Schaltung“, „Leiterbahn“), CLAUDE.md-Punkte, Winkeladvokat/Werbetrommel neu oder fort.

Je Welle: Arbeit mit `-gselect`, EIN Suiten-Lauf am Ende, Boot nach scene_root-Änderungen,
Sichtprobe off-screen mit `--quit-after`.

## 8. Offen

- Bleibt der Blind in jeder Runde Pflicht (Annahme dieses Plans) oder nur beim Boss?
- Behält der Boss seine Seelen-Karte zusätzlich zum Löten (Annahme: ja)?
- Karten-Einkommen ohne Belohnungs-Karten: reicht der Laden? (Simulator, Welle 1)
- Namen im UI: „Schaltung“, „Schaltfeld“, „Leiterbahn“ (die LED-Adern heißen im Code
  schon so — im UI bisher nirgends).
- Darf dieselbe Schaltung in mehreren Akten dauerhaft werden, wenn sie gestapelt Sinn hat
  (Familien)? Annahme: nein.

## 9. Stand (2026-12-12, nach Welle 4)

**Gebaut** (Wellen 1–4): `Circuit` samt Katalog, Karte und Schaltungen in `GameRun`, Leiterbahn-Seite (`PathMapView`, `CircuitIconView`), Schaltfeld (`CircuitBoardView`, `CircuitBoardBody`, `CircuitCartBody`), Lieferung als Komet, Löten nach der Boss-Runde. Welle 4:
- **Karte ausgewogen**: höchstens `Circuit.MAX_COMBOS_PER_MAP` 5 Kombinations-Schaltungen je Karte, je Kombination eine (`GameRun._plan_combo_rows`: erst so viele, wie feste Schaltungen der Klasse fehlen, der Rest des Budgets je Einheit mit `PATH_COMBO_CHANCE` 0,6; `_draw_path_circuit` fällt auf andere Quellen zurück, nie auf eine zweite gleiche Kombination). Test `test_path_map.gd` (200 Seeds, auch mit gelöteten festen).
- **Neue feste Schaltungen, VORLÄUFIG** (der feste Topf war zu klein für 10 Knoten): Zinseszins (Standard, Rundenende +$1 je $10, `INTEREST_PER` 10, in `interest_income`), Restposten (Standard, +$1 je übrigem Würfel, `LEFTOVER_MONEY`, in `deal_unused_die_bonus`), Prämienschein (Knebel, Rundenauszahlung ×1,5, `PAYOUT_BONUS_FACTOR`, in `round_payout_factor`), Hehlerrabatt (Risiko, Schwarzmarkt-Ware −1 Energie, nie unter 1, `FENCE_CUT`, in `secret_offer_price`), Modulhändler (Risiko, Modul-Pakete im Laden ×0,6, `MODULE_DISCOUNT_FACTOR`, in `module_pack_shop_price`). Fester Topf jetzt Standard 7, Risiko 4, Knebel 3 (≥ 14 = 15 − 5 + 4, Test). Je ein Test in `test_circuits.gd`.
- **Seite**: Knoten-Name ist `Circuit.short` (Familien „Full House +20 Basis“), ein Grad für alle Namen (`NODE_FONT` 2,3 u) und alle Mali (`MALUS_FONT` 1,9 u); zu lang bricht zweizeilig um, ein einzelnes Wort schrumpft (`node_text_plan`); nie unter 1,7 bzw. 1,65 u. Gemessen kleinste Schrift 9,7 Bildschirm-px an der Hub-Station (1280 × 720). Die offene Seite zieht nach, wenn `path_view_state()` sich ändert (`scene_root._sync_path_page`). Test `test_path_map_view.gd` schickt jeden Malus und jeden Namen durch.
- **Echos**: `PressBenchView.press_title()` „PRÄGEN 1/2“ unter `second_press`; Entlade-Zahl und -Zeile über `GameRun.discharge_shots` (Überlast); NACHSCHUB „GRATIS“ (`ShopController.restock_price_text`); die Neuwurf-Taste des Schwarzmarkts nannte schon `secret_reroll_cost()` (0); der Wett-Gewinn rechnete schon über `side_bet_payout_factor` (Wettbonus); der Blind (Übersoll) läuft über `effective_goal`. Tests in `test_circuits.gd`.
- **Lexikon**: Begriffe Schaltung, Schaltfeld, Leiterbahn und die Kategorie „Schaltungen“ mit je angebotener Schaltung einem Eintrag `circuit:<id>`.
- **Aufräumen**: `tools/godot_hub_page_probe.gd` nimmt Knoten (`take_path`). Tote Reste der alten Deal-Auslage gefunden: nur `GameRun.pick_weighted_clause` (nur noch sein Test in `test_game_run.gd`) — stehen gelassen, weil ein Test es hält; `CARD_BONUS` lebt weiter (Boss-Karten, `sim_ban.gd`, Tests), `blind_after_offer` ebenso (Boss-Runde). `_fly_reward_cards` trägt die Seelen-Karte der Boss-Runde.

**Nicht gebaut**:
- **`block_twice`** bleibt in `Circuit.NOT_OFFERED`. `GameRun.hand_block(k)`/`round_blocks()` kennen ihn, der Tisch nicht: der Runden-Stapel ist eine flache Aneinanderreihung der Blöcke, und Sitz i des Trägers IST Stapel-Eintrag i. Doppelt Block 1 im Stapel hieße dieselben Instanzen zweimal auf dem Ladestreifen (ein Würfel wird nie zweimal gezeigt). Stellen: `scene_root.gd` `_load_round_blocks` (9811, baut `round_pool_kinds` aus `round_blocks()`), `_carrier_seats` (3771, „Platz i IST Deck-Eintrag i“), `_wanted_carrier_shift` (3685, leere Reihen aus `next_draw_index`), `_deck_seat_position` (9829), `_pool_tray_source` (9778), `_sync_pool_feeder` (4303 → `PoolFeederSled.feeder_state`, `pool_feeder_sled.gd:552`, Reihe = Block) und der Schluck am Hand-Ende `_swallow_dice` (3792, legt in die Ablage ab `_ablage_base()` = Stapelgröße). Nötig wäre eine Trennung Stapel-Eintrag ↔ Sitz (eine Sitz-Tabelle je Stapel-Eintrag, die der Träger, der Feeder und der Schluck fragen) plus ein Rückweg der Block-1-Würfel aus der Grube auf ihre Sitze statt in die Ablage; dazu `RoundEngine` gleichziehen. Das ist ein eigener Umbau des Ladestreifens, keine Kleinigkeit.
- **`double_port`** — Befund: Charms wirken über `GameRun.charm_ids()` aus `_resolved_charms()` (game_run.gd 272); jede Wertungs-Abfrage (`CharmEffects.*_at`, `die_charm_*`, Krits) läuft über diese Liste samt Dock-Position, `charm_slots()` bildet Position → Besitz-Platz ab (so blitzen die Pads). Eine Schaltung könnte dort einen zweiten Eintrag für den Charm an ihrem Port anhängen — die Totems (Papagei, Echo) zeigen, daß die Liste Kopien schon trägt. Das verdoppelt aber JEDE Wirkung des Charms, auch Ökonomie und Zählungen (`charm_ids().count(...)`: Album, Füllhorn, Schmuckkästchen, Galgenfrist u. a.), nicht nur die Wertung; ein gemeinsamer Punkt NUR für Wertungs-Charms fehlt (die Wertung bekommt `charm_ids` im ctx bzw. als Parameter von `DiceScoring`/`ScoreBreakdown`/`RoundEngine`, es gibt keinen eigenen Wertungs-Strom). Fehlt außerdem: Port-Wahl nach der Unterschrift (modal mit Kopfzeile wie `show_install_banner`), Sperre des rechten Nachbar-Ports in `buy`/Umsortieren samt Umgang mit einem dort sitzenden Charm, Anzeige am Projektor. Darum nicht gebaut und nicht im Katalog.

**Offen**: Zahlen der fünf neuen Schaltungen und von `PATH_COMBO_CHANCE` gegen den Simulator prüfen; `block_twice` und `double_port` wie oben.
