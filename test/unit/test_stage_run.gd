extends GutTest
## GameRun über Etappen: Ziele, Einsätze, Buchung einer Hand, Boni, Ende, Endlos und stage_state.

const Drive := preload("res://test/stage_drive.gd")

var run: GameRun

func before_each() -> void:
	run = GameRun.new_run()
	run.money = 0

func _rng(seed_value := 3) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng

## Eine Hand ohne Würfel: Block wählen, werfen (hand_open), buchen.
func _hand(points: float, bar: int, block := 0, combo := DiceScoring.TWO_KIND) -> Dictionary:
	assert_true(run.choose_block(block))
	run.hand_open = true
	return run.book_hand(points, combo, bar, {}, _rng())

func _leave_hands(count: int) -> void:
	run.block_uses.fill(0)
	run.block_uses[0] = count

# --- Ziele ---

func test_goals_follow_the_plan() -> void:
	var want := [600, 870, 1260, 1825, 2650, 3845]
	for i in want.size():
		assert_eq(GameRun.stage_goal(i + 1), want[i], "Etappe %d" % (i + 1))
	assert_eq(range(1, 9).map(GameRun.stage_quota), [1, 1, 2, 2, 3, 3, 3, 3])

func test_endless_goals_grow_ever_faster() -> void:
	assert_almost_eq(GameRun.stage_growth(6), 0.45, 0.0001)
	assert_almost_eq(GameRun.stage_growth(7), 0.55, 0.0001)
	assert_almost_eq(GameRun.stage_growth(9), 0.75, 0.0001)
	assert_gt(GameRun.stage_goal(8) / float(GameRun.stage_goal(7)), GameRun.stage_goal(7) / float(GameRun.stage_goal(6)))

# --- Beginn ---

func test_begin_stage_deals_uses_and_shows_every_reward() -> void:
	assert_true(run.begin_stage(_rng()))
	assert_false(run.begin_stage(), "sie läuft schon")
	assert_eq(run.hands_left(), GameRun.BLOCK_COUNT * GameRun.USES_PER_BLOCK)
	assert_eq(run.chosen_block, -1)
	assert_eq(run.presses_left(), 0)
	assert_eq([run.stage.goal, run.stage.quota], [600, 1])
	assert_false(run.shop_open())

func test_the_same_seed_rolls_the_same_stage() -> void:
	var names: Array = []
	for i in 2:
		var game := GameRun.new_run()
		game.begin_stage(_rng(12))
		var view := game.stage_state()
		names.append(view["bars"].map(func(bar: Dictionary) -> Array:
			return [bar["next"], bar["kinds"]]))
	assert_eq(names[0], names[1])

# --- Hand und Zuteilung ---

func test_the_locks_of_a_hand() -> void:
	Drive.begin(run)
	assert_false(run.can_throw(), "kein Block gewählt")
	assert_true(run.choose_block(3))
	assert_true(run.choose_block(1), "vor dem Wurf änderbar")
	assert_true(run.can_throw())
	run.hand_open = true
	assert_false(run.choose_block(2))
	assert_eq(run.book_hand(100.0, DiceScoring.TWO_KIND, -1), {}, "ohne Balken wird nichts gebucht")
	assert_eq(run.uses_left(1), GameRun.USES_PER_BLOCK)
	assert_false(run.book_hand(100.0, DiceScoring.TWO_KIND, 1).is_empty())
	assert_eq(run.uses_left(1), GameRun.USES_PER_BLOCK - 1)
	assert_eq(float(run.stage.bars[1]["points"]), 100.0)
	assert_true(run.can_throw(), "der Block bleibt gewählt")

func test_a_hand_without_points_is_still_a_hand() -> void:
	Drive.begin(run)
	var booking := _hand(0.0, 2, 0, "")
	assert_eq(float(booking["assignment"]["added"]), 0.0)
	assert_eq([run.hands_taken, run.uses_left(0), int(run.stage.bars[2]["hands"])], [1, 1, 1])
	assert_true(run.combos_taken.is_empty())

