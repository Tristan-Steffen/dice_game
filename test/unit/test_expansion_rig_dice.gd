extends GutTest
## ExpansionRig, zweiter Teil: Shader, Hot-Swap, Runtime, Rekursion, Reinheit der Vorschau,
## Rücksetzen und Schnappschuß.

const LEG := Patch.Rarity.LEGENDARY
const COM := Patch.Rarity.COMMON
const FH := DiceScoring.FULL_HOUSE

func before_each() -> void:
	ExpansionRig.ENABLED = true

func after_each() -> void:
	ExpansionRig.ENABLED = false

func _rig(patch_id: String, n := 1, rarity := COM) -> ExpansionRig:
	var rig := ExpansionRig.new()
	rig.add(Patch.CATALOG[patch_id]["exp"])
	for i in n:
		rig.install(Patch.make(patch_id, rarity))
	return rig

func _rig_on(expansion_id: String) -> ExpansionRig:
	var rig := ExpansionRig.new()
	rig.add(expansion_id)
	return rig

func _rng(seed_value := 7) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng

func _i(values: Array) -> Array[int]:
	var typed: Array[int] = []
	typed.assign(values)
	return typed

func _mult(steps: Array[Dictionary], patch_id: String) -> float:
	var total := 0.0
	for s in steps:
		if s["patch"] == patch_id:
			total += s["mult"]
	return total

func _base(steps: Array[Dictionary], patch_id: String) -> float:
	var total := 0.0
	for s in steps:
		if s["patch"] == patch_id:
			total += s["base"]
	return total

func _growth(rig: ExpansionRig, materials: Array, levels: Array = [], key := FH) -> Vector2:
	return rig.shader_growth(key, {"materials": materials, "levels": levels}).get(key, Vector2.ZERO)

const THREE := ["gold", "ruby", "glass"]

# ------------------------------------------------------------ Shader

func test_shader_grows_taken_combo() -> void:
	var rig := _rig_on(Expansion.SHADER)
	var g := _growth(rig, ["gold", "", "ruby", "glass"])
	assert_almost_eq(g.x, 12.0, 0.001)
	assert_almost_eq(g.y, 1.5, 0.001)
	assert_eq(rig.shader_growth(FH, {"materials": ["", ""]}).size(), 0)
	assert_eq(rig.shader_growth(DiceScoring.NO_HAND, {"materials": THREE}).size(), 0)

func test_saturation() -> void:
	assert_almost_eq(_growth(_rig(Patch.SATURATION), THREE).y, 2.1, 0.001)
	assert_almost_eq(_growth(_rig(Patch.SATURATION, 5, LEG), THREE).y, 16.5, 0.001)

func test_primer() -> void:
	assert_almost_eq(_growth(_rig(Patch.PRIMER), THREE).x, 15.0, 0.001)
	assert_almost_eq(_growth(_rig(Patch.PRIMER, 5, LEG), THREE).x, 102.0, 0.001)

func test_color_depth() -> void:
	assert_almost_eq(_growth(_rig(Patch.COLOR_DEPTH), THREE).x, 12.0 * 1.3, 0.001)
	assert_almost_eq(_growth(_rig(Patch.COLOR_DEPTH, 5, LEG), THREE).x, 12.0 * 10.0, 0.001)
	assert_almost_eq(_growth(_rig(Patch.COLOR_DEPTH), ["gold", "gold", "gold"]).x, 12.0 * 1.1, 0.001)

func test_contrast() -> void:
	var same := ["gold", "gold", "gold"]
	assert_almost_eq(_growth(_rig_on(Expansion.SHADER), same).y, 1.5, 0.001)
	assert_almost_eq(_growth(_rig(Patch.CONTRAST), same).y, 2.0, 0.001)
	assert_almost_eq(_growth(_rig(Patch.CONTRAST, 5, LEG), same).y, 11.5, 0.001)
	assert_almost_eq(_growth(_rig(Patch.CONTRAST, 5, LEG), THREE).y, 1.5, 0.001)

func test_relief() -> void:
	var mats := ["gold", "ruby"]
	assert_almost_eq(_growth(_rig_on(Expansion.SHADER), mats, [3, 1]).x, 8.0, 0.001, "ohne Relief zählt die Stufe nicht")
	assert_almost_eq(_growth(_rig(Patch.RELIEF), mats, [3, 1]).x, 4.0 * 2.4, 0.001, "Stufe 3: zwei Stufen × 20 %")
	assert_almost_eq(_growth(_rig(Patch.RELIEF, 5, LEG), mats, [3, 1]).x, 4.0 * 12.0, 0.001)
	assert_almost_eq(_growth(_rig(Patch.RELIEF), mats).x, 8.0, 0.001, "ohne Stufen Stufe 1")

