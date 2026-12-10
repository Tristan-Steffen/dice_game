extends GutTest
## Deals zahlen KARTEN: jede Deal-Karte trägt eine fertige Belohnungs-Karte (Stempel und
## Ladungen, Wert = Budget der Stufe), gebucht erst am Ende einer GESCHAFFTEN Runde; die
## Boss-Runde zahlt die gezeigte Seele als Seelen-Karte.

var run: GameRun

func before_each() -> void:
	run = GameRun.new_run()

func _clear_round() -> void:
	run.round_points = run.cumulative_threshold(1)

func _special_stamp(cell: Dictionary) -> BossStamp:
	return BossStamp.make(BossStamp.PAAR, [StampNet.value_cell(2), cell])

func test_there_is_no_boss_die_any_more() -> void:
	assert_false("boss_die" in run)
	assert_false(run.has_signal("boss_die_changed"))
	assert_false(run.has_method("stamp_preview"))
	assert_false("pending_dice" in run, "der Vorrat ist fest")

func test_the_offer_has_three_tiers_with_reward_cards() -> void:
	for i in 60:
		run.roll_route_offers()
		assert_eq(run.route_offers.size(), 3)
		for slot in 3:
			var card := run.route_offers[slot]
			assert_eq(int(card[GameRun.CARD_TIER]), int(GameRun.OFFER_TIERS[slot]))
			var reward: Pack = card[GameRun.CARD_REWARD]
			assert_not_null(reward)
			assert_not_null(reward.stamp)
			assert_between(reward.charges_max, 1, 3)
			assert_eq(reward.charges, reward.charges_max)
			assert_eq(reward.tier, int(GameRun.DEAL_CARD_TIERS[GameRun.OFFER_TIERS[slot]]))
			if slot == 0:
				assert_lt(reward.charges_max, 3, "Standard trägt nie drei Ladungen")
			var treat := bool(card[GameRun.CARD_TREAT])
			assert_eq((card[GameRun.CARD_MALUS] as Array).size(), 0 if treat else 1)

func test_the_card_value_meets_the_budget_of_its_tier() -> void:
	for tier: int in GameRun.OFFER_TIERS:
		for i in 80:
			var card := run.roll_deal_reward(tier)
			assert_almost_eq(GameRun.deal_card_value(card), GameRun.deal_budget(tier), 1.2,
				"Stufe %d: Wert = Budget" % tier)

func test_the_stamp_value_is_the_budget_over_the_charge_factor() -> void:
	for amount in [1, 2, 3]:
		var target := GameRun.deal_budget(DealClause.Tier.THREE) / float(GameRun.DEAL_CHARGE_FACTORS[amount])
		for i in 60:
			var stamp := BossStamp.roll_valued(DealClause.Tier.THREE, target)
			assert_almost_eq(float(stamp.value()), target, 0.5)

func test_three_charges_hit_weaker_but_sum_stronger() -> void:
	var budget := GameRun.deal_budget(DealClause.Tier.THREE)
	for i in 40:
		var one := BossStamp.roll_valued(DealClause.Tier.THREE, budget / float(GameRun.DEAL_CHARGE_FACTORS[1]))
		var three := BossStamp.roll_valued(DealClause.Tier.THREE, budget / float(GameRun.DEAL_CHARGE_FACTORS[3]))
		assert_lt(three.value(), one.value(), "je Schlag schwächer")
		assert_gt(three.value() * 3, one.value(), "in der Summe stärker")

func test_the_eyes_grow_with_the_progress_tier() -> void:
	var plain := 0
	var grown := 0
	for i in 40:
		plain += BossStamp.roll_valued(DealClause.Tier.ONE, 5.0, 1.0).eye_total()
		grown += BossStamp.roll_valued(DealClause.Tier.ONE, 5.0, DiceOffer.tier_face_factor(5)).eye_total()
	assert_gt(grown, plain)

func test_the_sort_follows_the_cells() -> void:
	var number := Pack.deal_card(BossStamp.make(BossStamp.PUNKT, [StampNet.value_cell(4)]), 1)
	assert_eq(Pack.shelf_of(number), Engraving.CATEGORY_NUMBER)
	var material := Pack.deal_card(_special_stamp(StampNet.material_cell(DieMaterial.all()[0].id)), 1)
	assert_eq(Pack.shelf_of(material), Engraving.CATEGORY_MATERIAL)
	var rune_stamp := BossStamp.make(BossStamp.LINIE3, [StampNet.value_cell(2),
		StampNet.material_cell(DieMaterial.all()[0].id), StampNet.rune_cell(Rune.all()[0].id)])
	assert_eq(Pack.shelf_of(Pack.deal_card(rune_stamp, 2)), Engraving.CATEGORY_DICE)
	for cell in [StampNet.dope_cell(), StampNet.factor_cell(2), BossStamp.pointer_cell(Vector2i(1, 0))]:
		var card := Pack.deal_card(_special_stamp(cell), 1)
		assert_eq(Pack.shelf_of(card), Pack.SHELF_SPECIAL)
		assert_false(card.blind_allowed(), "Sonderbestand nur genau")

