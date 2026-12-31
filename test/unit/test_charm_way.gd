extends GutTest
## Die AUSBAUTEN der Charms (CharmWay, docs/plan_charm_ausbau_laden.md): Katalog, Wertung jeder Richtung, Totems und die Buchung des Kaufs.

const PAIR := DiceScoring.TWO_KIND
const LARGE := DiceScoring.LARGE_STRAIGHT

func _d(values: Array) -> Array[int]:
	var typed: Array[int] = []
	typed.assign(values)
	return typed

func _s(values: Array) -> Array[String]:
	var typed: Array[String] = []
	typed.assign(values)
	return typed

## [Basis, Mult]; hält nebenbei Wertung, Vorschau und Schrittliste gegeneinander.
func _score(charms: Array, key := PAIR, dice := [2, 2], ctx := {}, mats := []) -> Array:
	var hint := "%s %s" % [charms, key]
	var built := ScoreBreakdown.build(key, _d(dice), _s(charms), false, _s(mats), {}, ctx)
	var pair := DiceScoring.base_and_mult(key, _d(dice), _s(charms), _s(mats), {}, ctx)
	assert_eq(built["base"], pair[0], "Basis " + hint)
	assert_eq(built["mult"], pair[1], "Mult " + hint)
	assert_eq(built["merge_total"], DiceScoring.score_category(key, _d(dice), _s(charms), false, _s(mats), {}, ctx), "Punkte " + hint)
	return [float(built["base"]), float(built["mult"])]

func _points(charms: Array, key := PAIR, dice := [2, 2], ctx := {}, mats := []) -> float:
	var pair := _score(charms, key, dice, ctx, mats)
	return pair[0] * pair[1]

# --- Katalog ---

func test_twelve_charms_have_two_ways_each() -> void:
	var charms := {}
	for way: String in CharmWay.CATALOG:
		charms[CharmWay.base_of(way)] = true
	assert_eq(charms.size(), 12)
	for id: String in charms:
		var ways := CharmWay.of(id)
		assert_eq(ways.size(), 2, id)
		assert_eq(CharmWay.other(ways[0]), ways[1])
		assert_eq(CharmWay.other(ways[1]), ways[0])
		assert_true(Charm.RARITIES.has(id), "%s gibt es" % id)
		assert_ne(CharmWay.rarity_of(ways[0]), CharmWay.rarity_of(ways[1]), "%s: zwei Seltenheiten" % id)

func test_every_way_is_complete_and_never_commoner_than_its_charm() -> void:
	for way: String in CharmWay.CATALOG:
		var charm := Charm.with_way(way)
		assert_eq(charm.effect_id(), way)
		assert_eq(charm.id, CharmWay.base_of(way))
		assert_eq(charm.ware_rarity(), CharmWay.rarity_of(way))
		assert_eq(charm.rarity, Charm.RARITIES[charm.id], "der Rahmen bleibt der des Charms")
		assert_eq(charm.price, Charm.RARITY_PRICES[CharmWay.rarity_of(way)])
		for text: String in [CharmWay.text(way), CharmWay.short(way)]:
			assert_gt(text.length(), 4, way)
			assert_false(text.contains("{"), "%s: jede Zahl steht" % way)
		assert_has([CharmWay.LIGHT_BASE, CharmWay.LIGHT_MULT, CharmWay.LIGHT_CRIT, CharmWay.LIGHT_MONEY], CharmWay.light_of(way))
		assert_gte(Pack.RARITY_KEYS.find(CharmWay.rarity_of(way)), Pack.RARITY_KEYS.find(charm.rarity), way)

func test_a_plain_charm_is_its_own_effect() -> void:
	var charm := Charm.house_joker()
	assert_eq(charm.effect_id(), Charm.HOUSE_JOKER)
	assert_eq(charm.ware_rarity(), charm.rarity)
	assert_eq(CharmWay.other(Charm.LADYBUG), "")

# --- Wertung ---

func test_house_joker() -> void:
	var plain := _score([])
	assert_eq(_score([CharmWay.JOKER_MULT]), [plain[0], plain[1] + 20.0])
	assert_eq(_score([CharmWay.JOKER_CRIT]), [plain[0], plain[1] * 2.0])
	assert_eq(_score([Charm.LADYBUG, CharmWay.JOKER_CRIT])[1], (plain[1] + 4.0) * 2.0, "vor ihm verdoppelt")
	assert_eq(_score([CharmWay.JOKER_CRIT, Charm.LADYBUG])[1], plain[1] * 2.0 + 4.0, "hinter ihm nicht")

