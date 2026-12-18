# scripts/data/ — Resource-Records

Reine `Resource`-Klassen ohne Nodes und ohne Spielzustand. Nichts hier importiert aus `core/`, `dice/`, `table/` oder `ui/`.

- **Ids sind `const`-Strings** ihrer Klasse (single source of truth): ein Tippfehler ist ein Compile-Fehler, keine stille Niete in einem `match`.
- **Erworbenes wird instanziiert** (`instantiate()`): Laufzustand (`ComboPart.counter`, die Seiten einer `DieDefinition`) lebt in der Instanz, nie geteilte Referenzen.
- **Gewürfelt wird mit dem übergebenen `rng`**, wo eine Funktion einen nimmt.

## Texte
So kurz wie möglich, Form „Auslöser: Wirkung.“ (ohne Doppelpunkt = jede gewertete Hand), die Zahl vor dem Lexikon-Wort („+4 Mult“, „Krit ×2“, „+1 Auslösung“, „+$3“), Formeln in Klammern, Skalierung nur mit „je“. Das gilt für Charms und Essenzen; Regeln und Bestand stehen im Obsidian-Vault (Seiten 37 und 38).

## Würfel
- **`DieDefinition`**: Seiten, Materialien samt Stufe, Runen, `essence_id`. `become(other)` überschreibt den Würfel an Ort (die Instanz bleibt — Frische darum am INHALT prüfen). `dope(face)` veredelt. Je Seite EINE Rune, nur der Vakuum-Würfel trägt zwei, unter der Glasglocke drei (`rune_slots(extra)`, `MAX_RUNE_SLOTS`; `extra` kommt vom Aufrufer, die Definition kennt keine Charms). `opposite_face`/`adjacent_faces` sind reine Geometrie.
- **`DieNet`**: die EINE Netz-Tabelle. `LAYOUT` ist das Kreuz (jedes 2D-Netz, das Aufklappen), `LINE` die Reihenfolge der Seiten in einer Spalte des Bretts.
- **`DieMaterial`**: Shading-Profil plus Glut der Veredelung (`refined_color`, `refined_glow`, `refined_alpha`) als EINE Quelle des Aussehens beider Zustände. Ein Test hält fest, daß keine zwei Materialien dicht beieinander liegen.
- **`Rune`**: Echo, Schild, Ernte — Katalog UND Geometrie. `glyph_lines` liefert die Figur in Seiten-Koordinaten aus geraden Strichen bis `GLYPH_RADIUS`; `SLOT_SCALES`/`slot_scale`/`place` sind die EINE Platzierungsregel für Seite und 2D-Netz (mehrere Runen liegen INEINANDER, nie gespiegelt). Auf einer Fläche ohne Ziffer füllt `glyph_bounds`/`fit_to_bounds` die Zelle. Aussehen und Bewegung: `scripts/dice/CLAUDE.md`.
- **`Essence`**: die Seelen samt Seltenheit und Element (`SYMBOLS`, `symbol_of`, `number_of`: echte Elemente echt, Moleküle die Summe ihrer Protonen, Licht und Leere 0, Erfundenes ab 119).

## Stempel
- **`BossStamp`** (der Name ist historisch; jede Karte trägt einen): Form (`SHAPES`, hängt immer über KANTEN zusammen — ein Test hält es) × EINE Wirkung. Klassen `CLASS_KLEIN/MITTEL/GROSS` (`SHAPE_CLASS`, `CLASS_SHAPES`). `roll_card(category, tier, rng)` würfelt nach `CARD_RECIPES`: die Größe wählt die Klasse, die Form fällt darin gleichverteilt, das Augen-Budget teilt sich auf die Zellen (`card_value`), alle Zellen sind gleich (`uniform`). Pfeil, Veredelung, Faktor und Operatoren gibt es nur einzellig (`is_special_kind`).
- **Lagen auf dem Brett** (Plan `docs/plan_block_brett.md`): 6 × 6, Spalte = Würfel, Reihe = Seite. `board_cells(col, row, cell, turns)` ist leer bei ungültiger Lage, `board_placements()` zählt alle auf, `board_pointer_target` nennt das Ziel eines Pfeils. Gedreht wird in Vierteln, nie gespiegelt.
- **Umbau durch Stationen**: `of_offsets`, `add_spots`/`remove_spots`, `budget`, `effect_options`, `roll_class_shape`; eine eigene Form heißt `CUSTOM`.
- **`StampNet`** ist nur das ZELL-Vokabular: Sorten `KIND_*`, Bauer (`value_cell` …), `cell_hint`, die vier Operatoren (`OPERATORS`: Verdoppler, Spiegel, Raster, Prisma). Gebucht wird in `CardStamping` (core/).
- **`Engraving`**: die Gravur-Sonderposten und die Kategorien der Karten (`CATEGORY_*`).

