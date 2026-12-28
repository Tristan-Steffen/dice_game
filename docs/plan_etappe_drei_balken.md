# Plan: Die Etappe mit drei Balken

**Teilweise ersetzt:** Balken, Bosse, Ruf, Kampf, Verloren und die Entscheidungen in der Grube gelten nach `plan_endlose_balken.md`.

Stand 2026-12-27: im Bau (Abschnitt 9). Der Spieler hat den Entwurf samt den Vorschlägen [V] angenommen. Ersetzt Runden, Blind und AUFSCHIEBEN aus `plan_apparate_und_topf.md` und
`plan_aufschub_deals.md`.

**[E]** vom Spieler entschieden · **[V]** Vorschlag, noch nicht bestätigt · **[U]** geschätzte Zahl, ungemessen (der
Simulator läuft nur auf Ansage).

Bilder: `E:/Generated Images/Fumble/etappe_drei_balken_2026-12-27/` (im echten Tisch gerendert, Skripte daneben).

## 1. Warum
Eine weitere Runde brachte bisher Laden, Geld, Energie, Prägung und Gems und verbrauchte nichts. Der einzige Preis war der
steigende Blind, also gab es keinen Grund aufzuhören, außer nicht mehr zu können. Jetzt kostet Weiterspielen HÄNDE, und
genau die fehlen später gegen den Boss.

## 2. Der Ablauf
1. **Etappenbeginn.** Drei leere Balken liegen über der Grube. Jeder zeigt seine drei Stücke und seinen Boss.
2. **Hand.** Block wählen, würfeln, neu werfen, nehmen. Dann bekommt EIN Balken alle Punkte der Hand.
3. **Balken voll.** Sein Boss wartet. Ab jetzt darf der Spieler BOSS RUFEN oder weiterspielen.
4. **Bosskampf.** Alle wartenden Bosse kommen zugleich, sonst ist nichts mehr zu tun. Jede Hand geht an einen von ihnen.
5. **Sieg** mit mindestens EINEM besiegten Boss, sobald keiner mehr steht oder keine Hand übrig ist. Lohn je besiegtem Boss → Topf nehmen → Laden → Werkstatt → nächste Etappe.

Sechs Etappen sind ein Lauf **[E]**, danach Endlos wie bisher.

## 3. Regeln

### Hände und Blöcke
- **[E]** Vier Blöcke, also 24 Würfel. Jeder Block spielt höchstens zweimal je Etappe: **8 Hände**, alle frei
  (gebaut waren erst fünf Blöcke zu drei Einsätzen; der Spieler hat das am 2026-12-27 gekürzt).
- **[E]** Der Spieler wählt vor jeder Hand den Block. Unbenutzte Hände bringen nichts.
- Neuwurf und Fumble-Prüfung bleiben, wie sie sind. Ein Fumble verbraucht die Hand.
- **[V]** Ein Fumble nimmt keine Punkte aus den Balken, nur den Preis aus dem Topf (`next_fumble_cost`, zählt je Etappe).
- `swap_blocks` entfällt: ohne feste Spielfolge hat die Reihenfolge der Blöcke keine Bedeutung.

### Balken
- **[E]** Drei Balken, jeder in drei Abschnitte geteilt. Ein voller Abschnitt ist eine Überladung.
- **[V]** Alle drei Balken und alle Abschnitte sind gleich groß; verschieden sind Lohn und Boss.
- **[V]** Eine Hand geht ganz an einen Balken. Was über sein Ende ragt, verfällt. Volle Balken nehmen nichts mehr an.
- **[E]** Jeder Abschnitt zahlt nur EIN ausgelegtes Stück für den Topf (seit 2026-12-27, vorher Geld, Energie und Gems). Es
  fällt sofort als Beute in den Kanal, liegt dort im Fumble-Risiko und gehört dem Spieler erst nach dem Bosskampf.