func test_free_drink() -> void:
	var plain := _score([])
	assert_eq(_score([CharmWay.DRINK_BIG], PAIR, [2, 2], {CharmEffects.CTX_LEVEL: 9}), [plain[0] + 200.0, plain[1]])
	assert_eq(_score([CharmWay.DRINK_LEVEL], PAIR, [2, 2], {CharmEffects.CTX_LEVEL: 9}), [plain[0] + 30.0 + 225.0, plain[1]])

func test_broadband() -> void:
	var plain := _score([])
	assert_eq(_score([CharmWay.BROADBAND_BASE]), [plain[0] + 50.0, plain[1]])
	assert_eq(_score([CharmWay.BROADBAND_MULT]), [plain[0] + 10.0, plain[1] + 8.0])

func test_rainbow_trout() -> void:
	var dice := [1, 2, 3, 4, 5, 6]
	var plain := _score([], LARGE, dice)
	assert_eq(_score([CharmWay.TROUT_MULT], LARGE, dice), [plain[0], plain[1] + 30.0])
	assert_eq(_score([CharmWay.TROUT_TRIGGER], LARGE, dice), [plain[0] + 21.0, plain[1] + 8.0], "jeder Würfel zählt ein zweites Mal")
	assert_eq(_score([CharmWay.TROUT_TRIGGER]), _score([]), "ohne Straße nichts")
	# Vollzähler: der sechste Würfel zählt mit, gehört aber nicht zur Straße.
	var with := _score([Charm.FULL_COUNTER, CharmWay.TROUT_TRIGGER], DiceScoring.SMALL_STRAIGHT, [1, 2, 3, 4, 5, 5])
	var without := _score([Charm.FULL_COUNTER], DiceScoring.SMALL_STRAIGHT, [1, 2, 3, 4, 5, 5])
	assert_eq(with[0] - without[0], 15.0)

func test_rabbits_foot() -> void:
	for n in range(1, 7):
		var dice := []
		dice.resize(n)
		dice.fill(6)
		var twice := 0
		var chain := 0
		for k in n:
			twice += MaterialEffects.face_trigger_count(6, _s([CharmWay.FOOT_TWICE]), 0, _s([]), {}, k)
			chain += MaterialEffects.face_trigger_count(6, _s([CharmWay.FOOT_CHAIN]), 0, _s([]), {}, k)
		assert_eq(twice, 3 * n)
		assert_eq(chain, 2 * n + n * (n - 1) / 2)
		assert_eq(signi(chain - twice), signi(n - 3), "bei drei Sechsen gleichauf")
	var plain := _score([], PAIR, [6, 6])
	assert_eq(_score([CharmWay.FOOT_TWICE], PAIR, [6, 6])[0], plain[0] + 24.0)
	assert_eq(_score([CharmWay.FOOT_CHAIN], PAIR, [6, 6])[0], plain[0] + 18.0)
	assert_eq(_score([CharmWay.FOOT_CHAIN]), _score([]), "ohne 6 nichts")

func test_gallows_humor() -> void:
	var plain := _score([])
	for fumbles in range(1, 9):
		var ctx := {CharmEffects.CTX_AFTER_FARKLE: true, CharmEffects.CTX_FARKLE_STACKS: fumbles}
		assert_eq(_score([CharmWay.GALLOWS_BIG], PAIR, [2, 2], ctx)[1], plain[1] * 8.0)
		assert_eq(_score([CharmWay.GALLOWS_GROW], PAIR, [2, 2], ctx)[1], plain[1] * (3.0 + fumbles))
	for way: String in CharmWay.of(Charm.GALLOWS_HUMOR):
		assert_eq(_score([way], PAIR, [2, 2], {CharmEffects.CTX_FARKLE_STACKS: 5}), plain, "nur nach einem Fumble")

func test_pendulum() -> void:
	var fast := _s([CharmWay.PENDULUM_FAST])
	var free := _s([CharmWay.PENDULUM_FREE])
	assert_eq(CharmEffects.swing(0, 6, {}, _s([Charm.PENDULUM])), 12)
	assert_eq(CharmEffects.swing(12, 6, {}, _s([Charm.PENDULUM])), 12)
	assert_eq(CharmEffects.swing(0, 4, {}, fast), 20)
	assert_eq(CharmEffects.swing(20, 6, {}, fast), 30, "bei 30 ist Schluß")
	assert_eq(CharmEffects.swing(100, 6, {}, free), 112, "ohne Grenze")
	assert_eq(CharmEffects.swing(100, 6, {}, _s([Charm.LADYBUG])), 12, "verkauft gilt wieder der alte Deckel")
	var plain := _score([])
	var ctx := {CharmEffects.CTX_PENDULUM: 100}
	assert_eq(_score([Charm.PENDULUM], PAIR, [2, 2], ctx)[1], plain[1] + 12.0)
	assert_eq(_score([CharmWay.PENDULUM_FAST], PAIR, [2, 2], ctx)[1], plain[1] + 30.0)
	assert_eq(_score([CharmWay.PENDULUM_FREE], PAIR, [2, 2], ctx)[1], plain[1] + 100.0)

