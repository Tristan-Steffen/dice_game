extends GutTest
## GameRun über Etappen: Breite, Hand und Turm, Bits und Hub, Boss, Fumble, Ende des Laufs, stage_state und Vorschau.

const Drive := preload("res://test/stage_drive.gd")

var run: GameRun

func before_each() -> void:
	run = GameRun.new_run()
	run.money = 0

func _rng(seed_value := 3) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng

func _charms(ids: Array) -> void:
	for id: String in ids:
		for charm in Charm.all():
			if charm.id == id:
				run.owned_charms.append(charm)

# --- Breite ---

func test_the_first_stage_has_one_width_later_ones_three() -> void:
	assert_eq(run.width_offer(), [{"width": 8, "pieces": 1}])
	assert_false(run.choose_width(1))
	Drive.win(run)
	assert_eq(run.width_offer().size(), 3)
	assert_true(run.choose_width(2))
	assert_true(run.begin_stage(_rng()))
	assert_eq([run.stage.tower.width, run.stage.tower.pieces], [12, 3])
	assert_eq(run.stage.tower.rows[0]["prizes"].size(), 3)
	assert_eq(run.width_offer(), [], "während der Etappe steht nichts zur Wahl")
	assert_false(run.choose_width(0))

func test_the_choice_stays_for_the_next_stage() -> void:
	Drive.win(run)
	run.choose_width(1)
	Drive.win(run)
	assert_eq(run.width_offer(), [], "vor dem Boss wählt niemand")
	Drive.win(run)
	Drive.begin(run)
	assert_eq([run.stage.number, run.stage.tower.width], [4, 12])

# --- Hand ---

func test_a_torn_row_pays_its_lamps_bits_and_prizes() -> void:
	run.begin_stage(_rng())
	var booking := Drive.hand(run, 200.0, DiceScoring.TWO_KIND, _rng())
	var receipt: Dictionary = booking["pours"][0]
	assert_eq([receipt["torn"], receipt["money"], receipt["bits"]], [1, BitTower.lit_in(200.0, 8), 8])
	assert_eq([run.money, run.bits, run.register(), run.lamps()], [3, 8, 8, 0])
	assert_eq([receipt["items"].size(), run.pot.loot.size()], [1, 1])
	var prize: Dictionary = receipt["steps"][0]["prizes"][0]
	assert_eq([run.pot.loot[0]["kind"], run.pot.loot[0]["tier"]], [prize["kind"], prize["tier"]], "die Reihe lügt nie")
	assert_eq(run.hand_log.back(), {"points": 200.0, "fumble": false, "rows": 1, "bits": 8})

func test_what_hangs_at_the_end_is_lost() -> void:
	Drive.begin(run)
	Drive.hand(run, 100.0)
	var win := run.finish_stage()
	assert_eq([run.bits, run.money, win["rows"], win["bits"]], [0, 0, 0, 0])
	assert_eq(win["energy"], run.hands_per_stage() - 1)
	Drive.begin(run)
	assert_eq(run.stage.tower.value, 0.0)
	assert_eq(run.best_length, 7, "die längste Hand der vorigen Etappe")

func test_sixteen_bits_light_a_lamp_for_the_whole_run() -> void:
	Drive.tear(run, 5)
	assert_eq([run.bits, run.lamps(), run.register()], [40, 2, 8])
	run.finish_stage()
	assert_eq(run.stage_state()["hub"]["lamps"], 2)

func test_the_preview_books_nothing_and_tells_the_truth() -> void:
	run.begin_stage(_rng())
	Drive.hand(run, 90.0)
	var ahead := run.preview_hand(50.0)
	assert_eq([run.stage.tower.value, run.bits, run.hands_taken], [90.0, 0, 1])
	var booking := Drive.hand(run, 50.0)
	for key: String in ["before", "after", "torn", "bits", "money"]:
		assert_eq(ahead["receipt"][key], booking["pours"][0][key], key)

# --- Boss ---

func test_the_boss_starts_with_the_lamps_of_the_hub() -> void:
	Drive.skip_to(run, 3)
	run.bits = 16 * 5 + 3
	Drive.begin(run)
	assert_eq([run.stage.chain.length, run.stage.chain.gold], [16, 5])
	Drive.hand(run, 500.0)
	assert_true(run.stage_running())
	var booking := Drive.hand(run, 600.0)
	assert_true(booking["won"], "11 + 5")
	var receipt: Dictionary = booking["pours"][0]
	assert_eq([receipt["bits"], receipt["items"].size(), run.bosses_beaten], [16, Stage.BOSS_PIECES, 1])
	assert_eq(run.money, BitTower.lit_in(1100.0, 11))
	assert_eq(run.bits, 99)
	assert_eq(run.last_win["energy"], 4, "vier Hände blieben übrig")
	assert_eq(run.current_quarter(), 2)

func test_a_standing_boss_ends_the_run() -> void:
	Drive.skip_to(run, 3)
	Drive.begin(run)
	var booking := {}
	for n in run.hands_per_stage():
		booking = Drive.hand(run, 1.0)
	assert_eq(booking["lost"], Stage.LOST_BOSS)
	assert_true(run.run_lost())
	assert_false(run.shop_open())

func test_the_last_boss_wins_the_run() -> void:
	Drive.skip_to(run, 12)
	assert_false(run.run_won())
	Drive.win(run)
	assert_true(run.run_won())
	assert_false(run.pot_payout_pending)
	assert_false(run.begin_stage())

func test_a_higher_step_makes_every_boss_longer() -> void:
	run.cost_step = 2
	Drive.skip_to(run, 3)
	Drive.begin(run)
	assert_eq(run.stage.chain.length, 16 + 2 * Stage.BOSS_PER_STEP)

