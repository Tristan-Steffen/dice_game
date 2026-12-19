# scripts/dice/ — der physische Würfel

Alles am Würfel selbst: Körper, Seiten, Physik der Grube, der Vorrat und das Aufklappen auf der Prägebank. Daten kommen aus `DieDefinition` (data/); dieser Ordner kennt weder `ui/` noch die Orte auf dem Tisch — Lagen gibt `scene_root`.

## Klassen
- **`DieBuilder`** baut den ganzen Würfel im Code (keine `.tscn`), **`DieFaceDisplay`** hält seine sechs Seiten, Kanten, Runen und die Lichtlache.
- **`DiceController`**: Physik der sechs Wurf-Plätze (Werfen, Halten, Ruheerkennung). Die Physik meldet nur, welche physische Seite oben liegt; den Wert sagt die `DieDefinition` des Platzes.
- **`DiceTrayView`**: der Vorrat. **`DieBloom`**: der aufklappbare Würfel. **`StasisEmitter`**: Puck und Kraftfeld-Säule.
- **`FloatingDie`**: `build_ghost(def)` baut den physiklosen Schau-Würfel (fliegender Würfel, Hausbank).
- **`RuneTextures`** backt je Zeichen eine farblose Maske in Seiten-Koordinaten (Datentextur, NICHT `source_color`); Tönung und Platz setzt der Shader. **`DiceAudio`**: Aufprall-, Roll- und Ruhetöne.

## Die Ziffer
- **Die ZAHL gewinnt**: das `Label3D` liegt vor Material und Rune (`LABEL_LIFT`), schreibt mit `ALPHA_CUT_OPAQUE_PREPASS` Tiefe und schneidet mit seinem schwarzen Saum (`LABEL_OUTLINE_*`, `LABEL_ALPHA_SCISSOR`) jede Linie dahinter weg. Es schneidet der Prepass, nicht die Breite des Saums.
- **Jeder Runen-Platz bleibt unter der Ziffer** (`RUNE_LIFT` + `SECOND_RUNE_STEP` je Platz). Den Abstand nicht verkleinern: unter flachem Blick reicht die Tiefen-Auflösung sonst nicht, und die Rune schneidet durch die Zahl.
- `DIGIT_SHARE` trägt `LABEL_PIXEL_SIZE` und `LABEL_FIT_EXTENT` gemeinsam, sonst schrumpfen ein- und dreistellige Zahlen verschieden. Schrift ist überall `NUMBER_FONT`, auch im 2D-Netz; geschrieben wird über `write_value`.
- `effects_muted` schweigt Seelen-Funken und Lichtlache (der Vorrat unter dem Raster), nicht Körper und Ziffern.

## Die Runen
- Echo ᛖ, Schild ᛉ, Ernte ᛃ: wenige gerade Striche (`Rune.glyph_lines`); die Strich-Reihenfolge ist die Laufrichtung der Bewegung. **Die SILHOUETTE trennt, nicht die Farbe** — der Ton einer Rune kann dem Material gleichen; ein Test vergleicht die Raster-Abdrücke aller Paare.
- Auf Material-Seiten liegt ein dunkler UNTERZUG unter dem Zeichen (`RUNE_CASING`, Uniform `casing`), nicht auf der blanken Seite und nicht am Vakuum.
- **Eine Rune blüht schon in Ruhe**, sonst ist sie auf Grubendistanz nicht zu sehen. Was sie bändigt, ist der Abstand: `flare_peak` ≥ `idle_high` × `Rune.FLARE_RATIO` (Test). `Rune.IDLE_CEILING` ist nur noch die Bloom-Schwelle des Renderers, an der andere Lichter messen.
- **Distanz-Ausgleich** (`die_rune.gdshader`, `FAR_REF`/`FAR_MAX`/`FAR_GAIN`): ein Strich unter einem Pixel verschwindet, gleich wie hell er ist. Der Shader mißt darum TEXEL JE PIXEL (`fwidth`) und weitet den Hof; niemand muß eine Entfernung melden. In der Nahsicht ändert er nichts.
- Der Vakuum-Würfel überschreibt jedes Profil (`Rune.vacuum_profile`): Licht fällt hinein statt heraus.

## Material und Veredelung
- Veredelt heißt TEURER: die Seite glüht satt in ihrer eigenen Farbe, Edelmetall faßt zwei Ecken ungleich und offen (Gold, auf Gold Platin: `MOUNT_GOLD`, `MOUNT_PLATINUM`). **Geschlossene oder symmetrische Zeichen und Leuchtrahmen gehören nicht auf Materialien** — sie lesen als Rune; Muster flimmern auf Distanz.
- Gerechnet in `die_dope_mount.gdshaderinc` mit zwei Shadern: deckend, und `die_dope_mount_sheer.gdshader` nur für Glas — ein geschriebenes `ALPHA` zöge sonst JEDE Seite in den Transparenz-Durchgang. `_dress_face` entscheidet je Seite.
- Auch der Grundzustand leuchtet von selbst: ohne Himmels-Reflexe läse Metall oliv und Knochen schwarz. Farbprobe `tools/godot_material_colors_probe.gd`; danach die gebackenen Seiten der Auskunft neu backen (`tools/godot_face_material_probe.gd`, dann `--import`).

## Der Vorrat (`DiceTrayView`)
- Er SITZT in der Fassung des Ladestreifens (`scripts/table/CLAUDE.md`) und setzt seinen Inhalt bei jeder Änderung komplett neu: `fill(defs)` mit `null` als LÜCKE. Was auf der Prägebank liegt (beide Bank-Blöcke, zwölf Würfel), ist eine Lücke (`seat_shows`).
- `slot_offset`/`field_offset`/`slot_home_position` sind die EINE Rasterrechnung, auch über das Raster hinaus (dort sitzen die Ablage-Reihen); `rest_height()` ist die EINE Ruhehöhe.
- `slot_riding`: die Hebebühne führt den Platz, der Sitz-Takt schweigt (geschrieben von `scene_root`). Hub und Versatz je Platz über `set_slot_lift`/`set_slot_slide`, `seat_now(i)` setzt sofort — so folgen die Würfel ihrer fahrenden Kassette im SELBEN Bild.
- Je Platz steht ein ungebauter `StasisEmitter` nur als Ort für Welle und Spiegelung.

## Der aufklappbare Würfel (`DieBloom`)
Plan `docs/plan_wuerfel_abwicklung.md`, Brett `docs/plan_block_brett.md`, Test `test/integration/test_die_bloom.gd`.
- Sechs Platten an Scharnieren nach `DieNet.LAYOUT`: geschlossener Würfel → flaches Kreuz → SPALTE des Bretts (Reihe r = Seite `DieNet.LINE[r]`). Die Pose ist eine REINE Funktion zweier Anteile (`share`, `line_share`); die Spalte gibt es nur bei ganz offenem Kreuz, `close` geht den Weg zurück.
- `open`/`close` schreiben den Endzustand zuerst, `settle(to_open)` ist der harte Weg, `close_time` die wahre Dauer samt Spalte. `is_open()` heißt Kreuz UND Spalte.
- `cell_center`, `socket_offset` und `orb_position` folgen der Spalte; die Seele schwebt als Kugel eine Zelle über Reihe 0.
- Je Platte `set_plate_lift`, `set_plate_rim`, `reset_plate`, `strike` (der Schlag beim Prägen).
