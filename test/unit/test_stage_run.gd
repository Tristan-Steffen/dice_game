extends GutTest
## GameRun über Etappen: Einsätze, Buchung einer Hand, Boni, Bosse, Ende, Endlos und stage_state.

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

# --- Beginn ---

func test_begin_stage_deals_uses_and_keeps_the_bars() -> void:
	assert_true(run.begin_stage(_rng()))
	assert_false(run.begin_stage(), "sie läuft schon")
	assert_eq(run.hands_left(), GameRun.BLOCK_COUNT * GameRun.USES_PER_BLOCK)
	assert_eq(run.chosen_block, -1)
	assert_eq(run.presses_left(), 0)
	assert_eq([run.stage.number, run.stage.boss, run.stage.target], [1, false, 10])
	assert_false(run.shop_open())

func test_the_same_seed_rolls_the_same_stage() -> void:
	var names: Array = []
	for i in 2:
		var game := GameRun.new_run()
		game.begin_stage(_rng(12))
		var view := game.stage_state()
		names.append(view["bars"].map(func(bar: Dictionary) -> Array:
			return [bar["rules"], bar["kinds"]]))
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

func test_a_big_hand_pays_every_level() -> void:
	run.begin_stage(_rng())
	var energy := run.energy
	var first: Array = run.stage_state()["bars"][1]["kinds"].map(func(slot: Dictionary) -> String: return slot["kind"])
	var receipt: Dictionary = _hand(500.0 + 550.0 + 610.0 + 250.0, Stage.CENTER)["assignment"]
	var pieces: Array = receipt["pieces"]
	assert_eq(pieces.map(func(p: Dictionary) -> Array: return [p["step"], p["section"]]),
		[[0, 0], [0, 1], [0, 1], [1, 0], [1, 1], [1, 1], [2, 0], [2, 1], [2, 1], [3, 0]])
	assert_eq(pieces.slice(0, 3).map(func(p: Dictionary) -> String: return p["item"]["kind"]), [first[0], first[1], first[1]])
	assert_eq(int(receipt["loot_count"]), pieces.size())
	assert_eq(run.pot.loot, pieces.map(func(p: Dictionary) -> Dictionary: return p["item"]))
	assert_eq([run.money, run.energy], [0, energy], "gezahlt wird nur Beute")
	assert_true(run.owned_packs.is_empty() and run.pending_parts.is_empty(), "sie gehört erst nach der Etappe dir")
	assert_true(run.can_start_hand(), "nichts wartet auf eine Wahl")

func test_every_step_shows_the_bar_at_its_end() -> void:
	run.begin_stage(_rng())
	_hand(260.0, Stage.CENTER)
	run.pot.loot.clear()
	var steps: Array = _hand(240.0 + 550.0 + 310.0, Stage.CENTER)["assignment"]["steps"]
	var views: Array = steps.map(func(step: Dictionary) -> Dictionary: return step["view"])
	assert_eq(views.map(func(v: Dictionary) -> int: return v["runs"]), [0, 1, 2])
	assert_eq(views.map(func(v: Dictionary) -> float: return v["points"]), [500.0, 550.0, 310.0])
	assert_eq(views.map(func(v: Dictionary) -> int: return v["filled"]), [2, 2, 1])
	assert_eq(views[1]["kinds"].map(func(slot: Dictionary) -> int: return slot["earned"].size()), [1, 2])
	assert_true(views[0]["kinds"][0]["earned"][0]["shattered"], "die frühere Hand verlor es")
	assert_false(views[0]["kinds"][1]["earned"][0]["shattered"])
	assert_eq(views.back(), run.stage_state()["bars"][Stage.CENTER], "der letzte ist der gebuchte Stand")
	var side: Dictionary = _hand(9000.0, Stage.RARITY, 1)["assignment"]
	assert_eq([side["steps"].size(), side["steps"][0]["view"]["points"], side["steps"][0]["view"]["kind"]], [1, 500.0, "rarity"])

