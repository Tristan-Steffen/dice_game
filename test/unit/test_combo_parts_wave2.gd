extends GutTest
## Reihenklemme, Anlasser, Stromabnehmer, Nebenschluss, Parallelschaltung, Schwingkreis
## und die Brücke, die die Module der Reihe darunter mitzündet.

const PAIR := DiceScoring.TWO_KIND
const ROW := 3
## Die Brücken-Fälle: Vier Gleiche in Reihe 2 über der untersten.
const QUAD := DiceScoring.FOUR_KIND
const UPPER := 2
const FOUR_FIVES := [5, 5, 5, 5]
## Genug Energie für jede Parallelschaltung; ohne sie bleibt sie dunkel.
const FIRST := {DiceScoring.CTX_HANDS_TAKEN: 0, DiceScoring.CTX_ENERGY: 50}
const LATER := {DiceScoring.CTX_HANDS_TAKEN: 1, DiceScoring.CTX_ENERGY: 50}
const DRAINED := {DiceScoring.CTX_HANDS_TAKEN: 1, DiceScoring.CTX_ENERGY: 0}

var run: GameRun

func before_each() -> void:
	run = GameRun.new_run()
	run.active_clauses.clear()

func _d(values: Array) -> Array[int]:
	var typed: Array[int] = []
	typed.assign(values)
	return typed

func _m(count: int) -> Array[String]:
	var typed: Array[String] = []
	typed.resize(count)
	typed.fill("")
	return typed

func _at(part: ComboPart, level: int) -> ComboPart:
	part.level = level
	return part

func _score_with(key: String, values: Array, layout: Dictionary, ctx: Dictionary = LATER) -> int:
	return DiceScoring.score_category(key, _d(values), [] as Array[String], false, _m(values.size()), layout, ctx)

## Paar Fünfer: (10 + 10 Augen) × 2 = 40.
func _pair(parts: Array, ctx: Dictionary = LATER) -> int:
	return _score_with(PAIR, [5, 5], {ROW: parts}, ctx)

func _breakdown(key: String, values: Array, layout: Dictionary, ctx: Dictionary = LATER) -> Dictionary:
	return ScoreBreakdown.build(key, _d(values), [] as Array[String], false, _m(values.size()), layout, ctx)

func test_the_catalog_carries_the_new_parts() -> void:
	for id in [ComboPart.PARALLEL_CIRCUIT, ComboPart.BRIDGE]:
		var part := ComboPart.make(id)
		assert_eq(part.rarity, ComboPart.RARITY_LEGENDARY, id)
		assert_true(part.secret, id)
	assert_true(ComboPart.make(ComboPart.RESONATOR).secret)
	for id in [ComboPart.SERIES_TERMINAL, ComboPart.STARTER, ComboPart.POWER_PICKUP, ComboPart.SHUNT]:
		assert_false(ComboPart.make(id).secret, id)

func test_the_series_terminal_counts_every_part_of_its_row() -> void:
	for level in [1, 2, 3]:
		var parts := [_at(ComboPart.series_terminal(), level), _at(ComboPart.coin_validator(), 3)]
		var points: int = 2 * [5, 12, 25][level - 1]
		var mult: int = 2 * [2, 5, 10][level - 1]
		assert_eq(_pair(parts), (20 + points) * (2 + mult), "Körper zählen, nicht Stufen")
		assert_eq(ComboPartEffects.display_values({ROW: parts}, PAIR), Vector2i(10 + points, 2 + mult))

func test_the_starter_pays_per_combination_die_in_the_first_hand() -> void:
	for level in [1, 2, 3]:
		var parts := [_at(ComboPart.starter(), level), null]
		var mult: int = [2, 5, 10][level - 1]
		assert_eq(_pair(parts, FIRST), 20 * (2 + 2 * mult))
		assert_eq(_score_with(DiceScoring.THREE_KIND, [5, 5, 5], {ROW: parts}, FIRST),
			(DiceScoring.points_for(DiceScoring.THREE_KIND) + 15) * (DiceScoring.mult_for(DiceScoring.THREE_KIND) + 3 * mult))
		assert_eq(_pair(parts, LATER), 40)
		assert_eq(ComboPartEffects.display_values({ROW: parts}, PAIR), Vector2i(10, 2), "die Zeile zeigt nur Sicheres")

