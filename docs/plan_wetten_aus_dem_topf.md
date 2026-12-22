# Plan: Wetten aus dem Topf, gestaffelter Fumble, restloser Topf

Stand 2026-12-22: gebaut, ungespielt. `[U]` = geschätzt, ungemessen (der Simulator läuft nur auf Ansage).
Baut auf `plan_topf_beute.md` und `plan_gems.md` auf und ersetzt dort: den Rest nach dem Boss, den
Fumble-Anteil und den Satz „jedes Stück fällt für sich“.

## 1. Warum
- Der Topf füllt sich heute von selbst. Als Bank der Nebenwetten wird er jede Runde eine Entscheidung:
  wachsen lassen oder riskieren.
- Einsatz und Gewinn sprechen EINE Währung und EINE Preisleiter statt vier Einsatzarten und eigener Warentabelle.
- Der Fumble bestraft Gewohnheit statt Zufall: der erste ist zu verschmerzen, der vierte räumt fast alles.

## 2. Entschieden (Spieler, 2026-12-22)
1. Einsätze kommen aus dem Topf: Gems oder ein Stück Beute. Gewinne sind Stücke und liegen als Beute im Becken.
2. In der ersten Runde nach einem Boss gibt es keine Nebenwette.
3. Der Boss verbraucht ALLE Gems. Was kein Stück mehr kauft, verfällt ohne Gegenwert.
4. Die Powerbank ist ein epischer Gewinn und trägt überall die Farbe Episch.
5. Je mehr und je besser die Beute, desto wertvoller die Angebote.
6. Der n-te Fumble der Etappe zerstört n × 20 % der Gems und n Stücke. Der Zähler fällt nach jedem Boss auf 0
   und steht sichtbar an der Grube.

## 3. Regeln

### 3.1 Fumble
| n-ter Fumble der Etappe | Gems (Stücke) | Beute | bleibt insgesamt | bisher |
|---|---|---|---|---|
| 1 | 20 % | 1 | 80 % | 50 % |
| 2 | 40 % | 2 | 48 % | 25 % |
| 3 | 60 % | 3 | 19 % | 12,5 % |
| 4 | 80 % | 4 | 4 % | 6 % |
| ab 5 | 100 % | 5, 6 … | 0 % | 3 % |

- n ist `leg_fumbles` NACH dem Hochzählen; der Zähler existiert und fällt schon heute nach dem Boss.
- Aufschieben setzt ihn nicht zurück: wer den Boss vertagt, trägt seine Fumbles weiter.
- Welche Stücke fallen, ist Zufall. Liegen weniger als n, fallen alle.
- Der Punkteverlust (`fumble_loss()`) bleibt, wie er ist. Zurückgerollte Fumbles (Rollback, Undo) zählen nicht.

Was am alten Anteil hängt:

| Was | neu |
|---|---|
| Backup | halber Gem-Verlust (10, 20 … höchstens 50 %) und ein Stück weniger (n − 1) |
| Redundanz | zieht wie heute {v} Prozentpunkte ab, nach der Halbierung |
| Cold Storage | unverändert: weder Gems noch Beute |
| Schornsteinfeger | erster Fumble der Runde: keine Punkte verloren, und der Etappen-Zähler steigt nicht. Gems und Beute fallen nach der Stufe, die an der Reihe war |

`round_fumbles` und `farkle_count` zählen beim Schornsteinfeger weiter; nur `leg_fumbles` bleibt stehen.

### 3.2 Der Boss räumt den Topf
- `take_pot()` gibt den Wert wie heute von oben nach unten aus und leert danach die Gems ganz.
- Der höchste mögliche Verlust ist 209 (ein Gem unter dem gewöhnlichen Stück). Darum nennt die Gewinntafel den
  Abstand: „Noch 37 bis Gewöhnlich“, „Noch 90 bis Selten“. Gezeigt wird die Stufe mit dem kleinsten Abstand
  (Topf-Preis minus dem, was die höheren Stufen übriglassen).
- Das Live-System nimmt weiter keine Gems; sie verfallen zur neuen Etappe wie bei allen.

