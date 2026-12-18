# Plan: Der Topf sammelt Kristalle

Stand 2026-12-18: gebaut; Einzahlung gemischt je Kristall, ganze Münzen, Auskunft in der Kopfzeile der Grube. Ersetzt Abschnitt 3 (Topf, Reihe, Auszahlen) von `plan_apparate_und_topf.md`; Etappe, Boss, Fumble-Punkte und Expansions bleiben, wie sie dort stehen. `[V]` = Zahl, die der Simulator eicht.

## 1. Warum
- In den ersten Runden deckte der Wert einer Überladung keine Ware außer Geld: der Topf zeigte nur Chips.
- Auszahlen ging jederzeit und kostete nur die halbe Reihe; sofort auszahlen war immer richtig.

## 2. Regeln (vom Spieler entschieden)
1. **Kristalle statt Ware.** Der Topf hält je Sorte eine Zahl Kristalle: Geld, Energie, Ware (Stempel oder Modul); sie liegen gemischt in EINEM Haufen. Dazu ganze Stations-Münzen. Fertige Stücke außer der Münze liegen nie im Topf.
2. **Einzahlen.** Jede neu erreichte Überladung n zahlt einmal je Runde `aufrunden(Zufall(2…5) × n × Faktor)` Kristalle. Jeder Kristall zieht seine Sorte beim Einzahlen selbst (`Pot.DRAW_CHANCE`: Geld 50, Energie 28, Ware 20, Münze 2 Prozent); fällt „Münze“, liegt statt des Kristalls eine ganze Stations-Münze im Topf. Vorab steht also nur die Spanne fest, nie die Sorte.
3. **Faktor.** Beginnt bei ×1, +0,5 je stehen gelassener Runde, höchstens ×3. Er wirkt nur auf das Einzahlen, nie auf das Umwandeln.
4. **Entscheidung.** Nur am Ende einer geschafften Runde, nach „Runde beenden“ und VOR der Kassieren-Seite: NEHMEN oder STEHEN LASSEN. Während der Runde und im Laden gibt es kein Auszahlen mehr.
   - NEHMEN wandelt je Sorte so viele ganze Stücke um, wie die Kristalle decken, und nimmt alle Münzen ohne Preis mit; der Rest bleibt als Saat im Topf. Der Faktor fällt auf ×1.
   - STEHEN LASSEN: Faktor +0,5.
5. **Fumble.** Zerstört die Hälfte der Kristalle jeder Sorte (abgerundet behalten) und senkt den Faktor um 1,0, nie unter ×1. Münzen überstehen jeden Fumble (auch Rollback und Live-System-Leerung). Die Punkte-Regel des Fumbles bleibt.
6. **Boss.** Der Sieg zahlt Überladung `BOSS_POT_NUMBER + postponed` wie jede andere ein; danach dieselbe Entscheidung.

## 3. Meine Festlegungen
- **Preise in Kristallen** `[V]`: $1 = 2, 1 Energie = 4, Stempel/Modul 12 (Messung in `balance_topf_expansions.md`, Abschnitt Topf). Die Münze hat keinen Preis.
- **Der Faktor wirkt auf die Münzen nur mittelbar**: er vervielfacht die Zahl der Kristalle einer Einzahlung, jeder davon hat dieselbe Münz-Chance. Inkrement ebenso; Snapshot und Archiv wirken nur auf Kristalle.
- Energie über dem Speicher-Deckel wird beim Nehmen wie bisher zu Geld (`POT_ENERGY_MONEY`).
- Ware: je Stück zur Hälfte Stempel, zur Hälfte Modul, gewürfelt beim NEHMEN.
- Leerer Topf nach geschaffter Runde kommt nicht vor (Balken 1 zahlt immer); die Entscheidung steht also nach jeder geschafften Runde.
- **Wörter**: Kristalle; FAKTOR (ex Reihe, bleibt weiß); NEHMEN / STEHEN LASSEN. „Reihe“ und „Auszahlen“ sind für den Topf tot.
- **Farben** der Kristalle: Geld grün, Energie violett, Ware türkis (`PotReadoutView.tint`); die Münze ist der Kupfer-Körper der Stations-Münze.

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
| Live-System (Firmware) | Der Topf wird nie genommen (keine Entscheidung, der Faktor steigt von selbst). Jede Hand zählt +{LIVE_PER_CRYSTAL} % je Kristall `[V]`. Nach jedem Boss leer; seine Münzen gehen dabei an die Station. |
| Rollback | Die Kristalle halbieren sich wie bisher (`ROLLBACK_POT_SHARE`), der Faktor bleibt. |
| Schornsteinfeger | Erster Fumble der Runde: keine Punkte verloren, der Faktor hält, die Kristalle halbieren sich. |

