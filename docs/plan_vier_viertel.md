# Plan: Vier Viertel, ein Laufziel, ein Ende

Stand 2026-12-31, gebaut, Zahlen ungespielt. Ersetzt aus `plan_ziele_angebote_prestige.md` die Ziele 10 / 20 / 30 ohne Ende (1.1) und den Preis der Angebote (1.2).
Setzt voraus, daß das Prestige aus ist (`plan_charm_ausbau_laden.md`, Schritt 1). Balken, Blöcke, Beute, Fumble, Laden und Werkstatt bleiben.

**[E]** vom Spieler entschieden · **[V]** Vorschlag, offen für Einspruch · **[U]** geschätzte Zahl, ungemessen. Die Rechnungen stammen aus einem groben
Python-Modell (`Anhang A`); der Balance-Simulator lief nicht, gespielt ist nichts.

**Der Kern in einem Satz:** Zehn Level je Viertel sind Pflicht, fünfzig im ganzen Lauf auch, und WANN du die übrigen holst, ist deine Entscheidung: früh sind
sie billig, machen aber jedes spätere Viertel teurer; spät kosten sie dich nur einmal, dafür ein Vielfaches.

## 1. Regeln

### 1.1 Viertel
- **[E]** Ein Lauf hat vier VIERTEL zu drei Etappen, also zwölf Etappen. Die dritte jedes Viertels ist wie heute die Ziel-Etappe.
- **[E]** Jedes Viertel verlangt 10 Level der Mitte. Wer sie mit der letzten Hand der Ziel-Etappe nicht hat, dessen Lauf ist zu Ende.
- **[E]** Danach beginnt der Zähler wieder bei 0. Was das Viertel brachte, bleibt als Zahl stehen: „+14“.
- **[E]** Der Preis des nächsten Levels läuft weiter, er fällt nie zurück.
- **[E]** Jedes Viertel hat seinen eigenen FAKTOR: um so viel wird der Preis mit jedem Level teurer. Innerhalb des Viertels ist er fest (heute wächst er mit jedem Level).
- **[V]** Nur Zähler und Faktor wechseln. Der angefangene Balken behält Punkte, volle Abschnitte und die Rohlinge darunter. Die Seitenbalken merken nichts vom Viertel.

### 1.2 Das Laufziel
- **[E]** Zusätzlich verlangt der ganze Lauf eine Summe über alle Viertel: 50 Level.
- **[V]** Geprüft wird sie nur einmal, am Ende von Viertel 4. Früher zu prüfen nähme dir die Wahl.
- Viertel 4 verlangt darum das GRÖSSERE von zwei Zahlen: 10, oder was zu den 50 noch fehlt. Wer mit 36 hineingeht, braucht dort 14; wer mit 45 kommt, trotzdem 10.
- Der Lauf endet nie vorzeitig, weil die 50 außer Reichweite sind.

### 1.3 Die Entscheidung ab Level 10
Hast du die 10, kann dieses Viertel nicht mehr verloren gehen. Jede übrige Hand hat dann drei Wege, und alle drei gibt es schon:

| Weg | bringt | kostet |
|---|---|---|
| weiter in die Mitte | Level für die 50 zum Preis DIESES Viertels, dazu Beute | alle späteren Viertel beginnen teurer |
| in Menge oder Seltenheit | mehr und bessere Beute für den Rest des Laufs | die Level fehlen später |
| BEENDEN | 1 ⚡ je ungespielter Hand | die Level fehlen später |

Eine einzelne sehr starke Hand kann weit über die 10 hinausschießen. Das ist keine Falle: der Balken wird nach der Zählung gewählt, und die Vorschau zeigt vorher
Level und neuen Preis. Wer nicht will, gibt sie an die Seite.

