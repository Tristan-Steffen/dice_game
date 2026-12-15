extends GutTest
## Die SCHALTUNGEN: je Schaltung ihr Haken, Löten, Verfall am Aktwechsel, der Schalter.

var run: GameRun

func before_each() -> void:
	run = GameRun.new_run()
	run.route_offers.clear()

func _on(circuit_id: String) -> void:
	run.akt_circuits[0] = circuit_id

func _card(charges := 1) -> Pack:
	var pack := Pack.number_pack()
	pack.stamp = BossStamp.make(BossStamp.PUNKT, [StampNet.value_cell(1)])
	pack.charges = charges
	pack.charges_max = charges
	return run.grant_pack(pack)

func _precise(pack: Pack) -> Dictionary:
	return {"uid": pack.pack_uid, "mode": GameRun.PRESS_PRECISE, "col": 0, "row": 0, "cell": 0, "turns": 0}

func _blind(pack: Pack) -> Dictionary:
	return {"uid": pack.pack_uid, "mode": GameRun.PRESS_BLIND}

# --- Katalog -------------------------------------------------------------------------

func test_catalog_ids_are_unique_and_found() -> void:
	var seen := {}
	for c in Circuit.all():
		assert_false(seen.has(c.id), c.id)
		seen[c.id] = true
		assert_same(Circuit.by_id(c.id), Circuit.by_id(c.id))
		assert_ne(c.display_name, "")
		assert_ne(c.text, "")
	assert_false(seen.has("double_port"), "der Doppel-Port kommt erst in Welle 4")

func test_every_klass_fills_a_lane_of_five() -> void:
	for k in Circuit.KLASSES:
		assert_gte(Circuit.ids_for_klass(k).size(), GameRun.PATH_ROWS, "Klasse %d" % k)

func test_block_twice_lies_out_nowhere() -> void:
	assert_true(Circuit.NOT_OFFERED.has(Circuit.BLOCK_TWICE))
	for k in Circuit.KLASSES:
		assert_false(Circuit.ids_for_klass(k).has(Circuit.BLOCK_TWICE), "Klasse %d" % k)
	for seed_value in 20:
		var fresh := GameRun.new_run()
		var rng := RandomNumberGenerator.new()
		rng.seed = seed_value
		fresh.roll_path_map(rng)
		for line: Array in fresh.path_map.get("nodes", []):
			for node: Dictionary in line:
				assert_ne(String(node["circuit"]), Circuit.BLOCK_TWICE)
	assert_not_null(Circuit.by_id(Circuit.BLOCK_TWICE), "der Haken bleibt im Katalog")

func test_combo_labels_mirror_dice_scoring() -> void:
	assert_eq(Circuit.COMBO_LABELS.size(), DiceScoring.CATEGORIES.size())
	for cat: Dictionary in DiceScoring.CATEGORIES:
		assert_eq(Circuit.COMBO_LABELS.get(cat["key"]), cat["label"])
		assert_true(Circuit.COMBO_KLASS.has(cat["key"]))

# --- Haken ---------------------------------------------------------------------------

func test_second_press_adds_a_press() -> void:
	assert_eq(run.press_limit(), 1)
	_on(Circuit.SECOND_PRESS)
	assert_eq(run.press_limit(), 2)

func test_ash_pays_for_every_burned_card() -> void:
	_on(Circuit.ASH_PAYS)
	var card := _card(1)
	var money := run.money
	var result := run.press_cards([_precise(card)], 0)
	assert_eq((result["burned"] as Array).size(), 1)
	assert_eq(int(result["ash"]), Circuit.ASH_MONEY)
	assert_eq(run.money, money + Circuit.ASH_MONEY)

func test_no_ash_without_the_circuit() -> void:
	var card := _card(1)
	var money := run.money
	var result := run.press_cards([_precise(card)], 0)
	assert_eq(int(result["ash"]), 0)
	assert_eq(run.money, money)

func test_block_twice_plays_block_one_twice_and_rests_block_five() -> void:
	for k in 5:
		assert_eq(run.hand_block(k), k)
	_on(Circuit.BLOCK_TWICE)
	var want := [0, 0, 1, 2, 3]
	for k in 5:
		assert_eq(run.hand_block(k), want[k], "Hand %d" % (k + 1))
	assert_eq(run.hand_block(5), -1)
	var blocks := run.round_blocks()
	assert_eq(blocks.size(), 5)
	for k in 5:
		assert_same(blocks[k][0], run.owned_pool[want[k] * GameRun.BLOCK_SIZE])