func test_the_starter_ignores_extra_triggers() -> void:
	assert_eq(_pair([ComboPart.starter(), ComboPart.relay()], FIRST), 25 * (2 + 2 * 2), "je Würfel, nicht je Auslösung")

func test_the_starter_counts_only_combination_dice() -> void:
	assert_eq(_score_with(PAIR, [5, 5, 2], {ROW: [ComboPart.starter(), null]}, FIRST), 20 * (2 + 4))

func test_the_parallel_circuit_retriggers_every_combination_die() -> void:
	assert_eq(_pair([ComboPart.parallel_circuit(), null]), (10 + 10 + 10) * 2)

func test_the_parallel_circuit_needs_one_energy() -> void:
	assert_eq(_pair([ComboPart.parallel_circuit(), null], DRAINED), 40, "ohne Energie wirkungslos")
	var one := LATER.duplicate()
	one[DiceScoring.CTX_ENERGY] = 1
	assert_eq(_pair([ComboPart.parallel_circuit(), ComboPart.parallel_circuit(), null], one), (10 + 10 + 10) * 2,
		"die zweite bleibt dunkel")
	var breakdown := _breakdown(PAIR, [5, 5], {ROW: [ComboPart.parallel_circuit(), null]}, one)
	assert_eq(int(breakdown["energy_spent"]), 1)
	assert_eq(int(breakdown["total"]), (10 + 10 + 10) * 2)

func test_the_resonator_grows_with_every_scoring() -> void:
	var part := ComboPart.resonator()
	run.combo_parts[ROW] = [part, null]
	assert_almost_eq(ComboPartEffects.resonator_crit(part), 1.1, 0.0001)
	assert_eq(_pair([part, null]), ceili(20.0 * 2.0 * 1.1))
	for _i in 9:
		run.book_combo_scored(PAIR)
	assert_almost_eq(ComboPartEffects.resonator_crit(part), 2.0, 0.0001)
	assert_eq(_pair([part, null]), 80)

func test_the_power_pickup_pays_energy_and_lets_the_overflow_lapse() -> void:
	run.combo_parts[ROW] = [ComboPart.power_pickup(), null]
	run.energy = 0
	assert_eq(run.book_part_energy(PAIR), 1)
	assert_eq(run.energy, 1)
	run.energy = run.energy_cap()
	var money := run.money
	assert_eq(run.book_part_energy(PAIR), 0)
	assert_eq(run.money, money, "was nicht paßt, verfällt")

func test_the_shunt_counts_the_dice_beside_the_combination() -> void:
	var values := [5, 5, 2]
	var ctx := LATER.duplicate()
	assert_eq(_score_with(PAIR, values, {}, ctx), 40)
	ctx[DiceScoring.CTX_SHUNTED] = [PAIR]
	assert_eq(_score_with(PAIR, values, {}, ctx), (10 + 12) * 2)
	var shape := DiceScoring.hand_shape(PAIR, _d(values), [] as Array[String], ctx)
	assert_eq((shape["participating"] as Array).size(), 2, "die Kombination bleibt dieselbe")
	assert_eq((shape["scored"] as Array).size(), 3)
	var shunted := ComboPartEffects.shunted_keys({ROW: [ComboPart.shunt(), null]})
	assert_eq(shunted, ComboRows.keys_of(ROW), "die ganze Reihe")

func test_a_higher_shunt_retriggers_the_dice_beside_the_combination() -> void:
	for level in [1, 2, 3]:
		var layout := {ROW: [_at(ComboPart.shunt(), level), null]}
		var ctx := LATER.duplicate()
		ctx[DiceScoring.CTX_SHUNTED] = ComboPartEffects.shunted_keys(layout)
		var expected: int = (10 + 10 + 2 * level) * 2
		assert_eq(_score_with(PAIR, [5, 5, 2], layout, ctx), expected, "die lose 2 löst %d× aus" % level)
		assert_eq(int(_breakdown(PAIR, [5, 5, 2], layout, ctx)["total"]), expected)

