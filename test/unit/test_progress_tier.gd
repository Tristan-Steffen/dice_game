extends GutTest
## Tests der Fortschrittsstufe (GameRun.progress_tier): die Abbildung aus der Runde,
## die Leitern, die an ihr hängen, und der Überladungs-Deckel.

func _run(money: int = 0) -> GameRun:
	var run := GameRun.new_run()
	run.money = money
	return run

## Erste Runde der gewünschten Stufe.
func _run_at(tier: int) -> GameRun:
	var run := _run(9999)
	run.round_number = 1 + (tier - 1) * GameRun.ROUNDS_PER_TIER
	return run

func test_the_tier_follows_the_round() -> void:
	assert_eq(GameRun.ROUNDS_PER_TIER, 3)
	var expected := {1: 1, 3: 1, 4: 2, 6: 2, 7: 3, 25: 9, 27: 9, 28: 10, 40: 10, 999: 10}
	var run := _run()
	for round_number: int in expected:
		assert_eq(GameRun.tier_for_round(round_number), int(expected[round_number]),
			"Runde %d" % round_number)
		run.round_number = round_number
		assert_eq(run.progress_tier(), int(expected[round_number]), "Runde %d" % round_number)

func test_the_tier_climbs_with_advance_round() -> void:
	var run := _run()
	for i in 30:
		assert_eq(run.progress_tier(), clampi(1 + (run.round_number - 1) / 3, 1, GameRun.TIER_MAX),
			"Runde %d" % run.round_number)
		run.advance_round()

func test_the_tier_never_drops_below_one() -> void:
	assert_eq(GameRun.tier_for_round(0), 1)
	assert_eq(GameRun.tier_for_round(-4), 1)

func test_rarity_tiers_scale_with_the_tier() -> void:
	assert_eq(_run_at(1).shop_rarity_tier(), 0, "Stufe 1: keine")
	assert_eq(_run_at(6).shop_rarity_tier(), 1, "Stufe 6: ungewöhnlich")
	assert_eq(_run_at(9).shop_rarity_tier(), 2, "Stufe 9: selten")
	assert_eq(_run_at(10).shop_rarity_tier(), 3, "Stufe 10: legendär")

func test_cheap_flipping_from_tier_eight() -> void:
	assert_eq(_run_at(7).shop_flip_fee_factor(), 1.0)
	assert_eq(_run_at(8).shop_flip_fee_factor(), 0.5, "Stufe 8 halbiert die Blätter-Gebühr")

func test_shop_slots_are_fixed_on_every_tier() -> void:
	# Drei Charms und vier Paket-Plätze - die Stufe hebt nur die Qualität.
	for tier in [1, 2, 3, 7, 10]:
		var run := _run_at(tier)
		assert_eq(run.shop_charm_slots(), 3, "Stufe %d: drei Charms" % tier)
		assert_eq(run.shop_pack_places(), 4, "Stufe %d: vier Paket-Plätze" % tier)

func test_overcharge_frame_is_five_from_the_first_tier() -> void:
	var run := _run()
	run.round_goal = 150
	assert_eq(run.overcharge_frame(), 5, "Stufe 1: schon der volle Rahmen")
	assert_eq(run.max_overcharge_stages(), 5)
	assert_eq(run.stages_cleared(4650), 5)
	var p := run.stage_progress(4650)
	assert_eq(p["cleared"], 5)
	assert_eq(p["stage"], 5)
	assert_eq(p["into_stage"], p["stage_size"], "volle Stufe")

func test_the_tier_does_not_move_the_frame() -> void:
	var run := _run_at(7)
	run.round_goal = 150
	assert_eq(run.max_overcharge_stages(), 5, "der Rahmen wächst nicht mit der Stufe")
	assert_eq(run.stages_cleared(4650), 5)

func test_thresholds_crossed_respects_cap() -> void:
	var run := _run()  # Stufe 1, Rahmen 5
	run.round_goal = 150
	# 0 -> 99999 kreuzt genau die fünf Schwellen des Rahmens.
	assert_eq(run.thresholds_crossed(0, 99999).size(), 5)

# --- Block-Streifen (die sechs Runden des Blocks) ----------------------------

func _strip_blinds(run: GameRun) -> Array[int]:
	var blinds: Array[int] = []
	for stop: Dictionary in run.block_strip_state()["stops"]:
		blinds.append(int(stop["blind"]))
	return blinds

func test_the_strip_starts_at_round_one() -> void:
	var run := _run()  # Runde 1, Ziel 225
	# 225, 258,75, 297,6, 342,2, 393,5, 452,5 -> abgerundet auf Vielfache von 5.
	assert_eq(_strip_blinds(run), [225, 255, 295, 340, 390, 450] as Array[int])
	assert_eq(String(run.block_strip_state()["stops"][0]["state"]), GameRun.STOP_NOW)

func test_the_strip_stays_fixed_while_the_position_advances() -> void:
	var run := _run()
	run.advance_round()
	run.advance_round()
	assert_eq(_strip_blinds(run), [225, 255, 295, 340, 390, 450] as Array[int],
		"derselbe Block wie in Runde 1")
	assert_eq(String(run.block_strip_state()["stops"][2]["state"]), GameRun.STOP_NOW)

func test_the_strip_rolls_to_a_fresh_block_after_the_sixth() -> void:
	var run := _run()
	for i in 6:
		run.advance_round()  # -> Runde 7
	var state := run.block_strip_state()
	assert_eq(int(state["block"]), 2)
	assert_eq(int(state["stops"][0]["round"]), 7, "nach dem sechsten Sieg ein frischer Block")
	assert_eq(int(state["stops"][0]["blind"]), run.effective_goal())

func test_past_stops_show_the_played_blind() -> void:
	var run := _run()
	run.sign_clauses([DealClause.QUOTA_SHOCK] as Array[String])
	var played := run.effective_goal()
	run.advance_round()
	assert_eq(_strip_blinds(run)[0], played, "der geschaffte Stop zeigt den gespielten Blind")

# --- Sonderposten im normalen Regal (ab Stufe 8) ------------------------------

## Vor der Schwelle gibt es sie einzig im Hinterzimmer.
func test_the_shelf_carries_no_special_before_its_tier() -> void:
	for tier in range(1, GameRun.SHOP_SPECIAL_TIER):
		assert_eq(_run_at(tier).shop_special_chance(), 0.0, "Stufe %d führt keinen" % tier)

## Ab der Schwelle steigt die Chance mit jeder Stufe - nie fällt sie.
func test_the_special_chance_climbs_with_the_tier() -> void:
	var previous := 0.0
	for tier in range(GameRun.SHOP_SPECIAL_TIER, GameRun.TIER_MAX + 1):
		var chance := _run_at(tier).shop_special_chance()
		assert_gt(chance, previous, "Stufe %d liegt über der vorigen" % tier)
		assert_lte(chance, 1.0, "eine Chance bleibt eine Chance")
		previous = chance

## Eine Runde weit hinter der letzten Stufe behält die Spitzen-Chance.
func test_a_round_beyond_the_cap_keeps_the_top_chance() -> void:
	var top := _run_at(GameRun.TIER_MAX).shop_special_chance()
	var run := _run()
	run.round_number = 999
	assert_eq(run.shop_special_chance(), top)
