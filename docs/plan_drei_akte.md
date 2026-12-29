# Plan: Drei Akte, bleibende Balken, Bosse mit einer Regel

Stand 2026-12-29. Ersetzt Ziel, Regelwahl und Balkenlängen aus `plan_ziel_und_seltenheit.md`, `plan_endlose_balken.md` und
`plan_beute_unter_dem_balken.md` (§1). Blöcke, Rohlinge, Wanne, Enthüllung, Fumble und Laden bleiben.

**[E]** vom Spieler entschieden · **[V]** Vorschlag, gebaut und offen für Einspruch · **[U]** geschätzte Zahl, ungemessen.

## 1. Regeln

### Lauf
- **[E]** 9 Etappen (`STAGE_COUNT`) in 3 AKTEN zu je 3 (`STAGES_PER_ACT`), je Etappe 10 Hände wie bisher. Die dritte jedes Akts (3, 6, 9) ist
  der BOSS.
- **[E]** Freie Etappen sind nicht zu verlieren. Der Boss verlangt, daß die Mitte bis zu seiner letzten Hand Level 10, 20, 30 erreicht
  (`LEVELS_PER_BOSS` × Nummer des Bosses); sonst ist der Lauf verloren. Wer das Level schon mitbringt, ist sicher; die Regel gilt trotzdem.
- **[E]** Nach Boss 3 ist der Lauf gewonnen. Endlos geht es genauso weiter: jede dritte Etappe ein Boss, je +10 Level.
- **[E]** Je Boss EINE zufällige Regel (`BarRule`), sichtbar ab Beginn seines Akts, also auch im Eröffnungsladen. Sie gilt nur in der
  Boss-Etappe und nur an der Mitte. Sie wird je Akt schärfer. **[V]** Stufe = Nummer des Bosses − 1, geklemmt auf die Stufen der Regel;
  beißt sie dort nicht oder ließe sie nichts mehr werten, gilt die nächste passende Stufe. Keine Regel kommt zweimal, bis alle
  dran waren. Die Gruppe BLOCK (nur 5 zählende Hände) kommt erst ab Boss 2.
- **[E]** Die Regelwahl und alle Regeln der Seitenbalken entfallen ganz.
- **[V]** „jede Kombination nur 1×“, „nur eine Kombinationsart“ und „jeder Block nur 1×“ zählen über die GANZE Boss-Etappe, nicht je Level.
- **[E]** BEENDEN: in freien Etappen jederzeit, beim Boss ab erreichtem Level, je ungespielter Hand +1 ⚡ (was nicht in den Speicher paßt, verfällt).
- **[E]** Der Tresor (Projektor) öffnet erst nach dem ersten Boss. Weitere Belohnungen für Bosse gibt es noch nicht.

### Balken
Alle drei beginnen bei 500 und behalten Kosten, Punkte und Stand den GANZEN Lauf. Ein Balken kostet das Vorige mal Faktor, und der Faktor
wächst selbst mit jedem Mal. Gerundet auf 5.

| Balken | Faktor | wächst um | Kosten |
|---|---|---|---|
| Mitte | 1,10 **[V]** | 0,01 | 500, 550, 610, 685 … Level 10 ≈ 1.600, 20 ≈ 13.400, 30 ≈ 240.000 |
| Seltenheit | 1,5 **[E]** | 0,1 | 500, 750, 1.200, 2.040, 3.670, 6.975, 13.955 |
| Menge | 1,2 **[E]** | 0,05 | 500, 600, 750, 975, 1.315, 1.845 |

- **[E]** MITTE: läuft ohne Grenze über; eine Hand kann viele Level füllen. LEVEL = volle Durchgänge. Abschnitte: 2 für Level 1–3, 3 für
  4–6, 4 für 7–9, ab dem zehnten 5. Sie teilen nur, die Kosten ändern sie nicht. Je Abschnitt 1 Stück, der letzte 2 (mindestens selten, Module II).
- **[E]** Die SEITEN laufen nicht über: der Überschuß verfällt, je Hand höchstens einmal voll.
- **[E]** MENGE: jeder volle Balken gibt jedem noch NICHT verdienten Abschnitt der sichtbaren Mitte +1 Stück seiner Art. Er stapelt sich, bleibt über
  das Etappenende und endet, wenn dieser Durchgang voll ist. Läuft die Hand weiter über, zählen die nächsten Level normal.
- **[E]** SELTENHEIT: der Aufstieg bleibt den ganzen Lauf. Jede Seltenheit ist die vorige mal q(n) = 1 − 0,8 · 0,93ⁿ, darum nie
  häufiger als sie. Gewöhnlich beginnt bei 80 %, Legendär bei 0,1 % und liegt nach 20 vollen Balken bei 12,6 %, nie über 20 %.

