extends GutTest
## Der Zeitplan der Zählung: Schläge, Krit-Takt, Klick und Marken.

func _add(base: float, mult: float, kind := CountPlan.DIE) -> Dictionary:
	return {"kind": kind, "src": {}, "slot": 0, "crit": 1.0, "base_after": base, "mult_after": mult, "who": "", "before": [], "after": []}

func _crit(base: float, mult: float, x: float, who := "Glas") -> Dictionary:
	var step := _add(base, mult)
	step.merge({"crit": x, "who": who}, true)
	return step

func _hand(adds: int, crits: Array) -> Array[Dictionary]:
	var out: Array[Dictionary] = [_add(10.0, 2.0, CountPlan.COMBO)]
	var base := 10.0
	var mult := 2.0
	for i in adds:
		base += 5.0
		out.append(_add(base, mult))
	for x: float in crits:
		mult *= x
		out.append(_crit(base, mult, x))
	return out

func _plan(steps: Array[Dictionary], skip := {}) -> Dictionary:
	return CountPlan.lay(steps, steps[-1]["base_after"] * steps[-1]["mult_after"], 500.0, skip)

func test_beats_follow_each_other_and_end_on_the_real_values() -> void:
	var plan := _plan(_hand(4, [2.0, 3.0]))
	var last := 0.0
	for beat: Dictionary in plan["beats"]:
		assert_gt(float(beat["land"]), last)
		assert_lte(float(beat["launch"]), float(beat["at"]))
		last = beat["land"]
	assert_eq(plan["base"], 30.0)
	assert_eq(plan["mult"], 12.0)
	assert_gte(float(plan["merge_at"]), last)
	assert_gt(float(plan["end"]), float(plan["merge_at"]))

func test_a_crit_multiplies_the_running_mult() -> void:
	var beat: Dictionary = _plan(_hand(1, [2.0, 3.0]))["beats"][-1]
	assert_eq([beat["mult_before"], beat["crit"], beat["mult"]], [4.0, 3.0, 12.0])

func test_many_adds_fall_as_chords_but_crits_stay_single() -> void:
	var plan := _plan(_hand(40, [2.0, 2.0, 2.0]))
	var crits := (plan["beats"] as Array).filter(CountPlan.is_crit)
	assert_eq(crits.size(), 3)
	assert_lte((plan["beats"] as Array).size(), 3 + 1 + CountPlan.CHORDS)

func test_a_normal_hand_is_quick_and_the_longest_is_capped() -> void:
	assert_lt(float(_plan(_hand(4, []))["end"]), 2.5)
	assert_lt(float(_plan(_hand(6, [2.0, 1.5, 3.0]))["end"]), 5.5)
	var many: Array = []
	many.resize(120)
	many.fill(2.0)
	assert_lte(float(_plan(_hand(60, many))["merge_at"]), CountPlan.MAX_TIME + 0.01)

func test_a_click_drops_the_rest_as_one_beat() -> void:
	var steps := _hand(6, [2.0, 3.0])
	var plan := _plan(steps, {"at": 0.9, "hard": false})
	var fall: Dictionary = plan["beats"][-1]
	assert_true(fall["all"])
	assert_almost_eq(float(fall["land"]), 0.9 + CountPlan.SKIP_FALL, 0.001)
	assert_lt(float(plan["end"]), 0.9 + 0.4)
	var seen := 0
	for beat: Dictionary in plan["beats"]:
		seen += (beat["steps"] as Array).size()
	assert_eq(seen, steps.size(), "kein Schritt geht verloren")
	assert_eq(plan["mult"], 12.0)
	assert_eq((plan["marks"] as Array).size(), 2, "auch übersprungene Krits lassen ihre Marke")

func test_a_second_click_sets_the_total_at_once() -> void:
	assert_almost_eq(float(_plan(_hand(6, [2.0]), {"at": 1.0, "hard": true})["end"]), 1.0, 0.001)

func test_a_late_click_keeps_everything_counted() -> void:
	var plan := _plan(_hand(1, []))
	var late := _plan(_hand(1, []), {"at": float(plan["merge_at"]) + 0.02, "hard": true})
	assert_false((late["beats"] as Array).any(func(beat: Dictionary) -> bool: return beat["all"]))
	assert_almost_eq(float(late["end"]), float(plan["merge_at"]) + 0.02, 0.001)

func test_every_crit_leaves_a_mark_until_they_must_share() -> void:
	assert_eq((_plan(_hand(1, [2.0, 2.0, 2.0]))["marks"] as Array).size(), 3)
	var many: Array = []
	many.resize(20)
	many.fill(2.0)
	var shared: Array = _plan(_hand(1, many))["marks"]
	assert_eq(shared.size(), 1)
	assert_almost_eq(CountPlan.factor_of(shared[0]), pow(2.0, 20), 0.5)
	var varied: Array = range(20).map(func(i: int) -> float: return 2.0 + i)
	var marks: Array = _plan(_hand(1, varied))["marks"]
	assert_eq(marks.size(), CountPlan.MAX_MARKS)
	assert_true(marks[-1]["rest"])
	assert_eq((marks[-1]["crits"] as Array).size(), 20 - CountPlan.MAX_MARKS + 1)

func test_endless_numbers_do_not_break_the_plan() -> void:
	var steps := _hand(1, [2.0])
	steps[-1]["mult_after"] = INF
	var plan := CountPlan.lay(steps, INF, 500.0)
	assert_true(is_finite(float(plan["end"])))
	assert_eq(plan["heat"], 1.0)

## Echte Zerlegung: die Schritte laufen auf ihren Endstand und nennen, wer kritete.
func test_the_steps_of_a_real_hand() -> void:
	var dice: Array[int] = [5, 5, 1, 1]
	var materials: Array[String] = ["", "", DieMaterial.GLASS, DieMaterial.GLASS]
	var ids: Array[String] = [Charm.TWIN_RING]
	var breakdown := ScoreBreakdown.build(DiceScoring.best_hand(dice, ids, false, materials)["key"], dice, ids, false, materials)
	var steps := CountPlan.steps_of(breakdown, ids)
	assert_eq(steps[-1]["base_after"], breakdown["base"])
	assert_eq(steps[-1]["mult_after"], breakdown["mult"])
	var crits := steps.filter(CountPlan.is_crit)
	assert_eq(crits.size(), int(breakdown["crits"]))
	assert_true(crits.any(func(step: Dictionary) -> bool: return step["who"] == "Würfel · Glas"), str(crits.map(func(s: Dictionary) -> String: return s["who"])))
	var cues: Array = []
	for step in steps:
		for cue: Dictionary in (step["before"] as Array) + (step["after"] as Array):
			cues.append(cue["cue"])
	assert_eq(cues.count(CountPlan.CUE_DIE), (breakdown["die_steps"] as Array).size())
	assert_eq(cues.count(CountPlan.CUE_SCORED), 1)
