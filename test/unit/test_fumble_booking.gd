extends GutTest
## book_fumble: die Hand ist verbraucht, Gems und Beute nach der Stufe der Etappe, nie Punkte im Balken.

const Drive := preload("res://test/stage_drive.gd")

var run: GameRun

func before_each() -> void:
	run = GameRun.new_run()
	Drive.begin(run)

func _rng(seed_value := 9) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng

func test_a_fumble_costs_the_hand_but_never_bar_points() -> void:
	run.choose_block(2)
	run.pending_points = 300.0
	run.assign_points(1)
	var r := run.book_fumble(false)
	assert_eq(float(run.stage.bars[1]["points"]), 300.0)
	assert_eq(run.uses_left(2), GameRun.USES_PER_BLOCK - 1)
	assert_eq(run.hands_left(), GameRun.BLOCK_COUNT * GameRun.USES_PER_BLOCK - 1)
	assert_eq(String(r["lost"]), "")

func test_the_last_fumble_without_a_bar_loses_the_run() -> void:
	for k in run.block_count():
		run.block_uses[k] = 0
	run.block_uses[0] = 1
	run.choose_block(0)
	assert_eq(String(run.book_fumble(false)["lost"]), Stage.LOST_NO_BAR)
	assert_true(run.run_lost())

func test_a_fumble_takes_a_fifth_of_the_gems() -> void:
	run.pot.gems[1] = 12
	run.pot.gems[10] = 8
	var r := run.book_fumble(false, {"rng": _rng()})
	assert_eq(run.pot.total(), 16, "20 % der 20 Stücke")
	var lost: Dictionary = r["pot_lost"]
	assert_eq(int(lost[1]) + int(lost[10]), 4)
	assert_eq(int(run.pot.gems[1]), 12 - int(lost[1]))
	assert_false(r.has("factor"), "kein Faktor mehr")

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
	run.priced_fumbles = 3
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

func test_the_chimney_sweep_makes_the_first_fumble_uncounted() -> void:
	run.owned_charms.append(Charm.chimney_sweep())
	run.pot.gems[1] = 10
	_loot(2)
	var r := run.book_fumble(false, {"rng": _rng()})
	assert_true(bool(r["uncounted"]))
	assert_eq(int(run.pot.gems[1]), 8, "die Gems fallen nach der Stufe, die dran war")
	assert_eq((r["loot_lost"] as Array).size(), 1, "die Beute auch")
	assert_eq(run.stage_fumbles, 1, "die Hand ist trotzdem verloren")
	assert_eq(run.farkle_count, 1)
	assert_eq(run.priced_fumbles, 0, "der Etappen-Zähler steigt nicht")
	assert_eq(int(run.next_fumble_cost()["n"]), 1)
	var second := run.book_fumble(false)
	assert_false(bool(second["uncounted"]), "nur der erste der Etappe")
	assert_eq(run.priced_fumbles, 1)
	run.reset_stage_charms()
	assert_true(bool(run.book_fumble(false)["uncounted"]), "neue Etappe, neuer Freibrief")

func test_the_counters_run_on_every_ledger() -> void:
	run.book_fumble(false)
	run.book_fumble(true)
	assert_eq(run.farkle_count, 2)
	assert_eq(run.stage_fumbles, 2)
	assert_eq(run.priced_fumbles, 2)
	assert_eq(run.ash_fumbles, 1)
