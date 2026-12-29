extends GutTest
## Die Reihe bestimmt, wie stark ein Modul zahlt: ×1 unten bis ×4 oben, in jedem Rechenweg gleich.

## Je Reihe von oben eine Kombination und ihre Würfel.
const HANDS := [
	[DiceScoring.SIX_KIND, [5, 5, 5, 5, 5, 5]],
	[DiceScoring.FOUR_KIND_AND_PAIR, [5, 5, 5, 5, 2, 2]],
	[DiceScoring.FOUR_KIND, [5, 5, 5, 5, 2, 1]],
	[DiceScoring.TWO_KIND, [5, 5, 2]],
]

var run: GameRun

func before_each() -> void:
	run = GameRun.new_run()

func _d(values: Array) -> Array[int]:
	var typed: Array[int] = []
	typed.assign(values)
	return typed

func _blank(count: int) -> Array[String]:
	var typed: Array[String] = []
	typed.resize(count)
	typed.fill("")
	return typed

func _at(part: ComboPart, level: int) -> ComboPart:
	if part.has_levels():
		part.level = level
	return part

func _ctx(layout: Dictionary) -> Dictionary:
	return {DiceScoring.CTX_FIRST_HAND: true, DiceScoring.CTX_ENERGY: 5,
		DiceScoring.CTX_SHUNTED: ComboPartEffects.shunted_keys(layout)}

func _breakdown(row: int, parts: Array) -> Dictionary:
	var layout := {row: parts}
	return ScoreBreakdown.build(HANDS[row][0], _d(HANDS[row][1]), [] as Array[String], false,
		_blank(HANDS[row][1].size()), layout, _ctx(layout))

func test_the_factor_climbs_from_the_bottom_row_to_the_top() -> void:
	assert_eq(range(ComboRows.ROWS).map(ComboRows.factor_of), [4, 3, 2, 1])
	assert_eq(ComboRows.factor_of(-1), 1, "ungesteckt zählt es wie unten")
	for row in ComboRows.ROWS:
		assert_eq(ComboRows.row_of(HANDS[row][0]), row, "die Hände dieses Tests liegen richtig")

## Jedes Modul, jede Stufe, jede Reihe, auch gekoppelt: Schrittliste und Wertung enden gleich.
func test_every_part_scores_the_same_on_both_paths() -> void:
	var bad: Array[String] = []
	for row in ComboRows.ROWS:
		for part_id: String in ComboPart.all().map(func(part: ComboPart) -> String: return part.id):
			for level in range(1, ComboPart.MAX_LEVEL + 1):
				for partner: ComboPart in [null, ComboPart.coupling(), _at(ComboPart.solder_joint(), 2)]:
					var part := _at(ComboPart.make(part_id), level)
					part.counter = 2
					var layout := {row: [part, partner]}
					var dice := _d(HANDS[row][1])
					var total := DiceScoring.score_category(HANDS[row][0], dice, [] as Array[String], false,
						_blank(dice.size()), layout, _ctx(layout))
					if int(_breakdown(row, [part, partner])["merge_total"]) != total:
						bad.append("%s %d in %s" % [part_id, level, ComboRows.title_of(row)])
	assert_eq(bad, [] as Array[String])

func test_a_resistor_pays_its_value_times_the_row() -> void:
	for row in ComboRows.ROWS:
		for level in range(1, 6):
			var plain := float(_breakdown(row, [null])["base"])
			var dice := (_breakdown(row, [null])["participating"] as Array).size()
			assert_eq(float(_breakdown(row, [_at(ComboPart.series_resistor(), level)])["base"]) - plain,
				float(ComboPart.SERIES_RESISTOR_POINTS[level - 1] * ComboRows.factor_of(row) * dice))

