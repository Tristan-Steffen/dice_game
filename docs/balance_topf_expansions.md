# Eichung: Topf, Expansions, Boss auf Ansage (2026-12-18)

Messung mit dem Simulator (`tools/sim`), Regeln aus `docs/plan_apparate_und_topf.md`. Rohdaten außerhalb des Repos:
`E:/Generated Images/Fumble/balance_sim/topf/*.jsonl`; Auswertung `python tools/sim/report.py --text <datei>`.

## Aufbau

- Bot `gierig`: Hand per Stichprobe (12 Neuwürfe), ein Fumble kostet in seiner Rechnung zusätzlich halbe Rundenpunkte
  und den Topf (`risk`, `pot_scale`); kauft Charms nach Schätzung, dann den seltensten Patch, dann Pakete; Schwarzmarkt:
  legendärer Charm, Projektor, Modul, Seelen-Paket, Sonder-Karte/Powerbank am vollen Speicher; Münzen in die erste
  brauchbare Station. Politik per `--policy`: `take=always|never|factor|crystals` samt `take_at` (Topf, Abschnitt unten),
  `postpone=never|once|smart`. Vorgabe: Topf siehe unten, `postpone=never`, Expansion-Vorzug
  overflow/hot_swap/prognose/rollback/shader/bootloader/runtime/recursion/backup.
- Bot `zufall`: jede Frage gleichverteilt; Absturz-Test mit `--grant-cycle` (Expansions ab Start) und `--grant-patches`.
- Je Messung Seeds 1–90 (Expansions je 1–60), Höchstrunde 40. Ein Lauf dauert 2,5–6 s.
- Orientierung alte Kurve (HEAD~5, `docs/plan_balance_simulator.md`): `gierig` erreichte im Mittel Runde 16 von 30,
  Runde 6 (Boss 1) zu 75 %, Runde 12 zu 60 %; die Bosse waren schon dort die Wand.

## Absturz- und Invarianten-Test

| Lauf | n | Fehler |
|---|---|---|
| zufall, je Lauf eine Expansion (alle 9 reihum), 5 Zufalls-Patches samt Firmware | 300 | 0 |
| zufall, drei Expansions, 14 Zufalls-Patches (volle Plätze, Verdrängen) | 400 | 0 |
| gierig, alle Messungen unten (rund 1.700 Läufe, 9 Expansions erzwungen) | ~1.700 | 0 |

Geprüft nach jedem Schritt: Geld ≥ −Schuldenrahmen, Energie in 0..Deckel, Charms ≤ Projektoren, Vorrat 30, Kristalle ≥ 0
und Faktor in ×1..×3, keine offene Topf-Entscheidung im Laden, ≤ `ExpansionRig.MAX_OWNED` Expansions, je ≤ 5 Plätze und ≤ 1
Firmware; nach jedem Fumble: kein voller Balken verloren, Faktor um `fumble_keep_loss` gesenkt (außer Schornsteinfeger);
nach jeder geschafften Runde genau eine Topf-Entscheidung. Kein Fund, also kein Spielfehler zu beheben.

## Eichrunden (gierig, nie aufschieben)

| Runde | Änderung | Boss 1 | gewonnen | Blind verfehlt | Fumble/Hand |
|---|---|---|---|---|---|
| 0 | Ausgangslage | 67 % | 20 % | 0,7 % | 10,6 % |
| 1 | Topf-Preise (unten) | 65 % | 12 % | 0,5 % | 12,0 % |
| 2 | Topf-Chancen | 60 % | 13 % | 0,5 % | 10,7 % |
| 3 | Bot: Standardprotokoll-Kniff zurück | 68 % | 21 % | 0,4 % | 11,1 % |
| 4 | Patch-Preise +25 % | 68 % | 17 % | 0,3 % | 11,7 % |
| 5 | Bot: `cash=always`, gute Expansion-Wahl | 78 % | **40 %** | 0,2 % | 14,9 % |
| 6 | BASE_GOAL 200, Blind-Rate ab 15 % | 70 % | 23 % | 0,7 % | 13,9 % |
| 7 | zwei Expansions, Boss 3 ein Patch ab Selten, Patch-Feld EIN Platz | 70 % | 21 % | 0,7 % | 14,1 % |

