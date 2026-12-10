# Plan: Pakete 3 / 1, Glück raus, Würfel-Pakete als TAUSCH-ANGEBOTE

Spieler-Entscheid 2026-12-10. Zwei Wellen, jede endet mit grüner Suite und einem Boot.

**Überholt am selben Tag:** Welle A (Glück raus, Pakete 3 / 1) gilt; Welle B (Tausch-Angebote, Abschnitt 4) ist verworfen und wird von `docs/plan_seelen_karten.md` zurückgebaut.

## 1. Ziel

Der Spieler bekommt beim Öffnen eines Pakets genau EINE klare Entscheidung.

- Jedes Paket (Karten, Würfel, Module): **3 Optionen, 1 Wahl**. Keine Paketgrößen mehr, kein Glückswürfel.
- **Glück gibt es nicht mehr** — weder als Zahl noch als Würfel, Station, Klausel, Charm, Rune oder Wett-Gewinn.
- Ein **Würfel-Paket** zeigt drei fertige TAUSCH-ANGEBOTE: „dieser Würfel ersetzt jenen Würfel in Block n“. Der Spieler wählt eines oder keines. Den Sitz schlägt das Spiel nach einer festen, auf dem Schirm genannten Regel vor; wer es anders will, leitet für 1 Energie um.
- Pakete skalieren mit der RUNDE (Fortschrittsstufe aus der Rundenzahl), nicht mit Glück.

## 2. Entscheide (fest)

| Thema | Entscheid |
|---|---|
| Optionen / Wahlen | `PackChoice.OPTIONS` 3, `PackChoice.PICKS` 1, für alle drei Arten |
| Paketgröße | gestorben: `CardPack.size`, `DicePack.size`, `ModulePack.size`, alle `SIZE*`-Tabellen, „4er …“ im Namen |
| Fortschrittsstufe | `progress_tier()` = `clampi(1 + (round_number - 1) / ROUNDS_PER_TIER, 1, TIER_MAX)`, `ROUNDS_PER_TIER` 3 (die alte Leiter ohne Glücks-Klauseln) |
| Güte | bleibt (Standard / Edel / Royal), wirkt direkt statt über Glück (Abschnitt 4.3) |
| Rune Los | ersatzlos gestrichen (Spieler-Entscheid); es bleiben Echo, Schild, Ernte |
| Charm Glückspilz | gestrichen samt Modell |
| Wett-Gewinn Glück | gestrichen (`SideBet.Payout.LUCK`) |
| Neu mischen | bleibt für KARTEN-Pakete (1 Energie, Charm Neu gemischt), Würfel-Pakete mischen nie |
| Umleiten | 1 Energie (`GameRun.TRADE_REROUTE_ENERGY`), jeder Pool-Sitz erlaubt |

## 3. Welle A — Glück raus, Pakete 3 / 1

### 3.1 Glück (core/, data/)
Gestorben, mit allen Lesern und Tests:
- `GameRun`: `luck`, `temp_luck`, `add_luck`, `effective_luck`, `next_tier_luck`, `LUCK_PER_TIER`, `LUCKY_MUSHROOM_LUCK`, `LUCK_CLAUSES`, `TEMP_LUCK_CLAUSES`, `luck_die`, `luck_die_changed`, `sync_luck_die`, `luck_station_state`, `_roll_luck_die`, `_luck_roll`, `_luck_value`, `LOOSE_CONTACT_CAP`, `pack_luck`, `_free_hand_bonus`, `claim_lot`, `lot_claimed`, das +1 Glück in `advance_round`, `debug_cards(count, at_luck)` → Parameter `tier`.
- `LuckDie` (core/) samt `test_luck_die.gd`.
- `DealClause`: `LUCKY_PENNY`, `LUCKY_STREAK`, `LUCKY_CHILD`, `LUCKY_DAY`, `MATH_WEEK`, `SPECIAL_DELIVERY`, `LOADED_LUCK_DIE`, `FREE_HAND`, `UNLUCKY_NUMBER`, `LOOSE_CONTACT`, `UNLUCKY_PACT`, `TAG_LUCK` samt Farbe, `BONUS_CLASS`-Einträgen, `text_for`-Zeilen und Icons (`DealIconView`). Danach prüfen: jede Malus-Stufe und der Bonus-Topf reichen weiter für eine volle Auslage (sonst greift der Wiederholungs-Rückfall; ein Test hält die neuen Zahlen fest).
- `Charm.LUCKY_MUSHROOM` samt `assets/models/lucky_mushroom*` und Katalog-Tests.
- `Rune.LOT` samt Glyphe, `RuneEffects.LOT_LUCK`/`luck_for_take`, `TakeReport.lots`, `book_take_runes`-Anteil, `scene_root._play_rune_lots`, `FaceCardView.RUNE_EFFECTS`-Eintrag, Lexikon; `RoundEngine` zieht nach. Texte, die „vier Runen“ sagen, sagen „drei“.
- `SideBet.Payout.LUCK`, `LUCK_PRICE`, `reward_luck`, der `WARES`-Eintrag, Anzeige in `SideBetPanel`, `BetRewardBody`, `BetCardStack`.
- `PackChoice.die_face`, `die_value`, `free_bonus`.

