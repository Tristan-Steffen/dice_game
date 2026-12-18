# Eichung: Topf, Expansions, Boss auf Ansage (2026-12-18)

Messung mit dem Simulator (`tools/sim`), Regeln aus `docs/plan_apparate_und_topf.md`. Rohdaten außerhalb des Repos:
`E:/Generated Images/Fumble/balance_sim/topf/*.jsonl`; Auswertung `python tools/sim/report.py --text <datei>`.

## Aufbau

- Bot `gierig`: Hand per Stichprobe (12 Neuwürfe), ein Fumble kostet in seiner Rechnung zusätzlich halbe Rundenpunkte
  und den Topf (`risk`, `pot_scale`); kauft Charms nach Schätzung, dann den seltensten Patch, dann Pakete; Schwarzmarkt:
  legendärer Charm, Projektor, Modul, Seelen-Paket, Sonder-Karte/Powerbank am vollen Speicher; Münzen in die erste
  brauchbare Station. Politik per `--policy`: `cash=always|threshold|never`, `postpone=never|once|smart`.
  Vorgabe nach der Messung: `cash=always`, `postpone=never`, Expansion-Vorzug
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

Geprüft nach jedem Schritt: Geld ≥ −Schuldenrahmen, Energie in 0..Deckel, Charms ≤ Projektoren, Vorrat 30, Topf und
Reihe gültig, ≤ 3 Expansions, je ≤ 5 Plätze und ≤ 1 Firmware; nach jedem Fumble: kein voller Balken verloren, Topf leer
bzw. halbiert, Reihe auf ×1 (außer Backup/Schornsteinfeger). Kein Fund, also kein Spielfehler zu beheben.

## Eichrunden (gierig, nie aufschieben)

| Runde | Änderung | Boss 1 | gewonnen | Blind verfehlt | Fumble/Hand | Topf $/Runde | ⚡/20 R. | Münzen/20 R. | Ziehungen Geld |
|---|---|---|---|---|---|---|---|---|---|
| 0 | Ausgangslage | 67 % | 20 % | 0,7 % | 10,6 % | 29,0 | 37,5 | 9,6 | 71 % |
| 1 | Topf-Preise (unten) | 65 % | 12 % | 0,5 % | 12,0 % | 19,0 | 32,3 | 2,4 | 80 % |
| 2 | Topf-Chancen | 60 % | 13 % | 0,5 % | 10,7 % | 19,5 | 31,8 | 3,0 | 79 % |
| 3 | Bot: Standardprotokoll-Kniff zurück | 68 % | 21 % | 0,4 % | 11,1 % | 20,0 | 35,3 | 2,9 | 78 % |
| 4 | Patch-Preise +25 % | 68 % | 17 % | 0,3 % | 11,7 % | 19,2 | 33,0 | 2,9 | 78 % |
| 5 | Bot: `cash=always`, gute Expansion-Wahl | 78 % | **40 %** | 0,2 % | 14,9 % | 17,2 | 32,1 | 2,5 | 79 % |
| 6 | BASE_GOAL 200, Blind-Rate ab 15 % | 70 % | 23 % | 0,7 % | 13,9 % | 15,9 | 32,6 | 2,3 | 78 % |

Stand nach Runde 6: Bosse ≥ 1..5 = 70 / 57 / 42 / 30 / 23 %, Bosse Ø 2,22; Fumble in Boss-Runden 30 %;
Balken Ø 4,3 je normaler Runde; Schwarzmarkt 0,7 Käufe je Etappe; Patches 9,8 je Lauf.

## Geänderte Zahlen