Stand nach Runde 7 (Seeds 1–90, `anpassung_2026-12-18/regeln/sim/runs_gierig.jsonl`): Bosse ≥ 1..5 = 70 / 54 / 37 / 29 / 21 %
(Runde 6: 70 / 57 / 42 / 30 / 23 %), Bosse Ø 2,11; Fumble in Boss-Runden 29 %; Balken Ø 4,3 je normaler Runde; Schwarzmarkt
0,7 Käufe je Etappe; Patches 9,2 je Lauf (vorher 9,8). Der Sieg bleibt im Ziel 10–25 %: Blind-Zahlen unverändert.

## Geänderte Zahlen

| Konstante | alt → neu | Grund |
|---|---|---|
| `Pot.DRAW_CHANCE` (je Kristall) | 50/28/20/2 (Geld/Energie/Ware/Münze) | Wunsch des Spielers: gemischte Einzahlung, leicht zu Geld hin, etwa jeder fünfzigste eine Münze; ersetzt `WARE_CHANCE` (Sorte je Einzahlung) |
| `Patch.PRICES` | 8/11/15/21/30 → 10/14/19/26/38 | späte Macht: 10+ Patches je Lauf, Sieg zu leicht |
| `Patch.FIRMWARE_PRICE` | 50 → 60 | mit den Patches |
| `GameRun.BASE_GOAL` | 225 → 200 | hält den Blind vor Boss 1 (388 → 390) bei steilerer Rate |
| `GameRun.BLIND_GROWTH_BASE` | 0,10 → 0,15 | starker Grund: mit guter Expansion-Wahl gewann der Bot 40 %; Boss-Punkte/Ziel stiegen von 1,2 (Boss 1) auf 3,4 (Boss 4) |

Blind vor Boss 1..5 jetzt rund 390 / 875 / 1.960 / 4.400 / 9.860 (alt 388 / 736 / 1.397 / 2.652 / 5.032).
Die Topf-Zahlen stehen im Abschnitt „Der Topf“.

## Der Topf (Kristalle, `docs/plan_topf_kristalle.md`)

Regeln vom Spieler (nicht geeicht): Einzahlung `aufrunden(2…5 × n × Faktor)`, jeder Kristall zieht seine Sorte selbst
(`Pot.DRAW_CHANCE` Geld 50 · Energie 28 · Ware 20 · Münze 2 %; eine „Münze“ ist eine ganze Stations-Münze ohne Preis), Faktor
+0,5 je stehen gelassener Runde bis ×3, Fumble halbiert jede Sorte und senkt den Faktor um 1,0 (Münzen bleiben), Entscheidung
nur am Rundenende. Geeicht werden nur `Pot.PRICE` ($1 2 · ⚡ 4 · Ware 12 Kristalle) und die `[V]`-Patches.