### Charms
- Galgenfrist **[E]**: eine Seltenheit höher (episch); senkt je Fumble die gerade sichtbaren Kosten aller drei Balken um 10 %, die nächsten Durchgänge kosten wieder normal.
- Überflieger **[E]**: +$5 je vollem Balken der Mitte. Jackpotglocke **[E]**: +$10 je legendärem Stück, das du verdienst.
- „unter einer Regel“ heißt jetzt: an der Mitte beim Boss. „Erste Hand“ ist die erste der Etappe und beim Boss die erste an der Mitte.

## 2. Bauvertrag

### `Stage` (core)
- `Stage.new(number: int, from: Stage = null, rule: BarRule = null)`: übernimmt die `bars` von `from`; Zähler der Etappe (`hands`, `combos`, `blocks`)
  beginnen neu. `rule` != null heißt Boss: sie liegt als einzige in `bars[CENTER]["rules"]`.
- Felder: `number`, `boss: bool`, `target: int` (Level des laufenden bzw. nächsten Bosses), `start_level`, `phase`, `bars`.
- Balken: `{goal: float, points: float, sections, filled, total, runs, rules, hands, combos, blocks, kinds, earned}`. `runs` der Mitte ist das LEVEL.
  Weg sind `units`, `next`, `choosing`, `quota`, `goal` der Etappe, `rule_choice`, `choose_rule`, `deal_rules`, `amount_chance`, `min_hands_to_win`, `doomed`.
- `static cost_of(i, runs) -> float`, `static sections_of(i, runs) -> int`, `static target_of(number) -> int`, `static is_boss(number) -> bool`,
  `static rise_at(n)`, `static odds_at(n)`, `level() -> int`, `secured()` (frei: immer wahr; Boss: `level() >= target`), `can_finish()`, `lost_reason(hands_left)`,
  `points_needed()` (bis `target`, 0 wenn erreicht).
- `STAGES_PER_ACT`, `LEVELS_PER_BOSS` stehen in `Stage`, `STAGE_COUNT` in `GameRun`; `static act_of(number) -> int` ist zugleich die Nummer des Bosses. Dazu `levels_won()`,
  `points_to(level)`, `ease_goal(i, faktor, lay)` (Galgenfrist, je Balken ein Beleg oder {}).
- Platz der Mitte: `{kind, big, count, bonus}`; `count` = Grundstücke (1 bzw. 2), `bonus` = Stücke aus der Menge.
- `assign(i, points, facts := {}, lay := Callable())`; `lay() -> Array[Dictionary]` legt nach jedem vollen Durchgang der Mitte die neuen Arten aus. `preview` rechnet
  dasselbe ohne `lay` (spätere Durchgänge ohne Arten). Beide enden auch bei riesigen Punktzahlen (Kosten sind float, nie geklemmt; INF wird vorher geklemmt).
- BELEG: `{bar, points, added, wasted, before, after (Punkte am Ende des letzten Schritts, bei genau vollem Balken seine Kosten), level_before, level_after, completed (mindestens einer voll), secures,
  raised (Abschnitte, die die Menge anhebt), rise_chance, odds (Stand danach), sections (Summe frisch voller Abschnitte, int), loot_count (Stücke Beute),
  steps: [{level (runs dieses Durchgangs), goal, parts, from, to, sections: [k], kinds: [Platz je Eintrag], completed}]}`. Seiten haben genau einen Schritt.
  `from`, `to` sind Punkte, `parts` die Abschnitte dieses Durchgangs. `points` ist auf `MAX_POINTS` geklemmt, `secures` gibt es nur beim Boss. Wird der letzte Durchgang genau voll, folgt kein leerer Schritt.

### `StageRewards` / `GameRun` (core)
- `roll_boss_rule(run, boss: int, rng) -> BarRule`; `GameRun.boss_rule` ist die des laufenden bzw. nächsten Bosses, gewürfelt beim Laufbeginn und nach jedem besiegten Boss.
- `roll_pieces` liefert erst die Grundstücke (`extra` false), dann die aus der Menge (`extra` true). `pieces` im Beleg: `{step, section, item, extra}`.
- `_settle_receipt` hängt an jeden Schritt `view`: der Balken wie in `stage_state()["bars"][i]`, so wie er am ENDE dieses Schritts aussah.
- `finish_stage()` bucht vor dem Sieg `finish_energy` ⚡ (Zahl der ungespielten Hände).
- `last_win`: `{number, boss, target, level, levels (in dieser Etappe gewonnen), hands (ungespielt), energy (wirklich gutgeschrieben), loot, run_won}`.
- `stage_state()`: `{phase, number, count, act, endless, victory, bars, uses_left, uses_per_block, chosen_block, hands_left, hands_taken, hand_open, level, levels_won,
  secured, can_finish, finish_energy, boss: {active, number (Etappe), index (1..), away (Etappen bis dahin, 0 = jetzt), target, rule (Regel-Ansicht)}, points_needed,
  needed_per_hand, average_hand, margin, rise_chance, odds, lost_reason, presses_left}`. Nach dem Sieg beschreibt `boss` den NÄCHSTEN, und die Regel des alten liegt nicht mehr auf der Mitte.
  `away` zählt die Etappen, die bis zum Boss noch beginnen, ihn eingeschlossen (Eröffnungsladen 3, Etappe 1 und der Laden danach 2). `points_needed` usw. zielen auf `boss.target`, je Hand gerechnet
  über alle Hände bis zum Ende des Bosses. `finish_energy` ist 0, solange BEENDEN nicht geht.
