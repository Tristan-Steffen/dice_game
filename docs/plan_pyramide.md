# Pyramide: die Kombinationen lösen einander aus (Kettenreaktion)

Auftrag des Nutzers, 2027-01-02: jede Kombination hat EINEN Steckplatz, auch die unterste Ebene; jede Kombination im
getroffenen Teil der Pyramide löst aus, samt Modul; jede höchstens EINMAL je Hand; darum deutlich kleinere Grundwerte.
Ersetzt `plan_kombi_reihen.md` (vier Reihen zu fünf Plätzen). Bilder: `E:/Generated Images/Fumble/module_neu_2027-01-02/recombined.html`, Brett 2 (dort noch mit Mehrfach-Auslösung).

## Regel in einem Satz
Das Licht fällt von der besten liegenden Kombination durch alles, was darunter steht; jede getroffene gibt einmal ihre Punkte, ihren Mult und ihr Modul dazu.

| Ebene (Reihe im Code) | von links nach rechts |
|---|---|
| 0 | Sechserpasch |
| 1 | Große Straße, Fünferpasch |
| 2 | Viererpasch mit Paar, Doppelter Dreierpasch |
| 3 | Viererpasch, Full House, Drei Zweierpäsche |
| 4 | Kleine Straße, Dreierpasch, Zwei Paare, Paar |

Fälle (`ComboRows.FALLS`): 6→GS,5 · GS→4+2 · 5→3+3 · 4+2→4,FH · 3+3→FH,222 · 4→KS,3 · FH→3,2P · 222→2P,P. Getroffen: 1 / 3 / 6 / 7 / 12.

## Festlegungen (Lesarten, vom Nutzer noch nicht bestätigt)
- **EIN Topf**: Punkte und Mult aller getroffenen Kombinationen addieren sich zu einer Hand, Punkte × Mult. Würfel-Module aller getroffenen Plätze wirken auf jeden Kombinationswürfel, Krits auf die ganze Hand, Zähler, Geld und Energie je getroffenem Modul einmal.
- **Lichtquelle** ist die ranghöchste LIEGENDE Kombination (`HAND_PRIORITY`), auch wenn weniger gewählt ist: Abwählen bringt so nie andere Module. Kombinationswürfel und `key` (Charms, Rampenlicht) bleiben die der Auswahl.
- **Zuschlag je Ebene** (`ROW_BONUS`) bleibt: oben fällt selten Licht, dafür zahlt ein Modul dort mehr (`tier_of` 0 bis 4).
- **Reihenklemme**: +Mult je getroffenem Modul. **Kopplung**: alle Module UNTER ihr (in ihrem Teil der Pyramide) zählen doppelt, nie vierfach.
- Grundwerte unten tragen die Last, oben kommt wenig dazu (die Summen wachsen doppelt: Punkte UND Mult). Geschätzt, ungespielt:

| | eigen | Summe | zahlt etwa (Augen 3,5) | bisher |
|---|---|---|---|---|
| Paar | 4 +2 | 4 × 2 | 22 | 34 |
| Zwei Paare | 4 +3 | 4 × 3 | 54 | 87 |
| Dreierpasch | 8 +3 | 8 × 3 | 56 | 86 |
| Kleine Straße | 8 +3 | 8 × 3 | 76 | 158 |
| Viererpasch | 2 +1 | 18 × 7 | 224 | 156 |
| Full House | 2 +1 | 14 × 7 | 220 | 182 |
| Drei Zweierpäsche | 4 +2 | 12 × 7 | 231 | 265 |
| Doppelter Dreierpasch | 3 +1 | 25 × 12 | 552 | 285 |
| Viererpasch mit Paar | 3 +1 | 27 × 12 | 576 | 366 |
| Große Straße | 4 +2 | 31 × 14 | 728 | 528 |
| Fünferpasch | 7 +3 | 32 × 15 | 742 | 675 |
| Sechserpasch | 8 +3 | 57 × 25 | 1950 | 1215 |

