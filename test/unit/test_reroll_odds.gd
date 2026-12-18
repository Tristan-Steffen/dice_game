extends GutTest
## Die Neuwurf-Chance zählt mit der echten Fumble-Regel; gezeigt wird nur ihre Stufe.

func _v(values: Array) -> Array[int]:
	var out: Array[int] = []
	out.assign(values)
	return out

func _m(count: int) -> Array[String]:
	var out: Array[String] = []
	for _i in count:
		out.append("")
	return out

func _sides() -> Dictionary:
	return {"values": [1, 2, 3, 4, 5, 6], "materials": ["", "", "", "", "", ""]}

func _run_all(odds: RerollOdds) -> void:
	while not odds.done():
		odds.step(500)

func test_nothing_to_reroll_is_done_at_once() -> void:
	var odds := RerollOdds.new(_v([4, 4, 1, 2, 3, 6]), _m(6), {})
	assert_true(odds.done())
	assert_eq(odds.risk(), -1.0)

func test_small_rerolls_are_enumerated_exactly() -> void:
	# Paar 4 gehalten, zwei Würfel neu: 36 Ausgänge, jeder genau einmal.
	var odds := RerollOdds.new(_v([4, 4, 1, 2, 3, 6]), _m(6), {2: _sides(), 3: _sides()}, [] as Array[String],
		{}, {}, false, 0, true)
	_run_all(odds)
	assert_eq(odds.total, 36)
	assert_between(odds.risk(), 0.0, 1.0)

func test_counts_match_the_real_rule() -> void:
	var values := _v([4, 4, 1, 2, 3, 6])
	var odds := RerollOdds.new(values, _m(6), {2: _sides()}, [] as Array[String], {}, {}, false, 0, true)
	_run_all(odds)
	var safe := 0
	for face in [1, 2, 3, 4, 5, 6]:
		var rolled := values.duplicate()
		rolled[2] = face
		if DiceScoring.is_strictly_better(rolled, values):
			safe += 1
	assert_eq(odds.total, 6)
	assert_eq(odds.safe, safe)
	var listed := 0.0
	for entry in odds.outs():
		listed += float(entry["chance"])
	assert_almost_eq(listed, float(safe) / 6.0, 0.0001, "die Kombinationen teilen die sicheren Ausgänge")

func test_large_rerolls_are_sampled() -> void:
	var reroll := {}
	for slot in 6:
		reroll[slot] = _sides()
	var odds := RerollOdds.new(_v([1, 2, 3, 4, 6, 6]), _m(6), reroll, [] as Array[String], {}, {}, false, 7)
	assert_false(odds.exact())
	odds.step(RerollOdds.MIN_SAMPLES - 1)
	assert_false(odds.done(), "unter der Mindestzahl entscheidet keine Stichprobe")
	_run_all(odds)
	assert_between(odds.total, RerollOdds.MIN_SAMPLES, RerollOdds.SAMPLES)
	var again := RerollOdds.new(_v([1, 2, 3, 4, 6, 6]), _m(6), reroll, [] as Array[String], {}, {}, false, 7)
	_run_all(again)
	assert_eq(again.risk(), odds.risk(), "gleicher Seed, gleiche Stufe")

func test_risk_steps_and_words() -> void:
	assert_eq(RerollOdds.risk_step(0.0), 0)
	assert_eq(RerollOdds.risk_step(0.1), 0)
	assert_eq(RerollOdds.risk_step(0.2), 1)
	assert_eq(RerollOdds.risk_step(0.35), 2)
	assert_eq(RerollOdds.risk_step(0.45), 3)
	assert_eq(RerollOdds.risk_step(1.0), 4)
	assert_eq(RerollOdds.risk_word(0.0), "sicher")
	assert_eq(RerollOdds.risk_word(0.45), "hoch")

func test_a_sample_is_cheap_enough_for_a_frame() -> void:
	var reroll := {}
	for slot in 6:
		reroll[slot] = _sides()
	var odds := RerollOdds.new(_v([1, 2, 3, 4, 6, 6]), _m(6), reroll)
	var start := Time.get_ticks_usec()
	odds.step(200)
	var per := float(Time.get_ticks_usec() - start) / 200.0
	gut.p("Neuwurf-Stichprobe: %.1f µs je Ausgang" % per)
	assert_lt(per, 2000.0)

## Genaue Fumble-Quote aller Ausgänge, wie die Regel sie fällt (hand_options + options_beat).
func _exact_share(values: Array[int], slots: Array, charms: Array[String]) -> float:
	var old := DiceScoring.hand_options(values, charms, false, _m(6), {}, {})
	var outcomes := int(pow(6, slots.size()))
	var fumbles := 0
	for code in outcomes:
		var rolled := values.duplicate()
		var c := code
		for slot: int in slots:
			rolled[slot] = 1 + c % 6
			c /= 6
		if not DiceScoring.options_beat(DiceScoring.hand_options(rolled, charms, false, _m(6), {}, {}), old):
			fumbles += 1
	return float(fumbles) / float(outcomes)

func _near_bound(share: float) -> bool:
	for bound in RerollOdds.RISK_BOUNDS:
		if absf(share - bound) < 0.04:
			return true
	return false

func test_the_fast_level_agrees_with_exact_enumeration() -> void:
	var charms: Array[String] = [Charm.RABBITS_FOOT, Charm.HORSESHOE]
	var cases := [
		[[4, 4, 1, 2, 3, 6], [2]], [[4, 4, 1, 2, 3, 6], [2, 3]], [[4, 4, 1, 2, 3, 6], [2, 3, 5]],
		[[5, 5, 5, 2, 3, 1], [3, 4, 5]], [[1, 2, 3, 4, 6, 6], [4, 5]], [[6, 6, 2, 2, 3, 1], [4, 5]],
		[[1, 3, 4, 6, 2, 2], [0, 1, 2, 3]], [[3, 3, 3, 3, 1, 2], [4, 5]], [[2, 4, 6, 1, 1, 5], [0, 1, 2, 5]],
		[[6, 5, 4, 3, 2, 2], [5]], [[1, 1, 2, 2, 3, 3], [4, 5]], [[6, 6, 6, 1, 2, 4], [3, 4, 5]],
	]
	var checked := 0
	for entry in cases:
		var values := _v(entry[0])
		var slots: Array = entry[1]
		var reroll := {}
		for slot: int in slots:
			reroll[slot] = _sides()
		var exact := _exact_share(values, slots, charms)
		var odds := RerollOdds.new(values, _m(6), reroll, charms, {}, {}, false, 11)
		_run_all(odds)
		var want := RerollOdds.risk_step(exact)
		gut.p("%s neu %s: genau %.3f (Stufe %d), schnell %.3f nach %d Ausgängen" % [values, slots, exact, want,
			odds.risk(), odds.total])
		var got := odds.level()
		if _near_bound(exact):
			assert_between(got, want - 1, want + 1, "%s neu %s: genau %.2f an einer Grenze" % [values, slots, exact])
		else:
			assert_eq(got, want, "%s neu %s: genau %.2f" % [values, slots, exact])
			checked += 1
		if exact <= 0.0 and odds.exact():
			assert_eq(odds.risk(), 0.0, "sicher heißt sicher")
		if exact > 0.0:
			assert_ne(RerollOdds.risk_word(odds.risk()), "sicher", "nie ein falsches „sicher“")
	assert_gt(checked, 4, "genug Lagen liegen fern einer Grenze")
