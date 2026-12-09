extends GutTest
## CardStamping: die EINE Buchung eines Stempels auf einen Würfel, für Boss und Karte.

func _die(value := 3) -> DieDefinition:
	return DieDefinition.fixed(value, "fest")

func _punkt(cell: Dictionary) -> BossStamp:
	return BossStamp.make(BossStamp.PUNKT, [cell])

func test_an_invalid_placement_books_nothing() -> void:
	var die := _die()
	var result := CardStamping.apply(die, _punkt(StampNet.value_cell(4)), 9, 0, 0)
	assert_false(result["valid"])
	assert_eq(die.faces[0], 3)
	assert_false(CardStamping.apply(die, null, 0, 0, 0)["valid"], "ohne Stempel keine Lage")

func test_eyes_add_on_every_hit_face() -> void:
	var die := _die()
	var stamp := BossStamp.make(BossStamp.PAAR, [StampNet.value_cell(2), StampNet.value_cell(5)])
	var result := CardStamping.apply(die, stamp, 0, 0, 0)
	assert_true(result["valid"])
	var faces: Array = result["faces"]
	assert_eq(die.faces[faces[0]], 5)
	assert_eq(die.faces[faces[1]], 8)

func test_the_doubler_doubles_like_a_factor() -> void:
	var die := _die(4)
	CardStamping.apply(die, BossStamp.operator_card(StampNet.OP_DOUBLER), 2, 0, 0)
	assert_eq(die.faces[2], 8)
	var other := _die(4)
	CardStamping.apply(other, BossStamp.factor_card(2), 2, 0, 0)
	assert_eq(other.faces[2], 8, "Verdoppler-Karte = Faktor ×2")

func test_the_mirror_copies_the_eyes_to_the_opposite_face() -> void:
	var die := _die(1)
	die.faces[1] = 9
	var result := CardStamping.apply(die, BossStamp.operator_card(StampNet.OP_MIRROR), 1, 0, 0)
	assert_eq(die.faces[DieDefinition.opposite_face(1)], 9)
	assert_eq(int(result["targets"][0]), DieDefinition.opposite_face(1))
	assert_true((result["touched"] as Array).has(DieDefinition.opposite_face(1)))

func test_the_raster_rounds_only_its_face() -> void:
	var die := _die(12)
	CardStamping.apply(die, BossStamp.operator_card(StampNet.OP_RASTER, 6), 0, 0, 0)
	assert_eq(die.faces[0], 16)
	assert_eq(die.faces[1], 12, "die übrigen Seiten bleiben")

func test_the_prism_spreads_the_material_to_the_neighbours() -> void:
	var die := _die()
	die.set_face_material(0, "ruby")
	die.dope(0)
	CardStamping.apply(die, BossStamp.operator_card(StampNet.OP_PRISM), 0, 0, 0)
	for n in DieDefinition.adjacent_faces(0):
		assert_eq(die.materials[n], "ruby")
		assert_eq(die.material_level(n), DieMaterial.MAX_LEVEL, "samt Veredelung")
	assert_eq(die.materials[DieDefinition.opposite_face(0)], "", "die Gegenseite nicht")

func test_the_prism_fizzles_on_a_naked_face() -> void:
	var result := CardStamping.apply(_die(), BossStamp.operator_card(StampNet.OP_PRISM), 0, 0, 0)
	assert_eq(String(result["fizzled"][0]["reason"]), CardStamping.FIZZLE_NAKED)

func test_a_dead_operator_fizzles() -> void:
	var die := _die()
	var result := CardStamping.apply(die, BossStamp.operator_card("collector"), 0, 0, 0)
	assert_eq(String(result["fizzled"][0]["reason"]), CardStamping.FIZZLE_OPERATOR)
	assert_eq(die.faces[0], 3)

func test_a_duplicate_rune_moves_to_a_free_slot_with_the_vacuum() -> void:
	var die := _die()
	die.essence_id = Essence.VACUUM
	var rune_id: String = Rune.all()[0].id
	die.set_rune(0, rune_id)
	CardStamping.apply(die, _punkt(StampNet.rune_cell(rune_id)), 0, 0, 0)
	assert_eq(die.second_runes[0], rune_id)

func test_the_soldering_iron_adds_the_pointer() -> void:
	var die := _die(2)
	die.faces[0] = 5
	var stamp := BossStamp.pointer_card(Vector2i(1, 0))
	var to := stamp.pointer_target(0, 0, 0, 0)
	CardStamping.apply(die, stamp, 0, 0, 0, {"pointer_add": true})
	assert_eq(die.faces[to], 7)

func test_the_boss_preview_still_matches_the_booking() -> void:
	var run := GameRun.new_run()
	var stamp := BossStamp.make(BossStamp.WINKEL3, [StampNet.value_cell(3), StampNet.factor_cell(2),
		BossStamp.pointer_cell(Vector2i(1, 0))], DealClause.Tier.TWO)
	run.route_offers = [{GameRun.CARD_TIER: DealClause.Tier.TWO, GameRun.CARD_STAMP: stamp}] as Array[Dictionary]
	var preview := run.stamp_preview(0, 0, 0, 0)
	assert_true(preview["valid"])
	assert_true(run.take_route(0, 0, 0, 0))
	for f in 6:
		assert_eq(run.boss_die.faces[f], int(preview["after"][f]["value"]), "Seite %d" % f)
