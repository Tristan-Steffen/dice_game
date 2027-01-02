extends GutTest
## Die Kettenreaktion: das Licht fällt von der besten liegenden Kombination, jede getroffene zählt einmal samt Modul.

const Pyramid := preload("res://test/pyramid_fixture.gd")
const NO_IDS: Array[String] = []
const HIT := {
	DiceScoring.SIX_KIND: 12, DiceScoring.LARGE_STRAIGHT: 7, DiceScoring.FIVE_KIND: 7,
	DiceScoring.FOUR_KIND_AND_PAIR: 6, DiceScoring.DOUBLE_THREE_KIND: 6,
	DiceScoring.FOUR_KIND: 3, DiceScoring.FULL_HOUSE: 3, DiceScoring.THREE_PAIRS: 3,
	DiceScoring.SMALL_STRAIGHT: 1, DiceScoring.THREE_KIND: 1, DiceScoring.TWO_PAIR: 1, DiceScoring.TWO_KIND: 1,
}
const FULL_HOUSE_DICE := [5, 5, 5, 2, 2]

func _d(values: Array) -> Array[int]:
	var typed: Array[int] = []
	typed.assign(values)
	return typed

func _blank(count: int) -> Array[String]:
	var typed: Array[String] = []
	typed.resize(count)
	typed.fill("")
	return typed

func _ctx(layout: Dictionary, extra := {}) -> Dictionary:
	return {DiceScoring.CTX_FIRST_HAND: true, DiceScoring.CTX_ENERGY: 4,
		DiceScoring.CTX_SHUNTED: ComboPartEffects.shunted_keys(layout)}.merged(extra, true)

func _score(key: String, dice: Array, layout := {}, ctx := {}) -> float:
	return DiceScoring.score_category(key, _d(dice), NO_IDS, false, _blank(dice.size()), layout, ctx)

func _built(key: String, dice: Array, layout := {}, ctx := {}) -> Dictionary:
	return ScoreBreakdown.build(key, _d(dice), NO_IDS, false, _blank(dice.size()), layout, ctx)

func _level(part: ComboPart, rng: RandomNumberGenerator) -> ComboPart:
	if part.has_levels():
		part.level = rng.randi_range(1, ComboPart.MAX_LEVEL)
	part.counter = rng.randi_range(0, 3)
	return part

func _random_layout(rng: RandomNumberGenerator, without: Array[String] = []) -> Dictionary:
	var by_key := {}
	for key in ComboRows.ORDER:
		var part := ComboPart.all()[rng.randi() % ComboPart.all().size()]
		if rng.randf() < 0.7 and not without.has(part.id):
			by_key[key] = _level(part, rng)
	return Pyramid.layout(by_key)

# --- Fälle -----------------------------------------------------------------------

func test_every_light_hits_each_plate_once() -> void:
	for key: String in HIT:
		var lit := ComboRows.lit_from(key)
		assert_eq(lit.size(), HIT[key], key)
		assert_eq(lit[0], key, "die Quelle zuerst")
		var in_falls: Array[String] = []
		for depth in ComboRows.falls_from(key).size():
			for plate: String in ComboRows.falls_from(key)[depth]:
				assert_false(in_falls.has(plate), "%s zweimal" % plate)
				in_falls.append(plate)
				assert_eq(ComboRows.row_of(plate), ComboRows.row_of(key) + depth)
		assert_eq(in_falls, lit)
	assert_true(ComboRows.lit_from(DiceScoring.NO_HAND).is_empty())

func test_the_lit_sockets_stand_on_their_plate_and_level() -> void:
	var lit := ComboPartEffects.lit_sockets(Pyramid.full(ComboPart.RELAY), DiceScoring.DOUBLE_THREE_KIND)
	assert_eq(lit.size(), ComboRows.SLOTS)
	for index in lit.size():
		var key := ComboRows.ORDER[index]
		assert_eq(lit[index] != null, ComboRows.lit_from(DiceScoring.DOUBLE_THREE_KIND).has(key), key)
		if lit[index] != null:
			assert_eq((lit[index] as ComboPart).tier, ComboRows.tier_of(ComboRows.row_of(key)), key)

# --- Ein Topf --------------------------------------------------------------------