func test_a_relay_fires_as_often_as_its_row_says() -> void:
	for row in ComboRows.ROWS:
		var chip := ComboPartEffects.merged_chip([ComboPart.relay()], ComboRows.factor_of(row))
		assert_eq(ComboPartEffects.die_retriggers(chip, 0, 0, 1, true), ComboRows.factor_of(row))

func test_crit_parts_multiply_only_their_surplus() -> void:
	var burner := ComboPart.afterburner()
	burner.counter = 1
	for case: Array in [[ComboPart.amplifier_tube(), [1.5, 2.0, 2.5, 3.0]], [ComboPart.high_voltage_tube(), [3.0, 5.0, 7.0, 9.0]],
			[burner, [2.0, 3.0, 4.0, 5.0]]]:
		for factor in [1, 2, 3, 4]:
			assert_almost_eq(float(ComboPartEffects.crit_steps([case[0]], factor)[0]["crit_x"]), float(case[1][factor - 1]), 0.0001)

func test_the_circuit_costs_one_energy_in_every_row() -> void:
	for factor in [1, 2, 3, 4]:
		var chip := ComboPartEffects.merged_chip([ComboPart.parallel_circuit(), ComboPart.parallel_circuit()], factor, 1)
		assert_eq(ComboPartEffects.circuit_cost(chip, factor), 1, "die zweite bleibt dunkel")
		assert_eq(ComboPartEffects.die_retriggers(chip, 0, 0, 1, true), factor)

func test_the_coupling_counts_once_more_whatever_the_row() -> void:
	for factor in [1, 4]:
		assert_eq(ComboPartEffects.merged_chip([ComboPart.coupling(), ComboPart.relay()], factor)
			.filter(func(part: ComboPart) -> bool: return part.id == ComboPart.RELAY).size(), 2 * factor)

func test_money_energy_and_growth_follow_the_row() -> void:
	for row in ComboRows.ROWS:
		var factor := ComboRows.factor_of(row)
		var counter := _at(ComboPart.counter_part(), 2)
		var resonator := ComboPart.resonator()
		run.combo_parts[row] = [ComboPart.coin_validator(), ComboPart.power_pickup(), counter, resonator, null]
		run.money = 0
		run.energy = 0
		assert_eq(run.book_combo_scored(HANDS[row][0]), 2 * factor)
		assert_eq(run.money, 2 * factor)
		assert_eq(run.book_part_energy(HANDS[row][0]), factor)
		assert_eq(counter.counter, 2 * factor)
		assert_almost_eq(ComboPartEffects.resonator_crit(resonator), 1.1 + 0.1 * factor, 0.0001)

func test_moving_keeps_what_a_counter_collected() -> void:
	var counter := ComboPart.counter_part()
	run.combo_parts[0] = [counter, null, null, null, null]
	run.book_combo_scored(HANDS[0][0])
	assert_true(run.move_part(0, 0, 3, 0))
	assert_same(run.parts_of(3)[0], counter)
	assert_eq(ComboPartEffects.combo_values(counter, 1).y, 5, "1 und die vier aus der obersten Reihe")

func test_the_text_names_the_value_of_the_row() -> void:
	var resistor := ComboPart.series_resistor()
	assert_string_contains(resistor.text_at(2, 4), "+24 Punkte")
	assert_eq(resistor.rows_line(), "\nReihe 1 bis 4: 4 / 8 / 12 / 16.")
	assert_eq(resistor.levels_line(), "\nStufe I bis V: 4 / 6 / 10 / 16 / 25.")
	assert_eq(ComboPart.amplifier_tube().rows_line(), "\nReihe 1 bis 4: 1,5 / 2 / 2,5 / 3.")
	assert_eq(ComboPart.series_terminal().rows_line(), "\nReihe 1 bis 4: 5 / 10 / 15 / 20 Punkte, 2 / 4 / 6 / 8 Mult.")
	assert_eq(ComboPart.coupling().rows_line(), "", "ihr ist die Reihe gleich")
	assert_eq(ComboPart.amplifier_tube().levels_line(), "")
