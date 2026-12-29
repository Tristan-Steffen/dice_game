extends GutTest
## Tests der Paket-Datenklasse: ein Gravur-Paket trägt EIN Prägenetz, und die
## Sorte bildet auf eine Gravur-Kategorie ab. Würfel sind KEINE Paketware mehr.

func test_engraving_packs_map_to_their_category() -> void:
	assert_eq(Pack.number_pack().engraving_category(), Engraving.CATEGORY_NUMBER)
	assert_eq(Pack.material_pack().engraving_category(), Engraving.CATEGORY_MATERIAL)

func test_there_is_no_dice_pack_sort_any_more() -> void:
	# Würfel werden nie versiegelt - sie gehen als Ware ins Ausgabefach.
	assert_false(Pack.TYPE_NAMES.has("dice"))
	assert_false(Pack.SHELF_WEIGHTS.has("dice"))
	assert_eq(Pack.shelf_for_pack_type("dice"), Engraving.CATEGORY_NUMBER,
		"eine unbekannte Sorte fällt auf die Zahlen zurück, sie bekommt kein Fach")

func test_every_engraving_pack_carries_a_stamp() -> void:
	for pack in Pack.all_engraving_packs():
		assert_eq(pack.count, Pack.ENGRAVING_PACK_COUNT, "%s trägt genau eins" % pack.type)
		assert_not_null(pack.stamp, "ein Stempel")
		assert_gt(pack.stamp.size(), 0, "mit mindestens einer Zelle")

func test_the_mixed_pack_is_gone() -> void:
	# Vielfalt ist jetzt der gemischte BATCH, keine eigene Sorte mehr.
	for pack in Pack.all_engraving_packs():
		assert_ne(pack.type, "mixed")
	assert_false(Pack.TYPE_NAMES.has("mixed"))
	assert_false(Pack.SHELF_WEIGHTS.has("mixed"))

func test_shelf_weights_are_the_authored_ones() -> void:
	assert_eq(int(Pack.SHELF_WEIGHTS[Pack.TYPE_NUMBER]), 6)
	assert_eq(int(Pack.SHELF_WEIGHTS[Pack.TYPE_MATERIAL]), 4)
	assert_eq(Pack.SHELF_WEIGHTS.size(), 2, "nur Zahlen und Material")

func test_prices_are_the_authored_ones() -> void:
	assert_eq(Pack.number_pack().price, 4)
	assert_eq(Pack.material_pack().price, 5)

func test_every_shelf_sort_really_rolls() -> void:
	var seen := {}
	for i in 400:
		seen[Pack.roll_engraving_pack().type] = true
	for pack_type: String in Pack.SHELF_WEIGHTS:
		assert_true(seen.has(pack_type), "%s liegt in der Auslage" % pack_type)

func test_by_type_builds_every_shelf_sort() -> void:
	for pack_type: String in Pack.SHELF_WEIGHTS:
		assert_eq(Pack.by_type(pack_type).type, pack_type)

# --- Fixinhalt ----------------------------------------------------------------

func test_fixed_engraving_pack_carries_its_piece_sealed() -> void:
	var pack := Pack.fixed_engraving_pack(Engraving.material_engraving(
		DieMaterial.by_id(DieMaterial.GOLD), Engraving.Rarity.COMMON))
	assert_eq(pack.type, Pack.TYPE_MATERIAL, "die Sorte folgt der Kategorie")
	assert_eq(pack.price, 0, "so etwas wird gefunden, nie verkauft")
	assert_not_null(pack.fixed_engraving)
	assert_eq(pack.fixed_engraving.id, DieMaterial.GOLD)

func test_fixed_engraving_pack_sorts_every_category() -> void:
	assert_eq(Pack.fixed_engraving_pack(Engraving.material_engraving(
		DieMaterial.by_id(DieMaterial.QUARTZ), Engraving.Rarity.RARE)).type, Pack.TYPE_MATERIAL)
	assert_eq(Pack.fixed_engraving_pack(Engraving.pointer_engraving()).type, Pack.TYPE_NUMBER)
	assert_eq(Pack.shelf_of(Pack.fixed_engraving_pack(Engraving.pointer_engraving())),
		Pack.SHELF_SPECIAL, "der Pointer liegt im Sonderbestand")

# --- Sonderposten: Einzelstueck im Regal, starke Karte im Hinterzimmer ---------

