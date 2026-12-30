extends GutTest
## Die Wege (ItemPath) in der Wertung: jeder Schritt zahlt seine Zahl, Wertung und Schrittliste bleiben gleich, ohne Weg ändert sich nichts.

const PAIR := DiceScoring.TWO_KIND
const DICE := [2, 2, 5]
const LOWEST := 3
const MULT_CHARMS := {
	Charm.HOUSE_JOKER: [PAIR, [2, 2]], Charm.LADYBUG: [PAIR, [2, 2]], Charm.PEARL_NECKLACE: [DiceScoring.THREE_KIND, [2, 2, 2]],
	Charm.HORSESHOE: [DiceScoring.FULL_HOUSE, [2, 2, 2, 3, 3]], Charm.RAINBOW_TROUT: [DiceScoring.SMALL_STRAIGHT, [1, 2, 3, 4, 5]],
	Charm.HERMIT_CRAB: [PAIR, [2, 2]], Charm.EVEN_COMPANY: [PAIR, [2, 2]],
}

func _d(values: Array) -> Array[int]:
	var typed: Array[int] = []
	typed.assign(values)
	return typed

func _s(values: Array) -> Array[String]:
	var typed: Array[String] = []
	typed.assign(values)
	return typed

func _paths(key: String, step: int) -> Dictionary:
	return {key: step}

func _master(key: String) -> Dictionary:
	return {key: ItemPath.last(key)}

func _with(ctx: Dictionary, paths: Dictionary) -> Dictionary:
	return ctx.merged({DiceScoring.CTX_PATHS: paths})

## [Basis, Mult]; hält nebenbei Wertung, Vorschau und Schrittliste gegeneinander.
func _score(charms: Array, ctx: Dictionary, hint: String, key := PAIR, dice := DICE, layout := {}, mats := []) -> Array:
	var built := ScoreBreakdown.build(key, _d(dice), _s(charms), false, _s(mats), layout, ctx)
	var pair := DiceScoring.base_and_mult(key, _d(dice), _s(charms), _s(mats), layout, ctx)
	assert_eq(built["base"], pair[0], "Basis " + hint)
	assert_eq(built["mult"], pair[1], "Mult " + hint)
	assert_eq(built["merge_total"], DiceScoring.score_category(key, _d(dice), _s(charms), false, _s(mats), layout, ctx), "Punkte " + hint)
	assert_eq(_last_stand(built), [built["base"], built["mult"]], "Stände " + hint)
	return [built["base"], built["mult"]]

## Der Stand nach allen Beträgen der Schrittliste, von vorn aufaddiert (Krits an ihrer Stelle).
func _last_stand(built: Dictionary) -> Array:
	var base := float(built["combo"]["base_add"])
	var mult := float(built["combo"]["mult_add"])
	for step: Dictionary in built["part_steps"]:
		base += step["base_add"]
		mult += step["mult_add"]
	for step: Dictionary in built["die_steps"]:
		for group: Dictionary in step["die_triggers"]:
			for pulse: Dictionary in group["firings"] + group["links"]:
				base += pulse["base_add"] + pulse["charm_base_add"]
				mult = (mult + pulse["mult_add"] + pulse["charm_mult_add"]) * pulse["crit_x"]
	for step: Dictionary in built["part_crit_steps"]:
		mult *= step["crit_x"]
	for step: Dictionary in built["charm_steps"]:
		base += step["base_add"]
		mult = (mult + step["mult_add"]) * step["mult_x"]
	for step: Dictionary in built["row_crit_steps"]:
		mult *= step["crit_x"]
	return [base, mult]

