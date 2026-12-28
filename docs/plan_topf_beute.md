> **Überholt durch `plan_ziel_und_seltenheit.md` (2026-12-28):** Gems, Preisleiter, Gewinne und Sofortgewinn sind fort; Beute kommt allein aus der Mitte, ihre Seltenheit wird beim Verdienen gewürfelt.

# Plan: Gems werden Gewinne, große Hände prägen sofort (2026-12-21)

Ersetzt die drei Bündel nach dem Boss (`plan_topf_buendel.md`, `plan_topf_haufen.md`). Einzahlen der Gems,
Faktor, Fumble und Stückelung (`plan_gems.md`) bleiben. Neu: EINE Preisleiter mit zwei Kursen. Nach dem
Boss-Sieg werden die Gems zum TOPF-PREIS von oben nach unten zu Gewinnen; eine einzelne große Hand prägt
schon in der Runde einen Gewinn zum halben HAND-PREIS, der als BEUTE in den Topf fällt. Alle Zahlen hier
sind geschätzt und ungemessen.

**Überholt durch `plan_wetten_aus_dem_topf.md` (2026-12-22):** der Rest nach dem Boss verfällt, der Fumble nimmt
gestaffelt Gems und feste Stückzahlen, Nebenwetten zahlen in die Beute, die Powerbank ist ein episches Stück.

## Warum
1. **Keine echte Wahl**: drei ungleiche Arten gleichen Werts haben immer einen Sieger (meist die Ware).
2. **Verwirrende Körper**: die Gems werden zu drei Haufen, zwei davon fallen weg. Das liest sich, als
   gingen zwei Drittel verloren.
3. **Willkür**: das Budget (`take_budget`, Wurzel-Kurve) ist unsichtbar; niemand weiß, wie viele Gems
   was kaufen.

## Die Leiter

Jede Stufe ist eine SELTENHEIT, in den Farben der Module (`ComboPart.RARITY_COLORS`). Ein Gewinn ist ein
Stück dieser Seltenheit; welcher ART und welches Stück, würfelt der Tisch. Eine Wahl gibt es nicht.

| Stufe | Topf-Preis | Hand-Preis |
|---|---|---|
| Legendär | 8 000 | 4 000 |
| Episch | 2 400 | 1 200 |
| Selten | 800 | 400 |
| Gewöhnlich | 300 | 150 |

- Die Preise gelten den ganzen Lauf und stehen auf der GEWINNTAFEL rechts der Grube. Der Hand-Preis ist immer die
  Hälfte (`HAND_RATE`).
- Gemessen am Ladenpreis wird der Kurs nach oben schlechter (gewöhnlich etwa 50 Gems je $, legendär über
  200): das ersetzt die Wurzel-Kurve, große Töpfe kaufen Seltenheit statt Menge.

### Was in einer Stufe liegt

| Art | Gewöhnlich | Selten | Episch | Legendär |
|---|---|---|---|---|
| Zahlen-Stempel | kleine Form, + Augen | mittlere Form, + Augen | große Form, + Augen, oder ×2 | ×4, oder ×2 auf zwei Zellen |
| Material-Stempel | kleine Form, Stufe I | mittlere Form, Stufe I | Stufe II | Stufe III |
| Sonderstempel | keiner | je nach Karte | je nach Karte | je nach Karte |
| Modul | gewöhnlich | selten | episch | legendär |
| Seele | gewöhnlich | selten | episch | legendär |
| Charm | keiner | keiner | keiner | legendär |

Module und Seelen tragen ihre Seltenheit schon (`ComboPart.RARITIES`, `Essence.Rarity`); die Stempel
bekommen sie mit Welle 0 (unten, „Stempel in Seltenheiten“).

### Chancen je Stück (Prozent)