func test_a_broken_condition_makes_the_hand_worthless() -> void:
	Drive.begin(run)
	Drive.rule(run, 0, [BarRule.NARROW])
	run.choose_block(0)
	run.hand_open = true
	run.book_hand(500.0, DiceScoring.SIX_KIND, 0, run.hand_facts(6))
	assert_eq(float(run.stage.bars[0]["points"]), 0.0)
	assert_true(run.combos_taken.is_empty(), "sie wertete keine Kombination")
	run.book_hand(150.0, DiceScoring.TWO_KIND, 0, run.hand_facts(5))
	assert_eq(float(run.stage.bars[0]["points"]), 150.0)

func test_a_full_side_locks_the_next_hand_until_the_rule_is_chosen() -> void:
	run.begin_stage(_rng())
	var options: Array = run.stage.bars[0]["next"].duplicate()
	assert_eq(options.size(), 2, "beide liegen schon vorher aus")
	_hand(5000.0, 0)
	assert_eq(run.rule_choice(), 0)
	assert_false(run.can_throw() or run.choose_block(1))
	assert_null(run.choose_rule(0, 7))
	assert_eq(run.choose_rule(0, 1, _rng()), options[1])
	assert_eq(run.rule_choice(), -1)
	assert_eq(run.stage.bars[0]["rules"], [options[1]])
	assert_eq(run.stage.bars[0]["next"].size(), 2, "die nächsten zwei liegen aus")
	assert_true(run.choose_block(1))

func test_a_big_hand_puts_the_whole_run_into_the_pot() -> void:
	run.begin_stage(_rng())
	var energy := run.energy
	var kinds: Array = run.stage.bars[Stage.CENTER]["kinds"].map(func(slot: Dictionary) -> String: return slot["kind"])
	var options: Array = run.stage.bars[Stage.CENTER]["next"].duplicate()
	var booking := _hand(1.0e6, Stage.CENTER)
	var pieces: Array = booking["assignment"]["pieces"]
	assert_eq(pieces.map(func(p: Dictionary) -> String: return p["item"]["kind"]), kinds + [PotPrize.ITEM_MONEY])
	assert_eq(pieces.map(func(p: Dictionary) -> int: return p["section"]), [0, 1, 2, 2])
	assert_eq(run.pot.loot, pieces.map(func(p: Dictionary) -> Dictionary: return p["item"]))
	assert_eq([run.money, run.energy], [0, energy], "gezahlt wird nur Beute")
	assert_true(run.owned_packs.is_empty() and run.pending_parts.is_empty(), "sie gehört erst nach der Etappe dir")
	var bar := run.stage.bars[Stage.CENTER]
	assert_eq([int(bar["runs"]), int(bar["sections"]), bar["kinds"].size(), bar["earned"]], [1, 4, 4, [[], [], [], []]])
	assert_eq(run.rule_choice(), Stage.CENTER, "auch die Mitte wählt aus zweien")
	assert_same(run.choose_rule(Stage.CENTER, 1, _rng()), options[1])
	assert_true(run.can_start_hand())

func test_earned_pieces_stay_with_their_section() -> void:
	run.begin_stage(_rng())
	_hand(200.0, Stage.CENTER)
	_hand(200.0, Stage.CENTER)
	var earned: Array = run.stage.bars[Stage.CENTER]["earned"]
	assert_eq(earned.map(func(pieces: Array) -> int: return pieces.size()), [1, 1, 0])
	assert_same(earned[1][0]["item"], run.pot.loot[1])

## Die Seiten derselben Galgenfrist heben ihre Stücke nicht: gewürfelt wird mit den Chancen davor.
func test_eased_goals_pay_with_the_odds_before_the_blow() -> void:
	for i in 20:
		before_each()
		run.owned_charms.append(Charm.gallows_reprieve())
		run.begin_stage(_rng(i))
		run.stage.bars[Stage.AMOUNT]["total"] = 3
		run.stage.assign(Stage.AMOUNT, 199.0)
		run.stage.assign(Stage.CENTER, 199.0)
		var before := run.stage.amount_chance()
		assert_eq(before, 0.75)
		run.choose_block(0)
		var eased: Array = run.book_fumble(false, {"rng": _rng(i)})["eased"]
		assert_eq(eased.map(func(e: Dictionary) -> int: return e["bar"]), [Stage.AMOUNT, Stage.CENTER])
		assert_eq(run.stage.amount_chance(), 1.0)
		if (eased[1]["pieces"] as Array).size() == 1:
			return
	fail_test("bei 100 % käme immer ein Doppel, vorher galten 75 %")

