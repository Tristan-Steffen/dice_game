# Das LABOR — was es konnte (ausgebaut am 2026-12-08)

Das Labor stand vom 2026-11-26 bis zum 2026-12-08 unter dem Schwarzmarkt. Es wurde im Spiel
praktisch nie benutzt und ist samt Körper, Fenster, Station und Buchung ausgebaut. Diese Seite
hält fest, WAS es konnte — nicht, wie es gebaut war. Der alte Bauplan liegt in
`docs/archive/plan_labor.md`, der Code in der Git-Geschichte vor diesem Datum.

## Rahmen

- Es öffnete nach der ERSTEN bestandenen Boss-Runde.
- Es trug immer EINE von vier Stationen. Nach jedem abgeholten Auftrag würfelte es eine
  ANDERE (nie dieselbe zweimal hintereinander).
- EIN Auftrag zur Zeit: Einsatz wählen, START, der GLÜCKSWÜRFEL würfelt.
  Wartezeit = 6 − Augen Runden; eine 6 war sofort fertig. Je Rundenwechsel eine Runde weniger.
- Preis: der erste Auftrag des Laufs frei, danach 1, 2, 3 … Energie (= Zahl der bisher
  gestarteten Aufträge), gezahlt beim START.
- Fertig hieß: das Ergebnis wartet, bis es abgeholt ist.
- Der Einsatz war während der Wartezeit GESPERRT, nicht entfernt — das war der Preis.

## Die vier Stationen

| Station | Einsatz | Während der Wartezeit | Ergebnis |
|---|---|---|---|
| SEELEN-TRANSFER | zwei Vorrats-Würfel: Quelle (mit Seele) und Ziel (mit anderer oder ohne Seele) | beide fehlen, ihre Sitze bleiben leer, ihr Block spielt mit weniger Würfeln | das Ziel trägt die Seele der Quelle (überschreibend), die Quelle behält ihre |
| CHARM-KOPIERER | ein eigener Charm | er wirkt nicht, sein Projektor bleibt belegt und dunkel; nicht verkäuflich, nicht verschiebbar | das Original wirkt wieder, dazu eine KOPIE — sie braucht einen freien Projektor, sonst wartet sie |
| MODUL-KOPIERER | ein gestecktes Modul | es wirkt nicht, sein Steckplatz bleibt belegt; nicht umsteckbar, nicht verdrängbar | das Original wirkt wieder, die Kopie geht in den Einbau wie ein Wett-Modul |
| KARTEN-PRESSE | 2 bis 6 Karten aus dem Magazin | sie sind fort | EINE verdichtete Karte (Sonderbestand, größenlos, stahlblau) |

### Die VERDICHTUNG (Karten-Presse)

- Faktoren und Zahlen der Netze ADDIEREN je Seite (×4 + ×4 = ×8), die Reihenfolge ist
  gleichgültig; die Zelle liest danach als Rechnung („4x+9“).
- Kein Futter: Operatoren, Pointer, Katalysatoren und schon verdichtete Karten.
- Das Ergebnis war schon während des Auftrags als Netz zu sehen.
- Die verdichtete Karte prägt wie jede andere auf einen Würfel.
- Der Rechenkern lebt weiter: `SeriesResolver.compress`/`compressible`, `Pack.compressed_card`,
  `Pack.is_compressed()` (Test `test/unit/test_compression.gd`). Seit dem Ausbau erzeugt nichts
  im Spiel mehr eine verdichtete Karte.

## Was ein Nachfolger bedenken muß

- Seelen-Transfer und die Kopierer waren die einzigen Wege, eine Seele zu versetzen bzw. einen
  Charm oder ein Modul zu verdoppeln.
- Die Wartezeit über Runden war die einzige Mechanik des Spiels, die über Runden hinweg lief;
  sie brauchte Sonderfälle an vielen Stellen (leerer Pool-Sitz, Block mit fünf Würfeln,
  dunkler Projektor, stillgelegtes Modul).
- Gewählt wurde am Ort des Einsatzes (Vorrat, Projektoren, Kombinationen, Magazin), gestartet
  und abgeholt am Labor selbst.
