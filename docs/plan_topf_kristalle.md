# Plan: Der Topf sammelt Kristalle

Stand 2026-12-18: beschlossen, im Bau. Ersetzt Abschnitt 3 (Topf, Reihe, Auszahlen) von `plan_apparate_und_topf.md`; Etappe, Boss, Fumble-Punkte und Expansions bleiben, wie sie dort stehen. `[V]` = Zahl, die der Simulator eicht.

## 1. Warum
- In den ersten Runden deckte der Wert einer Überladung keine Ware außer Geld: der Topf zeigte nur Chips.
- Auszahlen ging jederzeit und kostete nur die halbe Reihe; sofort auszahlen war immer richtig.

## 2. Regeln (vom Spieler entschieden)
1. **Kristalle statt Ware.** Der Topf hält je Sorte eine Zahl Kristalle: Geld, Energie, Stations-Münze, Ware (Stempel oder Modul). Fertige Stücke liegen nie im Topf.
2. **Einzahlen.** Jede neu erreichte Überladung n zahlt einmal je Runde `aufrunden(Zufall(2…5) × n × Faktor)` Kristalle EINER Sorte. Die Sorte ist vorab gezogen (Chancen wie bisher, ohne Deckungs-Prüfung: jede Sorte fällt von Runde 1 an), der Zufall fällt beim Einzahlen.
3. **Faktor.** Beginnt bei ×1, +0,5 je stehen gelassener Runde, höchstens ×3. Er wirkt nur auf das Einzahlen, nie auf das Umwandeln.
4. **Entscheidung.** Nur am Ende einer geschafften Runde, nach „Runde beenden“ und VOR der Kassieren-Seite: NEHMEN oder STEHEN LASSEN. Während der Runde und im Laden gibt es kein Auszahlen mehr.
   - NEHMEN wandelt je Sorte so viele ganze Stücke um, wie die Kristalle decken; der Rest bleibt als Saat im Topf. Der Faktor fällt auf ×1.
   - STEHEN LASSEN: Faktor +0,5.
5. **Fumble.** Zerstört die Hälfte der Kristalle jeder Sorte (abgerundet behalten) und senkt den Faktor um 1,0, nie unter ×1. Die Punkte-Regel des Fumbles bleibt.
6. **Boss.** Der Sieg zahlt Überladung `BOSS_POT_NUMBER + postponed` wie jede andere ein; danach dieselbe Entscheidung.

## 3. Meine Festlegungen
- **Preise in Kristallen** `[V]`, geeicht: $1 = 2, 1 Energie = 4, Stations-Münze 16, Stempel/Modul 12 (Messung in `balance_topf_expansions.md`, Abschnitt Topf). Ziel des Simulators: Topf-Einkommen des Gierig-Bots wie bisher rund $16 je Runde, 2–3 Münzen je 20 Runden; „stehen lassen“ muß in einem Teil der Lagen besser sein als „immer nehmen“.
- Energie über dem Speicher-Deckel wird beim Nehmen wie bisher zu Geld (`POT_ENERGY_MONEY`).
- Ware: je Stück zur Hälfte Stempel, zur Hälfte Modul, gewürfelt beim NEHMEN.
- Leerer Topf nach geschaffter Runde kommt nicht vor (Balken 1 zahlt immer); die Entscheidung steht also nach jeder geschafften Runde.
- **Wörter**: Kristalle; FAKTOR (ex Reihe, bleibt weiß); NEHMEN / STEHEN LASSEN. „Reihe“ und „Auszahlen“ sind für den Topf tot.
- **Farben** der Kristalle: Geld grün, Energie violett, Münze und Ware in den Farben, die `NextWareView` heute für sie führt.

