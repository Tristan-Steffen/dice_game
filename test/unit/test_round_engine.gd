extends GutTest
## RoundEngine: die Hand- und Runden-Regeln von scene_root ohne Tisch.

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

func _slots(list: Array) -> Array[int]:
	var out: Array[int] = []
	out.assign(list)
	return out

func test_first_hand_draws_six_in_pool_order() -> void:
	engine.begin_round()
	engine.throw()
	assert_eq(engine.active.size(), RoundEngine.HAND_SIZE)
	for i in RoundEngine.HAND_SIZE:
		assert_same(engine.active[i], run.owned_pool[i], "Platz %d zieht in Pool-Reihenfolge" % i)
	assert_eq(engine.next_draw_index, RoundEngine.HAND_SIZE)

func test_reroll_rethrows_the_same_dice() -> void:
	_fixed_pool([1, 1, 2, 3, 4, 6, 6, 6, 6, 6, 6, 6, 6, 6])
	run.owned_charms.append(Charm.anchor())  # feste Würfel verbessern sich nie
	engine.begin_round()
	engine.throw()
	var before := engine.active.duplicate()
	var result := engine.throw(_slots([0, 1]))
	assert_false(result.is_empty(), "der Neuwurf läuft")
	for i in 6:
		assert_same(engine.active[i], before[i], "Platz %d behält seinen Würfel" % i)
	assert_eq(engine.next_draw_index, 6, "gezogen wird nie")

func test_a_reroll_discards_nothing_until_the_hand_ends() -> void:
	_fixed_pool([1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1])
	run.owned_charms.append(Charm.anchor())
	engine.begin_round()
	engine.throw()
	engine.throw(_slots([0]))
	assert_eq(engine.discarded.size(), 0)
	engine.take(engine.best_selection())
	assert_eq(engine.discarded.size(), 6, "der ganze Block liegt in der Ablage")

func test_a_reroll_needs_a_die_to_throw() -> void:
	engine.begin_round()
	engine.throw()
	assert_true(engine.throw(_slots([0, 1, 2, 3, 4, 5])).is_empty())

func test_reroll_without_improvement_is_a_fumble() -> void:
	_fixed_pool([1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1])
	engine.begin_round()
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
	engine.begin_round()
	engine.throw()
	var result := engine.throw(_slots([0]))
	assert_false(result["fumble"])
	assert_true(result["forgiven"])
	assert_eq(result["reason"], RoundEngine.REASON_ANCHOR)
	assert_eq(run.farkle_count, 0)
	assert_true(engine.has_rolled, "die Hand läuft weiter")

func test_a_block_without_a_hand_may_reroll_and_then_fumbles() -> void:
	_fixed_pool([1, 3, 5, 7, 9])
	engine.begin_round()
	var first := engine.throw()
	assert_false(first["fumble"], "ohne Kombination darf neu geworfen werden")
	assert_true(engine.has_rolled)
	var second := engine.throw()
	assert_true(second["fumble"])
	assert_eq(second["reason"], RoundEngine.REASON_REROLL)
	assert_true(engine.round_over(), "ohne Block endet die Runde")

func test_the_patchwork_forgives_three_fumbles_then_never_again() -> void:
	_fixed_pool([1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1])
	run.owned_charms.append(Charm.patchwork_rug())
	engine.begin_round()
	engine.throw()
	for left in [2, 1, 0]:
		assert_true(engine.throw()["forgiven"])
		assert_eq(run.owned_charms[0].charges, left)
		assert_eq(run.owned_charms[0].description, Charm.patchwork_description(left))
	assert_true(engine.throw()["fumble"], "leer rettet er nichts mehr")
	assert_false(run.use_patchwork())

func test_take_books_the_hand_and_discards_every_lying_die() -> void:
	_fixed_pool([6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6])
	engine.begin_round()
	engine.throw()
	var taken := engine.take(engine.best_selection())
	assert_gt(int(taken["total"]), 0)
	assert_eq(engine.hand_total, int(taken["total"]), "die Punkte stehen in GameRun")
	assert_eq(run.round_points, int(taken["total"]))
	assert_eq(engine.discarded.size(), 6, "alle liegenden Würfel sind abgelegt")
	assert_true(engine.visible_slots().is_empty())
	assert_eq(engine.hands_taken, 1)

func test_take_of_a_non_scoring_selection_books_nothing() -> void:
	_fixed_pool([1, 3, 5, 7, 9, 2, 4, 6, 8, 10, 1, 3])
	engine.begin_round()
	engine.throw()
	assert_true(engine.take(_slots([0])).is_empty())
	assert_eq(engine.hand_total, 0)

func test_round_ends_on_an_empty_pool() -> void:
	_fixed_pool([6, 6, 6, 6, 6, 6])
	engine.begin_round()
	engine.throw()
	engine.take(engine.best_selection())
	assert_true(engine.round_over())

