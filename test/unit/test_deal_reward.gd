extends GutTest
## Seit der LEITERBAHN legt nur die Boss-Runde Deals aus: drei Boss-Konditionen mit je einer
## Seele, bestanden zahlt sie die Seelen-Stempel. Deal-Karten der Runden 1-5 gibt es nicht mehr.

var run: GameRun

func before_each() -> void:
	run = GameRun.new_run()

func _special_stamp(cell: Dictionary) -> BossStamp:
	return BossStamp.make(BossStamp.PAAR, [StampNet.value_cell(2), cell])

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

func test_the_eyes_grow_with_the_progress_tier() -> void:
	var plain := 0
	var grown := 0
	for i in 40:
		plain += BossStamp.roll_valued(DealClause.Tier.ONE, 5.0, 1.0).eye_total()
		grown += BossStamp.roll_valued(DealClause.Tier.ONE, 5.0, DiceOffer.tier_face_factor(5)).eye_total()
	assert_gt(grown, plain)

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
