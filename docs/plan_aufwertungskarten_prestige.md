# Plan: Aufwertungskarten nach dem Lauf, neues Prestige

Stand 2026-12-30, GEBAUT (alle drei Schritte), ungespielt, alle Zahlen ungemessen. Ersetzt aus `plan_ziele_angebote_prestige.md` die Abschnitte 1.3 bis 1.6 (Auszahlung, Startkosten, die
sechs Aufwertungen, Datei). Ziele, Angebote, Balken, Beute, Fumble-Regel und Laden bleiben.

**[E]** vom Spieler entschieden · **[V]** Vorschlag, offen für Einspruch · **[U]** geschätzte Zahl, ungemessen. Zahlen aus Spielzeugrechnungen, der
Balance-Simulator lief nicht.

Zwei getrennte Wege, stärker zu werden:

| | KARTEN | PRESTIGE |
|---|---|---|
| wofür | Charms, Module, Essenzen | Kombinationen, Stempel, Allgemeines |
| woher | nach jedem Lauf „1 aus 3“, je besser der Lauf, desto öfter | Punkte nach dem erreichten Level |
| wer wählt aus | das Spiel legt drei aus, der Spieler nimmt eine | der Spieler, frei |
| zurückgeben | nein | jederzeit zwischen den Läufen, voller Preis |

## 1. Karten

### 1.1 Rahmen
- **[E]** Am Ende jedes Laufs gibt es eine Anzahl Wahlen „1 aus 3“. Ihre Zahl folgt dem Erfolg des Laufs, sie betreffen nur Charms, Module und Essenzen.
- **[E]** Der Spieler kann nicht ins Lexikon gehen und frei aufwerten. Es gibt keine dritte Währung.
- **[E]** Beispiel Hausjoker: vier Schritte, der letzte ist der Krit. Eine der drei Karten kommt von außerhalb des Laufs.

### 1.2 Wie viele Wahlen
- **[E]** Je eine für die MARKEN Level 10, 30 und 60 (`RunChoices.MARKS`), also höchstens 3. Eine neue Bestmarke bringt keine. Die Zahlen sind **[U]**.

| Lauf | Wahlen |
|---|---|
| Level 7, allererster Lauf | 1 |
| Level 10 bis 29 | 1 |
| Level 30 bis 59 | 2 |
| ab Level 60 | 3 |

- **[E]** Der Spieler sieht, woher sie kommen: der Hub zeigt die drei Marken neben dem Prestige (erreicht leuchtet, an der nächsten schließt sich der
  Ring), nach dem Lauf stehen sie beschriftet als Lampen auf dem Rahmen der Grube.
- **[V]** Der allererste Lauf bringt immer eine, auch unter Level 10.
- Verfehlen lohnt nie: gezählt wird allein das Level. AUFGEBEN vor dem ersten erreichten Ziel gibt keine Wahl, danach dieselben.

### 1.3 Die drei Karten einer Wahl

| Karte | Was darauf liegt |
|---|---|
| TRÄGER | eines der Dinge, die in diesem Lauf am meisten Punkte trugen |
| HELFER | ein zufälliges anderes, das in diesem Lauf wirkte |
| NEULING | etwas, das in diesem Lauf nicht vorkam und noch nie ausgebaut wurde |

- „Wirkte“ heißt: in mindestens 3 gewerteten Händen (`USE_HANDS`) dabei. Ein Charm steckte im Projektor, ein Modul saß in der gewerteten Reihe, der Würfel
  einer Essenz wertete.
- Bei n Wahlen sind die TRÄGER die n stärksten, der stärkste kommt zuletzt. HELFER ziehen aus dem Rest. Fehlt einer, liegt dort ein weiterer NEULING.
- NEULING: Art 50 % Charm, 25 % Modul, 25 % Essenz **[U]**, die Seltenheit nach der Chancentafel am Ende des Laufs. Nie Ware, die nur der Schwarzmarkt hat.
- Über alle Wahlen eines Laufs liegt nichts zweimal aus, ein Ding steigt also je Lauf höchstens durch EINE Karte.
- Nur Dinge mit einem Weg (1.5) liegen aus, fertige nie. Bleiben weniger als drei, zeigt die Wahl weniger; bleibt keines, entfällt sie.
- NEU MISCHEN: einmal je Lauf gratis, tauscht alle drei Karten der offenen Wahl. Überspringen gibt es nicht, zurückgeben auch nicht.
- Alles wird beim Ende des Laufs einmal gewürfelt und gespeichert, bevor die erste Karte steigt; auch NEU MISCHEN folgt einem gespeicherten Seed. Fenster zu
  und wieder auf ändert nichts.