### Was an den alten Regeln hing
| Ding | neu |
|---|---|
| Backup (Regel) | Ein Fumble zerstört nur ein Viertel der Kristalle (`BACKUP_POT_LOSS` 0,25) und senkt den Faktor nicht. |
| Inkrement | Einzahlen: +{v} % Kristalle. `[V]` |
| Redundanz | Fumble: Kristall-Verlust −{v} Prozentpunkte. |
| Archiv | Rundenbeginn: Kristalle im Topf +{v} %. |
| Freigabe | +{v} Mult je halbem Schritt des Faktors über ×1 (0–4). `[V]` |
| Wartungsvertrag | Topf stehen lassen: +${v}. |
| Snapshot | Nehmen: +{v} % Kristalle vor dem Umwandeln. `[V]` |
| Cold Storage (Firmware) | Fumbles zerstören keine Kristalle, der Faktor fällt dabei auf ×1. Nehmen nur in der Entscheidung nach einem Boss. |
| Live-System (Firmware) | Der Topf wird nie genommen (keine Entscheidung, der Faktor steigt von selbst). Jede Hand zählt +{LIVE_PER_CRYSTAL} % je Kristall `[V]`. Nach jedem Boss leer. |
| Rollback | Die Kristalle halbieren sich wie bisher (`ROLLBACK_POT_SHARE`), der Faktor bleibt. |
| Schornsteinfeger | Erster Fumble der Runde: keine Punkte verloren, der Faktor hält, die Kristalle halbieren sich. |

## 4. Schnittstelle (core)
`Pot`:
- `crystals: Dictionary` (Sorte → int), `keeps: int` (0…`MAX_KEEPS` 4), `next_ware`.
- `factor() -> float` = 1 + `KEEP_GAIN` × keeps. `ROLL_MIN` 2, `ROLL_MAX` 5, `PRICE` je Sorte.
- `draw_next(rng)`, `range_for(number, factor, bonus) -> Vector2i` (kleinste, größte Zahl), `deposit(number, factor, bonus, rng) -> {number, ware, amount, roll}`.
- `shatter(share) -> Dictionary` (Verlust je Sorte), `lower(steps)`, `keep()`, `take(bonus) -> {pieces: {Sorte → int}, left: {…}}` (setzt keeps 0), `clear()`, `total()`, `pieces()` (ganze Stücke je Sorte), `is_empty()`.

`GameRun`:
- `pot_decision_pending: bool`, gesetzt, sobald die Runde geschafft endet (auch Boss-Sieg), gelöscht von `take_pot()` / `keep_pot()`; solange sie steht, bucht die Kassieren-Seite nicht und `advance_round` nicht. Mit Live-System oder gesperrtem Cold Storage entscheidet `GameRun` selbst (`keep`), die Flagge steht nie.
- `take_pot(rng) -> {money, energy, energy_money, coins, packs, parts, left, factor_before}` bucht alles wie `cash_out_pot` bisher; `keep_pot() -> {factor_before, factor, money}`.
- `pot_take_refusal() -> String`, `pot_state()` neu: `{crystals, pieces, total, factor, factor_next, keeps, max_keeps, next_ware, next_number, next_range, prices, decision, take_refusal}`.
- `pay_overcharge(old, new, rng)` ohne Reihen-Parameter; `book_fumble` und `resolve_failed_reroll` melden `{pot_lost: {Sorte → int}, factor_before, factor}`.
- Fort: `cash_out_pot`, `pot_cash_allowed`, `pot_cash_refusal`, `pot_streak`, `streak_gain`, `cash_cost`, `Pot.steps`, `STEP_GAIN`, `WARE_PRICE`, `MONEY_PER_VALUE`, `covers`, `worth`.

`RoundEngine`/Simulator: `finish_round` setzt die Entscheidung; Bots beantworten `want_take_pot(sim) -> bool` (ersetzt `want_cash_out`).