func test_every_path_scores_the_same_in_both_runs_at_every_step() -> void:
	var charms := [Charm.HOUSE_JOKER, Charm.LUCKY_CIGARETTES, Charm.PENCIL_STUB, Charm.FOX_TAIL, Charm.TOP_HAT, Charm.SILVER_DOLLAR,
		Charm.EIGHT_KNOT, Charm.RABBITS_FOOT, Charm.ECHO_CHAMBER, Charm.FREE_DRINK, Charm.BROADBAND, Charm.STREET_MUSICIAN,
		Charm.INTEREST_PENNY, Charm.EVEN_COMPANY]
	var essences := {0: Essence.HALOGEN, 1: Essence.HELIUM, 2: Essence.ARGON, 5: Essence.KRYPTON}
	var layout := {2: [ComboPart.solder_joint(), ComboPart.relay(), ComboPart.output_stage()], 3: [ComboPart.starter(), ComboPart.series_resistor()]}
	for key in ItemPath.keys():
		for step in ItemPath.last(key) + 1:
			var paths := _paths(key, step)
			var ctx := _with({DiceScoring.CTX_ESSENCES: essences, CharmEffects.CTX_PATH_PAID: {Charm.STREET_MUSICIAN: 80, Charm.INTEREST_PENNY: 35},
				DiceScoring.CTX_ROW_CRITS: {LOWEST: 1.5}}, paths)
			var got := _score(charms, ctx, "%s %d" % [key, step], PAIR, [1, 6, 6, 2, 9, 7], ComboPartEffects.with_guests(layout, paths))
			if step == 0:
				ctx.erase(DiceScoring.CTX_PATHS)
				assert_eq(_score(charms, ctx, "ohne Weg", PAIR, [1, 6, 6, 2, 9, 7], layout), got, "Schritt 0 = ohne Weg: " + key)

func test_mult_charms_pay_their_step_and_crit_after_it() -> void:
	for id: String in MULT_CHARMS:
		var key := ItemPath.charm(id)
		var combo: String = MULT_CHARMS[id][0]
		var dice: Array = MULT_CHARMS[id][1]
		var bare := _score([], {}, id + " ohne", combo, dice)
		for step in ItemPath.last(key) + 1:
			var crit := ItemPath.master_crit(key) if step == ItemPath.last(key) else 1.0
			assert_eq(_score([id], _with({}, _paths(key, step)), "%s %d" % [id, step], combo, dice),
				[bare[0], (bare[1] + ItemPath.value(key, step)) * crit], "%s Schritt %d" % [id, step])

func test_a_master_crit_needs_the_condition_of_its_charm() -> void:
	for id: String in [Charm.LADYBUG, Charm.PEARL_NECKLACE, Charm.HORSESHOE, Charm.RAINBOW_TROUT]:
		var other: Array = [DiceScoring.FOUR_KIND, [2, 2, 2, 2]]
		assert_eq(_score([id], _with({}, _master(ItemPath.charm(id))), id, other[0], other[1]), _score([], {}, id, other[0], other[1]), id)
	assert_eq(_score([Charm.EVEN_COMPANY], _with({}, _master(ItemPath.charm(Charm.EVEN_COMPANY))), "ungerade"), _score([], {}, "ungerade"))
	var three := [Charm.HERMIT_CRAB, Charm.GOLDSMITH, Charm.GOLDSMITH]
	assert_eq(_score(three, _with({}, _master(ItemPath.charm(Charm.HERMIT_CRAB))), "drei Charms"), _score([], {}, "ohne"))

func test_base_charms_add_mult_per_ten() -> void:
	var bare := _score([], {}, "ohne")
	assert_eq(_score([Charm.FREE_DRINK], _with({}, _master("charm:free_drink")), "Freigetränk"), [bare[0] + 160, bare[1] + 16])
	assert_eq(_score([Charm.BROADBAND], _with({}, _master("charm:broadband")), "Mehrfachstecker"), [bare[0] + 56, bare[1] + 4],
		"je Würfel 28 Basis, davon 2 volle Zehner")

func test_paid_money_becomes_mult_once_per_kind() -> void:
	var bare := _score([], {}, "ohne")
	var paid := {CharmEffects.CTX_PATH_PAID: {Charm.STREET_MUSICIAN: 80, Charm.INTEREST_PENNY: 35}}
	assert_eq(_score([Charm.STREET_MUSICIAN, Charm.STREET_MUSICIAN], _with(paid, _master("charm:street_musician")), "zwei"), [bare[0], bare[1] + 3])
	assert_eq(_score([Charm.INTEREST_PENNY], _with(paid, _master("charm:interest_penny")), "Zins"), [bare[0], bare[1] + 3])
	assert_eq(_score([Charm.STREET_MUSICIAN], _with(paid, _paths("charm:street_musician", 3)), "ohne Meister"), bare)

func test_penny_income_follows_rate_and_cap() -> void:
	var ids := _s([Charm.INTEREST_PENNY])
	for step in 4:
		var paths := _paths("charm:interest_penny", step)
		var at := mini(step, 2)
		assert_eq(CharmEffects.stage_end_income(100, 100, ids, 0, 0, false, paths), [10, 15, 20][at])
		assert_eq(CharmEffects.stage_end_income(9000, 9000, ids, 0, 0, false, paths), [20, 40, 80][at])
	assert_eq(CharmEffects.musician_income({}), 1)
	assert_eq(CharmEffects.musician_income(_master("charm:street_musician")), 4)

