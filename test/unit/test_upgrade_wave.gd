extends GutTest
## Die Ausbauten der ersten Charm-Welle (docs/plan_ausbau_wege_welle1.md): jeder Wert, jeder Meisterschritt, auf beiden Wertungs-Wegen.

const Pyramid := preload("res://test/pyramid_fixture.gd")
const PAIR := DiceScoring.TWO_KIND
const STRAIGHT := DiceScoring.LARGE_STRAIGHT
const FIVE := DiceScoring.FIVE_KIND

## Die eigenen Punkte des Paars.
var pair_points := float(DiceScoring.points_for(PAIR))

func _d(values: Array) -> Array[int]:
	var typed: Array[int] = []
	typed.assign(values)
	return typed

func _s(values: Array) -> Array[String]:
	var typed: Array[String] = []
	typed.assign(values)
	return typed

func _key(id: String) -> String:
	return ItemPath.charm(id)

## [Basis, Mult] am Schritt, gegen die Schrittliste gehalten; step -1 = Meister, null-Charm = ohne.
func _at(id: String, step: int, dice: Array, key := PAIR, ctx := {}, layout := {}) -> Array:
	var ids := _s([id] if id != "" else [])
	var paths := {} if id == "" else {_key(id): ItemPath.last(_key(id)) if step < 0 else step}
	var full: Dictionary = ctx.merged({DiceScoring.CTX_PATHS: paths})
	var pair := DiceScoring.base_and_mult(key, _d(dice), ids, _s([]), layout, full)
	var built := ScoreBreakdown.build(key, _d(dice), ids, false, _s([]), layout, full)
	assert_eq([built["base"], built["mult"]], [pair[0], pair[1]], "Schrittliste %s %d" % [id, step])
	return [pair[0], pair[1]]

func _adds(id: String, dice: Array, key: String, ctx: Dictionary, base: Array, mult: Array) -> void:
	var bare := _at("", 0, dice, key, ctx)
	for step in maxi(base.size(), mult.size()):
		assert_eq(_at(id, step, dice, key, ctx), [bare[0] + (base[step] if not base.is_empty() else 0.0),
			bare[1] + (mult[step] if not mult.is_empty() else 0.0)], "%s Schritt %d" % [id, step])

func _crits(id: String, dice: Array, key: String, ctx: Dictionary, crits: Array) -> void:
	var bare := _at("", 0, dice, key, ctx)
	for step in crits.size():
		assert_eq(_at(id, step, dice, key, ctx), [bare[0], bare[1] * crits[step]], "%s Schritt %d" % [id, step])

func test_the_pendulum_swings_up_to_its_cap() -> void:
	for step in 4:
		var paths := {_key(Charm.PENDULUM): step}
		assert_eq(CharmEffects.swing(0, 3, paths), 3 * (step + 2))
		assert_eq(CharmEffects.swing(0, 6, paths), [12, 18, 24, 30][step], "sechs Würfel füllen genau")
		assert_eq(CharmEffects.swing(CharmEffects.swing(0, 6, paths), 6, paths), [12, 18, 24, 30][step], "der Deckel hält")
	assert_eq(CharmEffects.swing(30, 6, {_key(Charm.PENDULUM): 4}), 60, "am Meisterschritt ohne Grenze")
	_adds(Charm.PENDULUM, [5, 5], PAIR, {CharmEffects.CTX_PENDULUM: 40}, [], [12, 18, 24, 30, 40])

func test_the_red_button_pays_and_forgives_one_die() -> void:
	_adds(Charm.ALL_OR_NOTHING, [5, 5], PAIR, {CharmEffects.CTX_FULL_REROLLS: 2}, [], [30, 50, 80, 120, 120])
	var master := {_key(Charm.ALL_OR_NOTHING): 4}
	assert_true(CharmEffects.is_full_reroll(6, 6, {}))
	assert_false(CharmEffects.is_full_reroll(5, 6, {}))
	assert_true(CharmEffects.is_full_reroll(5, 6, master))
	assert_false(CharmEffects.is_full_reroll(4, 6, master))
	assert_true(CharmEffects.is_full_reroll(4, 4, master), "ein kleiner Block ist ganz geworfen")

func test_echo_chamber_lights_two_dice_at_the_master_step() -> void:
	var bare: float = _at("", 0, [6, 6, 6], DiceScoring.THREE_KIND)[0]
	assert_eq(_at(Charm.ECHO_CHAMBER, 3, [6, 6, 6], DiceScoring.THREE_KIND)[0], bare + 24)
	assert_eq(_at(Charm.ECHO_CHAMBER, -1, [6, 6, 6], DiceScoring.THREE_KIND)[0], bare + 36, "zwei Würfel je dreimal, nie der dritte")