### 1.4 Das Ende
- **[E]** Mit Viertel 4 ist der Lauf GEWONNEN und zu Ende, mit der letzten Hand oder mit BEENDEN. Weiterspielen ohne Ende gibt es in dieser Fassung nicht.
- **[V]** Die Wertung ist die Summe der Level. In der letzten Ziel-Etappe kostet Weiterspielen nichts mehr, jedes Level zählt nur noch für sie.
- **[V]** Bestwert je Stufe der Startkosten: ein gewonnener Lauf steht vor jedem verlorenen, danach zählen die Level.
- **[V]** Die nächste Stufe der Startkosten schaltet der erste SIEG auf der jetzigen frei, nicht mehr das erste Ziel. Schon freigeschaltete bleiben offen.
- **[V]** Nach dem Sieg gibt es weder Beute noch Angebot noch Laden, sie hätten keinen Nutzen mehr.

### 1.5 Angebote
Wann eines kommt, bleibt gleich. Der Preis muß neu, denn „alle späteren Ziele steigen“ paßt nicht mehr:

| Lage | wann | was sich ändert |
|---|---|---|
| VORSPRUNG | nach Viertel 1 bis 3 mit mindestens 15 Leveln | das LAUFZIEL steigt um den halben Vorsprung (18 Level: 50 → 54), dafür legendäre Essenz oder Projektor |
| IM PLAN | nach Viertel 1 bis 3 mit weniger | nur Tausch, wie heute |
| RÜCKSTAND | eine Etappe vor dem Ziel, wenn mehr als ein Drittel fehlt | dieses VIERTELZIEL sinkt um 3. Das Laufziel bleibt: die drei Level holst du später nach |
| RÜCKSTAND in Viertel 4 | ebenso | Viertelziel und Laufziel sinken beide um 3, sonst wäre das Angebot leer |

Der Vorsprung ist damit ein sauberer Handel: du gibst die Hälfte deiner zusätzlichen Level zurück. Im Modell kosten +4 beim Laufziel 5 bis 8 Prozentpunkte der Läufe **[U]**.

### 1.6 Was am Level hängt
Das Level im Viertel fällt zurück, also braucht jede Wirkung eine Antwort, welches sie meint:

| Was | zählt |
|---|---|
| Viertelziel, Titel des mittleren Balkens, VORSPRUNG und RÜCKSTAND | Level im VIERTEL |
| Laufziel, Wertung, Bestwert | Level im LAUF |
| **[V]** Abschnitte der Mitte (2 bis 5), damit die Beute je Level | Level im LAUF: ab Level 9 immer fünf, ein neues Viertel ist kein Rückschritt |
| **[V]** Höhenmesser (+1 Mult je Level), Freigetränk (+25 je Level) | Level im LAUF, der Text heißt dann „je Level des Laufs“ |
| Aufstieg (rechts), Menge (links), Chancentafel, Überflieger | unverändert |

## 2. Zahlen

### 2.1 Vorschlag [U]

| | Viertel 1 | Viertel 2 | Viertel 3 | Viertel 4 |
|---|---|---|---|---|
| Pflicht | 10 | 10 | 10 | 10, oder was zu 50 fehlt |
| Faktor je Level | ×1,15 | ×1,2 | ×1,3 | ×1,4 |
| zehn Level machen den Preis | ×4 | ×6 | ×14 | ×29 |

Der erste Balken kostet wie heute 500.

**Warum nicht 1,5 / 2 / 2,5 / 3 aus dem Beispiel?** Weil der Preis weiterläuft, vervielfachen sich die Viertel miteinander. Schon mit genau 10 Leveln je Viertel bräuchte
jede Hand in Viertel 2 rund 2 Millionen Punkte, in Viertel 3 rund 12,5 Milliarden. Die Form deiner Idee bleibt (jedes Viertel steiler), nur die Schritte sind kleiner.

### 2.2 Was eine Hand bringen muß
Durchschnitt je Hand, wenn 15 der 18 Hände eines Viertels in die Mitte gehen:

| Verteilung der Level | Viertel 1 | Viertel 2 | Viertel 3 | Viertel 4 |
|---|---|---|---|---|
| zuletzt: 10 / 10 / 10 / 20 | 680 | 3.500 | 36.000 | 24 Mio |
| gleichmäßig: 13 / 13 / 12 / 12 | 1.100 | 9.900 | 163.000 | 7,1 Mio |
| zuerst: 20 / 10 / 10 / 10 | 3.400 | 14.200 | 144.000 | 3,3 Mio |
| *heute: Ziele 10 / 20 / 30 / 40* | *610* | *3.900* | *57.000* | *1,8 Mio* |

Genau dein Gedanke in Zahlen: wer früh sammelt, hat Viertel 2 und 3 rund viermal so teuer, dafür das letzte siebenmal so billig.

### 2.3 Lohnt sich das Überlegen?
Anteil der Läufe, die im Modell gewinnen, und wie viele Level die Gewinner haben:

| Spielweise | ordentlicher Spieler | guter Spieler |
|---|---|---|
| immer nur die 10, den Rest am Ende | 19 % · 58 Level | 53 % · 63 Level |
| gleichmäßig, 12 bis 13 je Viertel | **27 %** · 60 Level | **64 %** · 67 Level |
| mutig, bis zu 16 je Viertel | 25 % · 66 Level | 60 % · 76 Level |
| alles sofort in die Mitte | 21 % · 73 Level | 51 % · 91 Level |
| *heute bis Level 40* | *29 %* | *65 %* |

- Beide Extreme verlieren gegen die Mitte. Die Entscheidung ist also echt.
- Wer mehr wagt, gewinnt seltener, aber mit mehr Leveln. Sieg und Bestwert ziehen in verschiedene Richtungen, das gibt einem sicheren Lauf noch etwas zu tun.
- Für einen sehr starken Lauf ist „alles sofort“ kein kleiner Nachteil mehr: mit sechzehnfacher Stärke 39 % gegen 78 %. Beim Spielen beobachten.
- Insgesamt etwa so schwer wie heute bis Level 40, eher einen Hauch schwerer.

### 2.4 Woran man dreht, wenn es nicht stimmt

| Schraube | Wirkung im Modell (gleichmäßig, ordentlich / gut) |
|---|---|
| Laufziel 45 statt 50 | 31 % / 67 % |
| Laufziel 55 statt 50 | 20 % / 53 % |
| Viertel 4 mit ×1,35 statt ×1,4 | 29 % / 66 %, und das Abwarten schadet weniger |

Das Laufziel ist die erste Schraube, denn es ändert die Schwere, ohne die Viertel umzubauen. Die Faktoren sind die zweite. Endgültig gesetzt wird erst, wenn die Ausbauten im
Laden spielbar sind: sie ändern am stärksten, wie schnell ein Lauf wächst.

## 3. Was du siehst
Bilder und Zahlen, Sätze nur unter dem Zeiger.

- **Hub, das Rad**: vier einzelne Platten um einen runden Schacht, dazwischen ein dunkler Graben; die laufende oben, golden und offen, je Level ein Block auf seinem Platz, darüber „7/10“; geschaffte sind grün, kommende graublau, beide nur mit ihrer Zahl. In der Mitte, allein in Cyan, der Schacht mit den Leveln der geschafften Viertel und groß der Lauf, „18/50“. Ein Klick öffnet das Rad zur Krone mit den Etappen, ein Zug rollt andere Viertel herauf
  (`QuarterWheelView`, beschrieben in `scripts/ui/CLAUDE.md`).