| Art | Gewöhnlich | Selten | Episch | Legendär |
|---|---|---|---|---|
| Zahlen- bzw. Sonderstempel | 27 | 23 | 19 | 17 |
| Material-Stempel | 24 | 23 | 23 | 20 |
| Modul | 18 | 22 | 23 | 20 |
| Geld in Chips ($10 / 20 / 35 / 60) | 13 | 13 | 13 | 11 |
| Energie (1 / 2 / 4 / 6) | 10 | 10 | 12 | 10 |
| Charm | 0 | 0 | 0 | 14 |
| Seele | 8 | 9 | 10 | 8 |

- Die Seele ist in jeder Stufe die seltenste Art, Charms gibt es nur legendär.
- Jedes Stück würfelt seine Art für sich. Eine Art, die gerade nicht geht (kein freier Steckplatz, kein
  freier Projektor, keine freie Seele dieser Seltenheit), fällt aus; ihr Anteil verteilt sich im
  Verhältnis auf die übrigen. Stempel und Geld gehen immer.
  Energie fällt nur, wenn sie samt liegender ganz in den Speicher paßt.
- Innerhalb „Zahlen- bzw. Sonderstempel“ ist ab Selten jedes vierte Stück ein Sonderstempel dieser
  Seltenheit, sonst ein Zahlen-Stempel.
- Drei legendäre Stücke sind also zum Beispiel eine Seele, ein Material-Stempel III und ein Modul; alle
  drei Seelen hat eine Chance von etwa 0,05 %.

## Stempel in Seltenheiten (Welle 0, Voraussetzung)
Heute hat ein Stempel eine GRÖSSE (`Pack.tier`: Standard, Groß, Kolossal) und Material-Zellen eine Stufe.
Neu trägt jeder Stempel EINE Seltenheit (gewöhnlich, selten, episch, legendär; `Pack.rarity`, Farben und
Namen wie bei den Modulen). Sie ersetzt die Größe als Güte-Achse; „Groß“ und „Kolossal“ sterben als
Wörter.

| | Gewöhnlich | Selten | Episch | Legendär |
|---|---|---|---|---|
| Zahlen, additiv | klein, Budget 2–4 | mittel, 8–12 | groß, 12–18 | groß, 24–36 |
| Zahlen, Faktor | keiner | keiner | ×2, eine Zelle | ×4, eine Zelle; ×2, zwei Zellen |
| Material | klein, Stufe I | mittel, Stufe I | klein oder mittel, Stufe II | klein, Stufe III; mittel, Stufe II |
| Ladenpreis Zahlen / Material | $4 / $5 | $10 / $12 | $18 / $20 | $30 / $32 |

- **Faktor-Stempel** sind Zahlen-Stempel: ×2 oder ×4 auf den AKTUELLEN Wert der Seite (die Zelle
  `StampNet.KIND_FACTOR` gibt es schon, heute nur ×2 als Sonderposten). Immer eine Ladung. Innerhalb
  eines Stempels wirkt der Faktor nach den Augen (Folge in `CardStamping` bleibt), über mehrere Stempel
  zählt die Planfolge. Unter den Zahlen-Stempeln ist episch jeder dritte ein ×2, legendär jeder zweite
  ein Faktor.
- **Sonderstempel** (Pfeil, Erdungsklemme, die vier Operatoren) bekommen je EINE feste Seltenheit in
  ihrer Tabelle. Vorschlag: Erdungsklemme und Pfeil selten; Spiegel und Raster episch; Verdoppler und
  Prisma legendär. Die alte ×2-Faktor-Karte geht im epischen Zahlen-Stempel auf.
- **Pakete**: die Güte (Standard, Edel, Royal) verschiebt die Gewichte der Seltenheit statt der Größe
  (`CardPack.QUALITY_TIER_WEIGHTS` wird `QUALITY_RARITY_WEIGHTS`, die Garantie eine Mindest-Seltenheit;
  `QUALITY_LEVEL2_CHANCES` stirbt, die Material-Stufe folgt der Seltenheit). Vorschlag je Karte
  (gewöhnlich/selten/episch/legendär): Standard 70/25/5/0, Edel 40/40/17/3, Royal 15/40/35/10, Royal
  garantiert eine ab episch.