func test_a_fixed_pack_holds_one_piece_by_default() -> void:
	var pack := Pack.fixed_engraving_pack(Engraving.pointer_engraving())
	assert_eq(pack.count, Pack.ENGRAVING_PACK_COUNT)
	assert_eq(pack.price, 0, "gefunden oder abgegossen wird gratis")
	assert_eq(pack.fixed_engraving.id, Engraving.POINTER)
	assert_eq(pack.type, Pack.TYPE_NUMBER, "ohne eigene Sorte fällt er auf die Zahlen")

# --- Material-Stufe der Stempel -------------------------------------------------

func _cell_levels(pack: Pack) -> Array:
	var out := []
	for entry in pack.stamp.cells:
		out.append(StampNet.cell_level(entry["cell"]))
	return out

func test_a_loose_material_stamp_is_level_one() -> void:
	for level in _cell_levels(Pack.material_pack()):
		assert_eq(level, 1)

## Die Stufe folgt der Seltenheit: I, I, I, II, legendär III (klein) oder II (mittel).
func test_the_material_level_follows_the_rarity() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var expected := {Pack.RARITY_COMMON: [1], Pack.RARITY_UNCOMMON: [1], Pack.RARITY_RARE: [1], Pack.RARITY_EPIC: [2],
		Pack.RARITY_LEGENDARY: [2, 3]}
	for rarity: int in expected:
		var seen := {}
		for i in 80:
			var pack := Pack.material_pack(rng, rarity)
			var levels := _cell_levels(pack)
			seen[levels[0]] = true
			assert_true((expected[rarity] as Array).has(levels[0]), "%d: Stufe %d" % [rarity, levels[0]])
			if levels[0] == 3:
				assert_eq(BossStamp.shape_class(pack.stamp.shape_id), BossStamp.CLASS_KLEIN,
					"Stufe III nur klein")
		assert_eq(seen.size(), (expected[rarity] as Array).size(), "jede Variante fällt")
	var two := Pack.material_pack(rng, Pack.RARITY_EPIC)
	assert_eq(int((two.stamp.view()["cells"] as Array)[0]["level"]), 2, "die Ansicht kennt die Stufe")

## In Stufe I wächst die Fläche mit der Seltenheit: bis drei, vier, ab fünf Zellen.
func test_the_material_size_follows_the_rarity() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var spans := {Pack.RARITY_COMMON: Vector2i(1, 3), Pack.RARITY_UNCOMMON: Vector2i(4, 4), Pack.RARITY_RARE: Vector2i(5, 8)}
	for rarity: int in spans:
		for i in 60:
			assert_between(Pack.material_pack(rng, rarity).stamp.size(), spans[rarity].x, spans[rarity].y)

## Alle Tabellen kennen jede Seltenheit, und eine sieht bei Charm, Modul, Stempel und Essenz gleich aus.
func test_every_table_knows_all_five_rarities() -> void:
	assert_eq(Pack.RARITIES.map(Pack.rarity_name), ["gewöhnlich", "ungewöhnlich", "selten", "episch", "legendär"])
	for table: Array in [Pack.RARITY_KEYS, Pack.RARITY_WEIGHTS, Pack.NUMBER_CHARGE_WEIGHTS, Pack.RARITY_PRICES[Pack.TYPE_NUMBER],
			Pack.RARITY_PRICES[Pack.TYPE_MATERIAL], BossStamp.MATERIAL_RECIPES, PackGoodsBody.METALS, PackGoodsBody.EDGE_GAINS,
			PackGoodsBody.HALO_GAINS, PackGoodsBody.SLIT_SCALES, EssenceVial.SPEEDS, EssenceVial.UNREST,
			PotLootBody.BEAT_TIMES, PotLootBody.BEAT_HOPS, PotLootBody.BEAT_GLOWS]:
		assert_eq(table.size(), Pack.RARITIES.size())
	for rows: Array in BossStamp.NUMBER_RECIPES.values() + CardPack.PRICES.values() + CardPack.SHOP_WEIGHTS.values() + CardPack.SHOP_SHIFT.values():
		assert_eq(rows.size(), Pack.RARITIES.size())
	for rarity in Pack.RARITIES:
		assert_eq(Pack.rarity_color(rarity), Charm.RARITY_COLORS[Pack.RARITY_KEYS[rarity]])
		assert_eq(Essence.rarity_name(rarity), Pack.rarity_name(rarity))
		assert_true(PotPrize.MONEY_AMOUNTS.has(rarity) and PotPrize.ENERGY_AMOUNTS.has(rarity))
		assert_true(Essence.tradeable().any(func(e: Essence) -> bool: return int(e.rarity) == rarity), "Essenz %d" % rarity)
		assert_false(PotPrize._parts_of(rarity).is_empty(), "Modul %d" % rarity)

