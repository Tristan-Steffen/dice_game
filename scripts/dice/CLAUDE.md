# scripts/dice/ — der physische Würfel

Alles am Würfel selbst: Körper, Seiten, Physik der Grube, der Vorrat und das Aufklappen auf der Prägebank. Daten kommen aus `DieDefinition` (data/); dieser Ordner kennt weder `ui/` noch die Orte auf dem Tisch — Lagen gibt `scene_root`.

## Klassen
- **`DieBuilder`** baut den ganzen Würfel im Code (keine `.tscn`), **`DieFaceDisplay`** hält seine sechs Seiten, Kanten und die Lichtlache. `set_dimmed` legt den Schleier auf einen Würfel, der am gezeigten Balken nicht zählt (für die Reihe `DiceController.set_dimmed(slots)`, idempotent; eine neue Hand löst ihn).
- **`DiceController`**: Physik der sechs Wurf-Plätze (Werfen, Halten, Ruheerkennung). Die Physik meldet nur, welche physische Seite oben liegt; den Wert sagt die `DieDefinition` des Platzes.
- **`DiceTrayView`**: der Vorrat. **`DieBloom`**: der aufklappbare Würfel. **`StasisEmitter`**: Puck und Kraftfeld-Säule.
- **`FloatingDie`**: `build_ghost(def)` baut den physiklosen Schau-Würfel (fliegender Würfel, Hausbank).
- **`DiceAudio`**: Aufprall-, Roll- und Ruhetöne.

## Die Ziffer
- **Die ZAHL gewinnt**: das `Label3D` liegt vor dem Material (`LABEL_LIFT`), schreibt mit `ALPHA_CUT_OPAQUE_PREPASS` Tiefe und schneidet mit seinem schwarzen Saum (`LABEL_OUTLINE_*`, `LABEL_ALPHA_SCISSOR`) jede Linie dahinter weg. Es schneidet der Prepass, nicht die Breite des Saums.
- `DIGIT_SHARE` trägt `LABEL_PIXEL_SIZE` und `LABEL_FIT_EXTENT` gemeinsam, sonst schrumpfen ein- und dreistellige Zahlen verschieden. Schrift ist überall `NUMBER_FONT`, auch im 2D-Netz; geschrieben wird über `write_value`.
- `effects_muted` schweigt Essenz-Funken und Lichtlache (der Vorrat unter dem Raster), nicht Körper und Ziffern.

## Material und Stufe
- **Die Stufe ist eine ZAHL von Terrassen** (Plan `docs/plan_material_stufen.md` 3.4): jede mit eigener FORM: Stufe 1 flaches Quadrat, Stufe 2 ein Achteck darauf, Stufe 3 ein Kreis auf dem dunkler gelegten Achteck (`under`); auf Distanz liest die Form, nicht der Ring. Maße und Formen allein aus `DieMaterial` (`INLAY_GAP`, `TERRACE_EDGES`, `TERRACE_SIDES`, `terrace_outline`), 3D wie 2D. Jede Terrasse trägt die Oberfläche IHRER Stufe; **nur die Stufe 3 bewegt sich** (Kreis, glühender Saum mit kreisenden Funken und Schein aufs Achteck: `medal_light`, Farbe `aura`, über 1 für den Bloom; hinter der Ziffer bleibt der Kreis dunkler), Stufe 1 und 2 stehen immer still. Keine Zier, keine Rahmen, keine Ecken.
- EIN deckender Shader für alle Material-Seiten, `die_material_face.gdshader` (auch Glas deckt): dunkle Fuge zur Würfelkante, Schlagschatten außen und Grat innen je Terrasse (auf Distanz nie unter einem Pixel), je Material ein Oberflächen-Programm (`look` = Index in `DieMaterial.LOOKS`). Die bewegte Oberfläche läuft nur im Zweig `tier == 3`, Saum und Schein nur ab `level >= 3`, und schleift über `LOOP`. Farben, Glanz, Eigenlicht und Rauheit je Stufe stehen in `DieMaterial`; `DieFaceDisplay.write_inlay` schreibt sie samt `body_tint` und Phase je Würfel. `_dress_face` hängt je Seite Einlage oder blanke Oberfläche; eine blanke Seite bleibt schwarzes Glas.
- Sichtprobe `tools/godot_material_levels_probe.gd` (alle sieben × drei Stufen, nah, fern und eine 2-s-Schleife); danach die gebackenen Seiten der Auskunft neu backen (`tools/godot_face_material_probe.gd`, dann `--import`).

## Der Vorrat (`DiceTrayView`)
- Fünf Reihen zu sechs (`rows` × `columns`, `GameRun.BLOCK_SEATS`), je Reihe ein Block; die über `BLOCK_COUNT` bleiben leer und nehmen keinen Klick.
- Er SITZT in der Fassung des Ladestreifens (`scripts/table/CLAUDE.md`) und setzt seinen Inhalt bei jeder Änderung komplett neu: `fill(defs)` mit `null` als LÜCKE. Was auf der Prägebank liegt (der Bank-Block, sechs Würfel), ist eine Lücke (`seat_shows`).
- `slot_offset`/`field_offset`/`slot_home_position` sind die EINE Rasterrechnung, auch über das Raster hinaus (dort sitzen die Ablage-Reihen); `rest_height()` ist die EINE Ruhehöhe.
- `slot_riding`: die Hebebühne führt den Platz, der Sitz-Takt schweigt (geschrieben von `scene_root`). Hub und Versatz je Platz über `set_slot_lift`/`set_slot_slide`, `seat_now(i)` setzt sofort.
- Je Platz steht ein ungebauter `StasisEmitter` nur als Ort für Welle und Spiegelung.

## Der aufklappbare Würfel (`DieBloom`)
Plan `docs/plan_wuerfel_abwicklung.md`, Brett `docs/plan_block_brett.md`, Test `test/integration/test_die_bloom.gd`.
- Sechs Platten an Scharnieren nach `DieNet.LAYOUT`: geschlossener Würfel → flaches Kreuz → SPALTE des Bretts (Reihe r = Seite `DieNet.LINE[r]`). Die Pose ist eine REINE Funktion zweier Anteile (`share`, `line_share`); die Spalte gibt es nur bei ganz offenem Kreuz, `close` geht den Weg zurück.
- `open`/`close` schreiben den Endzustand zuerst, `settle(to_open)` ist der harte Weg, `close_time` die wahre Dauer samt Spalte. `is_open()` heißt Kreuz UND Spalte.
- `cell_center`, `socket_offset` und `orb_position` folgen der Spalte; die Essenz schwebt über dem Kreuz als Kugel und taucht in der Spalte eine Zelle über Reihe 0 in die Ampulle der Bank (`orb_shown` dann falsch). `pour` läßt eine neue Essenz durch die Kantenrahmen laufen.
- Je Platte `set_plate_lift`, `set_plate_rim`, `reset_plate`, `strike` (der Schlag beim Prägen).