func test_global_illumination() -> void:
	var rig := _rig(Patch.GLOBAL_ILLUMINATION)
	var out := rig.shader_growth(FH, {"materials": THREE})
	assert_eq(out.size(), DiceScoring.HAND_PRIORITY.size())
	for key in DiceScoring.HAND_PRIORITY:
		assert_almost_eq(out[key].x, 3.0, 0.001)
		assert_almost_eq(out[key].y, 0.375, 0.001)

func test_monochrome() -> void:
	var rig := _rig(Patch.MONOCHROME)
	assert_true(rig.mono_needed())
	assert_eq(rig.shader_growth(FH, {"materials": THREE}).size(), 0)
	assert_true(rig.set_mono(DiceScoring.TWO_PAIR))
	assert_false(rig.mono_needed())
	var out := rig.shader_growth(FH, {"materials": THREE})
	assert_eq(out.keys(), [DiceScoring.TWO_PAIR])
	assert_almost_eq(out[DiceScoring.TWO_PAIR].x, 24.0, 0.001)
	rig.install(Patch.make(Patch.SATURATION), rig.get_expansion(Expansion.SHADER).slots.find(rig.get_expansion(Expansion.SHADER).firmware()))
	assert_eq(rig.mono_key, "", "Firmware raus, Wahl weg")

# ------------------------------------------------------------ Hot-Swap

func test_reroll_slots() -> void:
	var rig := _rig_on(Expansion.HOT_SWAP)
	assert_eq(rig.reroll_slots(_i([1, 2]), _i([0, 3])), _i([1, 2]))
	assert_eq(rig.reroll_slots(_i([0, 1, 2]), _i([]), true), _i([]))
	assert_eq(_rig(Patch.SUSTAINED_LOAD).reroll_slots(_i([1, 2]), _i([0, 3])), _i([0, 3]))
	assert_eq(_rig(Patch.PLUG_AND_PLAY).reroll_slots(_i([0, 1, 2]), _i([]), true), _i([0, 1, 2]))
	assert_eq(ExpansionRig.new().reroll_slots(_i([1]), _i([0])), _i([]))

func test_swap_carry_goes_into_hand_and_falls_with_it() -> void:
	var rig := _rig_on(Expansion.HOT_SWAP)
	rig.begin_round({})
	rig.note_swap([{"slot": 1, "base": 5.0, "mult": 1.0, "crits": [2.0]}], 1)
	var steps := rig.hand_steps(FH, {})
	assert_almost_eq(_base(steps, ""), 5.0, 0.001)
	assert_almost_eq(_mult(steps, ""), 1.0, 0.001)
	var crit := false
	for s in steps:
		crit = crit or is_equal_approx(s["x"], 2.0)
	assert_true(crit)
	rig.begin_hand()
	assert_eq(rig.hand_steps(FH, {}).size(), 0)

func test_throughput() -> void:
	var fire := [{"slot": 0, "base": 6.0, "eyes": 4.0, "mult": 0.0}]
	assert_almost_eq(_rig(Patch.THROUGHPUT).note_swap(fire, 1)["base"], 6.2, 0.001)
	assert_almost_eq(_rig(Patch.THROUGHPUT, 5, LEG).note_swap(fire, 1)["base"], 12.0, 0.001)

func test_queue() -> void:
	var rig := _rig(Patch.QUEUE)
	assert_almost_eq(rig.note_swap([], 3)["mult"], 3.0, 0.001)
	assert_almost_eq(rig.note_swap([], 2)["mult"], 4.5, 0.001, "4. und 5. Würfel")
	assert_almost_eq(_rig(Patch.QUEUE, 5, LEG).note_swap([], 3)["mult"], 120.0, 0.001)

func test_burst() -> void:
	assert_almost_eq(_rig(Patch.BURST).note_swap([], 4)["mult"], 5.0, 0.001)
	assert_almost_eq(_rig(Patch.BURST, 5, LEG).note_swap([], 6)["mult"], 175.0, 0.001)
	assert_eq(_rig(Patch.BURST, 5, LEG).note_swap([], 3)["mult"], 0.0)

func test_buffer() -> void:
	assert_almost_eq(_rig(Patch.BUFFER).fumble_loss(), 0.48, 0.0001)
	assert_almost_eq(_rig(Patch.BUFFER, 5, LEG).fumble_loss(), 0.0, 0.0001)

