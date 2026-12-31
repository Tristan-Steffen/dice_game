extends GutTest
## Die Texte der Etappe: reine Funktion von stage_state() und der Vorschau eines Balkens.

const Drive := preload("res://test/stage_drive.gd")

func after_each() -> void:
	Prestige.ENABLED = false

func _run(goal := 600, number := 1) -> GameRun:
	var run := GameRun.new_run()
	Drive.skip_to(run, number)
	Drive.begin(run, goal)
	run.choose_block(0)
	return run

## Die erste Ziel-Etappe, ein Level vor dem Ziel.
func _goal(goal := 600) -> GameRun:
	var run := _run(goal, Stage.STAGES_PER_GOAL)
	run.stage.bars[Stage.CENTER]["runs"] = run.stage.target - 1
	return run

func _slots() -> Array[Dictionary]:
	return [{"kind": PotPrize.ITEM_MONEY, "big": false, "count": 1, "bonus": 0},
		{"kind": PotPrize.ITEM_STAMP, "big": true, "count": 2, "bonus": 0}]

## Vorschau wie aus scene_root: free = Wert ohne Regeln.
func _preview(run: GameRun, i: int, points: float, more := {}) -> Dictionary:
	var out := run.preview_assign(i, points)
	out.merge({"free": points, "broken": [], "hidden": 0, "facts": {}, "key": ""})
	out.merge(more, true)
	return out

func test_the_header_names_the_stage() -> void:
	assert_eq(StageText.header({"number": 2}), "Etappe 2")
	assert_eq(StageText.header({"number": 12}), "Ziel-Etappe 12")

func test_the_opening_shop_shows_the_first_goal() -> void:
	var run := GameRun.new_run()
	var state := run.stage_state()
	var card := StageText.log_card(state)
	assert_eq(card["need_text"], "%s je Hand" % StageText.points(state["needed_per_hand"]))
	assert_eq([card["hands"], card["left"], card["average"]], [[], 0, ""], "noch keine Hand")
	assert_eq([StageText.stake_card(state, [])["side"], StageText.stake_card(state, [])["blocks"].size()], ["3 frei", GameRun.BLOCK_COUNT])
	assert_eq(card["columns"], run.hands_per_stage())
	assert_eq(StageText.goal_card(state), {"goal": "0/10", "tone": StageText.TONE_ASK})
	assert_eq(StageText.run_card(state), {"text": "0/50", "now": 0.0, "after": 0.0, "tone": StageText.TONE_CALM})
	var peek := StageText.peek_goal(state)
	assert_eq(peek["line"], "Viertel 1: Level 10 bis Etappe 3, sonst endet der Lauf.")
	assert_eq(peek["hint"], "Im Lauf fehlen noch 50 Level, das sind 13 je Viertel.")
	assert_eq(StageText.progress(state), {"now": 0.0, "after": 0.0, "target": 10})
	assert_eq(StageText.hands_figure(state), [])

func test_a_free_stage_cannot_be_lost() -> void:
	var run := _run()
	var state := run.stage_state()
	assert_eq(StageText.hands_figure(state), [str(StageText.stage_hands()), "Hände", StageText.TONE_CALM])
	assert_eq(StageText.hand_lines(state, {}, -1), {}, "ohne Zeiger kein Satz")
	assert_eq(range(3).map(func(i: int) -> String: return StageText.bar_title(state, i)), ["MENGE", "LEVEL 0 / 10", "SELTENHEIT"])
	run.block_uses.fill(0)
	run.block_uses[0] = 1
	assert_false(StageText.loses(_preview(run, 0, 10.0)))

func test_a_brought_level_is_told() -> void:
	var run := _run()
	Drive.fill_center(run, 10)
	run.hand_open = false
	assert_eq(StageText.goal_card(run.stage_state())["goal"], "10/10")
	assert_eq(StageText.goal_card(run.stage_state())["tone"], StageText.TONE_GOOD)
	assert_string_contains(StageText.peek_goal(run.stage_state())["line"], "ist sicher")
	assert_eq(StageText.log_card(run.stage_state())["need_text"], "")
	assert_eq(StageText.progress(run.stage_state())["now"], 1.0)

