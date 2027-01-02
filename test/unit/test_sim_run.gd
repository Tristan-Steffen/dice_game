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

func test_the_greedy_bot_tears_rows() -> void:
	var line := _play(BotGierig.new(), 3, 1)
	var stage: Dictionary = line["rounds"][0]
	assert_gt(int(stage["centre_runs"]), 0)
	assert_eq(int(stage["level"]), int(stage["centre_runs"]) * Stage.WIDTHS[0][0] / GameRun.BITS_PER_LAMP)
	assert_eq(int(stage["dep"].get("loot", 0)), int(stage["centre_runs"]), "je Reihe ein Stück")
	assert_false(line["score_share"].is_empty())

## Der Zufalls-Bot besiegt den ersten Boss nicht: der Lauf endet dort.
func test_a_run_ends_at_a_standing_boss() -> void:
	var line := _play(BotZufall.new(), 7, 6)
	assert_eq([line["ended"], line["reached_round"]], [Stage.LOST_BOSS, 2])
	assert_true(line["rounds"].back()["boss"])

func test_a_ban_keeps_its_charm_out() -> void:
	var line := _play(BotGierig.new(), 3, 2)
	var charms: Array = line["offered"].filter(func(entry: Dictionary) -> bool: return entry["kind"] == "charm")
	assert_false(charms.is_empty())
	var banned: Array = ["charm:%s" % charms[0]["id"]]
	assert_true(SimBan.invalid_entries(banned).is_empty())
	var without := _play(BotGierig.new(), 3, 2, banned)
	assert_eq(without["ban_leaks"], [])
	assert_gt((without["ban_hits"] as Dictionary).size(), 0)
