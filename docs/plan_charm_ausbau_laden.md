# Plan: Ausbau im Laden, die ersten zwölf Charms; Prestige aus

Stand 2026-12-31, GEBAUT, ungespielt (Abweichungen: Abschnitt 10). Löst für Charms `plan_ausbau_wege_welle1.md` und `plan_aufwertungskarten_prestige.md` ab: stärker wird man nicht mehr
zwischen den Läufen, sondern im Lauf, am Regal der Theke. Ziele, Balken, Beute, Fumble und Startkosten bleiben.

**[E]** vom Spieler entschieden · **[V]** Vorschlag, offen für Einspruch · **[U]** geschätzte Zahl, ungemessen. Alle Rechnungen stammen aus einem kleinen
Python-Modell einer einzelnen Hand (`Anhang A`); der Balance-Simulator lief nicht, gespielt ist nichts.

## 1. Regeln

### 1.1 Was ein Ausbau ist
- **[E]** Jeder Charm bekommt mindestens einen AUSBAU, der ihn deutlich stärker macht oder seine Wirkung ändert. Hat er zwei RICHTUNGEN, schließen sie sich aus.
- **[E]** Beispiel Hausjoker: aus +4 Mult werden +20 Mult, oder aus +4 Mult wird Krit ×2.
- **[E]** Jede Richtung hat ihre eigene Seltenheit.
- Eine Diskette nimmt genau EINEN Ausbau und behält ihn, bis sie verkauft ist. Eine zweite Stufe gibt es nicht.
- **[V]** Das Wort im Spiel ist AUSBAU, die beiden Seiten heißen RICHTUNGEN. Beides steht heute schon auf Disketten und im Lexikon, mit dem Prestige wird es frei.

### 1.2 Wann einer im Regal liegt
- **[E]** Er liegt auf einem der vier Charm-Plätze des Regals und sieht aus wie ein Charm. Er kommt nur, wenn der Charm schon im Dock steckt.
- **[E]** Wie oft, bestimmen seine Seltenheit und die Chancentafel des Spielers.
- Ablauf je Platz: erst würfelt der Platz wie heute seine SELTENHEIT. Hat ein eigener Charm ohne Ausbau eine Richtung genau dieser Seltenheit, liegt dort mit
  20 % **[E]** (seit 2026-12-31, vorher 50 %) diese Richtung, sonst ein gewöhnlicher Charm. Paßt keine, geschieht nichts Besonderes: die Seltenheit wird nie nachgerückt.
- Höchstens EIN Ausbau je Regal, ein gesperrter zählt mit. Passen mehrere, entscheidet das Los.
- Was in einem Besuch schon auslag und nicht gesperrt wurde, kommt in diesem Besuch nicht wieder, auch nicht durch NACHSCHUB.
- Der Zufall wird nur befragt, wenn eine Richtung paßt. Ein Lauf ohne ausbaubaren Charm behält bei gleichem Seed sein Regal.
- **[V]** NUR FÜR DEN VERSUCH: solange erst zwölf Charms einen Ausbau haben, liegen diese zwölf im Lostopf ihrer Seltenheit DREIMAL (`CardPack.PULL` gibt es dafür schon).
  Ohne das sähe man den Ausbau zu selten, um ihn zu beurteilen. Die Regel fällt weg, sobald alle Charms einen haben.

- **[E]** Kein garantierter Ausbau: er kommt nur durch Zufall.
- **[E]** IGNORIEREN: der Spieler schließt einen Charm oder eine Richtung für den ganzen Lauf aus, auch aus dem Schwarzmarkt. **[V]** Mittelklick, kostenlos,
  der Platz bleibt bis zum Nachschub leer, und bis dahin nimmt ein zweiter Mittelklick es zurück. Wer eine Richtung ignoriert, behält die andere.

Die Tabelle rechnet noch mit 50 %:

| | ohne Regel | mit Regel ×3 |
|---|---|---|
| Läufe, die bis Etappe 6 keinen einzigen Ausbau zeigen | 27 % | 6 % |
| gesehene Ausbauten bis Etappe 6 / 9 / 15 | 1,3 / 1,8 / 2,2 | 2,2 / 3,3 / 4,1 |
| davon gekauft, wenn man jeden zweiten nimmt, bis Etappe 9 / 15 | 1,2 / 1,6 | 2,2 / 3,0 |

(Annahme: drei Regale je Besuch, 5 bis 6 Charms im Dock ab Etappe 7. Hätten alle Charms zwei Richtungen, wären es ohne die Regel rund 4 / 6 / 8.)