func test_twin_ring() -> void:
	for spec: Array in [[[1, 2, 3, 4, 5, 6], 1, 1], [[2, 2, 1, 3, 4, 6], 2, 4], [[2, 2, 3, 3, 4, 6], 3, 9], [[2, 2, 3, 3, 4, 4], 4, 16],
			[[2, 2, 2, 3, 4, 6], 2, 1], [[2, 2, 2, 2, 4, 6], 3, 1], [[2, 2, 2, 3, 3, 6], 3, 4], [[2, 2, 2, 2, 2, 2], 4, 1], [[11, 31, 2, 3, 4, 6], 2, 4]]:
		var dice := _d(spec[0])
		assert_eq(CharmEffects.charm_crit_at(0, dice, _s([CharmWay.TWIN_WIDE])), float(spec[1]), "weit %s" % [spec[0]])
		assert_eq(CharmEffects.charm_crit_at(0, dice, _s([CharmWay.TWIN_SQUARE])), float(spec[2]), "hoch 2 %s" % [spec[0]])
		assert_gte(CharmEffects.charm_crit_at(0, dice, _s([CharmWay.TWIN_WIDE])), CharmEffects.charm_crit_at(0, dice, _s([Charm.TWIN_RING])))

func test_high_stacker() -> void:
	var plain := _score([], PAIR, [4, 4])
	assert_eq(_score([CharmWay.STACKER_MULT], PAIR, [4, 4])[1], plain[1] + 20.0)
	assert_eq(_score([CharmWay.STACKER_CRIT], PAIR, [4, 4])[1], plain[1] * 4.0)
	assert_eq(_score([CharmWay.STACKER_CRIT], PAIR, [1, 1])[1], _score([], PAIR, [1, 1])[1] * 2.0, "mindestens ×2")

func test_a_crit_from_an_upgrade_strikes_once_however_often_the_die_fires() -> void:
	var plain := _score([CharmWay.FOOT_TWICE], PAIR, [6, 6])
	assert_eq(_score([CharmWay.FOOT_TWICE, CharmWay.STACKER_CRIT], PAIR, [6, 6])[1], plain[1] * 6.0)
	assert_eq(_score([CharmWay.FOOT_TWICE, CharmWay.STACKER_CRIT, CharmWay.STACKER_CRIT], PAIR, [6, 6])[1], plain[1] * 36.0, "je Diskette einmal")

func test_blood_diamond() -> void:
	var ruby := DieMaterial.RUBY
	var bare := _score([], PAIR, [14, 14], {}, [ruby, ""])
	assert_eq(_score([Charm.BLOOD_DIAMOND], PAIR, [14, 14], {}, [ruby, ""])[1], bare[1] + 10.0)
	assert_eq(_score([CharmWay.DIAMOND_EYES], PAIR, [14, 14], {}, [ruby, ""])[1], bare[1] + 28.0)
	var three := [4, 4, 4]
	var reds := [ruby, ruby, ruby]
	var plain := _score([Charm.BLOOD_DIAMOND], DiceScoring.THREE_KIND, three, {}, reds)
	assert_eq(_score([CharmWay.DIAMOND_CRIT], DiceScoring.THREE_KIND, three, {}, reds)[1], plain[1] * 3.0)
	assert_eq(_score([CharmWay.DIAMOND_CRIT], DiceScoring.THREE_KIND, three, {}, [ruby, ruby, ""]),
		_score([Charm.BLOOD_DIAMOND], DiceScoring.THREE_KIND, three, {}, [ruby, ruby, ""]), "zwei Rubine reichen nicht")

func test_gold_rush() -> void:
	var income := func(id: String, basis: int, clean: bool) -> int:
		return CharmEffects.stage_end_income(basis, basis, _s([id]), 0, 0, clean)
	assert_eq(income.call(CharmWay.RUSH_ALWAYS, 100, false), 20)
	assert_eq(income.call(CharmWay.RUSH_ALWAYS, 900, true), 40)
	assert_eq(income.call(CharmWay.RUSH_FREE, 900, true), 180)
	assert_eq(income.call(CharmWay.RUSH_FREE, 900, false), 0)
	assert_eq(income.call(CharmWay.RUSH_FREE, -50, true), 0, "Schulden wachsen nicht")

