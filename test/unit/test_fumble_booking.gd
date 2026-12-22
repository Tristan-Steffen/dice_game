extends GutTest
## book_fumble: halbe Punkte mit Boden am letzten vollen Balken, Gems und Beute nach der Stufe der Etappe,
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

func test_a_fumble_takes_a_fifth_of_the_gems_and_leaves_the_lever() -> void:
	run.pot.gems[1] = 12
	run.pot.gems[10] = 8
	run.round_gem_mult = 4
	var r := run.book_fumble(false, {"rng": _rng()})
	assert_eq(run.pot.total(), 16, "20 % der 20 Stücke")
	var lost: Dictionary = r["pot_lost"]
	assert_eq(int(lost[1]) + int(lost[10]), 4)
	assert_eq(int(run.pot.gems[1]), 12 - int(lost[1]))
	assert_false(r.has("factor"), "kein Faktor mehr")
	assert_eq(run.round_gem_mult, 4, "der Hebel gilt die ganze Runde weiter")

func _loot(n: int) -> void:
	for i in n:
		run.pot.add_loot({"kind": PotPrize.ITEM_STAMP, "tier": 0, "pack": Pack.number_pack()})

## Stufen 1 bis 6: 20 % mehr und ein Stück mehr je Fumble; angekündigt = gebucht.
func test_every_fumble_of_the_leg_costs_one_step_more() -> void:
	for n in range(1, 7):
		run.pot.gems = Pot.empty_gems()
		run.pot.gems[1] = 100
		run.pot.loot.clear()
		_loot(8)
		var cost := run.next_fumble_cost()
		assert_eq(int(cost["n"]), n)
		assert_almost_eq(float(cost["share"]), minf(1.0, 0.2 * n), 0.0001)
		assert_eq(int(cost["items"]), n)
		var r := run.book_fumble(false, {"rng": _rng(n)})
		assert_eq(int(run.pot.gems[1]), maxi(0, 100 - 20 * n))
		assert_eq((r["loot_lost"] as Array).size(), n)
		assert_eq(run.pot.loot.size(), 8 - n)
		assert_eq(r["cost"], cost)

func test_less_loot_than_the_step_loses_all() -> void:
	run.leg_fumbles = 3
	_loot(2)
	assert_eq(int(run.next_fumble_cost()["items"]), 2, "angekündigt wird, was liegt")
	assert_eq((run.book_fumble(false)["loot_lost"] as Array).size(), 2)
	assert_eq(int(run.next_fumble_cost()["items"]), 0)

func test_backup_halves_the_gems_and_saves_one_piece() -> void:
	run.rig.add(Expansion.BACKUP)
	run.pot.gems[1] = 100
	_loot(3)
	var first := run.book_fumble(false, {"rng": _rng()})
	assert_eq(int(run.pot.gems[1]), 90)
	assert_true((first["loot_lost"] as Array).is_empty())
	var second := run.book_fumble(false, {"rng": _rng()})
	assert_eq(int(run.pot.gems[1]), 72)
	assert_eq((second["loot_lost"] as Array).size(), 1)

func test_the_chimney_sweep_makes_the_first_fumble_point_free() -> void:
	run.owned_charms.append(Charm.chimney_sweep())
	run.round_points = 300
	run.pot.gems[1] = 10
	_loot(2)
	var r := run.book_fumble(false, {"rng": _rng()})
	assert_true(bool(r["point_free"]))
	assert_eq(run.round_points, 300, "keine Punkte verloren")
	assert_eq(int(run.pot.gems[1]), 8, "die Gems fallen nach der Stufe, die dran war")
	assert_eq((r["loot_lost"] as Array).size(), 1, "die Beute auch")
	assert_eq(run.round_fumbles, 1, "die Hand ist trotzdem verloren")
	assert_eq(run.farkle_count, 1)
	assert_eq(run.leg_fumbles, 0, "der Etappen-Zähler steigt nicht")
	assert_eq(int(run.next_fumble_cost()["n"]), 1)
	var second := run.book_fumble(false)
	assert_false(bool(second["point_free"]), "nur der erste der Runde")
	assert_eq(run.round_points, 150)
	assert_eq(run.leg_fumbles, 1)
	run.apply_round_start_charms()
	run.round_points = 300
	assert_true(bool(run.book_fumble(false)["point_free"]), "neue Runde, neuer Freibrief")

func test_the_grandfather_clock_doubles_and_counts_bars_but_pays_no_gems() -> void:
	run.owned_charms.append(Charm.grandfather_clock())
	run.round_points = 300
	run.book_fumble(false, {"rng": _rng()})
	assert_eq(run.round_points, 600)
	assert_eq(run.bars_paid, 2, "Balken 1 und 2 zählen")
	assert_true(run.pot.is_empty(), "ein Fumble bringt nie Gems")

func test_the_counters_run_on_every_ledger() -> void:
	run.book_fumble(false)
	run.book_fumble(true)
	assert_eq(run.farkle_count, 2)
	assert_eq(run.round_fumbles, 2)
	assert_eq(run.leg_fumbles, 2)
	assert_eq(run.ash_fumbles, 1)