### 1.4 Der erste Ausbau
- **[V]** Er zählt DOPPELT: zwei Zahlenschritte auf einmal, nie bis in den Meisterschritt (außer der Weg hat nur diesen).
- **[V]** ZUSAGE: das Ding liegt im nächsten Eröffnungsladen aus, zum normalen Preis und gesperrt. Eine Verbesserung, die nie auftaucht, ist keine.
  - Charms belegen höchstens zwei der vier Plätze, weitere rücken mit dem nächsten Nachschub nach.
  - Modul und Essenz liegen in einem gesperrten Paket ihrer Bahn und ihrer Seltenheit, das sie sicher enthält; das Paket nennt sie („Sicher: Halogen“). Je
    Art eines, der Rest rückt nach.
  - Eine Zusage gilt einmal: mit BEGINNEN der ersten Etappe ist sie eingelöst, die Ware bleibt wie jede gesperrte liegen.
- **[V]** Ausgebaute Ware kommt innerhalb ihrer Seltenheit dreimal so oft (`PULL` = 3 **[U]**): Charms am Regal, Module und Essenzen in ihren Paketen. Die
  Chancentafel bleibt wahr.

### 1.5 Die Wege, erste Lieferung
Ein Zahlenschritt bringt einer Hand, in der das Ding wirkt, grob 25 % mehr Punkte, der MEISTERSCHRITT (◆) grob das Doppelte **[U]**. 29 Dinge, 97 Schritte;
weil der erste Ausbau doppelt zählt, sind das 72 Wahlen, bei ein bis zwei je Lauf rund 50 Läufe **[U]**.

**Charms (19)**

| Charm | Zahlenschritte | ◆ Meisterschritt | Bs. |
|---|---|---|---|
| Hausjoker | +4 → 8 → 14 → 24 Mult | dazu Krit ×2 | 1 |
| Marienkäfer | Paar: +4 → 10 → 18 → 30 Mult | dazu Krit ×3 | 1 |
| Perlenkette | Dreierpasch: +6 → 12 → 20 → 32 Mult | dazu Krit ×3 | 1 |
| Hufeisen | Full House: +8 → 14 → 22 → 34 Mult | dazu Krit ×3 | 1 |
| Regenbogenforelle | Straße: +8 → 14 → 22 → 34 Mult | dazu Krit ×3 | 1 |
| Einsiedlerkrebs | höchstens 2 Charms: +6 → 12 → 20 → 32 Mult | dazu Krit ×3 | 1 |
| Wasserwaage | nur gerade Augenzahlen: +8 → 16 → 28 Mult | dazu Krit ×2 | 1 |
| Freigetränk | +30 → 60 → 100 → 160 Basispunkte | je 10 davon +1 Mult | 2 |
| Mehrfachstecker | je Kombinationswürfel +5 → 10 → 17 → 28 Basispunkte | je 10 davon +1 Mult | 2 |
| Straßenmusiker | je gewertetem Würfel +$1 → 2 → 3 → 4 | +1 Mult je $25, die er in diesem Lauf zahlte | 3 |
| Zinsgroschen | 10 % (max. $20) → 15 % ($40) → 20 % ($80) | +1 Mult je $10, die er in diesem Lauf zahlte | 3 |
| Glückszigaretten, Croupier-Bleistift, Fuchsschwanz, Zylinderhut, Silberdollar, Achterknoten | je verwandeltem Würfel +0 → 15 → 30 → 50 Basispunkte | die neue Ziffer bleibt auf der Seite, die Basispunkte zählen für jeden gewerteten Würfel mit dieser Ziffer | 4 |
| Hasenpfote | je 6: +1 → 2 Auslösungen | je 6 davor in der Zählreihe eine mehr | – |
| Echo-Kammer | erster Würfel: +1 → 2 Auslösungen | auch der zweite Würfel | – |

**Module (6)**

| Modul | Zahlenschritte | ◆ Meisterschritt | Bs. |
|---|---|---|---|
| Lötpunkt, Vorwiderstand, Münzprüfer, Relais, Endstufe | gefunden in Stufe I → II → III (am letzten Abschnitt der Mitte II → III → IV) | zählt auch in der Reihe darunter, als steckte es dort; in Reihe 1 darüber | 5 |
| Anlasser | ebenso | wirkt in der ersten Hand JEDES Blocks | 5, – |

**Essenzen (4)**

| Essenz | Zahlenschritte | ◆ Meisterschritt | Bs. |
|---|---|---|---|
| Halogen | +5 → 9 → 16 Mult | 2 Ladungen: eine je Würfel | 6 |
| Helium | obere Seite dauerhaft +3 → 6 → 10 | 2 Ladungen | 6 |
| Argon | +1 → 2 Auslösungen | 2 Ladungen | 6 |
| Krypton | keine, sie hat keine Zahl | +1 Auslösung: das ist die Tarnkappe, sie ist damit eingebaut und liegt nicht mehr aus | 7 |