### 3.3 Powerbank
- Neue Art `powerbank` in `PotPrize`, nur in der Stufe Episch, Gewicht 6 `[U]`; Zahlen, Material und Module geben
  dort je 2 ab (17 / 21 / 21), die Summe bleibt 100.
- Sie fällt nur, solange der Speicher noch eine Reihe trägt, liegende und verwettete Powerbanks mitgezählt.
- `take_pot` bucht sie VOR der Energie, damit die Energie in die neue Reihe paßt. Ist der Speicher inzwischen voll
  (Kauf im Schwarzmarkt), zahlt sie die Energie eines epischen Stücks (`ENERGY_AMOUNTS`).
- `GameRun.POWERBANK_RARITY` ist die eine Quelle. Lampe am Körper violett statt grün, Name und Schild in Episch:
  im Schwarzmarkt, im Becken, beim Nehmen und als Wett-Gewinn. Ihr Preis im Schwarzmarkt bleibt.
- Als Topf-Stück kann sie auch ein Sofortgewinn sein.

### 3.4 Wann Wetten ausliegen
- `GameRun.side_bets_open()`: falsch im Laden nach einem Boss (dort ist `in_boss_round` noch wahr), sonst wahr.
  Runde 1 des Laufs hat wie heute keine Auslage.
- Offen sind damit Runde 2 jeder Etappe, jede aufgeschobene Runde und die Boss-Runde. In der Boss-Runde werden
  Wetten vor `grant_boss_reward` abgerechnet: ihr Gewinn wird sofort mitgenommen.
- In der gesperrten Runde bleiben die Fassungen zu, die Karten auf dem Grubenboden erscheinen nicht.

### 3.5 Einsatz und Gewinn
Drei Angebote wie bisher, Bedingung und Schwierigkeit aus `SideBet.TEMPLATES`. Den Einsatz würfelt das Auslegen aus
dem Topf, er steht danach fest. Der Gewinn ist ein fertiges Stück (`PotPrize.roll_piece`): das gezeigte ist das
gebuchte.

**Gem-Wette** (`Stake.GEMS`): Einsatz = Topf-Preis des Gewinns / Quote, auf 5 gerundet.

| Gewinn | leicht (2,0) | mittel (2,5) | schwer (3,0) |
|---|---|---|---|
| Gewöhnlich (210) | 105 | 85 | 70 |
| Selten (560) | 280 | 225 | 185 |
| Episch (1700) | 850 | 680 | 565 |
| Legendär (5600) | 2800 | 2240 | 1865 |

- Die Stufe folgt dem GESAMTWERT W = Gems + Topf-Preise der liegenden Beute: die höchste, deren Einsatz höchstens
  `STAKE_SHARE` = 40 % `[U]` von W ist und von den Gems bezahlt werden kann. Paßt keine, Gewöhnlich, soweit die
  Gems reichen.
- So hebt gute Beute die Angebote, ohne etwas zu verschenken: der Einsatz wächst mit dem Gewinn.

**Beute-Wette** (`Stake.LOOT`): Einsatz ist ein genanntes Stück aus dem Becken.

| Einsatz | leicht | mittel | schwer |
|---|---|---|---|
| Gewöhnlich, Selten, Episch | Stück zurück + eines derselben Stufe | ein Stück der nächsten Stufe | nächste Stufe + Stück zurück |
| Legendär | Stück zurück + ein episches | ebenso | ebenso |

- Das entspricht Faktor 2, etwa 3 und etwa 4. Nur bei Legendär ist es 1,3: höher geht die Leiter nicht.
- Höchstens EINE Beute-Wette je Auslage, sicher dabei, sobald Beute liegt. Das Stück wird gewichtet gezogen
  (Gewicht = Stufe + 1), bessere öfter.
- Auch Chips und Energie, die als Beute liegen, sind Stücke und damit Einsatz. Geld und Energie aus der BÖRSE
  sowie Stempel aus dem Lager sind keine Einsätze mehr.

