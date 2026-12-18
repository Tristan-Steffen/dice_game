# Bauplan: Expansions, Topf, Boss auf Ansage

Regeln und Zahlen: `docs/plan_apparate_und_topf.md` (maßgeblich). Hier stehen nur Schnittstellen, Besitz der Dateien,
Wellen und die Entscheidungen, die der Plan offenließ. Widerspricht etwas, gilt der Regel-Plan.

## A. Entscheidungen, die der Regel-Plan offenließ

**Rundenfolge**
- `round_number` zählt jede gespielte Runde, auch die Boss-Runde. Neu: `bosses_beaten` (0..5), `leg_round` (1.. in der Etappe, ohne
  Boss), `postponed` (Aufschübe der Etappe). „Etappe“ heißt im Code `leg`, nie `stage` (das ist die Überladung).
- Wachstum beim Eintritt in eine normale Runde: `BLIND_GROWTH_BASE + BLIND_GROWTH_STEP * (leg_round - 1)`. Die allererste Runde des
  Laufs wächst nicht. Geeicht am 2026-12-18 (ab 200, Rate ab 15 %): vor Boss 1–5 rund 390 / 875 / 1.960 / 4.400 / 9.860
  (`docs/balance_topf_expansions.md`).
- Nach einer geschafften normalen Runde mit `leg_round >= 4` liegt ein Boss-Angebot aus. ANNEHMEN: die Boss-Runde beginnt, der
  Blind wächst nicht. AUFSCHIEBEN: eine normale Runde beginnt (`leg_round + 1`, Blind wächst), danach neues Angebot.
- Boss-Ziel 250 % des ungerundeten `blind_value`, mit HIGH_EXPECTATIONS 500 %. Genau EINE Kondition und EINE Seele je Angebot, beide
  bei jedem Angebot neu; nie zweimal hintereinander dieselbe Kondition.
- In der Boss-Runde hat der Balken genau eine Stufe, sie endet mit dem Ziel. Wetten, die mehr Überladungen verlangen, liegen dort nicht aus.
- Boss 5 geschafft: Lauf GEWONNEN (eigener Schluß am Titel), kein Laden mehr.

**Topf**
- Auszahlen geht in Phase IDLE ohne liegende Würfel und im Laden, auch während ein Boss-Angebot liegt. Nie beim Werten, nie in einer Abrechnung.
- Energie über dem Deckel wird zu $3 je ⚡. Stempel gehen über `_stash_pack` ins Lager (voll: `store_waiting`). Module gehen nach
  `pending_parts` und dürfen ALLE eingebaut werden. „Stempel oder Modul“: je Stück 50/50.
- Auszahlungs-Geld läuft durch `add_money`. Beim Einzahlen wirkt kein Faktor.
- Standuhr (Charm): der Fumble halbiert nicht, er verdoppelt die Punkte wie bisher; dadurch erreichte Balken zahlen mit ihrer
  Nummer ein, ohne die Reihe zu heben.

**Fumble-Folge** (je Neuwurf ohne Verbesserung): Anker → Löschgas → Ankerklausel → Flickenteppich → Undo/Rollback → echter Fumble.
Verziehen heißt wie heute: nichts verloren, auch der Topf nicht. Der Schornsteinfeger verzeiht nicht mehr: **er macht den ersten
Fumble der Runde punktfrei** (die Hand ist verloren, Punkte und Reihe bleiben, der Topf halbiert sich).

**Wo Expansions in der Wertung stehen**: ganz hinten. Nach den statischen Charms kommen die Expansion-Schritte (additiv), dann die
Schluß-Faktoren (Prognose, Live-System, Bootloader der ersten Hand), dann die EINE Rundung. Ausnahmen: Shader wächst die Kombination
VOR der Wertung (wie `combo_growth`), Runtime und Rekursion ändern die Zahl der Auslösungen in der Würfelphase.
- Fumble-Vergleich und Fumble-Chance rechnen OHNE Expansion-Schritte und Schluß-Faktoren und ohne Rekursion; Runtime zählt mit, in
  beiden Lagen. So macht der Bootloader (erste Hand 0 Punkte) nicht jeden Neuwurf zum Fumble.
- Die Vorschau am „Nehmen“-Knopf zeigt alles Sichere, ohne Rekursion.

**Einzelne Expansions**
- Rollback: Werte, Seiten, gehaltene Würfel und das Hot-Swap-Guthaben stehen wie vor dem Neuwurf. Er zählt nicht als Fumble (keine
  Fumble-Charms), gilt aber für Crashdump, Diff und Fehlerprämie. Undo gilt zuerst, dann der Rollback der Runde.
