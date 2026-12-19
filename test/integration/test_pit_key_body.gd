extends GutTest
## Die Tasten der Grube auf dem Rahmen.

func _key() -> PitKeyBody:
	var key := PitKeyBody.new()
	add_child_autofree(key)
	key.setup()
	return key

func test_words_split_the_button_text() -> void:
	assert_eq(PitKeyBody.words("Nehmen · 180"), {"line": "NEHMEN", "sub": "180"})
	assert_eq(PitKeyBody.words("Würfeln"), {"line": "WÜRFELN", "sub": ""})

func test_seat_writes_text_and_light() -> void:
	var key := _key()
	assert_eq(key.line_text(), "", "ohne Zustand dunkel und stumm")
	assert_false(key.live())
	key.seat({"shown": true, "enabled": true, "text": "Neuwurf (2) · Topf!", "color": Color.GREEN})
	assert_eq(key.line_text(), "NEUWURF (2)")
	assert_eq(key.sub_text(), "Topf!")
	assert_true(key.live())
	key.seat({"shown": true, "enabled": false, "text": "Nehmen", "color": Color.GOLD})
	assert_false(key.live(), "gesperrt nimmt sie keinen Druck")
	key.seat({"shown": false})
	assert_eq(key.line_text(), "")

func test_hit_measures_the_cap() -> void:
	var key := _key()
	key.global_position = Vector3(-6.0, 0.2, 11.7)
	assert_true(key.hit(Vector3(-6.0, 0.6, 11.7)))
	assert_true(key.hit(Vector3(-6.0 + PitKeyBody.HALF.x - 0.05, 0.6, 11.7)))
	assert_false(key.hit(Vector3(-6.0, 0.6, 11.7 + PitKeyBody.HALF.y + 0.2)))

func test_a_press_dips_and_returns() -> void:
	var key := _key()
	key.press()
	key.tick(PitKeyBody.PRESS_TIME * 0.5)
	assert_lt((key.get_node("Kappe") as Node3D).position.y, -0.05)
	key.tick(PitKeyBody.PRESS_TIME)
	assert_almost_eq((key.get_node("Kappe") as Node3D).position.y, 0.0, 0.001)

func test_the_keys_fit_the_corners_of_the_frame() -> void:
	assert_lt(PitKeyBody.HALF.x * 2.0 + PitKeyBody.SEAM_GROW * 2.0, DicePit.PIT_HALF_X - DicePit.OPEN_HALF_X + 1.6)
	assert_lt(PitKeyBody.HALF.y, 2.75)