- **Lose Quellen** (Wetten, Schwarzmarkt, Topf) nennen ihre Seltenheit ausdrücklich; `loose_tier` und
  `MAX_REWARD_TIER` sterben, weil jede Form in jeden Leser paßt (`StampStick` hat EINE Größe).
- **Aussehen**: der Riegel trägt seine Seltenheit als Lampe an der Schulter wie das Modul; die Farbe der
  SORTE bleibt (`StampStoreView.pack_tint` entsättigt nicht mehr nach Größe). Schärpe und Schimmer der
  Paket-Hüllen bleiben die Güte des Pakets.
- **Code**: `Pack` (`rarity`, `tier` fort, `TIER_*`-Tabellen werden `RARITY_*`), `BossStamp.CARD_RECIPES`
  (vier Rezepte, Faktor-Zweig, `roll_card(category, rarity, rng)`), `StampNet.OPERATORS` und
  `Pack.CATALYSTS` (Feld `rarity`), `CardPack`, `ShopStock.pack_price`, `SideBet` (Ware nach Seltenheit),
  `StampStick.set_pack`, `StampStoreView`, `Pack.stamp_line`, Lexikon. Tests: `test_pack`,
  `test_boss_stamp`, `test_card_pack`, `test_card_stamping` (×4, ×2 auf zwei Zellen), `test_shop_stock`,
  `test_side_bet`, `test_bet_reward_cards`, `test_stamp_stick`, `test_stamp_store_view`.
- Diese Welle steht für sich und kommt ZUERST; sie berührt dieselben Dateien wie die noch nicht
  eingecheckten Material-Stufen (`plan_material_stufen.md`), die vorher eingecheckt sein müssen.

## Womit zu rechnen ist
Eine Hand zahlt `100 · log10(1 + 4 · r)` × Faktor, r = Handpunkte / Rundenziel; die Etappe hat
`LEG_ROUNDS` = 2 Runden zu 4 Händen (Faktor ×1, ×1,5), dann den Boss (×2, Gems doppelt, Einzahlung
150 × Faktor). Geschätzt, ungemessen, mit gleichem r in der Boss-Runde und ohne Fumble:

| r je Hand | Hand ×1 | Hand ×1,5 | Boss-Hand ×4 | Etappe etwa |
|---|---|---|---|---|
| 0,3 (knapp geschafft) | 34 | 51 | 137 | 1 200 |
| 3 | 111 | 167 | 446 | 3 200 |
| 100 | 260 | 390 | 1 041 | 7 100 |
| 1 000 000 | 660 | 990 | 2 641 | 17 500 |

Ein knapper Topf kauft also ein seltenes und ein gewöhnliches Stück, ein mittlerer ein episches und ein
seltenes, ein später zwei epische; Legendäres ist das Ziel sehr starker Läufe oder aufgeschobener Bosse.

## Regel 1: Die Hand prägt (Beute)
- Erreicht der Gem-Wert EINER genommenen Hand (nach Faktor, Inkrement, Boss-Gewicht und Zufall) einen
  Hand-Preis, wird mit der Chance `MINT_CHANCE` (30 %) daraus EIN Stück der HÖCHSTEN Stufe, die sie
  bezahlt. Es fällt fertig aus dem Einlauf in den Topf; der Rest der Hand fällt als Gems. Beispiel:
  500 Gems → mit 30 % ein seltenes Stück (400) und 100 Gems, sonst 500 Gems.
- Hände unter 150 prägen nie. Eine Grenze je Runde gibt es nicht; jede passende Hand würfelt für sich.
- Art und Stück werden beim Fallen gewürfelt und liegen dann sichtbar unter dem Glas.
- Als frei zählen Steckplätze und Projektoren abzüglich dessen, was schon als Beute liegt; eine Seele,
  die als Beute liegt, gilt als gehalten.