**Anteil-Wette** (`Stake.GEMS_PER_HAND`, `Stake.GEMS_PER_DIE`; heute Tischgebühr und Würfelzoll): kostet beim Setzen
nichts. Die Wette behält 40 % der Gems jeder Hand bzw. 10 % je genommenem Würfel (zusammen höchstens 100 %) `[U]`,
Gewinn ein gewöhnliches Stück.
- Der Anteil gilt dem, was die Hand EINZAHLT (nach Sofortgewinn, samt Hebel und Boss-Gewicht); die Prägung bleibt
  unberührt.
- Sie kann nie platzen: `voided` stirbt.
- Reichen die Gems für keine Gem-Wette, liegt immer mindestens eine Anteil-Wette aus. Dafür gehen beide ohne
  Freischalt-Stufe.

**Abrechnung** (Rundenende, Topf-Stand danach):
- Gewonnen: Gewinn und ein zurückkehrendes Stück gehen nach `pot.loot`. Verloren oder Runde nicht geschafft: der
  Einsatz ist fort.
- Während die Wette läuft, liegt der Einsatz nicht im Topf: kein Fumble trifft ihn. Der Gewinn ist erst ab der
  Abrechnung in Gefahr.
- `Pot`-Wert-Leser (Live-System, Archiv) sehen verwettete Gems nicht. Das ist gewollt.
- Quotenblatt: jede gewonnene Wette legt ein zweites, frisch gewürfeltes Stück der Gewinn-Stufe dazu `[U]`; ein
  zurückkehrender Einsatz verdoppelt sich nicht.
- `PotPrize.room_of` zählt Gewinne und Einsätze laufender Wetten als belegt, sonst prägt eine Hand denselben Charm
  oder den letzten Steckplatz ein zweites Mal. Die drei Angebote teilen sich beim Würfeln einen `room`.
- Ein volles Lager sperrt keine Wette mehr: Stempel kommen erst mit `take_pot`, dort wartet Überzähliges in
  `store_waiting`.

### 3.6 Beispiel einer Etappe
1. Runde 1: keine Wette, die Hände zahlen 340 Gems und prägen ein gewöhnliches Stück.
2. Vor Runde 2: W = 340 + 210 = 550, Grenze 220. Ausliegen: „Kein Fumble“ (mittel) 85 Gems → Gewöhnlich; „Große
   Straße“ (schwer) 185 Gems → Selten; „Zweimal Zwei Paare“ (mittel) das gewöhnliche Stück → Selten.
3. Der Spieler setzt das Stück. In Runde 2 fumbelt er einmal: 20 % der Gems fallen, aber kein Stück, denn seines
   steckt in der Wette. Er gewinnt und hat ein seltenes Stück.
4. Boss-Runde: der nächste Fumble kostete 40 % und das seltene Stück. Nach dem Sieg kaufen die Gems von oben nach
   unten, der Rest verfällt, die Lampen gehen aus.

## 4. Anzeige
- **Fumble-Lampen**: fünf rote Lampen auf dem Gruben-Rahmen neben dem Hand-Zähler, je Fumble der Etappe eine an; ab
  fünf alle. Körper in `PotCounterBody` über `seat(state, hard)`. Die nächste glimmt, solange ein Neuwurf droht.
- **Neuwurf-Knopf**: statt „ · Topf!“ der Preis, „Fumble: −40 % Gems, 2 Stücke“ (mit Backup und Cold Storage die
  echten Zahlen, nur was wirklich liegt). Hebt die alte Regel „ohne Prozent“ auf. Paßt er nicht auf den Knopf,
  steht er in der Regelzeile darunter.
- **Wett-Karten** (Grubenboden, nur dort wird gesetzt): Ziel groß, darunter „85 Gems → Seltener Stempel“ bzw. „Dein Rubin-Stempel
  → …“; der Gewinn in der Farbe seiner Seltenheit, ein zurückkehrender Einsatz als „+ Einsatz zurück“.
- **Fassungen** (Entwurf C, 2026-12-22, `BetSocketBody`): drei Schächte zwischen Grubenrahmen und Gewinntafel, vor dem
  Setzen dunkel verschlossen. Sie ersetzen den alten Tresen hinter der Tafel samt Wett-Chip, Halter und Tablett.
