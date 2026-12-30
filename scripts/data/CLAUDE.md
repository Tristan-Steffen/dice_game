# scripts/data/ — Resource-Records

Reine `Resource`-Klassen ohne Nodes und ohne Spielzustand. Nichts hier importiert aus `core/`, `dice/`, `table/` oder `ui/`.

- **Ids sind `const`-Strings** ihrer Klasse (single source of truth): ein Tippfehler ist ein Compile-Fehler, keine stille Niete in einem `match`.
- **Erworbenes wird instanziiert** (`instantiate()`): Laufzustand (`ComboPart.counter`, die Seiten einer `DieDefinition`) lebt in der Instanz, nie geteilte Referenzen.
- **Gewürfelt wird mit dem übergebenen `rng`**, wo eine Funktion einen nimmt.

## Texte
So kurz wie möglich, Form „Auslöser: Wirkung.“ (ohne Doppelpunkt = jede gewertete Hand), die Zahl vor dem Lexikon-Wort („+4 Mult“, „Krit ×2“, „+1 Auslösung“, „+$3“), Formeln in Klammern, Skalierung nur mit „je“. Das gilt für Charms und Essenzen; Regeln und Bestand stehen im Obsidian-Vault (Seiten 37 und 38).

## Würfel
- **`DieDefinition`**: Seiten, Materialien samt Stufe, `essence_id`. `become(other)` überschreibt den Würfel an Ort (die Instanz bleibt — Frische darum am INHALT prüfen). `raise(face)` hebt die Stufe um eins (höchstens `DieMaterial.MAX_LEVEL`). `opposite_face`/`adjacent_faces` sind reine Geometrie. `discharge_hits` zählt je Seite die Treffer aus Entladungen (Nachglühen), genaue Prägungen zählen nie.
- **`DieNet`**: die EINE Netz-Tabelle. `LAYOUT` ist das Kreuz (jedes 2D-Netz, das Aufklappen), `LINE` die Reihenfolge der Seiten in einer Spalte des Bretts.
- **`DieMaterial`**: sieben Materialien (mit Quarz), je Stufe ein Text (`shorts`/`descriptions`, `short_for`, `description_for`, Namen „Rubin II“ über `name_for`). Die EINE Quelle des Aussehens: je Stufe UI-Farbe (`tints`, `tint_for(id, level)`) und Oberfläche am Würfel (`surfaces`, dazu `shine`, `aura`, `under`, `glows`, `roughs`, `metallic`), das Programm im Seiten-Shader (`LOOKS`, `look()`) und die Terrassen-Maße (`INLAY_GAP`, `TERRACE_EDGES`, `TERRACE_SIDES`, `inlay_rect`, `terrace_rect`, `terrace_outline`). Ein Test hält fest, daß in Stufe 1 keine zwei Materialien dicht beieinander liegen.
- **`Essence`**: die Essenzen samt Seltenheit und Element (`SYMBOLS`, `symbol_of`, `number_of`: echte Elemente echt, Moleküle die Summe ihrer Protonen, das Licht 0, Erfundenes ab 119).