| Abschnitt | Arten | gewöhnlich / selten / episch / legendär auf Ladenstufe 1 [U] |
|---|---|---|
| 1 | Stempel, Modul, Chips, Energie | 80 / 18 / 2 / 0 |
| 2 | Stempel, Modul, Essenz, Charm | 55 / 34 / 10 / 1 |
| 3 | Stempel, Modul, Essenz, Charm; dazu wartet der Boss | 20 / 50 / 25 / 5 |

- **[V]** Auf derselben Höhe liegen an den drei Balken drei verschiedene Arten.

### Bosse
- **[E]** Je vollem Balken ein Boss, höchstens drei. Der Ruf gilt für alle wartenden und ist endgültig.
- **[E]** Jeder Boss hat ein eigenes Ziel, der Spieler teilt jede Hand einem zu.
- **[E]** Ein besiegter Boss gewinnt die Etappe, jeder weitere bringt nur mehr Lohn (seit 2026-12-27; vorher verlor, wer einen stehen ließ).
- **[V]** Der Kampf geht weiter, bis keiner mehr steht oder keine Hand übrig ist; wer dann noch steht, entkommt ohne Lohn.
- **[V]** Eine Kondition gilt nur für die Hände, die IHR Boss bekommt. So vertragen sich alle drei miteinander, und die
  Zuteilung wird zur Frage: welche Hand paßt zu wem?

| Kondition | Wirkung an ihrem Boss |
|---|---|
| Hohe Erwartungen | doppeltes Ziel |
| All in | nur eine Hand, sie muß reichen, sonst entkommt er |
| Standardprotokoll | nur eine Kombinationsart |
| Allrounder | jede Kombination nur einmal |
| Schieflage, Gleichgewicht | nur ungerade bzw. gerade Augen zählen |
| Strafgebühr | solange er steht, zerstört ein Fumble einen Charm |

- Bei Schieflage und Gleichgewicht ist dieselbe Hand je Boss verschieden viel wert. Jeder Balken zeigt deshalb SEINEN Wert.
- **[E]** Jeder Boss gibt seinen eigenen Lohn, drei Bosse also drei verschiedene. **[V]** Dazu je Boss $20 [U].
  Vorrat der Löhne: Projektor, seltener Charm, epischer Stempel, legendäre Essenz, Modul der Stufe II, Powerbank.
- Der Topf wird einmal genommen, nach dem Kampf.

### Verloren
Der Lauf endet, sobald er nicht mehr zu gewinnen ist:
- keine Hand mehr und kein Balken voll,
- keine Hand mehr und kein Boss besiegt,
- der letzte Boss entkam mit All in, und keiner ist besiegt.

Vor jeder Zuteilung, die dazu führt, steht die Warnung schon am Balken.

### Laden, Werkstatt, Energie
- **[E]** Laden, Schwarzmarkt und Werkstatt öffnen nur nach dem Bosskampf. Während der Etappe sind alle zu.
- **[E]** Der Energiespeicher beginnt bei 20 (`START_ENERGY_ROWS` 2 → 4; das Maximum 50 bleibt).
- **[V]** Vor Etappe 1 gibt es einen Eröffnungsladen, sonst spielt man 8 Hände ohne einen Kauf. Startgeld $25 [U].
- **[E]** Jeder Block nimmt eine Prägung je Besuch, gleich wie viele Bosse fielen (seit dem Playtest vom 28.12.2026).
- **[V]** Das Regal zeigt mehr: der Platz des Patch-Felds wird ein vierter Charm, Nachschub kostet beim ersten Mal nichts.
- Die Ladenstufe steigt je ETAPPE um 2, nicht je Boss; sonst liefe sie mit Dreifach-Bossen davon.

### Geparkt
- **[E]** Nebenwetten und Expansions samt Patches und Firmware sind vorerst aus. **[V]** Sie werden abgeschaltet, nicht
  gelöscht: je ein Schalter (`SideBet.ENABLED`, `ExpansionRig.ENABLED`) an Angebot, Laden, Topf-Gewinnen und Lexikon.
