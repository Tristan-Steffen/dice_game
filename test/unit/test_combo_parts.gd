extends GutTest
## Steckplätze und Module: jede Wirkung, die feste Reihenfolge der Schritte,
## die Spiegelgleichheit von Wertung, Schrittliste und Nehmen-Effekten und die
## GameRun-Wege (Einbau, Umstecken, Kauf, Schwarzmarkt, Zählwerk).

const PAIR := DiceScoring.TWO_KIND
## Die Reihe des Paars (zwei Plätze) und die darüber.
const ROW := 3
const UPPER := 2

var run: GameRun

func before_each() -> void:
	run = GameRun.new_run()
	run.active_clauses.clear()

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

## Paar Fünfer, nur die zwei Würfel: Grundwert (10 + 10 Augen) × 2 = 40.
func _score(parts: Array, ctx: Dictionary = {}) -> int:
	return DiceScoring.score_category(PAIR, _d([5, 5]), _ids([]), false, _m(["", ""]),
		{ROW: parts}, ctx)

func _breakdown(parts: Dictionary, ctx: Dictionary = {}) -> Dictionary:
	return ScoreBreakdown.build(PAIR, _d([5, 5]), _ids([]), false, _m(["", ""]), parts, ctx)

# --- Katalog -------------------------------------------------------------------

func test_the_catalog_has_seventeen_parts_with_unique_ids():
	var ids: Array[String] = []
	for part in ComboPart.all():
		assert_false(ids.has(part.id), "doppelte id %s" % part.id)
		ids.append(part.id)
		assert_ne(part.display_name, "")
		assert_true(ComboPart.RARITY_WEIGHTS.has(part.rarity))
	assert_eq(ids.size(), 17)
	assert_null(ComboPart.make("error_memory"), "der Fehlerspeicher ist gestorben")
	for id in ["expansion_board", "resistor", "capacitor", "coil", "blocking_diode", "cross_bridge", "down_bridge"]:
		assert_null(ComboPart.make(id), "%s ist gestorben" % id)

func test_only_the_multiplying_and_legendary_parts_are_secret():
	var secret: Array[String] = []
	for part in ComboPart.pool(true):
		secret.append(part.id)
	secret.sort()
	var expected: Array[String] = [ComboPart.AMPLIFIER_TUBE, ComboPart.COUPLING,
		ComboPart.HIGH_VOLTAGE_TUBE, ComboPart.PARALLEL_CIRCUIT,
		ComboPart.RESONATOR, ComboPart.BRIDGE, ComboPart.AFTERBURNER]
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
	assert_eq(_score([]), 40)

func test_counter_reads_its_growth():
	var counter := ComboPart.counter_part()
	assert_eq(_score([counter]), 20 * 3)
	counter.counter = 2
	assert_eq(_score([counter]), 20 * 5)

func test_relay_and_output_stage_retrigger_head_and_tail():
	assert_eq(_score([ComboPart.relay()]), (10 + 15) * 2, "der Kopf löst einmal mehr aus")
	assert_eq(_score([ComboPart.output_stage()]), (10 + 15) * 2, "der Schluss ebenso")

func test_two_relays_stack():
	assert_eq(_score([ComboPart.relay(), ComboPart.relay()]), (10 + 20) * 2)

func test_relay_counts_on_the_die_axis():
	var chip: Array = [ComboPart.relay()]
	assert_eq(MaterialEffects.die_trigger_count(0, _ids([]), -1, _ids([]), false, 0, 2, -1,
		false, true, chip, 0, 1), 2)
	assert_eq(MaterialEffects.die_trigger_count(1, _ids([]), -1, _ids([]), false, 0, 2, -1,
		false, true, chip, 0, 1), 1, "nur der Kopf")

func test_solder_joint_and_series_resistor_fire_per_firing():
	assert_eq(_score([ComboPart.solder_joint()]), 20 * 4)
	assert_eq(_score([ComboPart.series_resistor()]), 28 * 2)

func test_die_parts_skip_dice_outside_the_combination():
	# Paar Fünfer mit einer losen 2: der Vollzähler zählt sie, die Kombination nicht.
	var ids := _ids([Charm.FULL_COUNTER])
	var plain := DiceScoring.score_category(PAIR, _d([5, 5, 2]), ids, false, _m(["", "", ""]), {})
	var with_part := DiceScoring.score_category(PAIR, _d([5, 5, 2]), ids, false, _m(["", "", ""]),
		{ROW: [ComboPart.series_resistor()]})
	assert_eq(plain, (10 + 12) * 2)
	assert_eq(with_part, (10 + 12 + 8) * 2, "nur die zwei Kombinationswürfel bekommen +4")

func test_crit_tubes_multiply():
	assert_eq(_score([ComboPart.amplifier_tube()]), 60)
	assert_eq(_score([ComboPart.high_voltage_tube()]), 120)
	assert_eq(_score([ComboPart.amplifier_tube(), ComboPart.high_voltage_tube()]), 180)