## Stempel
- **`BossStamp`** (der Name ist historisch; jede Karte trägt einen): Form (`SHAPES`, 1 bis 16 Zellen, nie über `MAX_SPAN` = 4 × 4, weil die Fenster von Öffnung und Lager so groß sind; hängt immer über KANTEN zusammen, keine ist die Drehung einer anderen, ab vier Zellen mindestens vier je Zellzahl — Tests halten es) × EINE Wirkung. `shapes_of_size(n)` nennt die Formen einer Zellzahl, `shape_class` rechnet die Klasse aus dem Umriß. `roll_card(category, rarity, rng)`: ZAHLEN über `roll_number` nach `NUMBER_RECIPES` (je Phänotyp `PHENO_NORMAL/BIG/TALL`, Gewichte `PHENOTYPE_WEIGHTS`, und Seltenheit die Spannen `magnitude` = Augen je Zelle und `size` = Zellzahl): erst die Augen gleichverteilt, dann die Zellzahl mit AUSGLEICH (`size_weight` = 1 − `BALANCE` × Abweichung der Augen × Lage der Zellzahl, `deviation`), dann eine Form dieser Zellzahl; nie ein Faktor. MATERIAL nach `MATERIAL_RECIPES` (Varianten [Klasse, Stufe, Spanne der Zellzahl]) aus `MATERIAL_SHAPES`. Alle Zellen sind gleich (`uniform`). Pfeil und Operatoren gibt es nur einzellig (`is_special_kind`), Faktoren auch auf zwei Zellen. Eine Material-Zelle trägt `level` 1 bis 3 (`StampNet.cell_level`), die Stufe folgt allein der Seltenheit.
- **Lagen auf dem Brett** (Plan `docs/plan_block_brett.md`): 6 × 6, Spalte = Würfel, Reihe = Seite. `board_cells(col, row, cell, turns)` ist leer bei ungültiger Lage, `board_placements()` zählt alle auf, `board_pointer_target` nennt das Ziel eines Pfeils. Gedreht wird in Vierteln, nie gespiegelt.
- **`StampNet`** ist nur das ZELL-Vokabular: Sorten `KIND_*`, Bauer (`value_cell` …), `cell_hint`, die sechs Operatoren (`OPERATORS`: Verdoppler, Vervierfacher, Zwilling, Spiegel, Raster, Prisma, je mit fester Seltenheit `operator_rarity`). Die drei Faktoren (`FACTOR_OPERATORS`: [Zellen, Faktor]) tragen Faktor-Zellen statt einer Operator-Zelle. Gebucht wird in `CardStamping` (core/).
- **`Engraving`**: die Gravur-Sonderposten und die Kategorien der Karten (`CATEGORY_*`).

## `Pack` — eine Karte (im UI „Stempel“)
- `stamp` (null beim Katalysator), `charges`/`charges_max`: Zahlen-Stempel allein nach Seltenheit (`NUMBER_CHARGE_WEIGHTS`), Material nach Zellzahl (`CHARGE_WEIGHTS`), Sonderkarten und Essenzen eine; `Pack.lift` hebt sie mit den Aufwertungen und Wegen des Laufs (nie den Katalysator), `rarity`, `pack_uid` (Identität, vergeben beim Eintritt in `owned_packs`).
- **Seltenheit** (`RARITY_*`, fünf Stufen, dieselbe Reihenfolge wie `Essence.Rarity`): Namen und Farben leiht `ComboPart` (`RARITY_KEYS`, `rarity_name`, `rarity_color`). Regalware (`regular`) baut `number_pack`/`material_pack`/`by_type(type, rarity, rng)`: Name mit Adjektiv (`rarity_adjective`, `amount_phrase`), Preis `RARITY_PRICES`, Stempel nach Rezept. Sonderstempel tragen ihre feste (Pfeil `POINTER_RARITY`, `CATALYSTS`, `StampNet.OPERATORS`), Essenz-Karten die der Essenz. Lose Quellen nennen ihre Seltenheit ausdrücklich; `RARITY_WEIGHTS` gilt, wo keine eigene Tabelle steht.
- **Sorten des Lagers**: `SHELF_ORDER`, `shelf_of`, `shelf_rank`, `pack_belongs`. Der Sonderbestand (`SHELF_SPECIAL`) wird nie entladen (`blind_allowed`).
- **Sonderkarten**: Essenz `essence_card` (`targets_die()`), Katalysator Erdungsklemme (`catalyst`, `needs_placement()` falsch), Operatoren (`operator_pack`), Fixinhalte (`fixed_engraving_pack`). Gewichte in der EINEN Tabelle `SPECIAL_ROLL_WEIGHTS`. Wer ausdrücklich einen Gravur-Sonderposten VERSPRICHT, zieht `roll_special_engraving_pack`, nicht `roll_special_pack`.
- Auskunft: `stamp_line(pack)` (Form, der EINE Wert, Ladungen), `info_body(pack)`.