## Rot wird das Viertel erst, wenn es fällig wird.
func test_the_goal_warns_when_it_is_due() -> void:
	var tone := func(ahead: int, active: bool, away: int, hands: int) -> String:
		return StageText.goal_tone(ahead, {"active": active, "away": away}, hands)
	assert_eq(tone.call(7, false, 1, 5), StageText.TONE_GOOD)
	assert_eq(tone.call(-8, false, 2, 5), StageText.TONE_ASK)
	assert_eq(tone.call(-3, false, 1, 5), StageText.TONE_ASK)
	assert_eq(tone.call(-4, false, 1, 5), StageText.TONE_DANGER)
	assert_eq(tone.call(-4, true, 0, 5), StageText.TONE_ASK)
	assert_eq(tone.call(-1, true, 0, 2), StageText.TONE_DANGER)

## Ein laufendes Viertel quarter in seiner Ziel-Etappe: done sind die Level der früheren, level die in ihm.
func _quarter(quarter: int, done: Array, level: int) -> GameRun:
	var run := GameRun.new_run()
	Drive.skip_to(run, quarter * Stage.STAGES_PER_GOAL)
	run.quarter_levels.assign(done)
	Drive.begin(run, 600)
	run.stage.base = run.quarter_base(quarter)
	run.stage.bars[Stage.CENTER]["runs"] = run.stage.base + level
	run.choose_block(0)
	return run

func test_the_quarter_counts_alone_and_the_run_beside_it() -> void:
	var run := _quarter(2, [14], 4)
	var state := run.stage_state()
	assert_eq([StageText.level_of(state), StageText.run_level_of(state)], [4, 18])
	assert_eq(StageText.bar_title(state, Stage.CENTER), "LEVEL 4 / 10")
	assert_eq(StageText.growth_text(state, Stage.CENTER), "Kosten ×1,2")
	assert_eq(StageText.shop_line(state), "Viertel 2: Level 10 bis Etappe 6 · Lauf 18/50")
	assert_eq(StageText.goal_card(state)["goal"], "4/10")
	var card := StageText.run_card(state)
	assert_eq([card["text"], card["tone"]], ["18/50", StageText.TONE_CALM])
	assert_almost_eq(float(card["now"]), 0.36, 0.001)
	assert_eq(StageText.peek_goal(state), {"line": "Viertel 2: Level 10 bis Etappe 6, sonst endet der Lauf.",
		"hint": "Im Lauf fehlen noch 32 Level, das sind 11 je Viertel.", "tone": StageText.TONE_ASK})
	assert_eq(StageText.quarters(state).map(func(plate: Dictionary) -> Array: return [plate["state"], plate["levels"]]),
		[["done", 14], ["now", 4], ["ahead", 0], ["ahead", 0]])
	assert_almost_eq(float(StageText.progress(state)["now"]), 0.4, 0.001)
	run.stage.bars[Stage.CENTER]["runs"] = 26
	assert_eq(StageText.peek_goal(run.stage_state())["line"], "Viertel 2 ist sicher, nach Etappe 6 zählt es wieder ab 0.")

## Eine Hand über mehrere Level: die Stelle über der Mitte nennt Level des Viertels und den Preis danach.
func test_the_choice_names_the_price_after_the_hand() -> void:
	var run := _quarter(2, [14], 10)
	var state := run.stage_state()
	var preview := _preview(run, Stage.CENTER, 600.0)
	var receipt: Dictionary = preview["receipt"]
	assert_eq([receipt["level_before"], receipt["level_after"]], [24, 25])
	var foot := StageText.bar_foot(state, Stage.CENTER, preview)
	assert_string_starts_with(foot[0], "Level 10 → 11, ")
	assert_string_ends_with(foot[0], " · Preis 600 → %s" % StageText.points(receipt["price_after"]))
	assert_eq(foot[1], StageText.TONE_ASK)
	assert_string_contains(StageText.hand_lines(state, preview, Stage.CENTER)["hint"], "Level 10 → 11, ")
	assert_eq(StageText.run_card(state, preview)["text"], "25/50")

