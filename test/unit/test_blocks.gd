extends GutTest
## Blöcke zu sechs: Sitz i liegt in Block i / 6, eine Hand spielt einen Block, jeder dreimal je Etappe.

const Drive := preload("res://test/stage_drive.gd")

var run: GameRun
var engine: RoundEngine

func before_each() -> void:
	run = GameRun.new_run()
	engine = RoundEngine.new(run)

func _fixed_pool(values: Array) -> void:
	var pool: Array[DieDefinition] = []
	for v in values:
		pool.append(DieDefinition.fixed(int(v), "fest %d" % int(v)))
	run.owned_pool = pool

func test_the_pool_is_four_blocks_of_six() -> void:
	assert_eq(run.block_count(), 4)
	assert_eq(GameRun.block_of(0), 0)
	assert_eq(GameRun.block_of(5), 0)
	assert_eq(GameRun.block_of(6), 1)
	var dice := run.block_dice(2)
	assert_eq(dice.size(), 6)
	for k in 6:
		assert_same(dice[k], run.owned_pool[12 + k])

func test_swap_pool_exchanges_two_dice_and_nothing_else() -> void:
	var before := run.owned_pool.duplicate()
	watch_signals(run)
	assert_true(run.swap_pool(13, 16))
	assert_signal_emit_count(run, "pool_changed", 1)
	for i in before.size():
		var expected: DieDefinition = before[16] if i == 13 else (before[13] if i == 16 else before[i])
		assert_same(run.owned_pool[i], expected, "Sitz %d" % i)

func test_swap_pool_refuses_foreign_blocks() -> void:
	var before := run.owned_pool.duplicate()
	watch_signals(run)
	assert_false(run.swap_pool(1, 20))
	assert_signal_emit_count(run, "pool_changed", 0)
	assert_eq(run.owned_pool, before)

func test_swap_pool_refuses_bad_indices() -> void:
	assert_false(run.swap_pool(2, 2))
	assert_false(run.swap_pool(-1, 2))
	assert_false(run.swap_pool(0, GameRun.POOL_SIZE))

func _begin() -> void:
	engine.begin_stage()
	Drive.strip(run)
	Drive.set_goal(run, 1000000000)

func _sixes(count: int) -> Array:
	var values: Array = []
	for i in count:
		values.append(6)
	return values

func test_every_block_plays_all_its_uses_in_any_order() -> void:
	_fixed_pool(_sixes(GameRun.POOL_SIZE))
	_begin()
	assert_true(engine.throw().is_empty(), "erst den Block wählen")
	var hands := 0
	while not engine.stage_over():
		var block := (hands * 3) % GameRun.BLOCK_COUNT
		assert_true(engine.choose_block(block))
		assert_false(engine.throw().is_empty())
		assert_false(engine.choose_block((block + 1) % GameRun.BLOCK_COUNT), "in der Hand steht der Block fest")
		for k in 6:
			assert_same(engine.active[k], run.owned_pool[block * 6 + k])
		engine.take(engine.best_selection())
		engine.assign(hands % 3)
		hands += 1
	assert_eq(hands, 8)
	assert_eq(hands, GameRun.BLOCK_COUNT * GameRun.USES_PER_BLOCK)
	assert_eq(run.stage.lost_reason(0), Stage.LOST_NO_BAR)

func test_a_block_stays_chosen_until_its_uses_are_gone() -> void:
	_fixed_pool(_sixes(GameRun.POOL_SIZE))
	_begin()
	engine.choose_block(3)
	for left in range(GameRun.USES_PER_BLOCK - 1, -1, -1):
		engine.throw()
		engine.take(engine.best_selection())
		engine.assign(0)
		assert_eq(run.uses_left(3), left)
		assert_eq(run.chosen_block, 3 if left > 0 else -1)
	assert_false(engine.choose_block(3), "aufgebraucht")
	assert_eq(run.hands_left(), (GameRun.BLOCK_COUNT - 1) * GameRun.USES_PER_BLOCK)

func test_playing_a_stage_never_changes_the_pool_order() -> void:
	var before := run.owned_pool.duplicate()
	seed(7)
	_begin()
	var guard := 0
	while not engine.stage_over() and guard < 300:
		guard += 1
		if run.pending_points > 0.0:
			engine.assign(run.stage.targets()[0])
		elif not engine.has_rolled:
			if run.chosen_block < 0:
				for k in run.block_count():
					engine.choose_block(k)
			engine.throw()
		elif engine.best_selection().is_empty() or guard % 3 == 0:
			engine.throw([] as Array[int])
		else:
			engine.take(engine.best_selection())
	assert_true(engine.stage_over())
	for i in before.size():
		assert_same(run.owned_pool[i], before[i], "Sitz %d" % i)

func test_the_phoenix_keeps_the_use_on_the_first_fumble_only() -> void:
	var values: Array = []
	for i in 12:
		values.append(1)
	_fixed_pool(values)
	run.owned_charms.append(Charm.phoenix_feather())
	_begin()
	engine.choose_block(0)
	engine.throw()
	assert_true(engine.throw([] as Array[int])["fumble"])
	assert_eq(run.uses_left(0), GameRun.USES_PER_BLOCK, "der Block behält seinen Einsatz")
	engine.throw()
	assert_true(engine.throw([] as Array[int])["fumble"])
	assert_eq(run.uses_left(0), GameRun.USES_PER_BLOCK - 1, "einmal je Etappe")

func test_the_boomerang_keeps_the_use_on_the_first_taken_hand_only() -> void:
	_fixed_pool(_sixes(12))
	run.owned_charms.append(Charm.recycling())
	_begin()
	engine.choose_block(1)
	engine.throw()
	assert_true(engine.take(engine.best_selection())["booking"]["refunded"])
	assert_eq(run.uses_left(1), GameRun.USES_PER_BLOCK)
	engine.assign(0)
	engine.throw()
	assert_false(engine.take(engine.best_selection())["booking"]["refunded"])
	assert_eq(run.uses_left(1), GameRun.USES_PER_BLOCK - 1)
