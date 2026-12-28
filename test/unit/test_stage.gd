extends GutTest
## Stage: Zuteilung, Löhne, Ruf, Kampf und Niederlage, ohne GameRun.

func _stage(goal := 600, clauses: Array = ["", "", ""]) -> Stage:
	var rewards: Array = []
	var bosses: Array = []
	for i in Stage.BAR_COUNT:
		rewards.append([{"id": "%d.0" % i}, {"id": "%d.1" % i}, {"id": "%d.2" % i}])
		bosses.append({"clause": clauses[i], "reward": {"id": "boss%d" % i}})
	return Stage.new(goal, rewards, bosses)

func _fight(count: int, clauses: Array = ["", "", ""], goal := 600) -> Stage:
	var stage := _stage(goal, clauses)
	for i in count:
		stage.assign(i, goal)
	stage.call_bosses()
	return stage

func _paid(receipt: Dictionary) -> Array:
	return (receipt["rewards"] as Array).map(func(r: Dictionary) -> String: return r["id"])

# --- Balken ---

func test_a_fresh_stage_is_empty() -> void:
	var stage := _stage()
	assert_eq(stage.phase, Stage.Phase.BARS)
	assert_almost_eq(stage.section_size(), 200.0, 0.0001)
	assert_eq(stage.targets(), [0, 1, 2] as Array[int])
	assert_eq(stage.sections_filled(), 0)
	assert_eq(stage.points_needed(), 0.0)
	assert_eq(stage.lost_reason(15), "")

func test_preview_and_assign_give_the_same_receipt() -> void:
	for points: float in [0.0, 1.0, 199.9, 200.0, 450.0, 600.0, 5000.0, INF]:
		var stage := _stage()
		var shown := stage.preview(1, points)
		assert_eq(float(stage.bars[1]["points"]), 0.0, "die Vorschau bucht nichts")
		assert_eq(stage.bars[1]["boss"]["state"], Stage.BOSS_DORMANT)
		assert_eq(stage.assign(1, points), shown)
		assert_eq(float(stage.bars[1]["points"]), float(shown["after"]))
		var fight := _fight(2)
		shown = fight.preview(1, points)
		assert_eq(fight.assign(1, points), shown)

func test_the_whole_hand_goes_to_one_bar_and_overflow_is_wasted() -> void:
	var stage := _stage()
	var r := stage.assign(0, 1000.0)
	assert_eq(float(r["added"]), 600.0)
	assert_eq(float(r["wasted"]), 400.0)
	assert_true(r["full"])
	assert_false(r["won"])
	assert_eq(float(stage.bars[1]["points"]), 0.0)
	assert_eq(stage.assign(0, 10.0), {}, "ein voller Balken nimmt nichts mehr")
	assert_eq(stage.targets(), [1, 2] as Array[int])

func test_each_section_pays_exactly_once() -> void:
	var stage := _stage()
	assert_eq(_paid(stage.assign(0, 199.0)), [])
	assert_eq(_paid(stage.assign(0, 1.0)), ["0.0"], "genau an der Grenze")
	assert_eq(_paid(stage.assign(0, 50.0)), [])
	assert_eq(_paid(stage.assign(0, 350.0)), ["0.1", "0.2"])
	assert_eq(_paid(stage.assign(2, 600.0)), ["2.0", "2.1", "2.2"], "eine große Hand zahlt alle drei")
	assert_eq(stage.sections_filled(), 6)

func test_sections_end_exactly_at_odd_goals() -> void:
	for goal in [5, 1730, 2945, 8515]:
		var stage := _stage(goal)
		assert_eq((stage.assign(0, float(goal) - 0.5)["sections"] as Array).size(), 2)
		assert_eq((stage.assign(0, 0.5)["sections"] as Array).size(), 1)

func test_bad_assignments_book_nothing() -> void:
	var stage := _stage()
	assert_eq(stage.assign(-1, 5.0), {})
	assert_eq(stage.assign(3, 5.0), {})
	assert_eq(stage.assign(0, -5.0), {})
	assert_eq(stage.assign(0, NAN), {})
	assert_eq(float(stage.bars[0]["points"]), 0.0)

func test_inf_and_huge_points() -> void:
	var stage := _stage()
	var r := stage.assign(0, INF)
	assert_eq(float(r["after"]), 600.0)
	assert_true(is_inf(float(r["wasted"])))
	assert_true(stage.assign(1, 1.0e300)["full"])
	stage.call_bosses()
	assert_true(stage.assign(0, INF)["beaten"])
	assert_true(stage.assign(1, INF)["won"])