func test_the_amount_adds_a_piece_to_the_visible_bar_only() -> void:
	run.begin_stage(_rng())
	_hand(250.0, Stage.CENTER)
	assert_eq(int(_hand(500.0, Stage.AMOUNT)["assignment"]["raised"]), 1)
	_hand(600.0, Stage.AMOUNT, 1)
	var kinds: Array = run.stage_state()["bars"][1]["kinds"]
	assert_eq(kinds.map(func(slot: Dictionary) -> Array: return [slot["count"], slot["bonus"]]), [[1, 0], [4, 2]])
	run.finish_stage()
	run.take_pot()
	run.begin_stage(_rng())
	assert_eq(run.stage_state()["bars"][1]["kinds"][1]["count"], 4, "sie überlebt das Etappenende")
	var pieces: Array = _hand(250.0 + 550.0, Stage.CENTER)["assignment"]["pieces"]
	assert_eq(pieces.map(func(p: Dictionary) -> bool: return p["extra"]), [false, false, true, true, false, false, false])

func test_pieces_taken_home_are_not_shattered() -> void:
	run.begin_stage(_rng())
	_hand(250.0, Stage.CENTER)
	run.finish_stage()
	var earned: Dictionary = run.stage_state()["bars"][1]["kinds"][0]["earned"][0]
	assert_eq([earned["home"], earned["shattered"]], [false, false], "es liegt noch in der Grube")
	run.take_pot()
	for n in 2:
		earned = run.stage_state()["bars"][1]["kinds"][0]["earned"][0]
		assert_eq([earned["home"], earned["shattered"]], [true, false])
		run.begin_stage(_rng())

func test_a_monstrous_hand_ends_quickly() -> void:
	for points: float in [1.0e300, INF]:
		before_each()
		run.begin_stage(_rng())
		var began := Time.get_ticks_msec()
		var receipt: Dictionary = _hand(points, Stage.CENTER)["assignment"]
		assert_eq(int(receipt["loot_count"]), receipt["pieces"].size())
		assert_gt(run.stage.level(), 300)
		run.stage_state()
		run.finish_stage()
		run.take_pot()
		gut.p("%d Level, %d Stücke in %d ms" % [run.stage.level(), receipt["pieces"].size(), Time.get_ticks_msec() - began])
		assert_lt(Time.get_ticks_msec() - began, 4000)

func test_earned_pieces_stay_with_their_section() -> void:
	run.begin_stage(_rng())
	_hand(250.0, Stage.CENTER)
	_hand(250.0, Stage.CENTER)
	var earned: Array = run.stage.bars[Stage.CENTER]["earned"]
	assert_eq(earned, [[], []], "der zweite Abschnitt machte den Balken voll")
	_hand(275.0, Stage.CENTER, 1)
	assert_eq(run.stage.bars[Stage.CENTER]["earned"].map(func(pieces: Array) -> int: return pieces.size()), [1, 0])
	assert_same(run.stage.bars[Stage.CENTER]["earned"][0][0]["item"], run.pot.loot[3])

## Die Mitte zahlt mit dem Stand vor dem Schlag; die Menge hebt danach die nächste.
func test_the_centre_eases_before_the_sides() -> void:
	run.owned_charms.append(Charm.gallows_reprieve())
	run.begin_stage(_rng())
	for i in Stage.BAR_COUNT:
		run.stage.assign(i, 460.0)
	run.choose_block(0)
	var eased: Array = run.book_fumble(false, {"rng": _rng()})["eased"]
	assert_eq(eased.map(func(e: Dictionary) -> int: return e["bar"]), [Stage.CENTER, Stage.AMOUNT, Stage.RARITY])
	assert_eq(eased[0]["pieces"].map(func(p: Dictionary) -> bool: return p["extra"]), [false, false])
	assert_eq(eased[0]["rise_chance"], Stage.rise_at(0))
	assert_eq([run.stage.level(), run.stage.bars[1]["points"], run.stage.bars[0]["points"]], [1, 10.0, 0.0], "nur die Mitte nimmt den Rest mit")
	assert_eq(run.stage.bars[1]["kinds"].map(func(slot: Dictionary) -> int: return slot["bonus"]), [1, 1])
	assert_true(eased[0]["steps"][0].has("view"))

