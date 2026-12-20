extends GutTest
## Punkte sind float bis ~1.8e308, darüber INF („inf“); nie Vorzeichensprung, nie NaN.

func _ids(n: int) -> Array[String]:
	var ids: Array[String] = []
	for i in n:
		ids.append(Charm.CULT_OF_ONE)
	return ids

func _ones() -> Array[int]:
	var dice: Array[int] = [1, 1, 1, 1, 1, 1]
	return dice

func test_format_points_below_threshold_is_whole_number() -> void:
	assert_eq(ScoreBreakdown.format_points(0.0), "0")
	assert_eq(ScoreBreakdown.format_points(1234.0), "1234")
	assert_eq(ScoreBreakdown.format_points(99999999999.0), "99999999999")

func test_format_points_scientific_from_1e11() -> void:
	assert_eq(ScoreBreakdown.format_points(1.0e11), "1.00e11")
	assert_eq(ScoreBreakdown.format_points(1.234e45), "1.23e45")
	assert_eq(ScoreBreakdown.format_points(9.999e20), "1.00e21", "Rundung kippt in die nächste Potenz")
	assert_eq(ScoreBreakdown.format_points(1.7e308), "1.70e308")

func test_format_points_inf_and_nan() -> void:
	assert_eq(ScoreBreakdown.format_points(INF), "inf")
	assert_eq(ScoreBreakdown.format_points(-INF), "-inf")
	assert_eq(ScoreBreakdown.format_points(NAN), "0", "nie nan")
	assert_eq(ScoreBreakdown.format_number(INF), "inf")
	assert_eq(ScoreBreakdown.format_number(2.5e20), "2.50e20")
	assert_eq(BigNumber.short(INF), "inf")

func test_merge_points_never_nan() -> void:
	assert_eq(DiceScoring.merge_points(0, INF), 0.0, "Basis 0 bleibt 0")
	assert_true(is_inf(DiceScoring.merge_points(5, INF)))
	assert_true(is_inf(DiceScoring.merge_points(5, INF, 0.0)), "INF × 0 wird nicht NaN")
	assert_true(is_inf(DiceScoring.merge_points(5, 1.0e200, 1.0e200)))
	assert_eq(DiceScoring.merge_points(3, 2.5), 8.0, "aufgerundet")

func test_scoring_past_int64_keeps_its_sign() -> void:
	var ids := _ids(11)  # 64^11 ≈ 7e19 > int64
	var key := DiceScoring.SIX_KIND
	var score := DiceScoring.score_category(key, _ones(), ids)
	assert_gt(score, 1.0e19)
	assert_false(is_inf(score))
	var breakdown := ScoreBreakdown.build(key, _ones(), ids)
	assert_eq(float(breakdown["total"]), score, "Schrittliste == Wertung")
	assert_eq(DiceScoring.best_hand(_ones(), ids)["score"], score)

func test_scoring_past_1e308_is_inf() -> void:
	var ids := _ids(200)  # 2^1200
	var key := DiceScoring.SIX_KIND
	var score := DiceScoring.score_category(key, _ones(), ids)
	assert_true(is_inf(score))
	assert_eq(ScoreBreakdown.format_points(score), "inf")
	var breakdown := ScoreBreakdown.build(key, _ones(), ids)
	assert_true(is_inf(float(breakdown["total"])))
	assert_false(is_nan(float(breakdown["merge_total"])))

func test_bars_and_blind_with_inf() -> void:
	var run := GameRun.new_run()
	run.round_goal = 400
	assert_eq(run.stages_cleared(INF), GameRun.STAGE_GUARD, "INF füllt nur bis zum Deckel")
	assert_eq(run.thresholds_crossed(0.0, INF).size(), GameRun.STAGE_GUARD)
	assert_true(INF >= float(run.effective_goal()))
	var receipts := run.pay_overcharge(0.0, INF)
	assert_eq(receipts.size(), GameRun.STAGE_GUARD)
	assert_eq(run.bars_paid, GameRun.STAGE_GUARD)
	assert_eq(run.pay_overcharge(INF, INF).size(), 0, "nichts doppelt")
	var gems := run.pay_hand_gems(INF)
	assert_gt(int(gems["value"]), 0, "INF zahlt endlich viele Gems")
	assert_eq(Pot.value_of(gems["added"]), int(gems["value"]))
	var p := run.stage_progress(INF)
	assert_false(is_nan(float(p["into_stage"])))

