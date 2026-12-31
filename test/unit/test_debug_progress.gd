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
	assert_eq(run.quarter_levels, [Stage.LEVELS_PER_GOAL] as Array[int])
	assert_true(run.shop_open())
	assert_true(run.pot.loot.is_empty())
	assert_gt(Prestige.worth_of(run, true), 0.0, "Aufgeben zahlt jetzt")
	assert_true(run.begin_stage())
	assert_eq([run.stage.number, run.stage.quarter, run.stage.base], [4, 2, Stage.LEVELS_PER_GOAL])
	assert_eq([run.stage.target, run.stage.level()], [Stage.LEVELS_PER_GOAL, 0])

func test_the_keys_fall_silent_before_the_end_of_the_run() -> void:
	for n in 20:
		run.debug_add_stage()
	assert_eq([run.stages_won, run.quarter_levels, run.stage.number], [11, [10, 10, 10] as Array[int], 11], "das Ende gibt es nur durch Spielen")
	assert_false(run.run_won())
	assert_true(run.begin_stage())
	assert_eq([run.stage.number, run.stage.target, run.stage.base], [12, 20, 30])

func test_levels_added_between_quarters_count_for_the_new_one() -> void:
	for n in 3:
		run.debug_add_stage()
	run.debug_add_levels(4)
	assert_eq([run.stage_state()["level"], run.stage_state()["goal"]["run"]["level"], run.quarter_levels], [4, 14, [10] as Array[int]])
	assert_true(run.begin_stage())
	assert_eq([run.stage.level(), run.stage.run_level()], [4, 14])
	for n in 3:
		run.debug_add_stage()
	assert_eq(run.quarter_levels, [10, 10] as Array[int], "die vier zählen mit, sechs kamen dazu")

func test_levels_before_the_first_stage_stay_with_the_run() -> void:
	run.debug_add_levels(5)
	assert_eq(run.stages_won, 0)
	var goal: Dictionary = run.stage_state()["goal"]
	assert_eq([goal["away"], goal["level"], goal["quarter"]], [3, 5, 1], "keine Etappe gilt als gewonnen")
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