# --- Fumble ---

func test_a_fumble_darkens_only_the_started_row() -> void:
	run.begin_stage(_rng())
	Drive.hand(run, 200.0)
	Drive.hand(run, 100.0)
	assert_eq(run.next_fumble_cost()["lamps"], 3)
	run.choose_block(1)
	run.hand_open = true
	var left := run.hands_left()
	var out := run.book_fumble(false)
	assert_eq([out["before"], out["after"], out["darkened"]], [100.0, 0.0, 3])
	assert_eq([run.stage.tower.value, run.stage.tower.torn, run.pot.loot.size(), run.bits], [0.0, 1, 1, 8])
	assert_eq(run.hands_left(), left - 1)

func test_a_fumble_at_the_boss_costs_the_hand_only() -> void:
	Drive.skip_to(run, 3)
	Drive.begin(run)
	Drive.hand(run, 100.0)
	run.choose_block(1)
	run.hand_open = true
	run.book_fumble(false)
	assert_eq(run.stage.chain.value, 100.0)

# --- Charms ---

func test_carbon_paper_writes_the_first_hand_twice() -> void:
	_charms([Charm.CARBON_PAPER])
	Drive.begin(run)
	var ahead := run.preview_hand(200.0)
	var booking := Drive.hand(run, 200.0)
	assert_eq(booking["pours"].size(), 2)
	assert_eq([run.stage.tower.torn, ahead["receipt"]["torn"]], [2, 2])
	assert_eq(Drive.hand(run, 1.0)["pours"].size(), 1)

func test_backup_copy_and_relief_valve_double_prizes() -> void:
	_charms([Charm.BACKUP_COPY, Charm.RELIEF_VALVE])
	run.begin_stage(_rng())
	var booking := Drive.hand(run, pow(2.0, 23), DiceScoring.TWO_KIND, _rng())
	assert_eq(booking["pours"][0]["steps"].map(func(s: Dictionary) -> int: return s["copies"]), [2, 2, 2])
	assert_eq(run.pot.loot.size(), 6)
	booking = Drive.hand(run, Drive.missing(run), DiceScoring.TWO_KIND, _rng())
	assert_eq(booking["pours"][0]["steps"][0]["copies"], 1)

func test_money_and_bit_charms() -> void:
	_charms([Charm.COIN_SIEVE, Charm.BAR_TAP, Charm.HIGH_FLYER])
	Drive.begin(run)
	var booking := Drive.hand(run, 128.0)
	assert_eq([booking["pours"][0]["money"], booking["pours"][0]["bits"]], [8, 8 + CharmEffects.BAR_TAP_BITS])
	assert_eq(run.money, 8 + CharmEffects.HIGH_FLYER_PER_ROW)

func test_perpetual_motion_returns_the_use_once_per_block() -> void:
	_charms([Charm.PERPETUAL_MOTION])
	Drive.begin(run)
	assert_eq(Drive.hand(run, 128.0)["refunded_by"], "", "eine Reihe reicht nicht")
	assert_eq(Drive.hand(run, pow(2.0, 15))["refunded_by"], Charm.PERPETUAL_MOTION)
	assert_eq(run.uses_left(0), 1)
	assert_eq(Drive.hand(run, pow(2.0, 15))["refunded_by"], "")
	assert_eq(Drive.hand(run, pow(2.0, 15))["refunded_by"], Charm.PERPETUAL_MOTION, "der zweite Block hat seines noch")

func test_gallows_reprieve_keeps_half_and_the_canister_saves_lamps() -> void:
	_charms([Charm.GALLOWS_REPRIEVE, Charm.SPARE_CANISTER])
	Drive.begin(run)
	Drive.hand(run, 100.0)
	run.choose_block(1)
	run.hand_open = true
	run.book_fumble(false)
	assert_eq(run.stage.tower.value, 50.0)
	assert_eq(run.finish_stage()["canister"], BitTower.lit_in(50.0, 8))
	assert_eq(run.bits, BitTower.lit_in(50.0, 8))

func test_the_altimeter_reads_the_hub() -> void:
	run.bits = 16 * 7
	assert_eq(run.charm_score_ctx()[CharmEffects.CTX_LAMPS], 7)

# --- Stand ---

func test_stage_state_of_shop_stage_and_boss() -> void:
	var shop := run.stage_state()
	assert_eq([shop["phase"], shop["tower"], shop["chain"], shop["offer"].size(), shop["to_boss"]], ["shop", {}, {}, 1, 3])
	run.begin_stage(_rng())
	Drive.hand(run, 200.0)
	var state := run.stage_state()
	assert_eq([state["phase"], state["tower"]["width"], state["tower"]["torn"], state["loot"].size(), state["offer"]], ["running", 8, 1, 1, []])
	assert_eq(state["quarters"].map(func(q: Dictionary) -> String: return q["state"]), ["now", "ahead", "ahead", "ahead"])
	Drive.skip_to(run, 3)
	run.stage = null
	Drive.win(run)
	state = run.stage_state()
	assert_eq([state["boss"], state["chain"]["beaten"], state["quarters"][0]["state"], state["quarters"][1]["state"], state["hub"]["boss_length"]],
		[true, true, "done", "now", 32])

func test_debug_steps_move_the_run() -> void:
	for n in 4:
		run.debug_add_stage()
	run.debug_add_bits(50)
	assert_eq([run.stages_won, run.bosses_beaten, run.lamps(), run.width_offer().size()], [4, 1, 3, 3])
	assert_true(run.begin_stage())
	assert_eq(run.stage.number, 5)
