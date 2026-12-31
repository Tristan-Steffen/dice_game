extends GutTest
## Vier Viertel: der Preis über den Wechsel, das letzte Viertel und das Laufziel, das Ende des Laufs und der Stand dazu.

const Drive := preload("res://test/stage_drive.gd")
const C := Stage.CENTER

var run: GameRun

func before_each() -> void:
	run = GameRun.new_run()

func _rng(seed_value := 3) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng

func _ints(values: Array) -> Array[int]:
	var out: Array[int] = []
	out.assign(values)
	return out

## Eine Hand ohne Würfel.
func _hand(points: float, bar: int) -> Dictionary:
	assert_true(run.choose_block(0))
	run.hand_open = true
	return run.book_hand(points, DiceScoring.TWO_KIND, bar, {}, _rng())

func _leave_hands(count: int) -> void:
	run.block_uses.fill(0)
	run.block_uses[0] = count

## Beginnt die Ziel-Etappe eines Viertels, nachdem die früheren so viele Level brachten.
func _goal_stage(earlier: Array) -> void:
	run.quarter_levels = _ints(earlier)
	run.stage_number = (earlier.size() + 1) * Stage.STAGES_PER_GOAL
	run.stages_won = run.stage_number - 1
	Drive.begin(run)
	run.stage.bars[C]["runs"] = run.stage.base

## Spielt ein ganzes Viertel mit genau so vielen Leveln, alle in seiner Ziel-Etappe.
func _quarter(levels: int) -> void:
	for n in Stage.STAGES_PER_GOAL - 1:
		assert_true(run.begin_stage(_rng()))
		assert_false(run.finish_stage(_rng()).is_empty())
		run.take_pot(_rng())
	Drive.begin(run)
	Drive.fill_center(run, levels, _rng())
	assert_false(run.finish_stage(_rng()).is_empty(), "%d Level" % levels)
	run.take_pot(_rng())

# --- Preis ---

func test_the_plan_prices_follow_from_the_split_of_the_levels() -> void:
	for row: Array in [[[10, 10, 10, 20], [500.0, 2025.0, 12525.0, 172660.0]], [[20, 10, 10, 10], [500.0, 8185.0, 50670.0, 698510.0]]]:
		before_each()
		var starts: Array = []
		for levels: int in row[0]:
			starts.append(float(run.stage.bars[C]["goal"]) if run.stage != null else Stage.cost_of(C, 0))
			_quarter(levels)
		assert_eq(starts, row[1], str(row[0]))
		assert_eq([run.quarter_levels, run.run_level(), run.run_won()], [_ints(row[0]), 50, true])

func test_the_price_is_never_continued_from_the_rounded_one() -> void:
	for levels: int in [10, 10, 10, 20]:
		_quarter(levels)
	var exact := 500.0 * pow(1.15, 10) * pow(1.2, 10) * pow(1.3, 10) * pow(1.4, 20)
	assert_almost_eq(float(run.stage.bars[C]["cost"]) / exact, 1.0, 1.0e-9)
	assert_eq(float(run.stage.bars[C]["goal"]), Stage.rounded(exact))

func test_the_price_runs_on_and_takes_the_new_factor_after_the_first_full_bar() -> void:
	_quarter(10)
	var price := float(run.stage.bars[C]["goal"])
	var cost := float(run.stage.bars[C]["cost"])
	Drive.begin(run)
	assert_eq([run.stage.quarter, run.stage.level(), run.stage.run_level()], [2, 0, 10])
	assert_eq(float(run.stage.bars[C]["goal"]), price, "der Wechsel ändert den Preis nicht")
	var receipt := Drive.fill(run, C)
	assert_almost_eq(float(run.stage.bars[C]["cost"]), cost * 1.2, 0.001)
	assert_eq([receipt["price_before"], receipt["price_after"]], [price, Stage.rounded(cost * 1.2)])

func test_the_scale_of_the_starting_cost_holds_over_the_change() -> void:
	run.cost_step = 2
	_quarter(10)
	Drive.begin(run)
	Drive.fill(run, C)
	assert_eq(float(run.stage.bars[C]["goal"]), Stage.rounded(500.0 * pow(1.15, 10) * 1.2 * Prestige.start_scale(2)))