func test_the_paid_pieces_reach_the_player() -> void:
	for i in 12:
		var game := GameRun.new_run()
		game.begin_stage(_rng(i))
		game.stage.bars[Stage.CENTER]["runs"] = 1  # der große Abschnitt darf Projektor und Powerbank sein
		game.stage.set_kinds(StageRewards.roll_kinds(game, game.stage, _rng(i)))
		var rows := game.storage_rows
		var ports := game.projectors
		game.money = 0
		game._settle_receipt(game.stage.assign(Stage.CENTER, 1.0e9), _rng(i))
		var loot := game.pot.loot.duplicate()
		game.finish_stage()
		var receipt := game.take_pot()
		assert_eq(receipt["loot"], loot)
		assert_true(game.pot.loot.is_empty())
		assert_eq(game.money, int(receipt["money"]))
		assert_gte(game.money, StageRewards.BIG_MONEY)
		assert_eq(game.take_pot(), {})
		for item: Dictionary in loot:
			match String(item["kind"]):
				PotPrize.ITEM_STAMP, PotPrize.ITEM_SOUL:
					assert_true(game.owned_packs.has(item["pack"]) or game.store_waiting.has(item["pack"]))
				PotPrize.ITEM_CHARM:
					assert_true(game.owned_charm_ids().has((item["charm"] as Charm).id))
				PotPrize.ITEM_POWERBANK:
					assert_eq(game.storage_rows, rows + 1)
				PotPrize.ITEM_PROJECTOR:
					assert_eq(game.projectors, ports + 1)

func test_high_flyer_pays_per_fresh_section_and_copy() -> void:
	Drive.begin(run)
	run.owned_charms.append(Charm.high_flyer())
	run.owned_charms.append(Charm.high_flyer())
	var flyer: Array = _hand(450.0, Stage.CENTER)["assignment"]["flyer"]
	assert_eq(run.money, 2 * 2 * CharmEffects.HIGH_FLYER_PER_SECTION)
	assert_eq(flyer.size(), 2)
	assert_true((_hand(10.0, Stage.CENTER)["assignment"]["flyer"] as Array).is_empty())

## Gleichstand geht an die ranghöhere; gezählt wird über Etappen hinweg.
func test_the_usual_combinations_count_the_whole_run() -> void:
	Drive.begin(run)
	_hand(1.0, 1, 0, DiceScoring.TWO_KIND)
	_hand(1.0, 1, 0, DiceScoring.TWO_KIND)
	_hand(1.0, 1, 1, DiceScoring.TWO_PAIR)
	_hand(1.0, 1, 1, DiceScoring.FULL_HOUSE)
	var want: Array[String] = [DiceScoring.TWO_KIND, DiceScoring.FULL_HOUSE, DiceScoring.TWO_PAIR]
	assert_eq(run.usual_combos(), want)
	Drive.win(run)
	Drive.begin(run)
	assert_eq(run.usual_combos(), want)
	Drive.rule(run, 0, [BarRule.REGULAR])
	assert_eq(run.bar_score_ctx(0)[DiceScoring.CTX_THROTTLED], [DiceScoring.TWO_KIND])
	assert_false(run.bar_score_ctx(1).has(DiceScoring.CTX_THROTTLED))
	assert_eq(run.bar_score_ctx(-1), {})

func test_the_average_counts_every_taken_hand() -> void:
	Drive.begin(run)
	assert_eq(run.average_hand(), 0.0)
	_hand(100.0, 0)
	_hand(300.0, 1)
	assert_eq(run.average_hand(), 200.0)

func test_the_best_hand_keeps_the_highest_total() -> void:
	for total in [120, 80, 300]:
		run.note_hand_counters({"total": total})
	assert_eq(run.best_hand, 300.0)

# --- Niederlage ---

func test_no_hand_and_no_goal_lose() -> void:
	Drive.begin(run)
	_leave_hands(2)
	assert_eq(String(_hand(1.0, Stage.CENTER)["lost"]), "")
	assert_eq(String(_hand(1.0, Stage.CENTER)["lost"]), Stage.LOST_NO_GOAL)
	assert_true(run.run_lost())
	assert_false(run.begin_stage())
	assert_eq(run.stage_state()["phase"], "lost")

