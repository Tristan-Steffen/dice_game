extends GutTest
## book_fumble: halbe Punkte mit Boden am letzten vollen Balken, Topf und Reihe,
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

func test_a_fumble_empties_the_pot_and_resets_the_streak() -> void:
	run.pot.money = 12
	run.pot.steps = 4
	var r := run.book_fumble(false)
	assert_true(run.pot.is_empty())
	assert_eq(run.pot.steps, 0)
	assert_eq(int(r["pot_lost"]["money"]), 12)
	assert_eq(int(r["steps_before"]), 4)

func test_the_chimney_sweep_makes_the_first_fumble_point_free() -> void:
	run.owned_charms.append(Charm.chimney_sweep())
	run.round_points = 300
	run.pot.money = 10
	run.pot.steps = 4
	var r := run.book_fumble(false, {"rng": _rng()})
	assert_true(bool(r["point_free"]))
	assert_eq(run.round_points, 300, "keine Punkte verloren")
	assert_eq(run.pot.steps, 4, "die Reihe hält")
	assert_eq(run.pot.money, 5, "der Topf halbiert sich")
	assert_eq(run.round_fumbles, 1, "die Hand ist trotzdem verloren")
	var second := run.book_fumble(false)
	assert_false(bool(second["point_free"]), "nur der erste der Runde")
	assert_eq(run.round_points, 150)
	run.apply_round_start_charms()
	run.round_points = 300
	assert_true(bool(run.book_fumble(false)["point_free"]), "neue Runde, neuer Freibrief")

func test_the_grandfather_clock_doubles_and_pays_bars_without_raising_the_streak() -> void:
	run.owned_charms.append(Charm.grandfather_clock())
	run.round_points = 300
	var r := run.book_fumble(false, {"rng": _rng()})
	assert_eq(run.round_points, 600)
	assert_eq((r["receipts"] as Array).size(), 2, "Balken 1 und 2 zahlen")
	assert_eq(run.pot.steps, 0, "die Reihe steigt dadurch nicht")
	assert_false(run.pot.is_empty())

func test_the_counters_run_on_every_ledger() -> void:
	run.book_fumble(false)
	run.book_fumble(true)
	assert_eq(run.farkle_count, 2)
	assert_eq(run.round_fumbles, 2)
	assert_eq(run.leg_fumbles, 2)
	assert_eq(run.ash_fumbles, 1)
