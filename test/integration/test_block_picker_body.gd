extends GutTest
## Die Block-Tasten rechts der Grube.

const Drive := preload("res://test/stage_drive.gd")

func _run() -> GameRun:
	var run := GameRun.new_run()
	Drive.begin(run)
	return run

func _picker() -> BlockPickerBody:
	var body: BlockPickerBody = add_child_autofree(BlockPickerBody.new())
	body.setup(Vector3(3.0, 0.0, 5.0), Vector2(12.75, 6.1))
	return body

func _tones(run: GameRun) -> Array:
	return BlockPickerBody.model(run.stage_state()).map(func(k: Dictionary) -> String: return k["tone"])

func test_the_model_follows_the_uses() -> void:
	var run := _run()
	run.block_uses[0] = 1
	run.block_uses[2] = 0
	run.choose_block(1)
	assert_eq(_tones(run), ["ready", "chosen", "empty"])
	var model := BlockPickerBody.model(run.stage_state())
	assert_eq(model[0]["left"], 1)
	assert_false(model[2]["live"], "ein leerer Block läßt sich nicht wählen")

func test_an_open_hand_locks_the_keys() -> void:
	var run := _run()
	run.choose_block(0)
	run.hand_open = true
	assert_eq(_tones(run), ["chosen", "locked", "locked"])
	for key in BlockPickerBody.model(run.stage_state()):
		assert_false(key["live"])

func test_before_the_stage_every_block_is_full_but_locked() -> void:
	for key in BlockPickerBody.model(GameRun.new_run().stage_state()):
		assert_eq(key["left"], GameRun.USES_PER_BLOCK)
		assert_eq(key["tone"], "locked")

func test_every_key_is_hit_at_its_own_place() -> void:
	var body := _picker()
	body.seat(_run().stage_state(), true)
	for i in BlockPickerBody.COUNT:
		assert_eq(body.hit(body.to_global(body.key_at(i))), i)
		assert_true(body.live(i))
		assert_lte(absf(body.key_at(i).x) + body.key_half().x, body.half.x + 0.001, "Taste %d liegt in der Säule" % i)
	assert_eq(body.hit(body.global_position + Vector3(0.0, 0.0, body.half.y + 1.0)), -1)

## Lesbar: bei 1280 × 720 bringt die Grube rund 15 Bildschirm-px je Welt.
func test_the_digit_is_readable() -> void:
	var body := _picker()
	assert_gt(body.digit_height() * 15.0, 10.0)
	assert_lt(body.digit_height(), body.key_half().x * 2.0 - BlockPickerBody.RIM_CHOSEN * 2.0, "die Ziffer paßt in die Kappe")
	assert_lt(BlockPickerBody.LAMP_BEZEL, body.key_half().x - BlockPickerBody.RIM_CHOSEN, "die Lampe auch")

func test_settle_hard_lifts_a_pressed_key() -> void:
	var body := _picker()
	body.seat(_run().stage_state(), true)
	var rest := body.get_child(0).get_child_count()
	body.press(0)
	body.tick(BlockPickerBody.PRESS_TIME * 0.5)
	body.settle_hard()
	assert_eq(body.get_child(0).get_child_count(), rest)
	assert_eq(body.shown().size(), BlockPickerBody.COUNT)

func test_a_given_block_is_empty_in_shop_and_stage() -> void:
	for phase: String in ["shop", "running"]:
		var key: Dictionary = BlockPickerBody.model({"phase": phase, "uses_left": [2, 2, 2], "retired": [1]})[1]
		assert_eq([key["left"], key["tone"], key["live"]], [0, "empty", false], phase)

func test_the_encore_shows_its_word_instead_of_the_lamps() -> void:
	var body := _picker()
	var state := {"phase": "running", "uses_left": [1, 0, 1], "retired": [1], "chosen_block": 0, "encore": GameRun.ENCORE_OPEN}
	body.seat(state, true)
	for i in BlockPickerBody.COUNT:
		var word := body.get_node("Block%d/Zugabe" % (i + 1)) as Label3D
		assert_eq([word.visible, (body.get_node("Block%d/Lampen" % (i + 1)) as Node3D).visible], [i != 1, i == 1])
		var wide := word.font.get_string_size(word.text, HORIZONTAL_ALIGNMENT_LEFT, -1, word.font_size).x * word.pixel_size
		assert_lt(absf(word.position.z) + wide * 0.5, body.key_half().y - BlockPickerBody.RIM_CHOSEN, "das Wort paßt in die Kappe")
		var digit_end := BlockPickerBody.DIGIT_AT + body.digit_height() * 0.35
		assert_gt(BlockPickerBody.LAMP_MID - wide * 0.5, digit_end, "und berührt die Ziffer nicht")
	state["encore"] = ""
	body.seat(state)
	assert_false((body.get_node("Block1/Zugabe") as Label3D).visible)