func test_the_last_quarter_asks_for_the_rest_of_the_run() -> void:
	var run := _quarter(4, [12, 12, 12], 9)
	var state := run.stage_state()
	assert_eq(StageText.goal_card(state)["goal"], "9/14")
	assert_eq(StageText.run_card(state)["tone"], StageText.TONE_CALM)
	assert_eq(StageText.peek_goal(state)["hint"], "Im Lauf fehlen noch 5 Level.")
	run.block_uses.fill(0)
	run.block_uses[0] = 1
	state = run.stage_state()
	assert_eq(StageText.run_card(state)["tone"], StageText.TONE_DANGER, "rot erst, wenn die Hände ausgehen")
	assert_eq(StageText.lost_text(Stage.LOST_NO_GOAL, state), "Viertel 4 verlangte Level 14, erreicht ist Level 9.")
	run.stage.bars[Stage.CENTER]["runs"] = 47
	assert_eq(StageText.lost_text(Stage.LOST_NO_GOAL, run.stage_state()), "Dem Lauf fehlen 3 Level: 47 von 50.")
	run.stage.bars[Stage.CENTER]["runs"] = 49
	assert_eq(StageText.lost_text(Stage.LOST_NO_GOAL, run.stage_state()), "Dem Lauf fehlt 1 Level: 49 von 50.")
	run.stage.bars[Stage.CENTER]["runs"] = 52
	run.block_uses.fill(1)
	run.hand_open = false
	state = run.stage_state()
	assert_eq(StageText.run_card(state)["text"], "52/50")
	assert_eq(StageText.run_card(state)["tone"], StageText.TONE_GOOD)
	assert_eq(StageText.finish_card(state)["headline"], "LAUF BEENDEN?")
	assert_eq(StageText.finish_card(state)["question"], "3 Hände bleiben · Lauf 52/50", "Energie nützt nichts mehr")

## Nach dem Angebot im Rückstand ist die Pflicht 7: ab dort fehlt nur noch das Laufziel.
func test_a_lowered_duty_decides_what_was_missed() -> void:
	var run := GameRun.new_run()
	Drive.skip_to(run, Stage.LAST_STAGE)
	run.quarter_levels.assign([12, 12, 12])
	run.goal_relief = 3
	run.run_goal_shift = -3
	Drive.begin(run, 600)
	for level: int in [6, 7, 9]:
		run.stage.bars[Stage.CENTER]["runs"] = 36 + level
		assert_eq(StageText.lost_text(Stage.LOST_NO_GOAL, run.stage_state()), "Viertel 4 verlangte Level 11, erreicht ist Level 6." if level < 7
			else "Dem Lauf fehlen %d Level: %d von 47." % [11 - level, 36 + level])

func test_the_end_of_the_run_fills_every_plate() -> void:
	var run := _quarter(4, [12, 12, 12], 13)
	run.hand_open = false
	assert_false(StageText.run_won(run.stage_state()))
	Drive.win(run)
	assert_false(StageText.run_won(run.stage_state(true)), "erst wenn der Hub es zeigt")
	assert_true(StageText.run_won(run.stage_state()))
	assert_eq(StageText.peek_goal(run.stage_state())["line"], "Alle 4 Viertel sind geschafft.")
	for state: Dictionary in [run.stage_state(true), run.stage_state()]:
		assert_eq(StageText.quarters(state).map(func(plate: Dictionary) -> int: return plate["levels"]), [12, 12, 12, run.stage.level()])
		assert_true(_states(state, 0, 12).all(func(stage: String) -> bool: return stage == StageText.STAGE_DONE))

