extends GutTest
## Freiwurf: je Etappe so viele Fumbles geschenkt, vor dem Flickenteppich.

const Drive := preload("res://test/stage_drive.gd")

var run: GameRun

func before_all() -> void:
	Prestige.ENABLED = true

func after_all() -> void:
	Prestige.ENABLED = false

func _begin(level: int) -> void:
	var prestige := Prestige.new()
	prestige.levels = {Upgrade.FREE_THROW: level} if level > 0 else {}
	run = GameRun.new_run(prestige)
	Drive.begin(run)
	run.choose_block(0)

func test_without_the_upgrade_there_is_none() -> void:
	_begin(0)
	assert_eq(run.free_throws_left(), -1)
	assert_eq(run.forgive_fumble(), "")

func test_it_forgives_completely_and_returns_with_the_next_stage() -> void:
	_begin(2)
	for left: int in [1, 0]:
		assert_eq(run.forgive_fumble(), Upgrade.FREE_THROW)
		assert_eq(run.free_throws_left(), left)
	assert_eq(run.forgive_fumble(), "", "verbraucht, auch für jeden anderen Block")
	assert_eq([run.farkle_count, run.stage_fumbles, run.priced_fumbles, run.ash_fumbles], [0, 0, 0, 0])
	assert_eq(run.uses_left(0), GameRun.USES_PER_BLOCK)
	Drive.win(run)
	Drive.begin(run)
	assert_eq(run.free_throws_left(), 2)

func test_it_answers_before_the_patchwork() -> void:
	_begin(1)
	run.owned_charms.append(Charm.patchwork_rug())
	for by: String in [Upgrade.FREE_THROW, Charm.PATCHWORK_RUG]:
		assert_eq(run.fumble_shield(), by)
		assert_eq(run.forgive_fumble(), by)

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