- Undo von Hand (ohne Fumble) kostet nichts und läßt Topf und Reihe stehen.
- Hot-Swap: ein Neuwurf unter dem Schutz des Ankers löst nichts aus, jeder andere schon. Er zahlt Augen und Material der abgegebenen Seite samt
  Geld, Energie, Wachstum und Schwund; Charms feuern nicht mit. Das Guthaben gehört der Hand und fällt mit ihr.
- Prognose: die Ansage ist Pflicht vor dem ersten Wurf, per Klick auf einen Kombi-Chip; änderbar bis zum ersten Wurf. Dasselbe gilt
  für Ensemble (drei). Monochrom wählt einmal, beim Einstecken, und bleibt dann stehen. Boss-Runden sagen ebenso an.
- Overflow: gekauft werden darf, solange `money - price >= -credit_limit()`. Gebühren und Abzüge bleiben auf vorhandenes Geld geklemmt.
- Cold Storage: auszahlen erst nach dem nächsten Boss-Sieg, danach frei bis zum nächsten Angebot des Bosses.
- Live-System: der Topf läßt sich nie auszahlen; sein Wert ist Geld/3 + Energie + 2 je Münze, Stempel und Modul.
- Wahl nach dem Boss: gibt es weniger als drei mögliche, liegen weniger aus.

**Patch-Feld**: EIN Platz (`ShopStock.PATCH_FIELD`); Firmware liegt nur aus, wenn ihre Expansion noch keine trägt. Die Wahl nach Boss 3
(`roll_boss_patches`) würfelt drei Patches ab Selten, nie zweimal dasselbe Paar aus Patch und Seltenheit, und läuft über
`firmware_offers`/`take_firmware` samt Platzwahl.

## B. Schnittstellen

Sie sind Vertrag zwischen den Agenten. Mehr öffentliche Funktionen sind erlaubt, diese müssen so heißen.

### data/
- `Expansion` (Resource): `const` je id (`ROLLBACK, BACKUP, BOOTLOADER, OVERFLOW, PROGNOSE, SHADER, HOT_SWAP, RUNTIME, RECURSION`), `IDS`, `SLOTS := 5`,
  `id, display_name, rule (Text), slots: Array[Patch]` (Länge 5, `null` = leer). `static make(id)`, `static all()`, `free_slot() -> int`,
  `count(patch_id)`, `firmware() -> Patch`.
- `Patch` (Resource): `const` je id, `id, expansion, display_name, rarity (Rarity.COMMON..LEGENDARY), is_firmware, value`.
  `static make(id, rarity)`, `static ids_for(expansion)`, `static firmware_for(expansion)`, `static values(id) -> Array[float]`,
  `text() -> String` (fertiger Satz mit der Zahl seiner Seltenheit), `glyph() -> String`, `price() -> int`, `static rarity_color(r)`, `static rarity_name(r)`.

### core/
- `Pot` (RefCounted): `money, energy, coins: int`, `packs: Array[Pack]`, `parts: Array[ComboPart]`, `steps: int`, `next_ware: String`
  (`WARE_MONEY/ENERGY/COIN/GOODS`). `streak(step_gain := 0.2) -> float`, `deposit(number, streak, rng) -> Dictionary` (Beleg), `halve(rng, share := 0.5) -> Dictionary`,
  `clear() -> Dictionary`, `worth() -> float`, `is_empty()`, `preview(number, streak) -> Dictionary {ware, count, money}`.
  **Beleg** überall gleich: `{number, value, ware, money, energy, coins, packs: Array[Pack], parts: Array[ComboPart]}`.