## Vor dem ersten Ziel zahlt Aufgeben nichts, und nur unter dem Zeiger steht das.
func test_the_prestige_shows_worth_bonus_and_a_waiting_deal() -> void:
	Prestige.ENABLED = true
	var state := {"prestige": {"now": 0.0, "worth": 6.0, "step": 0, "deals": 0, "pending": false}, "goal": {"target": 20}}
	assert_eq(StageText.prestige_card(state), {"value": "6", "bonus": "", "pending": ""})
	assert_eq(StageText.peek_prestige(state)["line"], "Aufgeben zahlt erst ab dem ersten Ziel.")
	state["prestige"] = {"now": 889.0, "worth": 889.0, "step": 1, "deals": 1, "pending": true}
	var card := StageText.prestige_card(state)
	assert_eq([card["value"], card["bonus"]], ["889", BigNumber.factor(Prestige.step_bonus(1) * Prestige.deal_bonus(1), 2)])
	assert_eq(card["pending"], "×1,5 mit Level 20")
	assert_eq(StageText.peek_prestige(state)["line"], "Endet der Lauf jetzt: 889 Prestige")
	assert_eq(StageText.peek_prestige(state)["hint"], "Darin: Startkosten ×1,4, Angebote ×1,5. Mit dem nächsten Ziel ×1,5.")
	assert_eq(StageText.prestige_card({}), {})

func test_the_marks_of_the_choices_fill_one_after_the_other() -> void:
	Prestige.ENABLED = true
	var run := GameRun.new_run()
	Drive.begin(run, 600, false)
	var shares := func(level: int) -> Array:
		run.stage.bars[Stage.CENTER]["runs"] = level
		return StageText.choice_marks(run.stage_state()).map(func(mark: Dictionary) -> float: return mark["share"])
	assert_eq(shares.call(0), [0.0, 0.0, 0.0])
	assert_eq(StageText.peek_choices(run.stage_state())["line"], "Nächste Wahl ab Level 10")
	assert_eq(shares.call(20), [1.0, 0.5, 0.0])
	assert_eq(StageText.peek_choices(run.stage_state())["line"], "Nächste Wahl ab Level 30")
	assert_eq(shares.call(75), [1.0, 1.0, 1.0])
	assert_eq(StageText.peek_choices(run.stage_state())["line"], "Alle 3 Wahlen verdient")
	assert_eq(StageText.choice_marks({}), [] as Array[Dictionary])

func test_the_goal_stage_names_level_points_and_hands() -> void:
	var run := _goal()
	var state := run.stage_state()
	assert_eq(StageText.bar_title(state, 1), "LEVEL 9 / 10")
	assert_eq([StageText.goal_card(state)["goal"], StageText.goal_card(state)["tone"]], ["9/10", StageText.TONE_ASK])
	assert_eq(StageText.goal_card(state, _preview(run, 1, 600.0))["goal"], "10/10", "nach der gezeigten Hand")
	assert_eq(StageText.finish_card(state), {}, "vor seinem Level kein Beenden")
	Drive.fill_center(run)
	state = run.stage_state()
	assert_true(StageText.goal_reached(state))
	assert_eq(StageText.goal_card(state)["tone"], StageText.TONE_GOOD)

func test_the_last_hand_of_a_goal_stage_warns() -> void:
	var run := _goal()
	run.block_uses.fill(0)
	run.block_uses[0] = 1
	var state := run.stage_state()
	assert_eq(StageText.hands_figure(state), ["1", "Hand", StageText.TONE_DANGER])
	var short := _preview(run, 1, 100.0)
	assert_eq(StageText.bar_foot(state, 1, short), ["100 Punkte: LAUF VERLOREN", StageText.TONE_DANGER])
	assert_string_contains(StageText.hand_lines(state, short, 1)["hint"], "Viertel 1 verlangte Level 10, erreicht ist Level 9.")
	assert_true(StageText.bar_foot(state, 1, _preview(run, 1, 600.0))[0].begins_with("Geschafft: Level 9 → 10, "))
	assert_true(StageText.loses(_preview(run, 0, 600.0)), "auch an der Seite")