func test_twin_ring_takes_the_power_of_its_pairs() -> void:
	_crits(Charm.TWIN_RING, [5, 5, 1], PAIR, {}, [2, 2, 2])
	_crits(Charm.TWIN_RING, [5, 5, 3, 3], DiceScoring.TWO_PAIR, {}, [3, 4, 8])
	_crits(Charm.TWIN_RING, [5, 5, 3, 3, 1, 1], DiceScoring.THREE_PAIRS, {}, [4, 9, 27])
	_crits(Charm.TWIN_RING, [5, 5, 5], DiceScoring.THREE_KIND, {}, [1, 1, 1])

func test_street_sweeper_and_small_fry_crit_with_every_firing() -> void:
	var dice := [1, 2, 3, 4, 5, 6]
	_adds(Charm.STREET_SWEEPER, dice, STRAIGHT, {}, [90, 150, 240], [])
	var bare := _at("", 0, dice, STRAIGHT)
	assert_almost_eq(float(_at(Charm.STREET_SWEEPER, -1, dice, STRAIGHT)[1]), bare[1] * pow(1.5, 6), 0.001)
	var argon := {DiceScoring.CTX_ESSENCES: {0: Essence.ARGON}}
	assert_almost_eq(float(_at(Charm.STREET_SWEEPER, -1, dice, STRAIGHT, argon)[1]), bare[1] * pow(1.5, 7), 0.001, "je Zündung")
	_adds(Charm.SMALL_FRY, [2, 2, 5], PAIR, {}, [10, 20, 36, 60], [4, 6, 10, 16])
	assert_eq(_at(Charm.SMALL_FRY, -1, [2, 2])[1], ((2.0 + 8) * 2 + 8) * 2)
	assert_eq(_at(Charm.SMALL_FRY, -1, [5, 5]), _at("", 0, [5, 5]))
	assert_eq(_at(Charm.STREET_SWEEPER, -1, [5, 5]), _at("", 0, [5, 5]))

func test_equal_grind_wants_fewer_sides_and_retriggers() -> void:
	var sides := func(n: int) -> Dictionary: return {DiceScoring.CTX_EQUAL_FACES: {0: [4, n]}}
	for step in 3:
		for n in [3, 4, 5, 6]:
			var hits: bool = n >= [6, 5, 4][step]
			assert_eq(_at(Charm.EQUAL_GRIND, step, [4, 4], PAIR, sides.call(n)), [pair_points + 8, 6.0 if hits else 2.0], "%d Seiten, Schritt %d" % [n, step])
	assert_eq(_at(Charm.EQUAL_GRIND, -1, [4, 4], PAIR, sides.call(1)), [pair_points + 8, 2.0], "eine allein ist nicht gleich")
	assert_eq(_at(Charm.EQUAL_GRIND, -1, [4, 4], PAIR, sides.call(2)), [pair_points + 8 + 2 * 4, 2.0], "zwei gleiche: zwei Auslösungen mehr")
	assert_eq(_at(Charm.EQUAL_GRIND, -1, [4, 4], PAIR, sides.call(6)), [pair_points + 8 + 6 * 4, 2.0 + 7 * 4], "sechs mehr, jede mit Mult")

func test_equal_sides_are_read_from_the_upper_face() -> void:
	var die := DieDefinition.standard()
	die.faces.assign([4, 4, 4, 2, 2, 1])
	var defs: Array[DieDefinition] = [die, die]
	assert_eq(MaterialEffects.equal_face_info(defs, _d([1, 5])), {0: [4, 3], 1: [1, 1]})

func test_beherit_wakes_earlier_and_reads_the_second_lowest() -> void:
	var three := [5, 5, 5]
	_crits(Charm.BEHERIT, three, DiceScoring.THREE_KIND, {}, [1, 1, 6, 6])
	_crits(Charm.BEHERIT, [5, 5, 5, 5], DiceScoring.FOUR_KIND, {}, [1, 6, 6, 6])
	_crits(Charm.BEHERIT, [2, 3, 4, 5, 6], DiceScoring.SMALL_STRAIGHT, {}, [3, 3, 3, 4])

func test_high_stacker_multiplies_the_lowest_die() -> void:
	_adds(Charm.HIGH_STACKER, [4, 4], PAIR, {}, [], [4, 8, 12, 20])
	assert_eq(_at(Charm.HIGH_STACKER, -1, [4, 4])[1], (2.0 + 20) * 4)
	assert_eq(_at(Charm.HIGH_STACKER, -1, [1, 1])[1], 2.0 + 5, "die 1 kritet nicht")

