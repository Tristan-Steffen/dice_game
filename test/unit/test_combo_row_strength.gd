extends GutTest
## Jede Ebene über dem Boden legt den festen Zuschlag des Moduls drauf, in jedem Rechenweg gleich.

const Pyramid := preload("res://test/pyramid_fixture.gd")
## Je Ebene von oben eine Kombination, ihre Würfel und eine, auf die ihr Licht fällt.
const HANDS := [
	[DiceScoring.SIX_KIND, [5, 5, 5, 5, 5, 5], DiceScoring.THREE_KIND],
	[DiceScoring.FIVE_KIND, [5, 5, 5, 5, 5], DiceScoring.THREE_PAIRS],
	[DiceScoring.FOUR_KIND_AND_PAIR, [5, 5, 5, 5, 2, 2], DiceScoring.FULL_HOUSE],
	[DiceScoring.FOUR_KIND, [5, 5, 5, 5, 2, 1], DiceScoring.SMALL_STRAIGHT],
	[DiceScoring.TWO_KIND, [5, 5, 2], DiceScoring.NO_HAND],
]
const TIERS := [0, 1, 2, 3, 4]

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

func _at(part: ComboPart, level: int, tier := 0) -> ComboPart:
	if part.has_levels():
		part.level = level
	part.tier = tier
	return part

func _ctx(layout: Dictionary) -> Dictionary:
	return {DiceScoring.CTX_FIRST_HAND: true, DiceScoring.CTX_ENERGY: 5,
		DiceScoring.CTX_SHUNTED: ComboPartEffects.shunted_keys(layout)}

func _breakdown(row: int, layout: Dictionary) -> Dictionary:
	return ScoreBreakdown.build(HANDS[row][0], _d(HANDS[row][1]), [] as Array[String], false,
		_blank(HANDS[row][1].size()), layout, _ctx(layout))

func _own(row: int, part: ComboPart) -> Dictionary:
	return Pyramid.layout({HANDS[row][0]: part})

func test_the_hands_of_this_test_lie_right() -> void:
	for row in ComboRows.ROWS:
		assert_eq(ComboRows.row_of(HANDS[row][0]), row)
		assert_eq(DiceScoring.best_key(_d(HANDS[row][1])), HANDS[row][0])

## Eine Ebene höher ist so viel wert wie das erste Verschmelzen.
func test_the_bonus_equals_the_step_to_level_two() -> void:
	for part in ComboPart.all():
		if part.has_levels():
			assert_almost_eq(part.value_at(1, 1), part.value_at(2), 0.0001, part.id)
		assert_eq(ComboPart.ROW_BONUS.has(part.id), ComboPart.VALUES.has(part.id), part.id)
		assert_almost_eq(part.bonus_at(99), part.bonus_at(ComboPart.TOP_TIER), 0.0001, part.id)

## Jedes Modul, jede Stufe, jede Ebene, auch unter einer Kopplung: Schrittliste und Wertung enden gleich.
func test_every_part_scores_the_same_on_both_paths() -> void:
	var bad: Array[String] = []
	for row in ComboRows.ROWS:
		for part_id: String in ComboPart.all().map(func(part: ComboPart) -> String: return part.id):
			for level in range(1, ComboPart.MAX_LEVEL + 1):
				for partner: ComboPart in [null, ComboPart.coupling(), _at(ComboPart.solder_joint(), 2)]:
					var part := _at(ComboPart.make(part_id), level)
					part.counter = 2
					var by_key := {HANDS[row][0]: part}
					if row < ComboRows.ROWS - 1:
						by_key = {HANDS[row][0]: partner, HANDS[row][2]: part}
					var layout := Pyramid.layout(by_key)
					var dice := _d(HANDS[row][1])
					var total := DiceScoring.score_category(HANDS[row][0], dice, [] as Array[String], false,
						_blank(dice.size()), layout, _ctx(layout))
					if _breakdown(row, layout)["merge_total"] != total:
						bad.append("%s %d auf %s" % [part_id, level, ComboRows.title_of(row)])
	assert_eq(bad, [] as Array[String])

func test_a_resistor_pays_level_plus_tier() -> void:
	for row in ComboRows.ROWS:
		for level in range(1, 6):
			var plain := _breakdown(row, {})
			var dice := (plain["participating"] as Array).size()
			assert_eq(float(_breakdown(row, _own(row, _at(ComboPart.series_resistor(), level)))["base"]) - float(plain["base"]),
				float((ComboPart.SERIES_RESISTOR_POINTS[level - 1] + 2 * ComboRows.tier_of(row)) * dice))

func test_a_relay_fires_level_plus_tier() -> void:
	for tier: int in TIERS:
		for level in range(1, 6):
			assert_eq(ComboPartEffects.die_retriggers([_at(ComboPart.relay(), level, tier)], 0, 0, 1, true), level + tier)

