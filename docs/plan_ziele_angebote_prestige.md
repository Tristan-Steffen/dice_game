# Plan: Ziele statt Bosse, Angebote, Prestige (kleine Fassung)

Stand 2026-12-30, gebaut, Zahlen ungespielt. Ersetzt aus `plan_drei_akte.md` den Boss, seine Regel, den Sieg und Endlos. Balken, Blöcke, Beute,
Fumble, Laden und Werkstatt bleiben.

Die Ziele ohne Ende (1.1) und der Preis der Angebote (1.2) sind überholt: es gilt `plan_vier_viertel.md`. Die Abschnitte 1.3 bis 1.6 (Auszahlung, Startkosten, Aufwertungen, Datei) sind überholt: es gilt `plan_aufwertungskarten_prestige.md`.

**[E]** vom Spieler entschieden · **[V]** Vorschlag, offen für Einspruch · **[U]** geschätzte Zahl, ungemessen.

Zweck der kleinen Fassung: nach etwa fünf Läufen wissen, ob die Schleife „Lauf, Prestige, stärkerer Lauf“ Spaß macht, bevor alle 127 Charms
Stufen bekommen.

## 1. Regeln

### 1.1 Ziele
- **[E]** Es gibt keinen Boss und keinen Sieg mehr. Ein Lauf geht so weit, wie er kommt.
- **[E]** Alle drei Etappen ist ein ZIEL fällig: die Mitte muß Level 10 bis Etappe 3, 20 bis Etappe 6, 30 bis Etappe 9 erreicht haben, und so
  weiter ohne Ende. Wer es mit der letzten Hand der ZIEL-ETAPPE verfehlt, dessen Lauf ist zu Ende und zahlt Prestige.
- Ziel Nummer n = `LEVELS_PER_GOAL` (10) × n + `goal_shift` (Summe der angenommenen Hebungen) − `goal_relief` (Nachlaß, nur für dieses eine Ziel).
- Freie Etappen sind wie bisher nicht zu verlieren. BEENDEN: in freien Etappen jederzeit, in der Ziel-Etappe ab dem Ziel.
- **[V]** „An der Mitte beim Boss“ heißt jetzt „an der Mitte in der Ziel-Etappe“ (Elmsfeuer, Sturmglas, Sternschnuppe, Gammablitz, Anlasser). Die
  Wirkungen bleiben, nur Bedingung und Text wechseln.
- **[V]** Überlaufventil und Durchschlagpapier gießen auch in der Ziel-Etappe in die Mitte: gesperrt waren sie nur, weil sie die Regel des Bosses umgingen.
- **[V]** Der Tresor öffnet nach dem ersten erreichten Ziel.
- **[V]** Die 13 Boss-Regeln werden GEPARKT (`BarRule.ENABLED = false`, wie `SideBet.ENABLED`), nicht gelöscht: später taugen sie als Preis eines Angebots.

### 1.2 Angebote
**[E]** Das Spiel bietet je nach Lage etwas an. Die Seite steht im Hub, nach dem Kassieren und vor dem Laden, ist modal, und ABLEHNEN geht immer. Man
nimmt höchstens EINE Karte. Gibt es keine gültige Karte, erscheint die Seite nicht.

| Lage | Wann | Was sich am Ziel ändert | Karten |
|---|---|---|---|
| VORSPRUNG: 5 oder mehr Level über dem eben erreichten Ziel | nach der Ziel-Etappe | alle späteren Ziele steigen um den halben Vorsprung (abgerundet) | legendäre Essenz · 1 Projektor · Prestige ×1,5 |
| IM PLAN: 0 bis 4 Level darüber | nach der Ziel-Etappe | nichts | 1 Projektor → legendäre Essenz · 1 Block → 1 Projektor · die ganze Energie (mindestens 8 ⚡) → 1 legendärer Material-Stempel |
| RÜCKSTAND: mehr als ein Drittel des Abschnitts (3 Level) hinter dem Ziel | eine Etappe vor der Ziel-Etappe | dieses eine Ziel sinkt um 3 | gegen 1 Projektor · gegen 1 Block |

- **[E]** Hebung nach Vorsprung statt fest, weil +5 für jemanden mit 30 Leveln Vorsprung geschenkt wäre.
- **[E]** Das Prestige-Angebot zählt erst, wenn das nächste, gehobene Ziel ERREICHT ist. Sonst nähme es jeder umsonst an, sobald der Lauf ohnehin endet.
  Mehrere multiplizieren sich.