- **Unter dem Zeiger**: „Viertel 2: Level 10 bis Etappe 6, sonst endet der Lauf.“ und „Im Lauf fehlen noch 32 Level, das sind 11 je Viertel.“
- **Mittlerer Balken**: Titel „LEVEL 4 / 10“, jetzt in jeder Etappe, nicht nur in der Ziel-Etappe. Daneben wie heute „Kosten ×1,2“.
- **Wahl des Balkens**: über der Mitte „Level 10 → 13“ und neu der Preis danach, „Preis 2.020 → 3.080“. Das ist die Zahl, an der die Entscheidung hängt.
- **BEENDEN**, die Rückfrage: „4 Hände bleiben: +4 Energie“, darunter „Lauf 14/50“.
- **Level 10 erreicht**: das Wort über dem Balken heißt VIERTEL GESCHAFFT statt ZIEL ERREICHT.
- **Wechsel des Viertels**, im Hub nach dem Kassieren: die Blöcke rutschen aus dem Wagen und laufen um den Schacht auf ihre Plätze (je 50 ein Stockwerk, ein volles sinkt), der Wagen schließt sich, wird grün und sinkt, alle rollen um 90° gegen den Uhrzeigersinn, der nächste steigt hoch und steht auf 0, am Balken springt „×1,15“ auf „×1,2“.
  Der Preis daneben bewegt sich sichtbar NICHT. Etwa sechs Sekunden, ein Klick springt ans Ende.
- **Theke**: „Viertel 2: Level 10 bis Etappe 6 · Lauf 14/50“. Der Tresor öffnet NACH DEM 1. VIERTEL.
- **Karte am Ende**: LAUF GESCHAFFT oder VIERTEL 2 VERFEHLT. Groß die Summe, darunter die vier Viertel „14 · 12 · 13 · 11“, beste Hand, Bestwert. Fehlte nur das Laufziel, sagt sie es:
  „Dem Lauf fehlen 3 Level: 47 von 50.“
- Sichtprüfung 1280 × 720 am Hub und aus der Übersicht; vier Tafeln brauchen mehr Breite als drei Punkte, die Zahl im Sechseck bleibt über 10 Bildschirm-px.

**Wörter**: VIERTEL, VIERTELZIEL, LAUFZIEL, „Level“ allein meint immer das im Viertel, sonst „Level des Laufs“. FAKTOR nur unter dem Zeiger, sonst „Kosten ×1,2“.
Im Code: `quarter`, `quarter_levels`, `run_level()`, `run_goal()`.

## 4. Bauvertrag
Tragende Idee: **der Balken weiß nichts vom Viertel.** `bars[CENTER]["runs"]` zählt weiter die Level des LAUFS und fällt nie. Das Level im Viertel ist eine Rechnung:
`runs` minus die Summe der abgeschlossenen Viertel. So bleiben Beute, Belege, Rohlinge und Körper-Schlüssel, wie sie sind, und „der angefangene Balken bleibt“ gilt von selbst.