- **Ein Fumble kann Beute zerstören**: jedes liegende Stück fällt für sich mit derselben Chance in den
  Abfluß, mit der die Gems verloren gehen (`pot_loss()`: die Hälfte, mit Backup ein Viertel). Ein
  verziehener Fumble nimmt nichts. Ein verlorener Boss nimmt alles.
- Nach dem Boss-Sieg geht die GANZE Beute an den Spieler, auch mit Live-System (das sperrt nur die Gems).

## Regel 2: Der Topf nach dem Boss
- Der Wert (samt `rig.take_bonus()`) wird zum Topf-Preis AUTOMATISCH von oben nach unten ausgegeben: so
  viele legendäre Stücke wie möglich, vom Rest epische, dann seltene, dann gewöhnliche. Was unter 300
  bleibt, BLEIBT als Gems im Topf. Auslassen kann der Spieler keine Stufe; die Stückzahl auf der Gewinntafel ist
  genau, was er bekommt.
- Jedes Stück wird gewürfelt wie bei der Hand (Art nach den Chancen oben, dann das Stück); gewählt wird
  nichts, und nichts wird verworfen.
- Der Faktor fällt nach dem Boss auf ×1.
- Der Unterschied der zwei Kurse: die Hand prägt zum halben Preis, aber nur mit 30 % und nur aus einem
  einzelnen großen Wurf, und ihre Beute liegt bis zum Boss im Fumble-Risiko; der Topf zahlt sicher, aber
  teuer.

## Ein Beispiel (Etappe mit starkem Aufbau)
Start: 180 Gems vom letzten Mal, Faktor ×1. Der Zufall der Gem-Zahl ist weggelassen; fünf Hände erreichen
einen Hand-Preis, zwei davon prägen (erwartet wären 1,5).

**Runde 1** (Blind 10 000, ×1)

| Hand | Punkte | r | Gems | Was fällt | Topf |
|---|---|---|---|---|---|
| 1 | 6 000 | 0,6 | 20 | 20 Gems | 200 |
| 2 | 25 000 | 2,5 | 54 | 54 Gems | 254 |
| 3 | 310 000 | 31 | 151 | über 150, Wurf trifft: GEWÖHNLICH (Zahlen-Stempel) + 1 Gem | 255 |
| 4 | 12 000 | 1,2 | 34 | 34 Gems | 289 |
| 5 | 40 000 | 4 | 70 | 70 Gems | 359 |

Geschafft, Faktor ×1,5. Beute: 1 gewöhnlicher Zahlen-Stempel.

**Runde 2** (Blind 14 000, ×1,5)

| Hand | Punkte | r | Gems | Was fällt | Topf |
|---|---|---|---|---|---|
| 1 | 28 000 | 2 | 72 | 72 Gems | 431 |
| 2 | 7 000 000 | 500 | 405 | über 400, Wurf trifft: SELTEN (Modul) + 5 Gems | 436 |
| 3 | Fumble | | | halbe Gems fort, Faktor ×1; der Stempel fällt in den Abfluß, das Modul bleibt | 218 |
| 4 | 42 000 | 3 | 60 | 60 Gems | 278 |
| 5 | 56 000 | 4 | 70 | 70 Gems | 348 |

Geschafft, Faktor ×1,5. Beute: 1 seltenes Modul.

**Boss-Runde** (Ziel 35 000, ×1,5, Gems doppelt: ×3)

| Hand | Punkte | r | Gems | Was fällt | Topf |
|---|---|---|---|---|---|
| 1 | 70 000 | 2 | 143 | 143 Gems (7 unter Gewöhnlich) | 491 |
| 2 | 3 500 000 | 100 | 601 | über 400, Wurf verfehlt: 601 Gems | 1 092 |
| 3 | 350 000 | 10 | 312 | über 150, Wurf verfehlt: 312 Gems | 1 404 |
| 4 | 105 000 | 3 | 181 | über 150, Wurf verfehlt: 181 Gems | 1 585 |
| 5 | 35 000 | 1 | 90 | 90 Gems | 1 675 |

