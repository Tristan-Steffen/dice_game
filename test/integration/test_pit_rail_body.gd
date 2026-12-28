extends GutTest
## Die Anzeigen auf dem Grubenrahmen: Hand-Zähler und Fumble-Lampen; idempotentes seat, harter Weg = Endzustand.

func _body() -> PitRailBody:
	var body := PitRailBody.new()
	add_child_autofree(body)
	body.setup()
	return body

func test_the_hand_counter_stands_left_of_the_lamps() -> void:
	var body := _body()
	assert_eq(body.hand_text(), "")
	body.set_hand("8 HÄNDE", -13.5)
	assert_eq(body.hand_text(), "8 HÄNDE")
	var label := body.find_child("Hand", true, false) as Label3D
	assert_lt(body.to_local(label.global_position).z, PitRailBody.lamp_at(0).z)
	body.set_hand("", -13.5)
	assert_eq(body.hand_text(), "")

func test_the_lamps_fit_the_head_rail() -> void:
	assert_lt(PitRailBody.LAMP_RADIUS * 2.0, DicePit.RAIL)
	assert_almost_eq(PitRailBody.lamp_at(0).z, -PitRailBody.lamp_at(PitRailBody.LAMPS - 1).z, 0.001, "mittig auf dem Rahmen")

func test_the_lamps_count_the_fumbles() -> void:
	var body := _body()
	for n in PitRailBody.LAMPS + 1:
		body.seat({"fumbles": n}, true)
		assert_eq(body.lamps_lit(), n)
		for i in PitRailBody.LAMPS:
			assert_eq(body.lamp_color(i), PitRailBody.LAMP_ON if i < n else PitRailBody.LAMP_OFF, "Lampe %d bei %d" % [i, n])

func test_a_new_fumble_flashes_and_a_new_stage_puts_all_out() -> void:
	var body := _body()
	body.seat({"fumbles": 2}, true)
	body.seat({"fumbles": 3})
	assert_gt(body.lamp_color(2).r, PitRailBody.LAMP_ON.r, "die neue blitzt")
	assert_eq(body.lamp_color(1), PitRailBody.LAMP_ON, "die alten stehen")
	body.settle_hard()
	assert_eq(body.lamp_color(2), PitRailBody.LAMP_ON, "hart steht sie")
	body.seat({}, true)
	assert_eq(body.lamps_lit(), 0)
	assert_eq(body.lamp_color(0), PitRailBody.LAMP_OFF)

func test_the_next_lamp_glows_only_under_threat() -> void:
	var body := _body()
	body.seat({"fumbles": 2, "threat": true})
	assert_true(body.lamp_threatens())
	assert_ne(body.lamp_color(2), PitRailBody.LAMP_OFF)
	assert_lt(body.lamp_color(2).r, PitRailBody.LAMP_ON.r, "glimmt, brennt nicht")
	assert_eq(body.lamp_color(3), PitRailBody.LAMP_OFF)
	body.seat({"fumbles": PitRailBody.LAMPS, "threat": true})
	assert_false(body.lamp_threatens(), "alle brennen schon")
