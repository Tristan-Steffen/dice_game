extends GutTest
## Die Fumble-Lampen auf dem Grubenrahmen: idempotentes seat, harter Weg = Endzustand.

func _body() -> PitRailBody:
	var body := PitRailBody.new()
	add_child_autofree(body)
	body.setup()
	return body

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

func test_the_free_throw_has_its_own_lamp() -> void:
	var body := _body()
	assert_false(body.free_lamp_shown(), "ohne die Aufwertung gibt es sie nicht")
	body.seat({"fumbles": 1, "free": 1}, true)
	assert_true(body.free_lamp_shown())
	assert_eq(body.free_lamp_color(), PitRailBody.CHOICE_ON)
	assert_eq(body.lamps_lit(), 1, "die Fumbles zählen unverändert")
	body.seat({"fumbles": 1, "free": 0}, true)
	assert_true(body.free_lamp_shown(), "verbraucht steht sie dunkel da")
	assert_eq(body.free_lamp_color(), PitRailBody.FREE_OFF)

func test_the_lamps_count_the_choices_after_a_run() -> void:
	var body := _body()
	var row := func(states: Array) -> Array: return range(states.size()).map(func(i: int) -> Dictionary: return {"state": states[i], "at": float(i) * 2.0 - 3.0})
	body.seat({"fumbles": 3, "free": 1, "choices": row.call([PitRailBody.CHOICE_DONE, PitRailBody.CHOICE_NOW, PitRailBody.CHOICE_WAITS,
		PitRailBody.CHOICE_MISSED])}, true)
	assert_eq(body.lamps_shown(), 4)
	assert_almost_eq((body.find_child("Fumble3", true, false) as Node3D).position.z, 3.0, 0.001, "an ihrem Schild")
	assert_false(body.free_lamp_shown())
	assert_eq(body.lamp_color(0), PitRailBody.CHOICE_ON, "genommen")
	assert_gt(body.lamp_color(2).g, PitRailBody.CHOICE_OFF.g, "kommt noch")
	assert_lt(body.lamp_color(2).g, PitRailBody.CHOICE_ON.g)
	assert_eq(body.lamp_color(3), PitRailBody.CHOICE_OFF, "verfehlt")
	var before := body.lamp_color(1)
	body.tick(PitRailBody.LAMP_PULSE * 0.25)
	assert_ne(body.lamp_color(1), before, "die offene pulsiert")
	body.seat({"choices": row.call([PitRailBody.CHOICE_DONE, PitRailBody.CHOICE_DONE, PitRailBody.CHOICE_DONE])}, true)
	assert_eq(body.lamp_color(2), PitRailBody.CHOICE_ON)
	assert_false(body.pulsing())
	body.seat({"fumbles": 1}, true)
	assert_eq(body.lamps_shown(), PitRailBody.LAMPS, "die nächste Etappe zählt wieder Fumbles")
	assert_almost_eq((body.find_child("Fumble3", true, false) as Node3D).position.z, PitRailBody.lamp_at(3).z, 0.001)
	assert_eq(body.lamp_color(0), PitRailBody.LAMP_ON)