func test_burn_in_once_per_die_and_round() -> void:
	for c in [[1, COM, 1], [5, LEG, 30]]:
		var rig := _rig(Patch.BURN_IN, c[0], c[1])
		rig.begin_round({})
		assert_eq(rig.note_swap([{"slot": 2, "die": 14, "base": 1.0}], 1)["growth"], {2: c[2]})
		assert_eq(rig.note_swap([{"slot": 2, "die": 14, "base": 1.0}], 1)["growth"], {})
		rig.begin_round({})
		assert_eq(rig.note_swap([{"slot": 2, "die": 14, "base": 1.0}], 1)["growth"], {2: c[2]})

func test_swap_bonus_first_reroll_of_hand() -> void:
	for c in [[1, COM, 1], [5, LEG, 25]]:
		var rig := _rig(Patch.SWAP_BONUS, c[0], c[1])
		assert_eq(rig.note_swap([], 2)["money"], c[2])
		assert_eq(rig.note_swap([], 2)["money"], 0)
		rig.begin_hand()
		assert_eq(rig.note_swap([], 1)["money"], c[2])

func test_snapshot_restores_hand_state() -> void:
	var rig := _rig(Patch.QUEUE)
	rig.install(Patch.make(Patch.BURN_IN))
	rig.begin_round({})
	rig.note_swap([{"slot": 0, "base": 3.0}], 1)
	var snap := rig.snapshot()
	rig.note_swap([{"slot": 1, "base": 4.0}], 2)
	rig.restore(snap)
	assert_almost_eq(rig.carry["base"], 3.0, 0.001)
	assert_eq(rig.swap_count, 1)
	assert_false(rig.burned.has(1))
	rig.add(Expansion.ROLLBACK)
	rig.install(Patch.make(Patch.CRASHDUMP))
	rig.restore(rig.snapshot())
	rig.use_rollback({})
	assert_almost_eq(_mult(rig.hand_steps(FH, {}), Patch.CRASHDUMP), 4.0, 0.001, "Rollback-Lohn nach restore")

# ------------------------------------------------------------ Runtime

func test_quartz_passes_right_once() -> void:
	var rig := _rig_on(Expansion.RUNTIME)
	var r := rig.pass_quartz([2, 0, 1], {2: 1, 0: 3})
	assert_eq(r["passed"], {0: 1, 1: 3}, "je Quarz an den nächsten der Zählreihe")
	assert_eq(r["hits"].size(), 4, "zwei eigene, zwei weitergegebene")
	assert_eq(ExpansionRig.passed_total(r["hits"]), 4)
	var tail := rig.pass_quartz([0, 1], {1: 2})
	assert_true(tail["passed"].is_empty(), "der letzte gibt an niemanden weiter")
	var none := ExpansionRig.new().pass_quartz([2, 0], {2: 1})
	assert_true(none["passed"].is_empty(), "ohne Runtime bleibt Quarz bei sich")
	assert_eq(none["hits"].size(), 1)

func test_logbook() -> void:
	var hits := [{"slot": 0, "amount": 1, "passed": false}, {"slot": 1, "amount": 1, "passed": true},
		{"slot": 2, "amount": 2, "passed": false}]
	assert_almost_eq(_mult(_rig(Patch.LOGBOOK).hand_steps(FH, {"quartz_hits": hits}), Patch.LOGBOOK), 9.0, 0.001,
		"1,5 + 3 + 4,5: steigend je wirkendem Quarz")
	assert_almost_eq(_mult(_rig(Patch.LOGBOOK, 5, LEG).hand_steps(FH, {"quartz_hits": hits}), Patch.LOGBOOK), 120.0, 0.001)
	assert_eq(_mult(_rig(Patch.LOGBOOK).hand_steps(FH, {}), Patch.LOGBOOK), 0.0)

func test_threading() -> void:
	var hits := [{"slot": 3, "amount": 1, "passed": true}, {"slot": 1, "amount": 1, "passed": false}]
	assert_eq(_rig(Patch.THREADING).thread_quartz(hits), {}, "Vorschau: nur der sichere Teil")
	assert_eq(_rig(Patch.THREADING, 5, LEG).thread_quartz(hits), {3: 3}, "300 %: drei sichere")
	var rig := _rig(Patch.THREADING)
	var rng := _rng(2)
	var total := 0
	for i in 5000:
		total += int(rig.thread_quartz(hits, rng).get(3, 0))
	assert_almost_eq(total / 5000.0, 0.1, 0.02)
	assert_eq(_rig_on(Expansion.RUNTIME).thread_quartz(hits), {})