### 1.3 Preis und Kauf
- Preis wie ein Charm der Seltenheit der RICHTUNG: $18 / $40 / $80 / $150, ±20 %. Rabattmarke und Schwarze Katze wirken darauf.
- Er braucht KEINEN freien Projektor. Auch am vollen Dock kauft ein Klick, ohne Frage, welcher Charm weicht.
- Gebucht wird zuerst: der eigene Charm wird am selben Platz des Docks durch die ausgebaute Diskette ersetzt. Zähler des Laufs (Mult des Pendels, Fumbles) bleiben.
- Keine Rückfrage. Der Text nennt vorher, was die Wahl ausschließt.

### 1.4 Wissen, was man wählt
- Jede Auskunft über einen ausbaubaren Charm nennt BEIDE Richtungen samt Seltenheit: unter dem Zeiger am Projektor, an der Theke schon beim Grundcharm, im Lexikon.
  So kann der Spieler die eine liegen lassen und auf die andere warten.
- Marken: ◇◇ offen, ◆◇ oder ◇◆ gewählt. Sie stehen auf der Diskette hinter dem Text. Ein Charm ohne Marken hat (noch) keinen Ausbau.

### 1.5 Verkaufen, tauschen, sperren
- Der Ausbau steckt in der Diskette. Verkauft oder getauscht ist er weg; ein später neu gekaufter Charm ist leer, beide Richtungen sind wieder offen.
- Verkaufswert: die Hälfte von Charm und Ausbau zusammen. Der TAUSCH am vollen Dock rechnet damit.
- Einen Ausbau kann man SPERREN wie jede Ware; er belegt den Platz, bis er gekauft ist.
- Geht sein Charm oder bekommt er die andere Richtung, sinkt das Angebot unter die Theke. Der Platz bleibt bis zum nächsten NACHSCHUB leer.

### 1.6 Totems
- Papagei und Echo kopieren den Nachbarn SAMT Ausbau. In dieser Fassung haben sie selbst keinen.
- Ein Totem macht aus Krit ×2 also zweimal Krit ×2. Das ist gewollt und wird beim Spielen beobachtet.

### 1.7 Regeln für jede neue Richtung
1. Ein Krit aus einem Ausbau schlägt je Hand und Diskette höchstens EINMAL, nie je Auslösung.
2. Nichts verdoppelt sich je Ereignis. Wachstum ohne Grenze darf es geben, aber nur gleichmäßig.
3. Keine Richtung ist schwächer als der Charm ohne Ausbau. Einzige Ausnahme ist der Tausch von Mult gegen Krit (Hausjoker, Hochstapler): in einer Hand fast ohne
   eigenen Mult liegt er knapp darunter, beim Hausjoker unter 4 Mult vor ihm.
4. Seltener heißt „braucht das passende Deck“, nicht bloß „mehr“.
5. Zu jedem Paar gehört ein Satz, wann die andere Richtung besser ist. Läßt er sich nicht schreiben, ist es kein Paar.
6. Zielstärke im mittleren Lauf **[U]**: ungewöhnlich ×1,3 bis ×1,5, selten ×2, episch ×3 im passenden Deck, legendär ×4 bis ×5.

## 2. Die zwölf Charms

Ausgewählt nach vier Gründen: man besitzt sie früh (6 gewöhnlich, 4 ungewöhnlich, 2 selten), jeder prüft eine ANDERE Entscheidung, bei jedem Paar kippt es irgendwo,
und eine Seite ist nach Möglichkeit dein eigenes Wort von der Obsidian-Seite 51. Dabei sind es 3 ungewöhnliche, 11 seltene und 10 epische Richtungen, keine legendäre.

„Du“ = dein Wort, „≈“ = dein Wort mit einer Änderung (2.2), „neu“ = von mir **[V]**. Alle Zahlen **[U]**.