func test_the_menge_raises_and_reads_back() -> void:
	var run := _run()
	run.stage.set_kinds(_slots())
	var state := run.stage_state()
	assert_eq(StageText.side_level(state, 0), "Level 0")
	assert_eq(StageText.bar_foot(state, 0)[0], "")
	assert_eq(StageText.peek(state, 0, 0)["line"], "Voll: +1 Stück je offenem Abschnitt.")
	var full := _preview(run, 0, 700.0)
	assert_eq(StageText.bar_foot(state, 0, full)[0], "700 Punkte: voll, +1 Stück an 2 Abschnitten")
	assert_eq(StageText.hand_lines(state, full, 0)["hint"], "Voll: 1 Stück mehr an 2 offenen Abschnitten. 100 Punkte verfallen.")
	assert_eq(StageText.hands_figure(state, full)[2], StageText.TONE_ASK)
	Drive.fill(run, 0)
	Drive.fill(run, 0)
	state = run.stage_state()
	assert_eq(StageText.side_level(state, 0), "Level 2")
	assert_eq(StageText.growth_text(state, 0), "Kosten ×1,3")
	assert_string_contains(StageText.peek(state, 0, 0)["hint"], "Jetzt +2")
	assert_eq(StageText.kind_text(state["bars"][1]["kinds"][1]), "4× Stempel")
	assert_string_contains(StageText.peek(state, 1, 0)["hint"], "2 davon kommen aus der Menge.")

func test_the_rarity_shows_now_and_next() -> void:
	var run := _run()
	var now := StageText.percent(Stage.rise_at(0))
	var next := StageText.percent(Stage.rise_at(1))
	assert_string_contains(StageText.peek(run.stage_state(), 2, 0)["hint"], now)
	assert_eq(StageText.peek(run.stage_state(), 2, 0)["line"], "Voll: %s ab ungewöhnlich." % next)
	assert_eq(StageText.bar_foot(run.stage_state(), 2, _preview(run, 2, 600.0))[0], "600 Punkte: voll, %s → %s" % [now, next])

func test_a_center_hand_counts_levels_and_pieces() -> void:
	var run := _run()
	run.stage.set_kinds(_slots())
	var state := run.stage_state()
	assert_eq(StageText.bar_foot(state, 1, _preview(run, 1, 100.0))[0], "100 Punkte: noch 500 bis Level 1")
	assert_eq(StageText.bar_foot(state, 1, _preview(run, 1, 400.0))[0], "400 Punkte: 1 Stück, noch 200 bis Level 1")
	assert_eq(StageText.bar_foot(state, 1, _preview(run, 1, 600.0))[0], "Level 0 → 1, 3 Stücke · Preis 600 → %s" % StageText.points(Stage.cost_of(1, 1)))
	var two := 600.0 + Stage.cost_of(Stage.CENTER, 1)
	assert_string_contains(StageText.bar_foot(state, 1, _preview(run, 1, two))[0], "Level 0 → 2, 6 Stücke · Preis 600 → ")
	assert_eq(StageText.hand_lines(state, _preview(run, 1, two), 1)["hint"],
		"Level 0 → 2, 6 Stücke Beute. Preis 600 → %s." % StageText.points(Stage.cost_of(1, 2)))
	assert_eq(StageText.bar_foot(state, 0, _preview(run, 0, 270.0))[0], "270 Punkte: noch 330 bis voll")