- Tot sind Blind, Runde, AUFSCHIEBEN, Vorschuß und Hebel.
- Das Quotenblatt hängt allein an Wetten und kommt solange nicht ins Angebot.

## 4. Zahlen
Ein Abschnitt ist in Etappe 1 so groß wie der heutige erste Blind (200), ein Balken 600, ein Boss 600. Wachstum je Etappe
×1,7 [U]; heute sind es ×1,95, aber mit mehr als doppelt so vielen Läden.

| Etappe | 1 | 2 | 3 | 4 | 5 | 6 |
|---|---|---|---|---|---|---|
| Balken = Boss | 600 | 1.020 | 1.730 | 2.945 | 5.010 | 8.515 |

Bei 200 Punkten je Hand in Etappe 1, ohne Fumble und Verschnitt; „nötig“ für ALLE Bosse, zum Sieg reichen 600:

| Volle Balken | Hände dafür | Hände übrig | Punkte nötig | je Hand |
|---|---|---|---|---|
| 1 | 3 | 5 | 600 | 120 |
| 2 | 6 | 2 | 1.200 | 600 |
| 3 | 9 | – | 1.800 | – |

**[E]** Das Ziel der ersten Etappe bleibt 600.

**Gems**: der Wert einer Hand mißt sich am ABSCHNITT, nicht am Balken, damit `GEM_K` und die Preisleiter gelten. Er hängt
nicht davon ab, welcher Balken die Punkte bekommt.

### Die größten Risiken
1. **Zu wenig Geld und Energie.** Die Balken zahlen beides nur noch als Beute; sonst kommt Geld vom Boss ($20) und aus dem
   Topf. Zuerst prüfen, ob der Laden damit noch etwas verkauft.
2. **Zu wenig Aufbau.** Vor dem letzten Boss gibt es 6 Ladenbesuche samt Eröffnung statt bisher 14.
3. **Eine Hand füllt alles.** Wächst ein Lauf schneller als ×1,7, kostet jeder Balken eine Hand, und drei Bosse sind immer
   richtig. Gegenmittel: das Wachstum steigt von Etappe zu Etappe.
4. **Ein Superblock.** Beide Einsätze desselben Blocks tragen viel. Der Deckel von zwei Einsätzen ist die Bremse.

## 5. Was „je Runde“ hieß
**[E]** Grundsatz: es wird „je Etappe“. Drei Gruppen brauchten mehr als ein neues Wort. Gebaut, alle Zahlen **[U]**.

**Zu selten** (6 statt 15 Auslösungen im Lauf), Werte etwa ×2,5:

| Stück | Früher | Jetzt [U] |
|---|---|---|
| Glücksgroschen | $3, je Auszahlung +$1 | $8, je Auszahlung +$3 |
| Zinsgroschen | $1 je $10, max. $20 | $1 je $4, max. $50 |
| Notgroschen | füllt auf $45 | füllt auf $100 |
| Pfandregal | $1 je 3 Stempel, max. $15 | $1 je Stempel, max. $40 |
| Frankiermaschine | 1 Stempel | 3 Stempel |
| Dynamo | +1 ⚡ | +3 ⚡ |
| Kilometerzähler | +1 Mult je Runde | +3 Mult je begonnener Etappe |
| Rampenlicht | +5 Basispunkte, +1 Mult | +10 Basispunkte, +3 Mult |
| Goldrausch | +20 %, max. $30 | +50 %, max. $75 |

**Zu stark**, weil sich 15 statt 4 Hände aufsummieren. Sie zählen darum nur die Hände (Fumbles, Auslösungen, Krits) DESSELBEN
Blocks in dieser Etappe: Mitternachtssonne, Vulkanblitz, Dunkelkammer, Gewitterfront, dazu die Neonmarker (blanke Würfel).

**Neue Regel:**