## 4. Schnittstelle (core)
`Pot`:
- `crystals: Dictionary` (Sorte → int, `WARES` = Geld, Energie, Ware), `coins: int`, `keeps: int` (0…`MAX_KEEPS` 4).
- `factor() -> float` = 1 + `KEEP_GAIN` × keeps. `ROLL_MIN` 2, `ROLL_MAX` 5, `PRICE` je Sorte, `DRAW_CHANCE` je Sorte samt `COIN`.
- `draw_kind(rng)` (Sorte EINES Kristalls), `range_for(number, factor, bonus) -> Vector2i` (kleinste, größte Zahl), `deposit(number, factor, bonus, rng) -> {number, amount, roll, added: {Sorte → int}, coins}`.
- `shatter(share) -> Dictionary` (Verlust je Sorte, Münzen bleiben), `lower(steps)`, `keep()`, `take(bonus) -> {pieces: {Sorte → int}, left: {…}, coins}` (setzt keeps 0 und coins 0), `left_after(bonus)`, `clear()` (nur Kristalle), `total()` (nur Kristalle), `pieces()` (ganze Stücke je Sorte), `is_empty()` (keine Kristalle, keine Münze).

`GameRun`:
- `pot_decision_pending: bool`, gesetzt, sobald die Runde geschafft endet (auch Boss-Sieg), gelöscht von `take_pot()` / `keep_pot()`; solange sie steht, bucht die Kassieren-Seite nicht und `advance_round` nicht. Mit Live-System oder gesperrtem Cold Storage entscheidet `GameRun` selbst (`keep`), die Flagge steht nie.
- `take_pot(rng) -> {money, energy, energy_money, coins, packs, parts, left, factor_before}` bucht alles wie `cash_out_pot` bisher; `keep_pot() -> {factor_before, factor, money}`.
- `pot_take_refusal() -> String`, `pot_state()`: `{crystals, coins, pieces, left, total, factor, factor_next, keeps, max_keeps, next_number, next_range, prices, decision, take_refusal}`.
- `pay_overcharge(old, new, rng)` ohne Reihen-Parameter; `book_fumble` und `resolve_failed_reroll` melden `{pot_lost: {Sorte → int}, factor_before, factor}`.
- Fort: `cash_out_pot`, `pot_cash_allowed`, `pot_cash_refusal`, `pot_streak`, `streak_gain`, `cash_cost`, `Pot.steps`, `STEP_GAIN`, `WARE_PRICE`, `MONEY_PER_VALUE`, `covers`, `worth`.

`RoundEngine`/Simulator: `finish_round` setzt die Entscheidung; Bots beantworten `want_take_pot(sim) -> bool` (ersetzt `want_cash_out`).