| Datei | Änderung |
|---|---|
| `scripts/core/stage.gd` | `QUARTERS := 4`, `QUARTER_FACTOR: Array[float]`, `RUN_GOAL := 50`, `LAST_STAGE`. Neue Felder `quarter` und `base` (Level des Laufs beim Beginn des Viertels), in `_init` und `copy()`. `run_level()` = `runs`, `level()` = `run_level() − base`. Die Mitte trägt ihren ungerundeten Preis selbst (`cost`), `_restart` rechnet ihn mal Faktor: aus der Zahl der Level allein folgt er nicht mehr. `growth_of` bekommt das Viertel; `points_to` rechnet vom Preis des Balkens aus. Der Beleg nennt `target` in Leveln des Laufs. |
| `scripts/core/game_run.gd` | `quarter_levels: Array[int]`, gebucht in `_win_stage` der Ziel-Etappe; `run_goal_shift` statt `goal_shift`; `last_goal` fällt weg. `_goal_at` gibt das Viertelziel, in Viertel 4 das größere (1.2). `run_goal()`, `run_level()`, `run_won()`. `begin_stage` verweigert nach dem Sieg. `_goal_view` liefert zusätzlich `quarter`, `factor`, `quarters` (je Tafel `{state, levels, factor}`) und `run` (`{level, goal, left}`). `CTX_LEVEL` nimmt `run_level()`. Debug-Tasten: Etappe und Level buchen Viertel mit, nach Etappe 12 schweigen sie. |
| `scripts/core/run_offer.gd` | `situation_of` nach 1.5: Vorsprung aus dem eben gebuchten Viertel, nichts nach Etappe 12; `shift` trifft beim Vorsprung das Laufziel, beim Rückstand das Viertelziel. Texte „Laufziel 50 → 54“. |
| `scripts/core/prestige.gd` | `level_of_run` nimmt `run_level()`; neues Feld `wins` (Stufe → höchstes Level eines gewonnenen Laufs); `cleared` erst beim Sieg. Alte Dateien lesen sich ohne das Feld, ihre freien Stufen bleiben. |
| `scripts/core/round_engine.gd` | meldet `run_won`; die Reihenfolge am Etappenende bleibt. |
| `scripts/scene_root.gd` | `_on_stage_won`: ist der Lauf gewonnen, dann sofort `_book_run_end`, feiern, `_finish_run`; Beute, Kassieren, Angebot und Laden entfallen. Der Höhenmesser am Front-Display nimmt `run_level()`. Der Wechsel des Viertels als eigener Halt nach `_cash_out`, vor `_offer_hold`. |
| `scripts/table/assign_timeline.gd` | GOAL vergleicht mit dem `target` des Belegs, beides in Leveln des Laufs. |
| `scripts/ui/stage_text.gd` | `level_of` liest `state["level"]`, nicht mehr `runs`; `path` wird zu `quarters`; `goal_card`, `peek_goal`, `lost_text`, `win_text`, `finish_card`, `level_text`, `growth_text`, die Zeile „Level a → b“. |
| `scripts/ui/stage_home_view.gd`, `stage_bars_view.gd` | die vier Tafeln und der Lauf-Balken; Titel und Preis danach. |
| `scripts/ui/title_view.gd`, `offer_view.gd`, `shop_controller.gd`, `secret_shop_view.gd`, `scripts/table/secret_shop_body.gd` | Karte am Ende, „Laufziel“ statt „Nächstes Ziel“, Status-Zeile, Aufschrift des Tresors. |
| `scripts/data/charm.gd`, `charm_way.gd` | Texte von Höhenmesser und Freigetränk: „je Level des Laufs“. |
| `scripts/ui/lexikon.gd` | „Ziel“ wird zu „Viertel“ und „Laufziel“; „Level“, „Abschnitt“, „Angebot“, „Etappe“, „Tresor“, „Startkosten“ nachziehen. |

Fallen:
- `Stage.level()` ändert seine Bedeutung. Jeder Rufer wird einzeln entschieden (Tabelle 1.6), nicht gesucht und ersetzt.
- Nach dem Sieg einer Ziel-Etappe nennt der Stand schon das NÄCHSTE Viertel, der Tisch zeigt aber noch das alte. Bis zum Wechsel im Hub halten Balken und Hub den alten
  Stand fest (`_stage_held` ist das Muster dafür).
- Der erste Preis des neuen Viertels ist noch mit dem alten Faktor entstanden. Der neue gilt ab dem ersten vollen Balken danach. Das ist so gewollt.
- `Stage.goal_index` liefert nach Etappe 12 eine 5. Alles, was damit in eine Liste greift, muß beim vierten enden.
- Gerundet wird nur die Anzeige des Preises. Wer den gerundeten weiterrechnet, liegt nach 50 Leveln daneben.
- Den Preis der Mitte aus `Stage.cost_of(CENTER, n)` abzuleiten ist danach falsch. Tests und Proben tun es an vielen Stellen.

## 5. Bau-Schritte und Tests
Erst beginnen, wenn der Umbau aus `plan_charm_ausbau_laden.md` eingecheckt ist: beide fassen `game_run.gd`, `prestige.gd`, `scene_root.gd`, `title_view.gd` und das Lexikon an.

1. **Die Regel.** `Stage`, `GameRun`, Angebote, Ende; Texte nur so weit, daß nichts Falsches dasteht. Danach ist ein ganzer Lauf spielbar. **Hier einmal spielen, bevor gemalt wird.**
2. **Was man sieht.** Hub-Tafeln, Preis danach, Wechsel des Viertels, Karte am Ende.
3. **Lexikon, Status-Zeilen, `CLAUDE.md`** (Lauf, Angebot, Balken, Wörter) und die der Ordner.