## Vertrag Kern ↔ Tisch
- Adresse eines Steckplatzes ist überall `(row, slot)` = (Ebene, Platz von links); `combo_parts[row]` ist ein Array der Länge `ComboRows.slots_of(row)`. Jeder Platz gehört genau einer Kombination: `ComboRows.home_of(key) -> Vector2i`, `key_at(row, slot)`.
- PLATTEN-INDEX 0..11 = `ComboRows.ORDER` (Fallfolge, oben zuerst); `ComboRows.home_at(index)`.
- `ComboRows.lit_from(key) -> Array[String]` (Fallfolge), `ComboRows.falls_from(key) -> Array` (je Tiefe ein Array[String], 0 = Quelle; eine doppelt erreichte zählt bei ihrer TIEFSTEN Ankunft, damit Licht nie zurückfällt).
- `ComboPartEffects.lit_sockets(combo_parts, start) -> Array`: 12 Einträge nach Platten-Index, unbeleuchtet = null.
- `DiceScoring.CTX_LIGHT` = Schlüssel der liegenden besten Kombination; `DiceScoring.light_start(ctx, key)`; `DiceScoring.best_key(dice, charm_ids, ctx)`. Beide Kontext-Bauer (`RoundEngine.score_ctx_for`, `scene_root._score_ctx_for_slots`) setzen ihn aus ALLEN liegenden Würfeln.
- `ScoreBreakdown.build`: `"light"` = Quelle; `"combo_falls"` = je Tiefe `{keys, base_add, mult_add, base_after, mult_after}`; `"combo"` bleibt die Summe aller Tiefen. `part_steps`/`part_crit_steps` tragen echte `row`/`slot`; `part_slots` einer Zündung sind Platten-Indizes.
- `CountPlan.steps_of`: je Tiefe ein Schritt `COMBO` mit `src.keys`.
- `GameRun.book_combo_scored(light)`, `book_part_energy(light)`, `scoring_chip(light)` bekommen die QUELLE (`breakdown["light"]`).
- `ComboPartEffects.display_score(parts, key)` = eigener Wert EINER Platte; `light_score(parts, start, growth) -> PackedFloat64Array` = Summe alles Getroffenen (Vorschau vor dem NEHMEN).
- `ComboPartEffects` im Einzelnen: `lit` = Ergebnis von `lit_sockets(parts, start, paths = {})`; es schreibt `part.tier` (Ebene des Platzes), darum fragt danach niemand mehr eine Ebene ab. `weight(lit, index)`, `merged_chip(lit, energy)` (Wirk-Liste) mit `merged_slots(lit)` (Platten-Index je Eintrag), `combo_steps(lit, erste_Hand, Würfel)` und `crit_steps(lit)` mit `row`/`slot`, `growth_of(part)`, `scoring_money(chip)`, `scoring_energy(chip)`, `part_at(parts, key)`, `firing_share([part], true)` für ein einzelnes Modul. Tot: `chip`, `row_sockets`, `display_values`, `with_guests`, `guest_homes`, `GameRun.socket_home`.
- `GameRun.lit_parts(light)` = die getroffenen Steckplätze dieses Laufs.
- `RoundLog`-Schritte: `part_slots` sind überall Platten-Indizes, `part_row` ist tot; der Schritt der Kombination steht je Tiefe (`keys`).

## Körper
Je Kombination eine Platte mit Name, Würfelbild, „+4“ cyan und „+2“ gold, daran ihr Steckplatz; zwischen den Platten die Lichtfälle als Bänder. Getroffenes leuchtet gold, Ebene für Ebene von oben; beim Zählen läuft das Licht im Takt der COMBO-Schritte. Ruhe: dunkle Bänder, lesbare Namen. Zeiger auf einer Platte zeigt, was ihr Licht träfe.

### Wie der Tisch gebaut ist (2027-01-02)
- Der Vertrag gilt unverändert; der Tisch weicht nirgends ab.
- **Die Gruben-Station rahmt die Pyramide mit** (`_setup_camera_targets`): vorher war sie links abgeschnitten, der Fall beim Zählen unsichtbar. Die Grube erscheint dadurch um ein Viertel kleiner; der kleinste Name mißt dort 10,9 px, an der Station 13,7 px (bei 1280 × 720).
- Die Platten sind 1,15 hoch statt 0,55 wie im Entwurf: flacher verdeckten die Module schräg gesehen Name und Mult.
- Auf den Platten stehen drei kurze Namen (Vierer + Paar, 2 × Dreier, Drei Paare), die Auskunft nennt den vollen.
- Ein Licht je Tiefe fliegt zu den Zählern, aus der mittleren ihrer Platten.
- Die Reihenklemme hat fünf Lampen, mehr getroffene Module zeigt sie nicht an (ihr Wert zählt sie).
