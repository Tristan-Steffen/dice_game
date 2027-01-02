extends GutTest
## Steckplätze und Module der Pyramide: jede Wirkung, die feste Reihenfolge der Schritte,
## die Spiegelgleichheit von Wertung, Schrittliste und Nehmen-Effekten und die
## GameRun-Wege (Einbau, Umstecken, Kauf, Schwarzmarkt, Zählwerk).

const Pyramid := preload("res://test/pyramid_fixture.gd")
const PAIR := DiceScoring.TWO_KIND
const THREE_PAIRS := DiceScoring.THREE_PAIRS
const TWO_PAIR := DiceScoring.TWO_PAIR
## Die unterste Ebene (vier Plätze) und die darüber (drei).
const ROW := 4
const UPPER := 3
## Trifft drei Plätze: die Drei Zweierpäsche, Zwei Paare und das Paar. Kopf 5, Schluß 3.
const TRIO := [5, 5, 4, 4, 3, 3]
const TRIO_EYES := 24

var run: GameRun

func before_each() -> void:
	run = GameRun.new_run()

func _d(values: Array) -> Array[int]:
	var typed: Array[int] = []
	typed.assign(values)
	return typed

func _m(values: Array) -> Array[String]:
	var typed: Array[String] = []
	typed.assign(values)
	return typed

func _ids(values: Array) -> Array[String]:
	return _m(values)

## Ein Zählwerk, das schon Mult gesammelt hat: 1 + grown.
func _counter(grown: int) -> ComboPart:
	var part := ComboPart.counter_part()
	part.counter = grown
	return part

func _at(part: ComboPart, level: int) -> ComboPart:
	part.level = level
	return part

## Jeden Platz mit einem Modul ohne Stufen belegen: kein freier Platz, kein Zwilling.
func _fill_board() -> void:
	for row in ComboRows.ROWS:
		var sockets: Array = []
		for slot in run.socket_count(row):
			sockets.append(ComboPart.amplifier_tube())
		run.combo_parts[row] = sockets

## Paar Fünfer, nur die zwei Würfel, ein Modul am Paar.
func _score(part: ComboPart, ctx: Dictionary = {}) -> float:
	return _score_at(PAIR, [5, 5], {PAIR: part}, ctx)

func _score_at(key: String, dice: Array, by_key: Dictionary, ctx: Dictionary = {}) -> float:
	return DiceScoring.score_category(key, _d(dice), _ids([]), false, _blank(dice.size()), Pyramid.layout(by_key), ctx)

func _blank(count: int) -> Array[String]:
	return _m(range(count).map(func(_i: int) -> String: return ""))

## Was eine Hand ohne Module zahlte, mit Zuschlägen auf Basis und Mult.
func _pays(key: String, eyes: int, base_add := 0.0, mult_add := 0.0) -> float:
	var own := DiceScoring.light_values({}, key)
	return ceilf((own.x + eyes + base_add) * (own.y + mult_add))

# --- Katalog -------------------------------------------------------------------

func test_the_catalog_has_sixteen_parts_with_unique_ids():
	var ids: Array[String] = []
	for part in ComboPart.all():
		assert_false(ids.has(part.id), "doppelte id %s" % part.id)
		ids.append(part.id)
		assert_ne(part.display_name, "")
		assert_true(ComboPart.RARITY_WEIGHTS.has(part.rarity))
	assert_eq(ids.size(), 16)
	assert_null(ComboPart.make("error_memory"), "der Fehlerspeicher ist gestorben")
	for id in ["expansion_board", "resistor", "capacitor", "coil", "blocking_diode", "cross_bridge", "down_bridge", "bridge"]:
		assert_null(ComboPart.make(id), "%s ist gestorben" % id)

func test_only_the_multiplying_and_legendary_parts_are_secret():
	var secret: Array[String] = []
	for part in ComboPart.pool(true):
		secret.append(part.id)
	secret.sort()
	var expected: Array[String] = [ComboPart.AMPLIFIER_TUBE, ComboPart.COUPLING,
		ComboPart.HIGH_VOLTAGE_TUBE, ComboPart.PARALLEL_CIRCUIT,
		ComboPart.RESONATOR, ComboPart.AFTERBURNER]
	expected.sort()
	assert_eq(secret, expected)

func test_a_shop_roll_never_yields_a_secret_part():
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for i in 60:
		assert_false(ComboPart.roll_shop(rng).secret)

