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

## Etappe ohne Beute in den Reihen, Block 0 gewählt.
func _begin() -> void:
	engine.begin_stage()
	Drive.strip(run)
	engine.choose_block(0)

func _take() -> Dictionary:
	engine.throw()
	return engine.take(engine.best_selection())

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
	run.owned_charms.append(Charm.patchwork_rug())  # feste Würfel verbessern sich nie
	_begin()
	engine.throw()
	var before := engine.active.duplicate()
	var result := engine.throw(_slots([0, 1]))
	assert_false(result.is_empty(), "der Neuwurf läuft")
	for i in 6:
		assert_same(engine.active[i], before[i], "Platz %d behält seinen Würfel" % i)

func test_a_reroll_discards_nothing_until_the_hand_ends() -> void:
	_fixed_pool([1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1])
	run.owned_charms.append(Charm.patchwork_rug())
	_begin()
	engine.throw()
	engine.throw(_slots([0]))
	assert_eq(engine.discarded.size(), 0)
	engine.take(engine.best_selection())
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
		assert_eq(run.owned_charms[0].charges_left(3), left)
		assert_eq(run.owned_charms[0].description, Charm.patchwork_description(left, 3))
	assert_true(engine.throw()["fumble"], "leer rettet er nichts mehr")
	assert_false(run.use_patchwork())

func test_take_books_the_hand_and_discards_every_lying_die() -> void:
	_fixed_pool([6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6])
	_begin()
	engine.throw()
	var best := engine.best_selection()
	var taken := engine.take(best)
	assert_gt(float(taken["total"]), 0.0)
	var receipt: Dictionary = taken["booking"]["pours"][0]
	assert_eq([float(receipt["points"]), float(receipt["after"])], [floorf(float(taken["total"])), run.stage.tower.value])
	assert_eq(run.stage.tower.torn, int(receipt["torn"]))
	assert_eq(engine.discarded.size(), 6, "alle liegenden Würfel sind abgelegt")
	assert_true(engine.visible_slots().is_empty())
	assert_eq(engine.hands_taken, 1)

func test_take_of_a_non_scoring_selection_books_nothing() -> void:
	_fixed_pool([1, 3, 5, 7, 9, 2, 4, 6, 8, 10, 1, 3])
	_begin()
	engine.throw()
	assert_true(engine.take(_slots([0])).is_empty())
	assert_eq(run.uses_left(0), GameRun.USES_PER_BLOCK)

func test_the_same_block_in_the_discard_lies_there_once() -> void:
	_fixed_pool([6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6])
	_begin()
	for hand in 2:
		_take()
	assert_eq(engine.discarded.size(), 6)

func test_the_preview_equals_the_take_at_tower_and_boss() -> void:
	seed(5)
	for number: int in [1, 3, 5]:
		for n in 8:
			run = GameRun.new_run()
			engine = RoundEngine.new(run)
			Drive.skip_to(run, number)
			_begin()
			engine.throw()
			var best := engine.best_selection()
			if best.is_empty():
				continue
			var shown := engine.preview(best)
			var state := run.preview_hand(float(shown["total"]))
			var taken := engine.take(best)
			assert_eq([float(taken["total"]), String(taken["key"])], [float(shown["total"]), String(shown["key"])])
			assert_eq(GameRun.joined_receipt(taken["booking"]["pours"])["after"], state["receipt"]["after"])
			assert_eq(run.stage.chain.value if run.stage.boss else run.stage.tower.value, float(state["receipt"]["after"]))

func test_the_whole_way_from_the_first_hand_to_the_shop() -> void:
	_fixed_pool([6, 6, 6, 6, 6, 6])
	_begin()
	run.block_uses[0] = 4
	run.stage.tower.rows[0]["prizes"] = [{"kind": PotPrize.ITEM_ENERGY, "tier": Pack.RARITY_COMMON}]
	var receipt: Dictionary = _take()["booking"]["pours"][0]
	assert_gt(int(receipt["torn"]), 0)
	assert_eq([run.money, run.bits], [int(receipt["money"]), 8 * int(receipt["torn"])], "Lampen und Bits zahlen sofort")
	assert_same(run.pot.loot[0], receipt["items"][0])
	assert_true(engine.finish().is_empty(), "die Etappe läuft noch")
	assert_true(run.take_pot().is_empty(), "nie während der Etappe")
	_take()
	var money := run.money
	assert_false(engine.stage_over())
	assert_true(engine.finish_stage(), "am Turm jederzeit")
	assert_true(engine.stage_over())
	assert_eq([run.money, run.energy], [money, 2], "nur die ungespielten Hände zahlen")
	var result := engine.finish()
	assert_true(result["won"])
	assert_true(engine.finish().is_empty(), "einmal je Etappe")
	assert_true(run.pot_payout_pending)
	assert_eq((engine.take_pot()["loot"] as Array).size(), 1)
	assert_gt(run.energy, 2)
	assert_true(engine.take_pot().is_empty(), "nur einmal")
	assert_eq(run.presses_left(), run.block_count())
	assert_true(engine.begin_stage())
	assert_eq(run.stage_number, 2)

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
	assert_eq(String(result["lost_reason"]), Stage.LOST_BOSS)
	assert_eq(run.money, money)
	assert_false(engine.begin_stage())

func test_a_fumble_costs_the_use_and_the_started_row() -> void:
	_fixed_pool([1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1])
	_begin()
	run.stage.tower.value = 100.0
	run.pot.add_loot(PotPrize.energy_piece(Pack.RARITY_COMMON))
	engine.throw()
	assert_true(engine.throw(_slots([0]))["fumble"])
	assert_eq(run.stage.tower.value, 0.0)
	assert_eq(run.uses_left(0), GameRun.USES_PER_BLOCK - 1)
	assert_eq(run.pot.loot.size(), 1, "Abgerissenes ist sicher")

func test_the_same_seed_plays_the_same_course() -> void:
	assert_eq(_play(1234), _play(1234))
	assert_ne(_play(1234), _play(99), "ein anderer Seed spielt anders")

## Ein schlichter Bot: nimmt das Beste, wirft sonst alles neu und spielt alle Hände.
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
		var taken := e.take(best)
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
	assert_eq(engine.finish()["money"], 2, "$25: +$2, Chips in der Beute zählen nicht mit")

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