Tests:
- Preis: läuft über den Wechsel weiter, kennt dann den neuen Faktor; dieselben 50 Level in anderer Verteilung geben die Preise aus Tabelle 2.2.
- Wechsel: angefangener Balken, Rohlinge, Bonus der Menge und Abschnitte überstehen ihn.
- Viertel 4: verlangt 14 nach 36, 10 nach 45; verloren mit 13 nach 36; gewonnen mit der letzten Hand, mit BEENDEN, mit einem Fumble nach erreichtem Ziel.
- Verloren wird nie vor dem Ende von Viertel 4 wegen des Laufziels.
- Angebote: jede Zeile aus 1.5, keines nach Etappe 12, `goal_relief` gilt nur für ein Viertel.
- Höhenmesser und Freigetränk fallen beim Wechsel nicht zurück.
- Ende: gewonnen bucht genau einmal, auch wenn das Fenster in der Feier zugeht; Bestwert (Sieg vor Niederlage); alte Datei ohne `wins`.
- Vorschau = Buchung, wenn eine Hand über die 10 und über mehrere Level hinausläuft.
- Zum Schluß ein voller Suiten-Pass, ein kopfloser Start, eine Sichtprobe des Hubs.

## 6. Woran wir merken, ob es trägt
- **Hältst du bei Level 10 inne?** Das ist die eine Frage. Nimmst du immer alles oder hörst immer auf, stimmen die Faktoren nicht: im ersten Fall Viertel 2 steiler, im zweiten das
  Laufziel höher.
- Weißt du in Viertel 1 schon, wie teuer Viertel 2 wird? Wenn nicht, reicht „Preis danach“ nicht.
- Fühlt sich der Sprung auf 0 wie ein neuer Abschnitt an oder wie ein Verlust?
- Stirbt man in Viertel 2 an Viertel 1, ohne es zu merken? Dann braucht die Karte am Ende den Hinweis, welches Viertel den Preis so hoch getrieben hat.
- Wie lange dauert ein ganzer Lauf? Bei deutlich über einer Stunde zwei Etappen je Viertel, dann mit weniger Leveln.

## 7. Nicht in dieser Fassung
- Ein eigener Charakter je Viertel (andere Mischung der Beute, eigene Ware, Licht, Musik). Erst, wenn die Regel allein trägt; der Faktor kündigt ihn auf der Tafel schon an.
- Weiterspielen ohne Ende nach dem Sieg.
- Verschiedene Pflichten je Viertel (8 / 10 / 12 / 14). Die gleiche Zahl ist leichter zu merken.
- Ein Laufziel, das mit den Startkosten steigt.

## 8. Offen für dein Wort
1. **Die Faktoren** 1,15 / 1,2 / 1,3 / 1,4 statt deines Beispiels 1,5 / 2 / 2,5 / 3.
2. **Beute je Level** nach dem Level des LAUFS. Zählte sie nach dem Viertel, wären es bei 50 Leveln 228 statt 282 Stücke, und jedes Viertel begönne mager.
3. Die nächste Stufe der Startkosten erst nach einem Sieg.

## Anhang A: das Modell
8.000 Läufe je Zeile, sechs Hände je Etappe, eine davon immer in die Seltenheit. Die Stärke wächst je Etappe um einen zufälligen Faktor, im Mittel ×2 (ordentlich) oder ×2,5 (gut), ein Teil
davon durch die Beute selbst; acht von hundert Läufen beginnen doppelt so stark wie der mittlere oder stärker, eine von acht Händen geht verloren. Es kennt keine Angebote, keine Energie, keine Ausbauten und keinen
Spieler, der auf seine Lage reagiert. Vergleiche zwischen den Zeilen sagen etwas, die Prozente selbst wenig.