func test_heap() -> void:
	var hits := [{"slot": 0, "amount": 2, "passed": false}, {"slot": 1, "amount": 2, "passed": true},
		{"slot": 2, "amount": 1, "passed": true}]
	assert_almost_eq(_base(_rig(Patch.HEAP).hand_steps(FH, {"quartz_hits": hits}), Patch.HEAP), 18.0, 0.001,
		"6 je weitergegebener Auslösung, drei weitergegeben")
	assert_almost_eq(_base(_rig(Patch.HEAP, 5, LEG).hand_steps(FH, {"quartz_hits": hits}), Patch.HEAP), 525.0, 0.001)

func test_broadcast_lends_the_strongest_quartz_to_everyone() -> void:
	var rig := _rig(Patch.BROADCAST)
	var r := rig.pass_quartz([0, 1, 2, 3], {0: 1, 2: 3})
	assert_eq(r["passed"], {0: 3, 1: 3, 3: 3}, "das stärkste wirkt für alle anderen")
	var tie := rig.pass_quartz([1, 0], {0: 2, 1: 2})
	assert_eq(tie["passed"], {0: 2}, "Gleichstand: das erste der Reihe")

func test_installer() -> void:
	var rig := _rig(Patch.INSTALLER)
	var r := rig.pass_quartz([0, 1, 2], {0: 1}, {0: DieMaterial.QUARTZ, 1: DieMaterial.GOLD, 2: ""})
	assert_eq(r["install"], {}, "rechts liegt Gold")
	r = rig.pass_quartz([0, 1, 2], {0: 1, 1: 1}, {0: DieMaterial.QUARTZ, 1: DieMaterial.QUARTZ, 2: ""})
	assert_eq(r["install"], {"slot": 2})
	assert_eq(r["passed"], {1: 1, 2: 1}, "das Weitergeben bleibt")
	var done := rig.note_hand(FH, 1.0, 1.0, {"install": r["install"]})
	assert_eq(done["installs"], [{"slot": 2}])
	assert_eq(_rig_on(Expansion.RUNTIME).pass_quartz([0, 1], {0: 1}, {1: ""})["install"], {})

# ------------------------------------------------------------ Rekursion

func test_recursion_chances() -> void:
	assert_almost_eq(_rig_on(Expansion.RECURSION).recursion_chance(), 0.2, 0.0001)
	assert_almost_eq(_rig(Patch.BRANCHING).recursion_chance(), 0.224, 0.0001)
	assert_almost_eq(_rig(Patch.BRANCHING, 5, LEG).recursion_chance(), 0.7379, 0.001, "Plan: 74 %")
	var tail := _rig(Patch.TAIL_CALL, 5, LEG)
	assert_almost_eq(tail.recursion_chance(true), 0.8655, 0.001, "Plan: 87 %")
	assert_almost_eq(tail.recursion_chance(false), 0.2, 0.0001)
	assert_eq(ExpansionRig.new().recursion_chance(), 0.0)

func test_roll_distribution_matches_quarter_per_retrigger() -> void:
	var rig := _rig_on(Expansion.RECURSION)
	var rng := _rng(13)
	var extra := 0
	var n := 0
	for i in 400:
		var r := rig.roll_recursion({0: 10}, [0, 1], rng)
		extra += int(r["extra"].get(0, 0))
		n += 10
		assert_eq(r["chains"].size(), 10)
		assert_eq(int(r["misses"].get(0, 0)), 10, "jede Kette endet mit einem Fehlschlag")
	assert_almost_eq(float(extra) / n, 0.25, 0.03)

func test_roll_fuse_holds() -> void:
	var rig := _rig(Patch.TAIL_CALL, 5, LEG)
	var r := rig.roll_recursion({0: 1000}, [0], _rng(1))
	assert_true(int(r["links"]) <= ExpansionRig.FUSE)

func test_stack_depth() -> void:
	var chain := {"links": 3}
	assert_almost_eq(_mult(_rig(Patch.STACK_DEPTH).hand_steps(FH, {"chain": chain}), Patch.STACK_DEPTH), 3.0, 0.001)
	assert_almost_eq(_mult(_rig(Patch.STACK_DEPTH, 5, LEG).hand_steps(FH, {"chain": chain}), Patch.STACK_DEPTH), 90.0, 0.001)

func test_base_case() -> void:
	var chain := {"misses": {4: 2}}
	assert_eq(_rig(Patch.BASE_CASE).note_hand(FH, 1.0, 1.0, {"chain": chain})["growth"], {4: 2})
	assert_eq(_rig(Patch.BASE_CASE, 5, LEG).note_hand(FH, 1.0, 1.0, {"chain": chain})["growth"], {4: 60})

