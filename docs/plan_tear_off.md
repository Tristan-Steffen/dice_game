# Plan: Tear-Off, ein Turm aus Bits

Stand 2027-01-02, GEBAUT, ungespielt (Probe `tools/godot_tower_probe.gd`, Bilder `E:/Generated Images/Fumble/tear_off_bau/`). Ersetzt die drei Balken, die Level, das Viertelziel und das Laufziel (`plan_etappe_drei_balken.md`, `plan_vier_viertel.md`).
Würfel, Kombinationen, Module, Charms, Stempel, Laden und Werkstatt bleiben.

**[E]** vom Spieler entschieden · **[V]** Vorschlag, offen für Einspruch · **[U]** geschätzte Zahl. Die Rechnungen stammen aus einem groben Python-Spielzeug
(Anhang); der Balance-Simulator lief nicht, gespielt ist nichts. Bilder aus der echten Spielszene: `E:/Generated Images/Fumble/tear_off_2027-01-02/`.

**Der Kern in einem Satz:** In der Grube steht EIN Turm aus Lampenreihen; jede Hand schreibt ihre Punkte binär in die unterste Reihe, wer deren letzte Lampe
erreicht, reißt sie ab und bekommt, was sie trägt, und vor jeder Runde entscheidest du, wie breit der Turm diesmal ist.

## 1. Regeln

### 1.1 Lauf
- **[E]** Zwölf Runden in vier Vierteln: zwei Runden, dann ein Boss. Nur der Boss kann den Lauf beenden.
- **[E]** Es gibt immer nur EINEN Turm. Er beginnt jede Runde neu und ist nach oben endlos.
- **[V]** Je Runde sechs Hände wie heute: drei Blöcke, jeder höchstens zweimal.

### 1.2 Die Reihe
- Eine Hand wird eine Zahl (Basis × Mult samt Krits) und steht binär im Turm: rechts die kleinste Lampe, nach links wird es mehr.
- **[E]** Jede Hand beginnt an der untersten Reihe, die noch hängt. **[V]** Was dort schon brennt, wird wirklich addiert: 271 + 432 = 703.
- **[E]** Erreicht die LÄNGE der Zahl die letzte Lampe links, reißt die Reihe ab. Die Nullen dazwischen zählen mit. Ist die Zahl länger, läuft sie in der nächsten Reihe weiter.
- **[E]** Abgerissen zahlt die Reihe drei Dinge: ihre Beute, $1 je brennender Lampe und alle ihre Lampen als BITS in den Hub.
- **[E]** Geld kommt nur aus brennenden Lampen, nie als Beute einer Reihe. Die $10 je Etappe entfallen damit.
- Ein Krit ×2 ist genau eine Lampe mehr. Das ist die Regel, die man nach zwei Runden auswendig kann.
- Was beim Ende der Runde noch hängt, verfällt samt den brennenden Lampen darin.

### 1.3 Die Breite
- **[E]** Vor jeder Runde außer der ersten stehen drei Breiten zur Wahl. Die gewählte gilt für den ganzen Turm dieser Runde.
- **[E]** Je breiter, desto mehr Beute je Reihe: **[U]** 1, 2 oder 3 Stück.
- **[E]** Mit jedem Viertel werden alle drei breiter. **[U]**

| | Runde A | Runde B | Boss |
|---|---|---|---|
| Viertel 1 | 8, ohne Wahl | 8 / 10 / 12 | 16 |
| Viertel 2 | 10 / 12 / 14 | 10 / 12 / 14 | 32 |
| Viertel 3 | 14 / 16 / 18 | 14 / 16 / 18 | 48 |
| Viertel 4 | 18 / 20 / 22 | 18 / 20 / 22 | 64 |

- **[V]** Die Wahl zeigt eine Meßlinie: so lang war deine beste Hand der letzten Runde. Damit ist die Breite eine Wette auf den eigenen Aufbau und kein Raten.
- **[V]** Vor dem Boss gibt es keine Wahl, seine Länge IST die Schwierigkeit.