func test_free_restock_makes_the_first_restock_free() -> void:
	run.money = 100
	var shop := ShopController.new()
	add_child_autofree(shop)
	shop.size = SecretShopView.UNITS * 37.5
	shop.run = run
	shop.refresh()
	shop.open()
	assert_eq(shop.next_restock_fee(), ShopController.FLIP_FEE_BASE)
	_on(Circuit.FREE_RESTOCK)
	assert_eq(shop.next_restock_fee(), 0)
	assert_true(shop.restock())
	assert_eq(run.money, 100)
	assert_gt(shop.next_restock_fee(), 0, "nur der erste je Besuch")

func test_restock_key_says_free_while_the_circuit_covers_it() -> void:
	run.money = 100
	var shop := ShopController.new()
	add_child_autofree(shop)
	shop.size = SecretShopView.UNITS * 37.5
	shop.run = run
	shop.refresh()
	shop.open()
	assert_eq(String(shop.key_state("key_restock")["price"]), "$%d" % ShopController.FLIP_FEE_BASE)
	_on(Circuit.FREE_RESTOCK)
	assert_eq(String(shop.key_state("key_restock")["price"]), ShopController.FREE_TEXT)
	assert_true(shop.restock())
	assert_ne(String(shop.key_state("key_restock")["price"]), ShopController.FREE_TEXT)

func test_press_key_counts_the_second_press() -> void:
	var bench := PressBenchView.new()
	add_child_autofree(bench)
	bench.set_run(run)
	assert_eq(bench.press_title(), PressBenchView.PRESS_TEXT)
	_on(Circuit.SECOND_PRESS)
	assert_eq(bench.press_title(), PressBenchView.PRESS_COUNT_TEXT % [1, 2])
	run.presses_this_round = 1
	assert_eq(bench.press_title(), PressBenchView.PRESS_COUNT_TEXT % [2, 2])

func test_free_secret_reroll_shows_zero() -> void:
	var market := SecretShopView.new()
	add_child_autofree(market)
	market.run = run
	_on(Circuit.FREE_REROLL)
	assert_eq(String(market.reroll_state(0)["price"]), "0")

func test_free_reroll_once_per_round() -> void:
	_on(Circuit.FREE_REROLL)
	run.energy = 0
	assert_eq(run.secret_reroll_cost(), 0)
	assert_true(run.reroll_secret_offer(0))
	assert_eq(run.secret_reroll_cost(), GameRun.SECRET_REROLL_BASE)
	assert_false(run.reroll_secret_offer(0), "ohne Energie kein zweiter")
	run.advance_round()
	run.akt_circuits[run.path_round_row()] = Circuit.FREE_REROLL
	assert_eq(run.secret_reroll_cost(), 0, "die nächste Runde zählt neu")

func test_overshoot_mints_energy_and_raises_the_blind() -> void:
	var goal := run.effective_goal()
	assert_eq(run.energy_per_stage(), 1)
	_on(Circuit.OVERSHOOT)
	assert_eq(run.energy_per_stage(), 1 + Circuit.OVERSHOOT_ENERGY)
	assert_eq(run.effective_goal(), roundi(goal * (1.0 + Circuit.OVERSHOOT_BLIND)))

func test_bet_bonus_lifts_side_bet_payout() -> void:
	assert_eq(run.side_bet_payout_factor(), 1.0)
	_on(Circuit.BET_BONUS)
	assert_almost_eq(run.side_bet_payout_factor(), Circuit.BET_BONUS_FACTOR, 0.0001)

func test_overload_adds_a_charge_and_an_energy_per_card() -> void:
	var card := _card(1)
	assert_eq(run.discharge_cost([_blind(card)]), GameRun.PRESS_DISCHARGE_ENERGY)
	assert_eq(run.discharge_shots(card), 1)
	_on(Circuit.OVERLOAD)
	assert_eq(run.discharge_cost([_blind(card)]), GameRun.PRESS_DISCHARGE_ENERGY + Circuit.OVERLOAD_ENERGY)
	assert_eq(run.discharge_shots(card), GameRun.blind_count(1 + Circuit.OVERLOAD_CHARGES))
	run.energy = 5
	run.station = Station.DISCHARGER
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var result := run.press_cards([_blind(card)], 0, rng)
	assert_eq((result["steps"] as Array).size(), 4)
	assert_eq(run.energy, 5 - 2)