func test_standby_light() -> void:
	var plain := _score([])
	for energy: int in [0, 3, 5, 10, 20]:
		var ctx := {DiceScoring.CTX_ENERGY: energy}
		assert_eq(_score([CharmWay.STANDBY_MULT], PAIR, [2, 2], ctx)[1], plain[1] + 4.0 * energy)
		assert_almost_eq(_score([CharmWay.STANDBY_CRIT], PAIR, [2, 2], ctx)[1], (plain[1] + energy) * maxf(1.0, energy / 5.0), 0.0001)

## Jede Richtung gegen ihren Grundcharm, in einer Hand, die ihn braucht, mit 4 Mult davor: nie schwächer.
func test_no_way_is_weaker_than_its_charm() -> void:
	var ruby := DieMaterial.RUBY
	var hands := [[PAIR, [2, 2], []], [PAIR, [6, 6], []], [LARGE, [1, 2, 3, 4, 5, 6], []], [DiceScoring.THREE_KIND, [6, 6, 6], [ruby, ruby, ruby]],
		[DiceScoring.THREE_PAIRS, [2, 2, 3, 3, 4, 4], []]]
	for fumbles in range(1, 7):
		var ctx := {CharmEffects.CTX_LEVEL: fumbles, CharmEffects.CTX_AFTER_FARKLE: true, CharmEffects.CTX_FARKLE_STACKS: fumbles,
			CharmEffects.CTX_PENDULUM: 5 * fumbles, DiceScoring.CTX_ENERGY: 3 * fumbles}
		for way: String in CharmWay.CATALOG:
			for hand: Array in hands:
				var mult: Array = [Charm.HOUSE_JOKER] if CharmWay.base_of(way) != Charm.HOUSE_JOKER else [CharmWay.BROADBAND_MULT]
				assert_gte(_points(mult + [way], hand[0], hand[1], ctx, hand[2]), _points(mult + [CharmWay.base_of(way)], hand[0], hand[1], ctx, hand[2]),
					"%s in %s" % [way, hand[0]])

## Alle 24 mit allen zugleich und doppelt: Vorschau, Wertung und Schrittliste bleiben eins (_score prüft es).
func test_every_way_scores_the_same_everywhere() -> void:
	var ctx := {CharmEffects.CTX_LEVEL: 7, CharmEffects.CTX_AFTER_FARKLE: true, CharmEffects.CTX_FARKLE_STACKS: 3, CharmEffects.CTX_PENDULUM: 40,
		DiceScoring.CTX_ENERGY: 12}
	var mats := [DieMaterial.RUBY, DieMaterial.BONE, DieMaterial.RUBY, DieMaterial.GLASS, DieMaterial.RUBY, DieMaterial.QUARTZ]
	for way: String in CharmWay.CATALOG:
		for charms: Array in [[way], [way, way], [Charm.METRONOME, way, CharmWay.FOOT_CHAIN, CharmWay.TROUT_TRIGGER]]:
			_score(charms, LARGE, [6, 1, 2, 3, 4, 5], ctx, mats)
			_score(charms, DiceScoring.SIX_KIND, [6, 6, 6, 6, 6, 6], ctx, mats)

## Die Auslösungen der Forelle gelten auch für das, was am Würfel bleibt: Wachstum und Geld.
func test_the_trout_triggers_reach_growth_and_money() -> void:
	var defs: Array[DieDefinition] = []
	var faces := _d([0, 0, 0, 0, 0, 0])
	for i in 6:
		var die := DieDefinition.standard()
		die.faces[0] = i + 1
		defs.append(die)
	var mats := _s([DieMaterial.BONE, DieMaterial.GOLD, "", "", "", ""])
	var charms := _s([CharmWay.TROUT_TRIGGER])
	var all := _d([0, 1, 2, 3, 4, 5])
	var built := ScoreBreakdown.build(LARGE, _d([1, 2, 3, 4, 5, 6]), charms, false, mats)
	var plan := MaterialEffects.plan_activation_money(defs, faces, mats, all, charms, 0, {}, all, false, 0, all, [], {}, 0, {}, LARGE)
	assert_eq(plan[1]["groups"].size(), 2, "das Gold zahlt zweimal")
	MaterialEffects.apply_take_effects(defs, faces, mats, all, charms, 0, {}, all, false, _d([]), 0, 0, [] as Array[DieDefinition], all, 0, [],
		{}, {}, LARGE)
	for step: Dictionary in built["die_steps"]:
		if step["slot"] == 0:
			assert_eq((step["die_triggers"] as Array).size(), 2)
			assert_eq(defs[0].faces[0], ((step["die_triggers"] as Array).back()["firings"] as Array).back()["value_after"])