Boss besiegt: Einzahlung 150 × 1,5 = 225 → **1 900 Gems**, Beute: 1 seltenes Modul.

**Nehmen**
1. Die Beute steigt aus dem Schacht: das Modul legt sich zum Stecken in die Grube.
2. 1 900 Gems verschmelzen: 0 legendär, 0 episch, 2 selten (1 600; gewürfelt etwa ein mittlerer
   Material-Stempel und eine seltene Seele), 1 gewöhnlich (300; etwa ein kleiner Zahlen-Stempel). Rest 0,
   Faktor ×1.

Ergebnis der Etappe: 3 seltene Stücke und 1 gewöhnliches; ein gewöhnliches ging im Fumble verloren. Die
zwei Prägungen kosteten 550 Gems statt 1 100.

## Körper und Zeremonie
- **Prägung am Einlauf**: die Gems der Hand sammeln sich im Einlauf zu einem kurzen Licht, daraus fällt
  das fertige Stück als Körper, dahinter der Rest als Gems. Die Zeile seiner Stufe auf der Gewinntafel
  blitzt. Verfehlt der Wurf, fällt alles als Gems, ohne Zeichen.
- **Beute im Becken** (`PotLootBody`, `plan_ringbus.md`): die Stücke fallen als echte Körper in der Mitte der
  Grube zu einem Haufen, die Gems füllen den Ring darum. Der Zeiger über dem obersten Stück nennt es auf dem
  Grubenschirm. Beim Fumble rutschen die verlorenen Stücke mit den Gems durch den Abfluß.
- **Die GEWINNTAFEL** (`PotPayTableView`, ui/, malend): ein Aufdruck direkt auf dem Deck rechts der
  Grube, Regelbögen wie auf dem Filz eines Blackjack-Tisches, gedruckt wie auf einer Platine: Kupferlinien
  mit Lötaugen, kein Kasten, kein Körper. Der Wett-Tresen und alles rechts von ihm (Chip-Tray, Akku-Bank)
  rücken um ihre Breite samt Fuge nach rechts.

  Oben der Satz TOPF ZAHLT NACH DEM BOSS, darunter je Stufe ein Bogen in der Farbe ihrer Seltenheit: Name,
  Topf-Preis und im Lötauge die Stückzahl, die der heutige Wert nach dem Boss kauft (dieselbe Rechnung wie
  beim Nehmen). Gekauft leuchtet die Zeile, sonst steht sie matt. Der Leiterzug darunter füllt sich bis zum
  Preis, mit dem, was die höheren Stufen übriglassen: voll heißt immer leuchtend. Den Hand-Preis (immer die
  Hälfte) und die Beute nennt sie nicht: die Beute liegt sichtbar unter dem Glas, die Regel der Hand steht
  im Lexikon. `seat(state)` aus `run.pot_state()` je Bild aus `_sync_pot`, schlüssel-geschützt; eine
  Prägung läßt ihre Zeile aufblitzen, ein Fumble zählt die Stückzahl sichtbar zurück. Die Tafel nimmt keine
  Klicks. Die Zählleiste bleibt bei Faktor und Wert.
