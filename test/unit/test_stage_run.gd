extends GutTest
## GameRun über Etappen: Ziele, Einsätze, wartende Punkte, Löhne, Kampf, Sieg, Endlos und stage_state.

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
func _hand(points: float, block := 0, boss := -1) -> Dictionary:
	assert_true(run.choose_block(block))
	run.hand_open = true
	return run.book_hand(points, DiceScoring.TWO_KIND, boss, _rng())

# --- Ziele ---

func test_goals_follow_the_plan() -> void:
	var want := [600, 1020, 1730, 2945, 5010, 8515]
	for i in want.size():
		assert_eq(GameRun.stage_goal(i + 1), want[i], "Etappe %d" % (i + 1))

func test_endless_goals_grow_ever_faster() -> void:
	assert_almost_eq(GameRun.stage_growth(6), 0.7, 0.0001)
	assert_almost_eq(GameRun.stage_growth(7), 0.8, 0.0001)
	assert_almost_eq(GameRun.stage_growth(9), 1.0, 0.0001)
	assert_gt(GameRun.stage_goal(8) / float(GameRun.stage_goal(7)), GameRun.stage_goal(7) / float(GameRun.stage_goal(6)))

# --- Beginn ---

func test_begin_stage_deals_uses_and_shows_every_reward() -> void:
	assert_true(run.begin_stage(_rng()))
	assert_false(run.begin_stage(), "sie läuft schon")
	assert_eq(run.hands_left(), GameRun.BLOCK_COUNT * GameRun.USES_PER_BLOCK)
	assert_eq(run.chosen_block, -1)
	assert_eq(run.presses_left, 0)
	assert_eq(run.stage.goal, 600)
	assert_false(run.shop_open())

func test_the_rewards_are_three_different_kinds() -> void:
	for i in 40:
		var game := GameRun.new_run()
		game.begin_stage(_rng(i))
		var pieces: Array = [{}, {}, {}]
		var bosses := {}
		var clauses := {}
		for bar in game.stage.bars:
			for k in Stage.SECTIONS:
				var item: Dictionary = bar["rewards"][k]["item"]
				assert_ne(PotPrize.item_name(item), "")
				assert_true((StageRewards.SECTION_KINDS[k] as Array).has(item["kind"]))
				pieces[k][item["kind"]] = true
			var reward: Dictionary = bar["boss"]["reward"]
			bosses[reward["kind"]] = true
			clauses[bar["boss"]["clause"]] = true
			match String(reward["kind"]):
				PotPrize.ITEM_CHARM:
					assert_eq((reward["charm"] as Charm).rarity, Charm.RARITY_RARE)
				PotPrize.ITEM_STAMP:
					assert_eq((reward["pack"] as Pack).rarity, Pack.RARITY_EPIC)
				PotPrize.ITEM_SOUL:
					assert_eq(int(reward["tier"]), Pack.RARITY_LEGENDARY)
				PotPrize.ITEM_PART:
					assert_eq((reward["part"] as ComboPart).level, 2)
		assert_eq(pieces.map(func(kinds: Dictionary) -> int: return kinds.size()), [3, 3, 3], "je Höhe drei Arten")
		assert_eq(bosses.size(), 3)
		assert_eq(clauses.size(), 3)
		assert_false(clauses.has(DealClause.PENALTY_FEE), "ohne Charm liegt sie nicht aus")

func test_the_same_seed_rolls_the_same_stage() -> void:
	var names: Array = []
	for i in 2:
		var game := GameRun.new_run()
		game.begin_stage(_rng(12))
		names.append(game.stage.bars.map(func(bar: Dictionary) -> Array:
			return [bar["boss"]["clause"], PotPrize.item_name(bar["boss"]["reward"]), bar["rewards"].map(func(r: Dictionary) -> String: return PotPrize.item_name(r["item"]))]))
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
	run.book_hand(100.0, DiceScoring.TWO_KIND)
	assert_eq(run.uses_left(1), GameRun.USES_PER_BLOCK - 1)
	assert_eq(run.pending_points, 100.0)
	assert_false(run.can_throw(), "Punkte warten")
	assert_false(run.choose_block(2))
	assert_eq(run.book_hand(5.0, DiceScoring.TWO_KIND), {})
	assert_false(run.assign_points(1).is_empty())
	assert_true(run.assign_points(1).is_empty(), "nichts wartet mehr")
	assert_true(run.can_throw(), "der Block bleibt gewählt")

