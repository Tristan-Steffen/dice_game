extends GutTest
## Jede Reihe über der untersten legt den festen Zuschlag des Moduls drauf, in jedem Rechenweg gleich.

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

func test_the_tier_climbs_from_the_bottom_row_to_the_top() -> void:
	assert_eq(range(ComboRows.ROWS).map(ComboRows.tier_of), [3, 2, 1, 0])
	assert_eq(ComboRows.tier_of(-1), 0, "ungesteckt zählt es wie unten")
	for row in ComboRows.ROWS:
		assert_eq(ComboRows.row_of(HANDS[row][0]), row, "die Hände dieses Tests liegen richtig")

## Eine Reihe höher ist so viel wert wie das erste Verschmelzen.
func test_the_bonus_equals_the_step_to_level_two() -> void:
	for part in ComboPart.all():
		if part.has_levels():
			assert_almost_eq(part.value_at(1, 1), part.value_at(2), 0.0001, part.id)
		assert_eq(ComboPart.ROW_BONUS.has(part.id), ComboPart.VALUES.has(part.id), part.id)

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

func test_a_resistor_pays_level_plus_row() -> void:
	for row in ComboRows.ROWS:
		for level in range(1, 6):
			var plain := float(_breakdown(row, [null])["base"])
			var dice := (_breakdown(row, [null])["participating"] as Array).size()
			assert_eq(float(_breakdown(row, [_at(ComboPart.series_resistor(), level)])["base"]) - plain,
				float((ComboPart.SERIES_RESISTOR_POINTS[level - 1] + 2 * ComboRows.tier_of(row)) * dice))

func test_a_relay_fires_level_plus_row() -> void:
	for tier in [0, 1, 2, 3]:
		for level in range(1, 6):
			var chip := ComboPartEffects.merged_chip([_at(ComboPart.relay(), level)], tier)
			assert_eq(ComboPartEffects.die_retriggers(chip, 0, 0, 1, true), level + tier)

func test_the_shunt_names_all_triggers_of_the_other_dice() -> void:
	for tier in [0, 1, 2, 3]:
		assert_eq(ComboPartEffects.die_retriggers(ComboPartEffects.merged_chip([ComboPart.shunt()], tier), 4, 0, 1), tier,
			"die erste Auslösung zählt der Aufrufer")
	var doubled := ComboPartEffects.merged_chip([ComboPart.shunt(), ComboPart.coupling()], 0)
	assert_eq(ComboPartEffects.die_retriggers(doubled, 4, 0, 1), 1, "gekoppelt zweimal 1 Auslösung")

func test_crit_parts_add_their_bonus() -> void:
	var burner := ComboPart.afterburner()
	burner.counter = 1
	for case: Array in [[ComboPart.amplifier_tube(), [1.5, 2.0, 2.5, 3.0]], [ComboPart.high_voltage_tube(), [3.0, 4.0, 5.0, 6.0]],
			[burner, [2.0, 3.0, 4.0, 5.0]]]:
		for tier in [0, 1, 2, 3]:
			assert_almost_eq(float(ComboPartEffects.crit_steps([case[0]], tier)[0]["crit_x"]), float(case[1][tier]), 0.0001)

func test_the_circuit_costs_one_energy_in_every_row() -> void:
	for tier in [0, 1, 2, 3]:
		var chip := ComboPartEffects.merged_chip([ComboPart.parallel_circuit(), ComboPart.parallel_circuit()], tier, 1)
		assert_eq(ComboPartEffects.circuit_cost(chip), 1, "die zweite bleibt dunkel")
		assert_eq(ComboPartEffects.die_retriggers(chip, 0, 0, 1, true), 1 + tier)

func test_the_coupling_doubles_level_and_bonus() -> void:
	for tier in [0, 3]:
		var chip := ComboPartEffects.merged_chip([ComboPart.coupling(), ComboPart.relay()], tier)
		assert_eq(ComboPartEffects.die_retriggers(chip, 0, 0, 1, true), 2 * (1 + tier))

func test_money_energy_and_growth_follow_the_row() -> void:
	for row in ComboRows.ROWS:
		var tier := ComboRows.tier_of(row)
		var counter := _at(ComboPart.counter_part(), 2)
		var resonator := ComboPart.resonator()
		run.combo_parts[row] = [ComboPart.coin_validator(), ComboPart.power_pickup(), counter, resonator, null]
		run.money = 0
		run.energy = 0
		assert_eq(run.book_combo_scored(HANDS[row][0]), 2 + tier)
		assert_eq(run.money, 2 + tier)
		assert_eq(run.book_part_energy(HANDS[row][0]), 1 + tier)
		assert_eq(counter.counter, 2 + tier)
		assert_almost_eq(ComboPartEffects.resonator_crit(resonator), 1.2 + 0.1 * tier, 0.0001)

func test_moving_keeps_what_a_counter_collected() -> void:
	var counter := ComboPart.counter_part()
	run.combo_parts[0] = [counter, null, null, null, null]
	run.book_combo_scored(HANDS[0][0])
	assert_true(run.move_part(0, 0, 3, 0))
	assert_same(run.parts_of(3)[0], counter)
	assert_eq(ComboPartEffects.combo_values(counter, 0).y, 5, "1 und die vier aus der obersten Reihe")

func test_every_text_has_the_same_form() -> void:
	assert_eq(ComboPart.series_resistor().text_at(2, 3), "Kombinationswürfel: +12 Punkte.")
	assert_eq(ComboPart.starter().text_at(1), "Kombinationswürfel: +2 Mult (nur in der ersten Hand).")
	assert_eq(ComboPart.relay().effect_at(1), "+1 Auslösung")
	assert_eq(ComboPart.relay().effect_at(1, 1), "+2 Auslösungen")
	assert_eq(ComboPart.counter_part().note(), "jetzt +1 Mult")
	assert_eq(ComboPart.resonator().note(), "jetzt Krit ×1,1")
	assert_eq(ComboPart.series_resistor().scale_text(), "Stufe I bis V: 4 / 6 / 10 / 16 / 25.\nJe Reihe höher: +2.")
	assert_eq(ComboPart.amplifier_tube().scale_text(), "Je Reihe höher: +0,5.")
	assert_eq(ComboPart.coupling().scale_text(), "")