func test_front_runner_counts_every_side_at_the_master_step() -> void:
	var ctx := {CharmEffects.CTX_ALL_EYES: 126.0}
	_adds(Charm.FRONT_RUNNER, [5, 5, 1], PAIR, ctx, [11, 22, 33, 44, 44 + 126], [])
	var defs: Array[DieDefinition] = [DieDefinition.standard(), DieDefinition.standard()]
	assert_eq(RoundEngine.all_eyes(defs), 42.0)

func test_quadrature_cubes_at_the_master_step() -> void:
	_adds(Charm.QUADRATURE, [5, 5, 5], DiceScoring.THREE_KIND, {}, [0, 25, 125], [])
	_adds(Charm.QUADRATURE, [5, 5, 5, 5], DiceScoring.FOUR_KIND, {}, [25, 25, 125], [])

func test_six_pack_retriggers_all_dice() -> void:
	var dice := [1, 2, 3, 4, 5, 6]
	_adds(Charm.SIX_PACK, dice, STRAIGHT, {}, [21, 42, 63, 126], [])

func test_free_drink_grows_with_the_lamps_of_the_hub() -> void:
	_adds(Charm.FREE_DRINK, [5, 5], PAIR, {CharmEffects.CTX_LAMPS: 4}, [30, 60, 100, 160, 260], [])

func test_full_counter_pays_the_dice_outside_and_the_stage() -> void:
	var bare := _at("", 0, [5, 5, 1, 2])
	for step in 4:
		assert_eq(_at(Charm.FULL_COUNTER, step, [5, 5, 1, 2], PAIR, {CharmEffects.CTX_STAGE_DICE: 70.0}),
			[bare[0] + 3 + 2 * [0, 10, 25, 25][step] + (70 if step == 3 else 0), bare[1]], "Schritt %d" % step)

func test_momentum_pays_more_and_survives_the_stage() -> void:
	_adds(Charm.MOMENTUM, [5, 5], PAIR, {CharmEffects.CTX_STREAK: 3}, [], [6, 9, 15, 15])
	assert_false(CharmEffects.keeps_momentum({_key(Charm.MOMENTUM): 2}))
	assert_true(CharmEffects.keeps_momentum({_key(Charm.MOMENTUM): 3}))

func test_after_work_beer_strikes_twice_at_the_master_step() -> void:
	var ctx := {CharmEffects.CTX_LAST_USE: true, CharmEffects.CTX_SPENT_BLOCKS: 1}
	_crits(Charm.AFTER_WORK_BEER, [5, 5], PAIR, ctx, [4, 6, 8, 16])
	_crits(Charm.AFTER_WORK_BEER, [5, 5], PAIR, {CharmEffects.CTX_LAST_USE: true, CharmEffects.CTX_SPENT_BLOCKS: 4}, [4, 6, 8, 24])
	_crits(Charm.AFTER_WORK_BEER, [5, 5], PAIR, {CharmEffects.CTX_LAST_USE: true}, [4, 6, 8, 8])
	var paths := {DiceScoring.CTX_PATHS: {_key(Charm.AFTER_WORK_BEER): 3}}
	var built := ScoreBreakdown.build(PAIR, _d([5, 5]), _s([Charm.AFTER_WORK_BEER, Charm.TIP_JAR]), false, _s([]), {}, ctx.merged(paths))
	assert_eq(built["charm_steps"].map(func(step: Dictionary) -> float: return step["crit_x"]), [8.0, 2.0], "zwei eigene Schläge")
	assert_eq(ScoreBreakdown.tip_money_total(built), 10, "das Trinkgeldglas zählt beide")

func test_odd_path_forgives_one_even_die() -> void:
	_adds(Charm.ODD_PATH, [5, 5, 3], PAIR, {}, [], [8, 16, 28])
	_adds(Charm.ODD_PATH, [5, 5, 2], PAIR, {}, [], [0, 0, 0, 28])
	_adds(Charm.ODD_PATH, [5, 5, 2, 4], PAIR, {}, [], [0, 0, 0, 0])
	assert_eq(_at(Charm.ODD_PATH, -1, [5, 5, 3])[1], (2.0 + 28) * 2, "ganz ungerade kritet dazu")

func test_snake_eyes_squares_the_ones() -> void:
	_crits(Charm.SNAKE_EYES, [1, 1], PAIR, {}, [2, 3, 4, 5, 5])
	_crits(Charm.SNAKE_EYES, [1, 1, 1, 1, 1], FIVE, {}, [5, 6, 7, 8, 25])