# --- Was den Wechsel übersteht ---

func test_the_started_bar_survives_the_change() -> void:
	_goal_stage([])
	run.stage.set_kinds(StageRewards.roll_kinds(run, run.stage, _rng()))
	Drive.fill_center(run, 11, _rng())
	var goal := float(run.stage.bars[C]["goal"])
	assert_eq(run.stage.bars[C]["sections"], 5)
	Drive.assign(run, C, goal * 0.5, _rng())
	Drive.fill(run, Stage.AMOUNT, _rng())
	Drive.assign(run, Stage.RARITY, 120.0, _rng())
	run.finish_stage(_rng())
	run.take_pot(_rng())
	var before: Array = run.stage.bars.map(func(bar: Dictionary) -> Dictionary: return bar.duplicate(true))
	var odds := run.stage.odds()
	assert_true(run.begin_stage(_rng(99)))
	assert_eq([run.stage.quarter, run.stage.level(), run.stage.bars[C]["filled"]], [2, 0, 2])
	for i in Stage.BAR_COUNT:
		for key: String in ["cost", "goal", "points", "sections", "filled", "total", "runs", "kinds"]:
			assert_eq(run.stage.bars[i][key], before[i][key], "%s an Balken %d" % [key, i])
	assert_eq(run.stage.bars[C]["kinds"].map(func(slot: Dictionary) -> int: return slot["bonus"]), [0, 0, 1, 1, 1], "auch das Stück aus der Menge")
	assert_eq(run.stage.odds(), odds)
	Drive.fill(run, C, _rng())
	assert_eq(run.stage.bars[C]["sections"], 5, "Abschnitte zählen nach dem Level des Laufs")

# --- Viertel 4 und das Laufziel ---

func test_the_last_quarter_asks_for_the_larger_of_two() -> void:
	for row: Array in [[[10, 10, 10], 20], [[12, 12, 12], 14], [[15, 15, 10], 10], [[15, 15, 15], 10], [[30, 30, 30], 10]]:
		before_each()
		_goal_stage(row[0])
		assert_eq([run.goal_level(), run.stage.target, run.stage.base], [row[1], row[1], run.quarter_base(4)], str(row[0]))
		assert_eq(run.stage_state()["goal"]["due"], 10, "die Pflicht des Viertels bleibt daneben lesbar")
	before_each()
	run.run_goal_shift = 4
	_goal_stage([12, 12, 12])
	assert_eq(run.stage.target, 18, "eine Hebung zählt mit")

func test_thirteen_after_thirty_six_are_one_short() -> void:
	_goal_stage([12, 12, 12])
	Drive.fill_center(run, 13)
	_leave_hands(1)
	assert_eq(run.finish_stage(), {}, "BEENDEN gibt es so nicht")
	assert_eq(_hand(1.0, Stage.AMOUNT)["lost"], Stage.LOST_NO_GOAL)
	assert_eq([run.run_lost(), run.run_won(), run.quarter_levels.size()], [true, false, 3])
	assert_eq(run.stage_state()["goal"]["run"], {"level": 49, "goal": 50, "left": 1})

func test_the_last_hand_wins_the_run() -> void:
	_goal_stage([12, 12, 12])
	Drive.fill_center(run, 13)
	_leave_hands(1)
	var booking := _hand(run.stage.points_needed(), C)
	assert_eq([booking["lost"], booking["win"]["run_won"], booking["win"]["run_level"]], ["", true, 50])
	assert_true(booking["assignment"]["secures"])
	assert_true(run.run_won())

func test_finishing_wins_the_run() -> void:
	_goal_stage([15, 15, 15])
	Drive.fill_center(run, 10)
	assert_false(run.run_won(), "das Ziel allein beendet nichts")
	assert_true(run.stage_running())
	assert_true(run.finish_stage()["run_won"])
	assert_eq([run.run_won(), run.quarter_levels, run.run_level()], [true, _ints([15, 15, 15, 10]), 55])

