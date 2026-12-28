extends GutTest
## Stage: Durchgänge, Stopp, Regeln, Ziel, Chancen, Ende, ohne GameRun.

func _stage(goal := 600, quota := 1) -> Stage:
	return Stage.new(goal, quota, _slots(3))

func _slots(count: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for k in count:
		out.append({"kind": "abcdefgh"[k], "big": k == count - 1, "count": 2 if k == count - 1 else 1})
	return out

func _rules(ids: Array) -> Array[BarRule]:
	var out: Array[BarRule] = []
	for id: String in ids:
		out.append(BarRule.make(id))
	return out

func _kinds(items: Array) -> Array:
	return items.map(func(item: Dictionary) -> String: return item["kind"])

## Die Mitte ist einmal voll.
func _after_a_run(goal := 600, quota := 2) -> Stage:
	var stage := _stage(goal, quota)
	stage.assign(Stage.CENTER, goal)
	return stage

# --- Balken ---

func test_a_fresh_stage_is_empty() -> void:
	var stage := _stage()
	assert_true(stage.is_running())
	assert_almost_eq(stage.section_size(), 200.0, 0.0001)
	assert_eq(stage.bars.map(func(bar: Dictionary) -> int: return bar["goal"]), [400, 600, 400])
	assert_eq(stage.bars.map(func(bar: Dictionary) -> int: return bar["units"]), [2, 3, 2])
	assert_eq(stage.bars.map(func(bar: Dictionary) -> int: return bar["sections"]), [1, 3, 1])
	assert_eq([stage.sections_filled(), stage.runs_done(), stage.quota_done(), stage.rule_choice()], [0, 0, 0, -1])
	assert_eq(stage.points_needed(), 600.0)
	assert_eq(stage.min_hands_to_win(), 1)
	assert_false(stage.secured() or stage.can_finish())

func test_preview_and_assign_give_the_same_receipt() -> void:
	for points: float in [0.0, 1.0, 199.9, 200.0, 450.0, 600.0, 5000.0, INF]:
		for i in Stage.BAR_COUNT:
			for stage: Stage in [_stage(), _after_a_run()]:
				var shown := stage.preview(i, points)
				assert_eq(float(stage.bars[i]["points"]), 0.0, "die Vorschau bucht nichts")
				assert_eq(stage.assign(i, points), shown)
				if not shown["completed"]:
					assert_eq(float(stage.bars[i]["points"]), float(shown["after"]))

func test_no_hand_reaches_beyond_a_run() -> void:
	for points: float in [1.0e15, INF]:
		var stage := _stage()
		for i in Stage.BAR_COUNT:
			var goal := float(stage.bars[i]["goal"])
			var receipt := stage.assign(i, points)
			assert_eq(float(receipt["added"]), goal)
			assert_eq(float(receipt["wasted"]), points - goal)
			assert_true(receipt["completed"])
			assert_eq(int(stage.bars[i]["runs"]), 1)
			assert_eq(float(stage.bars[i]["points"]), 0.0, "der nächste Durchgang beginnt leer")
		stage.assign(Stage.CENTER, points)
		assert_eq(int(stage.bars[Stage.CENTER]["runs"]), 2)
		assert_eq(float(stage.bars[Stage.CENTER]["points"]), 0.0)

func test_invalid_points_book_nothing() -> void:
	var stage := _stage()
	assert_eq(stage.assign(0, NAN), {})
	assert_eq(stage.assign(0, -1.0), {})
	assert_eq(stage.assign(3, 10.0), {})
	assert_eq(stage.assign(-1, 10.0), {})
	assert_eq(int(stage.bars[0]["hands"]), 0)

func test_every_bar_grows_and_only_the_centre_stops_at_five() -> void:
	var stage := _stage()
	var goals: Array = []
	for n in 5:
		goals.append(stage.bars.map(func(bar: Dictionary) -> int: return bar["goal"]))
		for i in Stage.BAR_COUNT:
			stage.assign(i, 1.0e9)
	assert_eq(goals, [[400, 600, 400], [600, 800, 600], [800, 1000, 800], [1000, 1000, 1000], [1200, 1000, 1200]])
	assert_eq([stage.bars[0]["units"], stage.bars[0]["sections"], stage.bars[0]["total"]], [7, 1, 5])
	assert_eq([stage.bars[1]["units"], stage.bars[1]["sections"], stage.bars[1]["total"]], [5, 5, 3 + 4 + 5 + 5 + 5])
	assert_eq(stage.sections_filled(), 5 + 22 + 5, "ein voller Seitenbalken zählt als einer")
	assert_eq(stage.runs_done(), 15)

func test_each_section_counts_exactly_once() -> void:
	var stage := _stage()
	assert_eq(stage.assign(1, 199.0)["sections"], [])
	assert_eq(stage.assign(1, 1.0)["sections"], [0], "genau an der Grenze")
	assert_eq(stage.assign(1, 50.0)["sections"], [])
	assert_eq(stage.assign(1, 349.0)["sections"], [1])
	assert_eq(_kinds(stage.assign(1, 1.0)["kinds"]), ["c"])

func test_only_the_centre_pays_and_the_sides_raise_the_chances() -> void:
	var stage := _stage()
	assert_eq(_kinds(stage.assign(Stage.CENTER, 450.0)["kinds"]), ["a", "b"])
	var left := stage.assign(Stage.AMOUNT, 400.0)
	assert_eq([left["kinds"], left["sections"], left["amount_chance"], left["rise_chance"]], [[], [0], 0.5, Stage.rise_at(0)])
	var right := stage.assign(Stage.RARITY, 400.0)
	assert_eq([right["kinds"], right["amount_chance"], right["rise_chance"]], [[], 0.5, Stage.rise_at(1)])
	assert_eq([stage.amount_chance(), stage.rise_chance()], [0.5, Stage.rise_at(1)])
	assert_eq(right["odds"], stage.odds())

func test_a_side_only_counts_when_it_is_full() -> void:
	var stage := _stage()
	assert_eq(stage.amount_chance(), 0.0)
	for i: int in [Stage.AMOUNT, Stage.RARITY]:
		assert_eq(stage.assign(i, 399.0)["sections"], [])
	assert_eq([stage.amount_chance(), stage.rise_chance()], [0.0, Stage.rise_at(0)])
	stage.assign(Stage.AMOUNT, 1.0)
	assert_almost_eq(stage.amount_chance(), 0.5, 0.0001)
	stage.assign(Stage.AMOUNT, 999.0)
	stage.assign(Stage.AMOUNT, 999.0)
	assert_almost_eq(stage.amount_chance(), 1.5, 0.0001)

func test_the_odds_follow_the_plan() -> void:
	var want := {0: [0.111, 0.89, 0.10, 0.01, 0.001], 1: [0.273, 0.73, 0.20, 0.05, 0.02],
		2: [0.385, 0.62, 0.24, 0.09, 0.06], 3: [0.467, 0.53, 0.25, 0.12, 0.10], 4: [0.529, 0.47, 0.25, 0.13, 0.15]}
	for runs: int in want:
		assert_almost_eq(Stage.rise_at(runs), float(want[runs][0]), 0.001)
		var odds := Stage.odds_at(runs)
		var sum := 0.0
		for tier in Pack.RARITIES:
			assert_almost_eq(float(odds[tier]), float(want[runs][tier + 1]), 0.006, "%d volle Balken, Stufe %d" % [runs, tier])
			sum += float(odds[tier])
		assert_almost_eq(sum, 1.0, 0.0001)

# --- Ziel und Ende ---

func test_the_goal_counts_full_runs_of_the_centre() -> void:
	var stage := _stage(600, 2)
	assert_eq([stage.points_needed(), stage.min_hands_to_win()], [600.0 + 800.0, 2])
	stage.assign(Stage.AMOUNT, 1.0e9)
	var receipt := stage.assign(Stage.CENTER, 700.0)
	assert_eq([receipt["completed"], receipt["secures"]], [true, false])
	assert_eq([stage.quota_done(), stage.points_needed(), stage.min_hands_to_win()], [1, 800.0, 1])
	assert_false(stage.finish())
	stage.assign(Stage.CENTER, 300.0)
	assert_eq(stage.points_needed(), 500.0)
	assert_true(stage.assign(Stage.CENTER, 500.0)["secures"])
	assert_true(stage.secured() and stage.can_finish() and stage.is_running())
	assert_eq([stage.points_needed(), stage.min_hands_to_win()], [0.0, 0])
	assert_false(stage.assign(Stage.CENTER, 1.0e9)["secures"], "nur einmal")
	assert_eq(stage.quota_done(), 2, "die Zugabe zählt nicht mit")

func test_the_points_needed_know_the_longest_centre() -> void:
	var stage := _stage(600, 5)
	assert_eq(stage.points_needed(), 600.0 + 800.0 + 3 * 1000.0)
	for n in 4:
		var before := stage.points_needed()
		var goal := float(stage.bars[Stage.CENTER]["goal"])
		stage.assign(Stage.CENTER, INF)
		assert_eq(stage.points_needed(), before - goal)

func test_the_player_may_finish_a_secured_stage_even_with_a_rule_to_choose() -> void:
	var stage := _stage()
	stage.deal_rules(1, _rules([BarRule.NARROW, BarRule.SWIFT]))
	stage.assign(1, 600.0)
	assert_eq(stage.rule_choice(), 1)
	assert_true(stage.finish())
	assert_eq(stage.phase, Stage.Phase.WON)
	assert_false(stage.finish())
	assert_eq(stage.assign(0, 10.0), {}, "danach nimmt nichts mehr")

func test_the_last_hand_decides() -> void:
	assert_eq(_stage().conclude(1), "")
	assert_eq(_stage().conclude(0), Stage.LOST_NO_GOAL)
	assert_eq(_after_a_run().conclude(0), Stage.LOST_NO_GOAL)
	var stage := _after_a_run(600, 1)
	assert_eq(stage.conclude(1), "")
	assert_true(stage.is_running(), "gesichert, aber nicht vorbei")
	assert_eq(stage.conclude(0), "")
	assert_eq(stage.phase, Stage.Phase.WON)

func test_the_kinds_belong_to_their_run() -> void:
	var stage := _stage()
	assert_eq(stage.bars[1]["earned"], [[], [], []])
	stage.note_earned(1, [{"item": {}, "extra": false}])
	assert_eq(stage.bars[1]["earned"][1].size(), 1)
	stage.assign(1, 600.0)
	assert_eq(stage.bars[1]["kinds"], [], "die nächsten legt StageRewards aus")
	stage.set_kinds(_slots(4))
	assert_eq([stage.bars[1]["kinds"].size(), stage.bars[1]["earned"]], [4, [[], [], [], []]])

# --- Regeln: Lauf der Auslage ---

func test_a_full_bar_waits_for_the_choice() -> void:
	var stage := _stage()
	stage.deal_rules(0, _rules([BarRule.NARROW, BarRule.SWIFT]))
	assert_null(stage.choose_rule(0, 0), "noch nichts zu wählen")
	stage.assign(0, 400.0)
	assert_eq(stage.rule_choice(), 0)
	assert_eq(stage.assign(1, 10.0), {}, "erst wählen")
	assert_null(stage.choose_rule(0, 2))
	assert_null(stage.choose_rule(1, 0))
	assert_eq(stage.choose_rule(0, 1).id, BarRule.SWIFT)
	assert_eq(stage.rule_choice(), -1)
	assert_not_null(stage.rule_of(0, BarRule.SWIFT))
	assert_null(stage.rule_of(1, BarRule.SWIFT), "nur an ihrem Balken")
	assert_eq(stage.bars[0]["next"], [])

func test_the_choice_ends_with_the_stage() -> void:
	var stage := _after_a_run(600, 1)
	stage.deal_rules(0, _rules([BarRule.NARROW, BarRule.SWIFT]))
	stage.assign(0, 400.0)
	stage.conclude(0)
	assert_eq(stage.rule_choice(), -1)
	assert_null(stage.choose_rule(0, 0))

func test_a_single_or_no_option_needs_no_choice() -> void:
	var stage := _stage()
	stage.deal_rules(0, _rules([BarRule.NARROW]))
	stage.assign(0, 400.0)
	stage.assign(2, 400.0)
	assert_eq(stage.rule_choice(), -1)
	assert_eq(stage.bars[0]["rules"].size(), 1)
	assert_eq(stage.bars[2]["rules"].size(), 0)

func test_the_centre_keeps_its_rules_and_adds_one() -> void:
	var stage := _stage()
	stage.deal_rules(1, _rules([BarRule.NARROW]))
	stage.assign(1, 600.0)
	stage.deal_rules(1, _rules([BarRule.SWIFT]))
	stage.assign(1, 800.0)
	assert_eq(stage.bars[1]["rules"].map(func(rule: BarRule) -> String: return rule.id), [BarRule.NARROW, BarRule.SWIFT])

func test_a_tightened_rule_replaces_the_old_one() -> void:
	var stage := _stage()
	stage.bars[0]["rules"] = _rules([BarRule.NARROW, BarRule.SWIFT])
	stage.deal_rules(0, [BarRule.make(BarRule.NARROW, 1)] as Array[BarRule])
	stage.assign(0, 400.0)
	assert_eq(stage.bars[0]["rules"].map(func(rule: BarRule) -> String: return rule.mark()), ["≤ 4 Würfel", "≤ 2 Neuwürfe"])

# --- Regeln: Bedingungen ---

func _broken(id: String, step: int, facts: Dictionary) -> bool:
	var stage := _stage()
	stage.bars[2]["rules"] = [BarRule.make(id, step)] as Array[BarRule]
	assert_true(stage.broken(0, facts).is_empty(), "die anderen Balken kennen sie nicht")
	return not stage.broken(2, facts).is_empty()

func test_the_dice_rules_count_the_chosen_dice() -> void:
	assert_false(_broken(BarRule.NARROW, 0, {"dice": 5}))
	assert_true(_broken(BarRule.NARROW, 0, {"dice": 6}))
	assert_true(_broken(BarRule.NARROW, 2, {"dice": 4}))
	assert_true(_broken(BarRule.FULL_COUNT, 0, {"dice": 4}))
	assert_false(_broken(BarRule.FULL_COUNT, 0, {"dice": 5}))
	assert_true(_broken(BarRule.FULL_COUNT, 1, {"dice": 5}))

func test_the_reroll_rules_count_the_rerolls() -> void:
	assert_false(_broken(BarRule.SWIFT, 0, {"rerolls": 2}))
	assert_true(_broken(BarRule.SWIFT, 0, {"rerolls": 3}))
	assert_true(_broken(BarRule.SWIFT, 2, {"rerolls": 1}))
	assert_true(_broken(BarRule.DARING, 0, {"rerolls": 0}))
	assert_false(_broken(BarRule.DARING, 0, {"rerolls": 1}))
	assert_true(_broken(BarRule.DARING, 1, {"rerolls": 1}))

func test_the_block_rules_know_uses_and_played_blocks() -> void:
	assert_true(_broken(BarRule.FRESH, 0, {"first_use": false}))
	assert_false(_broken(BarRule.FRESH, 0, {"first_use": true}))
	var stage := _stage()
	stage.bars[0]["rules"] = _rules([BarRule.ROTATION])
	assert_true(stage.broken(0, {"block": 2}).is_empty())
	stage.assign(0, 10.0, {"block": 2})
	assert_false(stage.broken(0, {"block": 2}).is_empty())
	assert_true(stage.broken(0, {"block": 1}).is_empty())
	stage.assign(0, 1000.0, {"block": 1})
	assert_true(stage.broken(0, {"block": 2}).is_empty(), "ein neuer Durchgang vergißt")

# --- Regeln: Wertung ---

func test_the_pip_rules_become_filters() -> void:
	var stage := _stage()
	assert_eq(stage.score_ctx(0), {})
	stage.bars[0]["rules"] = [BarRule.make(BarRule.FLAT, 1), BarRule.make(BarRule.STEEP), BarRule.make(BarRule.BALANCED_SCALES)] as Array[BarRule]
	var ctx := stage.score_ctx(0)
	assert_eq(DiceScoring.legal_indices([1, 2, 3, 4, 5, 6, 7, 8] as Array[int], ctx), [3, 5] as Array[int])
	stage.bars[0]["rules"] = _rules([BarRule.TILTED_FLOOR])
	assert_eq(stage.score_ctx(0)[DiceScoring.CTX_PARITY], DiceScoring.PARITY_ODD)

func test_the_regular_throttles_the_usual_combinations() -> void:
	var stage := _stage()
	var usual: Array[String] = [DiceScoring.TWO_KIND, DiceScoring.FULL_HOUSE, DiceScoring.TWO_PAIR]
	stage.bars[0]["rules"] = [BarRule.make(BarRule.REGULAR, 1)] as Array[BarRule]
	assert_eq(stage.score_ctx(0, usual)[DiceScoring.CTX_THROTTLED], [DiceScoring.TWO_KIND, DiceScoring.FULL_HOUSE])
	assert_eq(stage.score_ctx(0), {}, "ohne Gewohnheit kostet sie nichts")

func test_all_rounder_and_protocol_know_what_this_run_played() -> void:
	var stage := _stage()
	stage.bars[0]["rules"] = _rules([BarRule.ALL_ROUNDER])
	stage.bars[2]["rules"] = _rules([BarRule.STANDARD_PROTOCOL])
	assert_eq(stage.score_ctx(2), {}, "die erste Art ist frei")
	for i: int in [0, 2]:
		stage.assign(i, 10.0, {"combo": DiceScoring.TWO_KIND})
	assert_eq(stage.score_ctx(0)[DiceScoring.CTX_THROTTLED], [DiceScoring.TWO_KIND])
	var others: Array = stage.score_ctx(2)[DiceScoring.CTX_THROTTLED]
	assert_eq(others.size(), DiceScoring.HAND_PRIORITY.size() - 1)
	assert_false(others.has(DiceScoring.TWO_KIND))
	stage.assign(0, 1000.0, {"combo": DiceScoring.FULL_HOUSE})
	assert_eq(stage.score_ctx(0), {}, "der neue Durchgang beginnt leer")

# --- Galgenfrist, Kopie, Überlauf ---

func test_easing_lowers_the_open_goals_and_stops_at_the_run() -> void:
	var stage := _stage(1000)
	stage.assign(0, stage.bars[0]["goal"] - 1.0)
	stage.assign(1, 995.0)
	stage.assign(2, 100.0)
	var receipts := stage.ease_goals(0.5)
	assert_eq(receipts.map(func(r: Dictionary) -> int: return r["bar"]), [0, 1])
	for r in receipts:
		assert_true(r["completed"])
		assert_eq(float(r["added"]), 0.0)
	assert_eq(stage.quota_done(), 1)
	assert_eq(float(stage.bars[1]["points"]), 0.0)
	assert_eq(int(stage.bars[1]["goal"]), stage.goal_of(4), "der nächste Durchgang hat sein volles Ziel")
	assert_eq(int(stage.bars[2]["goal"]), roundi(stage.goal_of(2) * 0.5))
	assert_almost_eq(stage.section_size(), 1000.0 / 3.0, 0.001, "ein Abschnitt bleibt, wie er war")

func test_easing_fills_one_run_but_never_two() -> void:
	var stage := _after_a_run()
	stage.assign(1, 799.0)
	assert_true(stage.ease_goals(0.97)[0]["secures"])
	assert_eq(int(stage.bars[1]["runs"]), 2)

func test_a_copy_books_for_itself() -> void:
	var stage := _stage()
	stage.deal_rules(0, _rules([BarRule.NARROW, BarRule.SWIFT]))
	var copy := stage.copy()
	copy.assign(1, 450.0, {"combo": "x", "block": 1})
	copy.note_earned(0, [{}])
	copy.assign(0, 400.0)
	copy.choose_rule(0, 0)
	assert_eq(float(stage.bars[1]["points"]), 0.0)
	assert_eq([stage.bars[1]["combos"], stage.bars[0]["rules"], stage.bars[0]["next"].size(), stage.bars[1]["earned"]], [[], [], 2, [[], [], []]])

func test_huge_goals_stay_in_range() -> void:
	var stage := _stage(4611686018427387904, 3)
	for n in 6:
		stage.assign(1, INF)
		stage.assign(0, INF)
	for bar in stage.bars:
		assert_gt(int(bar["goal"]), 0)