func test_huge_points_stay_finite_in_bars() -> void:
	var run := GameRun.new_run()
	run.round_goal = 400
	var cleared := run.stages_cleared(1.0e25)
	assert_gt(cleared, 30)
	run.round_goal = 100000000000000000
	assert_gt(run.cumulative_threshold(GameRun.STAGE_GUARD), 1.0e19, "Schwellen sprengen kein int64")
	assert_gt(run.stage_size(GameRun.STAGE_GUARD), 1.0e19)

func test_fumble_and_round_end_with_inf() -> void:
	var run := GameRun.new_run()
	run.round_goal = 400
	assert_true(is_inf(run.fumble_points(INF)))
	run.round_points = INF
	var booking := run.book_fumble(false)
	assert_false(is_nan(float(booking["points"])))
	assert_false(is_nan(float(booking["lost_points"])))
	run.round_points = INF
	run.advance_round()
	assert_true(is_inf(run.round_scores[-1]))
	assert_false(is_nan(run.typical_score()))
	assert_eq(run.round_points, 0.0)

func test_blind_clamps_before_int64() -> void:
	assert_gt(GameRun.floor_to_blind(1.0e30), 0)
	assert_gt(GameRun.floor_to_blind(INF), 0)
	assert_eq(GameRun.floor_to_blind(1.0e30), GameRun.floor_to_blind(GameRun.MAX_BLIND))

func _floors(n: int) -> Array[String]:
	var ids: Array[String] = []
	for i in n:
		ids.append(Charm.DOUBLE_BOTTOM)
	return ids

func test_base_past_int64_stays_float() -> void:
	var ids := _floors(45)  # 3^45 ≈ 3e21 > int64
	var key := DiceScoring.SIX_KIND
	var preview := DiceScoring.base_and_mult(key, _ones(), ids)
	assert_gt(preview[0], 1.0e21, "Basis läuft über int64 ohne Vorzeichensprung")
	var breakdown := ScoreBreakdown.build(key, _ones(), ids)
	assert_eq(float(breakdown["base"]), preview[0], "Schrittliste == Vorschau")
	assert_eq(float(breakdown["total"]), DiceScoring.score_category(key, _ones(), ids))

func test_base_and_mult_preview_is_float64() -> void:
	# Vector2 trüge nur ~3.4e38; die Vorschau muß bis 1e308 halten.
	var ids := _floors(300)  # 3^300 ≈ 1.4e143
	var preview := DiceScoring.base_and_mult(DiceScoring.SIX_KIND, _ones(), ids)
	assert_gt(preview[0], 1.0e140)
	assert_false(is_inf(preview[0]))
	var mult_ids := _ids(150)  # Mult ≈ 2^900
	var mult_preview := DiceScoring.base_and_mult(DiceScoring.SIX_KIND, _ones(), mult_ids)
	assert_gt(mult_preview[1], 1.0e200, "Mult hält über 3.4e38")
	assert_false(is_inf(mult_preview[1]))

func test_base_past_1e308_is_inf_and_scores_inf() -> void:
	var ids := _floors(700)  # 3^700 > 1e308
	var preview := DiceScoring.base_and_mult(DiceScoring.SIX_KIND, _ones(), ids)
	assert_true(is_inf(preview[0]))
	assert_true(is_inf(DiceScoring.score_category(DiceScoring.SIX_KIND, _ones(), ids)))
	assert_eq(ScoreBreakdown.format_number(preview[0]), "inf")