Neu: `GameRun.ROUNDS_PER_TIER` 3 und `progress_tier()` wie in Abschnitt 2. `test_progress_tier.gd` wird auf die Rundenleiter umgeschrieben.

### 3.2 Glück (table/, ui/, scene_root)
Gestorben: `LuckDieView`, `LuckStationView`, `LuckStationBody`, ihre Tests und Proben (`tools/godot_luck_station_probe.gd`), in `scene_root` der ganze Block `_setup_luck_die` … `_handle_luck_drag_input`, `_luck_at`, `LUCK_*`, der Wurf-Takt (`_roll_luck_die_for`, `_on_luck_die_rolled`), der Debug-Knopf `_on_debug_luck_pressed`, die Glücks-Anzeige am Hub (`HubView`), `CaseShow.play_roll_hop`/`play_roll_land`/`play_pip` falls ohne weiteren Leser, in `PackChoiceView` `luck_px`, `luck_side`, `STAGE_ROLL`, `await_roll`, `awaiting_roll`, `die_landed`, `roll_skip_requested`, in `TableScreen` alles, was nur der Station oder dem Wurfplatz diente.

Der Platz der Glücks-Station: die **Akku-Bank rückt an ihre Stelle** (eine Fuge rechts neben dem Chip-Tray, ihre Größe bleibt; `scene_root._energy_bank_px`). Station CHIPS, ihre Klickzone, die ruhigen Deck-Felder und der ⚡-Komet (`TableScreen.energy_comet`) messen neu. Die Öffnungs-Rahmen der Kamera schließen keinen Wurfplatz mehr ein.

### 3.3 Pakete 3 / 1
- `PackChoice`: `const OPTIONS := 3`, `const PICKS := 1`; `picks` bleibt als Feld (= `PICKS`), `size` und `base_count` sterben.
- `CardPack`: Sorte + Güte. Preis = der bisherige 3er-Preis je Sorte und Güte, als feste Tabelle eingefroren (ein Test hält jede Zahl). `roll_contents(pack, rng)` liefert drei Karten, `front` bleibt Option 0. `info_body`: „3 Karten. Wähle 1.“ plus Garantie der Güte. Das Sonder-Paket gibt es nur noch in Standard.
- `DicePack`: Sorte + Güte. `PRICES` = normal 14, Seele 27, Material 21, Runen 21 (× `QUALITY_PRICE_FACTORS`). Name „Seelen-Paket · Edel“. `info_body`: Sorten-Zeile + „3 Angebote. Wähle 1.“ (Welle A noch „3 Würfel. Wähle 1.“).
- `ModulePack`: Stufe. Preis 10 × `GRADE_PRICE_FACTORS`. `purchase_module_pack` legt drei Module nach `pending_parts` und bucht `module_keeps += 1`; `last_module_roll` stirbt.
- `GameRun._open_pack`: drei Optionen, `picks` 1, kein Wurf. `_roll_dice_choice` würfelt drei Würfel.
- Laden (`ShopStock`), Nebenwetten (`reward_card_pair`/`reward_dice_pair` → die beste bezahlbare GÜTE; Mindestwerte an die neuen Preise), Simulator (`tools/sim/`), Debug-Wege ziehen nach.
- Körper (`CardPackView`): jede Hülle zeigt drei (drei Stanzlöcher, drei leuchtende Tasten, drei gefüllte Mulden, drei Module in den Röhren); Parameter und Tabellen, die eine Größe trugen, sterben.
- `PackChoiceView`: Kopf „Wähle 1 von 3“, steht sofort nach dem Enthüllen; `bay_layout` braucht nur noch drei in einer Reihe (die Fälle 2, 4, 5, 6 sterben samt Tests).
- Die Würfel-Öffnung arbeitet in Welle A noch mit der alten Zuordnung (eine Option auf einen Pool-Sitz), nur eben mit einer Wahl.