func test_the_paid_pieces_reach_the_player() -> void:
	for i in 12:
		var game := GameRun.new_run()
		game.begin_stage(_rng(i))
		game.money = 0
		game._settle_receipt(game.stage.assign(Stage.CENTER, 3000.0, {}, game._layer(_rng(i))), _rng(i))
		var loot := game.pot.loot.duplicate()
		game.finish_stage()
		var receipt := game.take_pot()
		assert_eq(receipt["loot"], loot)
		assert_true(game.pot.loot.is_empty())
		assert_eq(game.money, int(receipt["money"]))
		assert_eq(game.take_pot(), {})
		for item: Dictionary in loot:
			match String(item["kind"]):
				PotPrize.ITEM_STAMP, PotPrize.ITEM_SOUL:
					assert_true(game.owned_packs.has(item["pack"]) or game.store_waiting.has(item["pack"]))

func test_high_flyer_pays_per_level_and_copy() -> void:
	Drive.begin(run)
	run.owned_charms.append(Charm.high_flyer())
	run.owned_charms.append(Charm.high_flyer())
	var flyer: Array = _hand(500.0 + 550.0 + 300.0, Stage.CENTER)["assignment"]["flyer"]
	assert_eq(run.money, 2 * 2 * CharmEffects.HIGH_FLYER_PER_LEVEL)
	assert_eq(flyer.size(), 2)
	assert_true((_hand(10.0, Stage.CENTER)["assignment"]["flyer"] as Array).is_empty(), "ein Abschnitt zahlt nichts")
	_hand(500.0, Stage.AMOUNT, 1)
	assert_eq(run.money, 2 * 2 * CharmEffects.HIGH_FLYER_PER_LEVEL, "die Seiten zahlen nichts")

func test_the_jackpot_bell_rings_per_legendary_piece() -> void:
	run.owned_charms.append(Charm.jackpot_bell())
	run.begin_stage(_rng())
	run.stage.bars[Stage.RARITY]["runs"] = 12
	var receipt: Dictionary = _hand(20000.0, Stage.CENTER)["assignment"]
	var legendary: int = receipt["pieces"].filter(func(p: Dictionary) -> bool: return p["item"]["tier"] == Pack.RARITY_LEGENDARY).size()
	assert_gt(legendary, 2)
	assert_eq(run.money, legendary * CharmEffects.JACKPOT_BELL_MONEY)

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

# --- Boss ---

func _boss(number := 3) -> void:
	Drive.skip_to(run, number)
	run.begin_stage(_rng())

func test_the_rule_is_known_from_the_shop_and_holds_only_at_the_boss() -> void:
	var rule := run.boss_rule
	assert_not_null(rule)
	assert_eq(run.stage_state()["boss"]["rule"]["id"], rule.id)
	for number in [1, 2]:
		run.begin_stage(_rng())
		for bar in run.stage.bars:
			assert_eq(bar["rules"], [])
		assert_same(run.boss_rule, rule)
		run.finish_stage()
	run.begin_stage(_rng())
	assert_eq(run.stage.bars.map(func(bar: Dictionary) -> Array: return bar["rules"]), [[], [rule], []])
	assert_true(run.under_rule(Stage.CENTER) and not run.under_rule(0) and not run.under_rule(2))
	run.stage.bars[Stage.CENTER]["runs"] = 10
	run.finish_stage()
	assert_ne(run.boss_rule.id, rule.id, "der nächste Boss hat seine eigene")
	assert_eq(run.stage_state()["boss"], {"active": false, "number": 6, "index": 2, "away": 3, "target": 20,
		"rule": run._rule_view(run.boss_rule, [])})

