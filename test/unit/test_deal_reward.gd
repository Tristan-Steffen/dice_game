extends GutTest
## Seit der LEITERBAHN legt nur die Boss-Runde Deals aus: drei Boss-Konditionen mit je einer
## Seele, bestanden zahlt sie die Seelen-Stempel. Deal-Karten der Runden 1-5 gibt es nicht mehr.

var run: GameRun

func before_each() -> void:
	run = GameRun.new_run()

func _to_boss_round() -> void:
	run.round_number = GameRun.GOAL_BLOCK
	run.roll_route_offers()

func test_there_is_no_boss_die_any_more() -> void:
	assert_false("boss_die" in run)
	assert_false(run.has_signal("boss_die_changed"))
	assert_false(run.has_method("stamp_preview"))
	assert_false("pending_dice" in run, "der Vorrat ist fest")

func test_the_deal_rewards_are_gone() -> void:
	assert_false("signed_reward" in run)
	assert_false(run.has_method("grant_deal_reward"))
	assert_false(run.has_method("roll_deal_reward"))
	assert_false(run.has_method("treat_chance"))

func test_normal_rounds_lay_out_no_deals() -> void:
	assert_true(run.route_offers.is_empty(), "Runde 1 wählt einen Knoten")
	assert_true(run.path_pending())
	for r in range(1, GameRun.GOAL_BLOCK):
		run.round_number = r
		run.roll_route_offers()
		assert_true(run.route_offers.is_empty(), "Runde %d ohne Deal" % r)

func test_the_boss_round_offers_three_souls() -> void:
	run.round_number = GameRun.GOAL_BLOCK
	for i in 20:
		run.roll_route_offers()
		var souls: Array[String] = []
		for card: Dictionary in run.route_offers:
			assert_true(bool(card[GameRun.CARD_BOSS]))
			var soul := String(card[GameRun.CARD_SOUL])
			assert_true(Essence.is_valid_id(soul))
			assert_false(souls.has(soul), "drei verschiedene Seelen")
			souls.append(soul)

func test_the_boss_pays_the_shown_soul() -> void:
	_to_boss_round()
	var soul := String(run.route_offers[1][GameRun.CARD_SOUL])
	assert_true(run.take_route(1))
	var card := run.grant_stress_reward()
	assert_not_null(card)
	assert_eq(card.essence_id, soul)
	assert_true(card.targets_die())
	assert_true(run.owned_packs.has(card))
	assert_true(run.owned_essence_ids().has(soul), "die Karte zählt als Besitz")

func test_the_boss_view_carries_the_soul() -> void:
	_to_boss_round()
	for card: Dictionary in run.route_view_state()["cards"]:
		assert_false(card.has("reward"))
		assert_false((card["soul"] as Dictionary).is_empty())

func test_the_overcharge_frame_is_fixed() -> void:
	_to_boss_round()
	assert_true(run.take_route(2))
	assert_eq(run.overcharge_frame(), GameRun.OVERCHARGE_STAGES)