- **[V]** Die Essenz ist eine der fünf legendären, die noch keiner deiner Würfel oder Stempel trägt, auch Gammablitz und Antimaterie aus dem Schwarzmarkt. Sind alle im Besitz,
  zahlt diese Karte $300 **[U]**. Bei vollen Ports entfällt die Projektor-Karte.
- **[V]** PROJEKTOR HERGEBEN: mindestens einer bleibt. Sind alle belegt, wählt der Spieler den Charm, der geht; der zahlt seinen Verkaufswert.
- **[V]** BLOCK HERGEBEN: der Spieler wählt ihn, mindestens zwei bleiben. Der Block spielt den ganzen Lauf nicht mehr und nimmt keine Prägung an; seine Würfel
  bleiben dunkel im Vorrat stehen. Die Karte sagt vorher, daß alles auf ihm verloren ist.

### 1.3 Prestige-Auszahlung
- **[E]** Jeder beendete Lauf zahlt Prestige nach Level und Schwierigkeit.
- **[V]** `Auszahlung = floor(1,2^Level × 2,5^Startkosten-Stufe × 1,5^erfüllte Prestige-Angebote)`.
  Die Formel „Level hoch Faktor“ ist geprüft und verworfen: dort bringen doppelte Punkte bei Level 30 nur etwa 15 % mehr (hier etwa 40 %), eine steilere
  Mitte zahlt WENIGER, und hohe Startkosten lohnen sich immer.
- **[V]** Ein verfehltes Ziel zahlt mindestens 5 `MIN_PAYOUT`, der Preis einer ersten Aufwertung.
- **[V]** AUFGEBEN (Menü) zahlt dasselbe, aber erst ab dem ersten erreichten Ziel, vorher 0. So muß niemand aussichtslose Etappen absitzen, und eine einzelne
  Etappe läßt sich nicht als Farm wiederholen. „Neues Spiel“ mitten im Lauf und das Schließen des Fensters gelten als Aufgeben.
- Gebucht wird genau einmal je Lauf und sofort gespeichert, bevor die Ende-Karte erscheint.

### 1.4 Startkosten
- **[E]** Die eine Schwierigkeit dieser Fassung. Stufe s: alle DREI Balken beginnen bei 500 × 5^s, der Faktor je Level bleibt. Bonus 2,5^s.
- **[V]** Alle drei statt nur der Mitte: sonst füllt ein starker Spieler die Seiten umsonst.
- **[V]** Stufe s + 1 öffnet, wer auf Stufe s das erste Ziel erreicht. Nach oben offen. Die letzte Wahl bleibt vorgewählt.
- Ein Schritt kostet bei Level 30 etwa 6 Level (Ausgleich wäre ×3,0), bei Level 43 etwa 4 (×2,1), bei Level 75 etwa 3 (×1,7). Darum lohnt sich ×2,5 erst, wenn man
  der alten Stufe entwachsen ist.

### 1.5 Die sechs Aufwertungen
Gekauft nur zwischen den Läufen; sie gelten ab dem nächsten.

| Aufwertung (`id`) | Wirkung je Stufe | Grenze |
|---|---|---|
| Charms: Mult (`charm_mult`) | jeder additive Mult aus Charms ×2 | keine |
| Charms: Basispunkte (`charm_base`) | alle additiven Basispunkte aus Charms ×2 | keine |
| Module (`parts`) | Punkte und Mult von Vorwiderstand, Lötpunkt, Anlasser, Reihenklemme, Zählwerk ×1,5 | keine |
| Materialien (`materials`) | Mult des Rubins und Basispunkte des Bernsteins ×1,5 | keine |
| Stempel (`stamps`) | Chance +10 Prozentpunkte, daß ein Zahlen- oder Material-Paket eine Option eine Seltenheit höher zeigt (`STEP_UP_CHANCE`) | 5 (60 %) |
| Projektor (`projector`) | der Lauf beginnt mit einem mehr | 3 |

- Preis **[U]**: 5 × 2,5^n (5, 12, 31, 78, 195, 488 …), Projektor 50, 500, 5000.
- **[V]** Familien statt einzelner Charms: sonst nimmt man in jedem Lauf den einen hochgezüchteten.
- **[V]** Krits, Geld, Energie, Auslösungen und Augen-Wachstum bleiben unberührt: verdoppelte Faktoren vervielfachen sich gegenseitig.
- **[V]** Kein Kauf verteuert die anderen. Das Verteuern aller übrigen bestraft jedes Ausprobieren.
- **[V]** ALLES ZURÜCKGEBEN erstattet jederzeit zwischen den Läufen den vollen Preis, solange die Zahlen ungespielt sind.
- **[V]** Die Texte der Charms nennen weiter den Grundwert; darunter steht „Prestige ×4“. Echte Zahlen in den Texten kommen erst mit der großen Fassung.

