extends GutTest
## Der STEMPEL (BossStamp): Formen-Katalog, Drehung, Lagen auf dem Brett, Wurf je Stufe.

func _plain(list: Array) -> Array:
	var out := []
	for item in list:
		out.append(item)
	return out

func _sorted(list: Array) -> Array:
	var out := _plain(list)
	out.sort()
	return out

func test_every_shape_fits_on_the_board() -> void:
	for shape: String in BossStamp.SHAPES:
		var stamp := BossStamp.make(shape, [])
		var lages := stamp.board_placements()
		assert_gt(lages.size(), 0, "%s paßt aufs Brett" % shape)
		for lage in lages:
			assert_eq((lage["cells"] as Array).size(), stamp.size())

func test_rotation_turns_clockwise_and_four_turns_return() -> void:
	var stamp := BossStamp.make(BossStamp.LINIE3, [])
	assert_eq(stamp.offsets(1), [Vector2i(0, 0), Vector2i(0, 1), Vector2i(0, 2)] as Array[Vector2i])
	assert_eq(stamp.offsets(4), stamp.offsets(0))
	var angle := BossStamp.make(BossStamp.WINKEL3, [])
	assert_eq(angle.offsets(1), [Vector2i(1, 0), Vector2i(0, 0), Vector2i(0, 1)] as Array[Vector2i])
	var turned := angle.rotated(1)
	assert_eq(turned.offsets(0), angle.offsets(1))

func test_a_pointer_turns_with_the_stamp() -> void:
	var stamp := BossStamp.make(BossStamp.PAAR, [StampNet.value_cell(2), BossStamp.pointer_cell(Vector2i(1, 0))])
	for turns in 4:
		var cells := stamp.board_cells(2, 2, 0, turns)
		var target := stamp.board_pointer_target(2, 2, 0, turns, 1)
		assert_eq(target - cells[1], cells[1] - cells[0], "geradeaus, nicht zurück")
	assert_eq(stamp.board_pointer_target(2, 2, 0, 0, 0), BossStamp.NO_CELL, "Augen-Zellen zeigen nirgends hin")

func test_the_summary_and_view() -> void:
	var material := DieMaterial.all()[0]
	var stamp := BossStamp.make(BossStamp.LINIE3, [StampNet.value_cell(3), StampNet.value_cell(7),
		StampNet.material_cell(material.id)])
	assert_eq(stamp.summary(), "3 Zellen · +10 Augen · %s" % material.display_name)
	var view := stamp.view()
	assert_eq(int(view["size"]), 3)
	assert_eq((view["cells"] as Array)[2]["material"], material.id)
	assert_eq((view["cells"] as Array)[0]["value"], 3)
	assert_eq(BossStamp.make(BossStamp.PUNKT, [StampNet.material_cell(material.id, 2)]).summary(),
		"1 Zelle · %s" % material.name_for(2), "die Stufe steht im Namen")
	assert_eq(int(((BossStamp.make(BossStamp.PUNKT, [StampNet.material_cell(material.id, 2)]).view()["cells"] as Array)[0])["level"]), 2)

# --- Größenklassen (2026-12-13) ------------------------------------------------------

func test_every_shape_has_a_class_that_matches_its_bounds() -> void:
	for shape: String in BossStamp.SHAPES:
		assert_true(BossStamp.SHAPE_CLASS.has(shape), "%s hat eine Klasse" % shape)
		assert_true(BossStamp.SHAPE_NAMES.has(shape), "%s hat einen Namen" % shape)
		var stamp := BossStamp.make(shape, [])
		var box := stamp.bounds()
		var wide := maxi(box.x, box.y)
		var expected := BossStamp.CLASS_MITTEL
		if wide >= 4:
			expected = BossStamp.CLASS_GROSS
		elif stamp.size() <= 3 and wide <= 3 and mini(box.x, box.y) <= 2:
			expected = BossStamp.CLASS_KLEIN
		assert_eq(BossStamp.shape_class(shape), expected, shape)
		assert_true((BossStamp.CLASS_SHAPES[expected] as Array).has(shape), "%s steht in seiner Klasse" % shape)

