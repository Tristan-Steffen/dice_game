extends GutTest
## Die Worte der Etappe (StageText), rein aus dem Stand und den Belegen.

func after_each() -> void:
	Prestige.ENABLED = false

func _preview(receipt: Dictionary, more := {}) -> Dictionary:
	var out := {"receipt": receipt, "lost_reason": ""}
	out.merge(more, true)
	return out

func test_the_header_names_stage_quarter_and_boss() -> void:
	assert_eq(StageText.header(StageFixture.state(4)), "Etappe 4 von 12 · Viertel 2")
	assert_eq(StageText.header(StageFixture.state(6)), "Etappe 6 von 12 · Boss 2")
	assert_eq(StageText.header(StageFixture.state(3, 0, {"phase": "won"})), "Etappe 4 von 12 · Viertel 2", "danach gilt die nächste")

func test_the_boss_line_counts_down() -> void:
	assert_eq(StageText.boss_title(StageFixture.state(1)), "BOSS IN 2 ETAPPEN")
	assert_eq(StageText.boss_title(StageFixture.state(2)), "BOSS IN 1 ETAPPE")
	assert_eq(StageText.boss_title(StageFixture.state(2, 0, {"phase": "won"})), "NÄCHSTE ETAPPE: BOSS")
	assert_eq(StageText.boss_title(StageFixture.boss()), "BOSS")
	assert_eq(StageText.boss_title(StageFixture.won()), "ALLE BOSSE BESIEGT")
	assert_eq(StageText.boss_count(StageFixture.boss(), 20), "20 / 32")

func test_the_hands_turn_red_only_at_the_boss() -> void:
	assert_eq(StageText.hands_figure(StageFixture.state(1, 0, {"hands_left": 1})), ["1", "Hand", StageText.TONE_CALM])
	assert_eq(StageText.hands_figure(StageFixture.state(3, 0, {"hands_left": 2})), ["2", "Hände", StageText.TONE_DANGER])
	assert_eq(StageText.hands_figure(StageFixture.state(1, 0, {"phase": "won"})), [])

func test_the_choice_of_the_width() -> void:
	assert_eq(StageText.width_line({"width": 12, "pieces": 3}), "12 Lampen breit · 3 Stücke je Reihe")
	assert_eq(StageText.width_line({"width": 8, "pieces": 1}), "8 Lampen breit · 1 Stück je Reihe")
	assert_eq(StageText.widths_text([8, 10, 12]), "8 – 12")

## Die Zeile unter den Würfeln: die Rechnung und was sie am Turm tut.
func test_a_hand_says_what_it_writes() -> void:
	assert_eq(StageText.receipt_text(StageFixture.receipt(271.0, 432.0, 10)), "271 + 432 = 703: zehn Lampen, die Reihe reißt ab")
	assert_eq(StageText.receipt_text(StageFixture.receipt(0.0, 100.0, 9)), "100: noch 2 Lampen")
	assert_eq(StageText.receipt_text(StageFixture.receipt(0.0, 200.0, 9)), "200: noch 1 Lampe")
	assert_string_ends_with(StageText.receipt_text(StageFixture.receipt(0.0, 40000.0, 8)), "zwei Reihen reißen ab")

func test_a_hand_at_the_boss() -> void:
	assert_eq(StageText.receipt_text(StageFixture.boss_receipt(0.0, 100.0, 16, 7)), "100: noch 2 Lampen")
	var hit := StageFixture.boss_receipt(1.0e6, 2.0e6, 32, 11)
	assert_true(hit["beaten"])
	assert_string_ends_with(StageText.receipt_text(hit), ", geschafft")
	assert_string_contains(StageText.gain_text(hit), "3 Stücke · 32 Bits · $")

func test_the_gain_lists_rows_pieces_bits_and_money() -> void:
	assert_eq(StageText.gain_text(StageFixture.receipt(0.0, 128.0, 8, 2)), "1 Reihe · 2 Stücke · 8 Bits · $1")
	assert_eq(StageText.gain_text(StageFixture.receipt(0.0, 3.0, 8)), "")

func test_the_pit_line_has_a_tone() -> void:
	assert_eq(StageText.pit_card({}), {})
	assert_eq(StageText.pit_card(_preview(StageFixture.receipt(0.0, 128.0, 8)))["tone"], StageText.TONE_GOOD)
	assert_eq(StageText.pit_card(_preview(StageFixture.receipt(0.0, 3.0, 8)))["tone"], StageText.TONE_ASK)
	assert_eq(StageText.pit_card(_preview(StageFixture.boss_receipt(0.0, 3.0, 16, 2), {"lost_reason": "boss"}))["tone"], StageText.TONE_DANGER)
	assert_eq(StageText.pit_card(_preview(StageFixture.receipt(0.0, 0.0, 8)))["question"], StageText.WORTHLESS)
	assert_string_contains(StageText.pit_card(_preview({}, {"facts": {"boot_mult": 12.0}}))["question"], "Urlader")

func test_the_price_of_a_fumble() -> void:
	var state := StageFixture.state(1)
	assert_eq(StageText.fumble_line(state), "Fumble: nur die Hand", "es brennt noch nichts")
	state["tower"]["value"] = 40.0
	assert_eq(StageText.fumble_line(state), "Fumble: Hand weg, die Reihe geht aus")
	assert_eq(StageText.fumble_line(StageFixture.boss()), "Fumble: nur die Hand")

