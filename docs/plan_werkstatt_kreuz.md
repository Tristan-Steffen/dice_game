# Werkstatt als Kreuz: vier versenkte Lager um einen erhabenen Platz-Block

Löst Grundriß und Reiter aus `plan_werkstatt_register.md` ab; dessen Regeln für Plätze, Ordnung, Halt, Behalten und Verschmelzen gelten weiter.
Vorbild: `E:/Generated Images/Fumble/werkstatt_kreuz_koerper_2027-01-01/` (`1_ruhe`, `2_plan_fertig`, `3_schraeg`), ein freistehendes Modell, kein Spielbild.

## Entschieden (Nutzer)
- Der ganze untere Teil ist Lager und Wahl, alle vier Sorten sind zugleich offen. Anordnung „Kreuz“: vier Plätze 2 × 2 in der Mitte, jedes Lager außen an seinem Platz.
- Der Teil rechts vom Brett ist so breit wie der Vorrat links. Die Ziffern-Matrix steht direkt am Brett, daneben der Info-Schirm.
- Lager leicht in den Tisch versenkt wie das Lexikon, jedes tief mit seinem Platz verbunden. Der Platz-Block ist ein eigener, erhabener Körper. Brett, Matrix und Info-Schirm bekommen neue Körper.
- Der Vorschlag samt Bildern ist angenommen („implement it like this“), darin auch: Joker erst anklicken, volles Lager dunkel, aber bedienbar.

## 1. Grundriß (Bildschirm-px bei 1280 × 720, Kamera rückt etwa 70 px nach rechts)
- Vorrat und Brett behalten Größe und Zellen. Keine Höhe wächst, sonst schrumpft alle Schrift.
- Gehäuse x 484–1246, y 5–404: Brett, Matrix 842–1040, Info 1049–1239, darunter die Tasten ANWENDEN (breit), ENDZIFFER, FERTIG in EINER Zeile.
- Block x 487–832, y 416–714: vier Viertel zu etwa 167 × 144, Fuge 10. Oben links ZAHLEN, oben rechts MATERIAL, unten links ESSENZEN, unten rechts JOKER.
- Lager links x 70–474 (am Hub-Rahmen vorbei), rechts x 845–1244, je 2 Reihen zu 7 sichtbaren Spalten, Plätze ein Drittel höher als zuerst gebaut. Über Zahlen und Material die Tasten der Auswahl.

## 2. Körper
- **Gruben**: vier feste Plätze in `TableScreen` (12 bis 15, `PERMANENT_PITS`), Wände, Boden und gemalte Schatten wie beim Lexikon: Boden −1,2, Bandfläche −0,8; so bleibt auch ein steckender Riegel unter null und läuft gezogen unter den Tisch. Innen zur Bildmitte bleibt Luft, weil die nahe Wand dort verdeckt.
- **Kerbe**: ein flacher Steg führt von der Grube in den Block; der Platz faßt den ganzen liegenden Riegel. EIN Saum in der Farbe der Sorte läuft um Grube, Kerbe und Platz.
- **Block**: dunkler Lack, helle Fase, gemalter Kontaktschatten; niedriger als das Brett. Außen der Platz, innen je Viertel Zahlen je Seltenheit und VERSCHMELZEN mit Halt, oben das Namensband mit Anzahl. In der Fuge drei Farblinien zum Joker; der Joker zeigt Platin, vier Farbpunkte, „nimmt jede Art“, darunter SONDER und Anzahl. ALLES VERSCHMELZEN ist ein erhabener Riegel in der Kreuzmitte.
- **Brett**: eine Wanne mit Metallkante, darin sechs getrennte Schienen, je Würfel eine, oben die Ampulle; die hellen Linien zwischen den Spalten fallen weg. Blocknummer als Plakette im Rand. Ein geprägter Block: Schienen matt, Kante aus, Nummer grau, Ziffern bleiben lesbar.
- **Matrix**: versenkte Wanne mit kleinen Tasten, Kopf 1–6 auf gleicher Höhe wie am Brett, darunter je Spalte ein Strich in der Farbe des Würfelrahmens. Zeilenteilung sichtbar anders als am Brett. Summenspalte breit genug für „10→12“. Gewonnen grün und voll, verloren leerer Goldrahmen, ab zwei eine Zahl.
- **Info**: erhabener Rahmen, Schirm wie bisher auf dem Display gemalt. Karten für den hohen Schirm neu gesetzt, keine Schrift unter 10 px.
- Nichts kippt, nichts ragt oben aus dem Bild (Anhebung dort höchstens wenige px). Höhen stehen je EINMAL als Konstante; Auswahl per Maus rechnet auf derselben Höhe wie der Körper, auch unter Null.