- **Nehmen** (`_pot_payout_hold`): gebucht wird ALLES in einem Zug vor dem Licht (`take_pot()`), die
  Zeremonie zeigt nur. Folge:
  1. Kamera zur Grube, die Boss-Einzahlung fällt.
  2. Das Glas öffnet, die BEUTE steigt aus dem Schacht und legt sich auf das Glas.
  3. ALLE Gems steigen und verschmelzen zum Licht (`PotFloorBody.merge`, `PotBlobBody` `MODE_GLOW`). Das
     Licht teilt sich nicht mehr.
  4. Je Stufe von oben wirft die Kugel ihre Stücke einzeln aus und schrumpft je Stück um den Preis; die
     Zeile der Gewinntafel zählt dabei herunter. Die Stücke legen sich neben die Beute; unter jedem
     schreibt das Glas seinen Namen in der Farbe seiner Seltenheit.
  5. Nach kurzem Halt gehen alle ihre bestehenden Wege: Riegel fliegen im Trage-Bogen ins Lager, Charms
     erscheinen in ihrem Projektor, Module bleiben in der Grube-Reihe zum Stecken (`_keep_pot_parts`).
  6. Was vom Licht bleibt, fällt als Gems aus dem Einlauf zurück (`PotFloorBody.drop`). Nichts fällt in
     den Abfluß.
- Das Nehmen bleibt eine modale Zeremonie, aber ohne Wahl. Ohne Beute und unter 300 gibt es keine, nur der
  Faktor fällt. Ein Klick springt ans Ende; harter Weg bleibt `_pot_ceremony_hard`.

## Code

### Welle 1: core/ (rein, mit Tests)
- **`Pot`**: neu `loot: Array[Dictionary]` (Stücke wie die heutigen Bündel-Items: `kind`, `pack`, `part`,
  `charm`, dazu `tier`), `add_loot(item)`, `clear_loot()`, `shatter_loot(share, rng)` (je Stück einzeln,
  liefert die verlorenen), `spend(amount, bonus, rng)` (Wert minus Betrag, neu gestückelt und
  verschmolzen; mit Snapshot-Bonus auf den echten Wert zurückgerechnet, nie mehr als liegt).
  `take_budget`, `TAKE_REF`, `TAKE_REF_DOLLARS` und `take` sterben. Das Leeren durch das Live-System läßt
  die Beute liegen.
- **`PotPrize`** (neu, `scripts/core/pot_prize.gd`, statisch; ersetzt `PotBundle`): `TIERS` (Seltenheit,
  Topf-Preis), `HAND_RATE`, `MINT_CHANCE`, `TYPE_WEIGHTS` (Art je Stufe), `SPECIAL_SHARE` (Anteil der
  Sonderstempel). `hand_tier(value) -> int` (höchste bezahlte Stufe zum Hand-Preis, −1 = keine),
  `roll_type(run, tier, rng)` (über die gehenden Arten), `roll_piece(run, tier, rng) -> Dictionary`.
  `counts(worth) -> Array[int]` rechnet rein die Stückzahl je Stufe (speist auch die Gewinntafel).
  `roll(run, worth, rng) -> Array[Dictionary]` liefert die Stücke von oben nach unten; keine gehaltene
  oder schon liegende Seele, kein gehaltener Charm, nie mehr Module und Charms als frei. Die Greifer
  (`pick_stamp`, `pick_part`, `_jackpot_soul`, `_jackpot_charm`, `part_room`, `ITEM_…`) ziehen aus
  `PotBundle` um und greifen GENAU eine Seltenheit statt nach Budget.
- **`GameRun`**:
  - `pay_hand_gems` fragt nach dem Rechnen des Hand-Werts `PotPrize.hand_tier` und würfelt
    `MINT_CHANCE` (mit dem übergebenen `rng`): trifft er, geht das Stück nach `pot.loot` und eingezahlt
    wird der Rest; der Beleg trägt `loot` und `minted` (Preis).
  - `book_fumble` ruft nach `pot.shatter` auch `pot.shatter_loot(pot_loss(), ctx.rng)`; der Beleg trägt
    `loot_lost`. Backup, Cold Storage und Schornsteinfeger gelten für die Beute wie für die Gems.
  - `grant_boss_reward` stellt `pot_payout_pending` und würfelt `pot_prizes` (`PotPrize.roll`; mit
    Live-System leer): das gezeigte Stück ist das gebuchte. `pot_offers` stirbt.
  - `take_pot() -> Dictionary` bucht Beute und Gewinne atomar über die heutigen Wege (`_stash_pack`,
    `stash_part(…, false, true)`, `_grant_charm`), `pot.spend(Summe der Preise)`, `pot.keeps = 0`,
    `pot_payout_pending = false`. Was keinen Platz findet (Steckplatz, Projektor), zahlt seinen
    Ladenpreis als Geld. Der Index-Parameter stirbt.
  - `pot_state()` trägt `loot`, `prizes`, `counts` statt `take_budget` und `offers`.