## Die STARKE Karte des Schwarzmarkts (2026-10-29): EINE Karte, mehrere Zellen.
func test_a_strong_fixed_pack_is_one_card_with_several_cells() -> void:
	var pack := Pack.fixed_engraving_pack(Engraving.pointer_engraving(), 1, 0, null, 3)
	assert_eq(pack.count, 1)
	assert_eq(pack.fixed_engraving.id, Engraving.POINTER)
	assert_eq(pack.stamp.size(), 1, "der Pointer prägt als Punkt")
	assert_true(pack.description.contains("3 Seiten"), "die Stärke steht auf der Karte")

## Der Sonderposten-Platz führt zwei Familien: das Gravur-Einzelstück zum flachen
## Preis und die Katalysator-Kassette zu ihrem eigenen. Nichts Drittes.
func test_the_shop_special_is_a_single_at_the_flat_price() -> void:
	for i in 60:
		var pack := Pack.roll_special_pack()
		assert_eq(pack.count, 1, "im Regal gibt es keine Bündel")
		if pack.is_catalyst():
			assert_eq(pack.price, Pack.catalyst_price(pack.catalyst_id))
			continue
		if pack.is_operator():
			assert_eq(pack.price, StampNet.operator_price(pack.operator_id))
			continue
		assert_not_null(pack.fixed_engraving)
		assert_true(Engraving.is_special_id(pack.fixed_engraving.id),
			"im Regal liegen nur Sonderposten: %s" % pack.fixed_engraving.id)
		assert_eq(pack.price, Pack.SPECIAL_PRICE, "ein Sonderposten kostet immer dasselbe")

## Über viele Würfe kommen BEIDE Sonderposten und ALLE VIER Regal-Katalysatoren
## vor - sonst wäre einer unerreichbar. Die Reparatur-Karte NIE.
func test_both_specials_reach_the_shelf() -> void:
	var seen := {}
	for i in 400:
		var pack := Pack.roll_special_pack()
		var key := pack.fixed_engraving.id if pack.fixed_engraving != null else ""
		if pack.is_catalyst():
			key = pack.catalyst_id
		elif pack.is_operator():
			key = pack.operator_id
		seen[key] = true
	for special_id: String in Engraving.SPECIAL_IDS:
		assert_true(seen.has(special_id), "%s liegt irgendwann aus" % special_id)
	for catalyst_id in Pack.catalyst_ids():
		assert_true(seen.has(catalyst_id), "%s liegt irgendwann aus" % catalyst_id)
	for op_id: String in StampNet.OPERATOR_IDS:
		assert_true(seen.has(op_id), "%s liegt irgendwann aus" % op_id)

# --- Die Katalysator-Kassetten -------------------------------------------------

func test_every_catalyst_is_a_named_sonderbestand_card() -> void:
	assert_eq(Pack.catalyst_ids().size(), 1, "eine Karte, nicht mehr")
	for id in Pack.catalyst_ids():
		var pack := Pack.catalyst(id)
		assert_not_null(pack, "%s baut sich" % id)
		assert_true(pack.is_catalyst())
		assert_eq(pack.catalyst_id, id)
		assert_ne(pack.display_name, "", "%s hat einen Namen" % id)
		assert_gt(pack.price, 0, "%s hat einen Preis" % id)
		assert_eq(Pack.shelf_of(pack), Pack.SHELF_SPECIAL,
			"%s liegt im Sonderbestand" % id)
		assert_true(pack.description.contains(Pack.catalyst_effect(id)),
			"die Wirkung steht auf der Karte")
		assert_true(pack.description.contains("verbraucht"),
			"und dass sie beim Prägen verbraucht wird")

func test_the_catalyst_prices_are_the_authored_ones() -> void:
	assert_eq(Pack.catalyst_price(Pack.CATALYST_GROUND), 8)

func test_an_unknown_catalyst_builds_nothing() -> void:
	assert_null(Pack.catalyst("gibtsnicht"), "lieber keine Karte als eine namenlose")

## Ein Katalysator ist keine Regalware; seine Seltenheit steht fest in der Tabelle.
func test_a_catalyst_has_its_fixed_rarity() -> void:
	for id in Pack.catalyst_ids():
		var pack := Pack.catalyst(id)
		assert_false(Pack.regular(pack))
		assert_eq(pack.rarity, Pack.catalyst_rarity(id))
	assert_eq(Pack.catalyst_rarity(Pack.CATALYST_GROUND), Pack.RARITY_RARE)

func test_a_catalyst_carries_no_engraving() -> void:
	var pack := Pack.catalyst(Pack.CATALYST_GROUND)
	assert_null(pack.fixed_engraving, "der Sonderbestand hat zwei Familien")
	assert_ne(pack.catalyst_id, "")

