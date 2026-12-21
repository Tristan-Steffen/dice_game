extends GutTest
## CardStamping: die EINE Buchung eines Stempels aufs BRETT eines Blocks.

func _die(value := 3) -> DieDefinition:
	return DieDefinition.fixed(value, "fest")

func _block(value := 3) -> Array:
	var out: Array = []
	for i in 6:
		out.append(_die(value))
	return out

func _punkt(cell: Dictionary) -> BossStamp:
	return BossStamp.make(BossStamp.PUNKT, [cell])

## Ein Punkt auf Würfel slot, Seite face.
func _at(dice: Array, stamp: BossStamp, slot: int, face: int, terms := {}) -> Dictionary:
	return CardStamping.apply_board(dice, stamp, slot, face, 0, 0, terms)

func test_an_invalid_placement_books_nothing() -> void:
	var dice := _block()
	var result := _at(dice, _punkt(StampNet.value_cell(4)), 9, 0)
	assert_false(result["valid"])
	assert_eq((dice[0] as DieDefinition).faces[0], 3)
	assert_false(_at(dice, null, 0, 0)["valid"], "ohne Stempel keine Lage")

func test_a_missing_die_makes_the_placement_invalid() -> void:
	var dice := _block()
	dice[2] = null
	assert_false(_at(dice, _punkt(StampNet.value_cell(4)), 2, 0)["valid"])

func test_eyes_add_on_every_hit_face() -> void:
	var dice := _block()
	var stamp := BossStamp.make(BossStamp.PAAR, [StampNet.value_cell(2), StampNet.value_cell(5)])
	var result := CardStamping.apply_board(dice, stamp, 0, 0, 0, 0)
	assert_true(result["valid"])
	for i in 2:
		var hit: Dictionary = result["hits"][i]
		var die: DieDefinition = dice[int(hit["slot"])]
		assert_eq(die.faces[int(hit["face"])], 3 + [2, 5][i])

## Ein Stempel mit EINEM Wert schreibt auf jede getroffene Seite dasselbe.
func test_one_value_lands_on_every_hit_face() -> void:
	var dice := _block()
	var material := DieMaterial.all()[0]
	var stamp := BossStamp.filled(StampNet.material_cell(material.id), 3)
	var result := CardStamping.apply_board(dice, stamp, 1, 2, 0, 0)
	assert_true(result["valid"])
	assert_eq((result["hits"] as Array).size(), 3)
	for hit: Dictionary in result["hits"]:
		assert_eq((dice[int(hit["slot"])] as DieDefinition).materials[int(hit["face"])], material.id)

func test_the_doubler_doubles_like_a_factor() -> void:
	var dice := _block(4)
	_at(dice, BossStamp.operator_card(StampNet.OP_DOUBLER), 1, 2)
	assert_eq((dice[1] as DieDefinition).faces[2], 8)
	var other := _block(4)
	_at(other, BossStamp.factor_card(2), 1, 2)
	assert_eq((other[1] as DieDefinition).faces[2], 8, "Verdoppler-Karte = Faktor ×2")

func test_the_mirror_copies_the_eyes_to_the_opposite_face_of_the_same_die() -> void:
	var dice := _block(1)
	var die: DieDefinition = dice[3]
	die.faces[1] = 9
	var result := _at(dice, BossStamp.operator_card(StampNet.OP_MIRROR), 3, 1)
	var other := DieDefinition.opposite_face(1)
	assert_eq(die.faces[other], 9)
	assert_eq(result["targets"][0], {"slot": 3, "face": other})
	assert_true((result["touched"] as Array).has({"slot": 3, "face": other}))
	assert_eq((dice[2] as DieDefinition).faces[other], 1, "der Nachbar bleibt")

func test_the_raster_rounds_only_its_face() -> void:
	var dice := _block(12)
	_at(dice, BossStamp.operator_card(StampNet.OP_RASTER, 6), 0, 0)
	assert_eq((dice[0] as DieDefinition).faces[0], 16)
	assert_eq((dice[0] as DieDefinition).faces[1], 12, "die übrigen Seiten bleiben")

func test_the_prism_spreads_the_material_on_its_own_die() -> void:
	var dice := _block()
	var die: DieDefinition = dice[0]
	die.set_face_material(0, DieMaterial.RUBY, 2)
	_at(dice, BossStamp.operator_card(StampNet.OP_PRISM), 0, 0)
	for n in DieDefinition.adjacent_faces(0):
		assert_eq(die.materials[n], DieMaterial.RUBY)
		assert_eq(die.material_level(n), 2, "samt Stufe")
	assert_eq(die.materials[DieDefinition.opposite_face(0)], "", "die Gegenseite nicht")
	assert_eq((dice[1] as DieDefinition).materials[0], "", "der Nachbar-Würfel nicht")