func test_the_warning_stands_before_the_choice() -> void:
	Drive.begin(run)
	run.stage.quota = 2
	_leave_hands(1)
	run.choose_block(0)
	run.hand_open = true
	var bad := run.preview_assign(1, 100.0)
	assert_eq(String(bad["lost_reason"]), Stage.LOST_NO_GOAL)
	assert_eq(bad["state"]["phase"], "lost")
	assert_true(run.stage_running(), "die Vorschau bucht nichts")
	run.block_uses[0] = 2
	assert_true(run.preview_assign(1, 100.0)["doomed"], "eine Hand reicht nicht für zwei Durchgänge")
	assert_false(run.preview_assign(1, 600.0)["doomed"])

## Der letzte Einsatz entscheidet, auch wenn er ein Fumble ist.
func test_the_last_hand_ends_a_secured_stage() -> void:
	for by_fumble: bool in [false, true]:
		run = GameRun.new_run()
		run.money = 0
		Drive.begin(run)
		_leave_hands(2)
		_hand(600.0, Stage.CENTER)
		assert_true(run.stage_running(), "das Ziel sichert nur")
		assert_true(run.stage_state()["secured"])
		assert_true(run.last_win.is_empty())
		assert_eq(run.money, 0)
		var win := {}
		if by_fumble:
			run.choose_block(0)
			win = run.book_fumble(false)["win"]
		else:
			run.choose_block(0)
			assert_true(run.preview_assign(0, 5.0)["receipt"]["won"])
			win = _hand(5.0, 0)["win"]
		assert_eq([win["quota"], win["runs"], win["run_won"]], [1, 1, false])
		assert_eq([run.presses_left(), run.stages_won], [run.block_count(), 1])
		assert_eq(run.stage_state()["phase"], "won")
		assert_true(run.shop_open())

func test_a_full_side_with_the_last_hand_asks_nothing() -> void:
	run.begin_stage(_rng())
	Drive.win(run)
	run.begin_stage(_rng())
	_leave_hands(1)
	_hand(5000.0, 0)
	assert_true(run.run_lost())
	assert_eq(run.rule_choice(), -1)
	assert_false(run.stage_state()["bars"][0]["choosing"])

# --- Beenden und Boni ---

func test_finish_ends_only_a_secured_stage_without_an_open_hand() -> void:
	Drive.begin(run)
	assert_eq(run.finish_stage(), {})
	_hand(600.0, Stage.CENTER)
	assert_true(run.stage_state()["can_finish"])
	run.choose_block(0)
	run.hand_open = true
	assert_false(run.can_finish_stage())
	run.hand_open = false
	var win := run.finish_stage()
	assert_eq(int(win["runs"]), 1)
	assert_eq(run.stages_won, 1)
	assert_eq(run.finish_stage(), {}, "nur einmal")
	assert_eq([run.money, run.stages_won], [0, 1])
	assert_true(run.shop_open())
	assert_eq(run.shop_tier(), 3)
	assert_eq(run.secret_bays(), GameRun.SECRET_BAYS_MAX)
	assert_eq(run.stage_number, 1, "die Nummer steigt erst mit der nächsten Etappe")
	run.begin_stage()
	assert_eq(run.stage_number, 2)
	assert_eq(run.hands_left(), GameRun.BLOCK_COUNT * GameRun.USES_PER_BLOCK)

func test_the_player_may_finish_instead_of_choosing_a_rule() -> void:
	run.begin_stage(_rng())
	_hand(1.0e6, Stage.CENTER)
	assert_eq(run.rule_choice(), Stage.CENTER)
	assert_true(run.stage_state()["can_finish"])
	assert_false(run.finish_stage().is_empty())
	assert_eq(run.rule_choice(), -1)

func test_the_first_hand_returns_once_at_the_centre() -> void:
	Drive.begin(run)
	assert_true(run.first_hand() and run.first_hand(0))
	_hand(1.0, 0)
	assert_false(run.first_hand() or run.first_hand(1))
	Drive.fill(run, Stage.CENTER)
	Drive.rule(run, Stage.CENTER, [BarRule.SWIFT])
	Drive.rule(run, 0, [BarRule.SWIFT])
	assert_true(run.under_rule(Stage.CENTER) and run.under_rule(0) and not run.under_rule(2))
	assert_true(run.first_hand(Stage.CENTER))
	assert_false(run.first_hand() or run.first_hand(0), "nur an der Mitte")
	_hand(1.0, Stage.CENTER)
	assert_false(run.first_hand(Stage.CENTER))
	Drive.fill(run, Stage.CENTER)
	assert_false(run.first_hand(Stage.CENTER), "der dritte Durchgang eröffnet nichts")