**Stand mit gemischter Einzahlung** (gierig, `take=always`, Seeds 1–90, Rohdaten
`E:/Generated Images/Fumble/balance_sim/topf_mix/runs_immer.jsonl`): Boss 1 61 %, gewonnen 20 %, Bosse Ø 1,91, Balken Ø 4,19,
Fumble/Hand 12,0 %. Je Runde fallen 17,6 Geld-, 9,6 Energie-, 6,9 Waren-Kristalle und 0,7 Münzen (Anteile 51/28/20/2 %).
Der Topf bringt je Runde $8,1 als Geld-Stücke, mit Energie-Überlauf $11,6 Geld gesamt; je 20 Runden ⚡ 42,4, **Münzen 14,0**,
Waren 8,2. Gegen die Einzahlung EINER Sorte (letzte Zeile „immer, `pot_scale` 80“ unten: $11,5, ⚡ 19,2, Münzen 2,3, Waren 2,8)
also gleich viel Geld, doppelt so viel Energie, dreimal so viel Ware und sechsmal so viele Münzen: jeder Lauf sieht jetzt in
fast jeder zweiten Runde eine Münze. Boss 1 fiel um 5 Punkte, der Sieg blieb im Ziel. Hebel, falls die Münzen zu häufig sind:
`DRAW_CHANCE[COIN]` 2 → 0,5 (ganzzahlig: Gewichte ×4, Münze 1 von 200) trifft wieder rund 3,5 je 20 Runden; die Ware über
`DRAW_CHANCE[WARE_GOODS]` oder `PRICE[WARE_GOODS]`.

Die Eichrunden der Einzahlung EINER Sorte (`Pot.PRICE` damals mit Münze 16; Rohdaten
`E:/Generated Images/Fumble/balance_sim/kristalle/r<n>/runs_<politik>.jsonl`, Seeds 1–90):

| Runde | Änderung | Politik | Boss 1 | gewonnen | Bosse Ø | Balken Ø | Topf $/Runde | ⚡/20 R. | Münzen/20 R. | Waren/20 R. | Nehmen |
|---|---|---|---|---|---|---|---|---|---|---|---|
| 0 | Preise $1 = 2, ⚡ 4, Münze 16, Ware 16 | immer | 74 % | 22 % | 2,31 | 4,22 | 11,4 | 20,6 | 2,5 | 1,5 | 100 % |
| 0 | | ab Faktor 2 | 50 % | 8 % | 1,31 | 3,77 | 10,5 | 17,7 | 3,4 | 2,1 | 21 % |
| 1 | Bot: Boss-Runde ohne Topf-Kosten | immer | 76 % | 24 % | 2,46 | 4,22 | 11,6 | 19,3 | 2,5 | 1,5 | 100 % |
| 1 | | ab Faktor 1,5 | 58 % | 14 % | 1,63 | 3,99 | 11,0 | 20,3 | 2,9 | 2,5 | 38 % |
| 1 | | ab Faktor 2 | 53 % | 13 % | 1,48 | 3,75 | 10,5 | 19,1 | 3,2 | 2,0 | 21 % |
| 1 | | ab Faktor 3 | 48 % | 7 % | 1,23 | 3,68 | 9,2 | 17,8 | 2,4 | 2,2 | 8 % |
| 1 | | ab 60 Kristallen | 53 % | 18 % | 1,66 | 3,97 | 11,4 | 21,3 | 2,7 | 2,3 | 44 % |
| 1 | | nie | 48 % | 8 % | 1,09 | 3,54 | 0 | 0 | 0 | 0 | 0 % |
| 2 | Ware 16 → 12 Kristalle | immer | 73 % | 22 % | 2,34 | 4,18 | 11,4 | 18,8 | 2,5 | 2,6 | 100 % |
| 2 | Bot `pot_scale` 20 → 80 (Topf leichter gewichtet) | ab Faktor 1,5 | 60 % | 19 % | 1,81 | 4,07 | 10,9 | 20,0 | 2,5 | 3,3 | 36 % |
| 2 | | ab Faktor 2 | 63 % | 13 % | 1,70 | 3,88 | 9,7 | 15,5 | 3,2 | 3,4 | 18 % |
| 2 | | ab 60 Kristallen | 60 % | 12 % | 1,68 | 4,07 | 11,4 | 20,1 | 2,7 | 3,5 | 42 % |
| 3 | Bot: bis Boss k immer nehmen (`keep_from`), `pot_scale` 80 | ab Boss 1, ab Faktor 2 | 66 % | 18 % | 2,02 | 4,30 | 12,5 | 24,5 | 3,3 | 3,9 | 45 % |
| 3 | | ab Boss 2, ab Faktor 2 | 66 % | 12 % | 1,93 | 4,19 | 11,1 | 20,0 | 2,5 | 3,1 | 65 % |
| 3 | | ab Boss 2, ab Faktor 3 | 66 % | 16 % | 1,90 | 4,19 | 11,2 | 19,6 | 2,8 | 3,4 | 61 % |
| 4 | Vergleichslauf zu Runde 3 (gleich bis Boss 1) | immer, `pot_scale` 80 | 66 % | 21 % | 2,10 | 4,25 | 11,5 | 19,2 | 2,3 | 2,8 | 100 % |
| 4 | Backup erzwungen | immer | 66 % | 8 % | 1,57 | 3,99 | 11,1 | 19,1 | 2,5 | 3,0 | 100 % |
| 4 | Backup erzwungen | ab Faktor 2 | 63 % | 4 % | 1,31 | 3,69 | 11,6 | 19,5 | 2,9 | 3,4 | 23 % |

