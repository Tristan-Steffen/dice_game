extends GutTest
## Die Texte der Etappe: reine Funktion von stage_state() und preview_assign().

const Drive := preload("res://test/stage_drive.gd")

func _run(goal := 600) -> GameRun:
	var run := GameRun.new_run()
	Drive.begin(run, goal)
	return run

func test_the_shop_phase_names_the_next_stage() -> void:
	var run := GameRun.new_run()
	var state := run.stage_state()
	var lines := StageText.hub_lines(state)
	assert_eq(lines["line"], "Der Laden ist offen.")
	assert_string_contains(lines["hint"], "FERTIG beginnt Etappe 1")
	assert_string_contains(lines["hint"], StageText.points(float(state["goal"])))
	assert_eq(StageText.figures(state)[2], ["8", "Hände"])
	assert_eq(StageText.boss_cards(state)[0]["state"], "off", "die Bosse sind noch verdeckt")
	assert_eq(StageText.hands_counter(state), "")

func test_the_fresh_stage() -> void:
	var state := _run().stage_state()
	assert_eq(StageText.header(state), "Etappe 1 von 6")
	assert_eq(StageText.hands_counter(state), "8 HÄNDE")
	assert_eq(StageText.hub_lines(state)["tone"], StageText.TONE_CALM)
	assert_eq(StageText.figures(state)[1][0], StageText.NONE, "ohne Boss keine Forderung")
	assert_eq(StageText.bar_foot(state, 0), ["Boss: Boss 1", StageText.TONE_CALM])

func test_a_pending_hand_asks_and_the_bars_answer() -> void:
	var run := _run()
	run.pending_points = 270.0
	var state := run.stage_state()
	assert_eq(StageText.hub_lines(state)["line"], "Wohin mit 270 Punkten?")
	var card := StageText.pit_card(state, 270.0)
	assert_eq(card, {"number": "270 PUNKTE", "question": StageText.ASK_BAR, "tone": StageText.TONE_ASK})
	assert_eq(StageText.pit_card(state, 0.0), {})
	assert_eq(StageText.hub_lines(state, run.preview_assign(1), 1)["hint"], "Balken 2 steht dann bei 270 von 600.")
	run.pending_points = 600.0
	assert_eq(StageText.bar_foot(state, 0, run.preview_assign(0)), ["voll: Boss 1 kommt dazu", StageText.TONE_ASK])

func test_waiting_bosses_pose_the_choice() -> void:
	var run := _run()
	Drive.fill(run, 0)
	var lines := StageText.hub_lines(run.stage_state())
	assert_eq(lines["line"], "Ein Boss wartet. Rufen oder weiterspielen?")
	assert_eq(lines["hint"], "Balken 2 voll: zwei Bosse und zweifacher Lohn.")
	Drive.fill(run, 1)
	assert_eq(StageText.hub_lines(run.stage_state())["line"], "2 Bosse warten. Rufen oder weiterspielen?")
	assert_eq(StageText.boss_cards(run.stage_state())[0]["tag"], "wartet")

## Gefragt wird nur, wenn der Schnitt nicht klar reicht.
func test_the_call_question_only_warns_when_it_is_risky() -> void:
	var state := {"can_call": true, "margin": "gut", "needed_per_hand": 40.0, "average_hand": 90.0}
	assert_eq(StageText.call_question(state), "")
	state["margin"] = "knapp"
	assert_string_contains(StageText.call_question(state), "40 je Hand nötig, dein Schnitt ist 90")
	state["can_call"] = false
	assert_eq(StageText.call_question(state), "")

func test_the_fight_names_the_standing_bosses() -> void:
	var run := _run()
	Drive.fight(run, 2)
	run.pending_points = 100.0
	var state := run.stage_state()
	assert_eq(StageText.hub_lines(state)["line"], "Bosskampf: 2 von 2 Bossen stehen noch.")
	assert_eq(StageText.pit_card(state, 100.0)["question"], StageText.ASK_BOSS)
	assert_eq(StageText.boss_cards(state)[2]["tag"], "nicht gerufen")
	run.stage.assign(0, 600.0)
	state = run.stage_state()
	assert_eq(StageText.hub_lines(state)["line"], "Bosskampf: noch 1 von 2 Bossen steht.")
	assert_eq(StageText.boss_cards(state)[0]["tag"], "besiegt")

func test_an_all_in_hand_that_falls_short_warns_of_the_lost_run() -> void:
	var run := _run()
	Drive.fill(run, 0)
	run.stage.bars[0]["boss"]["clause"] = DealClause.ALL_IN
	run.call_bosses()
	run.pending_points = 270.0
	var preview := run.preview_assign(0)
	assert_true(StageText.loses(preview))
	var foot := StageText.fight_foot(run.stage_state(), 0, preview)
	assert_eq(foot[1], "270 reichen nicht: LAUF VERLOREN")
	assert_eq(foot[2], StageText.TONE_DANGER)

