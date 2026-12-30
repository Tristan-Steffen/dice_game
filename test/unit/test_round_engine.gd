extends GutTest
## RoundEngine: die Regeln einer Etappe ohne Tisch.

const Drive := preload("res://test/stage_drive.gd")

var run: GameRun
var engine: RoundEngine

func before_each() -> void:
	run = GameRun.new_run()
	run.money = 0
	engine = RoundEngine.new(run)

## Pool aus festen Würfeln (alle Seiten gleich) - der Wurf ist dann vorhersagbar.
func _fixed_pool(values: Array) -> void:
	var pool: Array[DieDefinition] = []
	for v in values:
		pool.append(DieDefinition.fixed(int(v), "fest %d" % int(v)))
	run.owned_pool = pool

## Etappe mit fernem Ziel ohne Regeln und Stücke, Block 0 gewählt.
func _begin(goal := 1000000) -> void:
	engine.begin_stage()
	Drive.strip(run)
	Drive.set_goal(run, goal)
	engine.choose_block(0)

func _take(bar := 0) -> Dictionary:
	engine.throw()
	return engine.take(engine.best_selection(), bar)

func _slots(list: Array) -> Array[int]:
	var out: Array[int] = []
	out.assign(list)
	return out

func test_the_first_throw_plays_the_chosen_block() -> void:
	_begin()
	engine.choose_block(2)
	engine.throw()
	assert_eq(engine.active.size(), RoundEngine.HAND_SIZE)
	for i in RoundEngine.HAND_SIZE:
		assert_same(engine.active[i], run.owned_pool[12 + i], "Platz %d" % i)

func test_reroll_rethrows_the_same_dice() -> void:
	_fixed_pool([1, 1, 2, 3, 4, 6, 6, 6, 6, 6, 6, 6, 6, 6])
	run.owned_charms.append(Charm.anchor())  # feste Würfel verbessern sich nie
	_begin()
	engine.throw()
	var before := engine.active.duplicate()
	var result := engine.throw(_slots([0, 1]))
	assert_false(result.is_empty(), "der Neuwurf läuft")
	for i in 6:
		assert_same(engine.active[i], before[i], "Platz %d behält seinen Würfel" % i)

func test_a_reroll_discards_nothing_until_the_hand_ends() -> void:
	_fixed_pool([1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1])
	run.owned_charms.append(Charm.anchor())
	_begin()
	engine.throw()
	engine.throw(_slots([0]))
	assert_eq(engine.discarded.size(), 0)
	engine.take(engine.best_selection(), 0)
	assert_eq(engine.discarded.size(), 6, "der ganze Block liegt in der Ablage")

func test_a_reroll_needs_a_die_to_throw() -> void:
	_begin()
	engine.throw()
	assert_true(engine.throw(_slots([0, 1, 2, 3, 4, 5])).is_empty())

func test_reroll_without_improvement_is_a_fumble() -> void:
	_fixed_pool([1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1])
	_begin()
	engine.throw()
	var result := engine.throw(_slots([0]))
	assert_true(result["fumble"], "gleicher Rang = Fumble")
	assert_eq(result["reason"], RoundEngine.REASON_REROLL)
	assert_eq(run.farkle_count, 1, "GameRun zählt den Fumble")
	assert_false(engine.has_rolled, "eine neue Hand beginnt")
	assert_eq(engine.discarded.size(), 6, "der Block wertet nicht und ist abgelegt")

func test_anchor_forgives_the_first_reroll() -> void:
	_fixed_pool([1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1])
	run.owned_charms.append(Charm.anchor())
	_begin()
	engine.throw()
	var result := engine.throw(_slots([0]))
	assert_false(result["fumble"])
	assert_true(result["forgiven"])
	assert_eq(result["reason"], RoundEngine.REASON_ANCHOR)
	assert_eq(run.farkle_count, 0)
	assert_true(engine.has_rolled, "die Hand läuft weiter")

func test_a_block_without_a_hand_may_reroll_and_then_fumbles() -> void:
	_fixed_pool([1, 3, 5, 7, 9])
	_begin()
	var first := engine.throw()
	assert_false(first["fumble"], "ohne Kombination darf neu geworfen werden")
	assert_true(engine.has_rolled)
	var second := engine.throw()
	assert_true(second["fumble"])
	assert_eq(second["reason"], RoundEngine.REASON_REROLL)
	assert_eq(run.uses_left(0), GameRun.USES_PER_BLOCK - 1, "die Hand ist verbraucht")