| Charm | heute | Richtung 1 | Richtung 2 |
|---|---|---|---|
| **Hausjoker** gewöhnlich | +4 Mult. | **selten**, Du: +20 Mult. | **episch**, Du: Krit ×2. |
| **Freigetränk** gewöhnlich | +30 Basispunkte. | **selten**, neu: +200 Basispunkte. | **episch**, Du: +30 Basispunkte, dazu +25 je Level der Mitte. |
| **Mehrfachstecker** gewöhnlich | +5 Basispunkte je Würfel der Kombination. | **selten**, neu: +25 Basispunkte je Würfel der Kombination. | **episch**, neu: +5 Basispunkte und +4 Mult je Würfel der Kombination. |
| **Regenbogenforelle** gewöhnlich | Straße: +8 Mult. | **ungewöhnlich**, neu: Straße: +30 Mult. | **selten**, neu: Straße: +8 Mult, jeder ihrer Würfel +1 Auslösung. |
| **Hasenpfote** gewöhnlich | Jede Endziffer 6: +1 Auslösung. | **selten**, neu: Jede Endziffer 6: +2 Auslösungen. | **episch**, neu: Jede Endziffer 6: +1 Auslösung, dazu +1 je 6 vor ihr in der Zählreihe. |
| **Galgenhumor** gewöhnlich | Erste Hand nach einem Fumble: Krit ×4. | **ungewöhnlich**, Du: Erste Hand nach einem Fumble: Krit ×8. | **selten**, ≈: Erste Hand nach einem Fumble: Krit ×(3 + Fumbles dieses Laufs). |
| **Pendel** ungewöhnlich | +2 Mult je neu geworfenem Würfel (max. 12), −6 je genommener Hand. | **selten**, Du: +5 Mult je neu geworfenem Würfel (max. 30), −6 je genommener Hand. | **episch**, Du: +2 Mult je neu geworfenem Würfel, −6 je genommener Hand. Ohne Grenze. |
| **Zwillingsring** ungewöhnlich | Krit ×(1 + Paare im Wurf). | **selten**, neu: Je zwei gleiche Würfel zählen als Paar: Krit ×(1 + Paare im Wurf). | **episch**, ≈: Krit ×(1 + Paare im Wurf)². |
| **Hochstapler** ungewöhnlich | +(niedrigste gewertete Augenzahl) Mult. | **selten**, Du: +(niedrigste gewertete Augenzahl × 5) Mult. | **episch**, ≈: Krit ×(niedrigste gewertete Augenzahl), mindestens ×2. |
| **Blutdiamant** ungewöhnlich | Rubin: zusätzlich +(Augenzahl) Mult (max. 10). | **ungewöhnlich**, ≈: Rubin: zusätzlich +(Augenzahl × 2) Mult. Ohne Grenze. | **episch**, neu: Rubin: zusätzlich +(Augenzahl) Mult (max. 10). Ab 3 gewerteten Rubinen: Krit ×3. |
| **Goldrausch** selten | Etappenende ohne Fumble: Geld +20 % (max. $40). | **selten**, neu: Etappenende: Geld +20 % (max. $40), auch nach einem Fumble. | **episch**, Du: Etappenende ohne Fumble: Geld +20 %. Ohne Grenze. |
| **Standby-Licht** selten | +1 Mult je gelagerter Energie. | **selten**, neu: +4 Mult je gelagerter Energie. | **episch**, ≈: +1 Mult je gelagerter Energie, dazu Krit ×(Energie ÷ 5), mindestens ×1. |

### 2.1 Wann welche Richtung besser ist
- **Hausjoker**: Krit ×2 lohnt, sobald VOR ihm im Dock mehr als 20 Mult stehen. Früh also +20, später der Krit, und seine Position im Dock zählt.
- **Freigetränk**: ab Level 7 bringt Richtung 2 mehr. Die Frage ist der Zeitpunkt: jetzt $40 für einen starken Anfang, oder warten auf den epischen, der mitwächst.
  Das schwächste Paar der zwölf; wird hier fast nur Richtung 2 genommen, steigt Richtung 1 auf +300.
- **Mehrfachstecker**: fehlen dem Deck Basispunkte oder Mult? Richtung 2 gewinnt mit wenig eigenem Mult, Richtung 1 mit Krits und Mult-Modulen.
- **Regenbogenforelle**: +30 hilft jeder Straße gleich. Die Auslösungen gewinnen mit Materialien oder Charms, die je Würfel zahlen.
- **Hasenpfote**: bis drei Sechsen in der Hand Richtung 1 (bei drei gleichauf), ab vier Richtung 2; mit sechs Sechsen 27 statt 18 Auslösungen.
- **Galgenhumor**: gleich stark beim 5. Fumble des Laufs. Wer vorsichtig spielt, nimmt ×8, wer viel wagt, läßt es wachsen.
- **Pendel**: Richtung 1 ist nach sechs neu geworfenen Würfeln voll. Richtung 2 braucht einen langen Lauf und viele Neuwürfe, dafür hört sie nicht auf.
- **Zwillingsring**: Drilling, Vierling, Full House oder Sechsling brauchen Richtung 1 (ein Vierling zählt zwei Paare, ein Sechsling drei), echte Paare Richtung 2 (×4, ×9, ×16).
- **Hochstapler**: sind die niedrigsten Augen klein oder ist wenig eigener Mult da, Richtung 1; ist jeder Würfel hochgestempelt, Richtung 2.
- **Blutdiamant**: EIN hoher Rubin gegen DREI Rubine in einer Hand.
- **Goldrausch**: sicheres Geld auch in einer schlechten Etappe, oder sparen: Richtung 2 zahlt erst mit mehr als $200 besser.
- **Standby-Licht**: Richtung 1 zahlt ab der ersten Energie. Richtung 2 lohnt ab etwa 10 gelagerten und verlangt, im Schwarzmarkt nichts auszugeben.

