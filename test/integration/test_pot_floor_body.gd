extends GutTest
## Der Schacht unter dem Glas der Grube: Rahmen, Kraftfeld, Würfelschatten, Alarm und das Öffnen des Glases.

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

func test_the_frame_fills_the_shaft_around_the_opening() -> void:
	var body := PotFloorBody.new()
	add_child_autofree(body)
	body.setup(_open(), null, _shaft())
	for part: String in ["Boden", "Kraftfeld", "PitFloor"]:
		assert_eq(body.find_children(part, "", true, false).size(), 1, part)
	assert_gt(_shaft().size.x, _open().x * 2.0, "ringsum bleibt Rahmen")

func test_the_field_covers_the_whole_shaft_under_the_glass() -> void:
	var body := PotFloorBody.new()
	add_child_autofree(body)
	body.setup(_open(), null, _shaft())
	var field := body.find_child("Kraftfeld", true, false) as MeshInstance3D
	var box := field.transform * field.mesh.get_aabb()
	assert_almost_eq(box.size.x, _shaft().size.x, 0.01)
	assert_almost_eq(box.size.z, _shaft().size.y, 0.01)
	assert_gt(box.position.y, PotFloorBody.RIM, "über dem Rahmen")
	assert_lt(box.position.y, 0.0, "unter dem Glas")

## FUMBLE: der Rand glüht, hart ist er sofort wieder ruhig.
func test_the_alarm_fades_and_hard_ends_it() -> void:
	var body := _body()
	assert_gt(body.alarm(), 0.0)
	assert_true(body.animating())
	body.settle_hard()
	assert_false(body.animating())

func test_the_glass_opens_and_hard_ends_it() -> void:
	var body := _body()
	assert_eq(body.glass_gap(), Rect2())
	body.open_glass(3.0)
	body.tick(PotFloorBody.GLASS_TIME + 0.1)
	assert_true(body.glass_gap().has_area(), "offen steht das Glas")
	assert_true(body.animating())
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
	assert_almost_eq(body.veil(), PotFloorBody.VEIL_BUSY, 0.001)