func test_a_rule_that_costs_points_says_why() -> void:
	var run := _goal()
	Drive.rule(run, 1, [BarRule.FLAT])
	var state := run.stage_state()
	var hidden := _preview(run, 1, 105.0, {"free": 270.0, "hidden": 2, "key": DiceScoring.TWO_KIND})
	assert_eq(StageText.bar_foot(state, 1, hidden), ["105 statt 270: zwei Würfel zählen nicht", StageText.TONE_ASK])
	Drive.rule(run, 1, [BarRule.NARROW])
	state = run.stage_state()
	var broken := _preview(run, 1, 0.0, {"free": 270.0, "broken": [BarRule.NARROW], "facts": {"dice": 6, "rerolls": 0}})
	assert_eq(StageText.bar_foot(state, 1, broken), ["0 statt 270: 6 Würfel sind einer zu viel", StageText.TONE_DANGER])
	assert_true(StageText.bad(broken))
	assert_eq(StageText.hand_lines(state, broken, 1)["hint"], String(state["bars"][1]["rules"][0]["text"]))
	assert_eq(StageText.pit_card(state, 1, broken)["question"], "6 Würfel sind einer zu viel")
	assert_eq(StageText.pit_card(state)["question"], StageText.ASK_BAR)
	assert_eq(StageText.peek(state, 1, StageText.PART_RULE)["hint"], String(state["bars"][1]["rules"][0]["text"]))

## Jede Regel in jeder Stufe hat Kurzform und Grund, ohne offene Platzhalter.
func test_every_rule_has_a_short_form() -> void:
	for id in BarRule.ids():
		for step in BarRule.step_count(id):
			var run := _run()
			Drive.rule(run, 1, [id], step)
			var rule: Dictionary = run.stage_state()["bars"][1]["rules"][0]
			assert_ne(StageText.rule_short(rule), "", id)
			assert_false(StageText.rule_short(rule).contains("{"), id)
			assert_ne(StageText.why_broken(rule, {"dice": 6, "rerolls": 0}), "", id)
			assert_ne(StageText.rule_mark(rule), "", id)

func test_finishing_names_the_energy() -> void:
	var state := _run().stage_state()
	assert_eq(StageText.finish_card(state)["headline"], "ETAPPE BEENDEN?")
	assert_eq(StageText.finish_card(state)["question"], "6 Hände bleiben: +6 Energie · Lauf 0/50")
	state["hands_left"] = 0
	assert_eq(StageText.finish_card(state), {}, "ohne übrige Hand keine Rückfrage")

func test_a_won_stage_points_to_the_next() -> void:
	var run := _run(0, 2)
	Drive.win(run, 2)
	var state := run.stage_state()
	assert_eq(_states(state, 0, 4), ["done", "done", "next", "ahead"])
	assert_eq(StageText.win_text(run.last_win).get_slice("\n", 0), "Etappe 2 · Level 2 · +2 in dieser Etappe")
	assert_string_contains(StageText.win_text(run.last_win), "Hände ungespielt: +")

func test_a_reached_goal_shows_the_next_one() -> void:
	var run := _goal()
	Drive.win(run)
	var closing := run.stage_state(true)
	assert_true(StageText.goal_reached(closing), "bis zum Wechsel bleibt der Titel grün")
	assert_eq(StageText.bar_title(closing, 1), "LEVEL 10 / 10")
	assert_eq(_states(closing, 0, 4), ["done", "done", "done", "ahead"])
	var state := run.stage_state()
	assert_eq(StageText.goal_card(state)["goal"], "0/10")
	assert_eq(_states(state, 0, 4), ["done", "done", "done", "next"], "die Etappen des nächsten Viertels")
	assert_false(StageText.goal_reached(state), "das neue Viertel ist offen")
	assert_eq(StageText.bar_title(state, 1), "LEVEL 0 / 10")
	assert_eq(StageText.growth_text(state, 1), "Kosten ×1,2")
	assert_string_contains(StageText.win_text(run.last_win), "Viertel 1 geschafft · Level 10 · Lauf 10/50")
	assert_eq(StageText.win_text({}), "")

