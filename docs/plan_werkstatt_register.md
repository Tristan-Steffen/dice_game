# Werkstatt als Register: vier feste Plätze, ein Lager darunter

> Grundriß, Reiter und Kopf des Lagers sind ÜBERHOLT durch `plan_werkstatt_kreuz.md`; die Regeln für Plätze, Ordnung, Halt, Behalten und Verschmelzen gelten weiter.

Der Nutzer will je Prägung eine kleinere Wahl: vier Plätze mit fester Art, und das Lager zeigt nur die Art des offenen Platzes.
Entwurf: `E:/Generated Images/Fumble/werkstatt_vier_plaetze_2027-01-01/1_register.png` und `1b_register_vier_zustaende.png`, die BREITE des Lagers aus `3_auslage.png`.

## Entschieden (Nutzer)
- Vier Plätze je Prägung: ZAHLEN, MATERIAL, ESSENZEN, JOKER. Der Joker nimmt jede Art, der Sonderbestand geht NUR in ihn.
- Die Plätze sind die Reiter des Lagers. Das Lager liegt unter dem Brett und reicht von dessen linker Nummer bis zur rechten Kante der Tasten.
- Lager und Ziffern-Matrix tauschen den Ort: die Matrix steht unter dem Vorrat.
- Der Vorrat behält fünf Reihen.
- Automatisch verschmelzen je Art und für alles, mit wählbarem Halt. Das Beste steht vorn.

## Vorgeschlagen, mit Entwurf 1 angenommen
- Der Verschmelzer mit drei Schlitzen entfällt samt seinem Rechtsklick.
- Das Lager hat keine Obergrenze mehr.
- Halt zu Beginn: Zahlen episch, Material selten, Essenzen aus.

## 1. Regeln (core)
**Plätze.** `GameRun.press_sort(pack)` nennt die Art: Zahl, Material, Essenz oder Sonder (Operator, Faktor, Katalysator, Pointer). Ein Plan ist gültig, wenn höchstens EIN Stempel keinen eigenen Platz hat: Summe aus (Anzahl − 1, mindestens 0) je Zahl, Material, Essenz plus Anzahl Sonder ≤ 1. Sonst `press_plan_error` = `"slots"`. Das hängt nicht an der Position, der Plan bleibt also unverändert; gebucht wird weiter in Planfolge (Reihenfolge des Setzens). Leere Plätze sind erlaubt.
- Die Sim-Bots bauen nur noch gültige Pläne (Auswahl über dieselbe Funktion). Der Simulator wird NICHT gefahren.

**Ordnung.** Je Art: Seltenheit absteigend, Ladungen absteigend, Stärke absteigend (Zahl: Augen × Zellen; Material: Stufe, dann Zellen), dann Inhalt, dann uid. Nach dem Prägen neu ordnen, denn dort sinken Ladungen. Essenzen werden eine eigene Lager-Sorte neben dem Sonderbestand.

**Kein Deckel.** `STORE_CAPACITY`, `store_waiting`, `store_reserved`, `store_free`, `store_full`, `_admit_waiting`, `store_admitted` und die Kaufsperren entfallen samt Texten und Tests. Pfandregal behält seine Obergrenze. `pack_by_uid` bekommt ein Wörterbuch, damit 200 Stempel je Bild nichts kosten.

**Verschmelzen.**
- `merge_stop: Dictionary` im Lauf, je Art eine Seltenheit oder AUS (−1). Erlaubt: ungewöhnlich, selten, episch. Anfang wie oben.
- `merge_plan(sorts) -> {groups, before, after, charges_before, charges_after, merges}`: rein, würfelt nicht.
- `merge_all(sorts, excluded, rng) -> {victims, results, merges}`: bucht atomar, meldet `packs_changed` EINMAL.
- Alles UNTER dem Halt wird zu dritt verschmolzen, von gewöhnlich aufwärts, in Kette; der Halt selbst entsteht, wird aber nie verbraucht. Zwischenstücke gehen in die Kette ein.
- Opfer: die schwächsten je Prägung zuerst (Stärke), dann wenig Ladungen, dann uid.
- Nie Opfer: behaltene (`Pack.kept`), ausgeschlossene uids (Leser, Hand, Flug), Sonderbestand.
- Ergebnis wie bisher: zufällig, Zahl und Material mit EINER Ladung. Gibt der Essenz-Topf nichts her, bleibt die Gruppe liegen.
- Nur solange der Laden offen ist.
- `merge_packs`, `merge_refusal`, `merge_error` entfallen, sobald niemand sie ruft.

