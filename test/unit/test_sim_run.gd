extends GutTest
## Balance-Simulator (tools/sim): er kennt die Regeln der Etappe. Hier laufen nur winzige, gesäte Läufe.

const SimRun := preload("res://tools/sim/sim_run.gd")
const SimBan := preload("res://tools/sim/sim_ban.gd")
const BotZufall := preload("res://tools/sim/sim_bot_zufall.gd")
const BotGierig := preload("res://tools/sim/sim_bot_gierig.gd")
## Auch laden, was hier niemand spielt: es muß wenigstens parsen.
const SimMain := preload("res://tools/sim/sim_main.gd")

func _play(bot, p_seed: int, stages: int, banned: Array = []) -> Dictionary:
	var sim = SimRun.new()
	var line: Dictionary = sim.play(p_seed, bot, stages, banned)
	assert_true(sim.completed)
	assert_ne(String(line["ended"]), SimRun.ENDED_ERROR, String(line.get("reason", "")))
	return line

func test_a_seeded_run_plays_the_same_twice() -> void:
	var first := _play(BotZufall.new(), 7, 3)
	assert_eq(JSON.stringify(_play(BotZufall.new(), 7, 3)), JSON.stringify(first))
	assert_gt(first["rounds"].size(), 0)
	var stage: Dictionary = first["rounds"][0]
	assert_eq(int(stage["round"]), 1)
	assert_lte(int(stage["hands"]) + int(stage["fumbles"]), GameRun.USES_PER_BLOCK * (GameRun.BLOCK_COUNT + 1) + 1)

func test_the_greedy_bot_fills_the_centre() -> void:
	var line := _play(BotGierig.new(), 3, 1)
	var stage: Dictionary = line["rounds"][0]
	assert_gt(int(stage["stages"]), 0, "ein voller Durchgang")
	assert_gt(int(stage["centre_runs"]), 0)
	assert_gt(int(stage["dep"].get("loot", 0)), 0, "die Mitte zahlt Beute")
	assert_false(line["score_share"].is_empty())

func test_a_ban_keeps_its_condition_out() -> void:
	var banned := ["condition:%s" % BarRule.NARROW, "condition:%s" % BarRule.SWIFT]
	assert_true(SimBan.invalid_entries(banned).is_empty())
	assert_eq(_play(BotZufall.new(), 5, 1, banned)["ban_leaks"], [])
	assert_eq(_play(BotGierig.new(), 3, 1, banned)["ban_leaks"], [])
