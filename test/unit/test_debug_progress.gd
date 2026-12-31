extends GutTest
## Die Debug-Tasten „+1 Etappe“ und „+5 Level“: sie zählen wie Gespieltes, ohne Beute und Angebot.

var run: GameRun

func after_each() -> void:
	Prestige.ENABLED = false

func before_each() -> void:
	run = GameRun.new_run()

func test_stages_added_in_the_opening_shop_reach_the_goal() -> void:
	Prestige.ENABLED = true
	for n in 3:
		run.debug_add_stage()
		assert_eq([run.stages_won, run.stage.number, run.stage_number], [n + 1, n + 1, n + 1])
	assert_eq(run.stage.level(), Stage.LEVELS_PER_GOAL, "das Ziel gilt als erreicht")
	assert_eq(run.last_goal, Stage.LEVELS_PER_GOAL)
	assert_true(run.shop_open())
	assert_true(run.pot.loot.is_empty())
	assert_gt(Prestige.worth_of(run, true), 0.0, "Aufgeben zahlt jetzt")
	assert_true(run.begin_stage())
	assert_eq(run.stage.number, 4)
	assert_eq(run.stage.target, 2 * Stage.LEVELS_PER_GOAL)

func test_levels_before_the_first_stage_stay_with_the_run() -> void:
	run.debug_add_levels(5)
	assert_eq(run.stages_won, 0)
	assert_eq(StageText.path(run.stage_state()).map(func(step: Dictionary) -> String: return step["state"]),
		["ahead", "ahead", "ahead"], "keine Etappe gilt als gewonnen")
	assert_true(run.begin_stage())
	assert_eq([run.stage.number, run.stage.level()], [1, 5])
	assert_eq(float(run.stage.bars[Stage.CENTER]["goal"]), Stage.cost_of(Stage.CENTER, 5))
	assert_eq((run.stage.bars[Stage.CENTER]["kinds"] as Array).size(), Stage.sections_of(Stage.CENTER, 5))

func test_a_running_stage_becomes_the_next_one() -> void:
	run.begin_stage()
	run.debug_add_stage()
	run.debug_add_stage()
	assert_true(run.stage_running())
	assert_true(run.stage.goal_stage, "Etappe 3 ist die Ziel-Etappe")
	assert_false(run.can_finish_stage())
	run.debug_add_levels(10)
	assert_true(run.can_finish_stage(), "das Ziel ist erreicht")
	run.finish_stage()
	assert_eq(run.stages_won, 3)

func test_added_levels_keep_the_hands() -> void:
	run.begin_stage()
	var hands := run.hands_left()
	run.debug_add_levels(5)
	assert_eq(run.hands_left(), hands)
	assert_true(run.pot.loot.is_empty())