func test_the_call_waits_for_the_assignment() -> void:
	Drive.begin(run)
	Drive.fill(run, 0)
	_hand(100.0)
	assert_false(run.call_bosses())
	run.assign_points(1)
	run.choose_block(0)
	run.hand_open = true
	assert_false(run.call_bosses(), "nicht mitten in der Hand")
	run.book_hand(0.0, "")
	assert_eq(run.pending_points, 0.0, "eine Hand ohne Punkte wartet nicht")
	assert_true(run.call_bosses())

func test_a_big_hand_puts_all_three_pieces_into_the_pot() -> void:
	run.begin_stage(_rng())
	var energy := run.energy
	var items: Array = run.stage.bars[1]["rewards"].map(func(r: Dictionary) -> Dictionary: return r["item"])
	_hand(5000.0)
	var r := run.assign_points(1, _rng())
	assert_eq(run.pot.loot, items)
	assert_eq([run.money, run.energy, run.pot.value()], [0, energy, 0], "gezahlt wird nur Beute")
	assert_true(run.owned_packs.is_empty() and run.pending_parts.is_empty(), "sie gehört erst nach dem Kampf dir")
	assert_eq(run.stage.bosses_in(Stage.BOSS_WAITING), [1] as Array[int])
	assert_eq(String(r["lost"]), "")

func test_the_shown_pieces_are_the_booked_ones() -> void:
	for i in 12:
		var game := GameRun.new_run()
		game.begin_stage(_rng(i))
		for bar in 3:
			var item: Dictionary = game.stage.bars[bar]["rewards"][1]["item"]
			var part := String(item["kind"]) == PotPrize.ITEM_PART and game.can_place(item["part"])
			game.pending_points = 600.0
			game.assign_points(bar)
			assert_true(game.pot.has_loot(item))
			game.call_bosses()
			game.pot_prizes = []
			Drive.win(game)
			game.pot_prizes = []
			game.take_pot()
			match String(item["kind"]):
				PotPrize.ITEM_STAMP, PotPrize.ITEM_SOUL:
					assert_true(game.owned_packs.has(item["pack"]))
				PotPrize.ITEM_PART:
					assert_true(not part or not game.pending_parts.is_empty())
				PotPrize.ITEM_CHARM:
					assert_true(game.owned_charm_ids().has((item["charm"] as Charm).id))
			break  # je Lauf ein Balken

func test_high_flyer_pays_per_fresh_section_and_copy() -> void:
	Drive.begin(run)
	run.owned_charms.append(Charm.high_flyer())
	run.owned_charms.append(Charm.high_flyer())
	run.pending_points = 450.0
	var r := run.assign_points(0)
	assert_eq(run.money, 2 * 2 * CharmEffects.HIGH_FLYER_PER_SECTION)
	assert_eq((r["flyer"] as Array).size(), 2)
	run.pending_points = 10.0
	assert_true((run.assign_points(0)["flyer"] as Array).is_empty())

func test_the_average_counts_every_taken_hand() -> void:
	Drive.begin(run)
	assert_eq(run.average_hand(), 0.0)
	_hand(100.0)
	run.assign_points(0)
	_hand(300.0)
	assert_eq(run.average_hand(), 200.0)

func test_the_best_hand_keeps_the_highest_total() -> void:
	for total in [120, 80, 300]:
		run.note_hand_counters({"total": total})
	assert_eq(run.best_hand, 300.0)

# --- Niederlage ---

func test_no_hand_and_no_beaten_boss_lose() -> void:
	Drive.begin(run)
	Drive.fill(run, 0)
	Drive.fill(run, 1)
	for k in GameRun.BLOCK_COUNT:
		run.block_uses[k] = 0
	run.block_uses[0] = 2
	assert_eq(String(_hand(1.0)["lost"]), "", "eine Hand für zwei Bosse genügt")
	assert_eq(String(_hand(1.0)["lost"]), Stage.LOST_NO_BOSS)
	assert_true(run.run_lost())
	assert_false(run.begin_stage())
	assert_eq(run.stage_state()["phase"], "lost")

