extends GutTest
## Die Topf-Entscheidung nach der Runde: die Karte in der Grube (NEHMEN / STEHEN LASSEN) und der
## Ablauf, wie scene_root ihn fährt: GameRun stellt die Entscheidung, die Karte hält, gebucht wird
## take_pot / keep_pot, erst dann geht es weiter (tests parsen scene_root nicht).

var run: GameRun

func before_each() -> void:
	run = GameRun.new_run()
	run.apply_round_start_charms()

func _card(state: Dictionary) -> PotDecisionView:
	var view := PotDecisionView.new()
	add_child_autofree(view)
	view.size = Vector2(1400, 640)
	view.open(state)
	return view

func _fill(money: int, energy: int, coin: int, goods: int) -> void:
	run.pot.crystals = {Pot.WARE_MONEY: money, Pot.WARE_ENERGY: energy, Pot.WARE_COIN: coin, Pot.WARE_GOODS: goods}

## Wie scene_root._pot_decision_state: pot_state samt Rest und Spanne nach dem Stehenlassen.
func _decision_state() -> Dictionary:
	var state := run.pot_state()
	var left := 0
	for ware: String in Pot.WARES:
		left += int(state["crystals"][ware]) - int(state["pieces"][ware]) * int(Pot.PRICE[ware])
	state["left_total"] = left
	state["keep_range"] = Pot.range_for(1, float(state["factor_next"]), run.pot_deposit_bonus())
	return state

func test_take_side_names_pieces_and_rest() -> void:
	_fill(38, 9, 21, 5)
	var lines := PotDecisionView.take_lines(_decision_state())
	assert_has(lines, "$19")
	assert_has(lines, "2 Energie")
	assert_has(lines, "1 Münze")
	assert_false(lines.has("0 Ware"), "nur Sorten mit ganzen Stücken")
	assert_has(lines, PotDecisionView.REST % "11")
	assert_has(lines, PotDecisionView.TAKE_FACTOR)

func test_keep_side_names_new_factor_and_next_range() -> void:
	_fill(4, 0, 0, 0)
	run.pot.keeps = 2
	var lines := PotDecisionView.keep_lines(_decision_state())
	assert_eq(lines[0], PotDecisionView.KEEP_FACTOR % ["×2", "×2,5"])
	var span := Pot.range_for(1, 2.5)
	assert_eq(lines[1], PotDecisionView.KEEP_RANGE % ("%d–%d" % [span.x, span.y]))
	run.pot.keeps = Pot.MAX_KEEPS
	assert_eq(PotDecisionView.keep_lines(_decision_state())[0], PotDecisionView.KEEP_MAX % "×3")

func test_nothing_whole_yet_still_offers_take() -> void:
	_fill(1, 3, 0, 0)
	var lines := PotDecisionView.take_lines(_decision_state())
	assert_eq(lines[0], PotDecisionView.NOTHING)

func test_card_buttons_report_and_book_nothing() -> void:
	_fill(38, 9, 21, 5)
	run.open_pot_decision()
	var view := _card(_decision_state())
	var said: Array = []
	view.taken.connect(func() -> void: said.append("take"))
	view.kept.connect(func() -> void: said.append("keep"))
	await wait_frames(2)
	assert_gt(view.take_button.size.x, 100.0)
	assert_lt(view.take_button.get_global_rect().end.x, view.keep_button.get_global_rect().position.x + 1.0,
		"NEHMEN links, STEHEN LASSEN rechts")
	assert_almost_eq(view.take_button.size.x, view.keep_button.size.x, 2.0, "beide Seiten gleich breit")
	var card := Rect2(view.global_position, view.size).grow(0.5)
	for label in view.find_children("*", "Label", true, false):
		assert_true(card.encloses((label as Label).get_global_rect()), "%s bleibt auf der Karte" % (label as Label).text)
	view.press_take()
	view.press_keep()
	assert_eq(said, ["take", "keep"])
	assert_true(run.pot_decision_pending, "die Karte bucht nicht selbst")
	view.close()
	view.press_take()
	assert_eq(said.size(), 2, "zu nimmt sie nichts an")