func test_instantiate_gives_an_own_counter():
	var a := ComboPart.counter_part()
	var b := a.instantiate()
	b.counter = 4
	assert_eq(a.counter, 0, "die Kopie trägt ihren eigenen Stand")

# --- Wirkungen je Teil -----------------------------------------------------------

func test_plain_pair_baseline():
	assert_eq(_score(null), _pays(PAIR, 10))

func test_counter_reads_its_growth():
	assert_eq(_score(_counter(0)), _pays(PAIR, 10, 0, 1))
	assert_eq(_score(_counter(2)), _pays(PAIR, 10, 0, 3))

func test_relay_and_output_stage_retrigger_head_and_tail():
	assert_eq(_score(ComboPart.relay()), _pays(PAIR, 15), "der Kopf löst einmal mehr aus")
	assert_eq(_score(ComboPart.output_stage()), _pays(PAIR, 15), "der Schluss ebenso")

func test_two_relays_stack():
	assert_eq(_score_at(THREE_PAIRS, TRIO, {TWO_PAIR: ComboPart.relay(), PAIR: ComboPart.relay()}), _pays(THREE_PAIRS, TRIO_EYES + 10))

func test_relay_counts_on_the_die_axis():
	var chip: Array = [ComboPart.relay()]
	assert_eq(MaterialEffects.die_trigger_count(0, _ids([]), -1, _ids([]), false, 0, 2, -1,
		true, chip, 0, 1), 2)
	assert_eq(MaterialEffects.die_trigger_count(1, _ids([]), -1, _ids([]), false, 0, 2, -1,
		true, chip, 0, 1), 1, "nur der Kopf")

func test_solder_joint_and_series_resistor_fire_per_firing():
	assert_eq(_score(ComboPart.solder_joint()), _pays(PAIR, 10, 0, 2))
	assert_eq(_score(ComboPart.series_resistor()), _pays(PAIR, 10, 8))

func test_die_parts_skip_dice_outside_the_combination():
	# Paar Fünfer mit einer losen 2: der Vollzähler zählt sie, die Kombination nicht.
	var ids := _ids([Charm.FULL_COUNTER])
	var plain := DiceScoring.score_category(PAIR, _d([5, 5, 2]), ids, false, _blank(3), {})
	var with_part := DiceScoring.score_category(PAIR, _d([5, 5, 2]), ids, false, _blank(3),
		Pyramid.layout({PAIR: ComboPart.series_resistor()}))
	assert_eq(plain, _pays(PAIR, 12))
	assert_eq(with_part, _pays(PAIR, 12, 8), "nur die zwei Kombinationswürfel bekommen +4")

func test_crit_tubes_multiply():
	var plain := _pays(PAIR, 10)
	assert_eq(_score(ComboPart.amplifier_tube()), plain * 1.5)
	assert_eq(_score(ComboPart.high_voltage_tube()), plain * 3)
	assert_eq(_score_at(THREE_PAIRS, TRIO, {TWO_PAIR: ComboPart.amplifier_tube(), PAIR: ComboPart.high_voltage_tube()}),
		ceilf(_pays(THREE_PAIRS, TRIO_EYES) * 4.5))

func test_coupling_counts_every_part_below_it_twice():
	var pays := func(part: ComboPart) -> float: return _score_at(THREE_PAIRS, TRIO, {THREE_PAIRS: ComboPart.coupling(), PAIR: part})
	assert_eq(pays.call(null), _pays(THREE_PAIRS, TRIO_EYES), "allein nichts")
	assert_eq(pays.call(_counter(2)), _pays(THREE_PAIRS, TRIO_EYES, 0, 6), "+3 Mult zweimal")
	assert_eq(pays.call(ComboPart.high_voltage_tube()), _pays(THREE_PAIRS, TRIO_EYES) * 9, "zwei Schläge ×3")
	assert_eq(pays.call(ComboPart.relay()), _pays(THREE_PAIRS, TRIO_EYES + 10), "der Kopf zündet zweimal mehr")
	var layout := Pyramid.layout({THREE_PAIRS: ComboPart.coupling(), PAIR: _counter(0)})
	var steps := ComboPartEffects.combo_steps(ComboPartEffects.lit_sockets(layout, THREE_PAIRS))
	assert_eq(steps.size(), 2, "je Zählung ein Schritt")
	assert_eq(Vector2i(steps[1]["row"], steps[1]["slot"]), ComboRows.home_of(PAIR))