## Pakete
Jedes zeigt 3 Optionen für 1 Wahl (`CardPack.OPTIONS`, `PackChoice.PICKS` in core/). Preise sind feste Tabellen, Tests halten jede Zahl.
- **`CardPack`**: Sorte (`SORT_NUMBER/MATERIAL/SPECIAL/SOUL`) und Seltenheit (`rarities_of`: Sonder ab selten; `make` klemmt). Ihre Seltenheit in der Auslage folgt der Chancentafel (`roll_shop(sort, odds)`), `asked` ist der Preis des Exemplars. `roll_contents(card_pack, rng, step_up)` würfelt alle drei Optionen, auch nach Neu mischen (`step_up`: Chance, daß eine höher liegt): Zahlen/Material über `Pack.by_type(…, kind)` mit festem Phänotyp bzw. Material, Sonder aus `Pack.SPECIAL_ROLL_WEIGHTS` nach `Pack.special_rarity`; reicht der Katalog nicht, die nächsthöhere Seltenheit. Essenzen würfelt `DiceOffer`.
- **`ModulePack`**: Seltenheits-Stufe `grade` bis episch (Farbe über `grade_tint`); ein Modul trägt sie sicher, die übrigen höchstens, ohne Dubletten aus `ComboPart.pool(false)`.

## Module, Charms, Balken-Regeln
- **`ComboPart`**: ein Modul mit `phase` (wann es wirkt), Rarität, `level` (I bis V; ohne fünf Werte in `VALUES` keine Stufen), `secret` (nur Schwarzmarkt), Laufzustand `counter`. `display_name` und `description` rechnen sich aus Grundname und Stufe; jede Auskunft hat EINE Form (`TEXTS`: Auslöser, Wirkung mit genau einer Zahl, höchstens eine Notiz; `trigger`, `effect_at`, `note`, als Satz `text_at`), `scale_text` nennt Stufen und Zuschlag. Ein NEUES Teil braucht: Fabrik und Eintrag in `all()`, seinen Text in `TEXTS`, seine Zahlen in `VALUES` und `ROW_BONUS`, Kleingedrucktes in `Lexikon.PART_FINE`, seine Wirkung in `ComboPartEffects` (core/), Zeichen und Wert in `ComboPartBody.symbol_mesh` und `VALUE_FORMS` (table/) und, falls es einen Zustand zeigt, einen Fall in dessen `_write_state`.
- **`Charm`**: `offerable` hält Charms aus jeder Auslage, deren Essenz man nicht besitzt.
- **`BarRule`** (geparkt, `ENABLED`) ist eine Regel für die Mitte in der Ziel-Etappe: Gruppe (`GROUPS`), Stufe (`step`, `value()`), Marke (`mark()`) und Satz (`text()`) aus `CATALOG`. Die Wirkung rechnet `Stage` (core/) über die id.
- **`Upgrade`**: die dauerhaften Aufwertungen je Reiter (`CATALOG`, dazu je Kombination und je Reihe erzeugte ids `combo(key)`, `row_crit(row)`): `price(id, level)` des nächsten Schritts (`NO_PRICE` = fertig), `needs`. Gekauft wird in `Prestige` (core/). **`ItemPath`**: die Wege der Charms, Module und Essenzen, Schritt 0 ist der Grundwert. **`StartSet`**: die wählbaren Startwürfel.

## Expansions und Patches, geparkt (Plan `docs/plan_apparate_und_topf.md`)
- **`Expansion`**: die zehn Maschinen (`IDS`, `NAMES`, `RULES`; zuletzt `ENTLADER`), je `SLOTS` Steckplätze (`null` = leer). Nur Daten; die Regeln rechnet `ExpansionRig` (core/) über die id.
- **`Patch`**: EIN Katalog `CATALOG` (Expansion, Name, Zahl je Seltenheit `values`, Satz `text` mit `{v}`, `firmware`). `ABOLISHED_BY` nennt, welche gewöhnlichen Patches eine Firmware abschaltet. Seltenheit `Rarity` mit `RARITY_NAMES`/`RARITY_COLORS`, Preise `PRICES` bzw. `FIRMWARE_PRICE`. `glyph_lines(key)` zeichnet Maschinen und Patches aus geraden Strichen (Schlüssel `expansion_<id>` bzw. Patch-id).

## `BigNumber`
Das EINE Zahlenformat für große Zahlen, hier, damit `ui/` und `table/` es teilen: `short` („123 Tsd“, „1,2 Mio“), `factor` („×3,6“), `grouped`, `decimal`.