func test_a_knebel_may_dope_without_a_boss_die() -> void:
	var doped := false
	for i in 400:
		var stamp := BossStamp.roll_valued(DealClause.Tier.THREE, GameRun.deal_budget(DealClause.Tier.THREE))
		for entry in stamp.cells:
			if StampNet.kind_of(entry["cell"]) == StampNet.KIND_DOPE:
				doped = true
	assert_true(doped, "die Veredelung ist immer erlaubt")

func test_signing_remembers_the_card_without_booking_it() -> void:
	var reward: Pack = run.route_offers[1][GameRun.CARD_REWARD]
	var packs := run.owned_packs.size()
	assert_true(run.take_route(1))
	assert_same(run.signed_reward, reward)
	assert_eq(run.owned_packs.size(), packs, "die Karte kommt erst nach der Runde")
	assert_true(run.route_offers.is_empty())

func test_the_reward_comes_only_after_a_cleared_round() -> void:
	assert_true(run.take_route(0))
	assert_null(run.grant_deal_reward(), "nicht geschafft = keine Karte")
	_clear_round()
	var card := run.grant_deal_reward()
	assert_not_null(card)
	assert_true(run.owned_packs.has(card))
	assert_gt(card.pack_uid, 0)
	assert_null(run.signed_reward)
	assert_null(run.grant_deal_reward(), "nur einmal")

func test_the_next_round_forgets_an_ungranted_card() -> void:
	assert_true(run.take_route(2))
	run.advance_round()
	assert_null(run.signed_reward)

func test_the_boss_round_offers_three_souls_and_no_card() -> void:
	run.round_number = GameRun.GOAL_BLOCK
	for i in 20:
		run.roll_route_offers()
		var souls: Array[String] = []
		for card: Dictionary in run.route_offers:
			assert_true(bool(card[GameRun.CARD_BOSS]))
			assert_false(card.has(GameRun.CARD_REWARD), "Boss-Karten tragen keine Belohnungs-Karte")
			var soul := String(card[GameRun.CARD_SOUL])
			assert_true(Essence.is_valid_id(soul))
			assert_false(souls.has(soul), "drei verschiedene Seelen")
			souls.append(soul)

func test_the_boss_pays_the_shown_soul() -> void:
	run.round_number = GameRun.GOAL_BLOCK
	run.roll_route_offers()
	var soul := String(run.route_offers[1][GameRun.CARD_SOUL])
	assert_true(run.take_route(1))
	assert_null(run.signed_reward)
	var card := run.grant_stress_reward()
	assert_not_null(card)
	assert_eq(card.essence_id, soul)
	assert_true(card.targets_die())
	assert_true(run.owned_packs.has(card))
	assert_true(run.owned_essence_ids().has(soul), "die Karte zählt als Besitz")

func test_the_view_carries_the_reward() -> void:
	var view := run.route_view_state()
	for card: Dictionary in view["cards"]:
		assert_false(card.has("stamp"))
		var reward: Dictionary = card["reward"]
		assert_true(reward["pack"] is Pack)
		assert_eq(String(reward["name"]), (reward["pack"] as Pack).display_name)
		assert_true(Pack.SHELF_ORDER.has(String(reward["sort"])))
		assert_false((reward["stamp"] as Dictionary).is_empty())
		assert_false((reward["stamp"] as Dictionary).has("placements"))
		assert_true(String(reward["line"]).contains("Ladung"))
		assert_true(card["soul"].is_empty())
	run.round_number = GameRun.GOAL_BLOCK
	run.roll_route_offers()
	for card: Dictionary in run.route_view_state()["cards"]:
		assert_true((card["reward"] as Dictionary).is_empty())
		assert_false((card["soul"] as Dictionary).is_empty())

func test_the_strip_keeps_the_tier_without_a_boss_sum() -> void:
	assert_true(run.take_route(2))
	var strip := run.block_strip_state()
	assert_false(strip.has("boss_sum"))
	assert_eq(int((strip["stops"][0] as Dictionary)["tier"]), int(DealClause.Tier.THREE))
	assert_eq(int((strip["stops"][1] as Dictionary)["tier"]), -1)

func test_the_overcharge_frame_is_fixed() -> void:
	assert_true(run.take_route(2))
	assert_eq(run.overcharge_frame(), GameRun.OVERCHARGE_STAGES)

func test_a_headless_run_over_three_blocks() -> void:
	for block in 3:
		var deal_cards := 0
		var souls := 0
		for i in GameRun.GOAL_BLOCK:
			assert_true(run.take_route(block % 3))
			_clear_round()
			if run.grant_deal_reward() != null:
				deal_cards += 1
			if run.is_boss_round():
				run.settle_block_deals()
				if run.grant_stress_reward() != null:
					souls += 1
			run.advance_round()
		assert_eq(deal_cards, GameRun.GOAL_BLOCK - 1, "Block %d: fünf Deal-Karten" % (block + 1))
		assert_eq(souls, 1, "und eine Seelen-Karte")
		assert_true(run.block_log.is_empty(), "das Block-Log leert mit dem Blockwechsel")