| Stück | Jetzt |
|---|---|
| Zauberkarte, Sternschnuppe, Gammablitz, Modul Anlasser | erste Hand der Etappe und erste Hand im Bosskampf |
| Goldrausch | nur die erste Hand der Etappe |
| Feierabendbier, Bodensatz | letzter Einsatz eines Blocks; ein zurückgegebener Einsatz verschiebt ihn |
| Phönixfeder | erster Fumble der Etappe: der Block behält seinen Einsatz |
| Bumerang | erste genommene Hand der Etappe: der Block behält seinen Einsatz |
| Schornsteinfeger | erster Fumble der Etappe hebt den Preis des nächsten nicht; bezahlt wird er |
| Galgenfrist | Fumble: alle offenen Ziele der Etappe −3 % |
| Überflieger | +$5 je vollem Abschnitt [U] |
| Jackpotglocke | +$10 je vollem Balken [U] |
| Füllhorn | dritter voller Balken: 1 Pointer |
| Elmsfeuer, Sturmglas | Bosskampf |
| Fuchsfeuer, Pilzgeflecht, Flaschenregal, Radioteleskop | Ablage = die Würfel aller Blöcke, die in der Etappe schon gespielt haben, jeder einmal |
| Standuhr | keine Regel: geparkt (`GameRun.PARKED_CHARMS`) |

## 6. Der Tisch

### Die drei Balken (Bild 01)
- Drei gleich lange Balken in einer Zeile über der Grube. Die äußeren stehen auf den Plätzen der Expansions, der mittlere
  trägt außen BASIS und MULT. Seine Fassung schrumpft von 1335 auf 1050 px, der Balken selbst wird etwas breiter (700 px).
- Oben Name und Stand, darunter die drei Abschnitte mit ihrem Lohn, unten der Boss in Rot.
- Ein voller Abschnitt leuchtet, sein Lohn wird grün. Ist der dritte voll, wartet der Boss.

### Der Block-Wähler
- Vier Tasten rechts der Grube auf dem Platz der Wett-Fassungen, je zwei Lampen für die übrigen Einsätze. Gold ist gewählt,
  ein leerer Block ist dunkel. Ein Klick auf den Block im Vorrat wählt ihn ebenso.
- Der Vorrat hat vier Reihen, das Lager darunter behält sein altes Maß.

### Die Entscheidungen in der Grube

| Bild | Frage | Bedienung |
|---|---|---|
| 02 | Welcher Block? | Block-Wähler, dann WÜRFELN |
| – | Nehmen oder Neuwurf? | wie heute |
| 03 | Wohin mit den Punkten? | Klick auf einen Balken; Schraffur zeigt, was er bekäme |
| 04 | Boss rufen oder weiter? | BOSS RUFEN liegt auf der Taste NEHMEN, solange keine Würfel liegen |
| 05 | Welcher Boss bekommt die Hand? | Klick auf einen Boss-Balken; Verlust steht rot daran |

- Der Hub rechnet immer vor: Bosse, nötige Punkte, Hände übrig, Punkte **je Hand**. Beim Zeigen auf einen Balken steht dort
  der Stand NACH der Zuteilung.
- BOSS RUFEN fragt nach, wenn weniger Hände als Bosse blieben oder der Schnitt je Hand weit über dem bisherigen liegt.
- Die Punkte reisen als Licht von der Grube zum gewählten Balken (Bewegungs-Gesetz). Gebucht wird beim Klick, vor dem Licht.
- Im Bosskampf werden die drei Balken rot und zeigen je EINEN Boss ohne Abschnitte. Leere Balken sind dunkel.

## 7. Bau in Wellen
1. **Kern** (`core/`): `Stage` mit drei Balken, Einsätzen je Block, Zuteilung und Bosskampf; `GameRun` und `RoundEngine`
   darauf umstellen; Wetten und Expansions abschalten; `POOL_SIZE` 24. Neue Tests für Zuteilung, Verlust und Konditionen.
