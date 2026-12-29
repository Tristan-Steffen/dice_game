extends GutTest
## book_fumble: die Hand ist verbraucht, Beute nach der Stufe der Etappe, nie Punkte im Balken.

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
	Drive.assign(run, 1, 300.0)
	var r := run.book_fumble(false)
	assert_eq(float(run.stage.bars[1]["points"]), 300.0)
	assert_eq(run.uses_left(2), GameRun.USES_PER_BLOCK - 1)
	assert_eq(run.hands_left(), GameRun.BLOCK_COUNT * GameRun.USES_PER_BLOCK - 1)
	assert_eq(String(r["lost"]), "")

func test_the_last_fumble_below_the_level_of_the_boss_loses_the_run() -> void:
	run = GameRun.new_run()
	Drive.skip_to(run, 3)
	Drive.begin(run)
	for k in run.block_count():
		run.block_uses[k] = 0
	run.block_uses[0] = 1
	run.choose_block(0)
	assert_eq(String(run.book_fumble(false)["lost"]), Stage.LOST_NO_GOAL)
	assert_true(run.run_lost())

func _loot(n: int) -> void:
	for i in n:
		run.pot.add_loot({"kind": PotPrize.ITEM_STAMP, "tier": 0, "pack": Pack.number_pack()})

## Stufen 1 bis 6: ein Stück mehr je Fumble; angekündigt = gebucht.
func test_every_fumble_of_the_leg_costs_one_step_more() -> void:
	for n in range(1, 7):
		run.pot.loot.clear()
		_loot(8)
		var cost := run.next_fumble_cost()
		assert_eq(cost, {"n": n, "items": n})
		var r := run.book_fumble(false, {"rng": _rng(n)})
		assert_eq((r["loot_lost"] as Array).size(), n)
		assert_eq(run.pot.loot.size(), 8 - n)
		assert_eq(r["cost"], cost)

func test_less_loot_than_the_step_loses_all() -> void:
	run.priced_fumbles = 3
	_loot(2)
	assert_eq(int(run.next_fumble_cost()["items"]), 2, "angekündigt wird, was liegt")
	assert_eq((run.book_fumble(false)["loot_lost"] as Array).size(), 2)
	assert_eq(int(run.next_fumble_cost()["items"]), 0)

func test_backup_saves_one_piece() -> void:
	run.rig.add(Expansion.BACKUP)
	_loot(3)
	assert_true((run.book_fumble(false, {"rng": _rng()})["loot_lost"] as Array).is_empty())
	assert_eq((run.book_fumble(false, {"rng": _rng()})["loot_lost"] as Array).size(), 1)

func test_the_chimney_sweep_forgives_the_first_fumble_of_each_block() -> void:
	run.owned_charms.append(Charm.chimney_sweep())
	for block in [0, 1]:
		run.choose_block(block)
		assert_eq(String(run.forgive_fumble(false)["by"]), Charm.CHIMNEY_SWEEP)
		assert_true(run.forgive_fumble(false).is_empty(), "nur der erste des Blocks")
	assert_eq(run.farkle_count, 0, "vergeben heißt: nie geschehen")
	assert_eq(run.stage_fumbles, 0)
	assert_eq(run.uses_left(0), GameRun.USES_PER_BLOCK)

func test_the_phoenix_turns_a_fumble_into_a_price() -> void:
	run.owned_charms.append(Charm.phoenix_feather())
	run.owned_charms.append(Charm.consolation_prize())
	run.money = 2 * CharmEffects.PHOENIX_FEE + 1
	run.choose_block(0)
	_loot(2)
	for i in 2:
		var r := run.forgive_fumble(true)
		assert_eq(String(r["by"]), Charm.PHOENIX_FEATHER)
		assert_eq(int(r["energy"]), CharmEffects.fumble_energy(run.charm_ids()), "der Trostpreis zahlt")
	assert_eq(run.money, 1)
	assert_eq(run.farkle_count, 2, "Fumbles bleiben es")
	assert_eq(run.ash_fumbles, 2)
	assert_eq(run.stage_fumbles, 0)
	assert_eq(int(run.next_fumble_cost()["n"]), 1, "der Preis steigt nicht")
	assert_eq(run.pot.loot.size(), 2)
	assert_eq(run.uses_left(0), GameRun.USES_PER_BLOCK)
	assert_true(run.forgive_fumble(false).is_empty(), "ohne Geld ein echter Fumble")

func test_the_shields_answer_in_order() -> void:
	run.owned_charms.append_array([Charm.patchwork_rug(), Charm.phoenix_feather(), Charm.chimney_sweep()] as Array[Charm])
	run.money = CharmEffects.PHOENIX_FEE
	for by in [Charm.CHIMNEY_SWEEP, Charm.PHOENIX_FEATHER, Charm.PATCHWORK_RUG]:
		assert_eq(run.fumble_shield(), by)
		assert_eq(String(run.forgive_fumble(false)["by"]), by)

func test_a_paid_fumble_eases_the_costs_with_its_hand() -> void:
	run.owned_charms.append(Charm.phoenix_feather())
	run.owned_charms.append(Charm.gallows_reprieve())
	run.money = 50
	run.choose_block(0)
	var goal := float(run.stage.bars[1]["goal"])
	run.forgive_fumble(false)
	assert_eq(float(run.stage.bars[1]["goal"]), goal, "solange die Hand liegt, stehen die Kosten")
	run.book_hand(10.0, DiceScoring.TWO_KIND, 0)
	assert_eq(float(run.stage.bars[1]["goal"]), roundf(goal * (1.0 - CharmEffects.GALLOWS_REPRIEVE_CUT)))

func test_the_counters_run_on_every_ledger() -> void:
	run.book_fumble(false)
	run.book_fumble(true)
	assert_eq(run.farkle_count, 2)
	assert_eq(run.stage_fumbles, 2)
	assert_eq(run.priced_fumbles, 2)
	assert_eq(run.ash_fumbles, 1)