## Vor der Enthüllung steht nur die Art da, danach das Stück.
func test_a_section_shows_its_kind_until_it_is_revealed() -> void:
	var run := _run()
	run.stage.set_kinds(_slots())
	var state := run.stage_state()
	assert_eq(StageText.peek(state, 1, 0)["line"], "Abschnitt 1: Chips")
	assert_eq(StageText.peek(state, 1, 1)["line"], "Abschnitt 2: 2× Stempel")
	assert_string_contains(StageText.peek(state, 1, 1)["hint"], "für sich gewürfelt")
	var item := PotPrize.money_piece(Pack.RARITY_RARE)
	run.pot.add_loot(item)
	run.stage.note_earned(0, [{"item": item, "extra": false}])
	state = run.stage_state()
	assert_eq(StageText.peek(state, 1, 0, [item])["line"], "Abschnitt 1: Chips", "noch nicht enthüllt")
	assert_eq(StageText.peek(state, 1, 0)["line"], StageText.piece_label(state["bars"][1]["kinds"][0]["earned"][0]))
	run.pot.loot.clear()
	assert_eq(StageText.peek(run.stage_state(), 1, 0)["tone"], StageText.TONE_DANGER, "ein Fumble nahm es")
	run.stage.note_earned(0, [{"item": item, "extra": false, "home": true}])
	assert_string_contains(StageText.peek(run.stage_state(), 1, 0)["hint"], "Schon genommen")
	assert_eq(StageText.peek(state, -1, -1), {})

## Riesige Punktzahlen gehen nie durch int64.
func test_huge_numbers_stay_readable() -> void:
	var run := _goal()
	run.stage.set_kinds(_slots())
	var state := run.stage_state()
	for i in Stage.BAR_COUNT:
		var preview := _preview(run, i, Stage.MAX_POINTS)
		assert_string_contains(StageText.hand_lines(state, preview, i)["line"], "1e150")
		var foot: String = StageText.bar_foot(state, i, preview)[0]
		if i == Stage.CENTER:
			assert_true(foot.begins_with("Geschafft: Level 9 → "), foot)
			assert_string_contains(foot, " → %s" % StageText.points(preview["receipt"]["price_after"]))
			assert_string_contains(foot, "e1", "auch der Preis danach geht nicht durch int64")
		else:
			assert_string_contains(foot, "1e150")
		assert_eq(StageText.log_card(state, preview)["ghost"], Stage.MAX_POINTS if StageText.hand_points(preview) > 0.0 else 0.0)
	assert_eq(StageText.pit_number(1.0e300), "1e300 PUNKTE")

## Der Alarm des Schnitts gehört der Ziel-Etappe; davor wächst der Spieler noch.
func test_the_average_warns_only_at_the_goal() -> void:
	for due: bool in [false, true]:
		var run := _goal() if due else _run()
		run.stage_points = 10.0
		run.hands_taken = 1
		var card := StageText.log_card(run.stage_state())
		assert_eq(card["average"], "Schnitt 10 je Hand")
		assert_eq(card["tone"], StageText.TONE_DANGER if due else StageText.TONE_CALM)

func _states(state: Dictionary, from: int, to: int) -> Array:
	return StageText.stages_of(state).slice(from, to).map(func(stage: Dictionary) -> String: return stage["state"])

func test_the_stages_carry_their_levels_and_hands() -> void:
	var run := GameRun.new_run()
	assert_eq(_states(run.stage_state(), 0, 4), ["next", "ahead", "ahead", "ahead"])
	Drive.begin(run, 600, false)
	run.choose_block(0)
	run.book_hand(1200.0, DiceScoring.TWO_KIND, Stage.CENTER)
	Drive.win(run, 3)
	Drive.begin(run, 600)
	run.choose_block(1)
	var stages := StageText.stages_of(run.stage_state(), _preview(run, Stage.CENTER, 700.0))
	assert_eq([stages.size(), stages[0]["levels"], stages[1]["levels"], stages[2]["levels"]], [Stage.LAST_STAGE, run.stage_history[0]["levels"], 1, -1])
	assert_eq([stages[1]["state"], stages[1]["ghost"], stages[1]["left"]], ["now", 700.0, 5], "die laufende steht nach der gezeigten Hand")
	assert_eq(stages[2]["missing"], Stage.LEVELS_PER_GOAL - int(run.stage_history[0]["levels"]) - 1)
	assert_eq([stages[2]["goal"], stages[2]["quarter"], stages[3]["quarter"]], [true, 0, 1])
	assert_string_contains(StageText.peek_hand(stages[0], 0)["line"], "Hand 1: 1.200 Punkte")
	assert_string_contains(StageText.peek_hand(stages[0], 0)["hint"], "Mitte")
	assert_eq(StageText.peek_hand(stages[0], 9), {})