func test_coupling_reaches_neither_up_nor_sideways():
	assert_eq(_score_at(THREE_PAIRS, TRIO, {THREE_PAIRS: _counter(2), PAIR: ComboPart.coupling()}), _pays(THREE_PAIRS, TRIO_EYES, 0, 3))
	assert_eq(_score_at(THREE_PAIRS, TRIO, {TWO_PAIR: _counter(2), PAIR: ComboPart.coupling()}), _pays(THREE_PAIRS, TRIO_EYES, 0, 3))

func test_coupling_doubles_money_and_growth():
	var counter := ComboPart.counter_part()
	run.combo_parts = Pyramid.layout({THREE_PAIRS: ComboPart.coupling(), TWO_PAIR: ComboPart.coin_validator(), PAIR: counter})
	run.money = 0
	assert_eq(run.book_combo_scored(THREE_PAIRS), 2 * ComboPart.COIN_VALIDATOR_MONEY[0])
	assert_eq(counter.counter, 2 * ComboPart.COUNTER_GROWTH[0], "das Zählwerk ebenso")

func test_coin_validator_pays_when_booked():
	assert_eq(_score(ComboPart.coin_validator()), _pays(PAIR, 10), "die Wertung bleibt unberührt")
	for level in [1, 2, 3, 4, 5]:
		run.combo_parts = Pyramid.layout({PAIR: _at(ComboPart.coin_validator(), level)})
		run.money = 0
		var paid: int = ComboPart.COIN_VALIDATOR_MONEY[level - 1]
		assert_eq(run.book_combo_scored(PAIR), paid)
		assert_eq(run.money, paid)

func test_the_counter_grows_with_every_light_that_hits_it():
	for level in [1, 2, 3, 4, 5]:
		var part := _at(ComboPart.counter_part(), level)
		var step: int = ComboPart.COUNTER_GROWTH[level - 1]
		run.combo_parts = Pyramid.layout({PAIR: part})
		run.book_combo_scored(PAIR)
		assert_eq(part.counter, step)
		run.book_combo_scored(THREE_PAIRS)
		assert_eq(part.counter, 2 * step, "auch das Licht von oben zählt")
		run.book_combo_scored(DiceScoring.FULL_HOUSE)
		assert_eq(part.counter, 2 * step, "das eines Full House trifft ihn nicht")

# --- Reihenfolge und Spiegel -----------------------------------------------------

func test_each_combo_part_is_its_own_step_in_falling_order():
	var by_key := {THREE_PAIRS: _counter(2), TWO_PAIR: ComboPart.series_terminal(), PAIR: _counter(1)}
	var bd := ScoreBreakdown.build(THREE_PAIRS, _d(TRIO), _ids([]), false, _blank(6), Pyramid.layout(by_key))
	var steps: Array = bd["part_steps"]
	assert_eq(steps.size(), 3)
	assert_eq(String(steps[0]["part_id"]), ComboPart.COUNTER)
	assert_eq(steps.map(func(step: Dictionary) -> Vector2i: return Vector2i(step["row"], step["slot"])),
		by_key.keys().map(ComboRows.home_of))
	var own := DiceScoring.light_values({}, THREE_PAIRS)
	assert_eq(int(steps[2]["base_after"]), own.x)
	assert_almost_eq(float(steps[2]["mult_after"]), own.y + 3.0 + 3 * ComboPart.SERIES_TERMINAL_MULT[0] + 2.0, 0.0001)

func test_each_crit_part_strikes_alone():
	var bd := ScoreBreakdown.build(THREE_PAIRS, _d(TRIO), _ids([]), false, _blank(6),
		Pyramid.layout({TWO_PAIR: ComboPart.amplifier_tube(), PAIR: ComboPart.amplifier_tube()}))
	assert_eq((bd["part_crit_steps"] as Array).map(func(step: Dictionary) -> int: return step["slot"]),
		[ComboRows.home_of(TWO_PAIR).y, ComboRows.home_of(PAIR).y], "zwei Röhren, zwei Schläge")

func test_die_parts_name_their_plates_in_the_firing():
	var bd := ScoreBreakdown.build(THREE_PAIRS, _d(TRIO), _ids([]), false, _blank(6),
		Pyramid.layout({THREE_PAIRS: ComboPart.coupling(), TWO_PAIR: ComboPart.counter_part(), PAIR: ComboPart.solder_joint()}))
	var firing: Dictionary = bd["die_steps"][0]["die_triggers"][0]["firings"][0]
	var plate := ComboRows.ORDER.find(PAIR)
	assert_eq(firing["part_slots"], [plate, plate], "gekoppelt zweimal")
	assert_eq(float(firing["charm_mult_add"]), 2.0)