- **Bausteine (Bs.)**: sieben gemeinsame Regeln tragen 26 der 29 Wege, drei stehen allein (Hasenpfote, Echo-Kammer, der Meisterschritt des Anlassers). Neue
  Wege kosten darum meist nur Zeilen in der Tabelle.
- **[V]** Längen nach Seltenheit: gewöhnliche Charms 3 + ◆, ungewöhnliche Charms, Module mit Stufen und Essenzen bis ungewöhnlich 2 + ◆, seltene und alles
  aus dem Schwarzmarkt 1 + ◆, epische und legendäre nur ◆. Wo die Zahl eine AUSLÖSUNG ist, immer 1 + ◆.
- Eine Essenz und der Charm, der sie braucht (`Charm.ESSENCE_REQUIREMENT`), teilen sich EINEN Weg.
- Berichtigt gegenüber der Vorstellung: der Meisterschritt der sechs Ziffernwandler hätte ihre eigene Zahl abgeschaltet (wo die 6 schon steht, verwandelt
  sich nichts mehr). Darum zählt sie dort für jeden Würfel mit der neuen Ziffer.
- Ein laufender Lauf ändert sich nie: Wege gelten ab dem nächsten.

### 1.6 Wie es aussieht
- Die Karten stehen IN DER GRUBE, die nach dem Lauf leer ist; die Kamera steht dafür näher als sonst (Diskette etwa 230 px statt 115). Die drei Dinge steigen
  als ihre echten Körper durchs Glas: Diskette, Modul, Essenz-Riegel.
- Karte von oben nach unten: Name · Grund in kleiner Schrift („14 Hände, im Schnitt 38 % der Punkte“ / „neu für dich“) · Körper · die Reihe aller
  Ausbauten, ein Feld je Schritt („+8“ „+14“ „+24“ „◇“, dahinter „3 von 4“) · die Änderung groß „+14 → +24 Mult“ (neu in Grün, Meisterschritt in Limette) ·
  „◇ Meister: dazu Krit ×2“. Beim ersten Ausbau steht die Zeile „ZÄHLT DOPPELT · LIEGT IM NÄCHSTEN LADEN“.
- Kopfzeile „LEVEL 27 · ✦ +73 · WAHL 1 VON 2“, darin NEU MISCHEN. Die Lampen am Rahmen der Grube stehen in Limette für die Marken, jede mit ihrem Level:
  genommen leuchtet, die offene pulsiert, eine verfehlte bleibt dunkel.
- Erster Klick wählt an, zweiter nimmt. Die genommene steigt und erlischt, die übrigen sinken, die nächsten drei steigen. Jede Fahrt überspringt ein Klick.
- Tempo: ein eiliger Spieler steht mit zwei Wahlen höchstens 8 Sekunden nach dem Ende im Eröffnungsladen.
- Im Spiel nennt jeder Text die WIRKLICHE Zahl des Laufs (Hausjoker „+14 Mult.“), an Diskette, Laden, Lager, Hub und Lexikon; darunter stehen die Marken, **[E]** auch
  an allem, was noch nicht ausgebaut ist (`▯▯▯◇`): ohne Marken läßt sich ein Ding nicht ausbauen.
  Unter dem Zeiger: „Ausbau 2 von 4, vorher +4“.
- Das Lexikon zeigt jeden Weg zum Lesen, mit dem eigenen Stand. Ausbauen kann man dort nichts.

## 2. Prestige

### 2.1 Was mit den heutigen sechs geschieht
- **[E]** Weg: Charms Mult, Charms Basispunkte, Module, Materialien, Stempel. Es bleibt der PROJEKTOR.
- Was der Spieler dafür schon zahlte, bekommt er beim ersten Start zurück (2.6).

### 2.2 Allgemein
**[E]** ist der Rahmen („zusätzliche Würfe, weniger Verlust beim Fumble, andere Startwürfel“), die Auswahl ist **[V]**, die Preise sind **[U]**.