func test_the_pending_hand_may_still_save_the_run() -> void:
	Drive.begin(run)
	for k in GameRun.BLOCK_COUNT:
		run.block_uses[k] = 0
	run.block_uses[0] = 1
	assert_eq(String(_hand(600.0)["lost"]), "", "erst die Zuteilung entscheidet")
	var bad := run.preview_assign(1, 100.0)
	assert_eq(String(bad["lost_reason"]), Stage.LOST_NO_BAR)
	assert_eq(bad["state"]["phase"], "lost")
	assert_true(run.stage_running(), "die Vorschau bucht nichts")

## Der letzte Einsatz entscheidet, auch wenn er ein Fumble ist: gezahlt wird je besiegtem Boss.
func test_the_last_hand_wins_with_one_beaten_boss() -> void:
	for by_fumble: bool in [false, true]:
		run = GameRun.new_run()
		run.money = 0
		Drive.fight(run, 3)
		for k in GameRun.BLOCK_COUNT:
			run.block_uses[k] = 0
		run.block_uses[0] = 2
		_hand(600.0, 0, 1)
		assert_true(run.stage_running(), "der Kampf geht weiter")
		assert_true(run.stage_state()["secured"])
		assert_true(run.last_win.is_empty())
		var win := {}
		if by_fumble:
			run.choose_block(0)
			win = run.book_fumble(false)["win"]
		else:
			assert_true(run.preview_assign(2, 5.0)["receipt"]["won"])
			win = _hand(5.0, 0, 2)["assignment"]["win"]
		assert_eq(win["bosses"], [1] as Array[int])
		assert_eq(run.money, StageRewards.BOSS_MONEY)
		assert_eq([run.presses_left, run.stages_won, run.bosses_beaten], [1, 1, 1])
		assert_eq(run.stage_state()["phase"], "won")
		assert_true(run.shop_open())

# --- Kampf und Sieg ---

func test_the_win_pays_every_boss_and_opens_the_shop() -> void:
	run.begin_stage(_rng())
	Drive.strip(run)
	run.stage.bars[0]["boss"]["reward"] = PotPrize.powerbank_piece()
	run.stage.bars[1]["boss"]["reward"] = PotPrize.projector_piece()
	run.stage.bars[2]["boss"]["reward"] = PotPrize.money_piece(Pack.RARITY_COMMON)
	Drive.fight(run, 2)
	var cap := run.energy_cap()
	var ports := run.projectors
	_hand(600.0, 0, 0)
	assert_eq(run.money, 0, "nach dem ersten Boss noch nichts")
	assert_eq(run.energy_cap(), cap)
	var win: Dictionary = _hand(600.0, 0, 1)["assignment"]["win"]
	assert_eq(win["bosses"], [0, 1] as Array[int])
	assert_eq(run.money, 40)
	assert_eq(run.energy_cap(), cap + GameRun.ENERGY_ROW)
	assert_eq(run.projectors, ports + 1)
	assert_eq(run.presses_left, 2)
	assert_eq([run.stages_won, run.bosses_beaten], [1, 2])
	assert_eq(run.shop_tier(), 3)
	assert_eq(run.secret_bays(), GameRun.SECRET_BAYS_MAX)
	assert_true(run.shop_open())
	assert_eq(run.stage_number, 1, "die Nummer steigt erst mit der nächsten Etappe")
	run.begin_stage()
	assert_eq(run.stage_number, 2)
	assert_eq(run.hands_left(), GameRun.BLOCK_COUNT * GameRun.USES_PER_BLOCK)

func test_a_boss_hand_needs_a_standing_boss() -> void:
	Drive.fight(run)
	run.choose_block(0)
	assert_eq(run.book_hand(10.0, "", -1), {})
	assert_eq(run.book_hand(10.0, "", 2), {})
	assert_eq(run.hands_left(), GameRun.BLOCK_COUNT * GameRun.USES_PER_BLOCK, "nichts gebucht")
	assert_eq(run.boss_score_ctx(2), {})
	assert_false(run.boss_score_ctx(0).is_empty())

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

func test_neighbouring_stages_share_few_conditions() -> void:
	run.owned_charms.append(Charm.rabbits_foot())
	run.begin_stage(_rng())
	var first := run.stage.bars.map(func(bar: Dictionary) -> String: return bar["boss"]["clause"])
	Drive.win(run)
	run.begin_stage(_rng())
	for bar in run.stage.bars:
		assert_false(first.has(bar["boss"]["clause"]))

