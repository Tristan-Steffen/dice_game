extends GutTest
## Die ZÄHLLEISTE des Topfs: Hebel-Fenster und EIN Zählwerk für den Wert aller Gems, daneben der Hand-Zähler;
## idempotentes seat, harter Weg = Endzustand.

func _body() -> PotCounterBody:
	var body := PotCounterBody.new()
	add_child_autofree(body)
	body.setup()
	return body

func _state(ones: int, twos: int, tens: int, mult := 1) -> Dictionary:
	var gems := Pot.empty_gems()
	gems[1] = ones
	gems[2] = twos
	gems[10] = tens
	return {"gem_mult": mult, "gems": gems}

func test_readings_are_pure() -> void:
	var r := PotCounterBody.readings(_state(13, 9, 5, 4))
	assert_eq(r["lever"], "×4")
	assert_eq(r[PotCounterBody.VALUE], "%06d" % (13 + 9 * 2 + 5 * 10), "der Wert, nicht die Zahl")
	assert_false(r.has(2), "die Stückelungen zählt sie nicht einzeln")
	assert_eq(PotCounterBody.readings({})["lever"], "", "ohne Hebel bleibt das Fenster leer")
	assert_eq(PotCounterBody.readings(_state(0, 0, 54321))[PotCounterBody.VALUE], "543210", "sechsstellig")
	assert_eq(PotCounterBody.readings(_state(12345678, 0, 0))[PotCounterBody.VALUE], "999999", "das Zählwerk läuft nicht über")

func test_seat_writes_lever_and_counters() -> void:
	var body := _body()
	body.seat(_state(38, 12, 5, 3), true)
	assert_eq(body.lever_label(), "×3")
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
	body.seat(_state(250, 9, 7, 5))
	body.settle_hard()
	assert_false(body.rolling())
	assert_eq(body.digits("value"), "000338")
	assert_eq(body.lever_label(), "×5")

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