| Aufwertung (`id`) | Wirkung | Preis je Schritt |
|---|---|---|
| Nachschub (`restock`) | Die ersten 2 / 3 Nachschübe je Besuch sind gratis. | 15 / 40 |
| Eröffnungspaket (`opening_pack`) | Im Eröffnungsladen ist ein Paket gratis. / Dort sind alle Pakete mindestens ungewöhnlich. | 20 / 60 |
| Stammplatz (`regulars`) | Im Eröffnungsladen liegt 1 Charm / liegen 2 Charms, die du schon ausgebaut hast. Die Zusage zählt nicht mit. | 40 / 150 |
| Versicherung (`insurance`) | Das seltenste Stück Beute überlebt jeden Fumble. / 2 / 3 Stücke | 40 / 100 / 220 |
| Startsatz (`start_set`) | Du wählst vor jedem Lauf deine Startwürfel (2.5). | 90 |
| Freiwurf (`free_throw`) | Einmal je Etappe ist ein Neuwurf ohne Verbesserung kein Fumble: die neuen Würfel bleiben liegen, die Hand läuft weiter. / zweimal | 100 / 400 |
| Zugabe (`encore`) | Nach der letzten Hand der Etappe spielst du noch eine, mit einem Block deiner Wahl. | 500 |
| Projektor (`projector`) | Der Lauf beginnt mit einem mehr. / 2 / 3 | 60 / 250 / 600 |

- „Zusätzliche Würfe“ heißt hier FREIWURF, weil Neuwürfe schon heute unbegrenzt sind: begrenzt ist nur, wie oft einer schiefgehen darf.
- **[V]** Freiwurf je ETAPPE, nie je Hand: je Etappe bringt er etwa 18 % mehr Punkte, je Hand 73 %, dann wäre der Fumble tot **[U]**.
- Freiwurf greift nach dem Kohlendioxid und vor dem Flickenteppich: erst was gratis ist, dann was etwas kostet. Eine Lampe
  an der Grube zeigt, ob er noch da ist.
- Die Zugabe bringt beim BEENDEN keine ⚡ und zählt dort nicht als ungespielt. In der Ziel-Etappe gilt sie auch.
- **[V]** Nie zu kaufen: Fumble-Schutz je Hand, Punkte für einen Fumble, tiefere Ziele, billigere Balken, mehr Prestige oder Wahlen, ein vierter Block,
  Bequemlichkeit.

### 2.3 Stempel
Materialien kommen nur über Stempel, darum gehören sie hierher.

| Aufwertung (`id`) | Wirkung | Preis je Schritt |
|---|---|---|
| Höhere Augen (`stamp_value`) | Zahlen-Stempel: +1 / +2 / +3 Augen je Zelle. | 15 / 40 / 90 |
| Mehr Ladung (`stamp_charge`) | Zahlen-Stempel haben nie nur 1 Ladung. / Material-Stempel auch nicht. | 40 / 120 |
| Größere Form (`stamp_size`) | Material-Stempel haben eine Zelle mehr. / zwei | 40 / 110 |
| Zweiter Druck (`second_press`) | Ein Block je Besuch darf zweimal geprägt werden. | 180 |
| Doppelte Sonder (`special_charge`) | Sonder-Stempel haben 2 Ladungen. | 300 |

### 2.4 Kombinationen
Je Kombination drei Schritte auf Basispunkte und Mult. Faktor = Punkte der blanken Hand nach allen drei.

| Reihe | Kombination | heute | je Schritt | nach drei | Faktor | Preis je Schritt |
|---|---|---|---|---|---|---|
| 1 | Paar | 10 / 2 | +5 / +1 | 25 / 5 | ×4,7 | 4 / 8 / 14 |
| 1 | Zwei Paare | 15 / 3 | +6 / +1 | 33 / 6 | ×3,2 | 4 / 8 / 14 |
| 1 | Dreierpasch | 18 / 3 | +7 / +1 | 39 / 6 | ×3,5 | 4 / 8 / 14 |
| 2 | Kleine Straße | 22 / 4 | +9 / +1 | 49 / 7 | ×3,0 | 6 / 12 / 20 |
| 2 | Viererpasch | 25 / 4 | +10 / +1 | 55 / 7 | ×3,1 | 6 / 12 / 20 |
| 2 | Full House | 28 / 4 | +11 / +1 | 61 / 7 | ×3,0 | 6 / 12 / 20 |
| 3 | Drei Zweierpäsche | 32 / 5 | +13 / +2 | 71 / 11 | ×3,8 | 9 / 18 / 30 |
| 3 | Doppelter Dreierpasch | 36 / 5 | +14 / +2 | 78 / 11 | ×3,8 | 9 / 18 / 30 |
| 3 | Viererpasch mit Paar | 40 / 6 | +16 / +2 | 88 / 12 | ×3,6 | 9 / 18 / 30 |
| 4 | Große Straße | 45 / 8 | +18 / +2 | 99 / 14 | ×3,2 | 12 / 25 / 45 |
| 4 | Fünferpasch | 50 / 10 | +20 / +3 | 110 / 19 | ×3,6 | 12 / 25 / 45 |
| 4 | Sechserpasch | 60 / 15 | +24 / +4 | 132 / 27 | ×3,4 | 12 / 25 / 45 |

