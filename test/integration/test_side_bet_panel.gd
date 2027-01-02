extends GutTest
## Tier-2-Tests des Tisch-Wettfensters (SideBetPanel): Wett-Modus platziert
## Wetten gegen einen echten GameRun, nach dem Schließen wird nichts mehr gesetzt.

var panel: SideBetPanel
var run: GameRun

func after_each() -> void:
	SideBet.ENABLED = false

func before_each() -> void:
	SideBet.ENABLED = true
	run = GameRun.new_run()
	for i in SideBetPanel.OFFER_COUNT:
		run.pot.add_loot(PotPrize.money_piece(Pack.RARITY_COMMON))
	panel = SideBetPanel.new()
	panel.size = Vector2(1000, 600)
	add_child_autofree(panel)  # löst _ready aus
	panel.run = run

func _offers() -> Array[SideBet]:
	return SideBet.roll_offers(SideBetPanel.OFFER_COUNT, run.shop_tier(), pow(2.0, int(Stage.WIDTHS[0][0]) - 1), run)

## Deterministische Auslage mit Chips als Einsatz.
func _loot_offers() -> Array[SideBet]:
	var bets: Array[SideBet] = []
	for id in ["two_pair", "big_hand", "bulk_order"]:
		for t in SideBet.TEMPLATES:
			if t["id"] == id:
				var bet := SideBet._from_template(t)
				_stake(bet)
				bet.prize = StageRewards.roll_piece(run, bet.prize_tier)
				bets.append(bet)
	return bets

func _stake(bet: SideBet) -> void:
	var item := PotPrize.money_piece(Pack.RARITY_COMMON)
	run.pot.add_loot(item)
	bet.stake_loot(item)

func test_open_betting_sets_mode_and_offers():
	panel.open_betting(_offers())
	assert_eq(panel.mode, SideBetPanel.Mode.BETTING)
	assert_eq(panel.offers.size(), SideBetPanel.OFFER_COUNT)

func test_place_bet_deducts_and_registers():
	var offers := _loot_offers()
	panel.open_betting(offers)
	panel.place(0)
	assert_false(run.pot.has_loot(offers[0].stake_item), "das Stück ist gesetzt")
	assert_eq(run.active_side_bets.size(), 1, "Wette registriert")
	assert_true(panel.placed[0])

func test_place_loot_stake_takes_the_piece() -> void:
	var item := PotPrize.money_piece(Pack.RARITY_RARE)
	run.pot.add_loot(item)
	var offers := _loot_offers()
	offers[0].stake_loot(item)
	panel.open_betting(offers)
	watch_signals(panel)
	panel.place(0)
	assert_false(run.pot.has_loot(item), "das Stück liegt nicht mehr in der Grube")
	assert_eq(run.active_side_bets.size(), 1)
	assert_signal_emitted_with_parameters(panel, "bet_placed", [0])

func test_cannot_place_twice():
	panel.open_betting(_loot_offers())
	panel.place(0)
	var after := run.pot.loot.size()
	panel.place(0)
	assert_eq(run.pot.loot.size(), after, "zweiter Klick tut nichts")
	assert_eq(run.active_side_bets.size(), 1)

func test_cannot_place_after_close():
	panel.open_betting(_offers())
	panel.close_betting()
	assert_eq(panel.mode, SideBetPanel.Mode.PROGRESS)
	panel.place(0)
	assert_eq(run.active_side_bets.size(), 0, "nach dem ersten Wurf keine Wette mehr")

func test_unaffordable_not_placed():
	panel.open_betting(_loot_offers())
	run.pot.loot.clear()
	panel.place(0)
	assert_eq(run.active_side_bets.size(), 0, "ohne das Stück keine Wette")

# --- Das Urteil ------------------------------------------------------------------