func test_the_chain_table_is_the_chain() -> void:
	var all := _s(CharmEffects.CONVERTERS.keys())
	for pair: Array in [[1, 6], [2, 6], [3, 6], [4, 6], [5, 6], [6, 6], [7, 8], [8, 8], [9, 8], [10, 10], [12, 16], [27, 28]]:
		assert_eq(CharmEffects.transform_value(pair[0], all), pair[1])
	assert_eq(CharmEffects.transform_value(2, _s([Charm.PENCIL_STUB])), 3)

func test_converters_pay_per_scored_die_once_a_hand() -> void:
	var stub := Charm.PENCIL_STUB
	var key := ItemPath.charm(stub)
	# 2 und 12 werden 3 und 13, die 5 wertet nicht; Argon läßt nichts doppelt zahlen.
	var ctx := {DiceScoring.CTX_ESSENCES: {0: Essence.ARGON}}
	var bare := _score([stub], ctx, "Schritt 0", PAIR, [2, 12, 5])
	assert_eq(_score([stub], _with(ctx, _paths(key, 1)), "Schritt 1", PAIR, [2, 12, 5]), [bare[0] + 30, bare[1]])
	var natural := _score([stub], {}, "natürlich", PAIR, [2, 3])
	assert_eq(_score([stub], _with({}, _paths(key, 3)), "Zahlenschritt", PAIR, [2, 3])[0], natural[0] + 50.0, "nur die verwandelte")
	assert_eq(_score([stub], _with({}, _master(key)), "Meister", PAIR, [2, 3])[0], natural[0] + 100.0, "jede 3")

func test_a_chain_pays_every_link() -> void:
	var charms := [Charm.PENCIL_STUB, Charm.FOX_TAIL]
	var bare := _score(charms, {}, "Kette ohne")
	var paths := {ItemPath.charm(Charm.PENCIL_STUB): 1, ItemPath.charm(Charm.FOX_TAIL): 2}
	assert_eq(_score(charms, _with({}, paths), "Kette")[0], bare[0] + 2 * 15 + 2 * 30)

func test_rabbits_foot_and_echo_chamber_retrigger_more() -> void:
	var order := _d([0, 1, 2])
	var sixes := _d([6, 16, 6])
	var foot := _s([Charm.RABBITS_FOOT])
	assert_eq(range(4).map(func(step: int) -> int: return CharmEffects.retrigger_count(6, foot, _paths("charm:rabbits_foot", mini(step, 2)), 2)), [1, 2, 4, 4])
	assert_eq(CharmEffects.sixes_before(2, order, sixes), 2)
	assert_eq(CharmEffects.sixes_before(0, order, sixes), 0)
	var none := _score([], {}, "6er ohne", PAIR, [6, 6])
	assert_eq(_score(foot, _with({}, _master("charm:rabbits_foot")), "6er", PAIR, [6, 6])[0], none[0] + 6 * (2 + 3))
	var echo := _s([Charm.ECHO_CHAMBER])
	assert_eq(_score(echo, _with({}, _paths("charm:echo_chamber", 1)), "Echo", PAIR, [6, 6])[0], none[0] + 12.0)
	assert_eq(_score(echo, _with({}, _master("charm:echo_chamber")), "Echo Meister", PAIR, [6, 6])[0], none[0] + 24.0)

func test_essences_follow_their_step() -> void:
	var bare := _score([], {}, "ohne")
	var at := func(id: String, step: int, charms: Array = []) -> Array:
		return _score(charms, _with({DiceScoring.CTX_ESSENCES: {0: id}}, _paths(ItemPath.essence(id), step)), "%s %d" % [id, step])
	for step in 4:
		assert_eq(at.call(Essence.HALOGEN, step), [bare[0], bare[1] + [5, 9, 16, 16][step]])
	assert_eq(at.call(Essence.ARGON, 0), [bare[0] + 2, bare[1]])
	assert_eq(at.call(Essence.ARGON, 1), [bare[0] + 4, bare[1]])
	assert_eq(at.call(Essence.KRYPTON, 0), bare)
	assert_eq(at.call(Essence.KRYPTON, 1), [bare[0] + 2, bare[1]])
	assert_eq(at.call(Essence.KRYPTON, 1, [Charm.CAMOUFLAGE]), [bare[0] + 2, bare[1]], "die Tarnkappe stapelt nicht")
	assert_eq(MaterialEffects.value_after_activations(3, 2, "", _s([]), 1, _s([Essence.HELIUM]), 1, 0, _paths("essence:helium", 2)), 23)