- Sind alle drei einer Reihe fertig, öffnet ihr KRIT: Reihe 1 ×1,5 für 80, Reihe 2 ×1,75 für 120, Reihe 3 ×2 für 160, Reihe 4 ×2,25 für 200. Er schlägt ganz
  am Schluß der Hand.
- **[V]** Drei Schritte statt vier: mit vieren zählte ein blankes Paar ×6,5, und das erste Ziel wäre schon früh geschenkt.
- Der Faktor schmilzt im Lauf: neben Charms und Modulen wiegen 15 Basispunkte und 3 Mult immer weniger. Was mitwächst, ist allein der Krit.

### 2.5 Startsatz
Einmal gekauft, dann vor jedem Lauf frei gewählt wie die Startkosten; die letzte Wahl bleibt vorgewählt. Jeder hat einen Nachteil.

| Satz | Block 1 | Nachteil |
|---|---|---|
| NORMAL | wie heute | – |
| EINSER | jeder Würfel trägt 1, 1, 2, 3, 4, 5 | du beginnst mit $10 |
| GERADE | jeder Würfel trägt 2, 2, 4, 4, 6, 6 | ein Projektor weniger |
| RUBIN | jede 6 trägt Rubin I | ein Projektor weniger |

### 2.6 Auszahlung, Startkosten, Rückgabe
- **[V]** `Auszahlung = aufgerundet(Level² / 10 × (1 + 0,4 × Startkosten-Stufe) × 1,5^erfüllte Prestige-Angebote)`. Statt 1,2^Level: jetzt haben die
  Aufwertungen Grenzen, und die alte Kurve kaufte bis Lauf 12 bis 19 alles.

| Level | 5 | 8 | 10 | 15 | 20 | 30 | 40 | 50 |
|---|---|---|---|---|---|---|---|---|
| Stufe 0 | 3 | 7 | 10 | 23 | 40 | 90 | 160 | 250 |
| Stufe 1 | 4 | 9 | 14 | 32 | 56 | 126 | 224 | 350 |
| Stufe 2 | 5 | 12 | 18 | 41 | 72 | 162 | 288 | 450 |

- **[V]** `MIN_PAYOUT` fällt. Freie Etappen lassen sich ohne eine einzige Hand beenden; wer dann das Ziel verfehlt, bekam in zwei Minuten 5 Punkte. Nur der
  ALLERERSTE Lauf zahlt mindestens 4, den billigsten Preis.
- **[V]** Startkosten ×3 je Stufe statt ×5: ein Schritt kostet dann bei Level 20 etwa 4,6 Level, bei 30 etwa 3,4 (heute 7,0 und 5,1). Freischalten wie heute.
- AUFGEBEN wie heute: vor dem ersten erreichten Ziel nichts, danach voll.
- ALLES ZURÜCKGEBEN erstattet, was gezahlt WURDE; dafür merkt sich die Datei die Beträge. Spätere Preisänderungen verschenken und nehmen so nichts.
- Alles zusammen kostet 4.789 (Allgemein 2.685, Stempel 935, Kombinationen 1.169). Spielzeugrechnung: nach Lauf 5 sind 125 bis 290 verdient, nach Lauf 10 450
  bis 780, alles nach rund 40 Läufen **[U]**.

### 2.7 Die Prestige-Karte
Drei Reiter ALLGEMEIN, STEMPEL, KOMBINATIONEN, jeder mit der Zahl dessen, was man sich gerade leisten kann. Oben die Punkte, unten auf jedem Reiter gleich:
Startkosten, Startsatz (sobald gekauft), ALLES ZURÜCKGEBEN, STARTEN. KOMBINATIONEN sind vier Reihen zu dritt, wie am Tisch, rechts daneben ihr Krit mit
Schloß. Sätze stehen wie heute nur unter dem Zeiger.

## 3. Ablauf am Ende eines Laufs
1. Lauf zu Ende (Ziel verfehlt oder AUFGEBEN): Punkte UND alle Wahlen werden gebucht und gespeichert.
2. Der Tisch räumt sich (`_reset_game`), die Kamera fährt an die Grube, die Kopfzeile nennt Level und ✦.
3. Die Wahlen, eine nach der anderen; jede wird mit dem Nehmen gebucht und gespeichert.
4. Der Hub mit der Prestige-Karte → STARTEN → Eröffnungsladen, dort liegt die Zusage.

- Die Ende-Karte erscheint nur noch, wenn es keine Wahl gab.
- Fenster zu mitten in den Wahlen: sie bleiben offen. Beim nächsten Start steht im Menü „2 WAHLEN OFFEN“, und solange führt jeder Weg in einen Lauf erst zu
  ihnen.

## 4. Bauvertrag