## 3. Bedienung
- Klick auf einen Stempel: eigener Platz, voll heißt Tausch. Sonderbestand geht immer in den Joker.
- Klick auf den leeren oder vollen JOKER-Platz: er wird SCHARF (goldener Saum, alle Lager hell, die drei Linien leuchten). Der nächste Stempel jeder Art geht hinein, voll heißt Tausch. Scharf endet nach einem Stempel, einem zweiten Klick, Blockwechsel, ANWENDEN. Ein gesteckter Stempel im Joker wird dabei wie bisher auch aktiv.
- Ein Platz ist voll: sein Lager wird dunkler, die Leisten der Seltenheit bleiben hell, jeder Klick geht weiter. Der Zeiger hellt es auf.
- Zeiger auf einem Stempel: sein Zielplatz und die Kerbe leuchten; der Info-Schirm nennt, was heimflöge.
- Reiter, Brücke, Joker-Filter und das automatische Weiterblättern entfallen. Ziehen schiebt das Band eines Lagers, das Rad rückt es um eine Spalte; eine Leiste davor zeigt, wo man steht.
- Rechtsklick wie bisher: auf vollem Platz auswerfen, auf gelagertem Stempel BEHALTEN, sonst drehen.
- Bewegung nur am Stempel. Kein Pulsieren in Ruhe, keine Deckel. Beim Stecken läuft EIN kurzes Licht durch die Kerbe.

- **Band und Auswahl** (Nutzer, nach dem ersten Spielen): größere Karten in zwei statt drei Reihen; ziehen statt blättern; der gewählte Stempel muß sichtbar im Platz liegen; Tasten je Material und je Endziffer. Von uns dazu: ALLE als erste Taste und die 0, sonst wären +10 und +20 nur unter ALLE zu finden.

## 4. Umsetzung in Stufen, jede spielbar
1. Grundriß flach: vier `StampStoreView`/`StampStoreBody` mit fester Sorte, Spalten, Breite und Kopf als Parameter; Klick-Regel, Joker scharf, Rad je Lager, Flüge. Anfassen, was Reiter war, und löschen.
2. Negative Höhe in der Auswahl, vier Gruben, versenkte Pulte.
3. Block mit Plätzen, Kerben, Saum, Linien, ALLES-Riegel.
4. Brett mit Schienen.
5. Gehäuse mit Matrix, Info, Tasten.
6. Texte, Lexikon, `CLAUDE.md` (Wurzel, ui, table), Plan Register oben als überholt vermerkt, Tests, Messung.

## 5. Tests
Ziel je Klick (eigener Platz leer/voll, Joker scharf/nicht, leer/voll, Sonder), Ende von scharf, Sitz auf dem Band, Ziehen, Einrasten, Auswahl, Auswahl auf versenkter und erhabener Höhe trifft den gezeigten Sitz, Lager überlappen weder Hub-Rahmen noch Block, Gehäuse im Bild.

## Offen
- Bildzeit mit etwa 90 sichtbaren Riegeln ist zu messen (GTX 750 Ti), mit und ohne volles Lager.
- Ob der scharfe Joker gefunden wird und dunkle Lager nicht gesperrt wirken, zeigt erst das Spiel.