## Alle Paare von Modulen in jeder Stufe: Schrittliste und Wertung enden gleich, auch mit losem Würfel.
func test_breakdown_totals_match_scoring_with_parts():
	var bad: Array[String] = []
	for level in [1, 2, 3, 4, 5]:
		for a in ComboPart.all():
			for b in ComboPart.all():
				for part in [a, b]:
					if part.has_levels():
						part.level = level
				var layout := Pyramid.layout({DiceScoring.FOUR_KIND_AND_PAIR: a, DiceScoring.THREE_KIND: b, DiceScoring.FOUR_KIND: ComboPart.relay(),
					PAIR: _at(ComboPart.solder_joint(), 2), TWO_PAIR: _counter(2)})
				var ctx := {DiceScoring.CTX_FIRST_HAND: true, DiceScoring.CTX_ENERGY: 5,
					DiceScoring.CTX_SHUNTED: ComboPartEffects.shunted_keys(layout)}
				for key: String in [DiceScoring.FOUR_KIND_AND_PAIR, PAIR]:
					var dice := _d([5, 5, 5, 5, 2, 2])
					var mats := _blank(6)
					var bd := ScoreBreakdown.build(key, dice, _ids([]), false, mats, layout, ctx)
					if int(bd["merge_total"]) != DiceScoring.score_category(key, dice, _ids([]), false, mats, layout, ctx):
						bad.append("%s: %s + %s" % [key, a.display_name, b.display_name])
	assert_eq(bad, [] as Array[String])

func test_trigger_counts_match_between_scoring_and_take():
	# Knochen wächst je Zündung: die Def muss genau dort landen, wo die Schrittliste endet.
	for part: ComboPart in [ComboPart.relay(), ComboPart.output_stage(), _at(ComboPart.relay(), 3), _at(ComboPart.output_stage(), 2)]:
		var defs: Array[DieDefinition] = [DieDefinition.standard(), DieDefinition.standard()]
		defs[0].faces[0] = 5
		defs[1].faces[0] = 5
		defs[0].set_face_material(0, DieMaterial.BONE)
		defs[1].set_face_material(0, DieMaterial.BONE)
		var mats := _m([DieMaterial.BONE, DieMaterial.BONE])
		var bd := ScoreBreakdown.build(PAIR, _d([5, 5]), _ids([]), false, mats, Pyramid.layout({PAIR: part}))
		var order: Array[int] = []
		order.assign(bd["eye_slots"])
		MaterialEffects.apply_take_effects(defs, _d([0, 0]), mats, _d([0, 1]), _ids([]), -1, {},
			order, false, [] as Array[int], 0, 0, [] as Array[DieDefinition], _d([0, 1]), 0, [part])
		for step: Dictionary in bd["die_steps"]:
			var slot: int = step["slot"]
			var groups: Array = step["die_triggers"]
			var last_group: Dictionary = groups[groups.size() - 1]
			var firings: Array = last_group["firings"]
			assert_eq(defs[slot].faces[0], int(firings[firings.size() - 1]["value_after"]),
				"Slot %d: Wertung und Def zählen gleich oft" % slot)

# --- Einbau, Umstecken, Kauf ------------------------------------------------------

func test_install_puts_the_pending_part_into_the_socket():
	run.stash_part(ComboPart.starter())
	assert_true(run.install_pending_part(ROW, 1))
	assert_eq((run.parts_of(ROW)[1] as ComboPart).id, ComboPart.STARTER)
	assert_true(run.pending_parts.is_empty())
	assert_false(run.install_pending_part(ROW, 0), "nichts mehr wartend")

func test_install_on_an_occupied_socket_swaps():
	run.stash_part(ComboPart.starter())
	run.install_pending_part(ROW, 0)
	run.stash_part(ComboPart.coin_validator())
	assert_true(run.install_pending_part(ROW, 0))
	assert_eq((run.parts_of(ROW)[0] as ComboPart).id, ComboPart.COIN_VALIDATOR)
	assert_eq(run.pending_parts.size(), 1, "der Anlasser ist der nächste Einbau")
	assert_eq(run.pending_parts[0].id, ComboPart.STARTER)