func test_the_shunt_names_all_triggers_of_the_other_dice() -> void:
	for tier: int in TIERS:
		assert_eq(ComboPartEffects.die_retriggers([_at(ComboPart.shunt(), 1, tier)], 4, 0, 1), tier,
			"die erste Auslösung zählt der Aufrufer")
	var shunt := ComboPart.shunt()
	assert_eq(ComboPartEffects.die_retriggers([shunt, shunt], 4, 0, 1), 1, "gekoppelt zweimal 1 Auslösung")

func test_crit_parts_add_their_bonus() -> void:
	for make: Callable in [ComboPart.amplifier_tube, ComboPart.high_voltage_tube, ComboPart.afterburner]:
		for row in ComboRows.ROWS:
			var part: ComboPart = make.call()
			part.counter = 1
			var steps := ComboPartEffects.crit_steps(ComboPartEffects.lit_sockets(_own(row, part), HANDS[row][0]))
			assert_eq(steps.size(), 1)
			assert_eq(steps[0]["row"], row)
			assert_almost_eq(float(steps[0]["crit_x"]),
				float(ComboPart.VALUES[part.id][0]) + float(ComboPart.ROW_BONUS[part.id]) * ComboRows.tier_of(row), 0.0001)

func test_the_circuit_costs_one_energy_on_every_level() -> void:
	for tier: int in TIERS:
		var chip := ComboPartEffects.merged_chip([_at(ComboPart.parallel_circuit(), 1, tier), _at(ComboPart.parallel_circuit(), 1, tier)], 1)
		assert_eq(ComboPartEffects.circuit_cost(chip), 1, "die zweite bleibt dunkel")
		assert_eq(ComboPartEffects.die_retriggers(chip, 0, 0, 1, true), 1 + tier)

func test_the_coupling_doubles_level_and_bonus() -> void:
	for row in ComboRows.ROWS - 1:
		var layout := Pyramid.layout({HANDS[row][0]: ComboPart.coupling(), HANDS[row][2]: ComboPart.relay()})
		var chip := ComboPartEffects.merged_chip(ComboPartEffects.lit_sockets(layout, HANDS[row][0]))
		assert_eq(ComboPartEffects.die_retriggers(chip, 0, 0, 1, true), 2 * (1 + ComboRows.tier_of(ComboRows.row_of(HANDS[row][2]))))

func test_money_energy_and_growth_follow_the_level() -> void:
	for row in ComboRows.ROWS:
		var tier := ComboRows.tier_of(row)
		var key: String = HANDS[row][0]
		run.combo_parts = _own(row, ComboPart.coin_validator())
		run.money = 0
		assert_eq(run.book_combo_scored(key), 2 + tier)
		assert_eq(run.money, 2 + tier)
		run.combo_parts = _own(row, ComboPart.power_pickup())
		run.energy = 0
		assert_eq(run.book_part_energy(key), 1 + tier)
		var counter := _at(ComboPart.counter_part(), 2)
		run.combo_parts = _own(row, counter)
		run.book_combo_scored(key)
		assert_eq(counter.counter, 2 + tier)
		var resonator := ComboPart.resonator()
		run.combo_parts = _own(row, resonator)
		run.book_combo_scored(key)
		assert_almost_eq(ComboPartEffects.resonator_crit(resonator), 1.2 + 0.1 * tier, 0.0001)

func test_moving_keeps_what_a_counter_collected() -> void:
	var counter := ComboPart.counter_part()
	run.combo_parts = _own(0, counter)
	run.book_combo_scored(HANDS[0][0])
	assert_true(run.move_part(0, 0, 4, 0))
	assert_same(run.parts_of(4)[0], counter)
	assert_eq(ComboPartEffects.combo_values(counter).y, ComboPart.COUNTER_START + 1 + ComboPart.TOP_TIER)

func test_every_text_has_the_same_form() -> void:
	assert_eq(ComboPart.series_resistor().text_at(2, 3), "Kombinationswürfel: +12 Punkte.")
	assert_eq(ComboPart.starter().text_at(1), "Kombinationswürfel: +2 Mult (nur in der ersten Hand).")
	assert_eq(ComboPart.relay().effect_at(1), "+1 Auslösung")
	assert_eq(ComboPart.relay().effect_at(1, 1), "+2 Auslösungen")
	assert_eq(ComboPart.counter_part().note(), "jetzt +1 Mult")
	assert_eq(ComboPart.resonator().note(), "jetzt Krit ×1,1")
	assert_eq(ComboPart.series_resistor().scale_text(), "Stufe I bis V: 4 / 6 / 10 / 16 / 25.\nJe Ebene höher: +2.")
	assert_eq(ComboPart.amplifier_tube().scale_text(), "Je Ebene höher: +0,5.")
	assert_eq(ComboPart.coupling().scale_text(), "")
