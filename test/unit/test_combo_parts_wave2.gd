extends GutTest
## Reihenklemme, Anlasser, Stromabnehmer, Nebenschluss, Parallelschaltung und Schwingkreis.

const Pyramid := preload("res://test/pyramid_fixture.gd")
const PAIR := DiceScoring.TWO_KIND
## Trifft auch Zwei Paare und das Paar.
const THREE_PAIRS := DiceScoring.THREE_PAIRS
const TRIO := [5, 5, 4, 4, 3, 3]
const TRIO_EYES := 24
## Genug Energie für jede Parallelschaltung; ohne sie bleibt sie dunkel.
const FIRST := {DiceScoring.CTX_FIRST_HAND: true, DiceScoring.CTX_ENERGY: 50}
const LATER := {DiceScoring.CTX_FIRST_HAND: false, DiceScoring.CTX_ENERGY: 50}
const DRAINED := {DiceScoring.CTX_FIRST_HAND: false, DiceScoring.CTX_ENERGY: 0}

var run: GameRun

func before_each() -> void:
	run = GameRun.new_run()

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

## Paar Fünfer, das Modul am Paar.
func _pair(part: ComboPart, ctx: Dictionary = LATER) -> int:
	return _score_with(PAIR, [5, 5], Pyramid.layout({PAIR: part}), ctx)

func _trio(two_pair: ComboPart, pair: ComboPart, ctx: Dictionary = LATER) -> int:
	return _score_with(THREE_PAIRS, TRIO, Pyramid.layout({DiceScoring.TWO_PAIR: two_pair, PAIR: pair}), ctx)

## Was eine Hand ohne Module zahlte, mit Zuschlägen auf Basis und Mult.
func _pays(key: String, eyes: int, base_add := 0.0, mult_add := 0.0) -> int:
	var own := DiceScoring.light_values({}, key)
	return ceili((own.x + eyes + base_add) * (own.y + mult_add))

func _breakdown(key: String, values: Array, layout: Dictionary, ctx: Dictionary = LATER) -> Dictionary:
	return ScoreBreakdown.build(key, _d(values), [] as Array[String], false, _m(values.size()), layout, ctx)

func test_the_catalog_carries_the_new_parts() -> void:
	var circuit := ComboPart.make(ComboPart.PARALLEL_CIRCUIT)
	assert_eq(circuit.rarity, ComboPart.RARITY_LEGENDARY)
	assert_true(circuit.secret)
	assert_true(ComboPart.make(ComboPart.RESONATOR).secret)
	for id in [ComboPart.SERIES_TERMINAL, ComboPart.STARTER, ComboPart.POWER_PICKUP, ComboPart.SHUNT]:
		assert_false(ComboPart.make(id).secret, id)

func test_the_series_terminal_counts_every_lit_part() -> void:
	for level in [1, 2, 3, 4, 5]:
		var mult: int = 2 * ComboPart.SERIES_TERMINAL_MULT[level - 1]
		assert_eq(_trio(_at(ComboPart.series_terminal(), level), _at(ComboPart.coin_validator(), 5)), _pays(THREE_PAIRS, TRIO_EYES, 0, mult),
			"Körper zählen, nicht Stufen")
	var unlit := Pyramid.layout({PAIR: ComboPart.series_terminal(), DiceScoring.THREE_KIND: ComboPart.relay()})
	assert_eq(_score_with(PAIR, [5, 5], unlit), _pays(PAIR, 10, 0, ComboPart.SERIES_TERMINAL_MULT[0]), "Ungetroffenes zählt nicht")

func test_the_starter_pays_per_combination_die_in_the_first_hand() -> void:
	for level in [1, 2, 3, 4, 5]:
		var part := _at(ComboPart.starter(), level)
		var mult: int = ComboPart.STARTER_MULT[level - 1]
		assert_eq(_pair(part, FIRST), _pays(PAIR, 10, 0, 2 * mult))
		assert_eq(_trio(null, part, FIRST), _pays(THREE_PAIRS, TRIO_EYES, 0, 6 * mult))
		assert_eq(_pair(part, LATER), _pays(PAIR, 10))
		assert_eq(ComboPartEffects.light_score(Pyramid.layout({PAIR: part}), PAIR), ComboPartEffects.light_score({}, PAIR),
			"die Zeile zeigt nur Sicheres")

func test_the_starter_ignores_extra_triggers() -> void:
	assert_eq(_trio(ComboPart.starter(), ComboPart.relay(), FIRST), _pays(THREE_PAIRS, TRIO_EYES + 5, 0, 6 * 2), "je Würfel, nicht je Auslösung")

func test_the_starter_counts_only_combination_dice() -> void:
	assert_eq(_score_with(PAIR, [5, 5, 2], Pyramid.layout({PAIR: ComboPart.starter()}), FIRST), _pays(PAIR, 10, 0, 4))

func test_the_parallel_circuit_retriggers_every_combination_die() -> void:
	assert_eq(_pair(ComboPart.parallel_circuit()), _pays(PAIR, 20))

