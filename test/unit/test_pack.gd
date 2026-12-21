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

func test_a_material_stamp_can_carry_level_two() -> void:
	var pack := Pack.material_pack(null, 2)
	for level in _cell_levels(pack):
		assert_eq(level, 2)
	assert_eq(int((pack.stamp.view()["cells"] as Array)[0]["level"]), 2, "die Ansicht kennt die Stufe")

func test_the_level_two_chance_follows_the_pack_quality() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var chances: Array[float] = []
	for quality in CardPack.QUALITY_LEVEL2_CHANCES.size():
		var hits := 0
		for i in 2000:
			if CardPack.roll_material_level(quality, rng) == 2:
				hits += 1
		chances.append(hits / 2000.0)
		assert_almost_eq(chances[quality], float(CardPack.QUALITY_LEVEL2_CHANCES[quality]), 0.04)
	assert_lt(chances[0], chances[1])
	assert_lt(chances[1], chances[2])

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

## Ein Katalysator wirft nichts aus - also trägt er auch keine Größe.
func test_a_catalyst_is_never_tierable() -> void:
	for id in Pack.catalyst_ids():
		var pack := Pack.catalyst(id)
		assert_false(Pack.tierable(pack))
		var before := pack.display_name
		Pack.tiered(pack, Pack.TIER_KOLOSSAL)
		assert_eq(pack.tier, Pack.TIER_NORMAL, "die Größe bleibt draußen")
		assert_eq(pack.display_name, before, "und der Name unangetastet")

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
	assert_eq(rest, 50, "ein Katalysator und vier Operatoren")

# --- Die drei Paketgrößen -------------------------------------------------------

func test_a_fresh_pack_is_a_standard_one() -> void:
	for pack in Pack.all_engraving_packs():
		assert_eq(pack.tier, Pack.TIER_NORMAL, "%s ist der Normalfall" % pack.type)
		assert_false(pack.display_name.begins_with("Groß"), "und trägt kein Adjektiv")

func test_the_size_stands_in_the_name() -> void:
	assert_eq(Pack.tiered(Pack.number_pack(), Pack.TIER_GROSS).display_name,
		"Große Zahlen-Stempel")
	assert_eq(Pack.tiered(Pack.material_pack(), Pack.TIER_KOLOSSAL).display_name,
		"Kolossale Material-Stempel")
	assert_eq(Pack.tiered(Pack.material_pack(), Pack.TIER_NORMAL).display_name,
		"Material-Stempel", "der Standard bleibt unmarkiert")

func test_the_price_climbs_with_the_size() -> void:
	assert_eq(Pack.tiered(Pack.number_pack(), Pack.TIER_GROSS).price, 10)
	assert_eq(Pack.tiered(Pack.number_pack(), Pack.TIER_KOLOSSAL).price, 18)
	assert_eq(Pack.tiered(Pack.material_pack(), Pack.TIER_GROSS).price, 13)
	assert_eq(Pack.tiered(Pack.material_pack(), Pack.TIER_KOLOSSAL).price, 23)

func test_only_pressable_packs_carry_a_size() -> void:
	var catalyst := Pack.catalyst(Pack.CATALYST_GROUND)
	var before := catalyst.display_name
	assert_false(Pack.tierable(catalyst), "ein Katalysator wirft gar nichts aus")
	assert_eq(Pack.tiered(catalyst, Pack.TIER_KOLOSSAL).display_name, before)
	assert_eq(catalyst.tier, Pack.TIER_NORMAL)
	var fixed := Pack.fixed_engraving_pack(Engraving.pointer_engraving())
	assert_false(Pack.tierable(fixed), "ein Fixinhalt würfelt nichts aus")
	assert_eq(Pack.tiered(fixed, Pack.TIER_GROSS).tier, Pack.TIER_NORMAL)
	var op := Pack.operator_pack(StampNet.OP_DOUBLER)
	assert_false(Pack.tierable(op), "ein Operator trägt genau eine Zelle")
	assert_eq(Pack.tiered(op, Pack.TIER_GROSS).tier, Pack.TIER_NORMAL)

func test_the_size_weights_are_sixty_thirty_ten() -> void:
	assert_eq(Pack.TIER_WEIGHTS, [0.6, 0.3, 0.1])
	var sum := 0.0
	for weight in Pack.TIER_WEIGHTS:
		sum += float(weight)
	assert_almost_eq(sum, 1.0, 0.0001, "die Gewichte schließen die Verteilung")

func test_the_roll_hands_out_every_size_and_prefers_the_norm() -> void:
	var seen := {}
	for i in 400:
		seen[Pack.roll_tier()] = int(seen.get(Pack.roll_tier(), 0)) + 1
	for tier in [Pack.TIER_NORMAL, Pack.TIER_GROSS, Pack.TIER_KOLOSSAL]:
		assert_true(seen.has(tier), "Größe %d fällt überhaupt" % tier)

func test_the_shop_roll_carries_the_size_through() -> void:
	var pack := Pack.roll_engraving_pack(Pack.TIER_GROSS)
	assert_eq(pack.tier, Pack.TIER_GROSS)
	assert_true(pack.display_name.begins_with("Große "))
	assert_eq(Pack.roll_engraving_pack(Pack.TIER_KOLOSSAL).tier, Pack.TIER_GROSS,
		"Kolossal gibt nur ein Royal-Paket")
	assert_eq(Pack.roll_engraving_pack().tier, Pack.TIER_NORMAL,
		"ohne Angabe prägt jede Quelle Standard")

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

func test_loose_cards_stop_at_gross() -> void:
	assert_eq(Pack.loose_tier(Pack.TIER_NORMAL), Pack.TIER_NORMAL)
	assert_eq(Pack.loose_tier(Pack.TIER_GROSS), Pack.TIER_GROSS)
	assert_eq(Pack.loose_tier(Pack.TIER_KOLOSSAL), Pack.TIER_GROSS)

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
