extends GutTest
## Die Mulde unter dem Glasboden: Boden, Abfluß, Einlauf, Kraftfeld, Würfelschatten und das Öffnen des Glases.

const HALF := Vector2(7.6, 14.28)

func _body(frame := Rect2()) -> PotFloorBody:
	var body := PotFloorBody.new()
	add_child_autofree(body)
	var skin := ShaderMaterial.new()
	skin.shader = load("res://assets/shaders/display_glass_holes.gdshader")
	body.setup(HALF, skin, frame)
	return body

func _open() -> Vector2:
	return Vector2(DicePit.OPEN_HALF_X, DicePit.OPEN_HALF_Z)

func _shaft() -> Rect2:
	var half := Vector2(DicePit.PIT_HALF_X, DicePit.PIT_HALF_Z)
	return Rect2(-half, half * 2.0)

func test_dice_over_the_glass_cast_shadows_that_fade_with_height() -> void:
	var body := _body()
	assert_eq(body.dice_shadows(), 0)
	body.set_dice([body.to_global(Vector3(1.0, 1.0, 2.0)), body.to_global(Vector3(0.0, 40.0, 0.0))] as Array[Vector3])
	assert_eq(body.dice_shadows(), 1, "hoch oben fällt keiner")
	body.set_dice([] as Array[Vector3])
	assert_eq(body.dice_shadows(), 0)

func test_a_rail_fills_the_frame_around_the_bowl() -> void:
	var body := PotFloorBody.new()
	add_child_autofree(body)
	body.setup(_open(), null, _shaft())
	var box := (body.find_child("Rahmen", true, false) as MeshInstance3D).mesh.get_aabb()
	assert_almost_eq(box.position.y, PotFloorBody.RIM, 0.001, "flach auf Randhöhe")
	assert_almost_eq(box.end.x, _shaft().end.x, 0.1, "bis an den Schacht")
	assert_almost_eq(box.size.z, _shaft().size.y, 0.2)

func test_the_field_covers_the_whole_shaft_under_the_glass() -> void:
	var body := PotFloorBody.new()
	add_child_autofree(body)
	body.setup(_open(), null, _shaft())
	var box := (body.find_child("Kraftfeld", true, false) as MeshInstance3D).mesh.get_aabb()
	assert_almost_eq(box.size.x, _shaft().size.x, 0.01)
	assert_almost_eq(box.size.z, _shaft().size.y, 0.01)
	assert_gt(box.position.y, PotFloorBody.RIM, "über dem Rahmen")
	assert_lt(box.position.y, 0.0, "unter dem Glas")

func test_the_shell_is_built_once_with_one_flat_floor_and_a_drain() -> void:
	var body := _body()
	body.setup(HALF)
	for part: String in ["Schale", "Boden", "Kamm", "Abfluss", "Abflussring", "Einlauf", "Kraftfeld"]:
		assert_eq(body.find_children(part, "", true, false).size(), 1, part)
	var floor_box := (body.find_child("Boden", true, false) as MeshInstance3D).mesh.get_aabb()
	assert_almost_eq(floor_box.position.y, PotFloorBody.FLOOR_Y, 0.001)
	assert_almost_eq(floor_box.size.y, 0.0, 0.001, "eben bis in die Mitte")

func test_the_inlet_sits_in_the_upper_wall_in_every_style() -> void:
	var body := _body()
	var mouth := body.inlet_point()
	assert_lt(mouth.y, 0.0, "unter dem Glas")
	assert_gt(mouth.y, PotFloorBody.FLOOR_Y + 1.0, "hoch über dem Boden")
	assert_almost_eq(mouth.x, HALF.x, 0.001)
	for style in PotFloorBody.INLET_NAMES.size():
		body.set_inlet_style(style)
		assert_eq(body.find_children("Einlauf", "", false, false).size(), 1, PotFloorBody.INLET_NAMES[style])

func test_the_floor_knows_what_lies_on_it() -> void:
	assert_true(PotFloorBody.on_floor(Vector2.ZERO, HALF))
	assert_false(PotFloorBody.on_floor(HALF, HALF), "die Ecke liegt außerhalb des Ovals")

func test_the_glass_opens_and_hard_ends_it() -> void:
	var body := _body()
	assert_eq(body.glass_gap(), Rect2())
	body.open_glass(3.0)
	body.tick(PotFloorBody.GLASS_TIME + 0.1)
	assert_true(body.glass_gap().has_area(), "offen steht das Glas")
	assert_true(body.animating())
	assert_gt(body.drain(), 0.0)
	body.settle_hard()
	assert_false(body.animating())
	assert_eq(body.glass_gap(), Rect2())

func test_dice_dim_the_floor_and_cards_cover_it() -> void:
	var body := _body()
	body.set_dim(1.0)
	body.set_cover(true)
	body.settle_hard()
	assert_almost_eq(body.cover(), 1.0, 0.001)
	assert_almost_eq(body.veil(), 1.0, 0.001)
	body.set_cover(false)
	body.settle_hard()
	assert_almost_eq(body.veil(), PotFloorBody.VEIL_DICE, 0.001)
