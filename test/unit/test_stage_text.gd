extends GutTest
## Die Texte der Etappe: reine Funktion von stage_state() und der Vorschau eines Balkens.

const Drive := preload("res://test/stage_drive.gd")

func _run(goal := 600, number := 1) -> GameRun:
	var run := GameRun.new_run()
	Drive.skip_to(run, number)
	Drive.begin(run, goal)
	run.choose_block(0)
	return run

## Der erste Boss, ein Level vor dem Ziel.
func _boss(goal := 600) -> GameRun:
	var run := _run(goal, Stage.STAGES_PER_ACT)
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

func test_the_header_names_act_boss_and_endless() -> void:
	var state := {"number": 2, "count": 9}
	assert_eq(StageText.header(state), "Akt 1 · Etappe 2 von 9")
	state["number"] = 6
	assert_eq(StageText.header(state), "BOSS · Etappe 6 von 9")
	state["number"] = 10
	assert_eq(StageText.header(state), "Endlos · Etappe 10")
	state["number"] = 12
	assert_eq(StageText.header(state), "BOSS · Etappe 12")

func test_the_opening_shop_shows_the_first_boss() -> void:
	var run := GameRun.new_run()
	var state := run.stage_state()
	var card := StageText.log_card(state)
	assert_eq(card["need_text"], "%s nötig je Hand" % StageText.points(state["needed_per_hand"]))
	assert_eq([card["hands"], card["left"], card["average"]], [[], 0, ""], "noch keine Hand")
	assert_eq([StageText.stake_card(state, [])["side"], StageText.stake_card(state, [])["blocks"].size()], ["5 frei", GameRun.BLOCK_COUNT])
	var boss := StageText.boss_card(state)
	assert_eq([boss["goal"], boss["tone"]], ["0/10", StageText.TONE_CALM])
	assert_ne(boss["rule"], "")
	var peek := StageText.peek_boss(state)
	assert_eq(peek["line"], "Etappe 3 verlangt Level 10, sonst verloren.")
	assert_string_contains(peek["hint"], run.boss_rule.display_name)
	assert_string_contains(peek["hint"], run.boss_rule.text())
	assert_eq(StageText.progress(state), {"now": 0.0, "after": 0.0, "target": 10})
	assert_eq(StageText.hands_figure(state), [])

func test_a_free_stage_cannot_be_lost() -> void:
	var run := _run()
	var state := run.stage_state()
	assert_eq(StageText.hands_figure(state), [str(StageText.stage_hands()), "Hände", StageText.TONE_CALM])
	assert_eq(StageText.hand_lines(state, {}, -1), {}, "ohne Zeiger kein Satz")
	assert_eq(range(3).map(func(i: int) -> String: return StageText.bar_title(state, i)), ["MENGE", "LEVEL 0", "SELTENHEIT"])
	run.block_uses.fill(0)
	run.block_uses[0] = 1
	assert_false(StageText.loses(_preview(run, 0, 10.0)))

func test_a_brought_level_is_told() -> void:
	var run := _run()
	Drive.fill_center(run, 10)
	run.hand_open = false
	assert_eq(StageText.boss_card(run.stage_state())["goal"], "10/10")
	assert_eq(StageText.log_card(run.stage_state())["need_text"], "Level erreicht")
	assert_eq(StageText.progress(run.stage_state())["now"], 1.0)

func test_the_boss_names_level_points_and_hands() -> void:
	var run := _boss()
	var state := run.stage_state()
	assert_eq(StageText.bar_title(state, 1), "LEVEL 9 / 10")
	assert_eq([StageText.boss_card(state)["goal"], StageText.boss_card(state)["tone"]], ["9/10", StageText.TONE_ASK])
	assert_eq(StageText.boss_card(state, _preview(run, 1, 600.0))["goal"], "10/10", "nach der gezeigten Hand")
	assert_eq(StageText.finish_card(state), {}, "vor seinem Level kein Beenden")
	Drive.fill_center(run)
	state = run.stage_state()
	assert_true(StageText.boss_beaten(state))
	assert_eq(StageText.boss_card(state)["tone"], StageText.TONE_GOOD)

