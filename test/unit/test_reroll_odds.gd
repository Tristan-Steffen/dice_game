extends GutTest
## Die Neuwurf-Chance zählt mit der echten Fumble-Regel.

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
	var odds := RerollOdds.new(_v([4, 4, 1, 2, 3, 6]), _m(6), {2: _sides(), 3: _sides()})
	_run_all(odds)
	assert_eq(odds.total, 36)
	assert_between(odds.risk(), 0.0, 1.0)

func test_counts_match_the_real_rule() -> void:
	var values := _v([4, 4, 1, 2, 3, 6])
	var odds := RerollOdds.new(values, _m(6), {2: _sides()})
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
	odds.step(100)
	assert_false(odds.done())
	assert_eq(odds.total, 100)
	_run_all(odds)
	assert_eq(odds.total, RerollOdds.SAMPLES)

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