**Gebaut, Abweichungen und Ergänzungen (Stand Regeln):**
- `GameRun.open_pot_decision() -> Dictionary` öffnet die Entscheidung; scene_root ruft es, sobald eine normale Runde geschafft endet (vor der Kassieren-Seite), `grant_boss_reward` ruft es selbst (Beleg unter `reward["decision"]`). Idempotent je Runde, `apply_round_start_charms` setzt zurück. Bei Live-System bzw. Cold Storage außerhalb eines Boss-Siegs läßt es selbst stehen und liefert den Beleg von `keep_pot` mit `auto: true`; sonst `{}` und `pot_decision_pending` steht. `advance_round` tut nichts, solange sie steht.
- `pot_take_refusal()`: `"no_decision"` ohne offene Entscheidung, sonst der Grund des Rigs oder `""`. `pot_state()["take_refusal"]` ist derselbe Wert.
- `take_pot` liefert zusätzlich `uids` (eingelagerte Stempel) und `pieces` (`{Sorte → int}`); `money` sind nur die Geld-Stücke, `energy_money` kommt dazu; `coins` sind alle Münzen des Topfs.
- `pot_state()` zusätzlich `missing`, `bars_paid`, `bars`, `boss_number`; `next_number` ist 0 (und `next_range` `Vector2i.ZERO`), wenn nichts mehr einzahlt; in der Boss-Runde die Boss-Nummer.
- `Pot`: Sorten-Schlüssel sind `WARE_MONEY/ENERGY/GOODS`, die Münze ist `Pot.COIN` (nur in `DRAW_CHANCE`), `PRICE` ganzzahlig; `lower(steps)` zählt halbe Schritte (ein Fumble = 2); dazu `amount_for(roll, number, factor, bonus)`, `factor_of(keeps)`, `empty_crystals()`, `pieces(bonus := 0.0)`.
- `book_fumble` / `resolve_failed_reroll`: `pot_halved`, `steps_before`, `steps_after` sind fort.
- `rig_round_begin`: statt `pot_money`/`pot_energy` jetzt `pot_crystals` (`{Sorte → int}`, Archiv) und `pot_added` (Summe). `last_leg_pot_cleared` ist `{Sorte → int}` (Live-System; der Faktor fällt dort mit auf ×1), `last_leg_pot_coins` die dabei an die Station gegebenen Münzen.
- `ExpansionRig`: `pot_locked(boss_win := false)`, `pot_auto_keep(boss_win)`, `fumble_keep_loss(keeps)`, `deposit_bonus()`, `take_bonus()`, `keep_income()`; fort: `note_boss_offer`, `cold_locked`, `streak_gain`, `streak_survives_fumble`, `cash_cost`. Der Wartungsvertrag zahlt beim Stehenlassen (auch selbsttätig), nicht mehr am Rundenende. Rig-Fakten `crystals` (Summe) und `keeps`. `Patch.LIVE_PER_CRYSTAL` (Prozent je Kristall).
- `RoundEngine`: `cash_out` fort, dafür `take_pot()` / `keep_pot()`; `finish_round` liefert `pot_auto`.

## 5. Tisch und Fenster
- **Glasboden** (`PotFloorBody`): EIN Hügel um die Bodenmitte, in dem sich die Kristalle aller Sorten in ihren Farben mischen (reihum je Sorte auf den nächsten Spiralplatz, innen dichter: 15 Kristalle sind schon ein Haufen, 60 bedecken einen großen Teil des Glases; gedeckelte Stückzahl, kein Körper je Kristall); Münzen liegen als Stations-Münzen (≈ 20 Bildschirm-px) auf der Kuppe. Einzahlen: Kristalle und Münzen fallen auf die Platte. Fumble: die Hälfte der Kristalle zerspringt, Münzen bleiben. Nehmen: die Platte hebt sich, die Kristalle werden zu ihren Stücken und reisen wie bisher (Geld und Energie als Licht, Münze/Stempel/Modul als Körper). Stehen lassen: der Faktor pulst.
- **Auskunft in der Kopfzeile** (`PotReadoutView`): auf der Zeile von „HAND k / n“, rechtsbündig an der Innenwand (links vom Rückblick, wenn er steht), nie über dem Haufen: FAKTOR ×n in Weiß, je Sorte mit Kristallen Zeichen und Zahl, dazu die Münzen; den Wert beim Nehmen nennt erst die Karte. Schrift ≥ 11 Bildschirm-px, der Lockruf „BEREIT“ beginnt darunter. Sie steht mit den Gruben-Schildern und weicht dem Netz eines Würfels, Karten, dem Datenblatt und der gehobenen Würfelreihe. Der Hub trägt keinen Topf.
- **Entscheidung**: Karte in der Grube nach dem Muster der Boss-Karte (`BossOfferView`): links, was NEHMEN jetzt bringt (Stücke je Sorte, Münzen, Rest), rechts STEHEN LASSEN mit dem neuen Faktor und der Spanne der nächsten Runde. Modal; ein Klick entscheidet, danach die Kassieren-Seite.
- `NextWareView`: die Spanne der nächsten Einzahlung hinter dem gemischten Kristall-Zeichen; eine Sorte gibt es vorab nicht.
- Lexikon, Charm- und Patch-Texte, `rig.explain`.

## 6. Bau
1. **Regeln** (core, data, RoundEngine, tools/sim, Unit-Tests): Abschnitte 2–4, Patches, Simulator-Bots (`immer nehmen`, `nie`, `ab Faktor n`, `ab Kristallzahl`).
2. **Tisch** (table, ui, scene_root, Integrations-Tests, Lexikon): Abschnitt 5.
3. **Eichen**: Preise und `[V]`-Werte, Bericht in `balance_topf_expansions.md` (Abschnitt Topf neu schreiben).
4. CLAUDE.md-Absätze (Wurzel, core, table, ui) umschreiben; ein voller Suiten-Lauf.