func test_a_boss_below_his_level_loses_the_run() -> void:
	_boss()
	_leave_hands(2)
	assert_eq(String(_hand(1.0, Stage.CENTER)["lost"]), "")
	assert_eq(run.finish_stage(), {}, "BEENDEN erst ab dem Level")
	assert_eq(String(_hand(1.0, Stage.CENTER)["lost"]), Stage.LOST_NO_GOAL)
	assert_true(run.run_lost())
	assert_false(run.begin_stage())
	var s := run.stage_state()
	assert_eq([s["phase"], s["boss"]["active"], s["boss"]["number"]], ["lost", true, 3])

func test_the_boss_falls_at_his_level() -> void:
	_boss()
	run.stage.bars[Stage.CENTER]["rules"] = [] as Array[BarRule]
	_leave_hands(2)
	var receipt: Dictionary = _hand(1.0e5, Stage.CENTER)["assignment"]
	assert_true(receipt["secures"])
	assert_true(run.stage_running() and run.stage_state()["secured"], "das Level sichert nur")
	run.choose_block(0)
	assert_true(run.preview_assign(0, 5.0)["receipt"]["won"])
	var win: Dictionary = _hand(5.0, 0)["win"]
	assert_eq([win["number"], win["boss"], win["target"], win["hands"], win["energy"], win["run_won"]], [3, true, 10, 0, 0, false])
	assert_eq([win["level"], win["levels"]], [run.stage.level(), run.stage.level()])

func test_a_level_brought_along_wins_but_keeps_the_rule() -> void:
	Drive.skip_to(run, 2)
	run.begin_stage(_rng())
	Drive.fill_center(run, 11, _rng())
	run.finish_stage()
	run.begin_stage(_rng())
	assert_true(run.stage_state()["secured"] and run.stage_state()["can_finish"] and run.under_rule(Stage.CENTER))
	assert_eq(float(run.stage_state()["points_needed"]), 0.0)
	run.block_uses.fill(0)
	run.block_uses[0] = 1
	run.choose_block(0)
	assert_eq(String(run.book_fumble(false)["lost"]), "")
	assert_eq(run.stages_won, 3)

func test_the_warning_stands_before_the_choice() -> void:
	_boss()
	_leave_hands(1)
	run.choose_block(0)
	run.hand_open = true
	var bad := run.preview_assign(1, 100.0)
	assert_eq(String(bad["lost_reason"]), Stage.LOST_NO_GOAL)
	assert_eq(bad["state"]["phase"], "lost")
	assert_true(run.stage_running(), "die Vorschau bucht nichts")
	assert_eq(run.preview_assign(1, 1.0e5)["lost_reason"], "")

func test_a_free_stage_ends_won_however_little_it_brought() -> void:
	for by_fumble: bool in [false, true]:
		before_each()
		Drive.begin(run)
		_leave_hands(1)
		run.choose_block(0)
		var win: Dictionary = run.book_fumble(false)["win"] if by_fumble else _hand(5.0, 0)["win"]
		assert_eq([win["number"], win["boss"], win["level"], win["hands"], win["run_won"]], [1, false, 0, 0, false])
		assert_eq([run.presses_left(), run.stages_won, run.stage_state()["phase"]], [run.block_count(), 1, "won"])
		assert_true(run.shop_open())

# --- Beenden und Boni ---