## Die Handleiste: jede verbrauchte Hand, auch die verfumbelte; nach dem Sieg bleibt sie stehen, neu beginnt sie leer.
func test_the_log_keeps_every_hand_of_the_stage() -> void:
	var run := _run()
	run.book_hand(120.0, DiceScoring.TWO_KIND, Stage.AMOUNT)
	run.choose_block(1)
	run.book_fumble(false)
	var state := run.stage_state()
	assert_eq(StageText.log_card(state)["hands"], [{"points": 120.0, "fumble": false, "bar": Stage.AMOUNT, "levels": 0},
		{"points": 0.0, "fumble": true, "bar": -1, "levels": 0}])
	assert_eq(StageText.log_card(state)["left"], 4)
	assert_eq(state["average_hand"], 120.0, "ein Fumble drückt den Schnitt nicht")
	run.choose_block(2)
	var card := StageText.log_card(state, _preview(run, 0, 50.0))
	assert_eq([card["ghost"], card["left"]], [50.0, 3])
	run.hand_open = false
	Drive.win(run)
	assert_gte(run.stage_state()["hand_log"].size(), 2)
	assert_eq(StageText.log_card(run.stage_state())["left"], 0)
	Drive.begin(run, 600)
	assert_eq(run.stage_state()["hand_log"], [])

func test_the_stake_shows_loot_and_the_price_of_a_fumble() -> void:
	var state := _run().stage_state()
	assert_eq([StageText.stake_card(state, [])["title"], StageText.stake_card(state, [])["side"]], ["Beute", ""])
	var loot: Array = []
	for i in 12:
		loot.append(PotPrize.money_piece(Pack.RARITY_RARE))
	var card := StageText.stake_card(state, loot, "−2 Stücke Beute")
	assert_eq(card["side"], "−2 Stücke Beute")
	assert_eq([card["pieces"].size(), card["more"]], [StageText.STAKE_PIECES - 1, 13 - StageText.STAKE_PIECES])
	assert_eq(StageText.stake_card(state, loot.slice(0, StageText.STAKE_PIECES))["more"], 0)

func test_the_level_bar_shows_the_hand() -> void:
	var run := _run()
	var way := StageText.progress(run.stage_state(), _preview(run, 1, 300.0))
	assert_almost_eq(float(way["now"]), 0.0, 0.0001)
	assert_almost_eq(float(way["after"]), 0.05, 0.0001, "ein halbes von zehn Leveln")

func test_the_fumble_names_its_price() -> void:
	assert_eq(StageText.peek_fumble("−2 Stücke Beute")["line"], "Fumble: −2 Stücke Beute")
	assert_eq(StageText.peek_fumble("")["line"], "Fumble: nur die Hand")

func test_dead_words_stay_dead() -> void:
	var run := _goal()
	var said := ""
	for state: Dictionary in [GameRun.new_run().stage_state(), _run().stage_state(), run.stage_state()]:
		said += str(StageText.peek_goal(state)) + str(StageText.goal_card(state)) + str(StageText.peek_prestige(state)) + str(StageText.log_card(state)) + str(StageText.stake_card(state, []))
		for i in Stage.BAR_COUNT:
			said += str(StageText.bar_foot(state, i)) + StageText.bar_title(state, i) + str(StageText.peek(state, i, 0))
	for word in ["Boss", "BOSS", "Akt ", "Endlos", "Sieg", "Durchgang", "Doppel", "neue Regel", "GESICHERT"]:
		assert_false(said.contains(word), word)
