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

func test_the_last_fumble_below_the_goal_loses_the_run() -> void:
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

func _path(id: String, step: int) -> void:
	run.paths = {ItemPath.charm(id): step}

# --- Flickenteppich ---

func test_the_patchwork_holds_as_many_charges_as_its_path() -> void:
	for step in 3:
		_path(Charm.PATCHWORK_RUG, step)
		run.owned_charms.assign([Charm.patchwork_rug()])
		var full: int = [3, 4, 5][step]
		assert_eq([run.patchwork_full(), run.owned_charms[0].charges_left(full)], [full, full])
		for left in range(full - 1, -1, -1):
			assert_eq(run.forgive_fumble(), Charm.PATCHWORK_RUG)
			assert_eq(run.owned_charms[0].charges_left(full), left)
		assert_eq(run.forgive_fumble(), "", "leer")
	assert_eq([run.farkle_count, run.stage_fumbles], [0, 0], "vergeben heißt: nie geschehen")

func test_a_won_stage_mends_only_the_mastered_patchwork() -> void:
	for step in [2, 3]:
		run = GameRun.new_run()
		_path(Charm.PATCHWORK_RUG, step)
		run.owned_charms.assign([Charm.black_cat(), Charm.patchwork_rug()])
		Drive.begin(run)
		run.forgive_fumble()
		run.forgive_fumble()
		var wants: Array = [[[1], 4], [[1], 5], [[], 5]] if step == 3 else [[[], 3], [[], 3]]
		for want: Array in wants:
			Drive.win(run)
			assert_eq([run.last_win["mended"], run.owned_charms[1].charges_left(5)], want)
			Drive.begin(run)

func test_the_text_counts_the_charges_against_its_path() -> void:
	var charm := Charm.patchwork_rug()
	run.owned_charms.append(charm)
	PathText.paths = {}
	assert_string_contains(PathText.plain_charm(charm), "Ladungen: 3/3.")
	run.use_patchwork()
	assert_string_contains(PathText.plain_charm(charm), "Ladungen: 2/3.")
	_path(Charm.PATCHWORK_RUG, 2)
	PathText.paths = run.paths
	assert_string_contains(PathText.plain_charm(Charm.patchwork_rug()), "Ladungen: 5/5.")
	assert_string_contains(PathText.plain_charm(charm), "Ladungen: 4/5.")
	for i in 4:
		run.use_patchwork()
	assert_eq(PathText.plain_charm(charm), "Alle 5 Ladungen verbraucht: ohne Wirkung.")
	PathText.paths = {ItemPath.charm(Charm.PATCHWORK_RUG): 3}
	assert_string_contains(PathText.plain_charm(charm), "Ladungen: 0/5.")
	PathText.paths = {}

# --- Scherbengericht ---

func test_the_shard_court_pays_dice_and_when_mastered_shattered_loot() -> void:
	var dice: Array[DieDefinition] = []
	for i in 6:
		dice.append(DieDefinition.standard())
	for step in 4:
		run = GameRun.new_run()
		_path(Charm.SHARD_COURT, step)
		run.owned_charms.append(Charm.shard_court())
		Drive.begin(run)
		run.priced_fumbles = 1
		_loot(5)
		var money := run.money
		var r := run.book_fumble(false, {"dice": dice, "rng": _rng()})
		assert_eq((r["loot_lost"] as Array).size(), 2)
		var want: int = [12, 18, 30, 50][step]
		assert_eq([int(r["money"]), run.money - money], [want, want], "Schritt %d" % step)

func test_the_counters_run_on_every_ledger() -> void:
	run.book_fumble(false)
	run.book_fumble(true)
	assert_eq(run.farkle_count, 2)
	assert_eq(run.stage_fumbles, 2)
	assert_eq(run.priced_fumbles, 2)
	assert_eq(run.ash_fumbles, 1)