func test_the_fight_says_that_one_boss_is_enough() -> void:
	var run := _run()
	Drive.fight(run, 2)
	run.stage.bars[1]["boss"]["clause"] = DealClause.ALL_IN
	assert_string_contains(StageText.hub_lines(run.stage_state())["hint"], "Einer genügt zum Sieg")
	var short := run.preview_assign(1, 270.0)
	assert_false(StageText.loses(short))
	assert_eq(StageText.fight_foot(run.stage_state(), 1, short)[1], "270 reichen nicht: er entkommt")
	assert_string_contains(StageText.hub_lines(run.stage_state(), run.preview_assign(0, 600.0), 0)["hint"], "der Sieg ist sicher")
	run.stage.assign(0, 600.0)
	var lines := StageText.hub_lines(run.stage_state())
	assert_string_contains(lines["hint"], "Der Sieg ist sicher")
	assert_eq(lines["tone"], StageText.TONE_GOOD)
	run.stage.assign(1, 1.0)
	assert_eq(StageText.boss_cards(run.stage_state())[1]["tag"], "entkommen")
	assert_eq(StageBarsView.bar_model(run.stage_state(), 1)["number"], StageText.ESCAPED_WORD)

func test_a_won_stage_reads_as_a_win() -> void:
	var run := _run()
	Drive.win(run, 2)
	var state := run.stage_state()
	assert_eq(StageText.hub_lines(state)["tone"], StageText.TONE_GOOD)
	assert_eq(StageText.figures(state)[0], ["2", "Bosse besiegt"])

func test_section_labels_stay_short() -> void:
	assert_eq(StageText.section_label({"rewards": [{"label": "Stempel"}, {}, {}]}, 0), "Stempel")
	assert_eq(StageText.section_label({"rewards": [{}, {}, {}]}, 2), "")
	assert_eq(StageText.section_label({"rewards": [{}, {"label": "Legendärer Zahlen-Stempel"}, {}]}, 1), "Zahlen-Stempel")

## Die Taste zählt mit, die Rückfrage ist eine Gruben-Karte und fehlt, wo nichts zu fragen ist.
func test_the_call_key_and_its_card() -> void:
	var state := {"can_call": true, "margin": "gut", "needed_per_hand": 40.0, "average_hand": 90.0, "waiting": [1]}
	assert_eq(StageText.call_word(state), "BOSS RUFEN")
	assert_eq(StageText.call_card(state), {})
	state["waiting"] = [0, 1]
	state["margin"] = "knapp"
	var card := StageText.call_card(state)
	assert_eq(card["headline"], "BOSSE RUFEN?")
	assert_eq(card["question"], StageText.call_question(state))
	assert_eq(StageText.worthless_card()["question"], StageText.WORTHLESS)

## Unter dem Balken steht nur der Name, die Farbe sagt die Seltenheit; alles übrige sagt die Auskunft.
func test_a_piece_is_named_short_and_explained_on_hover() -> void:
	var run := _run()
	var charm := Charm.all()[0]
	run.stage.bars[1]["rewards"] = [{}, {"item": {"kind": PotPrize.ITEM_CHARM, "tier": Pack.RARITY_RARE, "charm": charm}},
		{"item": PotPrize.money_piece(Pack.RARITY_COMMON)}]
	run.stage.bars[1]["boss"]["clause"] = DealClause.ALL_IN
	var state := run.stage_state()
	assert_eq(StageText.section_label(state["bars"][1], 1), charm.display_name)
	assert_eq(StageText.reward_tint(state["bars"][1]["rewards"][1], Color.WHITE), Pack.rarity_color(Pack.RARITY_RARE))
	assert_eq(StageText.reward_tint(state["bars"][1]["rewards"][0], Color.WHITE), Color.WHITE)
	var said := StageText.peek(state, 1, 1)
	assert_string_contains(said["line"], "Charm %s" % charm.display_name)
	assert_eq(said["hint"], charm.description)
	assert_string_contains(StageText.peek(state, 1, 2)["line"], "$10 in Chips")
	assert_eq(StageText.peek(state, 1, Stage.SECTIONS)["hint"], DealClause.text_for(DealClause.ALL_IN, 1))
	assert_eq(StageText.peek(state, -1, -1), {})
	assert_eq(StageText.peek(state, 0, 1), {}, "ohne Lohn nichts zu sagen")