# --- Der Lauf: Wirkungs-ids und Kauf ---

func _run(charms: Array) -> GameRun:
	var run := GameRun.new_run()
	run.money = 500
	for charm: Charm in charms:
		run.owned_charms.append(charm)
	return run

func test_effect_ids_travel_and_totems_copy_the_upgrade() -> void:
	var run := _run([Charm.with_way(CharmWay.JOKER_CRIT), Charm.parrot_totem()])
	assert_eq(run.charm_ids(), _s([CharmWay.JOKER_CRIT, CharmWay.JOKER_CRIT]))
	assert_eq(run.owned_charm_ids(), _s([Charm.HOUSE_JOKER, Charm.PARROT_TOTEM]), "Besitz bleibt der Charm")
	run = _run([Charm.echo_totem(), Charm.with_way(CharmWay.TWIN_WIDE)])
	assert_eq(run.charm_ids(), _s([CharmWay.TWIN_WIDE, CharmWay.TWIN_WIDE]))

func test_the_purchase_replaces_the_disk_in_place() -> void:
	var run := _run([Charm.ladybug(), Charm.house_joker(), Charm.free_drink()])
	run.projectors = 3
	assert_true(run.charms_full())
	run.owned_charms[1].sell_value = 4
	run.owned_charms[1].spent_charges = 2
	var changes := [0]
	run.charms_changed.connect(func() -> void: changes[0] += 1)
	var offer := Charm.with_way(CharmWay.JOKER_MULT)
	assert_eq(run.way_target(offer), 1)
	assert_true(run.install_way(offer, 40), "auch am vollen Dock")
	assert_same(run.owned_charms[1], offer)
	assert_eq(run.owned_charms.size(), 3)
	assert_eq(run.money, 460)
	assert_eq(run.charm_sell_value(1), 24, "die Hälfte von beidem")
	assert_eq(offer.spent_charges, 2)
	assert_eq(changes[0], 1)
	assert_eq(run.ways_bought, _s([CharmWay.JOKER_MULT]))

func test_one_disk_takes_one_way() -> void:
	var run := _run([Charm.house_joker()])
	assert_true(run.install_way(Charm.with_way(CharmWay.JOKER_MULT), 40))
	var sister := Charm.with_way(CharmWay.JOKER_CRIT)
	assert_eq(run.way_target(sister), -1)
	assert_false(run.install_way(sister, 80))
	assert_eq(run.money, 460, "nichts gebucht")
	run.sell_charm(0)
	assert_eq(run.way_target(sister), -1, "ohne Charm gilt kein Angebot")
	run.owned_charms.append(Charm.house_joker())
	assert_eq(run.way_target(sister), 0, "neu gekauft ist er leer, beide Richtungen sind offen")

func test_too_little_money_books_nothing() -> void:
	var run := _run([Charm.house_joker()])
	run.money = 39
	assert_false(run.install_way(Charm.with_way(CharmWay.JOKER_MULT), 40))
	assert_eq(run.money, 39)
	assert_eq(run.owned_charms[0].way, "")
	assert_true(run.ways_bought.is_empty())

func test_the_swap_counts_the_upgrade() -> void:
	var run := _run([Charm.house_joker()])
	run.projectors = 1
	run.install_way(Charm.with_way(CharmWay.JOKER_MULT), 40)
	var worth := run.charm_sell_value(0)
	assert_eq(run.charm_swap_cost(0, 50), 50 - worth)
	assert_gt(worth, 20)

## Wer im Kern nach einem dieser zwölf Charms fragt, muß auch seine Richtungen kennen.
func test_every_question_for_the_charm_knows_its_ways() -> void:
	var consts := Charm.new().get_script().get_script_constant_map() as Dictionary
	var ways := (CharmWay as Script).get_script_constant_map()
	var names := {}
	for key: String in consts:
		if consts[key] is String and CharmWay.has(consts[key]):
			names[consts[key]] = key
	assert_eq(names.size(), 12)
	var source := ""
	for file in ["charm_effects", "material_effects", "round_engine"]:
		source += FileAccess.get_file_as_string("res://scripts/core/%s.gd" % file)
	for key: String in ways:
		if ways[key] is String and CharmWay.CATALOG.has(ways[key]):
			assert_true(source.contains("CharmWay." + key) , "%s wirkt nirgends" % key)