func test_a_fumble_wins_the_run_once_the_goal_is_reached() -> void:
	for levels: int in [13, 14]:
		before_each()
		_goal_stage([12, 12, 12])
		Drive.fill_center(run, levels)
		_leave_hands(1)
		run.choose_block(0)
		var booking := run.book_fumble(false)
		assert_eq([booking["lost"], run.run_won()], ["" if levels == 14 else Stage.LOST_NO_GOAL, levels == 14])

func test_the_goal_of_the_run_never_ends_an_earlier_quarter() -> void:
	run.run_goal_shift = 400
	for quarter in range(1, Stage.QUARTERS):
		_quarter(10)
		assert_eq([run.run_lost(), run.run_won(), run.quarter_levels.size()], [false, false, quarter])
	assert_eq([run.goal_level(), run.stage_running()], [420, false])
	assert_true(run.begin_stage(_rng()), "auch unerreichbar geht der Lauf weiter")

func test_nine_levels_lose_any_quarter() -> void:
	for earlier: Array in [[], [30], [30, 30]]:
		before_each()
		_goal_stage(earlier)
		Drive.fill_center(run, 9)
		_leave_hands(1)
		assert_eq(_hand(1.0, Stage.AMOUNT)["lost"], Stage.LOST_NO_GOAL, "die Level früherer Viertel helfen nicht")

# --- Was am Level des Laufs hängt ---

func test_the_charms_read_the_level_of_the_run() -> void:
	run.owned_charms.append(Charm.altimeter())
	_quarter(12)
	assert_eq(run.charm_score_ctx()[CharmEffects.CTX_LEVEL], 12)
	assert_true(run.begin_stage(_rng()))
	assert_eq([run.stage.level(), run.charm_score_ctx()[CharmEffects.CTX_LEVEL]], [0, 12], "der Wechsel nimmt ihnen nichts")

# --- Das Ende ---

func test_a_won_run_closes_everything() -> void:
	_goal_stage([15, 15, 15])
	run.stage.set_kinds(StageRewards.roll_kinds(run, run.stage, _rng()))
	Drive.fill_center(run, 16, _rng())
	assert_false(run.pot.loot.is_empty())
	run.money = 5000
	run.energy = 0
	run.finish_stage(_rng())
	var money := run.money
	assert_false(run.shop_open() or run.pot_payout_pending)
	assert_eq([run.take_pot(_rng()), run.offer, run.book_offer(0)], [{}, {}, {}])
	assert_false(run.begin_stage(_rng()))
	assert_false(run.purchase_charm(Charm.rabbits_foot(), 5) or run.buy_secret_offer(0) or run.block_pressable(0))
	assert_eq([run.money, run.stage_number, run.stages_won, run.quarter_levels.size()], [money, 12, 12, 4])
	assert_eq(run.finish_stage(_rng()), {}, "nur einmal")

func test_the_engine_reports_the_end_and_pays_nothing() -> void:
	var engine := RoundEngine.new(run)
	_goal_stage([15, 15, 15])
	Drive.fill_center(run, 10)
	run.finish_stage(_rng())
	var money := run.money
	var result := engine.finish()
	assert_eq([result["won"], result["run_won"], result["money"], run.money], [true, true, 0, money])
	assert_true(result["win"]["run_won"])

func test_a_played_win_is_booked_exactly_once() -> void:
	var prestige := Prestige.new()
	for levels: int in [10, 11, 12, 17]:
		_quarter(levels)
	var receipt := prestige.book_run(run, false)
	assert_eq([receipt["won"], receipt["level"], receipt["quarters"], receipt["run_goal"], receipt["step_won"]], [true, 50, _ints([10, 11, 12, 17]), 50, true])
	assert_eq(prestige.book_run(run, true), {})
	assert_eq([prestige.runs, prestige.wins, prestige.open_steps()], [1, {0: 50}, 1])

# --- Vorschau und Stand ---