**Gebaut, Abweichungen und Ergänzungen (Stand Regeln):**
- `GameRun.open_pot_decision() -> Dictionary` öffnet die Entscheidung; scene_root ruft es, sobald eine normale Runde geschafft endet (vor der Kassieren-Seite), `grant_boss_reward` ruft es selbst (Beleg unter `reward["decision"]`). Idempotent je Runde, `apply_round_start_charms` setzt zurück. Bei Live-System bzw. Cold Storage außerhalb eines Boss-Siegs läßt es selbst stehen und liefert den Beleg von `keep_pot` mit `auto: true`; sonst `{}` und `pot_decision_pending` steht. `advance_round` tut nichts, solange sie steht.
- `pot_take_refusal()`: `"no_decision"` ohne offene Entscheidung, sonst der Grund des Rigs oder `""`. `pot_state()["take_refusal"]` ist derselbe Wert.
- `take_pot` liefert zusätzlich `uids` (eingelagerte Stempel) und `pieces` (`{Sorte → int}`); `money` sind nur die Geld-Stücke, `energy_money` kommt dazu.
- `pot_state()` zusätzlich `missing`, `bars_paid`, `bars`, `boss_number`; `next_number` ist 0 (und `next_range` `Vector2i.ZERO`), wenn nichts mehr einzahlt; in der Boss-Runde die Boss-Nummer.
- `Pot`: Sorten-Schlüssel sind `WARE_MONEY/ENERGY/COIN/GOODS`, `PRICE` ganzzahlig; `lower(steps)` zählt halbe Schritte (ein Fumble = 2); dazu `amount_for(roll, number, factor, bonus)`, `factor_of(keeps)`, `empty_crystals()`, `pieces(bonus := 0.0)`.
- `book_fumble` / `resolve_failed_reroll`: `pot_halved`, `steps_before`, `steps_after` sind fort.
- `rig_round_begin`: statt `pot_money`/`pot_energy` jetzt `pot_crystals` (`{Sorte → int}`, Archiv) und `pot_added` (Summe). `last_leg_pot_cleared` ist `{Sorte → int}` (Live-System; der Faktor fällt dort mit auf ×1).
- `ExpansionRig`: `pot_locked(boss_win := false)`, `pot_auto_keep(boss_win)`, `fumble_keep_loss(keeps)`, `deposit_bonus()`, `take_bonus()`, `keep_income()`; fort: `note_boss_offer`, `cold_locked`, `streak_gain`, `streak_survives_fumble`, `cash_cost`. Der Wartungsvertrag zahlt beim Stehenlassen (auch selbsttätig), nicht mehr am Rundenende. Rig-Fakten `crystals` (Summe) und `keeps`. `Patch.LIVE_PER_CRYSTAL` (Prozent je Kristall).
- `RoundEngine`: `cash_out` fort, dafür `take_pot()` / `keep_pot()`; `finish_round` liefert `pot_auto`.

## 5. Tisch und Fenster
- **Glasboden** (`PotFloorBody`): Kristalle je Sorte als Haufen in ihrer Farbe, Größe aus der Zahl (gedeckelte Stückzahl, kein Körper je Kristall). Einzahlen: Kristalle fallen auf die Platte. Fumble: die Hälfte zerspringt. Nehmen: die Platte hebt sich, die Kristalle werden zu ihren Stücken und reisen wie bisher (Geld und Energie als Licht, Münze/Stempel/Modul als Körper). Stehen lassen: der Faktor pulst.
- **Topf-Feld im Hub** (`PotPanelView`): FAKTOR ×n, je Sorte „Kristalle / Preis“ samt ganzer Stücke (z. B. „Münze 21/16 · 1“), nächste Überladung mit Sorte und Spanne („violett 10–25“). Die Taste AUSZAHLEN entfällt.
- **Entscheidung**: Karte in der Grube nach dem Muster der Boss-Karte (`BossOfferView`): links, was NEHMEN jetzt bringt (Stücke je Sorte, Rest), rechts STEHEN LASSEN mit dem neuen Faktor und der Spanne der nächsten Runde. Modal; ein Klick entscheidet, danach die Kassieren-Seite.
- `NextWareView`: Sorte und Spanne der nächsten Einzahlung.
- Lexikon, Charm- und Patch-Texte, `rig.explain`.

## 6. Bau
1. **Regeln** (core, data, RoundEngine, tools/sim, Unit-Tests): Abschnitte 2–4, Patches, Simulator-Bots (`immer nehmen`, `nie`, `ab Faktor n`, `ab Kristallzahl`).
2. **Tisch** (table, ui, scene_root, Integrations-Tests, Lexikon): Abschnitt 5.
3. **Eichen**: Preise und `[V]`-Werte, Bericht in `balance_topf_expansions.md` (Abschnitt Topf neu schreiben).
4. CLAUDE.md-Absätze (Wurzel, core, table, ui) umschreiben; ein voller Suiten-Lauf.
