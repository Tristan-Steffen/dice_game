extends GutTest
## Die Texte der Etappe: reine Funktion von stage_state() und der Vorschau eines Balkens.

const Drive := preload("res://test/stage_drive.gd")

func _run(goal := 600) -> GameRun:
	var run := GameRun.new_run()
	Drive.begin(run, goal)
	run.choose_block(0)
	return run

## Vorschau wie aus scene_root: free = Wert ohne Regeln.
func _preview(run: GameRun, i: int, points: float, more := {}) -> Dictionary:
	var out := run.preview_assign(i, points)
	out.merge({"free": points, "broken": [], "hidden": 0, "facts": {}, "key": ""})
	out.merge(more, true)
	return out

func test_the_shop_phase_names_the_next_stage() -> void:
	var state := GameRun.new_run().stage_state()
	var lines := StageText.hub_lines(state)
	assert_eq(lines["line"], "Der Laden ist offen.")
	assert_string_contains(lines["hint"], "FERTIG beginnt Etappe 1: %s Punkte bis zum Ziel" % StageText.points(GameRun.BASE_GOAL))
	assert_eq(StageText.figures(state)[0], [str(StageText.stage_hands()), "Hände", StageText.TONE_CALM])
	assert_eq(StageText.cards(state)[0]["state"], "off", "die Regeln sind noch verdeckt")
	assert_eq(StageText.hands_counter(state), "")

func test_the_fresh_stage() -> void:
	var state := _run().stage_state()
	assert_eq(StageText.header(state), "Etappe 1 von 6")
	assert_eq(StageText.hands_counter(state), "%d HÄNDE" % StageText.stage_hands())
	assert_eq(StageText.hub_lines(state)["line"], "Fülle den mittleren Balken.")
	assert_eq(range(3).map(func(i: int) -> String: return StageText.bar_title(state, i)), ["MENGE", "ZIEL 1×", "SELTENHEIT 11 %"])
	assert_eq(StageText.bar_foot(state, 0)[1], StageText.TONE_CALM)
	assert_eq(StageText.finish_card(state), {})

func test_the_titles_carry_the_chances() -> void:
	var run := _run()
	Drive.assign(run, 0, 400.0)
	Drive.assign(run, 2, 400.0)
	Drive.fill_center(run)
	var state := run.stage_state()
	assert_eq(StageText.bar_title(state, 0), "MENGE +50 %")
	assert_eq(StageText.bar_title(state, 1), "GESICHERT")
	assert_eq(StageText.bar_title(state, 2), "SELTENHEIT %s" % StageText.percent(run.stage.rise_chance()))

## Zwei Durchgänge als Ziel: Titel, Weg und Auftrag zählen beide.
func test_a_double_goal_counts_its_runs() -> void:
	var run := _run()
	run.stage.quota = 2
	assert_eq(StageText.bar_title(run.stage_state(), 1), "ZIEL 0 / 2")
	assert_eq(StageText.hub_lines(run.stage_state())["line"], "Fülle den mittleren Balken zweimal.")
	Drive.fill_center(run)
	assert_eq(StageText.bar_title(run.stage_state(), 1), "ZIEL 1 / 2")
	assert_eq(StageText.finish_card(run.stage_state()), {})

func test_the_amount_reads_as_doubles() -> void:
	assert_eq(StageText.amount_text(0.0), "")
	assert_eq(StageText.amount_text(0.5), "50 % Chance auf ein zweites Stück")
	assert_eq(StageText.amount_text(1.0), "jedes Stück doppelt")
	assert_eq(StageText.amount_text(1.5), "jedes Stück doppelt, 50 % auf ein drittes")

## Vorher steigt nichts: die Seiten nennen, was der VOLLE Balken gibt.
func test_the_sides_promise_only_the_full_bar() -> void:
	var run := _run()
	assert_eq(StageText.bar_foot(run.stage_state(), 0)[0], "Voll: +50 % auf ein zweites Stück")
	assert_eq(StageText.bar_foot(run.stage_state(), 2)[0], "Voll: %s Aufstieg je Stück" % StageText.percent(Stage.rise_at(1)))
	assert_eq(StageText.bar_foot(run.stage_state(), 1)[0], "")
	Drive.assign(run, 0, 200.0)
	assert_eq(StageText.bar_title(run.stage_state(), 0), "MENGE", "halb voll zählt nicht")
	Drive.fill(run, 0)
	Drive.fill(run, 0)
	assert_eq(StageText.bar_foot(run.stage_state(), 0)[0], "Voll: +50 % auf ein drittes Stück")