func test_the_log_of_the_hands() -> void:
	assert_eq(StageText.hand_row(1, StageFixture.hand(271.0, 2, 16)), ["2", "271", "2 Reihen · 16 Bits", StageText.TONE_CALM])
	assert_eq(StageText.hand_row(0, StageFixture.hand(0.0, 0, 0, true)), ["1", "Fumble", "", StageText.TONE_DANGER])
	var said := StageText.peek_hands(StageFixture.late())
	assert_eq((said["rows"] as Array).size(), 5)
	assert_eq(StageText.peek_hands(StageFixture.won()), {})

func test_the_question_before_the_end_of_a_stage() -> void:
	assert_eq(StageText.finish_card(StageFixture.boss()), {}, "einen Boss beendet man nicht")
	var state := StageFixture.state(1, 0, {"hands_left": 2, "finish_energy": 2})
	assert_eq(StageText.finish_card(state)["question"], "2 Hände bleiben: +2 Energie")
	state["tower"]["value"] = 5.0
	assert_string_ends_with(StageText.finish_card(state)["question"], "was noch hängt, verfällt")
	state["hands_left"] = 0
	assert_eq(StageText.finish_card(state), {})

func test_the_head_of_the_payout() -> void:
	var win := {"number": 4, "boss": false, "quarter": 2, "rows": 3, "bits": 30, "money": 14, "hands": 2, "energy": 2}
	assert_eq(StageText.win_text(win), "Etappe 4 geschafft · 3 Reihen · 30 Bits · $14\n2 Hände ungespielt: +2 Energie")
	win.merge({"boss": true, "rows": 0, "hands": 2, "energy": 1}, true)
	assert_string_starts_with(StageText.win_text(win), "Boss 2 besiegt · 30 Bits")
	assert_string_ends_with(StageText.win_text(win), "der Speicher ist voll")
	assert_eq(StageText.win_text({}), "")

func test_a_lost_run_names_how_close_it_was() -> void:
	var state := StageFixture.state(12, 50 * 16)
	state["chain"]["value"] = 3.0
	assert_eq(StageText.lost_text(state), "Der Boss steht noch: 52 von 64 Lampen.")
	assert_eq(StageText.lost_text(StageFixture.state(1)), "Der Boss steht noch.")

func test_the_hub_answers_for_its_parts() -> void:
	assert_eq(StageText.peek_boss(StageFixture.boss())["line"], "Der Boss hat 32 Lampen, du hast 20 davon.")
	assert_string_contains(StageText.peek_boss(StageFixture.boss())["hint"], "12")
	assert_eq(StageText.peek_boss(StageFixture.state(1))["line"], "Der Boss hat 16 Lampen, du hast noch keine davon.")
	assert_eq(StageText.peek_boss(StageFixture.won())["tone"], StageText.TONE_GOOD)
	assert_eq(StageText.peek_register(StageFixture.early())["line"], "Register: 2 von 16 Bits.")
	assert_eq(StageText.peek_quarter(StageFixture.early(), 1)["line"], "Viertel 2: Reihen mit 10, 12 oder 14 Lampen.")
	assert_eq(StageText.peek_quarter(StageFixture.boss(), 0)["tone"], StageText.TONE_GOOD)
	assert_eq(StageText.peek_quarter(StageFixture.boss(), 9), {})
	assert_eq(StageText.peek_piece({"kind": PotPrize.ITEM_PART, "tier": 2})["line"], "Modul, selten")
	assert_eq(StageText.shop_line(StageFixture.state(4, 325, {"phase": "won"})), "Boss in 2 Etappen: 20 von 32 Lampen")

func test_prestige_is_measured_in_lamps() -> void:
	var state := StageFixture.state(4, 20 * 16, {"prestige": {"now": 40.0, "worth": 40.0, "step": 1, "deals": 0}})
	assert_eq(StageText.prestige_card(state), {}, "geparkt")
	Prestige.ENABLED = true
	assert_eq(StageText.prestige_card(state)["value"], "40")
	var marks := StageText.choice_marks(state)
	assert_eq(marks[0]["share"], 1.0)
	assert_almost_eq(float(marks[1]["share"]), 0.5, 0.001)
	assert_eq(StageText.peek_choices(state)["line"], "Nächste Wahl ab %s" % StageText.lamps(RunChoices.MARKS[1]))

## Kein Satz nennt, was es nicht mehr gibt.
func test_dead_words_are_gone() -> void:
	var dead := RegEx.create_from_string("Balken|Level|Abschnitt|Ziel")
	for state: Dictionary in [StageFixture.early(), StageFixture.boss(), StageFixture.late(), StageFixture.won()]:
		var said: Array = [StageText.peek_boss(state), StageText.peek_register(state), StageText.peek_hands(state), StageText.finish_card(state),
			StageText.header(state), StageText.boss_title(state), StageText.fumble_line(state), StageText.shop_line(state)]
		for q in 4:
			said.append(StageText.peek_quarter(state, q))
		assert_null(dead.search(str(said)))