func test_double_bottom_fires_the_combination_again() -> void:
	var layout := Pyramid.layout({DiceScoring.TWO_PAIR: ComboPart.solder_joint(), PAIR: ComboPart.high_voltage_tube()})
	var bare := _at("", 0, [5, 5], PAIR, {}, {})
	for step in 4:
		assert_eq(_at(Charm.DOUBLE_BOTTOM, step, [5, 5]), [bare[0] + pair_points * ([3, 5, 7, 10][step] - 1), bare[1]])
	assert_eq(_at(Charm.DOUBLE_BOTTOM, -1, [5, 5]), [pair_points * 10 * 3 + 10, 2.0 * 3])
	var ids := _s([Charm.DOUBLE_BOTTOM])
	var ctx := {DiceScoring.CTX_PATHS: {_key(Charm.DOUBLE_BOTTOM): 4}, DiceScoring.CTX_LIGHT: DiceScoring.THREE_PAIRS}
	var built := ScoreBreakdown.build(PAIR, _d([5, 5]), ids, false, _s([]), layout, ctx)
	var pair := DiceScoring.base_and_mult(PAIR, _d([5, 5]), ids, _s([]), layout, ctx)
	assert_eq([built["base"], built["mult"]], [pair[0], pair[1]])
	assert_eq(built["combo_repeat_steps"].size(), 2, "zweimal nach dem ersten Mal")
	assert_eq(built["part_crit_steps"].size(), 3)
	assert_eq(CharmEffects.combo_repeats(_s([Charm.DOUBLE_BOTTOM, Charm.DOUBLE_BOTTOM]), ctx[DiceScoring.CTX_PATHS]), 4)

func test_broken_mirror_grows_the_combination_at_the_master_step() -> void:
	var ctx := {CharmEffects.CTX_FARKLE_STACKS: 2}
	_adds(Charm.BROKEN_MIRROR, [5, 5], PAIR, ctx, [], [2, 4, 6, 10, 10 + 2 * (1.5 * 1.5 - 1)])
	assert_eq(_at(Charm.BROKEN_MIRROR, -1, [5, 5]), _at("", 0, [5, 5]), "ohne Fumble nichts")

func test_gallows_humor_doubles_with_every_fumble() -> void:
	_crits(Charm.GALLOWS_HUMOR, [5, 5], PAIR, {CharmEffects.CTX_AFTER_FARKLE: true, CharmEffects.CTX_FARKLE_STACKS: 1}, [4, 6, 8, 10, 10])
	_crits(Charm.GALLOWS_HUMOR, [5, 5], PAIR, {CharmEffects.CTX_AFTER_FARKLE: true, CharmEffects.CTX_FARKLE_STACKS: 4}, [4, 6, 8, 10, 32])
	_crits(Charm.GALLOWS_HUMOR, [5, 5], PAIR, {CharmEffects.CTX_FARKLE_STACKS: 4}, [1, 1, 1, 1, 1])

## Was die Etappe an Würfel-Basis sammelte, zählt der Vollzähler einmal, nie den eigenen Zuschlag.
func test_the_run_tallies_the_dice_of_a_stage() -> void:
	var run := GameRun.new_run()
	run.note_hand_counters(ScoreBreakdown.build(PAIR, _d([5, 5]), _s([])))
	assert_eq(run.stage_dice_base, 10.0)
	run.reset_stage_counters()
	assert_eq(run.stage_dice_base, 0.0)

## „Inklusive Module“: auch Zählwerk, Münzprüfer und Stromabnehmer buchen dreimal.
func test_double_bottom_books_the_modules_three_times() -> void:
	var got := []
	for step in [0, 4]:
		var run := GameRun.new_run()
		run.paths = {_key(Charm.DOUBLE_BOTTOM): step}
		run.owned_charms.append(Charm.double_bottom())
		run.energy = 0
		var parts: Array = [ComboPart.counter_part(), ComboPart.coin_validator(), ComboPart.power_pickup()]
		run.combo_parts = Pyramid.layout({DiceScoring.THREE_PAIRS: parts[0], DiceScoring.TWO_PAIR: parts[1], PAIR: parts[2]})
		var before: int = parts[0].counter
		got.append([run.book_combo_scored(DiceScoring.THREE_PAIRS), run.book_part_energy(DiceScoring.THREE_PAIRS), parts[0].counter - before])
	assert_gt(got[0].min(), 0)
	assert_eq(got[1], got[0].map(func(n: int) -> int: return 3 * n))

func test_the_mirror_mark_names_the_factor() -> void:
	assert_eq(CharmEffects.mirror_mark(3, {}), "+3")
	assert_eq(CharmEffects.mirror_mark(2, {_key(Charm.BROKEN_MIRROR): 4}), "+10 · " + ScoreBreakdown.format_mult(2.25))