func test_the_rerolls_belong_to_the_hand() -> void:
	Drive.begin(run)
	run.choose_block(0)
	run.note_throw({"first_throw": true})
	assert_eq(run.hand_rerolls, 0)
	run.note_throw({})
	run.note_throw({})
	assert_eq(run.hand_facts(4), {"dice": 4, "rerolls": 2, "block": 0, "first_use": true})
	run.book_hand(1.0, "", 0)
	run.note_throw({"first_throw": true})
	assert_eq(run.hand_rerolls, 0)
	assert_false(run.hand_facts(4)["first_use"])

func test_the_shop_sells_nothing_during_a_stage() -> void:
	run.money = 500
	run.energy = 20
	Drive.begin(run)
	assert_false(run.purchase_charm(Charm.rabbits_foot(), 5))
	assert_false(run.purchase_pack(Pack.number_pack(), 5))
	assert_null(run.purchase_card_pack(CardPack.roll_shop(CardPack.SORT_NUMBER, 1), 5))
	assert_false(run.buy_secret_offer(0))
	assert_eq(run.money, 500)
	Drive.win(run)
	assert_true(run.purchase_charm(Charm.rabbits_foot(), 5))

func test_six_stages_win_and_endless_goes_on() -> void:
	for n in GameRun.STAGE_COUNT:
		assert_false(run.run_won())
		Drive.win(run)
	assert_true(run.last_win["run_won"])
	assert_true(run.victory_pending())
	assert_true(run.pot_payout_pending, "auch die letzte Etappe zahlt den Topf")
	assert_false(run.begin_stage(), "der Sieg wartet auf die Wahl")
	assert_true(run.enter_endless())
	assert_false(run.enter_endless(), "nur einmal")
	assert_true(run.begin_stage())
	assert_eq(run.stage_number, 7)
	assert_eq(run.stage.goal, GameRun.stage_goal(7))
	Drive.win(run)
	assert_false(run.last_win["run_won"], "endlos gibt es keinen Sieg mehr")

func test_parked_systems_stay_silent() -> void:
	run.rig.add(Expansion.BACKUP)
	run.money = 500
	assert_false(run.side_bets_open())
	assert_false(run.buy_patch(Patch.make(Patch.RELEASE), 5))
	assert_true(run.rig.roll_patches(3).is_empty())
	Drive.win(run)
	assert_true(run.expansion_offers.is_empty() and run.firmware_offers.is_empty())
	assert_true(run.expansion_field_state().is_empty())

# --- stage_state ---

func test_the_state_before_the_first_stage_is_the_shop() -> void:
	var s := run.stage_state()
	assert_eq(s["phase"], "shop")
	assert_eq(int(s["number"]), 1)
	assert_eq(int(s["count"]), 6)
	assert_almost_eq(float(s["section"]), 200.0, 0.0001)
	assert_eq(s["bars"], [])
	assert_eq(int(s["rule_choice"]), -1)
	assert_eq(int(s["presses_left"]), run.block_count())