func test_a_full_house_adds_its_three_combinations() -> void:
	var points := 0
	var mult := 0
	for key: String in [DiceScoring.FULL_HOUSE, DiceScoring.THREE_KIND, DiceScoring.TWO_PAIR]:
		points += DiceScoring.points_for(key)
		mult += DiceScoring.mult_for(key)
	assert_eq(_score(DiceScoring.FULL_HOUSE, FULL_HOUSE_DICE), float((points + 19) * mult))
	var own := DiceScoring.light_values({}, DiceScoring.FULL_HOUSE)
	assert_eq(own, Vector2i(points, mult))

func test_a_full_house_brings_the_modules_of_all_three() -> void:
	var counter := ComboPart.counter_part()
	counter.counter = 4
	var layout := Pyramid.layout({DiceScoring.FULL_HOUSE: counter, DiceScoring.THREE_KIND: ComboPart.series_resistor(),
		DiceScoring.TWO_PAIR: ComboPart.amplifier_tube(), DiceScoring.TWO_KIND: ComboPart.high_voltage_tube(),
		DiceScoring.SIX_KIND: ComboPart.high_voltage_tube()})
	var own := DiceScoring.light_values({}, DiceScoring.FULL_HOUSE)
	assert_eq(_score(DiceScoring.FULL_HOUSE, FULL_HOUSE_DICE, layout),
		ceilf((own.x + 19 + 5 * ComboPart.SERIES_RESISTOR_POINTS[0]) * (own.y + 5) * ComboPart.AMPLIFIER_TUBE_CRIT))

func test_growth_of_every_lit_combination_counts() -> void:
	var ctx := {DiceScoring.CTX_COMBO_GROWTH: {DiceScoring.THREE_KIND: Vector2i(10, 1), DiceScoring.TWO_KIND: Vector2i(500, 50)}}
	var own := DiceScoring.light_values({}, DiceScoring.FULL_HOUSE)
	assert_eq(_score(DiceScoring.FULL_HOUSE, FULL_HOUSE_DICE, {}, ctx), float((own.x + 10 + 19) * (own.y + 1)))

func test_the_triple_bottom_multiplies_the_whole_sum() -> void:
	var own := DiceScoring.light_values({}, DiceScoring.FULL_HOUSE)
	var ids: Array[String] = [Charm.DOUBLE_BOTTOM]
	var factor := CharmEffects.combo_factor(ids, {})
	assert_eq(DiceScoring.score_category(DiceScoring.FULL_HOUSE, _d(FULL_HOUSE_DICE), ids, false, _blank(5)),
		float((own.x * factor + 19) * own.y))

func test_the_light_score_matches_the_sum_without_dice() -> void:
	var layout := Pyramid.layout({DiceScoring.THREE_KIND: ComboPart.series_terminal(), DiceScoring.TWO_PAIR: ComboPart.counter_part()})
	var own := DiceScoring.light_values({}, DiceScoring.FULL_HOUSE)
	var shown := ComboPartEffects.light_score(layout, DiceScoring.FULL_HOUSE, {DiceScoring.THREE_KIND: Vector2i(3, 1)})
	assert_eq(shown, PackedFloat64Array([own.x + 3.0, own.y + 1.0 + 2 * ComboPart.SERIES_TERMINAL_MULT[0] + ComboPart.COUNTER_START]))
	assert_eq(ComboPartEffects.display_score(layout, DiceScoring.TWO_PAIR), PackedFloat64Array([
		float(DiceScoring.points_for(DiceScoring.TWO_PAIR)), float(DiceScoring.mult_for(DiceScoring.TWO_PAIR) + ComboPart.COUNTER_START)]))

# --- Kopplung --------------------------------------------------------------------

func test_the_coupling_doubles_only_what_lies_below_it() -> void:
	var layout := Pyramid.full(ComboPart.COIN_VALIDATOR)
	var home := ComboRows.home_of(DiceScoring.FULL_HOUSE)
	layout[home.x][home.y] = ComboPart.coupling()
	var lit := ComboPartEffects.lit_sockets(layout, DiceScoring.SIX_KIND)
	for index in lit.size():
		var key := ComboRows.ORDER[index]
		var below := key != DiceScoring.FULL_HOUSE and ComboRows.lit_from(DiceScoring.FULL_HOUSE).has(key)
		assert_eq(ComboPartEffects.weight(lit, index), 2 if below else 1, key)