### 4.1 Neu
- `data/item_path.gd` (`ItemPath`): `CATALOG`, Schlüssel `"charm:<id>"`, `"part:<id>"`, `"essence:<id>"` →
  `{values, text ({v}), master_text, rule (Baustein), …}`. Statisch: `steps(key)` (Zahlenschritte), `last(key)` (samt ◆), `value(key, step)`,
  `is_master(key, step)`, `text(key, step)`, `first_jump(key)`. Der EINE Ort der 68 Zahlen; Schritt 0 muß der heutigen Konstante gleichen (Test).
- `core/run_choices.gd` (`RunChoices`): `static count(level, record, first_run) -> int`, `static roll(run, prestige, rng) -> Array[Dictionary]` (je Wahl
  `{cards: [{key, role, hands, share, from, to}], done}`), `static remix(choices, index, seed, …)`. Würfelt nur, bucht nichts.
- `core/usage_meter.gd` (`UsageMeter`): mißt je gewerteter Hand, was jedes Ding beitrug (4.3).
- `ui/run_choice_view.gd` (`RunChoiceView`): das Fenster auf dem Grubenboden, drei Karten samt Kopfzeile; Lage und Meldungen wie die geparkte
  `ExpansionChoiceView`. Malt und meldet nur.
- `ui/path_text.gd` (`PathText`) ersetzt `PerkLine` an allen Aufrufstellen (`charm_disk_view`, `charm_library_view`, `die_info_band`, `loadout_view`,
  `module_card_view`, `pack_choice_view`, `secret_shop_view`, `shop_controller`, `stage_text`, `lexikon`): `charm_text`, `part_text`, `essence_text`,
  `marks(key)`.

### 4.2 `Upgrade` und `Prestige`
- `Upgrade.CATALOG` neu: `{tab, name, texts, prices, needs}`, Grenze = Zahl der Preise. Die zwölf `combo_<key>` und vier `row_crit_<reihe>` entstehen aus
  `ComboRows` und einer Tabelle `COMBO_STEPS`. Weg: `factor`, `step_up_chance` samt `STEP_UP_PER_LEVEL` (`CardPack.STEP_UP_CHANCE` bleibt), die Formel der
  Preise.
- `Prestige`: `VERSION := 2`. Neu: `paid` (id → Betrag), `paths` (Schlüssel → Schritt), `choices`, `choice_seed`, `remixed`, `promised` (Schlüssel),
  `start_set`. `payout` nach 2.6, `STEP_SCALE := 3.0`, `step_bonus(s)` = 1 + 0,4 s. Weg: `LEVEL_BASE`, `MIN_PAYOUT`.
- `book_run` würfelt und legt die Wahlen im selben Zug ab wie die Punkte. `take_choice(index, card)`: Schritt, erster Ausbau doppelt, Zusage, `done`.
  `remix_choice()`. `redeem_promises()`.
- Datei von Version 1: jede alte Aufwertung, auch der Projektor, wird zum alten Preis erstattet (5 × 2,5^n, Projektor 50, 500, 5000), `best`, `cleared`,
  `runs`, `step` bleiben. Unbekannte Schlüssel und zu hohe Schritte werden beim Lesen geklemmt wie heute.

### 4.3 `GameRun` und Wertung
- `new_run` friert ein: `perks`, `paths`, `start_set`, `promised`. Ohne Prestige ist der Lauf der von heute, darum bleiben die meisten Tests unberührt.
- `CTX_PERKS` → `CTX_PATHS` in `charm_score_ctx()`. `perk_factor`, `lifted` und jeder Faktor in `DiceScoring._base_and_mult`, `ScoreBreakdown.build`,
  `ComboPartEffects` und `scene_root._parts_factor` fallen; stattdessen liest der jeweilige Hook seine Zahl über `ItemPath.value(key, step)`. Beide
  Wertungs-Läufe und `apply_take_effects`, `plan_activation_money` in derselben Folge wie heute.
- Bausteine: 1 in `mult_bonus_at`, `charm_mult_bonus_at` und `charm_crit_at` (Krit an der Dock-Position, nach der eigenen Zahl) · 2 in `charm_base_bonus_at`,
  `die_charm_base_at` und ihren Mult-Geschwistern · 3 in der Zeremonie, `stage_end_income_entries` und einem Zähler `path_paid` am Lauf · 4 am verwandelten
  Würfel, einmal je Hand, das Dauerhafte ans Ende von `apply_take_effects` · 5 siehe unten · 6 in `EssenceEffects` und `Pack.essence_card` (2 Ladungen;
  `press_cards` verbrennt sie heute immer ganz) · 7 `EssenceEffects`, `offerable_charms`. `retrigger_count` und `echo_retriggers` kennen keinen ctx und
  brauchen den Schritt als Parameter.