func test_combo_families_feed_the_scoring_ctx_but_not_the_growth() -> void:
	_on(Circuit.family_id(Circuit.COMBO_MULT, DiceScoring.FULL_HOUSE))
	run.akt_circuits[1] = Circuit.family_id(Circuit.COMBO_BASE, DiceScoring.TWO_KIND)
	var growth := run.scoring_combo_growth()
	assert_eq(growth[DiceScoring.FULL_HOUSE], Vector2i(0, Circuit.combo_mult_amount(DiceScoring.FULL_HOUSE)))
	assert_eq(growth[DiceScoring.TWO_KIND], Vector2i(Circuit.combo_base_amount(DiceScoring.TWO_KIND), 0))
	assert_eq(run.growth_of(DiceScoring.FULL_HOUSE), Vector2i.ZERO, "gebucht wird nichts")
	var ctx := {DiceScoring.CTX_COMBO_GROWTH: growth}
	assert_eq(DiceScoring.combo_growth_in(ctx, DiceScoring.FULL_HOUSE).y, 4)

func test_combo_mult_raises_the_round_engine_score() -> void:
	var engine := RoundEngine.new(run)
	assert_eq(engine.score_ctx()[DiceScoring.CTX_COMBO_GROWTH], {})
	_on(Circuit.family_id(Circuit.COMBO_MULT, DiceScoring.TWO_KIND))
	assert_eq(DiceScoring.combo_growth_in(engine.score_ctx(), DiceScoring.TWO_KIND),
		Vector2i(0, Circuit.combo_mult_amount(DiceScoring.TWO_KIND)))

func test_wage_for_a_taken_hand() -> void:
	assert_eq(run.hand_wage(), 0)
	_on(Circuit.family_id(Circuit.WAGE, Circuit.WAGE_HAND))
	assert_eq(run.hand_wage(), Circuit.wage_money(Circuit.WAGE_HAND))

func test_wage_for_a_fumble() -> void:
	_on(Circuit.family_id(Circuit.WAGE, Circuit.WAGE_FUMBLE))
	var money := run.money
	run.note_fumble(false)
	assert_eq(run.money, money + Circuit.wage_money(Circuit.WAGE_FUMBLE))

func test_interest_pays_a_dollar_per_ten() -> void:
	run.money = 47
	assert_eq(run.interest_income(), 0)
	_on(Circuit.INTEREST)
	assert_eq(run.interest_income(), 47 / Circuit.INTEREST_PER)

func test_leftover_pays_per_unused_die() -> void:
	assert_eq(run.deal_unused_die_bonus(), 0)
	_on(Circuit.LEFTOVER)
	assert_eq(run.deal_unused_die_bonus(), Circuit.LEFTOVER_MONEY)

func test_payout_bonus_lifts_the_round_payout() -> void:
	assert_almost_eq(run.round_payout_factor(), 1.0, 0.0001)
	_on(Circuit.PAYOUT_BONUS)
	assert_almost_eq(run.round_payout_factor(), Circuit.PAYOUT_BONUS_FACTOR, 0.0001)

func test_fence_cuts_secret_prices_never_below_one() -> void:
	var offer := {GameRun.OFFER_KIND: GameRun.KIND_CHARM, GameRun.OFFER_PRICE: 4}
	var plain := run.secret_offer_price(offer)
	_on(Circuit.FENCE)
	assert_eq(run.secret_offer_price(offer), maxi(1, plain - Circuit.FENCE_CUT))
	offer[GameRun.OFFER_PRICE] = 1
	assert_eq(run.secret_offer_price(offer), 1)

func test_module_discount_cuts_module_packs() -> void:
	var module_pack := ModulePack.make(ModulePack.GRADE_COMMON)
	var plain := run.module_pack_shop_price(module_pack)
	_on(Circuit.MODULE_DISCOUNT)
	assert_eq(run.module_pack_shop_price(module_pack),
		run.shop_price(maxi(1, roundi(CharmEffects.part_price(module_pack.price, run.charm_ids())
		* Circuit.MODULE_DISCOUNT_FACTOR))))
	assert_lt(run.module_pack_shop_price(module_pack), plain)

# --- Leiterbahn, Löten, Verfall --------------------------------------------------------

func _path_run() -> GameRun:
	var r := GameRun.new_run()
	return r

func _play_akt(r: GameRun) -> void:
	for i in 5:
		assert_true(r.take_path(r.path_reachable()[0]))
		r.advance_round()