## Die Gewichtstabelle IST die Regel: Gravur 30, je 10 für jeden Katalysator des
## Regals und jeden Operator.
func test_the_special_roll_weights_are_the_documented_table() -> void:
	assert_eq(int(Pack.SPECIAL_ROLL_WEIGHTS[Pack.SPECIAL_ENGRAVING]), 5, "nur noch der Pointer")
	var rest := 0
	for id in Pack.catalyst_ids() + StampNet.OPERATOR_IDS:
		assert_eq(int(Pack.SPECIAL_ROLL_WEIGHTS[id]), 10, "%s" % id)
		rest += int(Pack.SPECIAL_ROLL_WEIGHTS[id])
	assert_eq(rest, 70, "ein Katalysator und sechs Operatoren")

# --- Die Seltenheit -------------------------------------------------------------

func test_a_fresh_pack_is_a_common_one() -> void:
	for pack in Pack.all_engraving_packs():
		assert_eq(pack.rarity, Pack.RARITY_COMMON, "%s ist der Normalfall" % pack.type)
		assert_eq(pack.display_name, Pack.TYPE_NAMES[pack.type], "und trägt kein Adjektiv")

func test_the_rarity_stands_in_the_name() -> void:
	assert_eq(Pack.number_pack(null, Pack.RARITY_RARE).display_name, "Seltener Zahlen-Stempel")
	assert_eq(Pack.material_pack(null, Pack.RARITY_LEGENDARY).display_name,
		"Legendärer Material-Stempel")
	assert_eq(Pack.amount_phrase(Pack.TYPE_NUMBER, Pack.RARITY_EPIC, 2), "2 Epische Zahlen-Stempel")
	assert_eq(Pack.amount_phrase(Pack.TYPE_NUMBER, Pack.RARITY_COMMON, 1), "1 Zahlen-Stempel")

func test_the_price_climbs_with_the_rarity() -> void:
	var number := [4, 7, 10, 18, 30]
	var material := [5, 8, 12, 20, 32]
	for r in Pack.RARITIES:
		assert_eq(Pack.number_pack(null, r).price, number[r])
		assert_eq(Pack.material_pack(null, r).price, material[r])
		assert_eq(Pack.rarity_price(Pack.TYPE_NUMBER, r), number[r])

## Namen und Farben der Seltenheit sind die der Module.
func test_rarity_names_and_colors_come_from_the_modules() -> void:
	for r in Pack.RARITIES:
		assert_eq(Pack.rarity_name(r), ComboPart.RARITY_NAMES[Pack.RARITY_KEYS[r]])
		assert_eq(Pack.rarity_color(r), ComboPart.RARITY_COLORS[Pack.RARITY_KEYS[r]])

## Sonderstempel tragen ihre feste Seltenheit, Essenz-Karten die ihrer Essenz.
func test_special_cards_carry_their_fixed_rarity() -> void:
	assert_eq(Pack.fixed_engraving_pack(Engraving.pointer_engraving()).rarity, Pack.RARITY_RARE)
	assert_eq(Pack.operator_pack(StampNet.OP_MIRROR).rarity, Pack.RARITY_EPIC)
	assert_eq(Pack.operator_pack(StampNet.OP_RASTER).rarity, Pack.RARITY_EPIC)
	assert_eq(Pack.operator_pack(StampNet.OP_DOUBLER).rarity, Pack.RARITY_EPIC)
	assert_eq(Pack.operator_pack(StampNet.OP_QUAD).rarity, Pack.RARITY_LEGENDARY)
	assert_eq(Pack.operator_pack(StampNet.OP_TWIN).rarity, Pack.RARITY_LEGENDARY)
	assert_eq(Pack.operator_pack(StampNet.OP_PRISM).rarity, Pack.RARITY_LEGENDARY)
	var soul := Pack.essence_card(Essence.NEON)
	assert_eq(soul.rarity, soul.essence_rarity())
	for card in [Pack.catalyst(Pack.CATALYST_GROUND), Pack.operator_pack(StampNet.OP_PRISM), soul]:
		assert_false(Pack.regular(card), "%s ist keine Regalware" % card.display_name)

func test_the_roll_hands_out_every_rarity_and_prefers_the_norm() -> void:
	var seen := {}
	for i in 2000:
		var r := Pack.roll_rarity()
		seen[r] = int(seen.get(r, 0)) + 1
	for r in Pack.RARITIES:
		assert_true(seen.has(r), "Seltenheit %d fällt überhaupt" % r)
	assert_gt(int(seen[Pack.RARITY_COMMON]), int(seen[Pack.RARITY_RARE]))