func test_the_parallel_circuit_needs_one_energy() -> void:
	assert_eq(_pair(ComboPart.parallel_circuit(), DRAINED), _pays(PAIR, 10), "ohne Energie wirkungslos")
	var one := LATER.duplicate()
	one[DiceScoring.CTX_ENERGY] = 1
	assert_eq(_trio(ComboPart.parallel_circuit(), ComboPart.parallel_circuit(), one), _pays(THREE_PAIRS, 2 * TRIO_EYES), "die zweite bleibt dunkel")
	var breakdown := _breakdown(PAIR, [5, 5], Pyramid.layout({PAIR: ComboPart.parallel_circuit()}), one)
	assert_eq(int(breakdown["energy_spent"]), 1)
	assert_eq(int(breakdown["total"]), _pays(PAIR, 20))

func test_the_resonator_grows_with_every_scoring() -> void:
	var part := ComboPart.resonator()
	run.combo_parts = Pyramid.layout({PAIR: part})
	assert_almost_eq(ComboPartEffects.resonator_crit(part), 1.1, 0.0001)
	assert_eq(_pair(part), ceili(_pays(PAIR, 10) * 1.1))
	for _i in 9:
		run.book_combo_scored(PAIR)
	assert_almost_eq(ComboPartEffects.resonator_crit(part), 2.0, 0.0001)
	assert_eq(_pair(part), 2 * _pays(PAIR, 10))

func test_the_power_pickup_pays_energy_and_lets_the_overflow_lapse() -> void:
	run.combo_parts = Pyramid.layout({PAIR: ComboPart.power_pickup()})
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
	assert_eq(_score_with(PAIR, values, {}, ctx), _pays(PAIR, 10))
	ctx[DiceScoring.CTX_SHUNTED] = [PAIR]
	assert_eq(_score_with(PAIR, values, {}, ctx), _pays(PAIR, 12))
	var shape := DiceScoring.hand_shape(PAIR, _d(values), [] as Array[String], ctx)
	assert_eq((shape["participating"] as Array).size(), 2, "die Kombination bleibt dieselbe")
	assert_eq((shape["scored"] as Array).size(), 3)
	var shunted := ComboPartEffects.shunted_keys(Pyramid.layout({DiceScoring.SMALL_STRAIGHT: ComboPart.shunt()}))
	assert_eq(shunted, [DiceScoring.SIX_KIND, DiceScoring.LARGE_STRAIGHT, DiceScoring.FOUR_KIND_AND_PAIR, DiceScoring.FOUR_KIND,
		DiceScoring.SMALL_STRAIGHT] as Array[String], "jede Quelle, deren Licht ihn trifft")

func test_a_higher_shunt_retriggers_the_dice_beside_the_combination() -> void:
	for level in [1, 2, 3, 4, 5]:
		var layout := Pyramid.layout({PAIR: _at(ComboPart.shunt(), level)})
		var ctx := LATER.duplicate()
		ctx[DiceScoring.CTX_SHUNTED] = ComboPartEffects.shunted_keys(layout)
		var expected := _pays(PAIR, 10 + 2 * level)
		assert_eq(_score_with(PAIR, [5, 5, 2], layout, ctx), expected, "die lose 2 löst %d× aus" % level)
		assert_eq(int(_breakdown(PAIR, [5, 5, 2], layout, ctx)["total"]), expected)

func test_the_levels_scale_the_firing_parts() -> void:
	for level in [1, 2, 3, 4, 5]:
		assert_eq(_pair(_at(ComboPart.series_resistor(), level)), _pays(PAIR, 10, 2 * ComboPart.SERIES_RESISTOR_POINTS[level - 1]))
		assert_eq(_pair(_at(ComboPart.solder_joint(), level)), _pays(PAIR, 10, 0, 2 * ComboPart.SOLDER_JOINT_MULT[level - 1]))
		assert_eq(_pair(_at(ComboPart.relay(), level)), _pays(PAIR, 10 + 5 * level))
		assert_eq(_pair(_at(ComboPart.output_stage(), level)), _pays(PAIR, 10 + 5 * level))
		run.combo_parts = Pyramid.layout({PAIR: _at(ComboPart.power_pickup(), level)})
		run.energy = 0
		assert_eq(run.book_part_energy(PAIR), level)

## Ein halber Mult bleibt halb: sieben Zündungen zu 1,5.
func test_the_solder_joint_keeps_its_half() -> void:
	var expected := _pays(THREE_PAIRS, TRIO_EYES + 5, 0, 10.5)
	assert_eq(_trio(_at(ComboPart.solder_joint(), 2), ComboPart.relay()), expected)
	assert_eq(int(_breakdown(THREE_PAIRS, TRIO, Pyramid.layout({DiceScoring.TWO_PAIR: _at(ComboPart.solder_joint(), 2), PAIR: ComboPart.relay()}))["total"]),
		expected)

func test_new_parts_keep_score_and_breakdown_in_step() -> void:
	var layout := Pyramid.layout({DiceScoring.FIVE_KIND: ComboPart.series_terminal(), DiceScoring.FULL_HOUSE: ComboPart.starter(),
		THREE_PAIRS: ComboPart.parallel_circuit(), DiceScoring.THREE_KIND: ComboPart.resonator(), PAIR: ComboPart.power_pickup()})
	var dice := [5, 5, 5, 5, 5]
	assert_eq(int(_breakdown(DiceScoring.FIVE_KIND, dice, layout, FIRST)["total"]),
		_score_with(DiceScoring.FIVE_KIND, dice, layout, FIRST))