func test_return_value() -> void:
	var chain := {"chains": [5, 1]}
	assert_eq(_rig(Patch.RETURN_VALUE).note_hand(FH, 1.0, 1.0, {"chain": chain})["money"], 3)
	assert_eq(_rig(Patch.RETURN_VALUE, 5, LEG).note_hand(FH, 1.0, 1.0, {"chain": chain})["money"], 90)

func test_memoization_for_later_hands_of_round() -> void:
	for c in [[1, COM, 4.0], [5, LEG, 120.0]]:
		var rig := _rig(Patch.MEMOIZATION, c[0], c[1])
		rig.begin_round({})
		assert_eq(_mult(rig.hand_steps(FH, {"chain": {"longest": 4}}), Patch.MEMOIZATION), 0.0)
		rig.note_hand(FH, 1.0, 1.0, {"chain": {"longest": 4}})
		assert_almost_eq(_mult(rig.hand_steps(FH, {}), Patch.MEMOIZATION), c[2], 0.001)
		rig.begin_round({})
		assert_eq(_mult(rig.hand_steps(FH, {}), Patch.MEMOIZATION), 0.0)

func test_binary_tree() -> void:
	var rig := _rig(Patch.BINARY_TREE)
	assert_eq(rig.recursion_chance(true), 0.3)
	assert_false(rig.patch_offerable(Patch.BRANCHING))
	assert_false(rig.patch_offerable(Patch.TAIL_CALL))
	var rng := _rng(21)
	var links := 0
	for i in 300:
		var r := rig.roll_recursion({0: 5}, [0, 1, 2], rng)
		var extra := 0
		for s in r["extra"]:
			extra += int(r["extra"][s])
		assert_eq(extra % 2, 0, "ein Treffer löst zwei aus")
		assert_eq(extra, int(r["links"]))
		links += extra
	assert_gt(links, 0)

func test_loop_counter() -> void:
	var rig := _rig(Patch.LOOP_COUNTER)
	rig.note_hand(FH, 1.0, 1.0, {"chain": {"counted": 8}})
	var r := rig.roll_recursion({0: 3}, [0], _rng(1))
	assert_eq(r["all_again"], (8 + int(r["counted"])) / 10)
	assert_true(rig.explain(Expansion.RECURSION).has("Schleifenzähler 8 / 10"))
	assert_eq(_rig_on(Expansion.RECURSION).roll_recursion({0: 30}, [0], _rng(1))["all_again"], 0)

# ------------------------------------------------------------ Reinheit, Rücksetzen

func _full_rig() -> ExpansionRig:
	var rig := ExpansionRig.new()
	rig.add(Expansion.BOOTLOADER)
	rig.add(Expansion.PROGNOSE)
	rig.owned.append(Expansion.make(Expansion.RECURSION))  # drei nur für die Rechnung, der Lauf hält zwei
	for id in [Patch.CLOCK_RATE, Patch.SIGNATURE, Patch.LEARNING_RATE, Patch.MODEL_SIZE, Patch.MEMOIZATION, Patch.STACK_DEPTH]:
		rig.install(Patch.make(id, LEG))
	rig.begin_round({})
	rig.set_calls([FH])
	rig.note_hand(FH, 50.0, 6.0, {"chain": {"longest": 2}})
	return rig

func _state(rig: ExpansionRig) -> String:
	return var_to_str([rig.snapshot(), rig.hit_streak, rig.boot_hands, rig.boot_sources, rig.memo_longest,
		rig.loop_count, rig.training_rounds, rig.calls, rig.ensemble_used, rig.round_hit, rig.version_charge])

func test_preview_functions_are_pure() -> void:
	var rig := _full_rig()
	var facts := {"chain": {"links": 2}, "materials": THREE, "postponed": 3}
	var before := _state(rig)
	var a := rig.hand_steps(FH, facts)
	var b := rig.final_steps(FH, facts)
	rig.shader_growth(FH, facts)
	rig.call_outcome(FH)
	rig.boot_bonus(FH)
	rig.explain(Expansion.PROGNOSE)
	assert_eq(_state(rig), before)
	assert_eq(var_to_str(rig.hand_steps(FH, facts)), var_to_str(a))
	assert_eq(var_to_str(rig.final_steps(FH, facts)), var_to_str(b))
	assert_gt(a.size(), 3)

func test_round_resets() -> void:
	var rig := _full_rig()
	assert_eq(rig.boot_hands, 1)
	rig.end_round()
	rig.begin_round({})
	assert_eq(rig.boot_hands, 0)
	assert_eq(rig.memo_longest, 0)
	assert_true(rig.calls.is_empty())
	assert_eq(rig.hit_streak, 1, "Lernrate läuft über Runden")
	assert_eq(rig.training_rounds, 1)