func test_the_last_boss_hand_warns() -> void:
	var run := _boss()
	run.block_uses.fill(0)
	run.block_uses[0] = 1
	var state := run.stage_state()
	assert_eq(StageText.hands_figure(state), ["1", "Hand", StageText.TONE_DANGER])
	var short := _preview(run, 1, 100.0)
	assert_eq(StageText.bar_foot(state, 1, short), ["100 Punkte: LAUF VERLOREN", StageText.TONE_DANGER])
	assert_string_contains(StageText.hand_lines(state, short, 1)["hint"], "Der Boss verlangte Level 10, erreicht ist Level 9.")
	assert_true(StageText.bar_foot(state, 1, _preview(run, 1, 600.0))[0].contains("Boss geschafft"))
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
	assert_eq(StageText.bar_foot(state, 1, _preview(run, 1, 600.0))[0], "600 Punkte: +1 Level, 3 Stücke")
	var two := 600.0 + Stage.cost_of(Stage.CENTER, 1)
	assert_string_contains(StageText.bar_foot(state, 1, _preview(run, 1, two))[0], "+2 Level, 6 Stücke")
	assert_eq(StageText.hand_lines(state, _preview(run, 1, two), 1)["hint"], "Level 0 → 2, 6 Stücke Beute.")
	assert_eq(StageText.bar_foot(state, 0, _preview(run, 0, 270.0))[0], "270 Punkte: noch 330 bis voll")

func test_a_rule_that_costs_points_says_why() -> void:
	var run := _boss()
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
	assert_eq(StageText.finish_card(state)["question"], "10 Hände bleiben: +10 Energie")
	state["hands_left"] = 0
	assert_eq(StageText.finish_card(state), {}, "ohne übrige Hand keine Rückfrage")

func test_a_won_stage_points_to_the_next() -> void:
	var run := _run(0, 2)
	Drive.win(run, 2)
	var state := run.stage_state()
	assert_eq(StageText.path(state)["now"].map(func(stop: Dictionary) -> String: return stop["state"]), ["done", "done", "ahead"])
	assert_eq(StageText.win_text(run.last_win).get_slice("\n", 0), "Etappe 2 · Level 2 · +2 in dieser Etappe")
	assert_string_contains(StageText.win_text(run.last_win), "Hände ungespielt: +")

func test_a_beaten_boss_shows_the_next_one() -> void:
	var run := _boss()
	Drive.win(run)
	var state := run.stage_state()
	assert_eq(StageText.boss_card(state)["goal"], "10/20")
	assert_eq(StageText.path(state)["now"][0]["number"], 4, "der nächste Akt")
	assert_eq(StageText.bar_title(state, 1), "LEVEL 10")
	assert_string_contains(StageText.win_text(run.last_win), "Boss 1 besiegt · Level 10")
	assert_eq(StageText.win_text({}), "")

## Vor der Enthüllung steht nur die Art da, danach das Stück.
func test_a_section_shows_its_kind_until_it_is_revealed() -> void:
	var run := _run()
	run.stage.set_kinds(_slots())
	var state := run.stage_state()
	assert_eq(StageText.peek(state, 1, 0)["line"], "Abschnitt 1: Chips")
	assert_eq(StageText.peek(state, 1, 1)["line"], "Abschnitt 2: 2× Stempel")
	assert_string_contains(StageText.peek(state, 1, 1)["hint"], "mindestens selten")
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
	var run := _boss()
	run.stage.set_kinds(_slots())
	var state := run.stage_state()
	for i in Stage.BAR_COUNT:
		var preview := _preview(run, i, 1.0e300)
		for text: String in [StageText.bar_foot(state, i, preview)[0], StageText.hand_lines(state, preview, i)["line"]]:
			assert_string_contains(text, "1e300")
		assert_eq(StageText.log_card(state, preview)["ghost"], 1.0e300 if StageText.hand_points(preview) > 0.0 else 0.0)
	assert_eq(StageText.pit_number(1.0e300), "1e300 PUNKTE")

