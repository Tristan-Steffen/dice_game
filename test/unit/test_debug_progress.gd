extends GutTest
## Die Debug-Tasten für Etappen und Bits: sie zählen wie Gespieltes, ohne Beute.

var run: GameRun

func after_each() -> void:
	Prestige.ENABLED = false

func before_each() -> void:
	run = GameRun.new_run()

func test_stages_added_in_the_opening_shop_beat_the_boss() -> void:
	Prestige.ENABLED = true
	for n in 3:
		run.debug_add_stage()
		assert_eq([run.stages_won, run.stage.number, run.stage_number, run.stage_history.size()], [n + 1, n + 1, n + 1, n + 1])
		assert_eq(run.secret_stock.size(), GameRun.SECRET_BAYS_MAX if n == 2 else GameRun.SECRET_BAYS, "der Boss öffnet den Tresor")
	assert_eq([run.bosses_beaten, run.current_quarter()], [1, 2])
	assert_true(run.shop_open())
	assert_true(run.pot.loot.is_empty())
	assert_eq(run.bits, 0, "Bits gibt nur die eigene Taste")
	run.debug_add_bits(5 * GameRun.BITS_PER_LAMP)
	assert_gt(Prestige.worth_of(run, true), 0.0, "Aufgeben zahlt jetzt")
	assert_true(run.begin_stage())
	assert_eq([run.stage.number, run.stage.quarter, run.stage.tower.width], [4, 2, Stage.WIDTHS[1][0]])

func test_the_keys_fall_silent_before_the_end_of_the_run() -> void:
	for n in 20:
		run.debug_add_stage()
	assert_eq([run.stages_won, run.bosses_beaten, run.stage.number], [11, 3, 11], "das Ende gibt es nur durch Spielen")
	assert_false(run.run_won())
	assert_true(run.begin_stage())
	assert_eq([run.stage.number, run.stage.chain.length], [12, Stage.boss_length(4)])

func test_bits_before_the_first_stage_stay_with_the_run() -> void:
	run.debug_add_bits(40)
	assert_eq([run.stages_won, run.stage], [0, null], "keine Etappe gilt als gewonnen")
	assert_true(run.begin_stage())
	assert_eq([run.stage.number, run.lamps(), run.register()], [1, 2, 8])

func test_a_running_stage_becomes_the_next_one() -> void:
	run.begin_stage()
	run.debug_add_stage()
	assert_eq(run.stage.tower.torn, 0)
	run.debug_add_stage()
	assert_true(run.stage_running())
	assert_true(run.at_boss(), "Etappe 3 ist der Boss")
	assert_false(run.can_finish_stage())
	run.debug_add_bits(Stage.boss_length(1) * GameRun.BITS_PER_LAMP)
	assert_eq(run.stage.chain.gold, Stage.boss_length(1), "die Lampen brennen sofort am Boss")
	assert_true(run.can_finish_stage())
	run.finish_stage()
	assert_eq([run.stages_won, run.bosses_beaten], [3, 1])

func test_added_bits_keep_the_hands() -> void:
	run.begin_stage()
	var hands := run.hands_left()
	run.debug_add_bits(5)
	assert_eq(run.hands_left(), hands)
	assert_true(run.pot.loot.is_empty())