func _bet(id: String) -> SideBet:
	for t in SideBet.TEMPLATES:
		if t["id"] == id:
			var bet := SideBet._from_template(t, 200.0)
			_stake(bet)
			bet.prize = PotPrize.money_piece(0)
			return bet
	return null

func _placed(ids: Array) -> Array[SideBet]:
	var bets: Array[SideBet] = []
	for id: String in ids:
		bets.append(_bet(id))
	panel.open_betting(bets)
	for i in bets.size():
		panel.place(i)
		panel.arrive(i)
	panel.close_betting()
	return bets

func _mark(index: int) -> String:
	return panel.socket_state(index)["state"]

func test_an_early_goal_is_won_and_stays_won() -> void:
	var bets := _placed(["big_hand"])
	assert_eq(panel.update_progress({"best_hand_score": bets[0].target - 1}), [] as Array[int])
	assert_eq(_mark(0), BetSocketBody.RUNNING)
	assert_eq(panel.update_progress({"best_hand_score": bets[0].target}), [0] as Array[int])
	assert_eq(_mark(0), BetSocketBody.WON)
	assert_eq(panel.update_progress({"best_hand_score": bets[0].target}), [] as Array[int], "gemeldet wird einmal")

## „Kein Fumble“ ist bis zum Ende offen: gut stehen heißt noch nicht gewonnen.
func test_a_bet_that_is_only_on_track_keeps_running() -> void:
	_placed(["clean_run"])
	panel.update_progress({"farkled": false})
	assert_eq(_mark(0), BetSocketBody.RUNNING)
	panel.update_progress({"farkled": true})
	assert_eq(_mark(0), BetSocketBody.LOST)
	assert_false(panel.socket_state(0).has("item"), "der Gewinn ist fort")

func test_the_settlement_decides_what_was_open_and_the_verdict_stays() -> void:
	var bets := _placed(["clean_run", "two_pair"])
	panel.settle([bets[0]] as Array[SideBet])
	assert_eq([_mark(0), _mark(1)], [BetSocketBody.WON, BetSocketBody.LOST])
	assert_true(panel.socket_state(0).has("item"))
	panel.take(0)
	assert_eq(_mark(0), BetSocketBody.WON, "eingelöst bleibt gewonnen")
	assert_false(panel.socket_state(0).has("item"))
	panel.open_betting([] as Array[SideBet])
	assert_eq(_mark(0), BetSocketBody.EMPTY, "die nächste Auslage räumt ab")

func test_the_prize_waits_for_the_stake() -> void:
	var item := PotPrize.money_piece(Pack.RARITY_RARE)
	run.pot.add_loot(item)
	var bet := _bet("full_house")
	bet.stake_loot(item)
	panel.open_betting([bet] as Array[SideBet])
	assert_eq(_mark(0), BetSocketBody.EMPTY)
	panel.place(0)
	assert_true(panel.socket_state(0).get("waits", false), "offen für den Einsatz")
	assert_false(panel.socket_state(0).has("item"))
	panel.arrive(0)
	assert_eq(panel.socket_state(0)["item"], bet.prize)

func test_three_equal_places_one_above_the_other() -> void:
	var rects := panel.socket_rects()
	assert_eq(rects.size(), SideBetPanel.OFFER_COUNT)
	for i in range(1, rects.size()):
		assert_almost_eq(rects[i].size, rects[0].size, Vector2.ONE * 0.01)
		assert_gt(rects[i].position.y, rects[i - 1].end.y, "mit Fuge")
	assert_almost_eq(rects[2].end.y, panel.position.y + panel.size.y, 0.01)

func test_only_a_placed_bet_answers_the_pointer() -> void:
	panel.open_betting(_loot_offers())
	var at := panel.socket_rects()[1].get_center()
	assert_eq(panel.socket_at(at), -1)
	panel.place(1)
	assert_eq(panel.socket_at(at), 1)
	assert_string_contains(panel.info_body(1), "läuft")
	assert_string_contains(panel.info_body(1), panel.prize_label(1))
