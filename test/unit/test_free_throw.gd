extends GutTest
## Freiwurf: je Etappe so viele Fumbles geschenkt, nach dem Schornsteinfeger, vor Phönixfeder und Flickenteppich.

const Drive := preload("res://test/stage_drive.gd")

var run: GameRun

func _begin(level: int) -> void:
	var prestige := Prestige.new()
	prestige.levels = {Upgrade.FREE_THROW: level} if level > 0 else {}
	run = GameRun.new_run(prestige)
	Drive.begin(run)
	run.choose_block(0)

func test_without_the_upgrade_there_is_none() -> void:
	_begin(0)
	assert_eq(run.free_throws_left(), -1)
	assert_true(run.forgive_fumble(false).is_empty())

func test_it_forgives_completely_and_returns_with_the_next_stage() -> void:
	_begin(2)
	for left: int in [1, 0]:
		assert_eq(run.forgive_fumble(true), {"by": Upgrade.FREE_THROW, "energy": 0})
		assert_eq(run.free_throws_left(), left)
	assert_true(run.forgive_fumble(false).is_empty(), "verbraucht, auch für jeden anderen Block")
	assert_eq([run.farkle_count, run.stage_fumbles, run.priced_fumbles, run.ash_fumbles], [0, 0, 0, 0])
	assert_eq(run.uses_left(0), GameRun.USES_PER_BLOCK)
	Drive.win(run)
	Drive.begin(run)
	assert_eq(run.free_throws_left(), 2)

func test_it_stands_between_the_free_and_the_paid_shields() -> void:
	_begin(1)
	run.owned_charms.append_array([Charm.patchwork_rug(), Charm.phoenix_feather(), Charm.chimney_sweep()] as Array[Charm])
	run.money = CharmEffects.PHOENIX_FEE
	for by: String in [Charm.CHIMNEY_SWEEP, Upgrade.FREE_THROW, Charm.PHOENIX_FEATHER, Charm.PATCHWORK_RUG]:
		assert_eq(run.fumble_shield(), by)
		assert_eq(String(run.forgive_fumble(false)["by"]), by)

func test_the_engine_plays_on_with_the_new_dice() -> void:
	_begin(1)
	for i in GameRun.BLOCK_SIZE:
		run.owned_pool[i] = DieDefinition.fixed(6, "fest")
	var engine := RoundEngine.new(run)
	engine.throw()
	var thrown := engine.throw()
	assert_eq([thrown["fumble"], thrown["forgiven"], thrown["reason"]], [false, true, Upgrade.FREE_THROW])
	assert_eq(engine.hand_note, "Freiwurf")
	assert_true(engine.has_rolled)
	assert_false(engine.best_selection().is_empty())
	assert_true(engine.throw()["fumble"], "der zweite zählt")