## Was die Wertung an Wert wachsen läßt, steht danach auf der Seite.
func test_take_effects_use_the_same_paths() -> void:
	var paths := {"essence:helium": 1, "charm:rabbits_foot": 2, "charm:echo_chamber": 2, "essence:argon": 1}
	var charms := _s([Charm.RABBITS_FOOT, Charm.ECHO_CHAMBER])
	var essences := {0: Essence.HELIUM, 1: Essence.HELIUM, 2: Essence.ARGON}
	var defs: Array[DieDefinition] = []
	for i in 3:
		var die := DieDefinition.standard()
		die.faces[0] = 6
		die.essence_id = essences[i]
		defs.append(die)
	var mats := _s([DieMaterial.GOLD, DieMaterial.BONE, DieMaterial.BONE])
	var built := ScoreBreakdown.build(DiceScoring.THREE_KIND, _d([6, 6, 6]), charms, false, mats, {}, _with({DiceScoring.CTX_ESSENCES: essences}, paths))
	var order := _d(built["eye_slots"])
	var plan := MaterialEffects.plan_activation_money(defs, _d([0, 0, 0]), mats, _d([0, 1, 2]), charms, order[0], essences, order,
		false, 0, _d([]), [], {}, 0, paths)
	MaterialEffects.apply_take_effects(defs, _d([0, 0, 0]), mats, _d([0, 1, 2]), charms, order[0], essences, order, false,
		_d([]), 0, 0, [] as Array[DieDefinition], _d([]), 0, [], {}, paths)
	for step: Dictionary in built["die_steps"]:
		var groups: Array = step["die_triggers"]
		assert_eq(defs[step["slot"]].faces[0], (groups.back()["firings"] as Array).back()["value_after"], "Seite %d" % step["slot"])
		assert_eq(plan[step["slot"]]["groups"].size(), groups.size())
		assert_eq(plan[step["slot"]]["groups"][0]["firings"].size(), groups[0]["firings"].size())

func test_mastered_converters_write_the_digit() -> void:
	var faces := func(value: int, charms: Array, paths: Dictionary) -> Array:
		var die := DieDefinition.standard()
		die.faces[0] = value
		var defs: Array[DieDefinition] = [die]
		var report := MaterialEffects.apply_take_effects(defs, _d([0]), _s([""]), _d([0]), _s(charms), -1, {}, _d([0]), false,
			_d([]), 0, 0, [] as Array[DieDefinition], _d([]), 0, [], {}, paths)
		return [die.faces[0], report.grown, report.shrunk]
	var stub := _master(ItemPath.charm(Charm.PENCIL_STUB))
	assert_eq(faces.call(12, [Charm.PENCIL_STUB, Charm.FOX_TAIL], stub), [13, [0], []], "nur der Meister bleibt, der Zehner auch")
	assert_eq(faces.call(12, [Charm.PENCIL_STUB], _paths(ItemPath.charm(Charm.PENCIL_STUB), 3)), [12, [], []])
	assert_eq(faces.call(9, [Charm.EIGHT_KNOT], _master(ItemPath.charm(Charm.EIGHT_KNOT))), [8, [], [0]])
	assert_eq(faces.call(5, [], stub), [5, [], []])

func test_the_starter_wakes_in_every_block() -> void:
	var layout := {LOWEST: [ComboPart.starter()]}
	var later := {DiceScoring.CTX_FIRST_HAND: false, DiceScoring.CTX_BLOCK_HANDS: 0}
	var bare := _score([], {}, "ohne")
	assert_eq(_score([], later, "ohne Weg", PAIR, DICE, layout), bare)
	assert_eq(_score([], _with(later, _master("part:starter")), "Meister", PAIR, DICE, layout), [bare[0], bare[1] + 4])
	assert_eq(_score([], _with(later.merged({DiceScoring.CTX_BLOCK_HANDS: 1}, true), _master("part:starter")), "zweite Hand", PAIR, DICE, layout), bare)

