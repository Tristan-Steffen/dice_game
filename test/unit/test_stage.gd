extends GutTest
## Stage: Kosten, Maßstab, Überlauf, Level, Menge, Ziel, Chancen, Ende, ohne GameRun.

const C := Stage.CENTER

func _slots(count: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for k in count:
		out.append({"kind": "abcdefgh"[k], "big": k == count - 1, "count": 2 if k == count - 1 else 1, "bonus": 0})
	return out

func _stage(number := 1) -> Stage:
	var stage := Stage.new(number)
	stage.set_kinds(_slots(2))
	return stage

## Legt nach jedem Level wieder Arten aus.
func _lay(stage: Stage) -> Callable:
	return func() -> Array[Dictionary]: return _slots(int(stage.bars[C]["sections"]))

func _rules(ids: Array) -> Array[BarRule]:
	var out: Array[BarRule] = []
	for id: String in ids:
		out.append(BarRule.make(id))
	return out

func _costs(i: int, count: int) -> Array:
	return range(count).map(func(n: int) -> float: return Stage.cost_of(i, n))

func _sum(from: int, to: int, scale := 1.0) -> float:
	var out := 0.0
	for n in range(from, to):
		out += Stage.cost_of(C, n, scale)
	return out

# --- Kosten und Abschnitte ---

func test_the_costs_follow_the_plan() -> void:
	assert_eq(_costs(C, 4), [500.0, 575.0, 660.0, 760.0])
	assert_eq(_costs(Stage.RARITY, 7), [500.0, 750.0, 1200.0, 2040.0, 3670.0, 6975.0, 13955.0])
	assert_eq(_costs(Stage.AMOUNT, 6), [500.0, 600.0, 750.0, 975.0, 1315.0, 1845.0])
	assert_eq(Stage.cost_of(C, 10), 2025.0, "zehn Level machen den Preis im ersten Viertel gut viermal so hoch")

func test_the_factor_of_the_centre_belongs_to_the_quarter() -> void:
	for quarter in range(1, Stage.QUARTERS + 1):
		for runs: int in [0, 9, 40]:
			assert_eq(Stage.growth_of(C, runs, quarter), Stage.QUARTER_FACTOR[quarter - 1], "im Viertel fest")
	assert_eq([Stage.growth_of(C, 0, 0), Stage.growth_of(C, 0, 9)], [1.15, 1.4], "nie außerhalb der Tafel")
	assert_eq([Stage.growth_of(Stage.RARITY, 2, 4), Stage.growth_of(Stage.AMOUNT, 0, 4)], [1.7, 1.2], "die Seiten merken nichts")

func test_the_sides_accelerate() -> void:
	for i: int in [Stage.AMOUNT, Stage.RARITY]:
		var last := 1.0
		for n in range(1, 40):
			var factor := Stage.cost_of(i, n + 1) / Stage.cost_of(i, n)
			if n > 5:
				assert_gt(factor, last)
			last = factor

func test_the_centre_gains_a_section_every_three_levels() -> void:
	assert_eq(range(12).map(func(n: int) -> int: return Stage.sections_of(C, n)), [2, 2, 2, 3, 3, 3, 4, 4, 4, 5, 5, 5])
	assert_eq([Stage.sections_of(Stage.AMOUNT, 9), Stage.sections_of(Stage.RARITY, 9)], [1, 1])

func test_every_third_stage_is_a_goal_stage() -> void:
	assert_eq(range(1, 15).map(func(n: int) -> int: return Stage.goal_index(n)), [1, 1, 1, 2, 2, 2, 3, 3, 3, 4, 4, 4, 4, 4], "mehr als vier Viertel gibt es nicht")
	assert_eq(range(1, 13).filter(func(n: int) -> bool: return Stage.is_goal_stage(n)), [3, 6, 9, 12])
	assert_eq([1, 3, 4, 9, 12].map(func(n: int) -> int: return Stage.new(n).target), [10, 10, 10, 10, 10], "jedes Viertel dieselbe Pflicht")
	assert_eq([1, 3, 4, 9, 12].map(func(n: int) -> int: return Stage.new(n).quarter), [1, 1, 2, 3, 4])
	assert_eq(Stage.LAST_STAGE, 12)
	assert_eq([Stage.new(4, null, 27).target, Stage.new(3, null, 0).target], [27, 0], "GameRun reicht das Ziel")

func test_a_fresh_stage_is_empty() -> void:
	var stage := _stage()
	for bar in stage.bars:
		assert_eq([bar["goal"], bar["points"], bar["filled"], bar["runs"]], [500.0, 0.0, 0, 0])
	assert_eq(stage.bars.map(func(bar: Dictionary) -> int: return bar["sections"]), [1, 2, 1])
	assert_eq([stage.sections_filled(), stage.level(), stage.target, stage.goal_stage], [0, 0, 10, false])

# --- Maßstab ---

func test_the_scale_raises_all_three_bars_and_rounds_only_the_result() -> void:
	var stage := Stage.new(1, null, -1, 5.0)
	assert_eq(stage.bars.map(func(bar: Dictionary) -> float: return bar["goal"]), [2500.0, 2500.0, 2500.0])
	for i in Stage.BAR_COUNT:
		for n in 12:
			assert_almost_eq(Stage.cost_of(i, n, 5.0), 5.0 * Stage.cost_of(i, n), 5.0 * Stage.COST_ROUNDING / 2.0 + Stage.COST_ROUNDING / 2.0)
			assert_eq(fmod(Stage.cost_of(i, n, 5.0), Stage.COST_ROUNDING), 0.0)
	assert_eq([Stage.cost_of(C, 2), Stage.cost_of(C, 2, 5.0)], [660.0, 3305.0], "661,25 ungerundet mal 5, nicht 660 mal 5")
	assert_eq(Stage.cost_of(C, 2), 660.0, "der Zwischenspeicher bleibt beim Maßstab 1")

func test_a_scaled_bar_overflows_restarts_and_previews_scaled() -> void:
	var stage := Stage.new(2, null, -1, 25.0)
	var points := _sum(0, 3, 25.0) + 10.0
	var shown := stage.preview(C, points)
	assert_eq(shown["steps"].map(func(s: Dictionary) -> float: return s["goal"]), range(4).map(func(n: int) -> float: return Stage.cost_of(C, n, 25.0)))
	assert_eq(stage.assign(C, points), shown)
	assert_eq([stage.level(), stage.bars[C]["points"], stage.bars[C]["goal"]], [3, 10.0, Stage.cost_of(C, 3, 25.0)])
	for i: int in [Stage.AMOUNT, Stage.RARITY]:
		assert_false(stage.assign(i, 12499.0)["completed"])
		assert_true(stage.assign(i, 1.0)["completed"])
		assert_eq(stage.bars[i]["goal"], Stage.cost_of(i, 1, 25.0))
	assert_eq(stage.points_to(5), _sum(3, 5, 25.0) - 10.0)
	var copy := stage.copy()
	assert_eq([copy.cost_scale, copy.target, copy.points_to(6)], [25.0, 10, stage.points_to(6)])

func test_the_next_stage_keeps_the_scale_it_is_given() -> void:
	var stage := Stage.new(2, null, -1, 5.0)
	stage.assign(C, 100.0)
	var next := Stage.new(3, stage, 14, 5.0)
	assert_eq([next.bars[C]["goal"], next.bars[C]["points"], next.target], [2500.0, 100.0, 14])
	next.assign(C, 2400.0)
	assert_eq(next.bars[C]["goal"], Stage.cost_of(C, 1, 5.0))
	assert_eq(next.points_needed(), _sum(1, 14, 5.0))
	assert_eq([next.copy().target, next.copy().goal_stage], [14, true])

# --- Überlauf ---

func test_preview_and_assign_give_the_same_receipt() -> void:
	for points: float in [0.0, 1.0, 249.9, 250.0, 500.0, 5000.0]:
		for i in Stage.BAR_COUNT:
			var stage := _stage()
			var shown := stage.preview(i, points)
			assert_eq([float(stage.bars[i]["points"]), int(stage.bars[i]["hands"])], [0.0, 0], "die Vorschau bucht nichts")
			assert_eq(stage.assign(i, points), shown)

func test_a_hand_runs_over_many_levels() -> void:
	var stage := _stage()
	stage.assign(C, 300.0)
	var receipt := stage.assign(C, 200.0 + 575.0 + 660.0 + 400.0, {}, _lay(stage))
	assert_eq([receipt["level_before"], receipt["level_after"], receipt["completed"]], [0, 3, true])
	assert_eq([receipt["before"], receipt["after"], receipt["added"], receipt["wasted"]], [300.0, 400.0, 1835.0, 0.0])
	var steps: Array = receipt["steps"]
	assert_eq(steps.map(func(s: Dictionary) -> int: return s["level"]), [0, 1, 2, 3])
	assert_eq(steps.map(func(s: Dictionary) -> float: return s["goal"]), [500.0, 575.0, 660.0, 760.0])
	assert_eq(steps.map(func(s: Dictionary) -> float: return s["from"]), [300.0, 0.0, 0.0, 0.0])
	assert_eq(steps.map(func(s: Dictionary) -> float: return s["to"]), [500.0, 575.0, 660.0, 400.0])
	assert_eq(steps.map(func(s: Dictionary) -> int: return s["parts"]), [2, 2, 2, 3])
	assert_eq(steps.map(func(s: Dictionary) -> Array: return s["sections"]), [[1], [0, 1], [0, 1], [0]], "Abschnitt 0 war schon verdient")
	assert_eq(steps.map(func(s: Dictionary) -> int: return s["kinds"].size()), [1, 2, 2, 1])
	assert_eq(steps.map(func(s: Dictionary) -> bool: return s["completed"]), [true, true, true, false])
	assert_eq([receipt["sections"], receipt["loot_count"]], [6, 2 + 3 + 3 + 1])
	assert_eq([receipt["price_before"], receipt["price_after"]], [500.0, 760.0])
	assert_eq([stage.level(), stage.bars[C]["points"], stage.bars[C]["filled"], stage.bars[C]["kinds"].size()], [3, 400.0, 1, 3])

func test_the_preview_counts_the_loot_of_unknown_levels() -> void:
	var stage := _stage()
	var points := _sum(0, 12) + 1.0
	var shown := stage.preview(C, points)
	var booked := stage.assign(C, points, {}, _lay(stage))
	assert_eq(shown["loot_count"], booked["loot_count"])
	assert_eq([shown["sections"], shown["level_after"]], [booked["sections"], 12])
	assert_eq(shown["steps"][1]["kinds"], [], "ohne Arten")

func test_an_exact_fill_leaves_the_next_level_empty() -> void:
	var stage := _stage()
	var receipt := stage.assign(C, 500.0, {}, _lay(stage))
	assert_eq([receipt["steps"].size(), receipt["after"], stage.level()], [1, 500.0, 1])
	assert_eq([stage.bars[C]["points"], stage.bars[C]["goal"], stage.bars[C]["kinds"].size()], [0.0, 575.0, 2])

func test_the_sides_waste_what_runs_over() -> void:
	for i: int in [Stage.AMOUNT, Stage.RARITY]:
		var stage := _stage()
		var receipt := stage.assign(i, 1.0e9)
		assert_eq([receipt["added"], receipt["wasted"], receipt["steps"].size(), receipt["sections"]], [500.0, 1.0e9 - 500.0, 1, 1])
		assert_eq([receipt["loot_count"], receipt["level_after"], stage.bars[i]["points"]], [0, 1, 0.0], "höchstens einmal voll")

func test_each_section_counts_exactly_once() -> void:
	var stage := _stage()
	assert_eq(stage.assign(C, 249.0)["sections"], 0)
	assert_eq(stage.assign(C, 1.0)["steps"][0]["sections"], [0], "genau an der Grenze")
	assert_eq(stage.assign(C, 249.0)["sections"], 0)
	assert_eq(stage.assign(C, 1.0)["steps"][0]["sections"], [1])
	assert_eq(stage.sections_filled(), 2)

func test_invalid_points_book_nothing() -> void:
	var stage := _stage()
	for bad: Array in [[0, NAN], [0, -1.0], [3, 10.0], [-1, 10.0]]:
		assert_eq(stage.assign(bad[0], bad[1]), {})
		assert_eq(stage.preview(bad[0], bad[1]), {})
	assert_eq(int(stage.bars[0]["hands"]), 0)

func test_huge_points_end_quickly_and_stay_finite() -> void:
	var began := Time.get_ticks_msec()
	for points: float in [1.0e300, INF]:
		var stage := _stage()
		for n in 12:
			for i in Stage.BAR_COUNT:
				var receipt := stage.assign(i, points, {}, _lay(stage))
				for key in ["points", "added", "wasted", "after"]:
					assert_true(is_finite(float(receipt[key])), key)
		assert_gt(stage.level(), 100)
		assert_eq(_stage().assign(C, points)["points"], Stage.MAX_POINTS, "mehr bringt keine Hand")
		for bar in stage.bars:
			assert_true(is_finite(float(bar["points"])) and not is_nan(float(bar["goal"])))
	assert_lt(Time.get_ticks_msec() - began, 2000)

# --- Menge ---

func test_the_amount_raises_only_what_is_not_earned() -> void:
	var stage := _stage()
	stage.assign(C, 250.0)
	assert_eq(stage.preview(Stage.AMOUNT, 500.0)["raised"], 1)
	assert_eq(stage.bars[C]["kinds"][1]["bonus"], 0, "die Vorschau hebt nichts")
	assert_eq(stage.assign(Stage.AMOUNT, 499.0)["raised"], 0)
	assert_eq(stage.assign(Stage.AMOUNT, 1.0)["raised"], 1)
	stage.assign(Stage.AMOUNT, 1.0e9)
	assert_eq(stage.bars[C]["kinds"].map(func(slot: Dictionary) -> int: return slot["bonus"]), [0, 2], "sie stapelt sich")
	var receipt := stage.assign(C, 250.0 + 575.0, {}, _lay(stage))
	assert_eq(receipt["loot_count"], 4 + 3, "der nächste Durchgang zählt normal")
	assert_eq(stage.bars[C]["kinds"].map(func(slot: Dictionary) -> int: return slot["bonus"]), [0, 0])

# --- Etappenwechsel ---

func test_the_bars_live_on_between_stages() -> void:
	var stage := _stage(2)
	stage.assign(C, 750.0, {"combo": "x", "block": 1}, _lay(stage))
	stage.assign(C, 100.0)
	stage.assign(Stage.AMOUNT, 600.0)
	stage.assign(Stage.RARITY, 80.0)
	stage.finish()
	stage.bars[C]["rules"] = _rules([BarRule.NARROW])
	var next := Stage.new(3, stage)
	for i in Stage.BAR_COUNT:
		for key in ["goal", "points", "sections", "filled", "total", "runs", "kinds", "earned"]:
			assert_eq(next.bars[i][key], stage.bars[i][key], key)
		assert_eq([next.bars[i]["hands"], next.bars[i]["combos"], next.bars[i]["blocks"]], [0, [], []])
	assert_eq(next.bars[C]["kinds"][1]["bonus"], 1, "auch die Menge bleibt liegen")
	assert_eq([next.start_level, next.levels_won(), next.sections_filled(), next.goal_stage, next.phase], [1, 0, 0, true, Stage.Phase.RUNNING])
	assert_eq(next.bars[C]["rules"], [], "eine Regel gilt nur für ihre Etappe")
	next.assign(C, 1.0)
	assert_eq(stage.bars[C]["points"], 350.0, "die alte bleibt, wie sie war")

# --- Ziel und Ende ---

func test_a_free_stage_cannot_be_lost() -> void:
	var stage := _stage()
	assert_true(stage.secured() and stage.can_finish())
	assert_eq(stage.conclude(0), "")
	assert_eq(stage.phase, Stage.Phase.WON)
	assert_false(stage.finish(), "nur einmal")
	assert_eq(stage.assign(0, 10.0), {}, "danach nimmt nichts mehr")
	assert_true(_stage(2).finish(), "auch ohne eine Hand")

func test_the_goal_stage_wants_its_level() -> void:
	var stage := Stage.new(3)
	assert_eq(stage.points_needed(), _sum(0, 10))
	assert_false(stage.finish() or stage.secured())
	var short := stage.assign(C, _sum(0, 9))
	assert_eq([short["secures"], short["target"]], [false, 10])
	assert_eq([stage.points_needed(), stage.lost_reason(1), stage.lost_reason(0)], [Stage.cost_of(C, 9), "", Stage.LOST_NO_GOAL])
	assert_true(stage.assign(C, stage.points_needed())["secures"])
	assert_eq([stage.points_needed(), stage.level(), stage.lost_reason(0)], [0.0, 10, ""])
	assert_false(stage.assign(C, 1.0e6)["secures"], "nur einmal")
	assert_true(stage.at_goal(C))
	assert_false(stage.at_goal(Stage.AMOUNT) or stage.at_goal(Stage.RARITY) or stage.at_goal(-1))
	assert_true(stage.finish())
	assert_false(stage.at_goal(C), "nur solange sie läuft")

func test_only_the_centre_of_a_goal_stage_is_at_the_goal() -> void:
	var free := _stage()
	free.bars[C]["rules"] = _rules([BarRule.SWIFT])
	assert_false(free.at_goal(C), "eine Regel macht keine Ziel-Etappe")

func test_a_shifted_target_secures_at_its_own_level() -> void:
	var stage := Stage.new(3, null, 7)
	assert_false(stage.assign(C, _sum(0, 6))["secures"])
	var receipt := stage.assign(C, Stage.cost_of(C, 6))
	assert_eq([receipt["secures"], receipt["target"], stage.can_finish()], [true, 7, true])

func test_a_goal_stage_below_its_target_ends_the_run() -> void:
	var stage := Stage.new(6)
	stage.assign(C, stage.points_to(9))
	assert_eq(stage.level(), 9)
	assert_eq(stage.conclude(1), "")
	assert_eq(stage.conclude(0), Stage.LOST_NO_GOAL)
	assert_eq([stage.phase, stage.lost_reason(3)], [Stage.Phase.LOST, Stage.LOST_NO_GOAL])

func test_a_level_brought_along_is_safe_from_the_start() -> void:
	var stage := _stage(2)
	stage.assign(C, _sum(0, 11))
	var next := Stage.new(3, stage)
	assert_true(next.secured() and next.can_finish() and next.at_goal(C))
	assert_false(next.assign(C, 1.0e5)["secures"])

# --- Chancen ---

func test_no_rarity_is_ever_likelier_than_the_one_below() -> void:
	for runs: int in range(60) + [200, 1000, 5000]:
		for from: int in [Pack.RARITY_COMMON, Pack.RARITY_RARE]:
			var odds := Stage.odds_at(runs, from)
			for tier in Pack.RARITIES:
				if tier < from:
					assert_eq(float(odds[tier]), 0.0)
				elif tier > from:
					assert_lte(float(odds[tier]), float(odds[tier - 1]), "%d volle, ab %d" % [runs, from])

func test_the_rise_follows_the_plan() -> void:
	assert_almost_eq(float(Stage.odds_at(0)[Pack.RARITY_COMMON]), 0.8, 0.001)
	assert_almost_eq(float(Stage.odds_at(20)[Pack.RARITY_LEGENDARY]), 0.126, 0.001)
	for runs in 30:
		var sum := 0.0
		for tier in Pack.RARITIES:
			sum += float(Stage.odds_at(runs)[tier])
		assert_almost_eq(sum, 1.0, 0.0001)
		assert_between(Stage.rise_at(runs + 1), Stage.rise_at(runs), 1.0)

func test_a_full_rarity_bar_raises_the_chance_at_once() -> void:
	var stage := _stage()
	assert_eq(stage.assign(Stage.RARITY, 499.0)["rise_chance"], Stage.rise_at(0))
	var receipt := stage.assign(Stage.RARITY, 1.0)
	assert_eq([receipt["rise_chance"], receipt["odds"]], [Stage.rise_at(1), stage.odds()])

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
	assert_false(stage.broken(0, {"block": 2}).is_empty(), "ein voller Balken vergißt nichts")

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

func test_all_rounder_and_protocol_know_what_this_stage_played() -> void:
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
	assert_eq(stage.score_ctx(0)[DiceScoring.CTX_THROTTLED], [DiceScoring.TWO_KIND, DiceScoring.FULL_HOUSE], "über die ganze Etappe")

# --- Galgenfrist, Kopie ---

func test_filling_adds_a_part_of_the_missing_points() -> void:
	var stage := _stage()
	stage.assign(C, 100.0)
	var receipt := stage.fill_missing(C, 10)
	assert_eq([receipt["added"], receipt["sections"], receipt["completed"], receipt["wasted"]], [40.0, 0, false, 0.0])
	assert_eq([stage.bars[C]["points"], stage.bars[C]["goal"], stage.bars[C]["hands"]], [140.0, 500.0, 1], "ohne Hand")
	assert_eq(stage.fill_missing(C, 50)["steps"][0]["sections"], [0], "über die Grenze des Abschnitts")

func test_filling_alone_never_completes_a_bar() -> void:
	var stage := _stage()
	stage.assign(0, 499.0)
	assert_eq(stage.fill_missing(0, 50), {}, "abgerundet kommt nichts dazu")
	assert_eq([stage.bars[0]["runs"], stage.bars[0]["points"]], [0, 499.0])
	stage.phase = Stage.Phase.WON
	assert_eq(stage.fill_missing(C, 50), {})

func test_a_copy_books_for_itself() -> void:
	var stage := _stage()
	var copy := stage.copy()
	copy.assign(1, 300.0, {"combo": "x", "block": 1})
	copy.note_earned(0, [{}])
	copy.assign(0, 500.0)
	assert_eq([stage.bars[C]["points"], stage.bars[C]["combos"], stage.bars[C]["earned"], stage.bars[C]["kinds"][1]["bonus"]], [0.0, [], [[], []], 0])