# --- Der Ruf ---

func test_a_full_bar_makes_its_boss_wait() -> void:
	var stage := _stage()
	assert_false(stage.can_call())
	assert_false(stage.call_bosses())
	stage.assign(1, 600.0)
	assert_eq(stage.bosses_in(Stage.BOSS_WAITING), [1] as Array[int])
	assert_eq(stage.points_needed(), 600.0)
	assert_true(stage.can_call())

func test_the_call_brings_exactly_the_waiting_bosses_and_is_final() -> void:
	var stage := _stage()
	stage.assign(0, 600.0)
	stage.assign(2, 600.0)
	assert_true(stage.call_bosses())
	assert_eq(stage.phase, Stage.Phase.FIGHT)
	assert_eq(stage.bosses_in(Stage.BOSS_STANDING), [0, 2] as Array[int])
	assert_eq(stage.targets(), [0, 2] as Array[int])
	assert_eq(stage.assign(1, 100.0), {}, "der offene Balken ist zu")
	assert_false(stage.call_bosses())

# --- Der Kampf ---

func test_every_boss_has_his_own_goal_and_points() -> void:
	var stage := _fight(3, [DealClause.HIGH_EXPECTATIONS, "", ""])
	assert_eq(int(stage.bars[0]["boss"]["goal"]), 1200)
	assert_eq(stage.points_needed(), 600.0, "der leichteste zählt")
	assert_true(stage.assign(1, 700.0)["beaten"])
	stage.assign(2, 100.0)
	assert_eq(stage.points_needed(), 500.0)
	assert_eq(stage.needed_per_hand(2), 250.0)
	assert_false(stage.assign(0, 1000.0)["beaten"])
	assert_eq(stage.points_needed(), 200.0)
	assert_eq(stage.assign(1, 10.0), {}, "ein geschlagener Boss nimmt nichts mehr")

func test_the_fight_goes_on_until_no_boss_stands() -> void:
	var stage := _fight(2)
	assert_false(stage.assign(0, 600.0)["won"])
	assert_true(stage.any_beaten(), "der Sieg ist schon sicher")
	assert_eq(stage.conclude(1), "")
	assert_eq(stage.phase, Stage.Phase.FIGHT)
	var last := stage.assign(1, 600.0)
	assert_true(last["won"])
	assert_eq(last["rewards"], [], "Löhne der Bosse bucht der Sieg")
	assert_eq(stage.phase, Stage.Phase.WON)
	assert_false(stage.is_running())
	assert_eq(stage.lost_reason(0), "")

func test_one_beaten_boss_wins_when_the_hands_run_out() -> void:
	var stage := _fight(3)
	stage.assign(1, 600.0)
	stage.assign(0, 599.0)
	assert_eq(stage.lost_reason(0), "")
	assert_eq(stage.conclude(0), "")
	assert_eq(stage.phase, Stage.Phase.WON)
	assert_eq(stage.bosses_in(Stage.BOSS_BEATEN), [1] as Array[int])
	assert_eq(stage.bosses_in(Stage.BOSS_ESCAPED), [0, 2] as Array[int])

func test_all_in_lets_only_its_own_boss_escape() -> void:
	var stage := _fight(2, [DealClause.ALL_IN, "", ""])
	assert_eq(stage.points_needed(), 600.0)
	var r := stage.assign(0, 599.0)
	assert_true(r["failed"])
	assert_false(r["won"])
	assert_eq(stage.phase, Stage.Phase.FIGHT)
	assert_eq(stage.targets(), [1] as Array[int])
	assert_true(stage.assign(1, 600.0)["won"])
	var last := _fight(2, [DealClause.ALL_IN, "", ""])
	last.assign(1, 600.0)
	assert_true(last.preview(0, 5.0)["won"], "ein anderer ist schon besiegt")
	last.assign(0, 5.0)
	assert_eq(last.phase, Stage.Phase.WON)

func test_all_in_needs_its_goal_from_one_hand() -> void:
	assert_eq(_fight(1, [DealClause.ALL_IN, "", ""]).needed_per_hand(5), 600.0)
	assert_eq(_fight(2, [DealClause.ALL_IN, "", ""]).needed_per_hand(5), 120.0, "der andere ist leichter")