### 1.6 Speicherdatei
- `user://prestige.cfg`, getrennt von `settings.cfg`: `version`, `points`, `levels`, `step` (letzte Wahl), `best` (je Startkosten-Stufe das höchste Level), `cleared` (Stufen mit erreichtem ersten Ziel), `runs`.
- Geschrieben nach jeder Auszahlung, jedem Kauf, jeder Rückgabe: erst `prestige.tmp`, dann die alte Datei zu `prestige.bak`, dann umbenennen.
- Geladen: die Datei, sonst die `.bak`, sonst ein leerer Stand. Eine unlesbare Datei wird als `prestige.defekt` beiseite gelegt, nie überschrieben.
- Der LAUF selbst wird weiter nicht gespeichert.

## 2. Bauvertrag

### Neu
- `data/upgrade.gd` (`Upgrade`): Katalog der sechs, `ids()`, `make(id)`, `factor(level) -> float`, `price(level) -> float` (−1 = Grenze), Name und Satz. Reine Daten.
- `core/prestige.gd` (`Prestige`, `RefCounted`): der dauerhafte Stand samt Datei. `static payout(level, step, deals) -> float`, `static start_scale(step)`,
  `buy(id)`, `refund_all()`, `open_steps()`, `book_run(run, given_up) -> Dictionary` (Beleg `{level, step, deals, base, step_bonus, deal_bonus, total, best}`),
  `static load_saved(path)`, `save(path)`. Punkte sind `float`, gezeigt über `BigNumber`.
- `core/run_offer.gd` (`RunOffer`): `static roll(run, rng) -> Dictionary` = `{kind, lead, shift, cards: [{id, gives, takes}]}`, `{}` = keines. Bucht nichts.
- `ui/offer_view.gd` (`OfferView`): Hub-Seite nach dem Muster von `PayoutLedgerView`: drei Karten, ABLEHNEN, für einen Block die Wahl unter den fünf. Meldet nur.
- `ui/prestige_view.gd` (`PrestigeView`): Karte `Card.PRESTIGE` im `TitleView`: Punkte, sechs Zeilen (jetzt → nächste Stufe, Preis), Startkosten-Wahl mit Bonus und
  bestem Level, ALLES ZURÜCKGEBEN, STARTEN. Meldet nur; buchen und speichern tut `scene_root`, wie bei den Einstellungen.

### `Stage`
- `STAGES_PER_ACT` → `STAGES_PER_GOAL`, `LEVELS_PER_BOSS` → `LEVELS_PER_GOAL`, `boss` → `goal_stage`, `is_boss` → `is_goal_stage`, `act_of` → `goal_index`.
- `Stage.new(number, from, target, scale)`: das Ziel kommt von `GameRun` (`target_of` entfällt), `scale` = 5^s. `copy()` ruft `Stage.new(number)` ohne Vorgänger und muß
  Ziel und `scale` ausdrücklich übernehmen.
- `cost_of(i, runs, scale := 1.0)`: `_costs` bleibt der eine Zwischenspeicher bei Maßstab 1; erst das Ergebnis wird mal `scale` gerechnet und gerundet. `_restart` und
  `points_to` reichen den Maßstab weiter.
- `at_goal(i)` (Mitte in der Ziel-Etappe) ersetzt `under_rule(i)`; `CTX_UNDER_RULE` → `CTX_AT_GOAL`.
- `BossStamp` bleibt, wie es ist: der Name ist historisch und meint die Stempel.

### `GameRun`
- `new_run(prestige: Prestige = null)`: kopiert `perks` (id → Stufe), `cost_step` und die Start-Projektoren. Ohne Prestige ist der Lauf der von heute, darum bleiben die
  meisten Tests unberührt.
- `goal_shift`, `goal_relief`, `goal_level()`, `lead()`, `offer`, `retired_blocks`, `prestige_deals`, `prestige_pending`, `prestige_paid`.
- `_win_stage`: Ziel erreicht → ein offenes Prestige-Angebot wird zu `prestige_deals + 1`, `goal_relief = 0`. Das Angebot würfelt erst `take_pot`, denn vorher stimmen Energie, Lager und Ports nicht.
- `book_offer(index, charm := -1, block := -1) -> Dictionary`: alles oder nichts, prüft jede Wahl vorher. `decline_offer()`.
- Projektor weg: ERST `sell_charm`, dann `projectors − 1`, dann das Signal. `CharmRowView.set_projectors` schneidet sonst still die letzte Diskette ab.
- `projector_price()` rechnet heute mit `projectors − START_PROJECTORS + 1`: nach einem hergegebenen wäre der nächste GRATIS, mit der Aufwertung wäre schon der erste teurer.
  Neu zählt `projectors_gained`, die in diesem Lauf dazugekommenen.