- **Zustand**: LÄUFT blau mit wanderndem Licht und Stand, GEWONNEN grün und still mit gehobenem Preis, VERLOREN rot mit
  geschlossenem Laden. Er steht bis zur nächsten Auslage. Was nur gut steht, bleibt blau.
- **Setzen**: Gems verlassen den Topf als Licht vom Einlauf zur Fassung (Zahlung ist Licht). Ein Beute-Stück steigt
  durchs Glas, fliegt im Trage-Bogen auf ihre Bühne und versinkt mit ihr; dann steigt der Gewinn. Das ist eine
  Ausnahme im Bewegungs-Gesetz und wird dort benannt.
- **Gewinn**: bei der Abrechnung versinkt er, sein Licht läuft zum Einlauf, dort fällt er als Beute heraus: derselbe Weg
  wie der Sofortgewinn (`_release_bet_loot`).
- **Anteil-Wette**: ihr Teil der Gems zweigt als Licht zur Fassung ab, statt einzulaufen; deren Lampen blitzen.
- **Charm als Gewinn**: seine Diskette ist höher als eine Fassung, darum höchstens einer je Auslage, und zwar oben.
- **Rest nach dem Boss**: die übrigen Gems verglimmen im Ring. Sie fallen NICHT in den Abfluß, denn der heißt Fumble.
  Auch das Leeren des Live-Systems nimmt diesen Weg.
- **Auszahlungs-Seite**: Wetten stellen dort keine Ware und keine Geldzeile mehr.

## 5. Bau
Echte Feature-Welle: Opus-Agent nach diesem Plan, Phasen nacheinander, nie zwei Godot-Läufe zugleich. Der
Arbeitsbaum trägt viele uncommittete Änderungen: sie werden vorher committet, sonst ist die Welle nicht zu trennen.

**Phase 1, Topf und Fumble (`core/`, `data/`)**
- `pot.gd`: `shatter_loot(count, rng)` zieht eine Stückzahl statt eines Anteils; `take_loot(item)`; `spend` weicht
  dem vollständigen Leeren (`clear`).
- `expansion_rig.gd`: `FUMBLE_GEM_STEP := 0.2`, `pot_loss(n)`, `loot_loss(n)`; `FUMBLE_POT_LOSS` und `BACKUP_POT_LOSS`
  sterben; die Zeile der Expansion-Auskunft nennt den nächsten Fumble.
- `game_run.gd`: `book_fumble`, `next_fumble_cost()` (die eine Quelle für Knopf, Lampen und Buchung), `take_pot`,
  `pot_state` (dazu `fumbles`, `next_fumble`, `next_gap`), `POWERBANK_RARITY`; `CHIMNEY_POT_LOSS` stirbt.
- `pot_prize.gd`: Powerbank, `room_of` mit Wetten, `next_gap(worth)`.
- Texte in `patch.gd` (Live-System: „Nach jedem Boss leer“ entfällt), `expansion.gd` (Backup), `charm.gd`
  (Schornsteinfeger, Quotenblatt).

**Phase 2, Wetten (`core/`)**
- `side_bet.gd`: neue Einsatzarten, `roll_offers(count, tier, quota, run, rng)`, Felder `stake_gems`, `stake_item`,
  `prize`, `returns_stake`. Es sterben `Payout`, `WARES`, alle `reward_…`-Funktionen, `voided`, `stake_packs`,
  `stake_energy`, die Geld-Einsätze und festen Gewinne der Vorlagen. „Nachschub“ und „Reinraum“ fallen weg: ohne ihren
  Sonderlohn verdoppeln sie „Die lange Reihe“ und „Hoher Einsatz“.
- `game_run.gd`: `side_bets_open`, `can_place_side_bet`, `place_side_bet`, `tax_side_bets(hand_dice, value)`, gerufen
  aus `pay_hand_gems(points, rng, hand_dice)` (Beleg `taxed`), `resolve_side_bets`. Es sterben `pack_stock`,
  `stake_packs_for`, `side_bet_store_blocked`, `_consume_packs`, `_refund_side_bet` und der Wett-Anteil von
  `store_reserved`, soweit sonst niemand sie ruft.