| Konstante | alt → neu | Grund |
|---|---|---|
| `Pot.MONEY_PER_VALUE` (und `WARE_PRICE[money]`) | 3 → 2 ($ je Wert) | Topf-Geld lag bei $29 je Runde, Ziel 10–20 |
| `Pot.WARE_PRICE[coin]` | 2 → 4 | 9,6 Münzen je 20 Runden, Ziel 2–5 |
| `Pot.WARE_PRICE[goods]` | 2 → 4 | 8,6 Stempel/Module je 20 Runden, Plan-Modell rund 3 |
| `Pot.WARE_CHANCE` | 68/13/11/8 → 69/13/10/8 | Geld-Anteil der Ziehungen nahe 75 %; Zwischenstand 73/13/8/6 gab zu wenig Münzen |
| `Patch.PRICES` | 8/11/15/21/30 → 10/14/19/26/38 | späte Macht: 10+ Patches je Lauf, Sieg zu leicht |
| `Patch.FIRMWARE_PRICE` | 50 → 60 | mit den Patches |
| `GameRun.BASE_GOAL` | 225 → 200 | hält den Blind vor Boss 1 (388 → 390) bei steilerer Rate |
| `GameRun.BLIND_GROWTH_BASE` | 0,10 → 0,15 | starker Grund: mit guter Expansion-Wahl gewann der Bot 40 %; Boss-Punkte/Ziel stiegen von 1,2 (Boss 1) auf 3,4 (Boss 4) |

Blind vor Boss 1..5 jetzt rund 390 / 875 / 1.960 / 4.400 / 9.860 (alt 388 / 736 / 1.397 / 2.652 / 5.032).
Energie-Preis und -Chance blieben: die Börse läuft am Deckel 5 über, nicht leer (siehe Verdacht).
Tests auf Konstanten umgestellt: `test_pot.gd`, `test_expansion_catalog.gd`, `test_game_run.gd`, `test_fumble_content.gd`.

## Politik-Vergleiche (Stand Runde 4, Seeds 1–90)

| Politik | Boss 1 | gewonnen | Bosse Ø | Fumble/Hand | Aufschübe/Lauf |
|---|---|---|---|---|---|
| cash=threshold (ab Wert 12), nie aufschieben | 68 % | 17 % | 1,84 | 11,7 % | 0 |
| cash=always | 78 % | 19 % | 2,16 | 13,1 % | 0 |
| cash=never | 59 % | 0 % | 0,89 | 7,4 % | 0 |
| postpone=once (immer einmal), threshold | 71 % | 11 % | 1,72 | 11,7 % | 2,6 |
| postpone=smart (All in immer, sonst nach Ziel), always | 79 % | 23 % | 2,27 | 12,1 % | 0,7 |

- Auszahlen: Stehenlassen lohnt für den Bot nie; jede Hand auszahlen ist am besten. Der Topf verlor bei `threshold` im
  Schnitt 0,9 Wert je Runde an Fumbles.
- Aufschieben ist eine echte Wahl: immer einmal schadet (Blind +30 % je Aufschub), gezielt aufschieben (vor allem
  „All in“) hilft ein wenig. Boss 1 profitiert beim pauschalen Aufschub kaum (68 → 71 %).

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
- **Auszahlen kostet zu wenig**: `cash=always` schlägt jede Schwelle. Die Plan-Rechnung „Stehenlassen etwas besser“
  hält im Spiel nicht. Hebel wäre `ExpansionRig.CASH_COST` (halbe Schritte) — nicht angefaßt, die Snapshot-Patches beziehen
  sich auf den Grundwert 50 %.
- **Backup** ist mit `cash=always` fast wirkungslos (der Topf ist nie groß); seine Stärke hängt am Stehenlassen.
- **Energie** wird zu 30+ ⚡ je 20 Runden eingezahlt (Ziel 10–20), kommt aber nur zu rund 16 an: der Deckel 5 läuft beim
  Auszahlen über und wird zu Geld. Die Käufe (0,7 je Etappe) begrenzt eher das Angebot: verkaufte Fächer füllen sich nur nach
  einem Boss nach. Für 1–2 Käufe je Etappe bräuchte es Nachschub je Runde oder einen größeren Grund-Deckel.
- **Normale Runden sind zu leicht**: 4,3 von 5 Balken im Schnitt, Blind verfehlt unter 1 %. Die Bosse sind die einzige Hürde
  (so gewollt), aber die Balken 4 und 5 zahlen fast immer.
- Sieg 23 % liegt knapp über dem Ziel 10–20 % (n = 90, ±9 %); Menschen sind stärker als der Bot, also eher noch zu leicht.
- Overflow ist für einen Bot, der bis zum Rahmen kauft, die stärkste Wahl (Schulden ohne Zins, 20 % Erlaß je Runde).
- Die Politik-Vergleiche und die Expansion-Tabelle stammen aus Runde 4 (alte Blind-Kurve); die Rangfolge sollte halten.
