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

func test_every_shape_has_a_name_and_a_class_and_fits_the_window() -> void:
	for shape: String in BossStamp.SHAPES:
		assert_true(BossStamp.SHAPE_NAMES.has(shape), "%s hat einen Namen" % shape)
		var box := BossStamp.make(shape, []).bounds()
		assert_lte(maxi(box.x, box.y), BossStamp.MAX_SPAN, "%s paßt ins Paket-Fenster" % shape)
	assert_eq(BossStamp.shape_class(BossStamp.WINKEL3), BossStamp.CLASS_KLEIN)
	assert_eq(BossStamp.shape_class(BossStamp.RING3), BossStamp.CLASS_MITTEL)
	assert_eq(BossStamp.shape_class(BossStamp.LINIE4), BossStamp.CLASS_GROSS)
	for shape_class: String in BossStamp.MATERIAL_SHAPES:
		for shape: String in BossStamp.MATERIAL_SHAPES[shape_class]:
			assert_eq(BossStamp.shape_class(shape), shape_class, shape)

## Jede Zellzahl von 1 bis 16 hat Formen, ab vier Zellen mindestens vier (16 = das volle Quadrat).
func test_every_size_has_enough_shapes() -> void:
	for count in range(1, 17):
		var shapes := BossStamp.shapes_of_size(count)
		assert_gt(shapes.size(), 0, "%d Zellen" % count)
		if count >= 4 and count < 16:
			assert_gte(shapes.size(), 4, "%d Zellen" % count)
		for shape: String in shapes:
			assert_eq((BossStamp.SHAPES[shape] as Array).size(), count)

## Keine Form doppelt, auch nicht gedreht.
func test_no_shape_is_a_turn_of_another() -> void:
	var seen := {}
	for shape: String in BossStamp.SHAPES:
		var stamp := BossStamp.make(shape, [])
		var keys: Array = []
		for turns in 4:
			keys.append(str(_sorted(stamp.offsets(turns))))
		keys.sort()
		assert_false(seen.has(keys[0]), "%s gleicht %s" % [shape, seen.get(keys[0], "")])
		seen[keys[0]] = shape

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

## Je Phänotyp und Seltenheit liegen Augen und Zellzahl in ihrer Spanne, und beide Enden fallen.
func test_number_stamps_stay_in_their_ranges() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 13
	for phenotype: String in BossStamp.NUMBER_RECIPES:
		for rarity in Pack.RARITIES:
			var rec := BossStamp.number_recipe(phenotype, rarity)
			var mags: Vector2i = rec["magnitude"]
			var sizes: Vector2i = rec["size"]
			var seen_mag := {}
			var seen_size := {}
			for i in 600:
				var stamp := BossStamp.roll_number(rarity, rng, phenotype)
				assert_true(stamp.uniform())
				assert_between(stamp.value(), mags.x, mags.y)
				assert_between(stamp.size(), sizes.x, sizes.y)
				seen_mag[stamp.value()] = true
				seen_size[stamp.size()] = true
			assert_eq(seen_mag.size(), mags.y - mags.x + 1, "%s %d: jede Augenzahl fällt" % [phenotype, rarity])
			assert_eq(seen_size.size(), sizes.y - sizes.x + 1, "%s %d: jede Zellzahl fällt" % [phenotype, rarity])

