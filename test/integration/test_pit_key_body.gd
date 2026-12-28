extends GutTest
## Die Tasten der Grube auf dem Rahmen.

func _key() -> PitKeyBody:
	var key := PitKeyBody.new()
	add_child_autofree(key)
	key.setup("WÜRFELN")
	return key

func test_the_key_shows_only_its_word() -> void:
	var key := _key()
	assert_eq(key.line_text(), "WÜRFELN")
	assert_false(key.live(), "ohne Zustand dunkel")
	key.seat({"shown": true, "enabled": true, "color": Color.GREEN})
	assert_eq(key.line_text(), "WÜRFELN", "kein Zusatz, was auch immer der Knopf sagt")
	assert_true(key.live())
	key.seat({"shown": true, "enabled": false, "color": Color.GOLD})
	assert_false(key.live(), "gesperrt nimmt sie keinen Druck")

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
	assert_lt(PitKeyBody.HALF.y, 2.1, "nur so breit wie ihr Wort")

## NEHMEN wird zwischen den Händen BOSS RUFEN: dieselbe Taste, die Schrift paßt sich an.
func test_the_word_changes_and_still_fits_the_cap() -> void:
	var key := _key()
	for word: String in ["NEHMEN", "BOSS RUFEN", "NEHMEN"]:
		key.seat({"shown": true, "enabled": true, "word": word, "color": CasinoStyle.BOSS_COLOR}, true)
		assert_eq(key.line_text(), word)
		assert_gt(key.word_width(), 0.0)
		assert_lt(key.word_width(), PitKeyBody.HALF.y * 2.0, "%s paßt auf die Kappe" % word)
