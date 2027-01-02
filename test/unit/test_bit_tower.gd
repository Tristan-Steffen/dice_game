extends GutTest
## BitTower und BossString: Addieren, Überlaufen, Abreißen, Löschen.

func test_length_and_digits() -> void:
	for pair: Array in [[0.0, 0], [0.9, 0], [1.0, 1], [127.0, 7], [128.0, 8], [703.0, 10], [pow(2.0, 63), 64], [1.0e150, 499]]:
		assert_eq(BitTower.length_of(pair[0]), pair[1], str(pair[0]))
	for n in range(1, 400):
		assert_eq(BitTower.length_of(pow(2.0, n)), n + 1)
		if n < 50:
			assert_eq(BitTower.length_of(pow(2.0, n) - 1.0), n)
	assert_eq(Array(BitTower.digits_of(5.0, 4)), [1, 0, 1, 0])

func test_a_hand_is_added_to_what_burns() -> void:
	var tower := BitTower.new(10, 1)
	var first := tower.write(271.0)
	assert_eq([first["torn"], tower.value, tower.missing()], [0, 271.0, 1])
	var second := tower.write(432.0)
	assert_eq([second["before"], second["torn"], tower.torn, tower.value], [271.0, 1, 1, 0.0])
	var step: Dictionary = second["steps"][0]
	assert_eq([step["row"], step["from"], step["to"], step["tears"], step["lit"]], [0, 271.0, 703.0, true, 8])
	assert_eq((second["steps"] as Array).size(), 1, "nichts bleibt übrig, also keine zweite Reihe")

func test_a_long_number_runs_on_in_the_next_row() -> void:
	var tower := BitTower.new(8, 1)
	# 20 Lampen: zwei volle Reihen, vier Lampen in der dritten.
	var number := 0b1011_00000001_11110000
	var receipt := tower.write(float(number))
	var steps: Array = receipt["steps"]
	assert_eq(steps.map(func(s: Dictionary) -> float: return s["to"]), [240.0, 1.0, 11.0])
	assert_eq(steps.map(func(s: Dictionary) -> bool: return s["tears"]), [true, true, false])
	assert_eq([receipt["torn"], receipt["after"], tower.torn, tower.value], [2, 11.0, 2, 11.0])

func test_rows_are_laid_ahead_and_keep_their_prizes() -> void:
	var tower := BitTower.new(8, 2, func(row: int) -> Array[Dictionary]:
		return [{"kind": "x", "tier": row}] as Array[Dictionary])
	assert_eq(tower.rows.size(), BitTower.AHEAD)
	var receipt := tower.write(pow(2.0, 23))
	assert_eq((receipt["steps"] as Array).map(func(s: Dictionary) -> int: return s["prizes"][0]["tier"]), [0, 1, 2])
	assert_eq([tower.rows.size(), tower.rows[0]["prizes"][0]["tier"], tower.rows.back()["prizes"][0]["tier"]],
		[BitTower.AHEAD, 3, 2 + BitTower.AHEAD])

func test_a_copy_changes_nothing() -> void:
	var tower := BitTower.new(8, 1)
	tower.write(50.0)
	tower.copy().write(1.0e9)
	assert_eq([tower.torn, tower.value, tower.rows.size()], [0, 50.0, BitTower.AHEAD])

func test_odd_points_stay_finite() -> void:
	for points: float in [INF, 1.0e300]:
		var tower := BitTower.new(8, 1)
		assert_eq(int(tower.write(points)["torn"]), 499 / 8)
	var tower := BitTower.new(8, 1)
	for points: float in [NAN, -5.0, 0.0, 0.7]:
		tower.write(points)
	assert_eq(tower.value, 0.0)

func test_half_the_points_are_exactly_one_lamp() -> void:
	var tower := BitTower.new(12, 1)
	tower.write(1500.0)
	assert_eq(tower.missing(), 1)
	assert_eq(tower.darken(0.5), BitTower.lit_in(1500.0, 12))
	assert_eq([tower.value, tower.missing()], [750.0, 2])
	tower.darken()
	assert_eq(tower.value, 0.0)

func test_the_boss_falls_when_both_ends_meet() -> void:
	var chain := BossString.new(16, 6)
	assert_false(chain.write(300.0)["beaten"], "9 + 6")
	assert_eq(chain.reached(), 15)
	var receipt := chain.write(212.0)
	assert_eq([receipt["before"], receipt["after"], receipt["beaten"]], [300.0, 512.0, true])
	assert_eq(chain.lit(), 1)
	assert_true(BossString.new(16, 16).beaten(), "der Hub allein genügt")