func test_the_preview_equals_the_booking_over_the_target_and_many_levels() -> void:
	for earlier: Array in [[], [14], [12, 12, 12]]:
		before_each()
		_goal_stage(earlier)
		Drive.fill_center(run, 8)
		_leave_hands(1)
		run.choose_block(0)
		run.hand_open = true
		var points := run.stage.points_to(run.stage.run_level() + 9) + 7.0
		var facts := {"combo": DiceScoring.TWO_KIND}
		var shown := run.preview_assign(C, points, facts)
		assert_eq(run.stage.level(), 8, "die Vorschau bucht nichts")
		var booking := run.book_hand(points, DiceScoring.TWO_KIND, C, {}, _rng())
		var booked: Dictionary = booking["assignment"]
		for key: String in shown["receipt"]:
			if key != "won" and key != "steps":
				assert_eq(booked[key], shown["receipt"][key], key)
		assert_eq(int(booked["level_after"]) - int(booked["base"]), 17)
		assert_true(booked["secures"] and shown["receipt"]["won"])
		assert_eq(booked["price_after"], float(run.stage.bars[C]["goal"]))
		var after := run.stage_state(true)
		for key: String in ["level", "points_needed", "secured", "hands_left"]:
			assert_eq(shown["state"][key], after[key], key)
		assert_eq(shown["state"]["goal"]["run"], after["goal"]["run"])

func test_the_receipt_counts_levels_of_the_run() -> void:
	_goal_stage([14])
	var receipt := Drive.fill(run, C)
	assert_eq([receipt["level_before"], receipt["level_after"], receipt["base"], receipt["target"], receipt["steps"][0]["level"]], [14, 15, 14, 24, 14])

func test_the_closing_state_shows_the_old_quarter_and_the_normal_one_the_next() -> void:
	_goal_stage([12])
	Drive.fill_center(run, 13)
	Drive.assign(run, C, 100.0)
	run.finish_stage(_rng())
	var closing := run.stage_state(true)
	var normal := run.stage_state()
	assert_eq([closing["goal"]["quarter"], closing["goal"]["level"], closing["goal"]["target"], closing["goal"]["lead"], closing["goal"]["away"], closing["goal"]["active"]],
		[2, 13, 10, 3, 0, true])
	assert_eq([normal["goal"]["quarter"], normal["goal"]["level"], normal["goal"]["target"], normal["goal"]["away"], normal["goal"]["base"], normal["goal"]["number"]],
		[3, 0, 10, 3, 25, 9])
	assert_eq([closing["goal"]["factor"], normal["goal"]["factor"]], [1.2, 1.3])
	assert_eq(closing["goal"]["quarters"].map(func(q: Dictionary) -> Array: return [q["state"], q["levels"]]), [["done", 12], ["now", 13], ["ahead", 0], ["ahead", 0]])
	assert_eq(normal["goal"]["quarters"].map(func(q: Dictionary) -> Array: return [q["state"], q["levels"]]), [["done", 12], ["done", 13], ["now", 0], ["ahead", 0]])
	assert_eq([closing["goal"]["run"], normal["goal"]["run"]], [{"level": 25, "goal": 50, "left": 25}, {"level": 25, "goal": 50, "left": 25}])
	assert_eq(float(closing["points_needed"]), 0.0)
	# Der offene Balken ist noch mit 1,2 entstanden, die neun danach kosten je das 1,3-Fache.
	var need := float(run.stage.bars[C]["goal"]) - 100.0
	var cost := float(run.stage.bars[C]["cost"])
	for n in 9:
		cost *= 1.3
		need += Stage.rounded(cost)
	assert_almost_eq(float(normal["points_needed"]), need, 0.01)
	assert_true(run.begin_stage(_rng()))
	assert_almost_eq(float(run.stage_state()["points_needed"]), need, 0.01, "die Etappe rechnet gleich")