## Der Alarm des Schnitts gehört dem laufenden Boss; davor wächst der Spieler noch.
func test_the_average_warns_only_at_the_boss() -> void:
	for boss: bool in [false, true]:
		var run := _boss() if boss else _run()
		run.stage_points = 10.0
		run.hands_taken = 1
		var card := StageText.log_card(run.stage_state())
		assert_eq(card["average"], "Schnitt 10")
		assert_eq(card["tone"], StageText.TONE_DANGER if boss else StageText.TONE_CALM)

func test_the_path_shows_this_act_and_the_whole_run() -> void:
	var path := StageText.path({"number": 4, "phase": "running"})
	assert_eq(path["now"].map(func(stop: Dictionary) -> String: return stop["state"]), ["now", "ahead", "ahead"])
	assert_eq(path["now"][2]["target"], 20)
	assert_eq(path["run"].size(), GameRun.STAGE_COUNT)
	assert_eq(path["run"].filter(func(stop: Dictionary) -> bool: return stop["boss"]).map(func(stop: Dictionary) -> int: return stop["target"]), [10, 20, 30])
	assert_eq([path["run"][2]["state"], path["run"][3]["state"]], ["done", "now"])
	assert_eq(StageText.path({"number": 9, "phase": "running"})["run"][0]["number"], 1)
	assert_eq(StageText.path({"number": 11, "phase": "running"})["run"][0]["number"], 10, "endlos geht es weiter")

## Die Handleiste: jede verbrauchte Hand, auch die verfumbelte; nach dem Sieg bleibt sie stehen, neu beginnt sie leer.
func test_the_log_keeps_every_hand_of_the_stage() -> void:
	var run := _run()
	run.book_hand(120.0, DiceScoring.TWO_KIND, Stage.AMOUNT)
	run.choose_block(1)
	run.book_fumble(false)
	var state := run.stage_state()
	assert_eq(StageText.log_card(state)["hands"], [{"points": 120.0, "fumble": false}, {"points": 0.0, "fumble": true}])
	assert_eq(StageText.log_card(state)["left"], 8)
	assert_eq(state["average_hand"], 120.0, "ein Fumble drückt den Schnitt nicht")
	run.choose_block(2)
	var card := StageText.log_card(state, _preview(run, 0, 50.0))
	assert_eq([card["ghost"], card["left"]], [50.0, 7])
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
	assert_eq(card["side"], "Fumble: −2 Stücke Beute")
	assert_eq([card["pieces"].size(), card["more"]], [StageText.STAKE_PIECES - 1, 5])
	assert_eq(StageText.stake_card(state, loot.slice(0, 8))["more"], 0)

func test_the_level_bar_shows_the_hand() -> void:
	var run := _run()
	var way := StageText.progress(run.stage_state(), _preview(run, 1, 300.0))
	assert_almost_eq(float(way["now"]), 0.0, 0.0001)
	assert_almost_eq(float(way["after"]), 0.05, 0.0001, "ein halbes von zehn Leveln")

func test_the_fumble_names_its_price() -> void:
	assert_eq(StageText.peek_fumble("−2 Stücke Beute")["line"], "Fumble: −2 Stücke Beute")
	assert_eq(StageText.peek_fumble("")["line"], "Fumble: nur die Hand")

func test_dead_words_stay_dead() -> void:
	var run := _boss()
	var said := ""
	for state: Dictionary in [GameRun.new_run().stage_state(), _run().stage_state(), run.stage_state()]:
		said += str(StageText.peek_boss(state)) + str(StageText.boss_card(state)) + str(StageText.log_card(state)) + str(StageText.stake_card(state, []))
		for i in Stage.BAR_COUNT:
			said += str(StageText.bar_foot(state, i)) + StageText.bar_title(state, i) + str(StageText.peek(state, i, 0))
	for word in ["Ziel", "ZIEL", "Durchgang", "Doppel", "neue Regel", "GESICHERT"]:
		assert_false(said.contains(word), word)