func test_round_end_holds_until_take_is_booked() -> void:
	run.pay_overcharge(0, run.cumulative_threshold(3))
	assert_true(run.open_pot_decision().is_empty(), "ohne Firmware entscheidet der Spieler")
	assert_true(run.pot_decision_pending)
	var round_before := run.round_number
	run.advance_round()
	assert_eq(run.round_number, round_before, "solange die Karte liegt, geht keine Runde weiter")
	var money := run.money
	var pieces: Dictionary = run.pot_state()["pieces"]
	var receipt := run.take_pot()
	assert_false(receipt.is_empty())
	assert_false(run.pot_decision_pending)
	assert_eq(run.money, money + int(pieces[Pot.WARE_MONEY]) + int(receipt["energy_money"]))
	assert_almost_eq(run.pot.factor(), 1.0, 0.001, "Nehmen setzt den Faktor auf ×1")
	assert_true(run.keep_pot().is_empty(), "einmal je Runde")
	run.advance_round()
	assert_eq(run.round_number, round_before + 1)

func test_keep_raises_the_factor_and_the_floor_pulses() -> void:
	run.pay_overcharge(0, run.cumulative_threshold(1))
	run.open_pot_decision()
	var receipt := run.keep_pot()
	assert_almost_eq(float(receipt["factor"]), 1.5, 0.001)
	assert_false(run.pot_decision_pending)
	var floor := PotFloorBody.new()
	add_child_autofree(floor)
	floor.setup(Vector2(7.6, 14.28))
	floor.seat(run.pot_state(), true)
	floor.pulse()
	floor.tick(PotFloorBody.PULSE_TIME * 0.5)
	assert_gt(floor.glow_of(PotFloorBody.KIND_MONEY), 0.5)

func test_live_system_decides_by_itself_and_no_card_shows() -> void:
	run.rig.add(Expansion.BACKUP)
	run.rig.install(Patch.make(Patch.LIVE_SYSTEM))
	run.pay_overcharge(0, run.cumulative_threshold(1))
	var auto := run.open_pot_decision()
	assert_false(auto.is_empty(), "das Live-System läßt selbst stehen")
	assert_true(bool(auto.get("auto", false)))
	assert_false(run.pot_decision_pending, "die Karte wird übersprungen")
	assert_ne(run.pot_take_refusal(), "")

func test_boss_win_deposits_then_decides() -> void:
	run.in_boss_round = true
	run.boss_paid = false
	var reward := run.grant_boss_reward()
	assert_gt(int(reward["receipt"]["amount"]), 0, "der Sieg zahlt ein")
	assert_true(run.pot_decision_pending, "danach dieselbe Entscheidung")
	var state := run.pot_state()
	assert_true(bool(state["decision"]))
	assert_eq(PotPanelView.note_text(state), PotPanelView.NOTE_DECIDE)

func test_fumble_receipt_shatters_on_the_floor() -> void:
	_fill(20, 10, 0, 0)
	run.pot.keeps = 3
	var booking := run.book_fumble(false)
	var lost: Dictionary = booking["pot_lost"]
	assert_eq(int(lost[Pot.WARE_MONEY]), 10)
	assert_lt(float(booking["factor"]), float(booking["factor_before"]), "der Faktor sinkt")
	var floor := PotFloorBody.new()
	add_child_autofree(floor)
	floor.setup(Vector2(7.6, 14.28))
	floor.seat({"crystals": {Pot.WARE_MONEY: 20, Pot.WARE_ENERGY: 10}}, true)
	floor.seat(run.pot_state())
	floor.shatter(lost)
	floor.tick(0.4)
	assert_gt(floor.shard_count(), 0)