func test_all_in_as_the_last_boss_loses_the_run() -> void:
	var stage := _fight(1, [DealClause.ALL_IN, "", ""])
	var shown := stage.preview(0, 599.0)
	assert_true(shown["failed"])
	assert_eq(stage.phase, Stage.Phase.FIGHT)
	stage.assign(0, 599.0)
	assert_eq(stage.phase, Stage.Phase.LOST)
	assert_eq(stage.lost_reason(9), Stage.LOST_ALL_IN)
	var strong := _fight(2, [DealClause.ALL_IN, "", ""])
	assert_false(strong.assign(1, 5.0)["failed"], "nur beim Boss mit der Kondition")
	assert_true(strong.assign(0, 600.0)["beaten"])

func test_used_combinations_count_per_boss() -> void:
	var stage := _fight(3, [DealClause.ALL_ROUNDER, DealClause.STANDARD_PROTOCOL, ""])
	stage.assign(0, 1.0, DiceScoring.TWO_KIND)
	assert_eq(stage.throttled_combos(0), [DiceScoring.TWO_KIND] as Array[String])
	assert_eq(stage.throttled_combos(1), [] as Array[String], "die Hand ging nicht an ihn")
	stage.assign(1, 1.0, DiceScoring.THREE_KIND)
	assert_eq(stage.throttled_combos(1).size(), DiceScoring.HAND_PRIORITY.size() - 1)
	assert_false(stage.throttled_combos(1).has(DiceScoring.THREE_KIND))
	stage.assign(2, 1.0, DiceScoring.TWO_KIND)
	assert_eq(stage.throttled_combos(2), [] as Array[String])

func test_parity_and_standing_clauses() -> void:
	var stage := _stage(600, [DealClause.TILTED_FLOOR, DealClause.BALANCED_SCALES, DealClause.PENALTY_FEE])
	assert_eq(stage.parity(0), DiceScoring.PARITY_ODD)
	assert_eq(stage.parity(1), DiceScoring.PARITY_EVEN)
	assert_eq(stage.parity(2), DiceScoring.PARITY_ANY)
	stage.assign(2, 600.0)
	assert_false(stage.clause_stands(DealClause.PENALTY_FEE), "wartend gilt sie nicht")
	stage.assign(0, 600.0)
	stage.call_bosses()
	assert_true(stage.clause_stands(DealClause.PENALTY_FEE))
	stage.assign(2, 600.0)
	assert_false(stage.clause_stands(DealClause.PENALTY_FEE), "mit dem Boss fällt sie")

# --- Niederlage ---

func test_every_lost_reason() -> void:
	var stage := _stage()
	stage.assign(0, 599.0)
	assert_eq(stage.lost_reason(1), "")
	assert_eq(stage.lost_reason(0), Stage.LOST_NO_BAR)
	stage.assign(0, 1.0)
	assert_eq(stage.lost_reason(0), Stage.LOST_NO_BOSS)
	stage.assign(1, 600.0)
	assert_eq(stage.lost_reason(1), "", "eine Hand für zwei Bosse genügt")
	stage.call_bosses()
	assert_eq(stage.lost_reason(1), "")
	assert_eq(stage.lost_reason(0), Stage.LOST_NO_BOSS)
	assert_eq(stage.phase, Stage.Phase.FIGHT, "lost_reason bucht nichts")
	assert_eq(stage.conclude(0), Stage.LOST_NO_BOSS)
	assert_eq(stage.phase, Stage.Phase.LOST)
	assert_eq(stage.targets(), [] as Array[int])

# --- Kopie und sinkende Ziele ---

func test_a_copy_is_independent() -> void:
	var stage := _stage()
	var twin := stage.copy()
	twin.assign(0, 600.0)
	twin.call_bosses()
	assert_eq(float(stage.bars[0]["points"]), 0.0)
	assert_eq(stage.phase, Stage.Phase.BARS)

func test_eased_goals_can_fill_sections_and_beat_bosses() -> void:
	var stage := _stage(600)
	stage.assign(0, 595.0)
	stage.assign(1, 600.0)
	var receipts := stage.ease_goals(0.97)
	assert_eq(receipts.size(), 1)
	assert_eq(_paid(receipts[0]), ["0.2"])
	assert_eq(int(stage.bars[1]["goal"]), 600, "ein voller Balken bleibt")
	assert_eq(int(stage.bars[1]["boss"]["goal"]), 582)
	stage.call_bosses()
	stage.assign(1, 570.0)
	stage.assign(0, 582.0)
	assert_true(stage.ease_goals(0.97)[0]["won"])

func test_easing_is_no_weak_hand_for_all_in() -> void:
	var stage := _fight(1, [DealClause.ALL_IN, "", ""])
	stage.ease_goals(0.97)
	assert_eq(stage.phase, Stage.Phase.FIGHT)