func test_overcharge_never_ends_the_round() -> void:
	_fixed_pool([6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6])
	run.round_goal = 5
	engine.begin_round()
	engine.throw()
	engine.take(engine.best_selection())
	assert_gt(run.stages_cleared(engine.hand_total), 5, "weit über dem alten Rahmen")
	assert_false(engine.round_over(), "ein Block liegt noch im Stapel")
	engine.throw()
	engine.take(engine.best_selection())
	assert_true(engine.round_over())

func test_round_ends_at_the_hand_cap() -> void:
	_fixed_pool([6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6])
	run.round_goal = 1000000
	engine.begin_round()
	engine.hands_taken = run.max_hands_this_round() - 1
	engine.throw()
	engine.take(engine.best_selection())
	assert_true(engine.round_over())

func test_finish_with_no_stage_loses() -> void:
	engine.begin_round()
	var money := run.money
	var result := engine.finish_round()
	assert_false(result["won"])
	assert_eq(result["stages"], 0)
	assert_eq(run.money, money, "ein verlorener Lauf bucht nichts")

func test_finish_pays_the_blind_and_each_bar_above_it() -> void:
	engine.begin_round()
	engine.hand_total = run.cumulative_threshold(3)
	var result := engine.finish_round()
	assert_true(result["won"])
	assert_eq(result["stages"], 3)
	assert_eq(result["money"], GameRun.ROUND_CLEAR_MONEY + 2 * GameRun.OVERCHARGE_MONEY)
	assert_eq(result["energy"], GameRun.ROUND_CLEAR_ENERGY + 2 * GameRun.OVERCHARGE_ENERGY,
		"eine fürs Schaffen, eine je Balken darüber")

## Bis zum Boss-Angebot: LEG_ROUNDS geschaffte Runden.
func _to_boss_offer() -> void:
	for i in GameRun.LEG_ROUNDS:
		run.advance_round()
	assert_true(run.boss_pending())

func test_a_boss_offer_waits_for_the_decision() -> void:
	_to_boss_offer()
	engine.begin_round()
	assert_true(engine.boss_pending)
	assert_true(engine.throw().is_empty(), "erst entscheiden, dann werfen")
	assert_true(engine.accept_boss())
	assert_true(run.is_boss_round())
	assert_false(engine.throw().is_empty())

func test_postponing_starts_a_normal_round() -> void:
	_to_boss_offer()
	engine.begin_round()
	assert_true(engine.postpone_boss())
	assert_false(run.is_boss_round())
	assert_eq(run.postponed, 1)
	assert_eq(run.leg_round, GameRun.LEG_ROUNDS + 1)

func test_postponing_with_the_lever_multiplies_this_rounds_gems() -> void:
	_to_boss_offer()
	engine.begin_round()
	var deals := run.boss_deals()
	assert_eq(String(deals[1]["kind"]), GameRun.DEAL_LEVER)
	assert_true(engine.postpone_boss(1))
	assert_eq(run.round_gem_mult, GameRun.DEAL_MULT_BASE, "der erste Aufschub: ×3")
	assert_almost_eq(run.hand_gem_gain(), float(GameRun.DEAL_MULT_BASE), 0.0001)
	assert_false(engine.postpone_boss(0), "nur einmal entschieden")

func test_a_passed_boss_round_pays_the_pot_and_rolls_prizes() -> void:
	_to_boss_offer()
	run.postpone_boss()
	run.advance_round()
	engine.begin_round()
	engine.accept_boss()
	engine.hand_total = run.cumulative_threshold(1)
	var result := engine.finish_round()
	assert_true(result["won"])
	assert_false(result.has("soul_card"), "keine Essenz vom Boss")
	assert_true(run.owned_packs.is_empty())
	assert_eq(int(result["boss_receipt"]["value"]), GameRun.BOSS_POT_GEMS, "der Aufschub hebt die Boss-Einzahlung nicht")
	assert_eq(run.bosses_beaten, 1)
	var prizes: Array = result["pot_prizes"]
	assert_eq(prizes.size(), run.pot_prizes.size())
	assert_true(run.pot_payout_pending)
	var taken := engine.take_pot()
	assert_false(taken.is_empty())
	assert_eq((taken["prizes"] as Array).size(), prizes.size(), "das gezeigte Stück ist das gebuchte")
	assert_false(run.pot_payout_pending)
	assert_true(engine.take_pot().is_empty(), "nur einmal")

