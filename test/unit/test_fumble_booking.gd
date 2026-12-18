extends GutTest
## book_fumble: halbe Punkte mit Boden am letzten vollen Balken, Kristalle und Faktor,
## Schornsteinfeger und Standuhr.

var run: GameRun

func before_each() -> void:
	run = GameRun.new_run()
	run.round_goal = 400  # Balken: 400, 600, 1000, 1800, 3400

func _rng(seed_value := 9) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng

func test_a_fumble_halves_the_points() -> void:
	run.round_points = 300
	var r := run.book_fumble(false)
	assert_eq(run.round_points, 150)
	assert_eq(int(r["lost_points"]), 150)

func test_the_floor_is_the_last_full_bar() -> void:
	assert_eq(run.fumble_points(700), 600, "350 läge unter Balken 2")
	assert_eq(run.fumble_points(2400), 1800)
	assert_eq(run.fumble_points(500), 400)
	assert_eq(run.fumble_points(399), 200)

func test_a_fumble_halves_every_kind_and_lowers_the_factor_by_one() -> void:
	run.pot.crystals[Pot.WARE_MONEY] = 12
	run.pot.crystals[Pot.WARE_GOODS] = 5
	run.pot.coins = 2
	run.pot.keeps = 3
	var r := run.book_fumble(false)
	assert_eq(int(run.pot.crystals[Pot.WARE_MONEY]), 6)
	assert_eq(int(run.pot.crystals[Pot.WARE_GOODS]), 2, "abgerundet behalten")
	assert_eq(int(r["pot_lost"][Pot.WARE_MONEY]), 6)
	assert_eq(int(r["pot_lost"][Pot.WARE_GOODS]), 3)
	assert_eq(run.pot.coins, 2, "Münzen bleiben ganz")
	assert_almost_eq(float(r["factor_before"]), 2.5, 0.0001)
	assert_almost_eq(float(r["factor"]), 1.5, 0.0001, "−1,0")
	run.book_fumble(false)
	assert_almost_eq(run.pot.factor(), 1.0, 0.0001, "nie unter ×1")

func test_the_chimney_sweep_makes_the_first_fumble_point_free() -> void:
	run.owned_charms.append(Charm.chimney_sweep())
	run.round_points = 300
	run.pot.crystals[Pot.WARE_MONEY] = 10
	run.pot.keeps = 4
	var r := run.book_fumble(false, {"rng": _rng()})
	assert_true(bool(r["point_free"]))
	assert_eq(run.round_points, 300, "keine Punkte verloren")
	assert_eq(run.pot.keeps, 4, "der Faktor hält")
	assert_eq(int(run.pot.crystals[Pot.WARE_MONEY]), 5, "die Kristalle halbieren sich")
	assert_eq(run.round_fumbles, 1, "die Hand ist trotzdem verloren")
	var second := run.book_fumble(false)
	assert_false(bool(second["point_free"]), "nur der erste der Runde")
	assert_eq(run.round_points, 150)
	run.apply_round_start_charms()
	run.round_points = 300
	assert_true(bool(run.book_fumble(false)["point_free"]), "neue Runde, neuer Freibrief")

func test_the_grandfather_clock_doubles_and_pays_bars() -> void:
	run.owned_charms.append(Charm.grandfather_clock())
	run.round_points = 300
	var r := run.book_fumble(false, {"rng": _rng()})
	assert_eq(run.round_points, 600)
	assert_eq((r["receipts"] as Array).size(), 2, "Balken 1 und 2 zahlen")
	assert_eq(run.pot.keeps, 0, "der Faktor steigt dadurch nicht")
	assert_false(run.pot.is_empty())

func test_the_counters_run_on_every_ledger() -> void:
	run.book_fumble(false)
	run.book_fumble(true)
	assert_eq(run.farkle_count, 2)
	assert_eq(run.round_fumbles, 2)
	assert_eq(run.leg_fumbles, 2)
	assert_eq(run.ash_fumbles, 1)