func test_install_refuses_a_missing_socket():
	run.stash_part(ComboPart.starter())
	assert_false(run.install_pending_part(ROW, 4), "die unterste Ebene hat vier Plätze")
	assert_false(run.install_pending_part(0, 1), "die Spitze einen")
	assert_false(run.install_pending_part(-1, 0))
	assert_false(run.install_pending_part(ComboRows.ROWS, 0))
	assert_true(run.install_pending_part(0, 0))

func test_move_swaps_between_levels():
	run.combo_parts[UPPER] = [ComboPart.starter(), null, null]
	run.combo_parts[ROW] = [ComboPart.relay(), null]
	assert_true(run.move_part(UPPER, 0, ROW, 0))
	assert_eq((run.parts_of(UPPER)[0] as ComboPart).id, ComboPart.RELAY)
	assert_eq((run.parts_of(ROW)[0] as ComboPart).id, ComboPart.STARTER)
	assert_true(run.move_part(UPPER, 0, UPPER, 2), "innerhalb einer Ebene")
	assert_null(run.parts_of(UPPER)[0])
	assert_eq((run.parts_of(UPPER)[2] as ComboPart).id, ComboPart.RELAY)

func test_move_respects_the_edit_window():
	run.combo_parts[ROW] = [ComboPart.starter(), null]
	assert_false(run.move_part(ROW, 0, ROW, 1, false), "Fenster zu - nichts bewegt sich")
	assert_false(run.move_part(ROW, 1, ROW, 0), "ein leerer Platz hat nichts umzustecken")

func test_a_longer_layout_closes_up():
	run.combo_parts[ROW] = [ComboPart.starter(), null, null, null, null, ComboPart.relay()]
	var fitted := run.parts_of(ROW)
	assert_eq(fitted.size(), 4, "eine längere Belegung rückt zusammen")
	assert_eq(ComboPartEffects.part_count(fitted), 2, "nichts geht verloren, solange Platz ist")

func test_can_place_counts_the_waiting_parts():
	_fill_board()
	run.combo_parts[ROW][1] = null
	assert_eq(run.free_socket_count(), 1)
	assert_true(run.can_place(ComboPart.relay()))
	run.stash_part(ComboPart.amplifier_tube())
	assert_false(run.can_place(ComboPart.relay()), "der wartende belegt den letzten Platz schon")

func test_a_swap_requeues_the_displaced_part():
	run.combo_parts[ROW] = [ComboPart.starter(), null]
	run.stash_part(ComboPart.coin_validator())
	assert_true(run.install_pending_part(ROW, 0))
	assert_eq(run.pending_parts.size(), 1, "das alte Teil wird der nächste Einbau")
	assert_eq(run.pending_parts[0].id, ComboPart.STARTER)

func test_a_pack_module_replaces_and_the_displaced_is_lost():
	_fill_board()
	run.combo_parts[ROW][1] = ComboPart.starter()
	assert_eq(run.free_socket_count(), 0)
	run.stash_part(ComboPart.coin_validator(), true)
	assert_true(run.install_loses_displaced(), "ein Modul aus dem Paket verdrängt")
	assert_true(run.can_install_pending(true), "ohne freien Platz geht es im Bearbeitungs-Fenster")
	assert_eq(run.install_displaces(ROW, 1).id, ComboPart.STARTER, "der Hinweis kennt das Opfer")
	assert_true(run.install_pending_part(ROW, 1))
	assert_eq(run.parts_of(ROW)[1].id, ComboPart.COIN_VALIDATOR)
	assert_true(run.pending_parts.is_empty(), "das verdrängte ist verloren, nicht zurück in der Schlange")
	assert_false(run.parts_of(ROW)[1].from_pack, "eingebaut ist es ein gewöhnliches Modul")

func test_install_by_index_takes_any_waiting_module():
	run.stash_part(ComboPart.starter(), true)
	run.stash_part(ComboPart.coin_validator(), true)
	run.stash_part(ComboPart.relay(), true)
	var heard := [0]
	run.pending_parts_changed.connect(func() -> void: heard[0] += 1)
	assert_true(run.install_pending_part_at(1, UPPER, 2))
	assert_eq(run.parts_of(UPPER)[2].id, ComboPart.COIN_VALIDATOR, "das gewählte, nicht das erste")
	assert_eq(run.pending_parts.size(), 2)
	assert_eq(run.pending_parts[0].id, ComboPart.STARTER)
	assert_eq(run.pending_parts[1].id, ComboPart.RELAY)
	assert_eq(heard[0], 1)
	assert_false(run.install_pending_part_at(5, ROW, 0), "kein solches Modul")
	assert_false(run.install_pending_part_at(-1, ROW, 0))
	assert_eq(run.pending_parts.size(), 2, "nichts gebucht")