func test_parked_systems_stay_silent() -> void:
	run.rig.add(Expansion.BACKUP)
	run.money = 500
	assert_false(run.side_bets_open())
	assert_false(run.buy_patch(Patch.make(Patch.INCREMENT), 5))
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
	assert_eq(int(s["goal"]), 600)
	assert_eq(s["bars"], [])
	assert_eq(int(s["presses_left"]), 1)

func test_the_state_names_everything_a_view_needs() -> void:
	run.begin_stage(_rng())
	run.stage.bars[0]["boss"]["clause"] = DealClause.HIGH_EXPECTATIONS
	run.stage.bars[0]["boss"]["goal"] = 1200
	Drive.fill(run, 0)
	_hand(300.0, 3)
	var s := run.stage_state()
	assert_eq(s["phase"], "bars")
	assert_eq(s["uses_left"], [2, 2, 2, 1] as Array[int])
	assert_eq(int(s["chosen_block"]), 3)
	assert_eq(int(s["hands_left"]), 7)
	assert_eq(float(s["pending_points"]), 300.0)
	assert_eq(s["waiting"], [0] as Array[int])
	assert_eq(s["targets"], [1, 2] as Array[int])
	assert_false(s["can_call"])
	assert_eq(float(s["points_needed"]), 1200.0)
	assert_almost_eq(float(s["needed_per_hand"]), 1200.0 / 7.0, 0.001)
	assert_eq(float(s["average_hand"]), 300.0)
	assert_eq(s["margin"], GameRun.MARGIN_GOOD)
	var bar: Dictionary = s["bars"][0]
	assert_eq(int(bar["sections_filled"]), 3)
	assert_eq(bar["rewards"].map(func(r: Dictionary) -> bool: return r["paid"]), [true, true, true])
	for reward: Dictionary in bar["rewards"]:
		assert_ne(String(reward["label"]), "")
	assert_eq(bar["boss"]["state"], Stage.BOSS_WAITING)
	assert_eq(bar["boss"]["clause"]["id"], DealClause.HIGH_EXPECTATIONS)
	assert_ne(String(bar["boss"]["reward"]["label"]), "")
	assert_false(bar["boss"]["reward"]["paid"])

func test_the_preview_equals_the_booking() -> void:
	run.begin_stage(_rng())
	_hand(450.0)
	var shown := run.preview_assign(2)
	assert_eq(float(run.stage.bars[2]["points"]), 0.0)
	var booked := run.assign_points(2)
	for key: String in shown["receipt"]:
		assert_eq(booked[key], shown["receipt"][key], key)
	assert_eq(run.stage_state()["bars"][2], shown["state"]["bars"][2])

func test_the_fight_preview_spends_the_hand() -> void:
	Drive.fight(run, 2)
	for k in GameRun.BLOCK_COUNT:
		run.block_uses[k] = 0
	run.block_uses[0] = 2
	run.choose_block(0)
	run.hand_open = true
	assert_eq(String(run.preview_assign(0, 599.0)["lost_reason"]), "")
	run.block_uses[0] = 1
	assert_eq(String(run.preview_assign(0, 599.0)["lost_reason"]), Stage.LOST_NO_BOSS)
	run.block_uses[0] = 2
	var good := run.preview_assign(0, 600.0)
	assert_eq(String(good["lost_reason"]), "")
	assert_eq(int(good["state"]["hands_left"]), 1)
	assert_eq(run.preview_assign(2, 5.0), {})

func test_stage_changed_reports_every_step() -> void:
	watch_signals(run)
	run.begin_stage()
	run.choose_block(0)
	run.book_hand(50.0, DiceScoring.TWO_KIND)
	run.assign_points(0)
	assert_signal_emit_count(run, "stage_changed", 4)

func test_the_margin_light_has_three_steps() -> void:
	assert_eq(GameRun.margin_of(0.0, 100.0), "", "ohne Schnitt kein Licht")
	assert_eq(GameRun.margin_of(100.0, 0.0), "", "nichts nötig")
	assert_eq(GameRun.margin_of(150.0, 100.0), GameRun.MARGIN_GOOD)
	assert_eq(GameRun.margin_of(100.0, 100.0), GameRun.MARGIN_TIGHT)
	assert_eq(GameRun.margin_of(99.0, 100.0), GameRun.MARGIN_SHORT)