- `ExpansionRig` (RefCounted): besitzt `owned: Array[Expansion]` (höchstens 3) und den ganzen Hand-, Runden- und Laufzustand ihrer Regeln. Abschnitt C.
- `GameRun`: `pot: Pot`, `rig: ExpansionRig`, dazu
  - Rundenfolge: `bosses_beaten, leg_round, postponed, boss_offer: Dictionary {clause, soul, number, goal}`, `boss_pending()`, `accept_boss()`,
    `postpone_boss()`, `is_boss_round()`, `boss_goal()`, `run_won()`, `leg_state() -> Dictionary` (für Hub und Boss-Karte).
  - Topf: `pay_overcharge(old_points, new_points, raises_streak := true) -> Array[Dictionary]` (Belege, jeder Balken einmal je Runde),
    `pot_streak()`, `pot_cash_allowed()` (nur die Regel; Phase prüft scene_root), `cash_out_pot() -> Dictionary` (Beleg + `energy_money, uids, steps_before, steps_after`),
    `pot_state() -> Dictionary` (für Körper und Anzeigen: Inhalt, Reihe, nächste Ware samt Vorschau und fehlenden Punkten, gezahlte Balken, Auszahlen erlaubt + Grund).
  - Fumble: `fumble_points(points) -> int`, `book_fumble(volcanic, ctx) -> Dictionary {points, lost_points, pot_lost: Beleg, pot_halved: bool, steps_before}`.
  - Münzen: `station_coins`, `insert_station_coin(rng) -> Array[String]`, `station_offers`, `choose_station(id)`, `station_offerable(id)`.
  - Expansions: `expansion_offers: Array[String]`, `take_expansion(id)`, `firmware_offers: Array[Patch]`, `take_firmware(index, slot := -1)`,
    `buy_patch(patch, price, slot := -1) -> bool`, `credit_limit()`, `can_afford(price) -> bool`.
  - Signale: `pot_changed`, `leg_changed`, `expansions_changed`, `station_changed` (wie bisher).

### table/ und ui/ (reine Anzeige, Zustand als Dictionary)
- `ExpansionBody` (eine Wabe), `PatchTileBody` (eine Kachel, überall dieselbe Größe), `ExpansionFieldBody` (die drei Plätze rechts der Grube):
  `seat(state: Array, hard := false)`, `settle_hard()`, `flash(expansion_id, patch_slot := -1)`, `hit(world_point) -> Dictionary {place, slot}`, `slot_world(place, slot) -> Vector3`.
  Platz-Zustand: `{id ("" = Deckel), slots: [{id, rarity, firmware} | {}], armed: bool, digits: String, alarm: bool}`.
- `PotFloorBody` (Glas, Plattform, Ware): `seat(state, hard := false)`, `settle_hard()`, `drop(receipt) -> float`, `cash_out() -> float`, `spill(half: bool) -> float`
  (Rückgabe = Dauer), `set_dim(amount)`, `item_world(kind) -> Vector3` (Start der Auszahlungs-Lichter).
- `PotGlassView` (ui/): Inhalt oben im Glas, REIHE unten, Taste „Auszahlen“ mit „REIHE ×2,4 → ×1,6“; `show_state(state)`, Signal `cash_out_pressed`.

## C. `ExpansionRig`

Rein, ohne Zugriff auf `GameRun`; Fakten kommen als Parameter. Alles Zufällige nimmt einen optionalen `rng`.

- Bestand: `has(id)`, `get_expansion(id)`, `sum(patch_id) -> float` (Summe aller Exemplare), `firmware(id) -> bool` (Firmware-Patch-id), `add(id)`, `install(patch, slot := -1) -> Patch` (das verdrängte),
  `offers(facts {materials, runes, retriggers}, rng) -> Array[String]`, `roll_patches(count, rng) -> Array[Patch]`, `roll_firmware(count, rng)`.
- Runde: `begin_round(facts {money, pot_filled}) -> Dictionary {forgiven, money, energy, pot_growth}`, `end_round(facts {blocks_left, pot_filled}) -> Array[Dictionary] {patch, money}`,
  `begin_hand()`, `new_leg()`.
- Ansage: `call_needed() -> int` (0, 1 oder 3), `calls: Array[String]`, `set_calls(keys)`, `autopilot_call(block) -> String`, `mono_needed() -> bool`, `set_mono(key)`.
- Fumble: `fumble_loss() -> float` (Anteil Punkte, Grundwert 0,5), `rollback_ready() -> bool`, `use_rollback(facts {thrown_eyes}) -> Dictionary {money, fork: bool, pot_halves: bool}`,
  `undo_ready() -> bool`, `use_undo()`, `pot_loss() -> float` (1.0 ohne Backup), `streak_survives_fumble()`, `streak_gain() -> float`, `cash_cost() -> float` (Anteil der Schritte), `pot_locked() -> String` (Grund oder "").