func test_coupling_counts_every_other_part_of_its_row_once_more():
	assert_eq(_score([ComboPart.coupling()]), 40, "allein nichts")
	assert_eq(_score([ComboPart.coupling(), _counter(2)]), 20 * 8, "+3 Mult zweimal")
	assert_eq(_score([ComboPart.coupling(), ComboPart.high_voltage_tube()]), 40 * 9, "zwei Schläge ×3")
	assert_eq(_score([ComboPart.coupling(), ComboPart.relay()]), (10 + 20) * 2, "der Kopf zündet zweimal mehr")
	var steps := ComboPartEffects.combo_steps({ROW: [ComboPart.coupling(), _counter(0)]}, ROW)
	assert_eq(steps.size(), 2, "je Zählung ein Schritt")
	assert_eq(int(steps[1]["slot"]), 1)

func test_only_one_coupling_counts_per_row():
	var layout := {UPPER: [ComboPart.coupling(), ComboPart.coupling(), _counter(0)]}
	assert_eq(ComboPartEffects.combo_steps(layout, UPPER).size(), 2, "zwei Kopplungen zählen wie eine")
	assert_eq(ComboPartEffects.weight(layout[UPPER], layout[UPPER][0]), 1, "eine Kopplung verstärkt keine andere")

func test_coupling_stays_in_its_own_row():
	var layout := {UPPER: [_counter(2), null, null], ROW: [ComboPart.coupling(), null]}
	assert_eq(DiceScoring.score_category(PAIR, _d([5, 5]), _ids([]), false, _m(["", ""]), layout), 40)

func test_coupling_doubles_money_and_growth():
	var counter := ComboPart.counter_part()
	run.combo_parts[UPPER] = [ComboPart.coupling(), ComboPart.coin_validator(), counter]
	run.money = 0
	assert_eq(run.book_combo_scored(DiceScoring.FULL_HOUSE), 2 * 2)
	assert_eq(counter.counter, 2, "das Zählwerk wächst zweimal")

func test_coin_validator_pays_when_booked():
	assert_eq(_score([ComboPart.coin_validator()]), 40, "die Wertung bleibt unberührt")
	for level in [1, 2, 3]:
		run.combo_parts[ROW] = [_at(ComboPart.coin_validator(), level), null]
		run.money = 0
		var paid: int = [2, 5, 10][level - 1]
		assert_eq(run.book_combo_scored(PAIR), paid)
		assert_eq(run.money, paid)

func test_the_counter_grows_with_every_scoring_of_its_row():
	for level in [1, 2, 3]:
		var part := _at(ComboPart.counter_part(), level)
		run.combo_parts[ROW] = [part, null]
		run.book_combo_scored(PAIR)
		assert_eq(part.counter, [1, 2, 4][level - 1])
		run.book_combo_scored(DiceScoring.THREE_KIND)
		assert_eq(part.counter, 2 * [1, 2, 4][level - 1], "jede Kombination der Reihe zählt")
		run.book_combo_scored(DiceScoring.FULL_HOUSE)
		assert_eq(part.counter, 2 * [1, 2, 4][level - 1], "eine fremde Reihe nicht")

# --- Reihenfolge und Spiegel -----------------------------------------------------

func test_each_combo_part_is_its_own_step_in_socket_order():
	var layout := {UPPER: [_counter(2), ComboPart.series_terminal(), _counter(1)]}
	var bd := ScoreBreakdown.build(DiceScoring.FOUR_KIND, _d([5, 5, 5, 5]), _ids([]), false, _m(["", "", "", ""]), layout)
	var steps: Array = bd["part_steps"]
	assert_eq(steps.size(), 3)
	assert_eq(String(steps[0]["part_id"]), ComboPart.COUNTER)
	assert_eq(int(steps[1]["slot"]), 1)
	assert_eq(int(steps[1]["row"]), UPPER)
	assert_eq(int(steps[2]["base_after"]), DiceScoring.points_for(DiceScoring.FOUR_KIND) + 15)
	assert_almost_eq(float(steps[2]["mult_after"]), DiceScoring.mult_for(DiceScoring.FOUR_KIND) + 3.0 + 6.0 + 2.0, 0.0001)

func test_each_crit_part_strikes_alone():
	var parts := {ROW: [ComboPart.amplifier_tube(), ComboPart.amplifier_tube()]}
	var steps: Array = _breakdown(parts)["part_crit_steps"]
	assert_eq(steps.size(), 2, "zwei Röhren, zwei Schläge")

func test_die_parts_name_their_sockets_in_the_firing():
	var parts := {ROW: [ComboPart.counter_part(), ComboPart.solder_joint()]}
	var step: Dictionary = _breakdown(parts)["die_steps"][0]
	var firing: Dictionary = step["die_triggers"][0]["firings"][0]
	assert_eq(firing["part_slots"], [1])
	assert_eq(float(firing["charm_mult_add"]), 1.0)