- **`RoundEngine`** und `tools/sim`: Prägung und Beute-Verlust folgen aus `pay_hand_gems` und
  `book_fumble` von selbst; `take_pot()` ohne Wahl, `pick_pot_bundle` des Bots stirbt. Der Simulator wird
  nur angepaßt, nicht gefahren.
- Tests: `test_pot_prize.gd` ersetzt `test_pot_bundle.gd`; `test_pot.gd`, `test_fumble_booking.gd`,
  `test_game_run.gd`, `test_expansion_run.gd`, `test_expansion_scoring.gd`, `test_round_engine.gd`,
  `test_sim_run.gd` nachziehen. Fälle: das Beispiel oben mit festen Würfen (1 900 → 2 selten,
  1 gewöhnlich, Rest 0), Hand-Preis genau getroffen und um 1 verfehlt, `MINT_CHANCE` 0 und 1 (static var
  für Tests, danach zurückstellen), höchste Stufe gewinnt, zwei Prägungen in einer Runde, Fumble zieht
  Beute je Stück (Anteil 0, 0,5, 1), verziehener Fumble nimmt nichts, `TYPE_WEIGHTS` summieren je Stufe
  100 und die Seele ist überall die kleinste, Charm nur legendär, eine gesperrte Art fällt aus (ohne
  Projektor, ohne Steckplatz, ohne freie Seele), jedes Stück trägt genau die Seltenheit seiner Stufe,
  Snapshot hebt eine Stufe, volles Lager (`store_waiting`).

### Welle 2: table/, ui/, scene_root
- **`PotLootBody`** (aus `PotHeapsBody`): Lage nach `plan_ringbus.md`; beim Nehmen liegen Beute und Gewinne
  als Reihen auf dem Glas. In den Abfluß fällt nur beim Fumble etwas.
- **`PotPayTableView`** (neu, ui/) und `TableScreen.place_pot_table_window(rect)`: die Gewinntafel. Ihr
  Rechteck rechnet `scene_root._setup_table_screen` aus der Grube (`pit_r.end.x + PIT_SIDE_GAP`, so
  hoch wie die Grube); `win_pos` des Wett-Tresens beginnt dahinter. Sie steht in `deck_furniture`
  (das Deck wird nur einmal gebacken) und ist kein Spiegel-Fenster. Nachziehen: `link_main_bus`,
  `TableBodyView.CONTENT`, `EXTRA_RIGHT` bzw. `RESOLUTION`, falls die Anzeige rechts nicht reicht, die
  Kamera-Ziele von Grube, Wett-Tresen, Chip-Tray und Akku-Bank, `_bet_cavity_reach`.
- **`PotBlobBody`**: `MODE_SPLIT` stirbt; neu der Auswurf eines Stücks und das Schrumpfen auf den
  Restwert.
- **`PotBundleView`** stirbt ersatzlos (keine Wahl, keine Hub-Seite); die Namen unter den Stücken malt
  `TableScreen` auf den Grubenboden (`set_pit_prize_labels`).
- **`scene_root`**: `_play_pot_deposits` spielt die Prägung (Beleg `loot`), `_play_pot_fumble` den
  Beute-Verlust (`loot_lost`); `_pot_payout_hold` wird zur Folge oben, ohne `_pot_choice`,
  `_pot_pick_at`, `_frame_pot_choice`, `_handle_pot_payout_input` (bleibt: Klick springt ans Ende) und
  `_drop_unchosen_heaps`; `_book_pot_choice` wird `_book_pot_take`. Danach einmal headless booten.