- `retired_blocks`: `begin_stage` gibt ihnen 0 Einsätze (wie `sitting_out_block`), `block_pressable` ist falsch. Alle Stellen mit `BLOCK_COUNT * USES_PER_BLOCK` lesen
  `hands_per_stage()` (`_state_of`, `StageText.stage_hands`, Lexikon, Simulator).
- Weg: `STAGE_COUNT`, `endless`, `enter_endless`, `victory_pending`, `run_won`, `boss_rule`, `boss_rules_seen`.
- `stage_state()`: `boss` → `goal` = `{active, number, index, away, target, lead}`; dazu `prestige` = `{now, step, deals, pending}`. Weg: `count`, `act`, `endless`, `victory`.

### Aufwertungen in der Wertung
- `charm_score_ctx()` hängt `CTX_PERKS` an. Beide ctx-Bauer (`scene_root._score_ctx_for_slots`, `RoundEngine.score_ctx_for`) mischen es schon ein.
- `DiceScoring._base_and_mult` und `ScoreBreakdown.build` lesen die vier Faktoren EINMAL je Hand und legen sie an denselben Stellen an:
  - Mult der Charms: `mult_bonus_at`, `charm_mult_bonus_at`, `die_charm_mult_at`, `die_charm_target_mult_at`, `strobe_mult`. Nicht `boot_mult_at` (der Urlader gibt den
    Mult einer ganzen Hand weiter, der schon gehoben ist).
  - Basis der Charms: `charm_base_bonus_at`, `die_charm_base_at`, `metronome_base`, `cascade_base`. Der Schwellwert des Wasserfalls bleibt an den Augen.
  - Module: `combo_steps`, `firing_base`, `firing_mult`. Materialien: `base_once_for`/`base_bonus_once`, `mult_once_for`, auch an den Gliedern.
- Die Hooks selbst bleiben, wie sie sind. In der Schrittliste sind einige Beträge `int` (`cb`, `cm`, `lb`, `lm`, `base_add`): sie werden `float`.
- Der Fumble-Vergleich trägt die Faktoren auf beiden Seiten, bleibt also gerecht.
- Außerhalb der Wertung rechnet `scene_root` (um Zeile 9451) die Anteile von `firing_base` und `firing_mult` für die Anzeige am Modul nach: dieselben Faktoren.
- `CardPack.roll_contents` bekommt die Chance als Parameter; `GameRun` reicht sie.

### Ablauf in `scene_root`
- Kassieren → `_offer_hold()` (an der Stelle von `_stage_choice_hold`, gepollt wie `_cash_out`) → Laden. Muß ein Charm weichen, führt der Weg von `_charm_swap` an die Charms und zurück.
  Rechtsklick bricht ab, gebucht ist dann nichts.
- Ziel verfehlt oder AUFGEBEN → `prestige.book_run` → `save()` → Ende-Karte mit der Rechnung („1,2^29 = 197 · Startkosten ×2,5 · Angebote ×1,5“) → PRESTIGE → STARTEN.
- „Neues Spiel“ führt immer über die Prestige-Karte. Das Menü bekommt AUFGEBEN mit Rückfrage und Betrag.
- `quit_requested` und `NOTIFICATION_WM_CLOSE_REQUEST` buchen vor dem Ende; heute fängt das Fenster-Schließen niemand ab.
- `_…_hard` beim Laufwechsel: Angebot und Charm-Wahl räumen.

### Fenster
- `StageHomeView`: das Sechseck zeigt das Ziel, die Zeile darunter statt der Regel den VORSPRUNG („7 Level voraus“, „3 Level zurück“), der Fuß statt der neun Etappen,
  was der Lauf jetzt zahlte („PRESTIGE 237 ×2,5“).
- `StageText`, `StageBarsView`, `AssignTimeline`: Boss → Ziel (`GOAL_WORD` = „ZIEL ERREICHT“). `AssignTimeline._target_of` rechnet heute das nächste Zehnfache aus; mit
  Hebung und Nachlaß stimmt das nicht mehr, das Ziel muß im Beleg stehen.