## Alle Paare von Modulen in jeder Stufe: Schrittliste und Wertung enden gleich, auch mit losem Würfel.
func test_breakdown_totals_match_scoring_with_parts():
	var bad: Array[String] = []
	for level in [1, 2, 3]:
		for a in ComboPart.all():
			for b in ComboPart.all():
				for part in [a, b]:
					if part.has_levels():
						part.level = level
				var layout := {UPPER: [a, b, ComboPart.relay()], ROW: [_at(ComboPart.solder_joint(), 2), _counter(2)]}
				var ctx := {DiceScoring.CTX_HANDS_TAKEN: 0, DiceScoring.CTX_ENERGY: 5,
					DiceScoring.CTX_SHUNTED: ComboPartEffects.shunted_keys(layout)}
				for key: String in [DiceScoring.FOUR_KIND, PAIR]:
					var dice := _d([5, 5, 5, 5, 2])
					var mats := _m(["", "", "", "", ""])
					var bd := ScoreBreakdown.build(key, dice, _ids([]), false, mats, layout, ctx)
					if int(bd["merge_total"]) != DiceScoring.score_category(key, dice, _ids([]), false, mats, layout, ctx):
						bad.append("%s: %s + %s" % [key, a.display_name, b.display_name])
	assert_eq(bad, [] as Array[String])

func test_trigger_counts_match_between_scoring_and_take():
	# Knochen wächst je Zündung: die Def muss genau dort landen, wo die Schrittliste endet.
	for chip: Array in [[ComboPart.relay()], [ComboPart.output_stage()], [ComboPart.relay(), ComboPart.relay()],
			[_at(ComboPart.relay(), 3), _at(ComboPart.output_stage(), 2)]]:
		var defs: Array[DieDefinition] = [DieDefinition.standard(), DieDefinition.standard()]
		defs[0].faces[0] = 5
		defs[1].faces[0] = 5
		defs[0].set_face_material(0, DieMaterial.BONE)
		defs[1].set_face_material(0, DieMaterial.BONE)
		var mats := _m([DieMaterial.BONE, DieMaterial.BONE])
		var bd := ScoreBreakdown.build(PAIR, _d([5, 5]), _ids([]), false, mats, {ROW: chip})
		var order: Array[int] = []
		order.assign(bd["eye_slots"])
		MaterialEffects.apply_take_effects(defs, _d([0, 0]), mats, _d([0, 1]), _ids([]), -1, {},
			order, false, [] as Array[int], 0, 0, [] as Array[DieDefinition], _d([0, 1]), 0, chip)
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
	assert_false(run.install_pending_part(ROW, 2), "die unterste Reihe hat zwei Plätze")
	assert_false(run.install_pending_part(-1, 0))
	assert_false(run.install_pending_part(ComboRows.ROWS, 0))
	assert_true(run.install_pending_part(0, 4), "die oberste hat fünf")

func test_move_swaps_between_rows():
	run.combo_parts[UPPER] = [ComboPart.starter(), null, null]
	run.combo_parts[ROW] = [ComboPart.relay(), null]
	assert_true(run.move_part(UPPER, 0, ROW, 0))
	assert_eq((run.parts_of(UPPER)[0] as ComboPart).id, ComboPart.RELAY)
	assert_eq((run.parts_of(ROW)[0] as ComboPart).id, ComboPart.STARTER)
	assert_true(run.move_part(UPPER, 0, UPPER, 2), "innerhalb einer Reihe")
	assert_null(run.parts_of(UPPER)[0])
	assert_eq((run.parts_of(UPPER)[2] as ComboPart).id, ComboPart.RELAY)

func test_move_respects_the_edit_window():
	run.combo_parts[ROW] = [ComboPart.starter(), null]
	assert_false(run.move_part(ROW, 0, ROW, 1, false), "Fenster zu - nichts bewegt sich")
	assert_false(run.move_part(ROW, 1, ROW, 0), "ein leerer Platz hat nichts umzustecken")

func test_every_row_has_its_own_socket_count():
	assert_eq([0, 1, 2, 3].map(func(r: int) -> int: return run.socket_count(r)), [5, 4, 3, 2])
	run.combo_parts[ROW] = [ComboPart.starter(), null, null, ComboPart.relay(), null]
	var fitted := run.parts_of(ROW)
	assert_eq(fitted.size(), 2, "eine längere Belegung rückt zusammen")
	assert_eq(ComboPartEffects.part_count(fitted), 2, "nichts geht verloren, solange Platz ist")

func test_can_place_counts_the_waiting_parts():
	_fill_board()
	run.combo_parts[ROW] = [ComboPart.amplifier_tube(), null]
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