func test_finishing_pays_energy_for_every_unplayed_hand() -> void:
	Drive.begin(run)
	run.energy = 1
	assert_eq(run.stage_state()["finish_energy"], 10)
	_hand(5.0, 0)
	run.choose_block(0)
	run.hand_open = true
	assert_eq(run.finish_stage(), {}, "nicht mit offener Hand")
	run.hand_open = false
	var win := run.finish_stage()
	assert_eq([win["hands"], win["energy"], run.energy], [9, 9, 10])
	assert_eq(run.finish_stage(), {}, "nur einmal")
	assert_eq([run.money, run.stages_won, run.shop_tier()], [0, 1, 3])
	assert_eq(run.stage_number, 1, "die Nummer steigt erst mit der nächsten Etappe")
	run.begin_stage()
	assert_eq(run.stage_number, 2)
	run.energy = run.energy_cap() - 4
	win = run.finish_stage()
	assert_eq([win["hands"], win["energy"], run.energy], [10, 4, run.energy_cap()], "der Überlauf verfällt")

func test_the_vault_waits_for_the_first_boss() -> void:
	for number in [1, 2, 3]:
		assert_eq(run.secret_bays(), GameRun.SECRET_BAYS)
		assert_eq(run.secret_stock.size(), GameRun.SECRET_BAYS)
		Drive.win(run)
	assert_eq(run.secret_bays(), GameRun.SECRET_BAYS_MAX)
	assert_eq(run.secret_stock.size(), GameRun.SECRET_BAYS_MAX)

func test_the_first_hand_returns_at_the_centre_of_a_boss() -> void:
	Drive.begin(run)
	assert_true(run.first_hand() and run.first_hand(0))
	_hand(1.0, 0)
	assert_false(run.first_hand() or run.first_hand(1))
	run.finish_stage()
	_boss()
	_hand(1.0, 0)
	assert_true(run.first_hand(Stage.CENTER))
	assert_false(run.first_hand() or run.first_hand(0), "nur an der Mitte")
	_hand(1.0, Stage.CENTER)
	assert_false(run.first_hand(Stage.CENTER))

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

func test_nine_stages_win_and_endless_goes_on() -> void:
	for n in GameRun.STAGE_COUNT:
		assert_false(run.run_won())
		Drive.win(run)
	assert_true(run.last_win["run_won"])
	assert_true(run.victory_pending())
	assert_true(run.pot_payout_pending, "auch die letzte Etappe zahlt den Topf")
	assert_false(run.begin_stage(), "der Sieg wartet auf die Wahl")
	assert_true(run.enter_endless())
	assert_false(run.enter_endless(), "nur einmal")
	assert_eq(run.stage_state()["boss"]["target"], 40)
	assert_true(run.begin_stage())
	assert_eq([run.stage_number, run.stage.boss, run.stage.level()], [10, false, 30], "die Balken bleiben")
	for n in 3:
		Drive.win(run)
		assert_false(run.last_win["run_won"], "endlos gibt es keinen Sieg mehr")
	assert_eq([run.last_win["boss"], run.last_win["target"]], [true, 40])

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
	assert_eq([s["phase"], s["number"], s["count"], s["act"], s["bars"], s["level"]], ["shop", 1, 9, 1, [], 0])
	assert_eq([s["boss"]["active"], s["boss"]["number"], s["boss"]["index"], s["boss"]["away"], s["boss"]["target"]], [false, 3, 1, 3, 10])
	for key in ["id", "group", "name", "mark", "text"]:
		assert_ne(String(s["boss"]["rule"][key]), "", key)
	assert_eq(float(s["points_needed"]), Stage.new().points_to(10))
	assert_false(s["secured"] or s["can_finish"])
	assert_eq([s["finish_energy"], s["presses_left"]], [0, run.block_count()])