## 2. Bedienung (ui)
- Offen ist immer genau ein Reiter. Anfang, Blockwechsel und nach ANWENDEN: ZAHLEN.
- Ein Tipp im Lager steckt in den OFFENEN Platz. Ist er belegt, TAUSCHT er: der alte fliegt heim. Der Joker füllt sich nie von selbst.
- Sobald ein Stempel aufs Brett gesetzt ist, öffnet der nächste leere Platz rechts davon, für den es Ware gibt; gibt es keinen, bleibt der Reiter.
- Klick auf einen Platz öffnet seinen Reiter; steckt dort ein Stempel, wird er wie bisher aktiv. Rechtsklick auf einen vollen Platz wirft aus.
- Der JOKER-Reiter zeigt zuerst SONDER; vier kleine Filter (SONDER, ZAHLEN, MATERIAL, ESSENZEN) wechseln die Art.
- Rechtsklick auf einen Stempel im Lager: BEHALTEN an/aus (goldenes Schloß). Mit einem Stempel in der Hand dreht der Rechtsklick wie bisher.
- Das Mausrad blättert über dem Lager ganze Seiten, auch mit Stempel in der Hand; überall sonst dreht es ihn.
- Kopf des Lagers: Name, fünf Zahlen je Seltenheit (Silber bis Gold), rechts VERSCHMELZEN „bis Episch“ und ALLES VERSCHMELZEN. Klick auf eine der drei Zahlen ungewöhnlich, selten, episch setzt den Halt (goldener Rahmen), ein zweiter Klick schaltet aus. Die Taste schläft, wenn nichts zu tun ist. Der Joker-Reiter zeigt statt dessen seine Filter.
- Zeiger auf einer Verschmelzen-Taste: der Info-Schirm nennt Stempel vorher → nachher je Seltenheit, Ladungen vorher → nachher, „Form und Wert zufällig“, wie viele behalten sind, und bei ALLES, welche Art aus ist. Gibt es nichts zu tun, steht dort warum.

## 3. Grundriß
Angaben in Bildschirm-px bei 1280 × 720, gerechnet wird in den bestehenden Einheiten.
- Links: Vorrat unverändert (fünf Reihen), darunter die Matrix in der Breite des Vorrats, bis zur Unterkante (etwa y 405–711). Sie nimmt dort ihre eigene Teilung; die Verbindung Matrix ⇄ Brett bleibt.
- Mitte: Brett unverändert. Darunter die vier Plätze über die ganze Breite des Lagers (etwa x 560–1084, y 450–505): Namensband in der Farbe der Art mit Anzahl, darunter Fenster und Maul. Der Joker trägt ein helles Band mit vier Farbpunkten. Der offene Platz ist gold umrandet und mit dem Lager verbunden.
- Lager: etwa x 560–1084, y 509–711. Kopf 20 px, Spaltenkopf 12 px, vier Reihen in der HEUTIGEN Platzgröße. Zahlen, Essenzen und Sonder: so viele Spalten, wie in die Breite passen (etwa 11). Material: sieben breite Spalten, je Material eine, mit vollem Namen und Anzahl im Kopf in seiner Farbe, das beste oben.
- Boden und Rahmen des Lagers in der Farbe der offenen Art, getönt.
- Rechts: ANWENDEN, darunter ENDZIFFER in voller Breite (ENTLADEN teilt sich die Zeile nur, wenn `ExpansionRig.ENABLED`), dann der Info-Schirm, unten FERTIG, alles über dem Lager (bis etwa y 444). Der Info-Schirm wird niedriger: Würfel-Auskunft, Seiten-Auskunft und Essenz-Vergleich müssen hinein; was nicht paßt, wird dichter gesetzt, nicht abgeschnitten.

## 4. Körper (table, scene_root)
- Riegel stehen nur für SICHTBARE Plätze (höchstens 44). EINE Auskunft für jeden Flug: `StampStoreView.seat_of(uid) -> {row, col, visible}`. Ist der Platz nicht zu sehen (andere Art, andere Seite), landet und startet der Riegel am Reiter seiner Art und verschwindet dort. Der Zielrahmen einer Wahl liegt ebenso am Reiter.
- Beim Wechsel von Reiter oder Seite fahren die neuen Riegel aus ihren Mäulern (bestehende Bewegung, kurz), der Endzustand steht sofort.
- `setup` baut auch bei gleichem Rechteck neu, wenn sich die Teilung ändert; beide Teilungen (Zahlen, Material) bleiben gebaut und werden umgeschaltet, kein Neubau je Reiterwechsel.
- Verschmelzen: erst gebucht, dann gezeigt. Sichtbare Opfer brennen kurz aus, die Ergebnisse stecken an ihren Plätzen und tragen einen hellen Rahmen, bis der Zeiger sie berührt oder der Laden schließt. Unter 1,5 s, sperrt nichts, `_store_stamps_hard` räumt alles.
- Der Verschmelzer-Körper, `StampMergerView`, `_sync_merger` und Verwandte werden gelöscht.

## 5. Nachziehen
- Lexikon-Texte (Lager, Leser, Verschmelzer, Joker), Fehlertexte, `CLAUDE.md` (Wurzel samt Wörter-Tabelle, core, ui, table), `plan_verschmelzer.md` bekommt oben eine Zeile „überholt durch diesen Plan“.
- Bekannte Falle: `secret_shop_view.gd` nimmt die LETZTEN Listen-Einträge als neue Ware, obwohl die Liste sortiert ist. Neue Ware am uid erkennen.
- Tests: Plätze-Regel (je Art 1 plus Joker, Sonder nur Joker, zwei Sonder ungültig), Ordnung, Halt, Kette (60/30/18/10/2 bis episch gibt 0/2/1/21/2), Opfer-Wahl, behalten, ausgeschlossen, Reiter-Fortschritt, Tausch, Joker-Filter, Blättern, unsichtbare Plätze.

## Offen
- Alle Zahlen sind geschätzt und ungespielt. Reine Zahlen-Läufe werden schwächer (zwei statt vier je Prägung), der Essenz-Platz kann spät nur noch ersetzen.
