> **Überholt durch `plan_ziel_und_seltenheit.md` (2026-12-28):** Becken und Gems sind fort, die Beute liegt über den ganzen Boden; Platine, Einlauf und Abfluß bleiben.

# Der Ringbus: Gems in der Mitte, Beute im Kanal ringsum (2026-12-22)

Entscheidung des Nutzers: Platinen-Schacht statt Filz, davon der Ringbus; nach dem ersten Spielen liegen die Gems
in der Mitte und die gewonnenen Stücke ringsum.

## Warum
- Der Gem-Wert ist die Hauptzahl des Topfs und gehört in die Mitte; gewonnene Stücke liest man einzeln besser als im Haufen.
- Eine Diskette (6,7 × 6,4) paßt in keinen gleich breiten Ring: das Becken ist gedrungen, links und rechts bleibt
  eine Ablage in Disketten-Breite, oben und unten eine schmale Bahn für längs liegende Riegel.
- Feste Fächer passen nicht zu einer Beute aus Karten, Modulen, Geld und Energie in beliebiger Zahl.

## Gebaut
- `PotFloorBody`: Becken, Goldlippe, Kanal, Abfluß im Beckenbett. Gems haben keine Physik: unter EINEM Einlauf türmten
  sie sich, darum rollen sie an ihren gerechneten Platz. Das Bett sinkt, bevor sie über die Lippe quellen.
- `PotLootBody`: Kanal mit Jolt, Geld und Energie als Einzelstücke, Karten immer mit dem Gesicht nach oben.
- Nehmen in Gruppen zu zehn, alles Geld als ein Stück, Module zuletzt, weil sie in der Grube liegen bleiben.
- BEREIT, ANSAGE und BOSS WARTET stehen an der Grube auf dem Rahmen zwischen den Tasten.

## Gemessen (`tools/godot_ringbus_probe.gd`)
20 Karten, 3 Module, 8 Geld- und 3 Energie-Stücke sind 60 Körper: höchstes Stück bei -2,1 (Glas 0, Kanalboden -3,4),
keines durch den Boden gefallen. 40 000 Gem-Wert (5 880 Stück) bleiben im Becken, sein Bett sinkt dabei auf 20,8.

## Offen
- Geld- und Energie-Beträge sowie ihre Gewichte (`PotPrize`) sind geschätzt, nicht gemessen.