2. **Tisch**: drei Balken-Fassungen, Block-Wähler, Boss-Zustand.
3. **Ablauf** (`scene_root`): Block wählen → werfen → nehmen → zuteilen → rufen → Kampf → Lohn → Topf → Laden → Werkstatt.
   Alte Wege (`BossOfferView`, Aufschub, Auszahlung je Runde) heraus.
4. **Inhalt**: Charms, Essenzen und Module nach Abschnitt 5, Texte, Lexikon, Wörter-Tabelle und die CLAUDE.md-Dateien.
5. **Eichung**: `tools/sim` spielt die Etappen (Wahl von Block, Balken, Ruf und Boss durch den Bot); laufen nur auf Ansage.

## 8. Offen
- Alle [U]-Zahlen, auch die aus Abschnitt 5; nichts davon ist gemessen. Zuerst Risiko 1 (Geld und Energie) im Spiel prüfen.
- Die Standuhr hat keine neue Regel; sie liegt solange nicht im Angebot. Das Quotenblatt wartet auf die Wetten.

## 9. Bauvertrag
Gilt für alle Wellen. Weicht der Bau ab, wird dieser Abschnitt im selben Zug umgeschrieben.

### Reihenfolge einer Hand
- **Balken**: Block wählen → werfen → NEHMEN. Beim Nehmen wird die Hand gebucht (Einsatz, Geld, Wachstum, Gems) und gezählt,
  ihre Punkte WARTEN (`pending_points`). Der Klick auf einen Balken bucht sie dorthin samt Abschnitts-Löhnen. Solange
  Punkte warten, ist jeder Wurf und der Boss-Ruf gesperrt. Ist nur ein Balken offen, bekommt er sie ohne Klick.
- **Bosskampf**: NEHMEN → Boss wählen → erst dann wird mit SEINER Kondition gebucht und gezählt, denn sie ändert den Wert. Jeder
  Boss-Balken zeigt vorher seinen Wert. Steht nur noch einer, entfällt der Klick.
- Parität und Drossel gelten nur beim Werten für diesen Boss, nie in Erkennung, Auswahl oder Fumble-Prüfung davor.
- Sind alle drei Balken voll, bleibt nur der Boss-Ruf.

### Kern
- `Stage` (`core/stage.gd`, `RefCounted`, ohne `GameRun`): Ziel, Punkte und Löhne je Balken, die drei Bosse mit Kondition und Lohn,
  Phase (`BARS`, `FIGHT`, `WON`, `LOST`), `preview(i, points)` und `assign(i, points)` mit demselben Beleg, `can_call`, `call_bosses`,
  `lost_reason(hands_left)`, `conclude(hands_left)` (Sieg oder Niederlage).
- `GameRun` hält `stage`, `stage_number`, die Einsätze je Block (`USES_PER_BLOCK` 2), `chosen_block`, `pending_points` und bucht
  Zuteilung, Ruf, Sieg und Niederlage. Views lesen allein `stage_state()` (reine Werte).
- Prägungen: `pressed_blocks` nennt die Blöcke, die in diesem Besuch schon geprägt sind; `begin_stage` leert die Liste.
- Schalter `SideBet.ENABLED` und `ExpansionRig.ENABLED` sind `static var` und stehen auf `false`; Tests des Geparkten schalten sie für sich ein.
- Tot und gelöscht: Blind-Wachstum, `LEG_ROUNDS`, `postpone_boss`, Deals, Hebel, `round_income`, `swap_blocks`, Boss-Angebot.

### Takt der Wirkungen
- `GameRun.first_hand()` (je Phase neu), `last_use()` und `block_mark(…)` sind die EINEN Quellen; `RoundEngine` und `scene_root` reichen
  sie als `CTX_FIRST_HAND`, `CTX_LAST_USE` und `CTX_BLOCK_…` weiter.
- Unter den Abschnitten steht nur der Name des Stücks in seiner Seltenheitsfarbe; den vollen Lohn nennt der Hub beim Zeigen.