- **`BossOfferView`**: der Lohn nennt die Beute in einer Zeile und die Gewinne, die der Wert heute
  kauft, statt „die Bündel“.
- Tests: `test_pot_loot_body.gd` (ersetzt `test_pot_heaps_body.gd`), `test_pot_pay_table_view.gd`
  (vier Zeilen, drei Spalten, ungeschnitten), `test_table_screen`, `test_camera_rig`,
  `test_side_bet_counter`, `test_pot_blob_body.gd`, `test_boss_offer_view.gd`;
  `test_pot_bundle_view.gd` stirbt. Die Probe `tools/godot_pot_bundle_probe.gd` wird zur Probe des
  Nehmens (Bilder nach `E:/Generated Images/Fumble/topf_beute/`).

### Welle 3: Wörter und Dateien
- Lexikon: „Topf nehmen“ neu, Einträge „Beute“, „Gewinn“ und die Regel der Hand samt 30 % (ein Wort
  dafür suchen: „Prägung“ gehört der Werkstatt); „Bündel“ fort.
- CLAUDE.md der Wurzel (Topf-Absatz, Fumble-Absatz, Topf-Ausnahme im Bewegungs-Gesetz, MODAL-Liste ohne
  „Wahl des Bündels“, Wörter-Tabelle: Beute = `pot.loot`, Gewinn = `PotPrize`, `pot_prizes`; tot:
  Bündel, Haufen für den Topf, Kasse/Ware als Topf-Wörter), dazu `core/`, `table/`, `ui/`: die Absätze
  UMSCHREIBEN.
- `--import` einmal nach dem Anlegen der neuen Klassen.

## Reihenfolge
Welle 0 (Stempel in Seltenheiten, Faktor-Stempel) zuerst, dann 1 bis 3. Begonnen wird erst, wenn die
Material-Stufen eingecheckt und gepusht sind (Zusage des Nutzers).

## Lauf-Regeln für jeden Brief
Während der Arbeit nur einzelne Skripte per `-gselect`; EIN voller Suiten-Pass am Ende, das Log auf
`Ignoring|Parse Error` greppen. Jeder Godot-Lauf im Vordergrund mit `--quit-after` und `timeout`, nie zwei
zugleich. Kein Simulator.

## Entschieden (2026-12-21)
- Prägung: jede Hand, die einen Hand-Preis erreicht, mit 30 %; keine Grenze je Runde.
- Nach dem Boss automatisch von oben nach unten, ohne Auslassen, ohne Wahl.
- Ein Fumble kann Beute zerstören.
- Seltenheit ersetzt die Größe der Stempel; ×2 episch, ×4 legendär.
- Gewinntafel: nur Seltenheit, Preis, Jetzt.

## Offen
- **Alle Preise und die 30 %** sind aus der Gem-Formel geschätzt, nicht gemessen.
- **Stempel-Seltenheit**: Rezepte, Preise, Paket-Gewichte und die Seltenheit der Sonderstempel sind
  Vorschläge. ×4 auf den aktuellen Wert ist sehr stark (Bernstein III rechnet Augen²); Stellschrauben
  sind Anteil und Ladungen.
- **Mehr Ware als heute**: das Beispiel bringt 3 seltene Stücke und 1 gewöhnliches, wo der heutige Topf
  von 1 900 etwa $27 kaufte. Stellschrauben: die Preise, `HAND_RATE`, `MINT_CHANCE`.
- **Platz im Schacht**: bei 1280 × 720 an der Gruben-Station prüfen.
- **Gewinntafel**: sie soll von der Gruben-Station lesbar sein (Schrift ab etwa 10 px), das Bild der
  Grube muß sie also mit fassen; wie breit sie dafür wird und ob die Anzeige rechts reicht, zeigt erst
  eine Sichtprobe. Stil: Aufdruck wie auf Filz, aber im Ton des Tisches (leuchtende Linien, kein Retro).