- Runde 0: der Bot rechnete die Kristalle auch in der Boss-Runde als Fumble-Kosten und spielte dort zu vorsichtig; seit Runde 1
  zählt in der Boss-Runde nur der Sieg (`sim_bot_gierig.after_throw`).
- Runde 1: Stehenlassen bringt über den Lauf kaum weniger Geld (ab Faktor 2: $10,5 statt $11,6 je Runde, dazu mehr Münzen und
  Waren), kostet aber Boss 1 (53 statt 76 %). Zwei Gründe: das Geld kommt später (die ersten Läden bleiben leer), und der Bot
  wirft mit vollem Topf vorsichtiger (Balken 3,75 statt 4,22, Fumble/Hand 9,4 statt 12,2 %). „Nie“ zerstört die Hälfte aller
  Kristalle und ist der Boden.
- Runde 2: Ware zu 12 Kristallen bringt 2,6 Stücke je 20 Runden (Plan-Modell rund 3). Weniger Topf-Angst im Bot hebt das
  Stehenlassen (ab Faktor 2: Boss 1 53 → 63 %), schlägt „immer“ aber nicht.
- Runde 3: die drei `keep_from`-Läufe sind bis Boss 1 gleich (66 %). Wer schon nach Boss 1 stehen läßt, kommt am weitesten
  (Bosse Ø 2,02 gegen 1,93/1,90) und nimmt das meiste Topf-Einkommen mit ($12,5, ⚡24,5, 3,3 Münzen, 3,9 Waren je 20 Runden):
  spät, wenn die Einzahlungen groß sind, lohnt das Stehenlassen.
- Runde 4, gepaart mit Runde 3 (59 Seeds schlagen Boss 1 in beiden): „ab Boss 1 stehen lassen bis Faktor 2“ kommt in 21 Seeds
  weiter als „immer nehmen“, in 25 weniger weit, gewonnen 16 gegen 19. „Ab Boss 2“: 11 besser, 22 schlechter. Backup (erzwungen)
  schlägt nach Boss 1 im Schnitt 2,39 Bosse bei „immer“ (vorher 2,24), 2,07 bei „ab Faktor 2“.

**Urteil.** „Immer nehmen“ bleibt für den Bot die beste Politik, aber nicht mehr mit Abstand: spät im Lauf ist Stehenlassen
in gut einem Drittel der Läufe besser (21 von 59), früh nie (jede Politik, die vor Boss 1 stehen läßt, verliert dort 10–25
Punkte). „Nie nehmen“ ist mit 48 % Boss 1 der Boden. Ziele: Boss 1 73–76 % (Ziel 70), Sieg 22–24 % (Ziel 10–25), Münzen 2,5 je
20 Runden (Ziel 2–3) getroffen; das Topf-Geld liegt mit $11–12 je Runde unter den angepeilten $16. Mit ganzzahligen Preisen
wäre der nächste Schritt $1 = 1 Kristall (rund $23); die Raten treffen schon, darum blieb es bei 2.