### 3.4 Inhalt nach Runde und Güte (statt Glück)
`DiceOffer.roll_pack_die(sort, tier, charm_ids, owned, soul, quality)`:
- Seelen-Chance `pack_soul_chance(quality, tier)` = min(0,15 + 0,18 × Güte + 0,09 × (Stufe − 1), 0,75)
- Runen-Chance `pack_rune_chance(quality, tier)` = min(0,15 + 0,09 × Güte + 0,045 × (Stufe − 1), 0,50)

Das sind die alten Kurven (Güte = +0/+6/+12 Glück, eine Stufe = drei Runden = +3 Glück). Karten-Pakete: die Güte entscheidet wie bisher Kartengrößen und Garantie; wo `pack_luck` sonst noch gelesen wurde, tritt dieselbe Umrechnung an seine Stelle oder der Leser stirbt.

## 4. Welle B — Würfel-Pakete als TAUSCH-ANGEBOTE

### 4.1 Die Regel (`DiceTrade`, core/, statisch, ohne Nodes)
- `lead_digit(dice) -> int`: die häufigste End-Ziffer über alle Seiten des Blocks; Gleichstand → die höhere Ziffer.
- `fit(die, digit) -> int`: Seiten des Würfels mit dieser End-Ziffer.
- `weakest(dice, digit) -> int`: der Sitz mit dem kleinsten Schlüssel, aufsteigend verglichen: [hat Seele, Material-Seiten + Runen, `fit`, Augensumme, Sitz].
- `propose(option, pool, block_size, taken) -> Dictionary`: je Block (leere fallen aus) ist der Kandidat sein `weakest` (Sitze in `taken` ausgenommen). Gewinn eines Blocks = [`fit(option) − fit(alt)`, Augensumme neu − alt], absteigend verglichen; Gleichstand → der kleinere Block. Ergebnis `{pool_index, block, digit, fit_delta, eyes_delta}`; leer, wenn kein Sitz frei ist.
- `describe(option, pool, pool_index, block_size) -> Dictionary`: dieselben Felder für einen BELIEBIGEN Sitz (Umleiten).
- `line(trade) -> String`: „Block 2 · +2 × 5er · Augen +7“ (Vorzeichen immer; ohne Ziffern-Änderung nur die Augen).
- Die Regel als ein Satz für den Schirm: `RULE_TEXT` „Ersetzt den schwächsten Würfel des Blocks, dem er am meisten bringt.“

Die drei Angebote eines Pakets zielen auf drei verschiedene Sitze (`taken` wächst in Options-Reihenfolge).

### 4.2 Buchung (`GameRun`)
- `dice_trades(choice) -> Array`: je Option ihr Vorschlag, frisch aus dem Pool von JETZT gerechnet (reine Abfrage; ein Wett-Paket kann warten, während der Pool sich ändert).
- `trade_reroute_cost(choice, option_index, pool_index) -> int`: 0 auf dem Vorschlag, sonst `TRADE_REROUTE_ENERGY`.
- `confirm_dice_trade(choice, option_index, pool_index) -> Dictionary`: prüft Auswahl, Sitz und Energie, bucht die Energie, schreibt per `become` in die Pool-Instanz, EIN `pool_changed`; Ergebnis `{option, option_index, pool_index, replaced, energy}`. `option_index` −1 = „Nichts nehmen“ (schließt, leeres Ergebnis mit `closed` wahr). Ungültig = nichts gebucht.
- `confirm_dice_choice` und die Mehrfach-Zuordnung sterben.

