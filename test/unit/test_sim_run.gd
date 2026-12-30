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
	assert_gt(int(stage["level"]), 0)
	assert_eq(int(stage["centre_runs"]), int(stage["level"]))
	assert_gt(int(stage["dep"].get("loot", 0)), 0, "die Mitte zahlt Beute")
	assert_false(line["score_share"].is_empty())

## Der Zufalls-Bot erreicht das erste Ziel nicht: der Lauf endet dort, nie mit einem Sieg.
func test_a_run_ends_at_a_missed_goal() -> void:
	var line := _play(BotZufall.new(), 7, 6)
	assert_eq([line["ended"], line["reached_round"]], [Stage.LOST_NO_GOAL, 2])
	assert_true(line["rounds"].back()["goal_stage"])
	assert_false(line.has("won"))

func test_a_ban_keeps_its_condition_out() -> void:
	var banned: Array = BarRule.ids().slice(1).map(func(id: String) -> String: return "condition:%s" % id)
	assert_true(SimBan.invalid_entries(banned).is_empty())
	var sim = SimRun.new()
	sim.run = GameRun.new_run()
	sim.ban = SimBan.new(banned)
	sim.run.begin_stage()
	sim.run.stage.bars[Stage.CENTER]["rules"].append(BarRule.make(BarRule.NARROW))
	sim._note_rules()
	assert_true(sim.run.stage.bars[Stage.CENTER]["rules"].all(func(rule: BarRule) -> bool: return rule.id == BarRule.FLAT))
	assert_eq(sim.ban_leaks, [])
	assert_eq(_play(BotGierig.new(), 3, 1, banned)["ban_leaks"], [])
