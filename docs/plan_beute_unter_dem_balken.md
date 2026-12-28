# Plan: Fünf Blöcke, Beute unter dem Balken, Seiten ohne Abschnitte

Stand 2026-12-28. Ändert `plan_ziel_und_seltenheit.md` (§3 Mitte, Seiten, die $20, „danach“) und die Blockzahl aus `plan_etappe_drei_balken.md`.

**[E]** vom Spieler entschieden · **[V]** Vorschlag, gebaut und offen für Einspruch · **[U]** geschätzte Zahl, ungemessen.

## 1. Regeln
- **[E]** FÜNF Blöcke zu sechs Würfeln, je zwei Einsätze: 30 Würfel, 10 Hände (`BLOCK_COUNT` 5).
- **[E]** `BASE_GOAL` 750: der Druck je Hand bleibt, wie er war. Ein Abschnitt der ersten Etappe ist 250 Punkte.
- **[E]** Arten der Mitte mit Gewicht: Chips 35, Energie 20, Stempel 20, Module 15, Essenzen 10. Wiederholungen sind erlaubt. Eine Art ohne
  Platz fällt aus der Wahl, ihr Gewicht verteilt sich. **[E]** Keine Charms. **[V]** Auch Projektor und Powerbank nicht mehr: sie stehen nicht
  in der Liste, passen nicht unter den Balken, und der Schwarzmarkt führt beide.
- **[E]** Die $20 entfallen. Der LETZTE Abschnitt zahlt ZWEI Stücke seiner Art, jedes für sich gewürfelt (Seltenheit, Inhalt, eigene Doppel).
  **[V]** Beide beginnen weiter bei selten, Module darin in Stufe II.
- **[E]** Die Mitte hat höchstens FÜNF Abschnitte: 3, 4, 5, 5, 5 … Das Ziel eines Durchgangs wächst dann auch nicht mehr, nur die Regeln.
- **[E]** Die Seiten haben KEINE Abschnitte. Menge und Seltenheit steigen nur, wenn der Balken ganz voll ist.
  **[V]** Je vollem Balken links +50 % Doppel-Chance **[U]**; rechts p = (2r + 1) / (2r + 9), r = volle Balken **[U]**: 11, 27, 38, 47, 53 %.
  Das sind die Werte von früher zwei Abschnitten. Der erste Durchgang kostet 2 Abschnittsgrößen (500), jeder weitere eine mehr, ohne Deckel.
- **[E]** „danach“ verschwindet überall (Balken, Hub-Karten, Auskunft). Die nächsten Regeln sieht man erst bei der Wahl.
- Fumble: was unter dem Balken liegt, ist sicher; verloren geht nur, was in der Grube liegt.

## 2. Der Tisch
- **Mitte.** Unter den Abschnitten liegt eine verglaste WANNE (ein Dauer-Loch `PIT_BAR`), darin unter jedem Abschnitt sein Stück als ROHLING:
  echte Größe und Form seiner Art, unbeleuchtet und neutral. Unter dem letzten liegen zwei. Keine Wörter an den Abschnitten; die Auskunft
  im Hub nennt die Art beim Zeigen. Verdientes liegt in der Grube, seine Stelle ist leer.
- **Der Weg.** Ist ein Abschnitt voll, rutscht der Rohling UNTER dem Tisch durch die Vorderwand der Wanne und kommt aus dem Einlauf in die Grube.
  Ein Doppel spaltet sich dabei ab: aus einem Rohling werden zwei, der linke Balken blitzt.
- **Die Enthüllung.** In der Grube steigt der Rohling sichtbar die Treppe der Seltenheit: weiß, blau, violett, gold, je Stufe ein Schlag; er hält,
  wo der Wurf hielt, und verwandelt sich in das Stück. Höhere Stufen lassen sich mehr Zeit. Erst dann stehen Wort und Chancentafel-Blitz da.
- **Regelwahl** an der Mitte: die Wanne ist zu (Loch geschlossen), danach steigen die neuen Rohlinge von unten herauf.
- **Seiten.** Ein durchgehender Balken, darunter Regel-Marken und eine Fußzeile mit dem Stand.
- **BASIS und MULT** stehen oben links und rechts im Hub, Geld, Energie und „Etappe n von 6“ eine Zeile tiefer. Sie gehören zur Heimseite: auf
  anderen Seiten des Hubs sind sie fort.
- **Block-Wähler und Vorrat** haben fünf Reihen.

## 3. Bauvertrag
### `Stage` / `StageRewards` (core)
- Jeder Balken: `units` (Länge in Abschnittsgrößen) und `sections` (zahlende, gemalte Teile). Mitte: `units == sections`, Deckel
  `MAX_SECTIONS := 5`. Seiten: `sections` immer 1, `units` 2, 3, 4 … `goal = goal_of(units)`. `total` zählt volle Teile, an den Seiten also Durchgänge.
- `AMOUNT_STEP := 0.5`; `rise_at(runs)` und `odds_at(runs)` nehmen volle Balken.
- Ein Platz von `kinds` ist `{kind, big, count}`; `count` 1, am letzten 2. `money` entfällt ganz (auch `BIG_MONEY`).
- `StageRewards.KIND_WEIGHTS: Dictionary` (Art -> Gewicht). `roll_pieces` liefert je Grundstück erst das Stück (`extra` false), dann seine Doppel
  (`extra` true), dann das nächste Grundstück. Belege (`pieces`: `{section, item, extra}`) behalten die Form.
- `stage_state()`: je Balken zusätzlich `units`; je Platz `kind`, `label`, `big`, `count`, `paid`, `earned`.
### `StageBarsView` (ui)
- `well_rect() -> Rect2`: die Wanne in Display-Pixeln (Koordinaten des Elternteils wie `frames`), fest nach `place`.
- `well_cells(parts: int) -> Array[Rect2]`: der Platz je Abschnitt darin. `well_open() -> bool`: falsch bei Regelwahl der Mitte und im Laden.
### `TableScreen`
- `PIT_BAR := 8`, in `PERMANENT_PITS`; `set_bar_well(open: bool)` schneidet bzw. schließt das Loch aus `stage_bars.well_rect()`.
### `BarWareBody` (table, neu) und `LootBlank` (table, neu)
- `LootBlank.make(kind: String) -> Node3D` und `LootBlank.tint(node, color, energy)`: Rohling in der EINEN Größe der Art.
- `BarWareBody.setup(rect_world…)`, `seat({open, cells, wares: [{key, kind, count}]}, hard)` ({} = leere Stelle), `send(k) -> float` (Zeit, bis er am
  Einlauf ist), `settle_hard()`.
### `PotLootBody`
- Neue Stücke kommen als Rohling an; `seat`-Zustand zusätzlich `splits: {Schlüssel des Doppels: Schlüssel des Grundstücks}`.
- Signal `revealed(item, at)` nach der Verwandlung (ersetzt `landed`); `static reveal_time(item) -> float` von der Freigabe bis dahin.
- Harter Weg: das fertige Stück liegt da, kein Rohling.

## 4. Bau
Welle 1 gleichzeitig: **A** Regeln (core, Simulator lauffähig, Unit-Tests) · **B** fünf Reihen am Tisch · **C** Balken, Hub, Texte, Lexikon · **D** Rohlinge, Wanne,
Enthüllung als Körper. Welle 2: **D** verdrahtet die Zeremonie in `scene_root`. Dann ein voller Testlauf, Boot, Sichtprüfung.

## 5. Offen
- Alle Zahlen ungespielt. Knöpfe: `AMOUNT_STEP`, die Formel für p, `BASE_GOAL`, die Gewichte.