func test_the_prism_keeps_a_higher_level_of_the_same_material() -> void:
	var dice := _block()
	var die: DieDefinition = dice[0]
	die.set_face_material(0, DieMaterial.RUBY, 1)
	var neighbors := DieDefinition.adjacent_faces(0)
	die.set_face_material(neighbors[0], DieMaterial.RUBY, 3)
	die.set_face_material(neighbors[1], DieMaterial.GOLD, 3)
	_at(dice, BossStamp.operator_card(StampNet.OP_PRISM), 0, 0)
	assert_eq(die.material_level(neighbors[0]), 3, "dasselbe Material behält Stufe 3")
	assert_eq(die.materials[neighbors[1]], DieMaterial.RUBY)
	assert_eq(die.material_level(neighbors[1]), 1, "fremdes Material wird samt Stufe überschrieben")

# --- Material-Zellen: die Stufen-Regel -------------------------------------------

func _material(id: String, level := 1) -> BossStamp:
	return _punkt(StampNet.material_cell(id, level))

func test_a_material_cell_gives_a_naked_face_its_level() -> void:
	var dice := _block()
	_at(dice, _material(DieMaterial.GOLD, 2), 0, 0)
	assert_eq((dice[0] as DieDefinition).materials[0], DieMaterial.GOLD)
	assert_eq((dice[0] as DieDefinition).material_level(0), 2)

func test_a_foreign_material_is_overwritten_with_the_cell_level() -> void:
	var dice := _block()
	var die: DieDefinition = dice[0]
	die.set_face_material(0, DieMaterial.RUBY, 3)
	var result := _at(dice, _material(DieMaterial.GOLD, 1), 0, 0)
	assert_eq(die.materials[0], DieMaterial.GOLD)
	assert_eq(die.material_level(0), 1, "die fremde Stufe ist verloren")
	assert_true((result["fizzled"] as Array).is_empty())

func test_the_same_material_rises_one_level() -> void:
	var dice := _block()
	var die: DieDefinition = dice[0]
	die.set_face_material(0, DieMaterial.RUBY, 1)
	_at(dice, _material(DieMaterial.RUBY, 1), 0, 0)
	assert_eq(die.material_level(0), 2, "Stempel 1 macht aus 1 eine 2")
	_at(dice, _material(DieMaterial.RUBY, 2), 0, 0)
	assert_eq(die.material_level(0), 3, "Stempel 2 macht aus 2 eine 3")

func test_a_level_two_cell_raises_a_level_one_face_by_one_only() -> void:
	var dice := _block()
	var die: DieDefinition = dice[0]
	die.set_face_material(0, DieMaterial.RUBY, 1)
	_at(dice, _material(DieMaterial.RUBY, 2), 0, 0)
	assert_eq(die.material_level(0), 2)

func test_a_weaker_cell_fizzles_on_the_same_material() -> void:
	var dice := _block()
	var die: DieDefinition = dice[0]
	die.set_face_material(0, DieMaterial.RUBY, 2)
	var result := _at(dice, _material(DieMaterial.RUBY, 1), 0, 0)
	assert_eq(die.material_level(0), 2, "Stempel 1 hebt keine 2")
	assert_eq(String(result["fizzled"][0]["reason"]), CardStamping.FIZZLE_LEVEL)

func test_level_three_is_the_end() -> void:
	var dice := _block()
	var die: DieDefinition = dice[0]
	die.set_face_material(0, DieMaterial.RUBY, 3)
	var result := _at(dice, _material(DieMaterial.RUBY, 2), 0, 0)
	assert_eq(die.material_level(0), 3)
	assert_eq(String(result["fizzled"][0]["reason"]), CardStamping.FIZZLE_LEVEL)

func test_the_prism_fizzles_on_a_naked_face() -> void:
	var result := _at(_block(), BossStamp.operator_card(StampNet.OP_PRISM), 0, 0)
	assert_eq(String(result["fizzled"][0]["reason"]), CardStamping.FIZZLE_NAKED)

func test_a_dead_operator_fizzles() -> void:
	var dice := _block()
	var result := _at(dice, BossStamp.operator_card("collector"), 0, 0)
	assert_eq(String(result["fizzled"][0]["reason"]), CardStamping.FIZZLE_OPERATOR)
	assert_eq((dice[0] as DieDefinition).faces[0], 3)

func test_the_soldering_iron_adds_the_pointer() -> void:
	var dice := _block(2)
	(dice[0] as DieDefinition).faces[0] = 5
	_at(dice, BossStamp.pointer_card(Vector2i(1, 0)), 0, 0, {"pointer_add": true})
	assert_eq((dice[1] as DieDefinition).faces[0], 7, "der Pfeil nach rechts trifft den Nachbar-Würfel")