func test_guests_count_in_the_row_below() -> void:
	var run := GameRun.new()
	run.combo_parts = {0: [null, ComboPart.solder_joint()], 2: [ComboPart.relay()], 3: [ComboPart.coin_validator()]}
	assert_same(run.scoring_parts(), run.combo_parts, "ohne Meister dieselbe Belegung")
	run.paths = _master("part:solder_joint")
	assert_eq(run.scoring_parts()[1].size(), ComboRows.SLOTS_PER_ROW + 1)
	assert_eq(run.scoring_parts()[1][5].id, ComboPart.SOLDER_JOINT)
	assert_eq(run.socket_home(1, 5), Vector2i(0, 1))
	assert_eq(run.socket_home(1, 6), Vector2i(1, -1), "kein Gast, kein Platz")
	assert_eq(run.socket_home(1, 2), Vector2i(1, 2))
	run.paths = {"part:relay": 3, "part:coin_validator": 3}
	assert_eq(run.socket_home(3, 5), Vector2i(2, 0))
	assert_eq(run.socket_home(2, 5), Vector2i(3, 0), "Reihe 1 reicht nach oben")
	assert_eq(run.combo_parts[3].size(), 1, "die echte Belegung bleibt")
	# Der Gast zahlt nach SEINER Reihe, das Exemplar im Steckplatz behält die eigene.
	var before := run.money
	assert_eq(run.book_combo_scored(DiceScoring.THREE_KIND), 2, "in Reihe 1 zählt er selbst")
	assert_eq(run.book_combo_scored(DiceScoring.FOUR_KIND), 3, "als Gast in Reihe 2 mit deren Zuschlag")
	assert_eq(run.money, before + 5)
	assert_eq(run.combo_parts[3][0].tier, 0)

func test_guests_score_like_their_own_module() -> void:
	var joint := ComboPart.solder_joint()
	var guests := ComboPartEffects.with_guests({2: [joint]}, _master("part:solder_joint"))
	assert_eq(_score([], {}, "Gast", PAIR, DICE, guests), _score([], {}, "eigen", PAIR, DICE, {LOWEST: [ComboPart.solder_joint()]}))

func test_the_row_crit_strikes_after_the_charms() -> void:
	var ctx := {DiceScoring.CTX_ROW_CRITS: {LOWEST: 1.5}}
	var bare := _score([Charm.HOUSE_JOKER], {}, "ohne")
	assert_eq(_score([Charm.HOUSE_JOKER], ctx, "Reihe 1"), [bare[0], bare[1] * 1.5])
	assert_eq(_score([], ctx, "andere Reihe", DiceScoring.FOUR_KIND, [2, 2, 2, 2]), _score([], {}, "ohne", DiceScoring.FOUR_KIND, [2, 2, 2, 2]))
	var built := ScoreBreakdown.build(PAIR, _d(DICE), _s([]), false, _s([]), {}, ctx)
	assert_eq(built["crits"], 1)
	var steps := RoundLog.flatten(built).filter(func(step: Dictionary) -> bool: return step["kind"] == RoundLog.STEP_CRIT)
	assert_eq(steps.size(), 1)
	assert_string_starts_with(steps[0]["label"], "Reihe 1")
	assert_eq(steps[0]["mult_after"], built["mult"])

func test_the_fumble_comparison_carries_the_paths() -> void:
	var ctx := _with({}, _master("charm:even_company"))
	var even := _s([Charm.EVEN_COMPANY])
	assert_false(DiceScoring.is_strictly_better(_d([3, 3]), _d([3, 3]), even, _s([]), _s([]), {}, ctx, ctx))
	assert_true(DiceScoring.is_strictly_better(_d([2, 2]), _d([3, 3]), even, _s([]), _s([]), {}, ctx, ctx), "der Krit zählt im Vergleich")
	assert_eq(DiceScoring.paths_in(DiceScoring.safe_ctx(ctx.merged({CharmEffects.CTX_REROLLED_EYES: 4}))), ctx[DiceScoring.CTX_PATHS])

func test_the_run_hands_its_state_to_the_scoring() -> void:
	var run := GameRun.new()
	run.paths = {"charm:house_joker": 2}
	run.note_path_paid(Charm.STREET_MUSICIAN, 3)
	run.note_path_paid(Charm.STREET_MUSICIAN, 3)
	run.note_path_paid(Charm.GOLD_RUSH, 9)
	var ctx := run.charm_score_ctx()
	assert_eq(ctx[DiceScoring.CTX_PATHS], run.paths)
	assert_eq(ctx[CharmEffects.CTX_PATH_PAID], {Charm.STREET_MUSICIAN: 6})
	assert_eq(ctx[DiceScoring.CTX_ROW_CRITS], {})