### 1.4 Die Beute
- **[E]** Jede Reihe zeigt vorher, was sie trägt: Zeichen für die Art (Stempel, Modul, Essenz, Energie), Farbe für die Seltenheit.
- **[V]** Je höher die Reihe, desto seltener die Beute, nach der Chancentafel mit einem Aufschlag je Reihe. Gold hängt also sichtbar oben und lockt.
- **[V]** Abgerissene Beute gehört dir sofort und ist sicher.
- **[E]** Bis zum Ende der Etappe bleibt sie, was sie in der Reihe war: ein LICHTZEICHEN. Abgerissen fliegt es in die Zeile „Beute der Etappe“ im Hub. Erst beim KASSIEREN
  steigen die Zeichen über die Grube und werden dort zu Körpern, die an ihren Platz fliegen. In der Grube liegt während der Etappe nie ein Stück.
- Was ein Zeichen genau ist (welcher Stempel, welches Modul), steht beim Abriß fest und zeigt sich beim Kassieren.

### 1.5 Fumble
- **[V]** Ein Fumble kostet die Hand und löscht die angefangene Reihe. Abgerissenes bleibt.
- Das tut von selbst verschieden weh: an einer leeren Reihe kaum, an einer, der EINE Lampe fehlt, sehr. Die Treppe der Fumble-Kosten (n Stück Beute) entfällt.
- **[V]** Beim Boss kostet er nur die Hand.

### 1.6 Der Hub: Bits werden Boss-Lampen
- **[V]** Im Hub liegt ein REGISTER mit 16 Plätzen. Voll leert es sich und zündet EINE Lampe an der Kette des Bosses, für den ganzen Lauf.
- **[E]** Der Boss ist eine einzige Kette fester Länge. Am Spielanfang der Boss-Runde brennen die Lampen aus dem Hub schon, in Gold vom oberen Ende her.
- **[V]** Alle sechs Hände zählen zusammen und wachsen in Cyan vom unteren Ende. Treffen sich Cyan und Gold, ist der Boss besiegt.
- **[V]** Ein besiegter Boss wirft auch seine eigenen Lampen ins Register, zahlt $1 je brennender Cyan-Lampe und drei Stück Beute. Damit endet die Etappe sofort; jede
  ungespielte Hand bringt wie sonst 1 ⚡.
- Ohne den Hub bräuchte eine Kette von 64 Lampen 2⁶⁴ Punkte. Erst die Bits aus allen Runden machen sie schlagbar, darum ist jede Reihe auch Vorsorge.

## 2. Ein Zug
1. Block wählen, werfen, neu werfen wie heute.
2. **[V]** Solange Würfel liegen, zeigt die unterste Reihe im Umriß, was brennen würde, OHNE Krits; reißt sie, steht ein goldener Rahmen um sie und „+$8“ daneben.
   Das weicht von der Regel „Punkte erst nach NEHMEN“ ab. Ohne diese Vorschau kann man die Reihe nicht anspielen; die Krits bleiben die Überraschung.
3. NEHMEN. Es wird gezählt, dann läuft die Zahl von rechts nach links in die Reihe. Keine Wahl des Balkens mehr.
4. Ist die letzte Lampe erreicht: die Reihe kippt und löst sich, ihre Lampen fliegen als Bits über den Sims ins Register, ihre Zeichen in die Zeile der Beute.
5. Der Turm rückt eine Reihe nach.

**Was man dabei entscheidet:** nehmen oder neu werfen, wenn eine Lampe fehlt (Fumble löscht die Reihe); eine kleinere Kombination nehmen, wenn sie dieselbe Reihe reißt
und mehr brennende Lampen hat; einen starken Block früh bringen oder für die seltene Reihe oben aufheben; und vor der Runde die Breite.

## 3. Am Tisch