func test_install_hints_take_the_pending_index():
	run.combo_parts[ROW] = [ComboPart.starter(), null]
	run.stash_part(ComboPart.coin_validator())
	run.stash_part(ComboPart.relay(), true)
	assert_false(run.install_loses_displaced(), "Index 0: ein Wett-Modul tauscht")
	assert_true(run.install_loses_displaced(1), "Index 1: das Paket-Modul verdrängt")
	assert_false(run.install_loses_displaced(2))
	assert_eq(run.install_displaces(ROW, 0, 1).id, ComboPart.STARTER)
	assert_null(run.install_displaces(ROW, 0, 2), "kein solches Modul")
	assert_true(run.install_pending_part_at(1, ROW, 0))
	assert_eq(run.pending_parts.size(), 1, "das verdrängte ist verloren")
	assert_eq(run.pending_parts[0].id, ComboPart.COIN_VALIDATOR)

func test_discard_only_drops_pack_modules():
	run.stash_part(ComboPart.coin_validator())
	run.stash_part(ComboPart.relay(), true)
	var heard := [0]
	run.pending_parts_changed.connect(func() -> void: heard[0] += 1)
	assert_false(run.discard_pending_part(0), "ein Wett-Modul bleibt")
	assert_false(run.discard_pending_part(2))
	assert_eq(heard[0], 0)
	assert_true(run.discard_pending_part(1))
	assert_eq(run.pending_parts.size(), 1)
	assert_eq(run.pending_parts[0].id, ComboPart.COIN_VALIDATOR)
	assert_eq(heard[0], 1)

# --- Schwarzmarkt ---------------------------------------------------------------

func test_the_secret_part_offer_is_secret_only_and_priced_in_energy():
	for i in 20:
		var offer := run._secret_part_offer()
		var part: ComboPart = offer[GameRun.OFFER_ITEM]
		assert_true(part.secret)
		assert_eq(int(offer[GameRun.OFFER_PRICE]), GameRun.secret_energy_price(part.price))

func test_buying_a_secret_part_stashes_it():
	run.secret_stock = [run._secret_part_offer()]
	run.energy = 20
	assert_true(run.buy_secret_offer(0))
	assert_eq(run.pending_parts.size(), 1)
	assert_true(run.pending_parts[0].secret)

func test_a_full_board_sells_a_secret_part_only_in_the_edit_window():
	_fill_board()
	run.energy = run.energy_cap()
	run.secret_stock = [{GameRun.OFFER_KIND: GameRun.KIND_PART, GameRun.OFFER_ITEM: ComboPart.resonator(),
		GameRun.OFFER_PRICE: 5, GameRun.OFFER_SOLD: false}]
	var energy := run.energy
	assert_true(run.secret_part_blocked(run.secret_stock[0]))
	assert_false(run.buy_secret_offer(0))
	assert_eq(run.energy, energy, "nichts gebucht")
	assert_true(run.buy_secret_offer(0, true))
	assert_true(run.install_loses_displaced(), "sein Einbau verdrängt")
	assert_true(run.install_pending_part(ROW, 0))
	assert_eq(run.parts_of(ROW)[0].id, ComboPart.RESONATOR)
	assert_true(run.pending_parts.is_empty(), "das verdrängte ist verloren")
	assert_false(run.parts_of(ROW)[0].from_secret_full)

func test_with_a_free_socket_a_secret_part_loses_nothing():
	run.combo_parts[ROW] = [ComboPart.starter(), null]
	run.energy = run.energy_cap()
	run.secret_stock = [{GameRun.OFFER_KIND: GameRun.KIND_PART, GameRun.OFFER_ITEM: ComboPart.resonator(),
		GameRun.OFFER_PRICE: 5, GameRun.OFFER_SOLD: false}]
	assert_true(run.buy_secret_offer(0, true))
	assert_false(run.install_loses_displaced())
	assert_true(run.install_pending_part(ROW, 0))
	assert_eq(run.pending_parts[0].id, ComboPart.STARTER, "das alte wird der nächste Einbau")