func test_the_levels_scale_the_firing_parts() -> void:
	for level in [1, 2, 3]:
		assert_eq(_pair([_at(ComboPart.series_resistor(), level), null]), (20 + 2 * [4, 10, 20][level - 1]) * 2)
		assert_eq(_pair([_at(ComboPart.solder_joint(), level), null]), int(20 * (2.0 + 2 * [1.0, 2.5, 5.0][level - 1])))
		assert_eq(_pair([_at(ComboPart.relay(), level), null]), (20 + 5 * level) * 2)
		assert_eq(_pair([_at(ComboPart.output_stage(), level), null]), (20 + 5 * level) * 2)
		run.combo_parts[ROW] = [_at(ComboPart.power_pickup(), level), null]
		run.energy = 0
		assert_eq(run.book_part_energy(PAIR), level)

## Eine halbe Mult bleibt halb: drei Zündungen zu 2,5.
func test_the_solder_joint_keeps_its_half() -> void:
	var parts := [_at(ComboPart.solder_joint(), 2), ComboPart.relay()]
	assert_eq(_pair(parts), ceili(25.0 * 9.5))
	assert_eq(int(_breakdown(PAIR, [5, 5], {ROW: parts})["total"]), ceili(25.0 * 9.5))

# --- Brücke ----------------------------------------------------------------------

func test_a_bridge_fires_the_modules_below_but_no_second_base_value() -> void:
	var layout := {UPPER: [ComboPart.bridge(), null, null], ROW: [ComboPart.series_terminal(), null]}
	var points := DiceScoring.points_for(QUAD) + 20 + 5
	var mult := DiceScoring.mult_for(QUAD) + 2
	assert_eq(_score_with(QUAD, FOUR_FIVES, layout), points * mult)
	var breakdown := _breakdown(QUAD, FOUR_FIVES, layout)
	assert_eq(int(breakdown["total"]), points * mult, "Schrittliste und Wertung gleich")
	assert_eq(breakdown["chain_rows"], [UPPER, ROW] as Array[int])
	var steps: Array = breakdown["part_steps"]
	assert_eq(steps.size(), 1)
	assert_eq(int(steps[0]["row"]), ROW)
	assert_eq(ComboPartEffects.display_values(layout, QUAD),
		Vector2i(DiceScoring.points_for(QUAD), DiceScoring.mult_for(QUAD)), "die Zeile zeigt nur die eigene Reihe")

func test_a_bridge_alone_adds_nothing() -> void:
	assert_eq(_score_with(QUAD, FOUR_FIVES, {UPPER: [ComboPart.bridge(), null, null]}), _score_with(QUAD, FOUR_FIVES, {}))

func test_a_bridge_reaches_one_row_and_never_chains() -> void:
	var layout := {0: [ComboPart.bridge()], 1: [ComboPart.bridge()], 2: [ComboPart.bridge()], 3: [ComboPart.bridge()]}
	assert_eq(ComboPartEffects.chain_rows(layout, DiceScoring.SIX_KIND), [0, 1] as Array[int])
	assert_eq(ComboPartEffects.chain_rows(layout, QUAD), [2, 3] as Array[int])
	assert_eq(ComboPartEffects.chain_rows(layout, PAIR), [3] as Array[int], "in Reihe 1 wirkungslos")
	assert_false(ComboPartEffects.bridge_reaches(3))
	assert_eq(ComboPartEffects.chain_rows(layout, DiceScoring.NO_HAND), [] as Array[int])

func test_two_bridges_fire_the_row_below_once() -> void:
	var layout := {UPPER: [ComboPart.bridge(), ComboPart.bridge(), ComboPart.coupling()]}
	assert_eq(ComboPartEffects.chain_rows(layout, QUAD), [UPPER, ROW] as Array[int])

func test_a_bridge_costs_no_energy() -> void:
	var layout := {UPPER: [ComboPart.bridge(), null, null], ROW: [ComboPart.counter_part(), null]}
	assert_eq(_score_with(QUAD, FOUR_FIVES, layout, DRAINED), _score_with(QUAD, FOUR_FIVES, layout, LATER))
	assert_eq(int(_breakdown(QUAD, FOUR_FIVES, layout)["energy_spent"]), 0)