- `preview_assign` liefert `{receipt, state, lost_reason}`; seine Schritte haben kein `view`.
- Balken-Ansicht: `{kind, points, goal, sections, filled, total, runs, rules, kinds}`; Platz: `{kind, label, big, count (alle Stücke samt bonus), bonus, paid, earned}`.
  `earned`-Stücke tragen zusätzlich `home` (in einer früheren Etappe genommen, also nicht `shattered`).

### `StageBarsView` (ui)
- Kein `rule_chosen`, keine Regel-Tasten. Seiten ohne Regel-Marken. Trägt ein Abschnitt mehr als ein Stück, steht `×n` darin.
- `play_step(i: int, view: Dictionary, time: float)`: zeigt diesen Durchgang und füllt ihn in `time` bis `view.points`; war vorher ein anderer zu sehen, beginnt er bei `from`
  (0). Bleibt stehen, bis der nächste Schritt oder `settle_hard()` kommt. `well_state()` ist `{number, phase, bars}` mit dem gezeigten Durchgang.
- `seat(state, hard)` ohne Schritte fährt wie heute auf den gebuchten Stand. Ein Etappenwechsel ist kein Neubeginn der Balken.

### `BarWareBody` (table)
- `count` je Stelle beliebig ab 1; gezeigt werden höchstens `MAX_SHOWN` 3 Rohlinge. Ändert sich nur `count` bei gleichem `key`, steigen die neuen dazu, die alten bleiben liegen.
- `pace: float` (1 = normal, kleiner = schneller) skaliert Steigen und Rutschen; `send_time(pace := 1.0)`.
### `PotLootBody` (table)
- Höchstens `MAX_BODIES` Körper auf dem Boden (Leistung); was darüber liegt, ist gebucht und hat keinen Körper. `hidden_count() -> int` meldet, wie viele. Nehmen, Fumble und harter Weg kennen auch sie.
- `pace` wie oben, auch in `reveal_time(item, doubles, pace := 1.0)`.

### Zeremonie (`scene_root`)
- Je Schritt eines Belegs: `play_step` → Waren rutschen → Stücke kommen an. Der erste Schritt läuft normal, jeder weitere schneller (`pace` 1, 0,7, 0,5, dann 0,3); ab dem zweiten überlappen sie.
  Ein Klick springt ans Ende. Der Menge-Balken hebt die Rohlinge: neue steigen in der Wanne dazu.
- BEENDEN: Rückfrage nennt die ⚡; das Licht dazu fährt vom Block-Wähler bzw. der Grube in den Speicher.
- Die Ware unter der Mitte bleibt nach dem Sieg und im Laden sichtbar liegen: sie gehört zum bleibenden Balken.

## 3. Wörter
LEVEL (der Mitte), BOSS, „Akt n“ (nur im Kopf der Etappe). Tot: Ziel n×, Durchgang (im UI), neue Regel wählen, Doppel-Chance, „gesichert“ in freien Etappen.

## 4. Bau
Welle 1 gleichzeitig: **A** Regeln (`core/`, `data/`, Simulator lauffähig, `test/unit`, `test/stage_drive.gd`) · **B** Körper (`bar_ware_body`, `pot_loot_body` samt Tests).
Welle 2 gleichzeitig: **C** Fenster und Texte (`ui/` samt Tests) · **D** `scene_root` und übrige `table/`.
Dann ein voller Testlauf, Boot, Sichtprüfung, Pflege der CLAUDE.md.

## 5. Offen
- Alle Zahlen ungespielt. Knöpfe: `COST_START`, `COST_FACTOR`, `COST_STEP`, `ODDS_GAP`, `ODDS_DECAY`, `LEVELS_PER_BOSS`.
- Die Ladenstufe steigt weiter um 2 je Etappe und ist damit nach Etappe 5 am Deckel.
- Endlos: jedes Level über 30 kostet rund 40 % mehr als das vorige, +10 je Boss ist entsprechend hart.