- Hot-Swap: `reroll_slots(thrown, kept) -> Array[int]` (welche auslösen, auch Dauerlast und Plug and Play), `note_swap(fires: Array[Dictionary {slot, base, mult, crits}], thrown_count)`, `carry`.
- Wertung: `hand_steps(key, facts) -> Array[Dictionary]` und `final_steps(key, facts) -> Array[Dictionary]`, beide rein. Schritt: `{expansion, patch, base, mult, x}`.
  facts: `{hands_taken, scored, materials (je gewertetem Würfel), rune_hits: [{rune, passed: bool}], pot_worth, streak_steps, money, chain {links, longest, misses}}`.
  `shader_growth(key, facts) -> Dictionary {key: Vector2(basis, mult)}`.
- Runtime: `pass_runes(order: Array[int], runes: Dictionary) -> Dictionary {runes: je Platz samt weitergegebenen, hits: [...]}`.
- Rekursion: `recursion_chance(is_last) -> float`, `roll_recursion(retriggers: Dictionary {slot: zahl}, order, rng) -> Dictionary {extra: {slot: n}, chains, misses: {slot: n}, longest, all_again: int}`.
- Nach der Hand: `note_hand(key, total_base, total_mult, facts) -> Dictionary {money, growth: {slot: augen}, rune_copies}` schreibt allen Zustand fort (Bootloader, Serien, Trainingsdaten, Memoisierung).

## D. Wellen und Besitz

Integrations-Baum: `E:/Godot/die/.claude/worktrees/core`. Körper-Baum (bis Welle 1 fertig ist): `.../worktrees/bodies`, er bleibt startfähig.

| Welle | Agent | Baum | Besitz |
|---|---|---|---|
| 1 | Kern | core | `game_run.gd`, `round_engine.gd`, `pot.gd`, `deal_clause.gd`, `side_bet.gd`, `shop_stock.gd`, `charm*.gd`, deren Tests |
| 1 | Rig | core | `expansion.gd`, `patch.gd`, `expansion_rig.gd`, deren Tests (nur neue Dateien) |
| 1 | Waben | bodies | `expansion_body.gd`, `patch_tile_body.gd`, `expansion_field_body.gd`, Blender-Export, Tests |
| 1 | Topf-Körper | bodies | `pot_floor_body.gd`, `pot_glass_view.gd`, Glas-Haut des Grubenbodens, Tests |
| 2 | Wertung | core | Rig in `dice_scoring`, `score_breakdown`, `material_effects`, `game_run`, `round_engine`, `round_log` |
| 2 | Tisch-Ablauf | core | `scene_root.gd`, `table_screen.gd`, Hub, Boss-Karte, Topf am Tisch, Rückbau Leiterbahn/Schaltfeld |
| 3 | Expansions am Tisch | core | `scene_root.gd`: Feld, Wahl, Ansage, Zeremonien der Regeln |
| 3 | Laden und Münzen | core | `shop_controller`, `secret_shop_view/body`, `station_view`, `station_bay_body` |
| 4 | Simulator und Eichung | core | `tools/sim` |
| 4 | Aufräumen | core | tote Dateien, Lexikon, Texte, CLAUDE.md |

## E. Regeln für jeden Agenten

- Zuerst lesen: `CLAUDE.md`, der Abschnitt der eigenen Ordner-CLAUDE.md, beide Pläne.
- Godot NUR über `/e/Godot/fumble-build/godot.sh <sekunden> <logdatei> <argumente…>`: der Wrapper läßt einen Lauf zur Zeit zu und meldet Parse-Fehler.
  Vordergrund, Bash-Timeout 600000 ms, immer mit `--path <eigener Baum>` und bei Proben/Boot `--quit-after`. Exit 99 = Sperre belegt, noch einmal rufen.
  Den Lock nie selbst löschen, fremde Godot-Prozesse nie beenden.
- Arbeitsschleife: einzelne Skripte mit `-gselect`. Volle Suite nur, wenn der Brief es sagt. Nach neuem `class_name` einmal `--import`.
- Kommentare: kurze deutsche Einzeiler, nur Unoffensichtliches. Texte im Spiel deutsch, Begriffe wie in der Tabelle der CLAUDE.md.
- Zeilen mit `\`-Fortsetzung und Strings mit `\n` über das Edit-Werkzeug schreiben und danach prüfen: kein Tab-Lauf mitten in der Zeile, keine echten Umbrüche in Strings.
- Nur eigene Dateien ändern; fehlt anderswo etwas, steht es im Schlußbericht. Nicht committen, nicht pushen.
- Bilder nach `E:/Generated Images/Fumble/<Lauf>/`, nie ins Repo.
- Schlußbericht, höchstens 40 Zeilen: was steht, was abweicht, was fehlt, Testzahlen, offene Anschlüsse für die nächste Welle.