func test_the_patchwork_forgives_three_fumbles_then_never_again() -> void:
	_fixed_pool([1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1])
	run.owned_charms.append(Charm.patchwork_rug())
	_begin()
	engine.throw()
	for left in [2, 1, 0]:
		assert_true(engine.throw()["forgiven"])
		assert_eq(run.owned_charms[0].charges, left)
		assert_eq(run.owned_charms[0].description, Charm.patchwork_description(left))
	assert_true(engine.throw()["fumble"], "leer rettet er nichts mehr")
	assert_false(run.use_patchwork())

func test_take_books_the_hand_and_discards_every_lying_die() -> void:
	_fixed_pool([6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6])
	_begin()
	engine.throw()
	var best := engine.best_selection()
	assert_true(engine.take(best, -1).is_empty(), "ohne Balken wird nichts gebucht")
	var taken := engine.take(best, 1)
	assert_gt(float(taken["total"]), 0.0)
	assert_eq(float(taken["booking"]["assignment"]["added"]), float(taken["total"]))
	assert_eq(float(run.stage.bars[1]["points"]), float(taken["total"]))
	assert_eq(engine.discarded.size(), 6, "alle liegenden Würfel sind abgelegt")
	assert_true(engine.visible_slots().is_empty())
	assert_eq(engine.hands_taken, 1)

func test_take_of_a_non_scoring_selection_books_nothing() -> void:
	_fixed_pool([1, 3, 5, 7, 9, 2, 4, 6, 8, 10, 1, 3])
	_begin()
	engine.throw()
	assert_true(engine.take(_slots([0]), 0).is_empty())
	assert_eq(run.uses_left(0), GameRun.USES_PER_BLOCK)

func test_the_same_block_in_the_discard_lies_there_once() -> void:
	_fixed_pool([6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6])
	_begin()
	for hand in 2:
		_take()
	assert_eq(engine.discarded.size(), 6)

func test_a_hand_is_scored_under_the_rules_of_its_bar_only() -> void:
	_fixed_pool([6, 6, 6, 6, 6, 6])
	_begin()
	Drive.rule(run, 0, [BarRule.TILTED_FLOOR])
	Drive.rule(run, 1, [BarRule.ALL_ROUNDER])
	run.block_uses[0] = 3
	engine.throw()
	var best := engine.best_selection()
	var odd := engine.preview(best, 0)
	assert_eq(float(odd["total"]), 0.0, "ungerade verlangt, nur Sechsen")
	assert_eq(odd["hidden"], _slots([0, 1, 2, 3, 4, 5]))
	assert_eq(odd["broken"], [], "eine Augen-Regel ist keine Bedingung")
	var open := float(engine.preview(best, 1)["total"])
	assert_gt(open, 0.0)
	assert_eq(open, float(engine.preview(best)["total"]))
	assert_eq(float(odd["free_total"]), open)
	assert_eq(float(engine.take(best, 1)["total"]), open)
	engine.throw()
	assert_eq(String(engine.preview(best)["key"]), DiceScoring.SIX_KIND)
	assert_ne(String(engine.preview(best, 1)["key"]), DiceScoring.SIX_KIND, "der Allrounder kennt die Kombination schon")
	var wasted := engine.take(best, 0)
	assert_eq(String(wasted["key"]), DiceScoring.NO_HAND)
	assert_eq(run.uses_left(0), 1, "auch eine Hand ohne Wert ist verbraucht")
	assert_eq(int(run.stage.bars[0]["hands"]), 1)

func test_pips_filter_before_the_combination_forms() -> void:
	_fixed_pool([6, 6, 4, 4, 1, 1])
	_begin()
	Drive.rule(run, 0, [BarRule.STEEP])
	engine.throw()
	var all := _slots([0, 1, 2, 3, 4, 5])
	assert_eq(String(engine.preview(all)["key"]), DiceScoring.THREE_PAIRS)
	assert_eq(float(engine.preview(all)["total"]), 270.0)
	var steep := engine.preview(all, 0)
	assert_eq([String(steep["key"]), float(steep["total"])], [DiceScoring.TWO_PAIR, 105.0])
	assert_eq(steep["hidden"], _slots([4, 5]))
	assert_eq(float(engine.take(all, 0)["total"]), 105.0)

func test_a_condition_counts_the_chosen_dice() -> void:
	_fixed_pool([6, 6, 6, 6, 6, 6])
	_begin()
	Drive.rule(run, 0, [BarRule.NARROW])
	engine.throw()
	var all := _slots([0, 1, 2, 3, 4, 5])
	var wide := engine.preview(all, 0)
	assert_eq([wide["broken"], float(wide["total"])], [[BarRule.NARROW], 0.0])
	assert_gt(float(wide["free_total"]), 0.0)
	assert_gt(float(engine.preview(_slots([0, 1, 2, 3, 4]), 0)["total"]), 0.0, "wer abwählt, hält sie ein")
	var taken := engine.take(all, 0)
	assert_eq(float(taken["total"]), 0.0)
	assert_eq(run.uses_left(0), 1)