### 2.2 Wo ich von deinem Wort abweiche
Überall gilt: deine Meisterschritte bauten auf den Schritten davor auf. Im Laden gibt es diese Schritte nicht, der Ausbau setzt auf dem GRUNDCHARM auf. Das Pendel ohne Grenze zählt
also +2 je Würfel (nicht +5), das Freigetränk beginnt bei 30 (nicht 160), der Goldrausch bleibt bei 20 % (nicht 30 %). Darüber hinaus:

| Charm | Seite 51 | hier | warum |
|---|---|---|---|
| Galgenhumor | Krit ×2, je Fumble verdoppelt | ×(3 + Fumbles) | Regel 2: nach zehn Fumbles wäre es ×2048, absichtliches Fumblen die beste Taktik |
| Zwillingsring | Paare², dann Paare³ | (1 + Paare)² | Paare² bringt mit einem Paar nichts; Paare³ springt bei drei Paaren auf ×27, hier ×16 |
| Hochstapler | Augen als Krit | dasselbe, aber einmal je Hand und an Stelle des Mult | Regel 1: je Auslösung war er im Modell der größte Ausreißer aller Charms (über ×480) |
| Blutdiamant | nur „ohne Max“ | dazu doppelte Augen | über 10 Augen hat man erst spät; bis dahin wäre der Ausbau leer |
| Standby-Licht | +2 Mult je Energie und Krit Energie ÷ 5 | +1 Mult und derselbe Krit | mit beidem ×5 bis ×7 bei 20 Energie |

### 2.3 Stärke gegen den Charm ohne Ausbau
Faktor auf die Punkte einer Hand, mittlerer Wert mit je 3 bis 6 zufälligen anderen Charms. Früh = Etappe 2, mittel = Etappe 6 (Level 15), spät = Etappe 11 (Level 32).

| Charm | Richtung 1: früh / mittel / spät | Richtung 2: früh / mittel / spät | Annahme |
|---|---|---|---|
| Hausjoker | 2,5 / 1,4 / 1,3 | 1,3 / 1,8 / 1,9 | steht an der besten Stelle im Dock |
| Freigetränk | 2,8 / 1,9 / 1,3 | 2,4 / 3,0 / 2,4 | Level 5 / 15 / 32 |
| Mehrfachstecker | 2,2 / 1,9 / 1,5 | 4,1 / 1,7 / 1,6 | Richtung 2 früh sehr stark, aber episch und damit früh selten (0,6 %) |
| Regenbogenforelle | – / 1,5 / – | – / 1,5 bis 1,7 / – | nur Hände mit Straße, ohne Materialien |
| Hasenpfote | 1,2 / 1,7 / 1,8 | 1,2 / 1,6 / 1,4 | Würfel mit bis zu drei Sechsen, nicht auf Sechsen gebaut |
| Galgenhumor | 2,0 / 2,0 / 2,0 | 1,3 / 1,8 / 2,5 | nur die Hand nach einem Fumble; 2 / 4 / 7 Fumbles |
| Pendel | 1,8 / 1,3 / 1,2 | 1,6 / 1,9 / 2,4 | Richtung 2 steht bei 20 / 50 / 110 Mult |
| Zwillingsring | 1,6 / 1,9 / 1,9 | 3,1 / 2,0 / 2,0 | |
| Hochstapler | 2,8 / 2,2 / 2,6 | 1,7 / 2,2 / 4,5 | spät stehen die Würfel auf 4 bis 16 |
| Blutdiamant | 1,2 / 1,5 / 2,0 | 3,0 mit drei Rubinen, sonst 1,0 | zwei Rubine II mit 6 / 12 / 20 Augen |
| Standby-Licht | 2,2 / 1,7 / 1,7 | 1,2 / 2,0 / 2,8 | 6 / 10 / 15 Energie; bei 20 Energie fast ×4 |