- Lexikon: raus BOSS, REGEL, die Einträge der Regeln; neu ZIEL, ANGEBOT, PRESTIGE, STARTKOSTEN; umschreiben LEVEL, ETAPPE, BLOCK, BEENDEN, TRESOR.
- Vorrat: ein hergegebener Block steht dunkel, seine Lampe wie heute die des aussetzenden (`ERSATZ`).

## 3. Zahlen
Grobes Modell auf der echten Kostenkurve (Punkte je Etappe verdoppeln sich erst, dann läßt das Wachstum je Etappe um 10 % nach; Beute nicht modelliert). Das ist kein Lauf des
Balance-Simulators, alle Werte sind **[U]**.

| Spieler | Ende ohne Angebote | Ende mit jeder Hebung |
|---|---|---|
| neu (3.000 Punkte in Etappe 1) | Etappe 9, Level 28 | dasselbe, der Vorsprung reicht nie |
| stark (100 Mio. in Etappe 1) | Etappe 21, Level 62 | Etappe 12, Level 57 |

- Mit Nachlaß im Rückstand kommt der neue Spieler bis Etappe 12.
- Auszahlung: Level 10 = 6, 20 = 38, 30 = 237, 40 = 1.469, 50 = 9.100.
- Schleife mit den Preisen aus 1.5: der erste Lauf kauft viel, danach sinkt es auf 2 bis 4 Käufe je Lauf und bleibt dort etwa 20 Läufe. Die Level pendeln um 50, weil die Startkosten
  mitsteigen. Mit Faktor 3,0 statt 2,5 stockt es ab dem 15. Lauf, mit 2,0 läuft es davon.
- Schwachpunkt: scheitert der erste Lauf bei Level 6, bringt er ohne `MIN_PAYOUT` nur 2 Punkte und keinen Kauf.

**Beim Spielen beobachten:** wie weit ein erster Lauf wirklich kommt; wie lange ein Lauf dauert; ob die Beute flutet (Level 20 = etwa 100 Stücke, Level 50 = etwa 280); ob „Block hergeben“ zu
billig ist (20 % weniger Punkte sind auf der Kurve nur rund ein Level).

## 4. Wörter
Neu: ZIEL, ZIEL-ETAPPE, VORSPRUNG, RÜCKSTAND, ANGEBOT, PRESTIGE, STARTKOSTEN, AUFWERTUNG, AUFGEBEN. Tot: Boss, Boss-Regel, Akt, Sieg, Endlos.

## 5. Bau
Drei Schritte, jeder spielbar und für sich ein Commit. Innerhalb eines Schritts gehen `core/` und `data/` vor, dann Fenster und `scene_root` gleichzeitig.

1. **Ziele**: Boss, Regel, Sieg und Endlos raus, Ziel-Etappe rein, Texte, Hub, Lexikon, Simulator lauffähig.
2. **Prestige**: `Upgrade`, `Prestige`, Datei, Startkosten, Faktoren in beiden Wertungen, Prestige- und Ende-Karte, AUFGEBEN.
3. **Angebote**: `RunOffer`, Buchung, `OfferView`, Projektor und Block hergeben.

Schritt 3 kommt zuletzt, weil sein Prestige-Angebot Schritt 2 braucht. Nach Schritt 2 läßt sich die Schleife schon spielen: gut für eine erste Prüfung.

**Tests:** `test_stage`, `test_stage_run`, `test_stage_text`, `test_assign_timeline`, `test_hub_home`, `test_title_view`, `test_secret_shop`, `test_lexikon` umstellen. Neu:
- `test_prestige`: Auszahlung, genau einmal gebucht, Kauf, Rückgabe, Datei hin und zurück, kaputte Datei, `.bak`. Immer mit eigenem Pfad, nie die Datei des Spielers.
- `test_perks`: jede Aufwertung in Wertung UND Schrittliste gleich; Stufe 0 ändert nichts.
- `test_run_offer`: jede Lage, Hebung, Nachlaß, Prestige erst beim erreichten Ziel, letzter Projektor, letzte zwei Blöcke, Projektor-Preis nach dem Hergeben.
- `test/stage_drive.gd`: `win` und `skip_to` auf Ziele.

Am Ende einmal die volle Suite, ein Boot, Sichtprüfung bei 1280 × 720, dann `CLAUDE.md` (Wurzel, `core/`, `data/`, `ui/`) samt Wörtertabelle umschreiben.

## 6. Nicht in dieser Fassung
Einzelne Charms aufwerten, Materialstufen IV und V, neue Formen, die übrigen Schwierigkeiten (Anstieg der Mitte, der Menge, der Seltenheit, −1 Projektor, −1 Hand), Boss-Regeln als Preis,
Laufspeicher.