func test_the_reroll_rules_know_the_hand() -> void:
	_fixed_pool([6, 6, 6, 6, 6, 6])
	run.owned_charms.append(Charm.anchor())
	_begin()
	Drive.rule(run, 0, [BarRule.DARING])
	Drive.rule(run, 2, [BarRule.SWIFT], 2)
	engine.throw()
	var best := engine.best_selection()
	assert_eq(engine.preview(best, 0)["broken"], [BarRule.DARING])
	assert_eq(engine.preview(best, 2)["broken"], [])
	engine.throw(_slots([0]))
	assert_eq(engine.preview(best, 0)["broken"], [])
	assert_eq(engine.preview(best, 2)["broken"], [BarRule.SWIFT])

func test_the_fumble_check_knows_no_rule() -> void:
	_fixed_pool([6, 6, 6, 6, 6, 6])
	_begin()
	for i in Stage.BAR_COUNT:
		Drive.rule(run, i, [BarRule.TILTED_FLOOR])
	engine.throw()
	assert_eq(engine.best_selection().size(), 6)

func test_the_preview_of_every_bar_equals_its_take() -> void:
	seed(5)
	for bar in Stage.BAR_COUNT:
		for id in BarRule.ids():
			run = GameRun.new_run()
			engine = RoundEngine.new(run)
			_begin()
			if bar == Stage.CENTER:
				Drive.fill_center(run)
			Drive.rule(run, bar, [id])
			engine.throw()
			var best := engine.best_selection()
			if best.is_empty():
				continue
			var shown := engine.preview(best, bar)
			var state := run.preview_assign(bar, float(shown["total"]), shown["facts"])
			var taken := engine.take(best, bar)
			assert_eq(float(taken["total"]), float(shown["total"]), id)
			assert_eq(String(taken["key"]), String(shown["key"]), id)
			assert_eq(run.stage.bars[bar]["combos"], [] if shown["facts"]["combo"] == "" else [shown["facts"]["combo"]])
			assert_eq(float(run.stage.bars[bar]["points"]), float(state["state"]["bars"][bar]["points"]), id)

func test_the_whole_way_from_the_first_hand_to_the_shop() -> void:
	_fixed_pool([6, 6, 6, 6, 6, 6])
	Drive.skip_to(run, 3)
	_begin()
	run.block_uses[0] = 4
	run.stage.bars[Stage.CENTER]["runs"] = 9
	run.stage.set_kinds([{"kind": PotPrize.ITEM_MONEY, "big": false, "count": 1, "bonus": 0}, {}] as Array[Dictionary])
	engine.throw()
	var total := float(engine.preview(engine.best_selection(), Stage.CENTER)["total"])
	run.stage.bars[Stage.CENTER]["goal"] = total * 2.0
	var receipt: Dictionary = engine.take(engine.best_selection(), Stage.CENTER)["booking"]["assignment"]
	assert_eq([receipt["sections"], receipt["completed"]], [1, false])
	assert_eq(run.money, 0)
	assert_same(run.pot.loot[0], receipt["pieces"][0]["item"])
	assert_true(engine.finish().is_empty(), "die Etappe läuft noch")
	assert_true(run.take_pot().is_empty(), "nie während der Etappe")
	assert_false(engine.finish_stage(), "erst ab dem Ziel")
	Drive.strip(run)
	assert_true(_take(Stage.CENTER)["booking"]["assignment"]["secures"])
	assert_false(engine.stage_over())
	assert_true(engine.finish_stage())
	assert_true(engine.stage_over())
	assert_eq([run.money, run.energy], [0, 2], "nur die ungespielten Hände zahlen")
	var result := engine.finish()
	assert_true(result["won"])
	assert_true(engine.finish().is_empty(), "einmal je Etappe")
	assert_true(run.pot_payout_pending)
	assert_eq((engine.take_pot()["loot"] as Array).size(), 1)
	assert_gt(run.money, 0)
	assert_true(engine.take_pot().is_empty(), "nur einmal")
	assert_eq(run.presses_left(), run.block_count())
	assert_true(engine.begin_stage())
	assert_eq(run.stage_number, 4)