Goldrausch zahlt keine Punkte: mit $100 bringen beide $20, mit $300 Richtung 1 $40 und Richtung 2 $60, mit $600 $40 gegen $120.

## 3. Prestige aus
- **[E]** Prestige verschwindet ganz aus dem Spiel.
- **[V]** Im ersten Schritt wird es ABGESCHALTET, nicht gelöscht (`Prestige.ENABLED`, wie `SideBet`, `ExpansionRig`, `BarRule`). Gelöscht wird es erst, wenn der Versuch gefällt.
- **[V]** Der gespeicherte Stand bleibt unangetastet in der Datei (Punkte, Aufwertungen, Ausbauten, offene Wahlen). Er wirkt nicht und wird nicht gezeigt.

| Was | mit Prestige aus |
|---|---|
| Punkte, Aufwertungen in drei Reitern, Erstatten | weg |
| Wahlen nach dem Lauf, Lampen bei Level 10 / 30 / 60, Zusage, Stammplatz | weg |
| Ausbau-Wege von Charms, Modulen, Essenzen | wirken nicht, jedes Ding steht auf seinem Grundwert |
| Freiwurf, Versicherung, Zugabe, Zweiter Druck, dritter freier Nachschub, Startprojektor | weg; Kandidaten für Schwarzmarkt und Tresor, nicht in dieser Fassung |
| Startkosten **[V]** | bleiben als reine Schwierigkeit: gleiche Freischaltung, gemerkt wird das beste Level je Stufe, keine Auszahlung |
| Startsätze **[V]** | alle vier frei, sie haben ihre Nachteile schon |
| Angebot VORSPRUNG, Karte „Prestige ×1,5“ | liegt nicht mehr aus; es bleiben Essenz und Projektor |
| Karte vor dem Lauf | heißt NEUER LAUF: Startkosten, Bestwert, Startsatz, STARTEN |
| Karte am Ende | Level, Ziele, beste Hand, Bestwert der Stufe; dazu die Ausbauten des Laufs **[V]** |

Folge für die Schwierigkeit, gerechnet und ungespielt: Ziel 10 und 20 gehen ohne Ausbau, Ziel 30 braucht etwa 2 bis 4 Ausbauten, Ziel 40 etwa 4 bis 6. Mit nur zwölf
ausbaubaren Charms kommt man im Versuch auf 2 bis 3. Ziel 30 kann also hart werden, ohne daß die Regel falsch ist.

## 4. Aussehen
- Eine gewöhnliche Diskette in ihrer einen Größe, im gewöhnlichen Projektor der Wanne, mit der Figur DEINES Charms.
- **Auf der Diskette**: der Rahmen in der Seltenheit des Charms, darin ein zweiter dünner Rahmen in der Seltenheit der Richtung. Der Text ist der neue Satz, darüber klein AUSBAU.
- **Auf der Plakette**: das Wort AUSBAU statt der Seltenheit, der Stein in der Seltenheit der Richtung, daneben der Preis.
- **Auf dem INFO-DISPLAY**: „Hausjoker · AUSBAU · EPISCH“, darunter „Krit ×2 statt +4 Mult. Danach nicht mehr: +20 Mult (selten).“
- **Unter dem Zeiger** leuchtet der Projektor des Charms, der gemeint ist, und sein Front-Display sagt AUSBAU.
- **Der Kauf**: gebucht, dann fliegt die Diskette im Trage-Bogen an den Projektor und gleitet in den Schlitz. Die alte bleibt stecken, bis die neue da ist. Das Hologramm
  blitzt einmal. Ein Klick springt ans Ende. (Der Spieler bewegt sie, also ist es kein Fall für das Licht und keine Ausnahme vom Bewegungs-Gesetz.)
- **Im Dock**: dieselbe Figur, der zweite Rahmen, die Marke ◆◇, der Lichtkegel in der Farbe der Wirkung: Mult gold, Krit pink, Basis cyan, Geld grün, Energie violett.
- **Der Nachbar sieht es**: ein Totem zeigt wie heute, wen es kopiert; mit Ausbau trägt sein Hologramm denselben Kegel.
- Sichtprüfung 1280 × 720 an der Theke und an der Charm-Reihe; der zweite Rahmen muß auch aus der Übersicht zu erkennen sein, sonst wird er breiter.