func test_two_couplings_never_quadruple() -> void:
	var layout := Pyramid.full(ComboPart.COIN_VALIDATOR)
	for key: String in [DiceScoring.SIX_KIND, DiceScoring.FULL_HOUSE]:
		layout[ComboRows.home_of(key).x][ComboRows.home_of(key).y] = ComboPart.coupling()
	var lit := ComboPartEffects.lit_sockets(layout, DiceScoring.SIX_KIND)
	for index in lit.size():
		var coupling: bool = lit[index].id == ComboPart.COUPLING
		assert_eq(ComboPartEffects.weight(lit, index), 1 if coupling else 2)

func test_an_unlit_coupling_does_nothing() -> void:
	var layout := Pyramid.layout({DiceScoring.FULL_HOUSE: ComboPart.coupling(), DiceScoring.THREE_KIND: ComboPart.coin_validator()})
	var lit := ComboPartEffects.lit_sockets(layout, DiceScoring.THREE_KIND)
	assert_eq(ComboPartEffects.merged_chip(lit).filter(func(part: ComboPart) -> bool: return part != null).size(), 1)

# --- Die Lichtquelle -------------------------------------------------------------

func test_a_lesser_selection_keeps_the_light_of_what_lies() -> void:
	var layout := Pyramid.layout({DiceScoring.TWO_KIND: ComboPart.high_voltage_tube(), DiceScoring.THREE_KIND: ComboPart.series_resistor()})
	var ctx := {DiceScoring.CTX_LIGHT: DiceScoring.FULL_HOUSE}
	var own := DiceScoring.light_values({}, DiceScoring.FULL_HOUSE)
	assert_eq(_score(DiceScoring.TWO_KIND, [2, 2], layout, ctx),
		float((own.x + 4 + 2 * ComboPart.SERIES_RESISTOR_POINTS[0]) * own.y), "das Modul am Paar bleibt dunkel")
	var built := _built(DiceScoring.TWO_KIND, [2, 2], layout, ctx)
	assert_eq(built["key"], DiceScoring.TWO_KIND)
	assert_eq(built["light"], DiceScoring.FULL_HOUSE)
	assert_eq(built["participating"], _d([0, 1]))

func test_the_engine_names_the_light_of_all_lying_dice() -> void:
	var run := GameRun.new_run()
	var engine := RoundEngine.new(run)
	for i in RoundEngine.SLOT_COUNT:
		engine.slot_defs[i] = DieDefinition.standard()
		engine.lying[i] = i < 5
		engine.values[i] = [5, 5, 5, 2, 2, 6][i]
		engine.faces[i] = 0
	assert_eq(engine.score_ctx_for(_d([3, 4]))[DiceScoring.CTX_LIGHT], DiceScoring.FULL_HOUSE)
	engine.lying[3] = false
	assert_eq(engine.score_ctx_for(_d([0, 1]))[DiceScoring.CTX_LIGHT], DiceScoring.THREE_KIND)

func test_the_fumble_comparison_lights_each_throw_by_itself() -> void:
	var ctx := {DiceScoring.CTX_LIGHT: DiceScoring.SIX_KIND}
	assert_false(DiceScoring.safe_ctx(ctx).has(DiceScoring.CTX_LIGHT))
	var options := DiceScoring.hand_options(_d(FULL_HOUSE_DICE), NO_IDS, false, _blank(5))
	for option in options:
		assert_eq(option["score"], _score(option["key"], FULL_HOUSE_DICE, {}, {DiceScoring.CTX_LIGHT: DiceScoring.FULL_HOUSE}))
	assert_eq(DiceScoring.top_score(options), options[0]["score"], "die beste liegende zahlt am meisten")