func test_the_shop_roll_carries_the_rarity_through() -> void:
	var pack := Pack.roll_engraving_pack(Pack.RARITY_LEGENDARY)
	assert_eq(pack.rarity, Pack.RARITY_LEGENDARY)
	assert_true(pack.display_name.begins_with("Legendärer "))
	assert_eq(Pack.roll_engraving_pack().rarity, Pack.RARITY_COMMON,
		"ohne Angabe prägt jede Quelle gewöhnlich")

## Faktoren sind Sonderbestand: eine Ladung, ×2 auf einer Zelle, ×4 auf einer, ×2 auf zweien.
func test_factor_stamps_are_sonderbestand() -> void:
	var shapes := {StampNet.OP_DOUBLER: [1, 2], StampNet.OP_QUAD: [1, 4], StampNet.OP_TWIN: [2, 2]}
	for op_id: String in shapes:
		var pack := Pack.operator_pack(op_id)
		assert_true(pack.stamp.is_factor(), op_id)
		assert_eq(pack.stamp.size(), int(shapes[op_id][0]), op_id)
		assert_eq(int(pack.stamp.cell_at(0)["value"]), int(shapes[op_id][1]), op_id)
		assert_eq(pack.charges_max, 1)
		assert_eq(Pack.shelf_of(pack), Pack.SHELF_SPECIAL)
		assert_false(pack.blind_allowed(), "Sonderbestand wird nie entladen")
	assert_eq(Pack.stamp_line(Pack.operator_pack(StampNet.OP_TWIN)), "Paar · 2 Zellen · ×2 · 1 Ladung")

## Die Ladungen eines Zahlen-Stempels folgen allein der Seltenheit.
func test_number_charges_follow_the_rarity() -> void:
	assert_eq(Pack.NUMBER_CHARGE_WEIGHTS, [[60, 30, 10], [55, 32, 13], [50, 35, 15], [40, 40, 20], [30, 40, 30]])
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var threes := [0, 0]
	for i in 1500:
		for k in 2:
			var pack := Pack.number_pack(rng, [Pack.RARITY_COMMON, Pack.RARITY_LEGENDARY][k])
			assert_between(pack.charges_max, 1, 3)
			if pack.charges_max == 3:
				threes[k] += 1
	assert_almost_eq(threes[0] / 1500.0, 0.1, 0.04)
	assert_almost_eq(threes[1] / 1500.0, 0.3, 0.05)

## Die Zeile der Fläche nennt Form, Wirkung und Ladungen (stamp_line) - kein Kreuz mehr.
func test_the_net_line_reads_the_card() -> void:
	var pack := Pack.number_pack()
	assert_eq(Pack.net_line(pack), Pack.stamp_line(pack))
	pack.charges = pack.charges_max - 1
	assert_string_contains(Pack.net_line(pack), "%d/%d Ladungen" % [pack.charges, pack.charges_max])
	assert_eq(Pack.net_line(Pack.catalyst(Pack.CATALYST_GROUND)),
		Pack.catalyst_effect(Pack.CATALYST_GROUND) + " · 1 Ladung", "ein Katalysator nennt seine Wirkung")
	assert_string_contains(Pack.net_line(Pack.operator_pack(StampNet.OP_MIRROR)),
		StampNet.operator_name(StampNet.OP_MIRROR))

func test_a_raster_card_names_its_digit() -> void:
	var card := Pack.operator_pack(StampNet.OP_RASTER, null, 6)
	assert_eq(card.display_name, "Raster 6")
	assert_true(card.description.contains("Endziffer 6"))
	assert_eq(StampNet.operator_cell_glyph(card.stamp.cell_at(0)), "≈6")

func test_a_rolled_raster_digit_lies_between_one_and_six() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in 30:
		var cell := Pack.operator_pack(StampNet.OP_RASTER, rng).stamp.cell_at(0)
		assert_between(int(cell["value"]), 1, 6)

func test_charges_cover_every_cell_count() -> void:
	for cells in range(1, 13):
		assert_true(Pack.CHARGE_WEIGHTS.has(cells), "%d Zellen" % cells)
		for i in 20:
			assert_between(Pack.roll_charges(cells), 1, 3)
	assert_eq(int(Pack.CHARGE_WEIGHTS[12][2]), 0, "große Stempel tragen nie drei")

func test_the_blueprint_is_gone() -> void:
	assert_false(StampNet.OPERATOR_IDS.has("blueprint"))
	assert_false(StampNet.OPERATORS.has("blueprint"))
	assert_null(Pack.operator_pack("blueprint"))