### 4.3 Die Seite ÖFFNUNG für Würfel (`PackChoiceView`, `AuslageBody`, scene_root)
Drei Buchten in einer Reihe. Jede Bucht ist ein ganzes Angebot:
- oben der neue Würfel (Körper im versenkten Sitz) und sein Netz,
- darunter der Streifen ERSETZT: das kleine Netz des alten Würfels, „Block n“ und die Zeile aus `DiceTrade.line` (Ziffern-Gewinn grün, Verlust rot),
- im Kopf der Seite Name, „Wähle 1 von 3“ und klein `DiceTrade.RULE_TEXT`.

Verhalten:
- **Zeiger über einer Bucht**: das Display zeigt den VERGLEICH (die vorhandene `DieCardView.show_compare` + Block-Matrix mit dem Tausch zur Probe), der alte Würfel im Vorrat trägt den roten Saum und ist gedimmt (`ASSIGN_DOOMED_RIM`), die Kassette seines Blocks leuchtet.
- **Klick auf eine Bucht**: wählt das Angebot (Gold-Saum); ohne Zeiger zeigt das Display die Wahl.
- **Tasten**: „Tauschen“ (scharf mit Wahl; umgeleitet „Tauschen · 1 Energie“) und „Nichts nehmen“.
- **Umleiten**: mit gewähltem Angebot leitet ein Tipp auf einen anderen Vorrats-Würfel das Angebot dorthin um; Streifen, Vergleich und Marken folgen, der Streifen sagt „UMGELEITET · 1 Energie“. Rechtsklick oder ein Tipp auf den Streifen stellt den Vorschlag wieder her. Ohne Energie bleibt der Tipp wirkungslos und die Auskunft sagt es. Ohne gewähltes Angebot heftet der Tipp wie bisher einen Vorrats-Würfel an.
- Gezogen wird nichts mehr: der Zieh-Weg der alten Zuordnung, der schwebende Entwurf über dem Sitz und `PackChoiceView.assign`/`unassign`/`arm`/`assignments` sterben. scene_root behält EINEN Schreiber der Marken (heute `_sync_assign_bodies`/`_apply_assign_marks`), gespeist aus Zeiger > Wahl.
- **Bestätigt**: erst buchen (`confirm_dice_trade`), dann die vorhandene Zeremonie für EIN Paar: der alte Sitz sinkt per Hebebühne, der neue Würfel fliegt im Trage-Bogen, die zwei übrigen zieht der Tisch ein, die Kamera kehrt heim.
- Aufplatzen, Fall auf die Buchten, harte Wege (`_settle_pack_openings`, `_burst_seen`) und der Kamera-Rahmen Hub ∪ Pool-Feld bleiben.

Die Bucht meldet ihre neuen Teile wie gehabt (`parts_px`: je Bucht zusätzlich `victim` und `line`); ui/ fasst keine Körper an.

### 4.4 Tests und Probe
- `test/unit/test_dice_trade.gd`: Leitziffer samt Gleichstand, schwächster Würfel (Seele schützt, Material/Rune schützt), bester Block, drei verschiedene Sitze, leere Blöcke, `line`.
- `test/unit/test_pack_choice.gd`: `dice_trades`, `confirm_dice_trade` (Vorschlag gratis, Umleiten kostet, ohne Energie nichts gebucht, „Nichts nehmen“).
- `test/integration/test_pack_choice_view.gd`: drei Buchten samt `victim`/`line`, Wahl, Tasten-Zustände, Umleiten-Text.
- Probe `tools/godot_trade_opening_probe.gd` → `E:/Generated Images/Fumble/paket_tausch_2026-12-10/` (Ruhe, Zeiger über Angebot, gewählt, umgeleitet).

## 5. Doku
Jede Welle zieht die CLAUDE.md-Dateien nach: in der Wurzel ein neuer Punkt *Pakete sind 3 / 1, Glück ist gestorben* (Welle A) und *Würfel-Pakete sind TAUSCH-ANGEBOTE* (Welle B), die sagen, was in älteren Punkten Geschichte ist; die Punkte *Der GLÜCKSWÜRFEL* und die Glücks-Absätze in `scripts/core/CLAUDE.md` und `scripts/data/CLAUDE.md` schrumpfen auf einen Sterbe-Vermerk. Dieser Plan bekommt am Ende einen Abschnitt „Stand und Offenes“.