- Fundstufe: wo ein Modul entsteht (`ModulePack.roll_contents`, `StageRewards._parts_for`), Grundstufe + Schritt. Nachbarreihe: `scoring_parts()` hängt das
  Modul als Gast an die andere Reihe; so zahlt und zählt es überall von selbst, auch in `book_combo_scored`.
- Kombinationen: `scoring_combo_growth()` addiert den eingefrorenen Bonus zum Wachstum des Laufs. Beide ctx-Bauer und die Anzeige der Zeile lesen schon von
  dort. Krit der Reihe: eigener Schritt nach den statischen Charms, vor der Rundung, in beiden Läufen und in `RoundLog.flatten`.
- Freiwurf: ein Fall in `fumble_shield()` vor dem Flickenteppich, Zähler je Etappe. Versicherung: `Pot.shatter_loot(count, rng, safe)` und
  `next_fumble_cost()`, das weiter die eine Quelle ist.
- Zugabe: sind alle Einsätze gespielt, öffnet `_close_hand` einmal `encore_open`; `hands_left()` ist dann 1, jeder spielende Block wählbar, `_conclude`
  urteilt erst danach.
- Stempel: `BossStamp.roll_number` (Augen), Ladungs-Gewichte in `Pack`, `MATERIAL_RECIPES` (+1 je Zellzahl; über 8 Zellen kommen die Formen aus
  `shapes_of_size`), `pressed_blocks` als Zähler.
- Startsatz: in `new_run` nach dem Füllen von `owned_pool`, Plätze 0 bis 5.
- **Messen** (`UsageMeter`): zwischen dem Bau der Schrittliste und `book_combo_scored`, in `scene_root._take_hand` und `RoundEngine.take`. Die Hand wird ohne
  das Ding noch einmal gewertet (`score_category`, dieselbe Kombination), Anteil = 1 − ohne / mit, summiert über den Lauf; so wiegt eine frühe Hand so viel
  wie eine späte. Höchstens etwa 21 Wertungen je Hand (10 Charms, 5 Module, 6 Essenzen), geschätzt 10 bis 20 ms, während die Würfel schon leuchten. Wird es
  zu langsam, mißt nur jede zweite Hand. Zu beachten: beim Weglassen einer Essenz auch ihren Speicher und ihr Glied, ohne Dominostein dessen Plan; Hände mit
  0 oder INF zählen nicht. Charms ohne Punkte haben Anteil 0 und können nur HELFER werden.

### 4.4 Laden
- `ShopStock.roll`: die Zusage belegt die ersten Charm-Plätze als gehalten; dahinter Stammplatz. `pick_charm` gewichtet Ausgebautes mit `PULL`, ebenso
  `ComboPart.pick_weighted` und `DiceOffer`.
- `CardPack` und `ModulePack` bekommen `sure` (id, "" = keine): `roll_contents` legt sie als eine der drei Optionen, auch nach NEU MISCHEN; außen steht
  „Sicher: …“.
- Die Folge der Zufalls-Aufrufe ist Teil der Regel: ohne Wege und Zusage muß ein Seed dasselbe Regal geben wie heute (Test).
- `FREE_RESTOCKS` und das Gratis-Paket fragen den Lauf.

### 4.5 `scene_root`
- Laufende: `_on_run_lost` und `_give_up_run` nehmen denselben Weg: buchen, Stand kopieren, `_reset_game()`, `_run_choice_hold()`, dann die Karte
  `TitleView.Card.PRESTIGE`. Karten lesen NUR aus `Prestige.choices`, nie aus dem alten Lauf.
- `_run_choice_hold` nach dem Muster von `_stage_choice_hold` und `_open_rig_choice` (Körper steigen gestaffelt durchs Glas, Klick überspringt, harter Weg
  `_run_choice_hard` beim Laufwechsel). Modal, in die Liste der modalen Zustände in `CLAUDE.md`.
- `CameraRig`: engerer Ausschnitt der Grube als Zustand von `Mode.PIT`, keine neue Station. `PitRailBody` bekommt für die Lampen eine zweite Farbe.
- `_begin_fresh_run`, das Menü und der Start prüfen offene Wahlen. Zusage gilt als eingelöst in `_start_stage` der ersten Etappe.

## 5. Risiken und was beim Spielen zu beobachten ist
- **Größtes Risiko: das erste Ziel wird zur Formsache.** Bis zum ersten Ziel gibt es 18 Hände. Notieren, nach der wievielten Level 10 stand. Unter 9 nach
  etwa zehn Läufen: zuerst die Schritte der Kombinationen verkleinern, dann die Projektoren verteuern.
