extends GutTest
## Blöcke zu sechs: Sitz i liegt in Block i / 6, ein Block ist eine Hand.

var run: GameRun
var engine: RoundEngine

func before_each() -> void:
	run = GameRun.new_run()
	run.route_offers.clear()  # ohne Auslage und Leiterbahn greifen die Rundenbeginn-Wirkungen sofort
	run.path_enabled = false
	engine = RoundEngine.new(run)

func _fixed_pool(values: Array) -> void:
	var pool: Array[DieDefinition] = []
	for v in values:
		pool.append(DieDefinition.fixed(int(v), "fest %d" % int(v)))
	run.owned_pool = pool

func test_the_pool_is_five_blocks_of_six() -> void:
	assert_eq(run.block_count(), 5)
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
	assert_false(run.swap_pool(0, 30))

func test_swap_blocks_exchanges_whole_blocks() -> void:
	var before := run.owned_pool.duplicate()
	assert_true(run.swap_blocks(0, 4))
	for k in 6:
		assert_same(run.owned_pool[k], before[24 + k])
		assert_same(run.owned_pool[24 + k], before[k])
		assert_same(run.owned_pool[6 + k], before[6 + k], "die übrigen bleiben")

func test_every_hand_plays_exactly_one_block() -> void:
	var values: Array = []
	for i in 30:
		values.append(6)
	_fixed_pool(values)
	run.round_goal = 1000000000
	engine.begin_round()
	var hands := 0
	while not engine.round_over():
		assert_false(engine.throw().is_empty())
		for k in 6:
			assert_same(engine.active[k], run.owned_pool[hands * 6 + k])
		engine.take(engine.best_selection())
		hands += 1
	assert_eq(hands, 5)

func test_short_time_rests_the_last_block() -> void:
	var clause: Array[String] = [DealClause.SHORT_TIME]
	run.sign_clauses(clause)
	engine.begin_round()
	engine._apply_short_time()
	assert_eq(engine.block_sizes.size(), 4)
	assert_eq(engine.remaining_in_pool(), 24)
	assert_eq(engine.short_time_dice.size(), 6)
	assert_same(engine.short_time_dice[0], run.owned_pool[24])

func test_playing_a_round_never_changes_the_pool_order() -> void:
	var before := run.owned_pool.duplicate()
	seed(7)
	engine.begin_round()
	var guard := 0
	while not engine.round_over() and guard < 200:
		guard += 1
		if not engine.has_rolled:
			engine.throw()
		elif engine.best_selection().is_empty() or guard % 3 == 0:
			engine.throw([] as Array[int])
		else:
			engine.take(engine.best_selection())
	for i in before.size():
		assert_same(run.owned_pool[i], before[i], "Sitz %d" % i)

func test_the_phoenix_block_comes_back_as_an_extra_hand() -> void:
	var values: Array = []
	for i in 12:
		values.append(1)
	_fixed_pool(values)
	run.owned_charms.append(Charm.phoenix_feather())
	engine.begin_round()
	engine.throw()
	var result := engine.throw([] as Array[int])
	assert_true(result["fumble"])
	assert_eq(engine.block_sizes.size(), 3, "der Block hängt hinten an")
	assert_eq(run.owned_pool.size(), 12, "der Pool bleibt unberührt")