func test_every_take_pays_gems_by_its_points() -> void:
	_fixed_pool([6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6])
	run.round_goal = 5
	engine.begin_round()
	engine.throw()
	var taken := engine.take(engine.best_selection())
	var gems: Dictionary = taken["gems"]
	var raw := Pot.hand_worth(float(taken["total"]), 5.0)
	assert_between(int(gems["hand"]), roundi(raw * 0.9) - 1, roundi(raw * 1.1) + 1)
	assert_eq(run.pot.value(), int(gems["value"]))
	assert_eq(run.bars_paid, run.stages_cleared(engine.hand_total), "die Balken zählen weiter")

func test_a_big_hand_mints_loot_and_a_fumble_can_break_it() -> void:
	_fixed_pool([6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6])
	run.round_goal = 1
	var chance := PotPrize.MINT_CHANCE
	PotPrize.MINT_CHANCE = 1.0
	engine.begin_round()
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

func test_a_fumble_halves_the_points_and_takes_a_fifth_of_the_gems() -> void:
	_fixed_pool([1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1])
	run.round_goal = 1000
	engine.begin_round()
	engine.hand_total = 300
	run.pot.gems[1] = 9
	engine.throw()
	var result := engine.throw(_slots([0]))
	assert_true(result["fumble"])
	assert_eq(engine.hand_total, 150)
	assert_eq(int(run.pot.gems[1]), 7, "9 × 0,8 abgerundet behalten")
	assert_eq(int(result["fumble_booking"]["lost_points"]), 150)

func test_a_normal_round_pays_its_income_and_takes_nothing() -> void:
	_fixed_pool([6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6, 6])
	engine.begin_round()
	run.pot.gems[1] = 6
	engine.throw()
	assert_true(run.take_pot().is_empty(), "nie während der Runde")
	engine.take(engine.best_selection())
	var result := engine.finish_round()
	assert_true(result["won"])
	assert_eq(int(result["cleared_income"]["money"]), 0, "ohne Wartungsvertrag kein Geld")
	assert_gte(run.pot.value(), 6, "der Topf bleibt stehen")
	assert_true(engine.take_pot().is_empty(), "nur nach dem Boss")

func test_finish_does_not_advance_the_round() -> void:
	engine.begin_round()
	engine.hand_total = run.cumulative_threshold(1)
	engine.finish_round()
	assert_eq(run.round_number, 1)

func test_the_same_seed_plays_the_same_course() -> void:
	assert_eq(_play(1234), _play(1234))
	assert_ne(_play(1234), _play(99), "ein anderer Seed spielt anders")

## Ein schlichter Bot: nimmt das Beste, wirft sonst alles neu, bis die Runde endet.
func _play(seed_value: int) -> Array:
	seed(seed_value)
	var r := GameRun.new_run()
	var e := RoundEngine.new(r)
	var log: Array = []
	e.begin_round()
	for step in 200:
		if e.round_over():
			break
		var result := e.throw()
		log.append([result.get("reason", ""), e.values.duplicate()])
		if e.round_over() or not e.has_rolled:
			continue
		var best := e.best_selection()
		if best.is_empty():
			continue
		var taken := e.take(best)
		log.append([taken.get("key", ""), taken.get("total", 0), r.money, r.energy])
	log.append(e.finish_round().get("won", false))
	log.append(r.money)
	return log

func test_high_flyer_pays_nothing_at_round_end() -> void:
	run.owned_charms.append(Charm.high_flyer())
	engine.begin_round()
	engine.hand_total = run.cumulative_threshold(3)
	var result := engine.finish_round()
	assert_eq(result["money"], GameRun.ROUND_CLEAR_MONEY + 2 * GameRun.OVERCHARGE_MONEY)

func test_interest_penny_counts_the_money_before_the_payout() -> void:
	run.owned_charms.append(Charm.interest_penny())
	engine.begin_round()
	run.money = 25
	engine.hand_total = run.cumulative_threshold(1)
	var result := engine.finish_round()
	assert_eq(result["money"], GameRun.ROUND_CLEAR_MONEY + 2, "$25 vor dem Lohn: +$2, nicht +$3")

## Vorreiter, Zwillingsring und Snake Eyes lesen die ganze Grube: die Auswahl der übrigen Würfel ändert nichts.
func test_pit_charms_ignore_what_is_selected() -> void:
	_fixed_pool([1, 1, 3, 4, 6, 8])
	var cases := {Charm.front_runner(): 23.0, Charm.snake_eyes(): 21.0, Charm.twin_ring(): 2.0}
	for charm: Charm in cases:
		run.owned_charms.assign([charm])
		engine = RoundEngine.new(run)
		engine.begin_round()
		engine.throw()
		var pair := engine.preview(_slots([0, 1]))
		assert_eq(pair["total"], engine.preview(_slots([0, 1, 2, 3, 4, 5]))["total"], charm.id)
		var step: Dictionary = pair["breakdown"]["charm_steps"][0]
		assert_eq(maxf(float(step["base_add"]), float(step["crit_x"])), float(cases[charm]), charm.id)