func test_a_throttled_combination_below_leaves_its_modules_on_the_bridge() -> void:
	var layout := {UPPER: [ComboPart.bridge(), null, null], ROW: [ComboPart.counter_part(), null]}
	var ctx := LATER.duplicate()
	ctx[DiceScoring.CTX_THROTTLED] = ComboRows.keys_of(ROW)
	assert_eq(_score_with(QUAD, FOUR_FIVES, layout, ctx), _score_with(QUAD, FOUR_FIVES, layout))

func test_die_parts_below_fire_on_the_scored_combination() -> void:
	var layout := {UPPER: [ComboPart.bridge(), null, null], ROW: [ComboPart.solder_joint(), ComboPart.output_stage()]}
	var breakdown := _breakdown(QUAD, FOUR_FIVES, layout)
	assert_eq((breakdown["die_steps"] as Array).size(), 4)
	var firing: Dictionary = breakdown["die_steps"][3]["die_triggers"][0]["firings"][0]
	assert_eq((firing["part_slots"] as Array).size(), 0, "die eigene Reihe blitzt nicht")
	assert_eq((firing["part_foreign"] as Array)[0], {"row": ROW, "slot": 0})
	assert_almost_eq(float(firing["charm_mult_add"]), 1.0, 0.0001)
	assert_eq(int(breakdown["total"]),
		(DiceScoring.points_for(QUAD) + 25) * (DiceScoring.mult_for(QUAD) + 5), "die Endstufe trifft den vierten Fünfer")

func test_crit_parts_below_strike_from_their_row() -> void:
	var layout := {UPPER: [ComboPart.bridge(), null, null], ROW: [ComboPart.high_voltage_tube(), null]}
	var crits: Array = _breakdown(QUAD, FOUR_FIVES, layout)["part_crit_steps"]
	assert_eq(crits.size(), 1)
	assert_eq(int(crits[0]["row"]), ROW)

func test_the_starter_below_counts_the_dice_of_the_scored_hand() -> void:
	var layout := {UPPER: [ComboPart.bridge(), null, null], ROW: [ComboPart.starter(), null]}
	assert_eq(_score_with(QUAD, FOUR_FIVES, layout, FIRST),
		(DiceScoring.points_for(QUAD) + 20) * (DiceScoring.mult_for(QUAD) + 8))

func test_a_coupling_above_does_not_double_the_row_below() -> void:
	var counter := ComboPart.counter_part()
	run.combo_parts[UPPER] = [ComboPart.bridge(), ComboPart.coupling(), null]
	run.combo_parts[ROW] = [counter, ComboPart.coin_validator()]
	assert_eq(run.book_combo_scored(QUAD), 2)
	assert_eq(counter.counter, 1)

func test_a_bridge_books_growth_money_and_energy_below() -> void:
	var counter := _at(ComboPart.counter_part(), 2)
	run.energy = 0
	run.combo_parts[UPPER] = [ComboPart.bridge(), ComboPart.power_pickup(), null]
	run.combo_parts[ROW] = [counter, _at(ComboPart.coin_validator(), 2)]
	assert_eq(run.book_combo_scored(QUAD), 5)
	assert_eq(counter.counter, 2)
	run.combo_parts[ROW] = [_at(ComboPart.power_pickup(), 3), null]
	assert_eq(run.book_part_energy(QUAD), 1 + 3)

func test_a_shunt_below_reaches_up_the_bridge() -> void:
	var layout := {UPPER: [ComboPart.bridge(), null, null], ROW: [ComboPart.shunt(), null]}
	var keys := ComboPartEffects.shunted_keys(layout)
	for key in ComboRows.keys_of(UPPER) + ComboRows.keys_of(ROW):
		assert_true(keys.has(key), key)
	assert_eq(keys.size(), 6)

func test_new_parts_keep_score_and_breakdown_in_step() -> void:
	var layout := {0: [ComboPart.series_terminal(), ComboPart.starter(), ComboPart.parallel_circuit(),
		ComboPart.resonator(), ComboPart.power_pickup()]}
	var dice := [5, 5, 5, 5, 5]
	assert_eq(int(_breakdown(DiceScoring.FIVE_KIND, dice, layout, FIRST)["total"]),
		_score_with(DiceScoring.FIVE_KIND, dice, layout, FIRST))