- `round_engine.gd` zieht jede dieser Buchungen nach.

**Phase 3, Körper und Fenster (`table/`, `ui/`)**
- `pot_counter_body.gd` (Lampen), `pot_loot_body.gd` (Powerbank, einzelnes Stück herausgeben), `bet_chip_body.gd`
  (Halter für Gem-Licht und Beute-Stück), `bet_prize_view.gd`/`bet_reward_body.gd` (zeigen ein `PotPrize`-Stück), der
  Powerbank-Körper aus `secret_shop_body.gd` als gemeinsame Quelle.
- `side_bet_panel.gd`, `pit_bet_offer_view.gd`, `pot_pay_table_view.gd` (Abstandszeile), `secret_shop_view.gd`,
  `boss_offer_view.gd` (Powerbank in der Beutezeile), `lexikon.gd` (Nebenwette, Fumble, Topf, Gems, Topf nehmen,
  Energie, Powerbank).

**Phase 4, `scene_root.gd`**
- Setzen, Wurf des Einsatzes, Abrechnung über den Einlauf, Lampen und Knopf, Verglimmen des Rests. Geld- und
  Warenwege der Wetten auf der Auszahlungs-Seite (`_play_bet_money_payouts`, `_play_bet_goods_payouts`,
  `_bet_ledger_plan`, `_withhold_payout_packs`) sterben, soweit nur Wetten sie nutzen.
- Danach einmal headless booten.

**Phase 5, Pflege**
- CLAUDE.md der Wurzel (Topf, Fumble, Bewegungs-Gesetz, Lager reserviert) und die in `core/`, `table/`, `ui/`;
  `plan_topf_beute.md` und `plan_gems.md` verweisen auf diesen Plan.
- `tools/sim/`: `sim_bot_gierig` ruft `pot_loss()` ohne n; umstellen, nicht laufen lassen.

## 6. Tests
Während des Baus nur einzelne Skripte per `-gselect`, am Ende EIN voller Pass; das Log auf `Ignoring|Parse Error`
prüfen.
- Fumble: Stufen 1 bis 6, weniger Beute als n, Backup, Redundanz bis 0, Cold Storage, Schornsteinfeger ohne
  Hochzählen, Rücksetzen nur nach dem Boss, Aufschieben behält den Zähler; angekündigter Preis = gebuchter Verlust.
- Topf: nach `take_pot` sind die Gems leer, auch bei 209 und mit Snapshot; `next_gap` genau am Preis, eins darunter,
  und wenn eine höhere Stufe näher liegt.
- Powerbank: nur episch, nie über dem Speicher-Deckel, vor der Energie gebucht, Ersatz bei vollem Speicher;
  `TYPE_WEIGHTS` summieren auf 100.
- Wetten: gesperrt nach dem Boss; jede Zeile beider Tabellen aus 3.5; mehr Beute hebt die Stufe; leerer Topf bietet
  eine Anteil-Wette; zwei Wetten können denselben Gem nicht zweimal setzen; Fumble läßt Einsätze in Ruhe; Gewinn der
  Boss-Runde geht mit `take_pot` an den Spieler; gezeigtes Stück = gebuchtes Stück.
- Alle Wett- und Knopftexte passen ungeschnitten (Katalog-Test). Sichtprobe bei 1280 × 720 an der Gruben-Station.

## 7. Offen
- **Geld**: Wetten ziehen keins mehr ab und zahlen keins mehr. Ob Ladenpreise nachziehen müssen, zeigt erst Spielen.
- **Milder als heute** bis zum dritten Fumble. Soll es härter sein, ist `FUMBLE_GEM_STEP` die Stellschraube (0,3).
- **Legendäre Beute-Wette** zahlt nur Faktor 1,3 und wird vermutlich selten genommen. Stellschraube: zwei epische
  Stücke bei mittel und schwer.
- **Anteil-Wette in einer Hebel-Runde** kostet ein Vielfaches bei gleichem Gewinn. Der Spieler kann sie nach der
  Hebel-Wahl noch meiden, eine schon gesetzte aber nicht zurücknehmen.
