extends GutTest
## book_fumble: die Hand ist verbraucht, die angefangene Reihe geht aus, Abgerissenes bleibt.

const Drive := preload("res://test/stage_drive.gd")

var run: GameRun

func before_each() -> void:
	run = GameRun.new_run()
	Drive.begin(run)

func test_a_fumble_costs_the_hand_and_the_started_row() -> void:
	Drive.tear(run, 2)
	run.stage.tower.value = float(0b1011)
	run.pot.add_loot({"kind": PotPrize.ITEM_STAMP, "tier": 0, "pack": Pack.number_pack()})
	run.choose_block(2)
	assert_eq(run.next_fumble_cost(), {"lamps": 3, "keeps": 0.0})
	var r := run.book_fumble(false)
	assert_eq([r["before"], r["after"], r["darkened"], r["lost"]], [11.0, 0.0, 3, ""], "angekündigt ist gebucht")
	assert_eq([run.stage.tower.value, run.stage.tower.torn, run.bits, run.pot.loot.size()], [0.0, 2, 16, 1])
	assert_eq(run.uses_left(2), GameRun.USES_PER_BLOCK - 1)
	assert_eq(run.hands_left(), GameRun.BLOCK_COUNT * GameRun.USES_PER_BLOCK - 1)
	assert_eq(run.next_fumble_cost()["lamps"], 0, "an einer leeren Reihe kostet er nur die Hand")

func test_the_last_fumble_at_a_standing_boss_loses_the_run() -> void:
	run = GameRun.new_run()
	Drive.skip_to(run, 3)
	Drive.begin(run)
	for k in run.block_count():
		run.block_uses[k] = 0
	run.block_uses[0] = 1
	run.choose_block(0)
	assert_eq(String(run.book_fumble(false)["lost"]), Stage.LOST_BOSS)
	assert_true(run.run_lost())

func test_the_last_fumble_at_the_tower_wins_the_stage() -> void:
	for k in run.block_count():
		run.block_uses[k] = 0
	run.block_uses[0] = 1
	run.choose_block(0)
	var r := run.book_fumble(false)
	assert_eq([r["lost"], r["win"]["number"]], ["", 1])
	assert_eq(run.stage.phase, Stage.Phase.WON)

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

func test_the_shard_court_pays_dice_and_when_mastered_darkened_lamps() -> void:
	var dice: Array[DieDefinition] = []
	for i in 6:
		dice.append(DieDefinition.standard())
	for step in 4:
		run = GameRun.new_run()
		_path(Charm.SHARD_COURT, step)
		run.owned_charms.append(Charm.shard_court())
		Drive.begin(run)
		run.stage.tower.value = float(0b1010101)
		var money := run.money
		var r := run.book_fumble(false, {"dice": dice})
		assert_eq(r["darkened"], 4)
		var want: int = [12, 18, 30, 30 + 4 * CharmEffects.SHARD_LAMP_INCOME][step]
		assert_eq([int(r["money"]), run.money - money], [want, want], "Schritt %d" % step)

func test_the_counters_run_on_every_ledger() -> void:
	run.book_fumble(false)
	run.book_fumble(true)
	assert_eq(run.farkle_count, 2)
	assert_eq(run.stage_fumbles, 2)
	assert_eq(run.ash_fumbles, 1)