## 5. Bauvertrag
Tragende Idee: **eine ausgebaute Diskette hat eine eigene WIRKUNGS-ID.** `charm_ids()` liefert für sie nicht `house_joker`, sondern `house_joker+crit`. Was nur
`house_joker` kennt, feuert dann nicht, also gilt „statt“ von selbst; soll der Grundcharm mitwirken, steht die neue id im selben Zweig. Position im Dock, Totems, Vorschau,
Wertung und Anzeige reisen ohne neuen Parameter mit.

| Datei | Änderung |
|---|---|
| `scripts/data/charm_way.gd` (neu) | `CharmWay`: `const CATALOG` mit id → `{charm, rarity, text, short, light}`; `of(charm_id)` (seine Richtungen in fester Folge), `base_of(effect_id)`, `other(way)`, `rarity_of(way)`. Die ids als `const`, wie bei `Charm`. |
| `scripts/data/charm.gd` | Feld `way := ""`, `effect_id()`; `offer(way)` baut das Angebot: derselbe Charm mit gesetztem `way`, Preis nach der Seltenheit der Richtung. `rarity` bleibt die des Charms. |
| `scripts/core/game_run.gd` | `_resolved_charms` und `_neighbor_id` nehmen `effect_id()`; `owned_charm_ids()` bleibt roh. Neu: `way_target(offer)` (Platz im Dock, −1 = gilt nicht mehr), `can_install_way`, `install_way(offer, price)`: zahlt, übernimmt Verkaufswert und Zustand der alten Diskette, ersetzt sie am selben Platz. Alles oder nichts. |
| `scripts/core/charm_effects.gd` | je Richtung ein Zweig am Ort ihres Grundcharms. Neu `pair_count` (je zwei gleiche), Rubine der Hand für den Krit (`charm_crit_at` bekommt `materials`, zwei Rufer), `swing`/`pendulum_mult` nach den ids statt nach `paths`. |
| `scripts/core/dice_scoring.gd`, `material_effects.gd`, `score_breakdown.gd` | die Auslösungen der Regenbogenforelle gehören an die SECHS Stellen, die heute `CharmEffects.grind_retriggers` rufen. Sie werden zu EINER Funktion (`extra_die_triggers`), damit Vorschau, Wertung und Wachstum nie auseinanderlaufen; `apply_take_effects` und `plan_activation_money` brauchen dafür die Kombination. |
| `scripts/core/round_engine.gd`, `scene_root.gd` | die Listen am Etappenende (`Charm.GOLD_RUSH` in beiden) und die Zähler am Front-Display (`Charm.PENDULUM`) fragen `CharmWay.base_of`. |
| `scripts/core/shop_stock.gd` | `pick_charm` teilt sich in Seltenheit und Zug; dazwischen `roll_way(run, tier, spread)`. `Spread.shown_ways` für „nicht zweimal je Besuch“. `held_charms` läßt ein Angebot fallen, dessen Charm weg oder schon ausgebaut ist. Lostopf ×3 (`TRIAL_PULL`, mit dem Ablauf-Hinweis). |
| `scripts/ui/shop_controller.gd` | `buy_charm` verzweigt bei `charm.way != ""` vor der Frage nach dem vollen Dock; `charm_affordable`, `charm_sign`, `charm_info`; verfallene Angebote gelten als verkauft. |
| `scripts/ui/path_text.gd` | Text und Marken einer Diskette nach `way`; die Marken der alten Wege nur mit `Prestige.ENABLED`. Die eine Auskunft für beide Richtungen (`ways_text`) lesen Theke, Dock und Lexikon. |
| `scripts/table/charm_disk_view.gd`, `charm_row_view.gd`, `charm_reader_view.gd` | zweiter Rahmen, AUSBAU-Zeile, Kegelfarbe; `set_charms` hält die alte Diskette bis zur Landung der neuen (`replaced`), `settle_hard` räumt beide Fälle. |
| `scripts/ui/lexikon.gd`, `lexikon_band.gd`, `lexikon_band_view.gd` | Fach eines Charms: zwei Zeilen „◇ Text (Seltenheit)“ statt der Reihe des Wegs; die besessene Richtung grün. Begriffe von Prestige in `parked`. |
| `scripts/core/prestige.gd` | `static var ENABLED := false`. Aus: `book_run` zahlt 0, würfelt keine Wahlen, schreibt Bestwert und Freischaltung; `choices_open()` ist 0, sonst stiegen alte offene Wahlen aus der Datei. |
| `game_run.gd` (`new_run`, `_lay_start_set`), `run_offer.gd`, `usage_meter.gd` | aus: `perks`, `paths`, `promised` leer; Startsatz ohne Aufwertung; keine Prestige-Karte; keine Messung je Hand (spart Zeit beim Nehmen). |
| `prestige_view.gd`, `title_view.gd`, `stage_text.gd`, `stage_home_view.gd`, `pit_rail_body.gd`, `scene_root.gd` | aus: Karte NEUER LAUF ohne Reiter und Punkte, Texte von Menü, Aufgeben, Ende und Löschen, keine Prestige-Zeile und keine Marken im Hub, keine Wahl-Lampen an der Grube. |
| Debug-Menü im Hub | **[V]** eine Taste AUSBAU: legt für den ersten Charm im Dock eine Richtung ins Regal, beim nächsten Druck die andere. Nur im Debug-Build. |