**Hebel**, wenn Stehenlassen öfter gewinnen soll (alle nicht angefaßt, es sind Regeln des Spielers): `Pot.KEEP_GAIN` 0,5 → 0,75
(stehen lassen zahlt sich schneller aus), ein kleinerer Kristall-Verlust je Fumble (`ExpansionRig.FUMBLE_POT_LOSS` 0,5 → 0,35)
oder ein Faktor-Verlust von 0,5 statt 1,0 (`FUMBLE_KEEP_LOSS` 2 → 1). Der Bot wiegt den Topf grob (`pot_scale`); mit 80 statt 20
holte „ab Faktor 2“ 10 Punkte Boss 1 auf, ein Mensch, der den Topf richtig wiegt, liegt eher näher an „immer“.

**Patches** (`[V]`, geschätzt, nur über Backup erzwungen gemessen): Inkrement 5/10/15/20/30 %, Snapshot 5/10/15/20/30 %,
Freigabe 0,5/1/1,5/2,5/3,5 Mult je halbem Faktor-Schritt, Live-System `Patch.LIVE_PER_CRYSTAL` 1 % je Kristall; Redundanz,
Archiv und Wartungsvertrag behielten ihre Zahlen. Backup bleibt die schwächste Expansion (siehe Tabelle unten), weil der Bot
nimmt und der Topf darum klein ist.

## Expansions als erste Wahl erzwungen (Stand Runde 4, Seeds 1–60; 45 Läufe schlugen Boss 1)

| Expansion | Bosse Ø (ab Boss 1) | Boss ≥ 3 | gewonnen |
|---|---|---|---|
| Overflow | 3,80 | 80 % | 44 % |
| Hot-Swap | 3,42 | 60 % | 49 % |
| Prognose | 3,31 | 69 % | 33 % |
| Rollback | 3,16 | 60 % | 31 % |
| Shader | 3,09 | 60 % | 36 % |
| Bootloader | 2,58 | 44 % | 20 % |
| Runtime | 2,58 | 44 % | 22 % |
| Recursion | 2,27 | 40 % | 11 % |
| Backup | 2,24 | 33 % | 13 % |

Median 3,09 Bosse bzw. 31 % Sieg: keine liegt über dem Doppelten, keine ist wertlos (Backup und Recursion schlagen im
Schnitt noch über zwei Bosse). Nichts an den Patch-Tabellen geändert.

## Boss-Konditionen (Runde 6, verloren je Versuch)

All in 62 % · Standardprotokoll 38 % · Gleichgewicht 22 % · Schieflage 18 % · Hohe Erwartungen 14 % · Strafgebühr 7 % ·
Allrounder 6 %.

## Offene Verdachte

- **All in** ist die Wand (eine Hand muß 250 % des Blinds bringen), **Hohe Erwartungen** (500 %) dagegen leicht, weil der
  Bot ohnehin fünf Balken schafft. Beides sind Regeln, keine Eichzahlen; vielleicht All in auf 150 % senken.
- **Normale Runden sind zu leicht**: 4,3 von 5 Balken im Schnitt, Blind verfehlt unter 1 %. Die Bosse sind die einzige Hürde
  (so gewollt), aber die Balken 4 und 5 zahlen fast immer.
- Sieg 21 % liegt knapp über dem Ziel 10–20 % (n = 90, ±9 %); Menschen sind stärker als der Bot, also eher noch zu leicht.
- Overflow ist für einen Bot, der bis zum Rahmen kauft, die stärkste Wahl (Schulden ohne Zins, 20 % Erlaß je Runde).
- Die Expansion-Tabelle stammt aus Runde 4 (alte Blind-Kurve, alter Topf); die Rangfolge sollte halten.