func test_the_new_shapes_carry_their_cells() -> void:
	var counts := {BossStamp.RING3: 8, BossStamp.QUADRAT: 4, BossStamp.S4: 4, BossStamp.U5: 5,
		BossStamp.ECKE5: 5, BossStamp.RING4: 12, BossStamp.BARREN: 8, BossStamp.TREPPE4: 7,
		BossStamp.BLITZ5: 5}
	for shape: String in counts:
		assert_eq((BossStamp.SHAPES[shape] as Array).size(), int(counts[shape]), shape)
	assert_eq(BossStamp.make(BossStamp.RING4, []).bounds(), Vector2i(4, 4))
	assert_eq(BossStamp.make(BossStamp.U5, []).bounds(), Vector2i(3, 2))

func test_every_shape_hangs_together_by_edges() -> void:
	for shape: String in BossStamp.SHAPES:
		var cells: Array = BossStamp.SHAPES[shape]
		var seen := {cells[0]: true}
		var open: Array = [cells[0]]
		while not open.is_empty():
			var at: Vector2i = open.pop_back()
			for d: Vector2i in BossStamp.DIRECTIONS:
				if cells.has(at + d) and not seen.has(at + d):
					seen[at + d] = true
					open.append(at + d)
		assert_eq(seen.size(), cells.size(), "%s hängt über Kanten zusammen" % shape)

func test_every_shape_rotates_into_valid_offsets() -> void:
	for shape: String in BossStamp.SHAPES:
		var stamp := BossStamp.make(shape, [])
		for turns in 4:
			var offs := stamp.offsets(turns)
			assert_eq(offs.size(), stamp.size(), shape)
			var low := Vector2i(99, 99)
			var seen := {}
			for at in offs:
				low = Vector2i(mini(low.x, at.x), mini(low.y, at.y))
				seen[at] = true
			assert_eq(low, Vector2i.ZERO, "%s Drehung %d liegt bei (0,0)" % [shape, turns])
			assert_eq(seen.size(), offs.size(), "%s Drehung %d ohne doppelte Zelle" % [shape, turns])
		assert_eq(_sorted(stamp.offsets(4)), _sorted(stamp.offsets(0)))

func test_cells_overlap() -> void:
	var a: Array[Vector2i] = [Vector2i(0, 0), Vector2i(1, 0)]
	var b: Array[Vector2i] = [Vector2i(1, 0), Vector2i(2, 0)]
	var c: Array[Vector2i] = [Vector2i(0, 1)]
	assert_true(BossStamp.cells_overlap(a, b))
	assert_false(BossStamp.cells_overlap(a, c))
	assert_false(BossStamp.cells_overlap(a, [] as Array[Vector2i]))

func test_card_rarities_pick_the_class() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 13
	var classes := [BossStamp.CLASS_KLEIN, BossStamp.CLASS_MITTEL, BossStamp.CLASS_GROSS,
		BossStamp.CLASS_GROSS]
	for rarity in 4:
		var seen := {}
		for i in 300:
			var stamp := BossStamp.roll_card(Engraving.CATEGORY_NUMBER, rarity, rng)
			if stamp.is_factor():
				continue
			assert_eq(BossStamp.shape_class(stamp.shape_id), String(classes[rarity]))
			seen[stamp.shape_id] = true
			var budget: Vector2i = BossStamp.CARD_RECIPES[rarity]["budget"]
			assert_between(int(stamp.cell_at(0)["value"]), BossStamp.card_value(budget.x, stamp.size()),
				BossStamp.card_value(budget.y, stamp.size()))
		assert_eq(seen.size(), (BossStamp.CLASS_SHAPES[classes[rarity]] as Array).size(),
			"jede Form der Klasse fällt")

