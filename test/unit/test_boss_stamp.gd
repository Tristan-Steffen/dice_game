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

func test_the_roll_follows_the_recipes() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var specials := {DealClause.Tier.TWO: 0, DealClause.Tier.THREE: 0}
	var seconds := 0
	var rolls := 400
	for tier: int in [DealClause.Tier.ONE, DealClause.Tier.TWO, DealClause.Tier.THREE]:
		var recipe: Dictionary = BossStamp.STAMP_RECIPES[tier]
		for i in rolls:
			var stamp := BossStamp.roll(tier, 1.0, rng)
			assert_between(stamp.size(), recipe["cells"].x, recipe["cells"].y)
			assert_true(BossStamp.SIZE_SHAPES[stamp.size()].has(stamp.shape_id))
			assert_between(stamp.eye_total(), recipe["eyes"].x, recipe["eyes"].y)
			assert_lt(stamp.special_count(), stamp.size(), "mindestens eine Augen-Zelle")
			for c in stamp.size():
				var cell := stamp.cell_at(c)
				var kind := StampNet.kind_of(cell)
				if kind == StampNet.KIND_VALUE:
					assert_gt(int(cell["value"]), 0)
				else:
					assert_true((recipe["kinds"] as Dictionary).has(kind), "%s erlaubt auf Stufe %d" % [kind, tier])
			if tier == DealClause.Tier.ONE:
				assert_eq(stamp.special_count(), 0)
			elif stamp.size() >= 2:
				assert_gte(stamp.special_count(), 1, "ab zwei Zellen eine Sonder-Zelle sicher")
			else:
				assert_eq(stamp.special_count(), 0, "eine einzelne Zelle trägt die Augen")
			if tier == DealClause.Tier.THREE and stamp.special_count() >= 2:
				seconds += 1
			if tier != DealClause.Tier.ONE and stamp.special_count() > 0:
				specials[tier] += 1
	# Risiko: alle ab zwei Zellen (3 von 4 Größen); Knebel: ab drei Zellen mit 75 %.
	assert_between(float(specials[DealClause.Tier.TWO]) / rolls, 0.65, 0.85)
	assert_between(float(seconds) / rolls, 0.35, 0.55)

func test_every_size_appears() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	var sizes := {}
	for i in 300:
		sizes[BossStamp.roll(DealClause.Tier.THREE, 1.0, rng).size()] = true
	assert_eq(_sorted(sizes.keys()), [1, 2, 3, 4, 5], "der Knebel kennt eins bis fünf Zellen")

func test_a_veredelung_needs_a_material_to_find() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 9
	var doped := 0
	for i in 400:
		var stamp := BossStamp.roll(DealClause.Tier.THREE, 1.0, rng, false)
		for c in stamp.size():
			assert_ne(StampNet.kind_of(stamp.cell_at(c)), StampNet.KIND_DOPE, "ohne Material keine Veredelung")
		stamp = BossStamp.roll(DealClause.Tier.THREE, 1.0, rng, true)
		for c in stamp.size():
			if StampNet.kind_of(stamp.cell_at(c)) == StampNet.KIND_DOPE:
				doped += 1
	assert_gt(doped, 0, "mit Material darf sie fallen")

func test_factors_and_pointers_appear_on_big_deals() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 13
	var kinds := {}
	for i in 400:
		var stamp := BossStamp.roll(DealClause.Tier.THREE, 1.0, rng)
		for c in stamp.size():
			kinds[StampNet.kind_of(stamp.cell_at(c))] = true
	assert_true(kinds.has(StampNet.KIND_FACTOR))
	assert_true(kinds.has(StampNet.KIND_POINTER))

func test_a_pointer_turns_with_the_stamp() -> void:
	var stamp := BossStamp.make(BossStamp.PAAR, [StampNet.value_cell(2), BossStamp.pointer_cell(Vector2i(1, 0))])
	for turns in 4:
		var cells := stamp.board_cells(2, 2, 0, turns)
		var target := stamp.board_pointer_target(2, 2, 0, turns, 1)
		assert_eq(target - cells[1], cells[1] - cells[0], "geradeaus, nicht zurück")
	assert_eq(stamp.board_pointer_target(2, 2, 0, 0, 0), BossStamp.NO_CELL, "Augen-Zellen zeigen nirgends hin")

func test_the_eyes_grow_with_the_frame() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for i in 50:
		var stamp := BossStamp.roll(DealClause.Tier.ONE, 3.0, rng)
		assert_between(stamp.eye_total(), 9, 15)

func test_the_summary_and_view() -> void:
	var material := DieMaterial.all()[0]
	var stamp := BossStamp.make(BossStamp.LINIE3, [StampNet.value_cell(3), StampNet.value_cell(7),
		StampNet.material_cell(material.id)])
	assert_eq(stamp.summary(), "3 Zellen · +10 Augen · %s" % material.display_name)
	var view := stamp.view()
	assert_eq(int(view["size"]), 3)
	assert_eq((view["cells"] as Array)[2]["material"], material.id)
	assert_eq((view["cells"] as Array)[0]["value"], 3)
	assert_eq(BossStamp.make(BossStamp.PUNKT, [StampNet.dope_cell()]).summary(), "1 Zelle · Veredelung")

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
	var counts := {BossStamp.RING3: 8, BossStamp.X3: 5, BossStamp.RAUTE3: 4, BossStamp.U5: 5,
		BossStamp.ECKE5: 5, BossStamp.RING4: 12, BossStamp.SCHACH4: 8, BossStamp.DIAG4: 4,
		BossStamp.X4: 8}
	for shape: String in counts:
		assert_eq((BossStamp.SHAPES[shape] as Array).size(), int(counts[shape]), shape)
	assert_eq(BossStamp.make(BossStamp.RING4, []).bounds(), Vector2i(4, 4))
	assert_eq(BossStamp.make(BossStamp.U5, []).bounds(), Vector2i(3, 2))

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

func test_card_tiers_pick_the_class() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 13
	var classes := [BossStamp.CLASS_KLEIN, BossStamp.CLASS_MITTEL, BossStamp.CLASS_GROSS]
	for tier in 3:
		var seen := {}
		for i in 200:
			var stamp := BossStamp.roll_card(Engraving.CATEGORY_NUMBER, tier, rng)
			assert_eq(BossStamp.shape_class(stamp.shape_id), String(classes[tier]))
			seen[stamp.shape_id] = true
			var values: Vector2i = BossStamp.CARD_RECIPES[tier]["values"]
			for c in stamp.size():
				assert_between(int(stamp.cell_at(c)["value"]), values.x, values.y)
		assert_eq(seen.size(), (BossStamp.CLASS_SHAPES[classes[tier]] as Array).size(),
			"jede Form der Klasse fällt")