func test_a_won_run_keeps_showing_its_last_quarter() -> void:
	_goal_stage([12, 12, 12])
	Drive.fill_center(run, 15)
	run.finish_stage(_rng())
	# Solange der Tisch es zeigt, läuft auch das letzte Viertel noch; sonst ist der Stand derselbe.
	var closing := run.stage_state(true)
	assert_eq(closing["goal"]["quarters"].back()["state"], "now")
	closing["goal"]["quarters"].back()["state"] = "done"
	assert_eq(run.stage_state(), closing)
	var goal: Dictionary = run.stage_state()["goal"]
	assert_eq([goal["quarter"], goal["level"], goal["target"], goal["away"]], [4, 15, 14, 0])
	assert_eq(goal["quarters"].map(func(q: Dictionary) -> Array: return [q["state"], q["levels"]]), [["done", 12], ["done", 12], ["done", 12], ["done", 15]])
	assert_eq(goal["run"], {"level": 51, "goal": 50, "left": 0})
	assert_eq(float(run.stage_state()["points_needed"]), 0.0)

func test_a_copy_keeps_quarter_base_and_price() -> void:
	_goal_stage([12, 12, 12])
	Drive.fill_center(run, 3)
	var copy := run.stage.copy()
	assert_eq([copy.quarter, copy.base, copy.target, copy.level(), copy.run_level()], [4, 36, 14, 3, 39])
	assert_eq([copy.points_needed(), copy.points_to(60)], [run.stage.points_needed(), run.stage.points_to(60)])
	var price := float(copy.bars[C]["cost"])
	copy.assign(C, float(copy.bars[C]["goal"]))
	assert_almost_eq(float(copy.bars[C]["cost"]), price * 1.4, 0.001)
	assert_eq([run.stage.level(), float(run.stage.bars[C]["cost"])], [3, price], "sie bucht für sich")

func test_the_relief_ends_with_its_quarter() -> void:
	run.goal_relief = 3
	_quarter(7)
	assert_eq([run.quarter_levels, run.goal_relief, run.goal_level(), run.run_goal()], [_ints([7]), 0, 10, 50])
	for levels: int in [10, 10]:
		_quarter(levels)
	assert_eq(run.goal_level(), 23, "was er sparte, fehlt am Ende")

# --- Was jede Etappe brachte ---

func _booked() -> Array:
	return run.stage_history.map(func(entry: Dictionary) -> int: return entry["levels"])

func test_every_stage_keeps_its_levels_and_hands() -> void:
	Drive.begin(run, 100)
	_hand(250.0, C)
	run.choose_block(1)
	run.book_fumble(false)
	var first := run.stage.run_level()
	assert_gt(first, 0)
	assert_false(run.finish_stage(_rng()).is_empty())
	assert_eq(_booked(), [first])
	var hands: Array = run.stage_history[0]["hands"]
	assert_eq(hands.map(func(hand: Dictionary) -> Array: return [hand["points"], hand["bar"], hand["levels"], hand["fumble"]]),
		[[250.0, C, first, false], [0.0, -1, 0, true]])
	run.take_pot(_rng())
	Drive.begin(run)
	Drive.fill_center(run, 2, _rng())
	assert_eq(run.stage_levels(), 2, "die laufende zählt nur ihre eigenen")
	assert_false(run.finish_stage(_rng()).is_empty())
	assert_eq(_booked(), [first, 2])
	assert_eq((run.stage_history[0]["hands"] as Array).size(), 2, "die neue Etappe leert die alte nicht")

func test_the_stages_add_up_to_their_quarter() -> void:
	for levels: int in [10, 13]:
		_quarter(levels)
	assert_eq(_booked(), [0, 0, 10, 0, 0, 13])
	assert_eq(run.stage_levels(), 0)

func test_debug_stages_leave_a_history_too() -> void:
	for n in 4:
		run.debug_add_stage()
	assert_eq(_booked(), [0, 0, 10, 0])

func _asks() -> Array:
	return (run.stage_state()["goal"]["quarters"] as Array).map(func(plate: Dictionary) -> int: return plate["target"])

## Was das letzte Viertel nach Plan verlangt: der Vorsprung senkt es, unter die Pflicht fällt es nie.
func test_the_plates_name_what_the_coming_quarters_ask_for() -> void:
	assert_eq(_asks(), [10, 10, 10, 20])
	_quarter(14)
	assert_eq(_asks(), [10, 10, 10, 16])
	_quarter(26)
	assert_eq(_asks(), [10, 10, 10, 10])
