extends GutTest
## book_fumble: halbe Punkte mit Boden am letzten vollen Balken, Gems und Faktor,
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

func test_a_fumble_halves_the_gems_and_lowers_the_factor_by_one() -> void:
	run.pot.gems[1] = 12
	run.pot.gems[10] = 5
	run.pot.keeps = 3
	var r := run.book_fumble(false, {"rng": _rng()})
	assert_eq(run.pot.total(), 8, "17 × 0,5 abgerundet behalten")
	var lost: Dictionary = r["pot_lost"]
	assert_eq(int(lost[1]) + int(lost[10]), 9)
	assert_eq(int(run.pot.gems[1]), 12 - int(lost[1]))
	assert_almost_eq(float(r["factor_before"]), 2.5, 0.0001)
	assert_almost_eq(float(r["factor"]), 1.5, 0.0001, "−1,0")
	run.book_fumble(false)
	assert_almost_eq(run.pot.factor(), 1.0, 0.0001, "nie unter ×1")

func _loot(n: int) -> void:
	for i in n:
		run.pot.add_loot({"kind": PotPrize.ITEM_STAMP, "tier": 0, "pack": Pack.number_pack()})

func test_a_fumble_breaks_loot_piece_by_piece_with_the_gem_share() -> void:
	var fallen := 0
	for i in 100:
		run = GameRun.new_run()
		_loot(2)
		var rng := RandomNumberGenerator.new()
		rng.seed = i
		var r := run.book_fumble(false, {"rng": rng})
		assert_eq((r["loot_lost"] as Array).size() + run.pot.loot.size(), 2)
		fallen += (r["loot_lost"] as Array).size()
	assert_between(fallen, 70, 130, "je Stück mit pot_loss() = die Hälfte")
	run = GameRun.new_run()
	run.rig.add(Expansion.BACKUP)
	var backed := 0
	for i in 100:
		run.pot.loot = []
		_loot(2)
		backed += (run.book_fumble(false)["loot_lost"] as Array).size()
	assert_between(backed, 25, 80, "mit Backup ein Viertel")

func test_the_chimney_sweep_makes_the_first_fumble_point_free() -> void:
	run.owned_charms.append(Charm.chimney_sweep())
	run.round_points = 300
	run.pot.gems[1] = 10
	run.pot.keeps = 4
	var r := run.book_fumble(false, {"rng": _rng()})
	assert_true(bool(r["point_free"]))
	assert_eq(run.round_points, 300, "keine Punkte verloren")
	assert_eq(run.pot.keeps, 4, "der Faktor hält")
	assert_eq(int(run.pot.gems[1]), 5, "die Gems halbieren sich")
	assert_eq(run.round_fumbles, 1, "die Hand ist trotzdem verloren")
	var second := run.book_fumble(false)
	assert_false(bool(second["point_free"]), "nur der erste der Runde")
	assert_eq(run.round_points, 150)
	run.apply_round_start_charms()
	run.round_points = 300
	assert_true(bool(run.book_fumble(false)["point_free"]), "neue Runde, neuer Freibrief")

func test_the_grandfather_clock_doubles_and_counts_bars_but_pays_no_gems() -> void:
	run.owned_charms.append(Charm.grandfather_clock())
	run.round_points = 300
	run.book_fumble(false, {"rng": _rng()})
	assert_eq(run.round_points, 600)
	assert_eq(run.bars_paid, 2, "Balken 1 und 2 zählen")
	assert_eq(run.pot.keeps, 0, "der Faktor steigt dadurch nicht")
	assert_true(run.pot.is_empty(), "ein Fumble bringt nie Gems")

func test_the_counters_run_on_every_ledger() -> void:
	run.book_fumble(false)
	run.book_fumble(true)
	assert_eq(run.farkle_count, 2)
	assert_eq(run.round_fumbles, 2)
	assert_eq(run.leg_fumbles, 2)
	assert_eq(run.ash_fumbles, 1)