func test_the_state_names_everything_a_view_needs() -> void:
	run.begin_stage(_rng())
	_hand(400.0, Stage.AMOUNT, 3)
	run.choose_rule(Stage.AMOUNT, 0, _rng())
	var s := run.stage_state()
	assert_eq(s["phase"], "running")
	assert_eq(s["uses_left"], [2, 2, 2, 1] as Array[int])
	assert_eq([int(s["chosen_block"]), int(s["hands_left"]), int(s["hands_taken"])], [3, 7, 1])
	assert_false(s["secured"] or s["can_finish"] or s["doomed"] or s["hand_open"])
	assert_eq([int(s["quota"]), int(s["quota_done"]), float(s["points_needed"])], [1, 0, 600.0])
	assert_eq([s["amount_chance"], s["rise_chance"], s["odds"]], [0.5, Stage.rise_at(0), Stage.odds_at(0)])
	assert_almost_eq(float(s["needed_per_hand"]), 600.0 / 7.0, 0.001)
	assert_eq(float(s["average_hand"]), 400.0)
	assert_eq(s["margin"], GameRun.MARGIN_GOOD)
	assert_eq(s["bars"].map(func(bar: Dictionary) -> String: return bar["kind"]), ["amount", "center", "rarity"])
	var side: Dictionary = s["bars"][0]
	assert_eq([side["sections"], side["filled"], side["runs"], side["goal"], side["total"]], [3, 0, 1, 600, 2])
	assert_eq([side["rules"].size(), side["next"].size(), side["kinds"]], [1, 2, []])
	for key in ["id", "group", "name", "mark", "text"]:
		assert_ne(String(side["rules"][0][key]), "", key)
	var centre: Dictionary = s["bars"][1]
	assert_eq([centre["kinds"].size(), centre["next"].size()], [3, 2])
	for k in 3:
		var slot: Dictionary = centre["kinds"][k]
		assert_eq(slot["label"], PotPrize.KIND_NAMES[slot["kind"]])
		assert_eq([slot["big"], slot["money"], slot["paid"], slot["earned"]], [k == 2, 20 if k == 2 else 0, false, []])

func test_earned_pieces_show_their_rarity_and_whether_they_broke() -> void:
	run.begin_stage(_rng())
	_hand(450.0, Stage.CENTER)
	run.pot.loot.remove_at(1)
	var kinds: Array = run.stage_state()["bars"][Stage.CENTER]["kinds"]
	assert_eq(kinds.map(func(slot: Dictionary) -> bool: return slot["paid"]), [true, true, false])
	assert_eq(kinds.map(func(slot: Dictionary) -> int: return slot["earned"].size()), [1, 1, 0])
	assert_eq([kinds[0]["earned"][0]["shattered"], kinds[1]["earned"][0]["shattered"]], [false, true])
	for key in ["item", "label", "name", "piece", "tier", "extra"]:
		assert_true(kinds[0]["earned"][0].has(key), key)

func test_the_preview_equals_the_booking() -> void:
	run.begin_stage(_rng())
	run.choose_block(0)
	run.hand_open = true
	var shown := run.preview_assign(1, 450.0, {"combo": DiceScoring.TWO_KIND})
	assert_eq(float(run.stage.bars[1]["points"]), 0.0)
	var booked: Dictionary = run.book_hand(450.0, DiceScoring.TWO_KIND, 1)["assignment"]
	for key: String in shown["receipt"]:
		if key != "won":
			assert_eq(booked[key], shown["receipt"][key], key)
	assert_eq(run.stage_state()["hands_left"], shown["state"]["hands_left"])
	assert_eq(run.stage_state()["points_needed"], shown["state"]["points_needed"])
	assert_eq(run.stage_state()["bars"][1]["points"], shown["state"]["bars"][1]["points"])

func test_the_preview_spends_the_hand() -> void:
	Drive.begin(run)
	_leave_hands(1)
	run.choose_block(0)
	run.hand_open = true
	assert_eq(String(run.preview_assign(1, 599.0)["lost_reason"]), Stage.LOST_NO_GOAL)
	var good := run.preview_assign(1, 600.0)
	assert_eq(String(good["lost_reason"]), "")
	assert_true(good["receipt"]["secures"] and good["receipt"]["won"])
	assert_eq(int(good["state"]["hands_left"]), 0)
	assert_eq(run.preview_assign(5, 5.0), {})

func test_stage_changed_reports_every_step() -> void:
	watch_signals(run)
	run.begin_stage()
	run.choose_block(0)
	run.book_hand(1000.0, DiceScoring.TWO_KIND, 0)
	run.choose_rule(0, 0)
	assert_signal_emit_count(run, "stage_changed", 4)

func test_the_margin_light_has_three_steps() -> void:
	assert_eq(GameRun.margin_of(0.0, 100.0), "", "ohne Schnitt kein Licht")
	assert_eq(GameRun.margin_of(100.0, 0.0), "", "nichts nötig")
	assert_eq(GameRun.margin_of(150.0, 100.0), GameRun.MARGIN_GOOD)
	assert_eq(GameRun.margin_of(100.0, 100.0), GameRun.MARGIN_TIGHT)
	assert_eq(GameRun.margin_of(99.0, 100.0), GameRun.MARGIN_SHORT)