## `Pack` — eine Karte (im UI „Stempel“)
- `stamp` (null beim Katalysator), `charges`/`charges_max` nach `CHARGE_WEIGHTS` (Sonderkarten immer eine), `tier` (Größe), `pack_uid` (Identität, vergeben beim Eintritt in `owned_packs`).
- **Sorten des Lagers**: `SHELF_ORDER`, `shelf_of`, `shelf_rank`, `pack_belongs`. Der Sonderbestand (`SHELF_SPECIAL`) wird nie entladen (`blind_allowed`).
- **Sonderkarten**: Seele `essence_card` (`targets_die()`), Katalysator Erdungsklemme (`catalyst`, `needs_placement()` falsch), Operatoren (`operator_pack`), Fixinhalte (`fixed_engraving_pack`). Gewichte in der EINEN Tabelle `SPECIAL_ROLL_WEIGHTS`. Wer ausdrücklich einen Gravur-Sonderposten VERSPRICHT, zieht `roll_special_engraving_pack`, nicht `roll_special_pack`.
- **Groß nur aus Royal-Paketen**: jede lose Quelle kappt die Größe über `loose_tier`.
- Auskunft: `stamp_line(pack)` (Form, der EINE Wert, Ladungen), `info_body(pack)`.

## Pakete
Jedes zeigt 3 Optionen für 1 Wahl (`CardPack.OPTIONS`, `PackChoice.PICKS` in core/). Preise sind feste Tabellen, Tests halten jede Zahl.
- **`CardPack`**: Sorte (`SORT_NUMBER/MATERIAL/RUNE/SPECIAL/SOUL`) und Güte. Die Güte hebt die Größen (`QUALITY_TIER_WEIGHTS`) und garantiert eine Mindestgröße (`QUALITY_GUARANTEE`). `front_card()` würfelt die sichtbare vorderste Karte einmal; `roll_contents` stellt sie IMMER als Option 0, auch nach Neu mischen. Das Seelen-Paket zeigt keine.
- **`ModulePack`**: Seltenheits-Stufe `grade` (Farbe über `grade_tint`), Inhalt ohne Dubletten aus `ComboPart.pool(false)`.

## Module, Charms, Boss-Konditionen, Stationen
- **`ComboPart`**: ein Modul mit `phase` (wann es wirkt), Rarität, `secret` (nur Schwarzmarkt), Laufzustand `counter`. Ein NEUES Teil braucht: Fabrik und Eintrag in `all()`, seine Zahlen in `ComboPartEffects` (core/), ein Modell `pin_<id>.glb` (Funktion in `tools/blender_pin_models.py`) und, falls es einen Zustand zeigt, einen Fall in `ComboPartBody._write_state` (table/).
- **`Charm`**: `NOT_OFFERED` hält Charms aus jeder Auslage (der Katalog bleibt), `offerable` zusätzlich solche, deren Essenz man nicht besitzt.
- **`DealClause`** ist die Boss-Kondition (der Klassenname ist historisch): Name, Zeile und Tags; `boss_ids()` sind die Auslage. Die Wirkung fragt `GameRun` über die id. Die übrigen Werte von `Tier` hält nur noch `BossStamp.tier`.
- **`Station`** (Plan `docs/plan_stationen.md`): die neun Geräte, nur Daten und Texte; Kosten stehen in `GameRun.STATION_*`. Der Entlader hat keine Handlung an der Taste, die Seelenschmiede keine Schlitze.

## Expansions und Patches (Plan `docs/plan_apparate_und_topf.md`)
- **`Expansion`**: die neun Maschinen (`IDS`, `NAMES`, `RULES`), je `SLOTS` Steckplätze (`null` = leer). Nur Daten; die Regeln rechnet `ExpansionRig` (core/) über die id.
- **`Patch`**: EIN Katalog `CATALOG` (Expansion, Name, Zahl je Seltenheit `values`, Satz `text` mit `{v}`, `firmware`). `ABOLISHED_BY` nennt, welche gewöhnlichen Patches eine Firmware abschaltet. Seltenheit `Rarity` mit `RARITY_NAMES`/`RARITY_COLORS`, Preise `PRICES` bzw. `FIRMWARE_PRICE`. `glyph_lines(key)` zeichnet Maschinen und Patches aus geraden Strichen (Schlüssel `expansion_<id>` bzw. Patch-id).

## `BigNumber`
Das EINE Zahlenformat für große Zahlen, hier, damit `ui/` und `table/` es teilen: `short` („123 Tsd“, „1,2 Mio“), `factor` („×3,6“), `grouped`, `decimal`.