func test_take_path_books_malus_and_circuit() -> void:
	run = _path_run()
	var node: Dictionary = run.path_map["nodes"][0][2]
	assert_true(run.take_path(2))
	assert_eq(run.akt_circuits[0], String(node["circuit"]))
	assert_true(run.circuit_active(String(node["circuit"])))
	assert_eq(String(run.active_deals.back()["id"]), String(node["malus"]))
	assert_eq(int(run.block_log[1]["tier"]), int(DealClause.Tier.THREE))

func test_invalid_take_path_books_nothing() -> void:
	run = _path_run()
	run.path_map["nodes"][0][0]["links"] = [0] as Array[int]
	assert_false(run.take_path(5), "keine Bahn")
	assert_false(run.take_path(-1))
	assert_true(run.take_path(0))
	run.advance_round()
	var deals := run.active_deals.size()
	var circuits := run.akt_circuits.duplicate()
	assert_false(run.take_path(2), "nicht erreichbar")
	assert_eq(run.active_deals.size(), deals)
	assert_eq(run.akt_circuits, circuits)
	assert_eq(run.path_at, Vector2i(0, 0))
	assert_true(run.take_path(0))
	assert_false(run.take_path(0), "die Runde hat schon ihren Knoten")

func test_take_path_refuses_with_the_switch_off() -> void:
	run.path_enabled = false
	run.akt_circuits = ["", "", "", "", ""] as Array[String]
	assert_false(run.take_path(0))
	assert_eq(run.akt_circuits, ["", "", "", "", ""] as Array[String])

func test_a_new_run_plays_the_path() -> void:
	var r := GameRun.new_run()
	assert_true(r.path_enabled)
	assert_false(r.path_map.is_empty())
	assert_true(r.path_pending())
	assert_true(r.route_offers.is_empty())

func test_switch_on_lays_out_nothing_in_rounds_one_to_five() -> void:
	run = _path_run()
	assert_true(run.route_offers.is_empty())
	var engine := RoundEngine.new(run)
	engine.begin_round()
	assert_true(engine.route_pending, "ein Knoten ist offen")
	assert_true(engine.sign_path(1))
	assert_false(engine.route_pending)
	assert_false("signed_reward" in run, "keine Belohnungs-Karte")

func test_enable_path_mid_run_clears_the_offer() -> void:
	run.route_offers = [{GameRun.CARD_TIER: DealClause.Tier.ONE}]
	run.enable_path()
	assert_true(run.route_offers.is_empty())
	assert_true(run.path_pending())

func test_boss_pass_asks_for_solder_and_solder_keeps_one() -> void:
	run = _path_run()
	_play_akt(run)
	assert_true(run.is_boss_round())
	var akt := run.akt_circuits.duplicate()
	run.grant_stress_reward()
	assert_true(run.solder_pending)
	assert_eq(run.solder_candidates(), [0, 1, 2, 4] as Array[int], "Reihe 4 trägt eine Station")
	assert_false(run.solder(7), "keine solche Reihe")
	assert_true(run.solder(2))
	assert_eq(run.permanent_circuits[0], akt[2])
	assert_false(run.solder_pending)
	assert_eq(run.akt_circuits, ["", "", "", "", ""] as Array[String], "die übrigen verfallen")
	assert_true(run.circuit_active(akt[2]))
	assert_false(run.solder(1), "nur einmal")
	run.advance_round()
	assert_true(run.circuit_active(akt[2]), "gelötet bleibt")
	for line: Array in run.path_map["nodes"]:
		for node: Dictionary in line:
			assert_ne(String(node["circuit"]), akt[2], "liegt nicht mehr aus")

func test_akt_circuits_expire_at_the_akt_change() -> void:
	run = _path_run()
	_play_akt(run)
	assert_eq(run.akt_circuits.count(""), 1, "nur die Stations-Reihe ist leer")
	run.grant_stress_reward()
	run.advance_round()  # ohne Löten
	assert_eq(run.akt_circuits, ["", "", "", "", ""] as Array[String])
	assert_false(run.solder_pending)
	assert_eq(run.permanent_circuits, ["", "", "", ""] as Array[String])

func test_switch_off_boss_pass_never_solders() -> void:
	run.grant_stress_reward()
	assert_false(run.solder_pending)

func test_circuits_changed_fires_on_take_and_solder() -> void:
	run = _path_run()
	watch_signals(run)
	assert_true(run.take_path(0))
	assert_signal_emitted(run, "circuits_changed")
