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

## Etappe mit fernem Ziel ohne Löhne und Konditionen, Block 0 gewählt.
func _begin(goal := 1000000) -> void:
	engine.begin_stage()
	Drive.strip(run)
	Drive.set_goal(run, goal)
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
	var taken := engine.take(engine.best_selection())
	assert_gt(int(taken["total"]), 0)
	assert_eq(run.pending_points, float(taken["total"]), "die Punkte warten auf ihren Balken")
	assert_true(engine.throw().is_empty(), "erst zuteilen, dann werfen")
	assert_false(engine.choose_block(1))
	var receipt := engine.assign(1)
	assert_eq(float(receipt["added"]), float(taken["total"]))
	assert_eq(run.pending_points, 0.0)
	assert_eq(float(run.stage.bars[1]["points"]), float(taken["total"]))
	assert_eq(engine.discarded.size(), 6, "alle liegenden Würfel sind abgelegt")
	assert_true(engine.visible_slots().is_empty())
	assert_eq(engine.hands_taken, 1)

func test_take_of_a_non_scoring_selection_books_nothing() -> void:
	_fixed_pool([1, 3, 5, 7, 9, 2, 4, 6, 8, 10, 1, 3])
	_begin()
	engine.throw()
	assert_true(engine.take(_slots([0])).is_empty())
	assert_eq(run.pending_points, 0.0)
	assert_eq(run.uses_left(0), GameRun.USES_PER_BLOCK)

func test_the_same_block_in_the_discard_lies_there_once() -> void:
	_fixed_pool([6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6])
	_begin()
	for hand in 2:
		_take()
		engine.assign(0)
	assert_eq(engine.discarded.size(), 6)

func test_the_last_open_bar_takes_the_hand_without_a_click() -> void:
	_fixed_pool([6, 6, 6, 6, 6, 6])
	_begin()
	Drive.fill(run, 0)
	Drive.fill(run, 2)
	var booking: Dictionary = _take()["booking"]
	assert_eq(int(booking["assignment"]["bar"]), 1)
	assert_eq(run.pending_points, 0.0)

func test_full_bars_leave_only_the_call() -> void:
	_fixed_pool([6, 6, 6, 6, 6, 6])
	_begin()
	run.block_uses[0] = 3
	for i in 3:
		Drive.fill(run, i)
	assert_true(engine.throw().is_empty())
	assert_true(engine.call_bosses())
	assert_false(engine.throw().is_empty())

func test_a_boss_hand_is_scored_with_his_condition_only() -> void:
	_fixed_pool([6, 6, 6, 6, 6, 6])
	_begin()
	run.stage.bars[0]["boss"]["clause"] = DealClause.TILTED_FLOOR
	run.stage.bars[1]["boss"]["clause"] = DealClause.ALL_ROUNDER
	Drive.fight(run, 2)
	run.block_uses[0] = 3
	engine.throw()
	var best := engine.best_selection()
	assert_eq(float(engine.preview(best, 0)["total"]), 0.0, "ungerade verlangt, nur Sechsen")
	var open := float(engine.preview(best, 1)["total"])
	assert_gt(open, 0.0)
	assert_eq(open, float(engine.preview(best)["total"]))
	assert_true(engine.take(best).is_empty(), "bei zwei stehenden Bossen muß einer genannt sein")
	assert_eq(float(engine.take(best, 1)["total"]), open)
	assert_eq(float(run.stage.bars[1]["boss"]["points"]), open)
	engine.throw()
	assert_eq(String(engine.preview(best)["key"]), DiceScoring.SIX_KIND)
	assert_ne(String(engine.preview(best, 1)["key"]), DiceScoring.SIX_KIND, "der Allrounder kennt die Kombination schon")
	assert_lt(run.uses_left(0), 3)
	var wasted := engine.take(best, 0)
	assert_eq(String(wasted["key"]), DiceScoring.NO_HAND)
	assert_eq(run.hands_left(), 1, "auch eine Hand ohne Wert ist verbraucht")
	assert_eq(run.stage.lost_reason(run.hands_left()), "")
	assert_eq(run.stage.lost_reason(0), Stage.LOST_NO_BOSS)

func test_the_whole_way_from_the_first_hand_to_the_shop() -> void:
	_fixed_pool([6, 6, 6, 6, 6, 6])
	_begin(5)
	var item := PotPrize.money_piece(Pack.RARITY_COMMON)
	run.stage.bars[0]["rewards"][1] = {"item": item}
	_take()
	var receipt := engine.assign(0)
	assert_eq((receipt["sections"] as Array).size(), 3)
	assert_eq(run.money, 0)
	assert_true(run.pot.has_loot(item))
	assert_true(engine.finish().is_empty(), "die Etappe läuft noch")
	assert_true(run.take_pot().is_empty(), "nie während der Etappe")
	assert_true(engine.call_bosses())
	var last := _take()
	assert_true(last["booking"]["assignment"]["won"], "ein stehender Boss bekommt die Hand ohne Klick")
	assert_true(engine.stage_over())
	assert_eq(run.money, StageRewards.BOSS_MONEY)
	var result := engine.finish()
	assert_true(result["won"])
	assert_true(engine.finish().is_empty(), "einmal je Etappe")
	assert_true(run.pot_payout_pending)
	var prizes := run.pot_prizes.size()
	assert_eq((engine.take_pot()["prizes"] as Array).size(), prizes, "das gezeigte Stück ist das gebuchte")
	assert_true(engine.take_pot().is_empty(), "nur einmal")
	assert_eq(run.presses_left, 1)
	assert_true(engine.begin_stage())
	assert_eq(run.stage_number, 2)

