# Der Ringbus: Gems im Ring, Beute als Haufen (2026-12-22)

Entscheidung des Nutzers nach drei Entwurfsrunden: Platinen-Schacht statt Filz, davon der Ringbus, davon die
Fassung mit der Beute als HAUFEN in der Mitte und den Gems im Ring, der Ring so breit wie in der anderen Fassung.

## Warum
- Feste Fächer passen nicht zu einer Beute, die Karten, Module, Geld und Energie in beliebiger Zahl sein kann.
- Ein Haufen verträgt zwanzig Karten und einen Berg Chips; der Ring zeigt den Gem-Wert wie ein Füllstand.

## Gebaut
- `PotFloorBody`: Kanal, Goldlippe, Becken, Abfluß. Gems haben keine Physik mehr: unter EINEM Einlauf türmten sie sich
  oben auf, darum rollen sie über den Kanal an ihren Platz. Das Bett sinkt, bevor sie über die Lippe quellen.
- `PotLootBody`: Haufen mit Jolt, Geld und Energie als Einzelstücke, Karten immer mit dem Gesicht nach oben.
- Nehmen in Gruppen zu zehn, alles Geld als ein Stück, Module zuletzt, weil sie in der Grube liegen bleiben.
- BEREIT, ANSAGE und BOSS WARTET stehen an der Grube auf dem Rahmen zwischen den Tasten.

## Gemessen (`tools/godot_ringbus_probe.gd`)
20 Karten, 3 Module, 8 Geld- und 3 Energie-Stücke sind 60 Körper: höchstes Stück bei -4,5 (Glas 0, Lippe -3,4),
keines durch den Boden gefallen, keine Karte auf dem Gesicht. 40 000 Gem-Wert (6 275 Stück) bleiben im Ring.

## Offen
- Versiegelte Pakete und Powerbanks fallen nicht in den Topf.
- Geld- und Energie-Beträge sowie ihre Gewichte (`PotPrize`) sind geschätzt, nicht gemessen.