## Was als Nächstes kommt, steht nur bei der Wahl da.
func test_upcoming_rules_stay_unseen() -> void:
	var run := GameRun.new_run()
	Drive.begin(run, 600, false)
	var state := run.stage_state()
	var seen := str(StageText.cards(state)) + str(StageText.hub_lines(state))
	for i in Stage.BAR_COUNT:
		seen += str(StageText.bar_foot(state, i)) + str(StageText.peek(state, i, 0))
	for bar: Dictionary in state["bars"]:
		for rule: Dictionary in bar["next"]:
			assert_false(seen.contains(String(rule["name"])), rule["name"])
	assert_false(seen.to_lower().contains("danach"))

func test_each_bar_says_what_the_hand_brings() -> void:
	var run := _run()
	var state := run.stage_state()
	assert_eq(StageText.bar_foot(state, 0, _preview(run, 0, 270.0)), ["270 Punkte: noch 130 bis voll", StageText.TONE_ASK])
	assert_eq(StageText.bar_foot(state, 0, _preview(run, 0, 500.0))[0], "500 Punkte: voll, 0 % → 50 %")
	assert_eq(StageText.bar_foot(state, 2, _preview(run, 2, 400.0))[0], "400 Punkte: voll, 11 % → 27 %")
	assert_eq(StageText.bar_foot(state, 1, _preview(run, 1, 600.0))[0], "600 Punkte: Ziel erreicht")
	assert_eq(StageText.hub_lines(state, _preview(run, 1, 270.0), 1)["hint"], "Er steht dann bei 270 von 600.")

func test_a_center_hand_names_the_kinds_it_earns() -> void:
	var run := _run()
	run.stage.quota = 2
	run.stage.set_kinds([{"kind": PotPrize.ITEM_MONEY, "big": false, "count": 1}, {"kind": PotPrize.ITEM_STAMP, "big": false, "count": 1},
		{"kind": PotPrize.ITEM_PART, "big": true, "count": 2}] as Array[Dictionary])
	var state := run.stage_state()
	assert_eq(StageText.bar_foot(state, 1, _preview(run, 1, 100.0))[0], "100 Punkte")
	assert_eq(StageText.bar_foot(state, 1, _preview(run, 1, 400.0))[0], "400 Punkte: Chips und Stempel")
	assert_eq(StageText.bar_foot(state, 1, _preview(run, 1, 600.0))[0], "600 Punkte: voll, 4 Stücke Beute")

func test_a_rule_that_costs_points_says_why() -> void:
	var run := _run()
	Drive.rule(run, 0, [BarRule.NARROW, BarRule.FLAT])
	var state := run.stage_state()
	var hidden := _preview(run, 0, 105.0, {"free": 270.0, "hidden": 2, "key": DiceScoring.TWO_KIND})
	assert_eq(StageText.bar_foot(state, 0, hidden), ["105 statt 270: zwei Würfel zählen nicht", StageText.TONE_ASK])
	var broken := _preview(run, 0, 0.0, {"free": 270.0, "broken": [BarRule.NARROW], "facts": {"dice": 6, "rerolls": 0}})
	assert_eq(StageText.bar_foot(state, 0, broken), ["0 statt 270: 6 Würfel sind einer zu viel", StageText.TONE_DANGER])
	assert_true(StageText.bad(broken))
	assert_eq(StageText.hub_lines(state, broken, 0)["hint"], String(state["bars"][0]["rules"][0]["text"]))
	assert_eq(StageText.pit_card(state, 0, broken)["question"], "6 Würfel sind einer zu viel")
	assert_eq(StageText.pit_card(state)["question"], StageText.ASK_BAR)

## Jede Regel in jeder Stufe hat Kurzform und Grund, ohne offene Platzhalter.
func test_every_rule_has_a_short_form() -> void:
	for id in BarRule.ids():
		for step in BarRule.step_count(id):
			var run := _run()
			Drive.rule(run, 0, [id], step)
			var rule: Dictionary = run.stage_state()["bars"][0]["rules"][0]
			assert_ne(StageText.rule_short(rule), "", id)
			assert_false(StageText.rule_short(rule).contains("{"), id)
			assert_ne(StageText.why_broken(rule, {"dice": 6, "rerolls": 0}), "", id)
			assert_ne(StageText.rule_mark(rule), "", id)

func test_a_due_rule_asks_first() -> void:
	var run := GameRun.new_run()
	Drive.begin(run, 600, false)
	Drive.assign(run, 0, float(run.stage.bars[0]["goal"]))
	var state := run.stage_state()
	assert_eq(StageText.hub_lines(state)["line"], "Wähle die neue Regel links.")
	assert_eq(StageText.hub_lines(state)["hint"], "Der Balken beginnt neu, voll ist er bei 600 Punkte.")
	assert_eq(StageText.bar_foot(state, 0)[0], StageText.ASK_RULE)
	assert_eq(StageText.cards(state)[0]["state"], "ask")