func test_a_lost_stage_books_nothing_at_the_end() -> void:
	_fixed_pool([6, 6, 6, 6, 6, 6])
	_begin()
	for hand in 3:
		_take()
		engine.assign(0)
	assert_true(engine.stage_over())
	var money := run.money
	var result := engine.finish()
	assert_false(result["won"])
	assert_eq(String(result["lost_reason"]), Stage.LOST_NO_BAR)
	assert_eq(run.money, money)
	assert_false(engine.begin_stage())

func test_every_take_pays_gems_by_its_points() -> void:
	_fixed_pool([6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6])
	_begin(15)
	engine.throw()
	var taken := engine.take(engine.best_selection())
	var gems: Dictionary = taken["gems"]
	var raw := Pot.hand_worth(float(taken["total"]), 5.0)
	assert_between(int(gems["hand"]), roundi(raw * 0.9) - 1, roundi(raw * 1.1) + 1)
	assert_eq(run.pot.value(), int(gems["value"]))

func test_a_big_hand_mints_loot_and_a_fumble_can_break_it() -> void:
	_fixed_pool([6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6])
	var chance := PotPrize.MINT_CHANCE
	PotPrize.MINT_CHANCE = 1.0
	_begin(3)
	engine.throw()
	var gems: Dictionary = engine.take(engine.best_selection())["gems"]
	PotPrize.MINT_CHANCE = chance
	assert_gte(int(gems["hand"]), PotPrize.hand_price(Pack.RARITY_COMMON))
	assert_false((gems["loot"] as Dictionary).is_empty(), "die Hand prägt")
	assert_eq(int(gems["value"]), int(gems["hand"]) - int(gems["minted"]))
	assert_eq(run.pot.loot.size(), 1)
	run.pot.gems[1] = 9
	var lost := run.book_fumble(false, {"rng": RandomNumberGenerator.new()})
	assert_eq((lost["loot_lost"] as Array).size(), 1, "der erste Fumble nimmt ein Stück")
	assert_true(run.pot.loot.is_empty())

func test_a_fumble_costs_the_use_and_a_fifth_of_the_gems() -> void:
	_fixed_pool([1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1])
	_begin()
	run.pending_points = 300.0
	engine.assign(0)
	run.pot.gems[1] = 9
	engine.throw()
	var result := engine.throw(_slots([0]))
	assert_true(result["fumble"])
	assert_eq(float(run.stage.bars[0]["points"]), 300.0, "nie Punkte im Balken")
	assert_eq(run.uses_left(0), GameRun.USES_PER_BLOCK - 1)
	assert_eq(int(run.pot.gems[1]), 7, "9 × 0,8 abgerundet behalten")

func test_the_same_seed_plays_the_same_course() -> void:
	assert_eq(_play(1234), _play(1234))
	assert_ne(_play(1234), _play(99), "ein anderer Seed spielt anders")

## Ein schlichter Bot: nimmt das Beste, wirft sonst alles neu, füllt den ersten offenen Balken und ruft
## bei zwei wartenden Bossen.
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
		if r.pending_points > 0.0:
			e.assign(r.stage.targets()[0])
			continue
		if r.can_call_bosses() and (r.stage.bosses_in(Stage.BOSS_WAITING).size() > 1 or r.hands_left() < 3):
			e.call_bosses()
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
		var taken := e.take(best, r.stage.targets()[0] if r.in_fight() else -1)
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
			if key != "serial" and not value[key] is Object:
				out[key] = _plain(value[key])
		return out
	return value

func test_interest_penny_counts_the_money_before_the_boss_pay() -> void:
	run.owned_charms.append(Charm.interest_penny())
	_begin()
	run.money = 25
	Drive.win(run)
	assert_eq(engine.finish()["money"], 6, "$25 vor dem Lohn: +$6, nicht +$11")

## Vorreiter, Zwillingsring und Snake Eyes lesen die ganze Grube: die Auswahl der übrigen Würfel ändert nichts.
func test_pit_charms_ignore_what_is_selected() -> void:
	_fixed_pool([1, 1, 3, 4, 6, 8])
	var cases := {Charm.front_runner(): 23.0, Charm.snake_eyes(): 21.0, Charm.twin_ring(): 2.0}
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
