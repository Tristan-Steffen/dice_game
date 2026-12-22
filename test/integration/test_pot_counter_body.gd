extends GutTest
## Die ZÄHLLEISTE des Topfs: EIN Zählwerk für den Wert aller Gems, daneben der Hand-Zähler;
## idempotentes seat, harter Weg = Endzustand.

func _body() -> PotCounterBody:
	var body := PotCounterBody.new()
	add_child_autofree(body)
	body.setup()
	return body

func _state(ones: int, twos: int, tens: int) -> Dictionary:
	var gems := Pot.empty_gems()
	gems[1] = ones
	gems[2] = twos
	gems[10] = tens
	return {"gems": gems}

func test_readings_are_pure() -> void:
	var r := PotCounterBody.readings(_state(13, 9, 5))
	assert_eq(r[PotCounterBody.VALUE], "%06d" % (13 + 9 * 2 + 5 * 10), "der Wert, nicht die Zahl")
	assert_false(r.has(2), "die Stückelungen zählt sie nicht einzeln")
	assert_eq(PotCounterBody.readings(_state(0, 0, 54321))[PotCounterBody.VALUE], "543210", "sechsstellig")
	assert_eq(PotCounterBody.readings(_state(12345678, 0, 0))[PotCounterBody.VALUE], "999999", "das Zählwerk läuft nicht über")

func test_seat_writes_the_counter() -> void:
	var body := _body()
	body.seat(_state(38, 12, 5), true)
	assert_eq(body.digits("value"), "000112")
	assert_eq(body.digits("rare"), "", "kein eigenes Zählwerk je Stufe")
	assert_false(body.rolling(), "hart steht alles sofort")

func test_seat_is_idempotent_and_only_changed_drums_roll() -> void:
	var body := _body()
	body.seat(_state(38, 12, 5), true)
	body.seat(_state(38, 12, 5))
	assert_false(body.rolling(), "derselbe Stand dreht nichts")
	body.seat(_state(39, 12, 5))
	assert_true(body.rolling())
	assert_eq(body.digits("value"), "000113", "der Endzustand steht sofort")
	var t := 0.0
	while body.rolling() and t < 2.0:
		body.tick(1.0 / 30.0)
		t += 1.0 / 30.0
	assert_false(body.rolling())
	assert_lt(t, PotCounterBody.ROLL_TIME + 0.1)

func test_settle_hard_ends_a_roll() -> void:
	var body := _body()
	body.seat(_state(1, 1, 1), true)
	body.seat(_state(250, 9, 7))
	body.settle_hard()
	assert_false(body.rolling())
	assert_eq(body.digits("value"), "000338")

func test_the_hand_counter_stands_left_of_the_plate() -> void:
	var body := _body()
	assert_eq(body.hand_text(), "")
	body.set_hand("HAND 2 / 5", -13.5)
	assert_eq(body.hand_text(), "HAND 2 / 5")
	var label := body.find_child("Hand", true, false) as Label3D
	assert_lt(body.to_local(label.global_position).z, -PotCounterBody.WIDTH * 0.5, "links neben der Platte, auf dem Rahmen")
	body.set_hand("", -13.5)
	assert_eq(body.hand_text(), "")

func test_the_plate_fits_the_head_rail() -> void:
	assert_lt(PotCounterBody.DEPTH, DicePit.RAIL, "die Platte liegt ganz auf dem Kopfholz")
	assert_lt(PotCounterBody.WIDTH * 0.5, DicePit.PIT_HALF_Z)
	assert_lt(PotCounterBody.right_edge(), PotCounterBody.WIDTH * 0.5, "das letzte Zählwerk sitzt auf der Platte")

## Fünf Lampen: je Fumble der Etappe eine, die nächste glimmt, solange ein Neuwurf droht.
func test_the_lamps_count_the_fumbles() -> void:
	var body := _body()
	for n in PotCounterBody.LAMPS + 1:
		var state := _state(1, 0, 0)
		state["fumbles"] = n
		body.seat(state, true)
		assert_eq(body.lamps_lit(), n)
		for i in PotCounterBody.LAMPS:
			assert_eq(body.lamp_color(i), PotCounterBody.LAMP_ON if i < n else PotCounterBody.LAMP_OFF, "Lampe %d bei %d" % [i, n])

func test_a_new_fumble_flashes_and_a_boss_puts_all_out() -> void:
	var body := _body()
	var state := _state(1, 0, 0)
	state["fumbles"] = 2
	body.seat(state, true)
	state["fumbles"] = 3
	body.seat(state)
	assert_gt(body.lamp_color(2).r, PotCounterBody.LAMP_ON.r, "die neue blitzt")
	assert_eq(body.lamp_color(1), PotCounterBody.LAMP_ON, "die alten stehen")
	body.settle_hard()
	assert_eq(body.lamp_color(2), PotCounterBody.LAMP_ON, "hart steht sie")
	state["fumbles"] = 0
	body.seat(state, true)
	assert_eq(body.lamps_lit(), 0)
	assert_eq(body.lamp_color(0), PotCounterBody.LAMP_OFF)

func test_the_next_lamp_glows_only_under_threat() -> void:
	var body := _body()
	var state := _state(1, 0, 0)
	state["fumbles"] = 2
	state["threat"] = true
	body.seat(state)
	assert_true(body.lamp_threatens())
	assert_ne(body.lamp_color(2), PotCounterBody.LAMP_OFF)
	assert_lt(body.lamp_color(2).r, PotCounterBody.LAMP_ON.r, "glimmt, brennt nicht")
	assert_eq(body.lamp_color(3), PotCounterBody.LAMP_OFF)
	state["fumbles"] = PotCounterBody.LAMPS
	body.seat(state)
	assert_false(body.lamp_threatens(), "alle brennen schon")