## 6. Lauf-Regeln für die Umsetzung
- Während der Arbeit nur einzelne Testskripte per `-gselect`; die volle Suite genau EINMAL am Ende der Welle, danach ein Boot (`--quit-after 200`), weil `scene_root.gd` angefaßt ist.
- Jeder Godot-Lauf im Vordergrund mit Timeout und `--quit-after`; nie im Hintergrund. `--import` einmal nach dem Löschen/Anlegen globaler Klassen.
- Nach der Suite das Log auf `Ignoring|Parse Error` prüfen, bevor eine Zahl gemeldet wird.
- Kommentare kurz und deutsch; nichts committen.

## 7. Stand und Offenes (Welle A, 2026-12-10)
Welle A steht; Welle B steht (siehe unten).

- Gestorben: `luck` samt Lesern, `LuckDie`, `LuckDieView`, `LuckStationView`, `LuckStationBody`, ihre Tests und `tools/godot_luck_station_probe.gd`, elf Glücks-Klauseln samt `TAG_LUCK` (danach 35 Boni; Malus Stufe 1/2/3 11/12/8, Boss 7), der Glückspilz (Modelldateien gab es keine), die Rune Los, `SideBet.Payout.LUCK`, Glücks-Anzeige am Hub, Debug-Knopf, Lexikon-Einträge, `last_module_roll`.
- Preise (Tests halten jede Zahl): Karten Zahlen 9/12/17, Material 11/15/21, Runen 13/18/25, Sonder 25; Würfel normal 14/24/39, Seele 27/46/76, Material und Runen 21/36/59; Modul-Paket 10/14/19/26.
- Abweichungen vom Plan: `reward_card_pair`/`reward_dice_pair` heißen `reward_card_quality`/`reward_dice_quality`; `TableBankView` stapelt drei Hüllen je Paket (`STACK_HULLS` 3); bei einer Wahl löst ein neuer Tipp die alte Karte ab; die Breite der Akku-Bank steht als `scene_root.ENERGY_BANK_WIDTH_SHARE` 0,6.
- Offen: die Akku-Bank auf dem neuen Platz ist nicht im Bild geprüft (kein Sichtlauf), ebenso Station CHIPS und ⚡-Komet; die Glückswürfel-Texte im historischen Blender-Entwurf `tools/blender_shop_counter_refine.py` stehen noch.

### Welle B (2026-12-10)
- Gebaut: `DiceTrade` (core/), `GameRun.dice_trades`/`trade_reroute_cost`/`confirm_dice_trade`, `TRADE_REROUTE_ENERGY` 1; `PackChoiceView` mit drei Buchten samt Streifen ERSETZT, Regel im Kopf, Tasten „Tauschen“/„Nichts nehmen“, Vergleich Zeiger > Wahl; scene_root mit EINEM Schreiber der Pool-Marke (`_sync_trade_marks`, die Kassette des Blocks rot), Umleiten per Tipp, Rechtsklick stellt her, Buchung zuerst, Zeremonie für EIN Paar; `DicePack.CHOICE_LINE` „3 Angebote. Wähle 1.“; Simulator bucht über `confirm_dice_trade`.
- Gestorben: `confirm_dice_choice`, der ganze Entwurf in `PackChoiceView` (assign/arm/held_option) und in scene_root (`_assign_live`, `_handle_assign_input`, `_sync_assign_bodies`, `_assign_option`, `_end_assign_gesture`, `_confirm_dice_assignments`, `ASSIGN_SPEED`).
- Abweichungen: ein Tipp auf den Streifen stellt den Vorschlag nur her, wenn die Bucht gewählt und umgeleitet ist, sonst wählt er sie; ohne Energie bleibt eine Umleitung in der Ansicht stehen, aber „Tauschen“ ist gesperrt (scene_root fragt vorher und meldet `deny_reroute`).
- Gemessen (1280 × 720): Bucht 332,9 × 618,4 Display-px, Netz-Zelle 73,1 Display-px, Streifen 320,6 × 261,0, Opfer-Netz 154,1 × 114,7.
- Offen: die Regel im Kopf ist sehr klein; sind alle Blöcke gleich (Laufbeginn), landen alle drei Vorschläge in Block 1; die Zeremonie des Tauschs selbst ist nicht im Bild geprüft.