## Relais und Endstufe fehlen: wer der erste und letzte Würfel ist, ändert die Wahl der Würfel. Ein getroffener
## Nebenschluss wertet ohnehin immer die ganze Grube.
func test_a_lesser_selection_never_pays_more() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var bad: Array[String] = []
	for round_nr in 150:
		var layout := _random_layout(rng, [ComboPart.RELAY, ComboPart.OUTPUT_STAGE, ComboPart.SHUNT])
		var dice := range(6).map(func(_i: int) -> int: return rng.randi_range(1, 6))
		var light := DiceScoring.best_key(_d(dice))
		if light == DiceScoring.NO_HAND:
			continue
		var ctx := _ctx(layout, {DiceScoring.CTX_LIGHT: light})
		var full := _score(light, dice, layout, ctx)
		for mask in range(1, 64):
			var chosen := range(6).filter(func(i: int) -> bool: return mask & (1 << i) != 0).map(func(i: int) -> int: return dice[i])
			var key := DiceScoring.best_key(_d(chosen))
			if key != DiceScoring.NO_HAND and _score(key, chosen, layout, ctx) > full:
				bad.append("%s: %s aus %s" % [dice, chosen, light])
	assert_eq(bad, [] as Array[String])

# --- Die Schrittliste ------------------------------------------------------------

func test_the_breakdown_equals_the_score_on_random_boards() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 23
	var bad: Array[String] = []
	for round_nr in 400:
		var layout := _random_layout(rng)
		var top := 3 if round_nr % 2 == 0 else 6
		var dice := range(6).map(func(_i: int) -> int: return rng.randi_range(1, top))
		var lying := DiceScoring.qualifying_keys(_d(dice))
		if lying.is_empty():
			continue
		var key := lying[rng.randi() % lying.size()]
		var ctx := _ctx(layout, {DiceScoring.CTX_LIGHT: lying[0]})
		var built := _built(key, dice, layout, ctx)
		if built["merge_total"] != _score(key, dice, layout, ctx):
			bad.append("%s aus %s" % [key, lying[0]])
	assert_eq(bad, [] as Array[String])

func test_the_falls_add_up_to_the_combination() -> void:
	for key: String in HIT:
		var built := _built(key, DiceScoring.EXAMPLE_DICE[key])
		var falls: Array = built["combo_falls"]
		assert_eq(falls.map(func(fall: Dictionary) -> Array: return fall["keys"]), ComboRows.falls_from(key))
		assert_eq(falls[-1]["base_after"], built["combo"]["base_add"])
		assert_eq(falls[-1]["mult_after"], built["combo"]["mult_add"])
		var own := DiceScoring.light_values({}, key)
		assert_eq(Vector2(built["combo"]["base_add"], built["combo"]["mult_add"]), Vector2(own))
		assert_eq(CountPlan.steps_of(built).filter(func(step: Dictionary) -> bool: return step["kind"] == CountPlan.COMBO).size(), falls.size())

## Jede Hand zahlt auf leerem Brett mehr als jede häufigere, bei gleichen Augen je Würfel.
func test_a_rarer_combination_pays_more_on_a_bare_board() -> void:
	var pays := func(key: String) -> float:
		var own := DiceScoring.light_values({}, key)
		return (own.x + 3.5 * (DiceScoring.EXAMPLE_DICE[key] as Array).size()) * own.y
	for row in range(1, ComboRows.ROWS):
		for key in ComboRows.keys_of(row):
			for above in ComboRows.keys_of(row - 1):
				assert_gt(pays.call(above), pays.call(key), "%s über %s" % [above, key])

# --- Buchung ---------------------------------------------------------------------

func test_the_take_books_every_lit_module_once() -> void:
	var run := GameRun.new_run()
	var layout := Pyramid.full(ComboPart.COUNTER)
	run.combo_parts = layout
	run.book_combo_scored(DiceScoring.DOUBLE_THREE_KIND)
	for key in ComboRows.ORDER:
		var expected := ComboPart.COUNTER_GROWTH[0] + ComboRows.tier_of(ComboRows.row_of(key)) * int(ComboPart.ROW_BONUS[ComboPart.COUNTER])
		assert_eq(ComboPartEffects.part_at(layout, key).counter,
			expected if ComboRows.lit_from(DiceScoring.DOUBLE_THREE_KIND).has(key) else 0, key)
	run.combo_parts = Pyramid.full(ComboPart.COIN_VALIDATOR)
	run.money = 0
	var paid := 0
	for key in ComboRows.lit_from(DiceScoring.FULL_HOUSE):
		paid += ComboPart.COIN_VALIDATOR_MONEY[0] + ComboRows.tier_of(ComboRows.row_of(key))
	assert_eq(run.book_combo_scored(DiceScoring.FULL_HOUSE), paid)
	assert_eq(run.money, paid)