func test_a_due_rule_at_the_center_asks_too() -> void:
	var run := GameRun.new_run()
	Drive.begin(run, 600, false)
	Drive.fill(run, Stage.CENTER)
	var state := run.stage_state()
	assert_eq(int(state["rule_choice"]), Stage.CENTER)
	assert_string_contains(StageText.hub_lines(state)["line"], "Wähle die neue Regel")
	assert_eq(StageText.hub_lines(state)["hint"], "Die Mitte beginnt neu, mit vier Abschnitten.")
	assert_ne(StageText.finish_card(state), {}, "beenden geht auch jetzt")

func test_the_last_hands_warn() -> void:
	var run := _run()
	run.block_uses.fill(0)
	run.block_uses[0] = 1
	var state := run.stage_state()
	assert_eq(StageText.hands_counter(state), "1 HAND")
	var short := _preview(run, 1, 100.0)
	assert_true(StageText.loses(short))
	assert_eq(StageText.bar_foot(state, 1, short), ["100 Punkte: LAUF VERLOREN", StageText.TONE_DANGER])
	assert_eq(StageText.bar_foot(state, 1, _preview(run, 1, 600.0)), ["600 Punkte: Ziel erreicht", StageText.TONE_ASK])

func test_a_hand_that_dooms_the_run_warns() -> void:
	var run := _run()
	run.stage.quota = 2
	run.block_uses.fill(0)
	run.block_uses[0] = 2
	var foot := StageText.bar_foot(run.stage_state(), 0, _preview(run, 0, 100.0))
	assert_eq(foot, ["100 Punkte: zu wenig Hände fürs Ziel", StageText.TONE_DANGER])

func test_a_secured_stage_may_end() -> void:
	var run := _run()
	Drive.fill_center(run)
	var state := run.stage_state()
	assert_eq(StageText.bar_title(state, 1), "GESICHERT")
	assert_eq(StageText.hub_lines(state)["tone"], StageText.TONE_GOOD)
	assert_eq(StageText.figures(state)[1], ["1×", "Mitte voll", StageText.TONE_GOOD])
	assert_string_contains(StageText.finish_card(state)["question"], StageText.hands(StageText.stage_hands()))
	state["hands_left"] = 0
	assert_eq(StageText.finish_card(state), {}, "ohne übrige Hand keine Rückfrage")

func test_a_won_stage_reads_as_a_win() -> void:
	var run := _run()
	Drive.win(run, 2)
	var state := run.stage_state()
	assert_eq(StageText.hub_lines(state)["tone"], StageText.TONE_GOOD)
	assert_eq(StageText.figures(state)[0], ["2×", "Mitte voll", StageText.TONE_GOOD])

## Vor der Enthüllung steht nur die Art da, danach das Stück.
func test_a_section_shows_its_kind_until_it_is_revealed() -> void:
	var run := _run()
	run.stage.set_kinds([{"kind": PotPrize.ITEM_MONEY, "big": false, "count": 1}, {"kind": PotPrize.ITEM_ENERGY, "big": false, "count": 1},
		{"kind": PotPrize.ITEM_STAMP, "big": true, "count": 2}] as Array[Dictionary])
	Drive.rule(run, 0, [BarRule.FLAT])
	var state := run.stage_state()
	assert_eq(StageText.peek(state, 1, 0)["line"], "Abschnitt 1: Chips")
	assert_eq(StageText.peek(state, 1, 2)["line"], "Abschnitt 3: 2× Stempel")
	assert_string_contains(StageText.peek(state, 1, 2)["hint"], "Zwei Stücke")
	var item := PotPrize.money_piece(Pack.RARITY_RARE)
	run.pot.add_loot(item)
	run.stage.note_earned(0, [{"item": item, "extra": false}])
	state = run.stage_state()
	assert_eq(StageText.peek(state, 1, 0, [item])["line"], "Abschnitt 1: Chips", "noch nicht enthüllt")
	assert_eq(StageText.peek(state, 1, 0)["line"], StageText.piece_label(state["bars"][1]["kinds"][0]["earned"][0]))
	run.pot.loot.clear()
	assert_eq(StageText.peek(run.stage_state(), 1, 0)["tone"], StageText.TONE_DANGER, "ein Fumble nahm es")
	assert_eq(StageText.peek(state, 0, StageText.PART_RULE)["hint"], String(state["bars"][0]["rules"][0]["text"]))
	assert_eq(StageText.peek(state, -1, -1), {})