- **Ausgebautes taucht nicht auf.** Mindestens die Hälfte der Zusagen sollte gekauft werden, sonst stimmt ihr Preis nicht.
- **Immer derselbe Lauf.** Ist die letzte TRÄGER-Karte in mehr als 5 von 10 Läufen dasselbe Ding, setzt ein genommener TRÄGER künftig einen Lauf aus.
- **Der NEULING ist Füllmaterial**, wenn ihn weniger als jede fünfte Wahl nimmt. Dann zählt er dreifach oder bringt Ware gratis.
- Zu messen, nicht zu schätzen: die Zeit von `UsageMeter` je Hand und die 8 Sekunden bis in den Laden.

## 6. Wörter
Neu im UI: WAHL, AUSBAU („Ausbau 2 von 4“), MEISTER (◆), TRÄGER, HELFER, NEULING, BESTMARKE, FREIWURF, VERSICHERUNG, ZUGABE, STAMMPLATZ, ERÖFFNUNGSPAKET,
STARTSATZ. „Stufe“ bleibt Materialien, Modulen und Startkosten vorbehalten, „Angebot“ den Karten nach einer Etappe. Tot: „Prestige ×4“ als Zeile unter einem
Text.

| UI | Code |
|---|---|
| Ausbau, Weg eines Dings | `ItemPath`, `run.paths` |
| Wahl; Träger, Helfer, Neuling | `RunChoices`, `prestige.choices`; `role` |
| Zusage (nur im Code) | `promised` |
| Startsatz, Freiwurf, Zugabe | `start_set`, `free_throw`, `encore` |

## 7. Bau
Drei Schritte, jeder spielbar und für sich ein Commit. Vorher muß das heute Liegende eingecheckt und keine andere Sitzung an denselben Dateien sein:
`game_run`, `dice_scoring`, `scene_root` und die Texte ändern sich hier alle.

1. **Prestige neu**: `Upgrade`, `Prestige` Version 2 samt Übernahme, Auszahlung, Startkosten, alle Aufwertungen aus 2.2 bis 2.5, Prestige-Karte mit Reitern,
   Faktoren aus der Wertung. Zuerst `core/` und `data/`, dann gleichzeitig Fenster und `scene_root`. *Stammplatz bleibt bis Schritt 2 verborgen, er braucht
   Wege.*
2. **Wege und Messung**: `ItemPath`, Bausteine 1, 4 und 5, dann 2, 3, 6, 7 und die drei Einzelnen, `UsageMeter`, `RunChoices`, `PathText`. Danach liegen die
   Wahlen schon gewürfelt in der Datei; bis Schritt 3 nimmt man sie auf einer schlichten Seite im Hub.
3. **Die Karten in der Grube**: `RunChoiceView`, Körper, Kamera, Lampen, der Ablauf aus 3, Zusage im Laden, Lexikon.

Nach Schritt 1 und nach Schritt 2 lohnt je ein Probespiel, bevor der nächste beginnt.

**Tests.** Umstellen: `test_upgrade`, `test_prestige`, `test_perks`, `test_perk_line`, `test_prestige_view`, `test_title_view`, `test_stage_text`,
`test_stage_run`, `test_lexikon`, `test_shop_stock`. Neu:
- `test_item_path`: Schritt 0 gleicht der heutigen Zahl, jede Reihe steigt, Längen nach 1.5, jeder Schlüssel ist ein echtes Ding.
- `test_path_scoring`: jeder Weg, jeder Schritt, Schrittliste gleich `score_category`; ohne Wege ändert sich nichts.
- `test_run_choices`: Zahl der Wahlen je Marke, nichts zweimal, Rollen, Auffüllen, NEU MISCHEN nach Neuladen gleich, erster Ausbau
  doppelt, nie über ◆.
- `test_usage_meter`: ein Charm, der nichts tut, hat Anteil 0; Messen ändert weder Lauf noch Zufall.
- `test_prestige`: Version 1 wird erstattet und übernommen, Rückgabe nach geänderten Preisen, neuere Datei unberührt. Immer mit eigenem Pfad.
- `test_free_throw`, `test_insurance`, `test_encore`: im Spiel-Weg und in `RoundEngine` gleich.
- `test_run_choice_view`: Lage, Texte, Modales, Rechtecke bei 1280 × 720.

Am Ende jedes Schritts einmal die volle Suite, ein Boot, Sichtprüfung bei 1280 × 720, dann die `CLAUDE.md` (Wurzel, `core/`, `data/`, `ui/`, `table/`) samt
Wörtertabelle umschreiben.

## 8. Nicht in dieser Fassung
Wege für die übrigen Charms, Module und Essenzen; Skins oder Trophäen; Materialstufen IV und V; weitere Schwierigkeiten neben den Startkosten; Speichern des
laufenden Laufs.
