extends GutTest
## Balance-Simulator: ganze Läufe ohne Tisch, je Bot ohne Fehler, je Seed gleich.

const SimRun := preload("res://tools/sim/sim_run.gd")
const Zufall := preload("res://tools/sim/sim_bot_zufall.gd")
const Gierig := preload("res://tools/sim/sim_bot_gierig.gd")
const MAX_ROUNDS := 3

func _play(bot, run_seed: int) -> Dictionary:
	var sim = SimRun.new()
	var line: Dictionary = sim.play(run_seed, bot, MAX_ROUNDS, [])
	assert_true(sim.completed, "der Lauf endet regulär")
	return line

func _assert_clean(line: Dictionary) -> void:
	assert_ne(line["ended"], "error", "kein Fehler: %s" % line.get("reason", ""))
	assert_true(line["ended"] in ["game_over", "max_rounds"])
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
		assert_true(int(entry["money"]) >= 0)
		assert_true(int(entry["energy"]) >= 0)
	assert_true(line.has("offered") and line.has("taken"))

## Ablation: was gesperrt ist, liegt nie aus und wird nie genommen; derselbe Seed mit
## derselben Sperre ergibt dieselbe Zeile.
func test_banned_ids_never_show_and_stay_reproducible() -> void:
	# Seed 42: der Grundlauf muß Runde 1 überleben, sonst liegt nichts Sperrbares aus.
	var base := _play(Zufall.new(), 42)
	var targets: Array = []
	for entry: Dictionary in base["offered"]:
		var key := "%s:%s" % [entry["kind"], entry["id"]]
		if entry["kind"] in ["charm", "clause", "card_pack", "secret", "soul"] and not targets.has(key):
			targets.append(key)
	assert_false(targets.is_empty(), "der Grundlauf bietet etwas an")
	var banned := targets.slice(0, 4)
	var lines: Array = []
	for _i in 2:
		var sim = SimRun.new()
		lines.append(sim.play(42, Zufall.new(), MAX_ROUNDS, banned))
		assert_true(sim.completed)
	var line: Dictionary = lines[0]
	_assert_clean(line)
	assert_eq((line["ban_leaks"] as Array).size(), 0, "keine Sperre geleckt")
	for list_name in ["offered", "taken"]:
		for entry: Dictionary in line[list_name]:
			var key := "%s:%s" % [entry["kind"], entry["id"]]
			assert_false(banned.has(key), "%s in %s" % [key, list_name])
	assert_eq(JSON.stringify(lines[0]), JSON.stringify(lines[1]), "gleiche Sperre, gleiche Zeile")
