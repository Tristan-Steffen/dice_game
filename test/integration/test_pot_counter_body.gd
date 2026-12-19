extends GutTest
## Die ZÄHLLEISTE des Topfs: Faktor-Fenster und je Sorte ein Rollenzählwerk; idempotentes seat,
## harter Weg = Endzustand.

func _body() -> PotCounterBody:
	var body := PotCounterBody.new()
	add_child_autofree(body)
	body.setup()
	return body

func _state(money: int, energy: int, goods: int, factor := 1.0) -> Dictionary:
	return {"factor": factor, "crystals": {Pot.WARE_MONEY: money, Pot.WARE_ENERGY: energy, Pot.WARE_GOODS: goods}}

func test_readings_are_pure() -> void:
	var r := PotCounterBody.readings(_state(13, 9, 5, 1.5))
	assert_eq(r["factor"], "×1,5")
	assert_eq(r[PotFloorBody.KIND_MONEY], "0013")
	assert_eq(r[PotFloorBody.KIND_ENERGY], "0009")
	assert_eq(r[PotFloorBody.KIND_GOODS], "0005")
	assert_eq(PotCounterBody.readings({})["factor"], "×1")
	assert_eq(PotCounterBody.readings(_state(123456, 0, 0))[PotFloorBody.KIND_MONEY], "9999", "das Zählwerk läuft nicht über")

func test_seat_writes_factor_and_counters() -> void:
	var body := _body()
	body.seat(_state(38, 12, 5, 2.5), true)
	assert_eq(body.factor_label(), "×2,5")
	assert_eq(body.digits("money"), "0038")
	assert_eq(body.digits("energy"), "0012")
	assert_eq(body.digits("goods"), "0005")
	assert_false(body.rolling(), "hart steht alles sofort")

func test_seat_is_idempotent_and_only_changed_drums_roll() -> void:
	var body := _body()
	body.seat(_state(38, 12, 5), true)
	body.seat(_state(38, 12, 5))
	assert_false(body.rolling(), "derselbe Stand dreht nichts")
	body.seat(_state(39, 12, 5))
	assert_true(body.rolling())
	assert_eq(body.digits("money"), "0039", "der Endzustand steht sofort")
	var t := 0.0
	while body.rolling() and t < 2.0:
		body.tick(1.0 / 30.0)
		t += 1.0 / 30.0
	assert_false(body.rolling())
	assert_lt(t, PotCounterBody.ROLL_TIME + 0.1)

func test_settle_hard_ends_a_roll() -> void:
	var body := _body()
	body.seat(_state(1, 1, 1), true)
	body.seat(_state(250, 90, 7, 3.0))
	body.settle_hard()
	assert_false(body.rolling())
	assert_eq(body.digits("money"), "0250")
	assert_eq(body.factor_label(), "×3")

func test_the_plate_fits_the_head_rail() -> void:
	assert_lt(PotCounterBody.DEPTH, DicePit.RAIL, "die Platte liegt ganz auf dem Kopfholz")
	assert_lt(PotCounterBody.WIDTH * 0.5, DicePit.PIT_HALF_Z)
	var right := PotCounterBody.FIRST_GEM + PotCounterBody.COUNTER_PITCH * 2.0 + PotCounterBody.GEM_TO_WINDOW \
		+ PotCounterBody.DRUM_WIDE * float(PotCounterBody.DRUMS) * 0.5
	assert_lt(right, PotCounterBody.WIDTH * 0.5, "das letzte Zählwerk sitzt auf der Platte")