func test_the_state_names_everything_a_view_needs() -> void:
	run.begin_stage(_rng())
	_hand(500.0, Stage.AMOUNT, 3)
	var s := run.stage_state()
	assert_eq(s["phase"], "running")
	assert_eq(s["uses_left"], [2, 2, 2, 1, 2] as Array[int])
	assert_eq([int(s["chosen_block"]), int(s["hands_left"]), int(s["hands_taken"])], [3, 9, 1])
	assert_true(s["secured"] and s["can_finish"] and not s["hand_open"])
	assert_eq([s["finish_energy"], s["level"], s["levels_won"], s["boss"]["away"]], [9, 0, 0, 2])
	assert_eq([s["rise_chance"], s["odds"]], [Stage.rise_at(0), Stage.odds_at(0)])
	assert_eq(float(s["points_needed"]), run.stage.points_to(10))
	assert_almost_eq(float(s["needed_per_hand"]), float(s["points_needed"]) / 29.0, 0.001, "die Hände bis zum Ende des Bosses")
	assert_eq(float(s["average_hand"]), 500.0)
	assert_eq(s["margin"], GameRun.MARGIN_GOOD)
	assert_eq(s["bars"].map(func(bar: Dictionary) -> String: return bar["kind"]), ["amount", "center", "rarity"])
	var side: Dictionary = s["bars"][0]
	assert_eq([side["sections"], side["filled"], side["runs"], side["goal"], side["total"], side["rules"], side["kinds"]], [1, 0, 1, 600.0, 1, [], []])
	var centre: Dictionary = s["bars"][1]
	assert_eq([centre["sections"], centre["kinds"].size()], [2, 2])
	for k in 2:
		var slot: Dictionary = centre["kinds"][k]
		assert_eq(slot["label"], PotPrize.KIND_NAMES[slot["kind"]])
		assert_eq([slot["big"], slot["count"], slot["bonus"], slot["paid"], slot["earned"]], [k == 1, 3 if k == 1 else 2, 1, false, []])

func test_the_boss_view_counts_down() -> void:
	var seen: Array = []
	for n in 7:
		seen.append(run.stage_state()["boss"]["away"])
		if n % 2 == 0:
			run.begin_stage()
		else:
			Drive.win(run)
	assert_eq(seen, [3, 2, 2, 1, 1, 0, 3], "Laden, Etappe 1, Laden, …, Boss, Laden")

func test_earned_pieces_show_their_rarity_and_whether_they_broke() -> void:
	run.begin_stage(_rng())
	_hand(500.0 + 550.0 + 610.0 + 500.0, Stage.CENTER)
	run.pot.loot.remove_at(run.pot.loot.size() - 1)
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
	var shown := run.preview_assign(1, 1550.0, {"combo": DiceScoring.TWO_KIND})
	assert_eq(float(run.stage.bars[1]["points"]), 0.0)
	var booked: Dictionary = run.book_hand(1550.0, DiceScoring.TWO_KIND, 1)["assignment"]
	for key: String in shown["receipt"]:
		if key != "won" and key != "steps":
			assert_eq(booked[key], shown["receipt"][key], key)
	assert_eq(run.stage_state()["hands_left"], shown["state"]["hands_left"])
	assert_eq(run.stage_state()["points_needed"], shown["state"]["points_needed"])
	assert_eq(run.stage_state()["bars"][1]["points"], shown["state"]["bars"][1]["points"])

func test_stage_changed_reports_every_step() -> void:
	watch_signals(run)
	run.begin_stage()
	run.choose_block(0)
	run.book_hand(1000.0, DiceScoring.TWO_KIND, 0)
	run.finish_stage()
	assert_signal_emit_count(run, "stage_changed", 4)

func test_the_margin_light_has_three_steps() -> void:
	assert_eq(GameRun.margin_of(0.0, 100.0), "", "ohne Schnitt kein Licht")
	assert_eq(GameRun.margin_of(100.0, 0.0), "", "nichts nötig")
	assert_eq(GameRun.margin_of(150.0, 100.0), GameRun.MARGIN_GOOD)
	assert_eq(GameRun.margin_of(100.0, 100.0), GameRun.MARGIN_TIGHT)
	assert_eq(GameRun.margin_of(99.0, 100.0), GameRun.MARGIN_SHORT)