## Seltener heißt mehr Augen und mehr Zellen; Breit ist breiter und flacher, Hoch schmaler und höher.
func test_the_ranges_climb_with_rarity_and_phenotype() -> void:
	for phenotype: String in BossStamp.NUMBER_RECIPES:
		for rarity in range(1, Pack.RARITIES.size()):
			var low := BossStamp.number_recipe(phenotype, rarity - 1)
			var high := BossStamp.number_recipe(phenotype, rarity)
			assert_gte((high["magnitude"] as Vector2i).y, (low["magnitude"] as Vector2i).y)
			assert_gte((high["size"] as Vector2i).y, (low["size"] as Vector2i).y)
	for rarity in Pack.RARITIES:
		var normal := BossStamp.number_recipe(BossStamp.PHENO_NORMAL, rarity)
		var big := BossStamp.number_recipe(BossStamp.PHENO_BIG, rarity)
		var tall := BossStamp.number_recipe(BossStamp.PHENO_TALL, rarity)
		assert_gte((big["size"] as Vector2i).x, (normal["size"] as Vector2i).x)
		assert_gte((big["size"] as Vector2i).y, (normal["size"] as Vector2i).y)
		assert_lte((big["magnitude"] as Vector2i).y, (normal["magnitude"] as Vector2i).x)
		assert_lte((tall["size"] as Vector2i).y, (normal["size"] as Vector2i).x)
		assert_gte((tall["magnitude"] as Vector2i).x, (normal["magnitude"] as Vector2i).y)
	assert_eq(BossStamp.number_recipe(BossStamp.PHENO_NORMAL, Pack.RARITY_COMMON)["magnitude"], Vector2i(1, 3))
	assert_eq(BossStamp.number_recipe(BossStamp.PHENO_NORMAL, Pack.RARITY_LEGENDARY)["magnitude"], Vector2i(10, 20))
	assert_eq(BossStamp.number_recipe(BossStamp.PHENO_NORMAL, Pack.RARITY_LEGENDARY)["size"], Vector2i(8, 16))

## Der Ausgleich: viele Augen machen viele Zellen seltener, wenige häufiger, nie unmöglich.
func test_high_magnitude_makes_big_sizes_rarer() -> void:
	var span := Vector2i(8, 16)
	assert_almost_eq(BossStamp.deviation(20, Vector2i(10, 20)), 1.0, 0.001)
	assert_almost_eq(BossStamp.deviation(15, Vector2i(10, 20)), 0.0, 0.001)
	assert_almost_eq(BossStamp.deviation(3, Vector2i(3, 3)), 0.0, 0.001, "eine Spanne ohne Breite kippt nichts")
	assert_almost_eq(BossStamp.size_weight(16, span, 1.0), 1.0 - BossStamp.BALANCE, 0.001)
	assert_almost_eq(BossStamp.size_weight(8, span, 1.0), 1.0 + BossStamp.BALANCE, 0.001)
	assert_almost_eq(BossStamp.size_weight(16, span, 0.0), 1.0, 0.001)
	assert_gt(BossStamp.size_weight(16, span, -1.0), 1.0, "wenige Augen heben die große Zellzahl")
	assert_gt(BossStamp.size_weight(16, span, 1.0), 0.0, "das Beste bleibt möglich")
	var rng := RandomNumberGenerator.new()
	rng.seed = 29
	var high := [0, 0]
	var low := [0, 0]
	for i in 6000:
		var stamp := BossStamp.roll_number(Pack.RARITY_LEGENDARY, rng, BossStamp.PHENO_NORMAL)
		var bucket: Array = high if stamp.value() >= 18 else (low if stamp.value() <= 12 else [])
		if bucket.is_empty():
			continue
		bucket[0] += 1
		if stamp.size() >= 13:
			bucket[1] += 1
	assert_lt(float(high[1]) / float(high[0]), float(low[1]) / float(low[0]) - 0.1)

func test_every_phenotype_falls() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 31
	var seen := {}
	for i in 600:
		var key := BossStamp.roll_phenotype(rng)
		seen[key] = int(seen.get(key, 0)) + 1
	assert_eq(seen.size(), 3)
	assert_gt(int(seen[BossStamp.PHENO_NORMAL]), int(seen[BossStamp.PHENO_BIG]))
	assert_gt(int(seen[BossStamp.PHENO_NORMAL]), int(seen[BossStamp.PHENO_TALL]))

## Zahlen-Stempel sind nie Faktoren: die liegen im Sonderbestand.
func test_number_stamps_are_never_factors() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 17
	for rarity in Pack.RARITIES:
		for i in 200:
			assert_false(BossStamp.roll_card(Engraving.CATEGORY_NUMBER, rarity, rng).is_factor())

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