## Faktoren: episch jeder dritte ×2 auf einer Zelle, legendär jeder zweite (×4 auf einer, ×2 auf zwei).
func test_factor_stamps_follow_the_rarity() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 17
	for rarity in [Pack.RARITY_COMMON, Pack.RARITY_RARE]:
		for i in 100:
			assert_false(BossStamp.roll_card(Engraving.CATEGORY_NUMBER, rarity, rng).is_factor())
	var epic := 0
	for i in 900:
		var stamp := BossStamp.roll_card(Engraving.CATEGORY_NUMBER, Pack.RARITY_EPIC, rng)
		if stamp.is_factor():
			epic += 1
			assert_eq(stamp.size(), 1)
			assert_eq(int(stamp.cell_at(0)["value"]), 2)
	assert_almost_eq(epic / 900.0, 1.0 / 3.0, 0.05)
	var kinds := {}
	var legendary := 0
	for i in 900:
		var stamp := BossStamp.roll_card(Engraving.CATEGORY_NUMBER, Pack.RARITY_LEGENDARY, rng)
		if stamp.is_factor():
			legendary += 1
			assert_true(stamp.uniform())
			kinds["%d×%d" % [stamp.size(), int(stamp.cell_at(0)["value"])]] = true
	assert_almost_eq(legendary / 900.0, 0.5, 0.05)
	assert_eq(kinds.keys().size(), 2)
	assert_true(kinds.has("1×4") and kinds.has("2×2"), str(kinds))

## Das Budget der Klasse teilt sich auf die Zellen: breit heißt flach, nie unter 1.
func test_the_budget_spreads_over_the_cells() -> void:
	assert_eq(BossStamp.card_value(4, 1), 4)
	assert_eq(BossStamp.card_value(12, 4), 3)
	assert_eq(BossStamp.card_value(12, 12), 1)
	assert_eq(BossStamp.card_value(2, 3), 1, "mindestens 1")
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in 200:
		var punkt := BossStamp.roll_card(Engraving.CATEGORY_NUMBER, Pack.RARITY_COMMON, rng)
		var rahmen := BossStamp.roll_card(Engraving.CATEGORY_NUMBER, Pack.RARITY_EPIC, rng)
		if punkt.size() == 1:
			assert_gt(int(punkt.cell_at(0)["value"]), 1, "ein Punkt bündelt sein Budget")
		if rahmen.shape_id == BossStamp.RING4 and not rahmen.is_factor():
			assert_eq(int(rahmen.cell_at(0)["value"]), 1, "der Rahmen ist breit und flach")

## EIN Wert je Stempel: jede gewürfelte Karte jeder Sorte und Seltenheit trägt in allen Zellen
## dieselbe Wirkung, Pfeil und Operator gibt es nur einzellig.
func test_every_card_carries_one_value() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	var sorts := [Engraving.CATEGORY_NUMBER, Engraving.CATEGORY_MATERIAL]
	for sort: String in sorts:
		for rarity in Pack.RARITIES:
			for i in 60:
				var stamp := BossStamp.roll_card(sort, rarity, rng)
				assert_true(stamp.uniform(), "%s Seltenheit %d: %s" % [sort, rarity, str(stamp.cells)])
				assert_false(BossStamp.is_special_kind(StampNet.kind_of(stamp.cell_at(0))))
	var cards: Array[Pack] = []
	for rarity in Pack.RARITIES:
		for pack_type: String in [Pack.TYPE_NUMBER, Pack.TYPE_MATERIAL]:
			cards.append(Pack.by_type(pack_type, rarity, rng))
	for op_id: String in StampNet.OPERATOR_IDS:
		cards.append(Pack.operator_pack(op_id, rng))
	for engraving in Engraving.all():
		cards.append(Pack.fixed_engraving_pack(engraving, 1, 0, rng, 3))
	for i in 40:
		cards.append(Pack.roll_special_pack())
	for card in cards:
		if card.stamp == null:
			continue
		assert_true(card.stamp.uniform(), "%s trägt EINE Wirkung" % card.display_name)
		if BossStamp.is_special_kind(StampNet.kind_of(card.stamp.cell_at(0))):
			assert_eq(card.stamp.size(), 1, "%s: Sonder-Wirkung nur einzellig" % card.display_name)