Fallen:
- Alles, was nach `Charm.X` in `charm_ids()` fragt, muß die Richtungen dieses Charms kennen. Ein Test läuft über den ganzen Katalog (6).
- Der Mult des Pendels ist EINE Zahl des Laufs. Es zählt nach der Diskette im Dock; ein Totem liest dieselbe Zahl.
- `sell_value` eines Angebots ist erst nach dem Einbau die Summe; vorher nennt es keiner.
- Preis und Seltenheit des Schilds kommen aus der Richtung, `rarity_color()` der Diskette aus dem Charm. Wer beide mischt, malt den Rahmen falsch.

## 6. Bau-Schritte und Tests
1. **Prestige aus.** Schalter, Karten, Texte, Lexikon. Die vorhandenen Prestige-Tests stellen den Schalter selbst an, wie die der Wetten. Danach ist das Spiel für sich spielbar.
2. **Die zwölf wirken.** `CharmWay`, Wirkungs-ids, Wertung; noch ohne Laden (Debug-Taste und Charm-Bibliothek legen sie ins Dock).
3. **Der Laden.** Würfeln, Schild, Auskunft, Kauf, Sperre, Verfall, Flug.
4. **Dock und Lexikon.** Zweiter Rahmen, Marken, Kegel, beide Richtungen in jeder Auskunft.

Tests:
- `test_charm_way`: jede Richtung gehört zu einem Charm, hat Text, Seltenheit und Licht; keine ist in einer passenden Hand schwächer als ihr Grundcharm (Ausnahme in 1.7, ab 4 Mult geprüft); die Tabelle aus 2.
- Vorschau = Wertung = Schrittliste für jede der 24, allein und mit Totem daneben; ein Krit schlägt auch mit zehn Auslösungen einmal.
- Kauf: volles Dock, zu wenig Geld (nichts gebucht), Platz und Reihenfolge bleiben, Verkaufswert, Neukauf ist leer.
- Regal: höchstens einer, nur zu eigenen, nie zweimal je Besuch, Sperre und Verfall; gleicher Seed ohne ausbaubaren Charm gibt das alte Regal.
- Prestige aus: eine Datei mit Punkten, Ausbauten und offenen Wahlen bleibt nach einem ganzen Lauf bis auf Bestwert, Freischaltung und Zahl der Läufe gleich.
- Zum Schluß ein voller Suiten-Pass und ein kopfloser Start; danach `CLAUDE.md` (Prestige, Wahlen, Theke, Charms) und die der Ordner umschreiben.

## 7. Woran wir merken, ob es trägt
- **Zögerst du am Regal?** Das ist die eine Frage. Greifst du ohne Nachdenken zu, sind die Paare falsch, nicht die Zahlen.
- Wird eine Richtung in mehr als acht von zehn Fällen genommen, wird das Muster geändert, bevor weitere Charms gebaut werden. **[V]** Damit wir nicht schätzen, zählt die
  Datei des Fortschritts je Richtung mit: gesehen, gekauft.
- Sperrst du nur und wartest? Dann ist die seltenere Richtung zu gut oder die häufigere zu schwach.
- Reicht das Geld? Episch kostet rund $80, eine Etappe bringt $10 und was die Beute gibt.
- Wird der Ausbau am vollen Dock zum einzigen Ziel des Geldes? Dann bleiben die übrigen Charms liegen.
- Fehlt etwas zwischen den Läufen, wenn das Prestige weg ist?

