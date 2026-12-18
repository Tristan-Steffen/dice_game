extends GutTest
## Balance-Simulator: ganze Läufe ohne Tisch, je Bot ohne Fehler, je Seed gleich.

const SimRun := preload("res://tools/sim/sim_run.gd")
const Zufall := preload("res://tools/sim/sim_bot_zufall.gd")
const Gierig := preload("res://tools/sim/sim_bot_gierig.gd")
const MAX_ROUNDS := 3

func _play(bot, run_seed: int, options := {}, max_rounds := MAX_ROUNDS) -> Dictionary:
	var sim = SimRun.new()
	var line: Dictionary = sim.play(run_seed, bot, max_rounds, [], options)
	assert_true(sim.completed, "der Lauf endet regulär")
	return line

func _assert_clean(line: Dictionary) -> void:
	assert_ne(line["ended"], "error", "kein Fehler: %s" % line.get("reason", ""))
	assert_true(line["ended"] in ["blind", "boss", "won", "max_rounds"])
	assert_false((line["rounds"] as Array).is_empty(), "mindestens eine Runde gespielt")

func test_random_bot_finishes_without_error() -> void:
	for s in [11, 12, 13]:
		_assert_clean(_play(Zufall.new(), s))

func test_greedy_bot_finishes_without_error() -> void:
	var line := _play(Gierig.new(), 21)
	_assert_clean(line)
	assert_false((line["score_share"] as Dictionary).is_empty(), "Punkt-Anteile gebucht")

func test_same_seed_gives_the_same_line() -> void:
	for bot_script in [Zufall, Gierig]:
		var a := JSON.stringify(_play(bot_script.new(), 5))
		var b := JSON.stringify(_play(bot_script.new(), 5))
		assert_eq(a, b, "derselbe Seed, dieselbe Zeile")

## Die Invarianten am Rundenende stehen im Protokoll; eine verletzte wäre ein "error".
func test_round_log_holds_the_invariants() -> void:
	var line := _play(Zufall.new(), 31)
	for entry: Dictionary in line["rounds"]:
		assert_true(int(entry["money_end"]) >= 0)
		assert_true(int(entry["energy_end"]) >= 0)
		assert_true(entry.has("dep") and entry.has("shattered") and entry.has("pot") and entry.has("blind"))
		assert_true(float(entry["factor"]) >= 1.0 and float(entry["factor"]) <= Pot.factor_of(Pot.MAX_KEEPS))
	assert_true(line.has("offered") and line.has("taken"))

## Jede Expansion samt zufälliger Patches (auch Firmware) läuft ohne Fehler durch.
func test_every_expansion_runs_with_patches() -> void:
	for i in Expansion.IDS.size():
		var id: String = Expansion.IDS[i]
		var line := _play(Zufall.new(), 60 + i, {"grant": [id], "grant_patches": "5"})
		_assert_clean(line)
		assert_eq(line["rig"], [id], "%s steckt" % id)

## Der gierige Bot mit Expansions, Aufschub und Topf-Politik erreicht den ersten Boss ohne Fehler.
func test_greedy_reaches_the_boss_with_a_rig() -> void:
	var bot = Gierig.new()
	bot.set_policy({"postpone": "once", "take": "factor", "take_at": "2"})
	var line := _play(bot, 3, {"grant": [Expansion.BACKUP, Expansion.PROGNOSE]}, 6)
	_assert_clean(line)
	var postponed := 0
	for entry: Dictionary in line["rounds"]:
		postponed += int(entry["postponed"])
	assert_true(int(line["reached_round"]) < 5 or postponed == 1, "einmal aufgeschoben")

## Ablation: was gesperrt ist, liegt nie aus und wird nie genommen; derselbe Seed mit
## derselben Sperre ergibt dieselbe Zeile.
## Jede Topf-Politik: nach jeder geschafften Runde steht genau eine Entscheidung im Protokoll.
func test_every_pot_policy_decides_each_round() -> void:
	for policy in [{"take": "always"}, {"take": "never"}, {"take": "factor", "take_at": "2"},
			{"take": "crystals", "take_at": "30"}]:
		var bot = Gierig.new()
		bot.set_policy(policy)
		var line := _play(bot, 8, {}, 4)
		_assert_clean(line)
		var takes := 0
		for entry: Dictionary in line["rounds"]:
			if int(entry["stages"]) >= 1 and not bool(entry["boss"]):
				assert_false((entry["pot"] as Dictionary).is_empty(), "%s: Runde %d entschieden" % [policy, int(entry["round"])])
			if bool((entry["pot"] as Dictionary).get("take", false)):
				takes += 1
		if policy["take"] == "never":
			assert_eq(takes, 0)
		if policy["take"] == "always":
			assert_gt(takes, 0)

func test_banned_ids_never_show_and_stay_reproducible() -> void:
	# Der erste Seed, dessen Grundlauf Runde 1 überlebt - sonst liegt nichts Sperrbares aus.
	var run_seed := 42
	var targets: Array = []
	while targets.is_empty() and run_seed < 80:
		run_seed += 1
		var base := _play(Zufall.new(), run_seed)
		for entry: Dictionary in base["offered"]:
			var key := "%s:%s" % [entry["kind"], entry["id"]]
			if entry["kind"] in ["charm", "card_pack", "secret", "soul"] and not targets.has(key):
				targets.append(key)
	assert_false(targets.is_empty(), "der Grundlauf bietet etwas an")
	var banned := targets.slice(0, 4)
	var lines: Array = []
	for _i in 2:
		var sim = SimRun.new()
		lines.append(sim.play(run_seed, Zufall.new(), MAX_ROUNDS, banned))
		assert_true(sim.completed)
	var line: Dictionary = lines[0]
	_assert_clean(line)
	assert_eq((line["ban_leaks"] as Array).size(), 0, "keine Sperre geleckt")
	for list_name in ["offered", "taken"]:
		for entry: Dictionary in line[list_name]:
			var key := "%s:%s" % [entry["kind"], entry["id"]]
			assert_false(banned.has(key), "%s in %s" % [key, list_name])
	assert_eq(JSON.stringify(lines[0]), JSON.stringify(lines[1]), "gleiche Sperre, gleiche Zeile")