## Die Szene rechnet damit nach, was die Mitte am Ziel mehr zahlt als die Zählung.
func test_the_ceremony_money_is_what_the_ceremony_pays() -> void:
	_fixed_pool([6, 6, 6, 6, 6, 6])
	for def in run.owned_pool:
		for f in def.faces.size():
			def.set_face_material(f, DieMaterial.GOLD, 1)
	run.owned_charms.append(Charm.street_musician())
	_begin()
	engine.throw()
	var ids := run.charm_ids()
	var result := engine.take(engine.best_selection(), Stage.AMOUNT)
	var said := RoundEngine.ceremony_money(result["breakdown"], ids, run.paths)
	assert_eq(said, 6 * (6 + CharmEffects.musician_income(run.paths)))
	assert_eq(run.money, said)

func test_a_lost_stage_books_nothing_at_the_end() -> void:
	_fixed_pool([6, 6, 6, 6, 6, 6])
	Drive.skip_to(run, 3)
	_begin()
	for hand in GameRun.USES_PER_BLOCK:
		_take()
	assert_true(engine.stage_over())
	var money := run.money
	var result := engine.finish()
	assert_false(result["won"])
	assert_eq(String(result["lost_reason"]), Stage.LOST_NO_GOAL)
	assert_eq(run.money, money)
	assert_false(engine.begin_stage())

func test_a_fumble_costs_the_use_and_a_piece_of_loot() -> void:
	_fixed_pool([1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1])
	_begin()
	Drive.assign(run, 0, 300.0)
	for i in 3:
		run.pot.add_loot(PotPrize.money_piece(Pack.RARITY_COMMON))
	engine.throw()
	var result := engine.throw(_slots([0]))
	assert_true(result["fumble"])
	assert_eq(float(run.stage.bars[0]["points"]), 300.0, "nie Punkte im Balken")
	assert_eq(run.uses_left(0), GameRun.USES_PER_BLOCK - 1)
	assert_eq(run.pot.loot.size(), 2)

func test_the_same_seed_plays_the_same_course() -> void:
	assert_eq(_play(1234), _play(1234))
	assert_ne(_play(1234), _play(99), "ein anderer Seed spielt anders")

## Ein schlichter Bot: nimmt das Beste, wirft sonst alles neu, füllt die Mitte und spielt alle Hände.
func _play(seed_value: int) -> Array:
	seed(seed_value)
	var r := GameRun.new_run()
	var e := RoundEngine.new(r)
	var log: Array = []
	e.begin_stage()
	log.append(r.stage_state())
	for step in 300:
		if e.stage_over():
			break
		if not e.has_rolled and r.chosen_block < 0:
			for k in r.block_count():
				if e.choose_block(k):
					break
		var result := e.throw()
		log.append([result.get("reason", ""), e.values.duplicate()])
		if e.stage_over() or not e.has_rolled:
			continue
		var best := e.best_selection()
		if best.is_empty():
			continue
		var taken := e.take(best, Stage.CENTER)
		log.append([taken.get("key", ""), taken.get("total", 0), r.money, r.energy])
	assert_true(e.stage_over(), "Seed %d endet" % seed_value)
	log.append(e.finish().get("won", false))
	log.append(r.money)
	return _plain(log)

## Text ohne Objekt-Nummern: Stücke stehen mit Art und Stufe.
static func _plain(value: Variant) -> Variant:
	if value is Array:
		return (value as Array).map(_plain)
	if value is Dictionary:
		var out := {}
		for key: Variant in value:
			if not (key is String and key == "serial") and not value[key] is Object:
				out[key] = _plain(value[key])
		return out
	return value

func test_interest_penny_counts_the_purse_not_the_pit() -> void:
	run.owned_charms.append(Charm.interest_penny())
	_begin()
	run.money = 25
	run.pot.add_loot(PotPrize.money_piece(Pack.RARITY_LEGENDARY))
	Drive.win(run)
	assert_eq(engine.finish()["money"], 2 + GameRun.STAGE_INCOME, "$25: +$2, Chips und Grundeinkommen zählen nicht mit")

## Vorreiter und Zwillingsring lesen die ganze Grube: die Auswahl der übrigen Würfel ändert nichts.
func test_pit_charms_ignore_what_is_selected() -> void:
	_fixed_pool([1, 1, 3, 4, 6, 8])
	var cases := {Charm.front_runner(): 23.0, Charm.twin_ring(): 2.0}
	for charm: Charm in cases:
		run = GameRun.new_run()
		_fixed_pool([1, 1, 3, 4, 6, 8])
		run.owned_charms.assign([charm])
		engine = RoundEngine.new(run)
		_begin()
		engine.throw()
		var pair := engine.preview(_slots([0, 1]))
		assert_eq(pair["total"], engine.preview(_slots([0, 1, 2, 3, 4, 5]))["total"], charm.id)
		var step: Dictionary = pair["breakdown"]["charm_steps"][0]
		assert_eq(maxf(float(step["base_add"]), float(step["crit_x"])), float(cases[charm]), charm.id)