| Ort | heute | neu | Bild |
|---|---|---|---|
| Grube und Mitte darüber | ovale Mulde mit Beute, darüber getrennt der mittlere Balken | **[E]** EIN Bauteil ohne Trennung: ein hoher SCHACHT unter EINEM Glas, darin der Turm auf zwei Schienen, unten die angefangene Reihe, oben die, die noch kommen. Die Würfel liegen auf demselben Glas im oberen Teil | 2, 5 |
| links und rechts davon | Menge, Seltenheit | frei, nur Deck | 0 |
| Hub | Rad der Viertel, Level-Schacht | Boss-Kette, Register, vier Platten mit Breite und Boss je Viertel, Beute der Etappe als Lichtzeichen | 4 |
| Wahl der Breite | | drei einzelne REIHEN übereinander in der Grube, in wahrer Größe, nie drei Türme | 1 |

- Eine Lampe ist überall gleich groß, darum sieht man den Turm von Viertel zu Viertel wachsen. 22 Lampen und drei Stück Beute füllen die Grube gerade; mehr paßt nicht.
- Farben: Cyan ist, was deine Hände schreiben, Gold ist, was für immer brennt. Beute trägt ihre Seltenheit. Sonst leuchtet nichts.
- Die Kamera darf an der Grube näher heran, weil die Seitenbalken fort sind.

## 4. Was die Rechnung sagt
Würfel ohne Charms, Aufbau nur als Wachstum: 1,2 Lampen je Etappe ist etwa heute, 1,6 ein starker Lauf. 30 Läufe je Zeile, die Prozente sind also grob.

| immer gewählt | Wachstum | Reihen | Stück Beute | alle vier Bosse |
|---|---|---|---|---|
| schmal | 1,2 | 48 | 48 | 47 % |
| mittel | 1,2 | 40 | 75 | 53 % |
| breit | 1,2 | 20 | 48 | 0 % |
| breit | 1,6 | 41 | 110 | 77 % |

- Die drei Breiten haben damit je ihren Fall: schmal, wenn der Aufbau hinterherhinkt, mittel im Plan, breit für starke Läufe. Zu breit straft doppelt, weil auch die Bits fehlen.
- Der erste Versuch (8/10/12, 12/14/16, 16/18/20, 20/22/24) war zu steil: dort brachte die Mitte nicht mehr Beute als schmal und verlor ab Viertel 2 fast jeden Boss.
- Die Bosse gehen knapp aus: im Mittel werden 20, 33, 49 und 66 Lampen erreicht.
- Das Spielzeug rechnet nicht, daß mehr Beute den Aufbau beschleunigt. In Wahrheit lohnt breit also früher, als die Tabelle sagt.
- Schwachstelle: bei passender Breite reißt fast jede Hand genau EINE Reihe. Spannung entsteht nur an der Grenze. Reicht das beim Spielen nicht, wäre der nächste Griff
  ein Bonus für zwei Reihen mit einer Hand.

## 5. Was stirbt, was umzieht
- Fort: Balken Menge und Seltenheit, Kosten und Faktoren, Level, Viertelziel, Laufziel, Wahl des Balkens (`Phase.ASSIGN`), Rad und Level-Schacht, Wanne mit Rohlingen, $10 je Etappe.
- AUFSTIEG und MENGE lebten in den Seitenbalken. **[V]** Die Chancentafel steigt stattdessen fest je Viertel; die Menge steckt in der Breite.
- Charms, Ausbauten, Module und Essenzen, die Balken, Level oder Abschnitte nennen, brauchen neue Texte und Wirkungen. Gezählt sind sie noch nicht; das ist ein eigener Schritt.
- Bestwert und Startkosten: **[V]** der Lauf zählt abgerissene Bits; eine höhere Stufe der Startkosten macht den Boss jedes Viertels um vier Lampen länger (der Turm selbst kann nicht breiter werden, 22 Lampen füllen die Grube).

## 6. Bau
Alles zusammen in einem Zug, denn ohne Kern läuft keine Ansicht mehr. Fünf Teile, jedes mit eigenen Dateien:

| Teil | Dateien |
|---|---|
| Kern | `core/bit_tower.gd`, `boss_string.gd`, `stage.gd`, `stage_rewards.gd`, `game_run.gd`, `round_engine.gd`, `prestige.gd`; Wirkungen und Texte von Charms und Essenzen |
| Grube | `table/tower_body.gd` (Turm, Boss-Kette, Wahl der Breite), der hohe Schacht in `table_screen.gd`, `dice_tray.gd`, `chip_frame_view.gd`, `pot_floor_body.gd` |
| Hub | `ui/stage_home_view.gd`, `ui/boss_plates_view.gd` o. ä., `ui/stage_text.gd`, Chronik |
| Szene | `scene_root.gd`: Breite wählen, Vorschau, Abriß, Bits, Kassieren |
| Rest | Lexikon, Startkarte, Tests, `CLAUDE.md` |

### 6.1 Schnittstelle des Kerns
Zahlen sind `float`, Lampe 0 ist die kleinste (rechts). Jede Buchung liegt vor dem Licht.

```
BitTower: width, pieces (Beute je Reihe), rows: Array[{prizes: [{kind, tier}]}] (Index 0 = unterste, die noch hängt), torn (abgerissene), value (Zahl in Reihe 0)
Stage:    number, quarter 1..4, boss (bool), tower (null beim Boss), chain: BossString (null sonst), phase
BossString: length, gold (aus dem Hub, von oben), value (Summe der Hände), beaten()
GameRun:  bits (alle des Laufs), lamps() = bits / 16, register() = bits % 16, width_offer(), width_choice, choose_width(i), best_length (längste Hand der letzten Etappe)
          preview_hand(points) -> Beleg ohne Buchung; book_hand(points, key, facts) -> {refunded_by, pours: [Beleg, ...], lost, won, win}
Beleg (Turm): {points, before, after, steps, torn, bits, money, prizes, by}
  steps: [{row (laufende Nummer ab 0 in dieser Etappe), width, from, to (Zahl der Reihe danach), tears, lit (brennende Lampen), prizes, items}]
Beleg (Boss): {points, before, after, length, gold, beaten, bits, money, prizes, by, steps: []}
GameRun.stage_state() -> alles, was Ansichten zeigen: siehe 6.2
```

### 6.2 `stage_state()`
```
{phase: "shop"|"running"|"won"|"lost", number, last, quarter, boss, hands_left, hands_per_stage, hand_open, chosen_block, block_uses, can_finish, secured, finish_energy, hand_log,
 tower: {} | {width, pieces, value, torn, rows: [{prizes: [{kind, tier}]}]},          # rows ab der untersten, mindestens BitTower.AHEAD
 chain: {} | {length, gold, value, beaten},                                         # nur in der Boss-Etappe
 offer: [] | [{width, pieces}], choice, measure,                                     # Breiten der NÄCHSTEN Etappe, solange der Laden offen ist; measure = Länge der besten Hand
 hub: {bits, lamps, register, per_lamp, boss_length (des laufenden bzw. nächsten Bosses)},
 quarters: [{quarter, widths: [..], boss, state: "done"|"now"|"ahead"}],
 loot: [{kind, tier}], odds: {Seltenheit: Anteil}, lost_reason}
```

## 7. Lesarten, denen der Spieler nicht widersprochen hat
„awesome … it looks good“ (2027-01-02) galt dem Entwurf samt seinen Annahmen: Vorschau ohne Krits, ALLE Lampen einer Reihe werden Bits, ein Fumble löscht nur die angefangene Reihe.
Offen bleibt: Gibt es nach Viertel 4 weiter Etappen (endlos)? In die Grube passen höchstens 22 Lampen mit Beute.

## Anhang: Spielzeug
`E:/Generated Images/Fumble/endlosraster_2027-01-02/toy/`: `one.py` (Reihen je Runde und Breite), `whole.py` (ganzer Lauf, erster Versuch), `wholeB.py` (die Tabelle in 1.3).
Die Bilder macht `E:/Generated Images/Fumble/tear_off_2027-01-02/probe/tower.gd`; es stellt die Szene nur für das Foto um und ändert nichts am Projekt.