## 8. Danach und nicht in dieser Fassung
- **Welle 2 und weiter**, je rund zwölf Charms, erst nach dem Versuch. Dafür ein neues Blatt in Obsidian mit Charm, Text, Richtung 1, Seltenheit, Richtung 2, Seltenheit und
  deinem Kommentar von Seite 51 im Wortlaut; Seite 51 selbst bleibt, wie sie ist.
- **Schon entschieden, aber später: Härteofen.** Stufe III wirkt dreifach (dein Wort, legendär), oder Stufe III doppelt und ausgelöste Seiten der Stufe II steigen auf III
  (episch). Er ist selbst legendär, im Versuch hätte ihn fast niemand.
- **Beim Rechnen gescheitert, brauchen eine andere Idee**: Marienkäfer („Paar: +30 Mult“ bringt ab Etappe 6 nichts mehr, weil niemand mehr ein Paar wertet), Quadratur (Augen³
  gibt spät fast ×10), Silberdollar und die fünf übrigen Verwandler („4 und 5 zählen als 6“ macht die Hand spät schwächer, ×0,6; „dauerhaft“ allein ist keine Wahl).
- Schwarzmarkt gegen Energie, ein Ausbau als Karte im Angebot VORSPRUNG, Ausbauten aus der Beute, für Module und Essenzen, eine zweite Stufe.
- Totems mit eigenem Ausbau (dein Wort: kopiert die nächsten ZWEI). Legendär, erst wenn klar ist, was ein kopierter Ausbau anrichtet.
- Der Umbau des Laufs in Viertel mit einem Ende. Dieser Plan hängt nicht daran; nur die Zahlen der Ziele sollten danach gesetzt werden.

## 9. Offen für dein Wort
1. Das Wort AUSBAU (andere Vorschläge: MEISTERDISK, UMBAU).
2. Die fünf Abweichungen in 2.2, am ehesten Galgenhumor.
3. Freigetränk: ist „jetzt oder warten“ eine gute Wahl, oder soll ein anderer Charm hinein?
4. Startkosten und freie Startsätze behalten, oder beides auch weg?

## 10. Gebaut: was anders wurde oder erst beim Bauen feststand
- **Hochstapler, Krit**: er schlägt mit der ERSTEN Auslösung des niedrigsten Würfels, nicht hinter seiner letzten. So steht er in der Zählung dort, wo der Würfel aufleuchtet.
- **Regenbogenforelle, Auslösung**: sie gilt für die Würfel der Straße; was der Vollzähler nur mitwertet, zählt nicht doppelt.
- **Lostopf ×3** gilt auch für den Charm des Schwarzmarkts (derselbe Zug); ein Ausbau allein öffnet keine Seltenheit.
- **Verfallenes Angebot**: das Schild sagt LEER, der Platz bleibt bis zum Nachschub geschlossen, auch wenn der Charm noch einmal gekauft wird.
- **Info-Display**: wird der Satz zu lang, fällt der Hinweis zum Sperren weg, nie die Schriftgröße (ab 10 Bildschirm-px).
- **Zwischen den Läufen**: die Karte NEUER LAUF ist ein eigenes Fenster (`NewRunView`); im Fuß des Hubs steht das beste Level der Stufe. „Fortschritt löschen“ räumt nur, was zu sehen ist, der
  alte Prestige-Stand bleibt in der Datei. Dort zählt auch `way_stats`: je Richtung die Läufe, in denen sie auslag und in denen sie gekauft wurde (Abschnitt 7).
- **Der Flug in den Projektor** läßt sich wie bei jedem Charm-Kauf nicht überspringen; er dauert unter zwei Sekunden und sperrt nichts. Die alte Diskette zieht der Projektor ein, ehe die neue in den
  Schlitz gleitet.
- **Marken**: `FumbleMarks.ttf` steht auf der Diskette jetzt vorn (ohne eigenes Leerzeichen), sonst war ◆ kleiner als ◇.
- **Debug-Taste** im Hub: „Ausbau ins Regal“, nur bei offenem Laden.

## Anhang A: das Modell
Ein Python-Nachbau der Wertung einer Hand, beste Wahl der Neuwürfe, 3 bis 6 zufällige andere Charms bis Seltenheit „selten“, vier bis sechs Mischungen je Zahl. Es kennt keine
Materialien (Blutdiamant und Regenbogenforelle sind von Hand gerechnet), keine Essenzen und keinen Spieler, der sein Deck auf einen Ausbau hin baut. Die Faktoren sagen, WO ein
Paar kippt; wie stark es sich anfühlt, sagt nur das Spielen.
