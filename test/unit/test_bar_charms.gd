extends GutTest
## Charms rund um Balken, Hand und Beute: Urlader, Kristallkugel, Drehtür, Dominostein, Sicherungskopie, Höhenmesser,
## Zapfhahn, Überlaufventil, Perpetuum mobile, Durchschlagpapier, Münzsieb, Reservekanister, Blitzlichtbirne.

const Drive := preload("res://test/stage_drive.gd")

var run: GameRun
var engine: RoundEngine

func before_each() -> void:
	run = GameRun.new_run()
	run.money = 0
	engine = RoundEngine.new(run)

func _own(charms: Array) -> void:
	for charm: Charm in charms:
		run.owned_charms.append(charm)

func _fixed_pool(value := 6) -> void:
	var pool: Array[DieDefinition] = []
	for i in GameRun.POOL_SIZE:
		pool.append(DieDefinition.fixed(value, "fest"))
	run.owned_pool = pool

func _begin(goal := 1000000) -> void:
	engine.begin_stage()
	Drive.strip(run)
	Drive.set_goal(run, goal)

func _rng(seed_value := 3) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng

## Eine Hand ohne Würfel; die Vorschau muß die Buchung treffen.
func _book(points: float, bar: int, block := 0) -> Dictionary:
	assert_true(run.choose_block(block))
	var shown := run.preview_assign(bar, points)
	run.hand_open = true
	var out := run.book_hand(points, DiceScoring.TWO_KIND, bar, {}, _rng())
	assert_eq(shown["refunded_by"], out["refunded_by"])
	assert_eq((shown["flows"] as Array).size(), (out["flows"] as Array).size())
	for i in Stage.BAR_COUNT:
		assert_eq(float(shown["state"]["bars"][i]["points"]), float(run.stage.bars[i]["points"]), "Balken %d" % i)
		assert_eq(int(shown["state"]["bars"][i]["runs"]), int(run.stage.bars[i]["runs"]), "Balken %d" % i)
	return out

func _hand(block: int, bar := 0) -> Dictionary:
	engine.choose_block(block)
	engine.throw()
	return engine.take(engine.best_selection(), bar)

func _points(bar: int) -> float:
	return float(run.stage.bars[bar]["points"])

# --- Wertung ---

func test_the_urlader_trades_the_first_hand_for_its_mult() -> void:
	_fixed_pool()
	_begin()
	var plain: Dictionary = _hand(0)["breakdown"]
	before_each()
	_fixed_pool()
	_own([Charm.bootstrap()])
	_begin()
	engine.choose_block(0)
	engine.throw()
	assert_eq(float(engine.preview(engine.best_selection(), 0)["total"]), 0.0, "die Vorschau weiß es")
	var first := engine.take(engine.best_selection(), 0)
	assert_eq([float(first["total"]), _points(0)], [0.0, 0.0])
	assert_eq((first["breakdown"]["post_steps"] as Array).size(), 1)
	assert_eq(run.boot_mult, float(plain["mult"]))
	assert_string_contains(run.owned_charms[0].description, "Diese Etappe: +")
	for block in [1, 2]:
		assert_eq(float(_hand(block)["breakdown"]["mult"]), float(plain["mult"]) * 2.0)
	run.reset_stage_charms()
	assert_eq(run.boot_mult, 0.0)

func test_the_urlader_leaves_the_fumble_check_alone() -> void:
	_own([Charm.bootstrap()])
	_begin()
	assert_false(engine.score_ctx().has(CharmEffects.CTX_MUTED))
	assert_true(bool(run.bar_score_ctx(0)[CharmEffects.CTX_MUTED]))

func test_the_crystal_ball_crits_only_on_its_call() -> void:
	_fixed_pool()
	_own([Charm.crystal_ball()])
	assert_eq(run.called_combo, "")
	_begin()
	assert_true(CharmEffects.CALL_WEIGHTS.has(run.called_combo))
	assert_string_contains(run.owned_charms[0].description, DiceScoring.label_for(run.called_combo))
	run.called_combo = DiceScoring.FULL_HOUSE
	var missed := float(_hand(0)["breakdown"]["mult"])
	run.called_combo = DiceScoring.SIX_KIND
	assert_eq(float(_hand(1)["breakdown"]["mult"]), missed * CharmEffects.CRYSTAL_BALL_CRIT)

func test_every_call_has_a_mark() -> void:
	assert_eq(CharmEffects.CALL_WEIGHTS.keys(), CharmEffects.CALL_MARKS.keys())

func test_the_revolving_door_counts_the_eyes_given_up() -> void:
	_own([Charm.revolving_door(), Charm.phoenix_feather()])
	_fixed_pool(5)
	run.money = 1000
	_begin()
	engine.choose_block(0)
	engine.throw()
	engine.throw([0, 1, 2, 3] as Array[int])
	assert_eq(run.rerolled_eyes, 10)
	engine.throw([0, 1, 2, 3, 4] as Array[int])
	assert_eq(run.rerolled_eyes, 15)
	var steps: Array = engine.take(engine.best_selection(), 0)["breakdown"]["charm_steps"]
	assert_eq(float(steps[0]["base_add"]), 15.0)
	assert_eq(run.rerolled_eyes, 0, "je Hand neu")

func test_the_revolving_door_never_saves_a_reroll() -> void:
	_own([Charm.revolving_door()])
	_fixed_pool(5)
	_begin()
	engine.choose_block(0)
	engine.throw()
	assert_true(bool(engine.throw([0] as Array[int])["fumble"]))

func test_the_altimeter_reads_the_level() -> void:
	_fixed_pool()
	_own([Charm.altimeter()])
	_begin()
	var flat := float(_hand(0)["breakdown"]["mult"])
	run.stage.bars[Stage.CENTER]["runs"] = 7
	assert_eq(float(_hand(1)["breakdown"]["mult"]), flat + 7.0)

func test_the_domino_only_chains_a_retrigger() -> void:
	var ids: Array[String] = [Charm.DOMINO]
	assert_eq(CharmEffects.roll_domino({0: 0, 1: 0}, [0, 1], ids, _rng()), {})
	var none: Array[String] = []
	assert_eq(CharmEffects.roll_domino({0: 50}, [0], none, _rng()), {})
	var total := 0
	for k in 200:
		total += int(CharmEffects.roll_domino({0: 10}, [0], ids, _rng(k)).get(0, 0))
	assert_between(total / 2000.0, 0.38, 0.48, "0,3 / 0,7 je erneuter Auslösung")

func test_the_domino_fires_in_score_and_steps_alike() -> void:
	_fixed_pool()
	_own([Charm.domino()])
	for die in run.owned_pool:
		die.essence_id = Essence.ARGON
	_begin()
	var chained := 0
	for block in GameRun.BLOCK_COUNT:
		var out := _hand(block)
		var rig: Dictionary = out["breakdown"]["rig"]
		var more := 0
		for slot: int in rig.get("extra", {}):
			more += int(rig["extra"][slot])
		var fired := 0
		for step: Dictionary in out["breakdown"]["die_steps"]:
			for group: Dictionary in step["die_triggers"]:
				if group["recursion"]:
					fired += (group["firings"] as Array).size()
		assert_eq(fired, more)
		chained += more
	assert_gt(chained, 0)

# --- Fumble und Beute ---

func test_the_backup_copy_saves_one_piece() -> void:
	_begin()
	for n in 5:
		run.pot.add_loot(PotPrize.money_piece(0))
	run.priced_fumbles = 1
	assert_eq(int(run.next_fumble_cost()["items"]), 2)
	_own([Charm.backup_copy()])
	assert_eq(int(run.next_fumble_cost()["items"]), 1)
	run.priced_fumbles = 0
	assert_eq(int(run.next_fumble_cost()["items"]), 0)

func test_the_coin_sieve_keeps_chips_out() -> void:
	_own([Charm.coin_sieve()])
	engine.begin_stage()
	for k in 60:
		for slot in StageRewards.roll_kinds(run, run.stage, _rng(k)):
			assert_ne(slot["kind"], PotPrize.ITEM_MONEY)

# --- Balken ---

func test_the_tap_pours_a_tenth_into_both_sides() -> void:
	_own([Charm.bar_tap()])
	_begin(1000)
	var out := _book(400.0, Stage.CENTER)
	assert_eq([_points(0), _points(1), _points(2)], [40.0, 400.0, 40.0])
	assert_eq(out["flows"].map(func(r: Dictionary) -> int: return r["bar"]), [Stage.AMOUNT, Stage.RARITY])
	assert_eq(int(run.stage.bars[0]["hands"]), 0, "keine Hand an diesem Balken")
	_book(400.0, Stage.AMOUNT)
	assert_eq(_points(Stage.RARITY), 40.0, "nur von der Mitte aus")

func test_the_valve_sends_half_of_the_overflow() -> void:
	_own([Charm.relief_valve()])
	_begin(1000)
	var out := _book(1600.0, Stage.AMOUNT)
	assert_eq(_points(Stage.CENTER), 300.0)
	assert_eq(float(out["assignment"]["wasted"]), 300.0, "die andere Hälfte verfällt")

func test_valve_and_paper_pour_into_the_centre_of_a_goal_stage() -> void:
	_own([Charm.relief_valve(), Charm.carbon_paper()])
	Drive.skip_to(run, 3)
	_begin(1000)
	run.stage.bars[Stage.CENTER]["runs"] = 9
	assert_false(run.can_finish_stage())
	var out := _book(1600.0, Stage.AMOUNT)
	assert_eq(float(out["assignment"]["wasted"]), 300.0)
	assert_eq(int(run.stage.bars[Stage.RARITY]["runs"]), 1, "die andere Seite bekommt ihren Durchschlag")
	var center: Dictionary = (out["flows"] as Array).back()
	assert_eq([center["bar"], center["points"], center["secures"], center["target"]], [Stage.CENTER, 1600.0 + 600.0, true, 10])
	assert_eq(center["by"], [Charm.CARBON_PAPER, Charm.RELIEF_VALVE])
	assert_true(run.can_finish_stage(), "auch weitergeleitete Punkte erreichen das Ziel")

func test_the_perpetual_motion_keeps_the_use_of_a_filling_hand() -> void:
	_own([Charm.perpetual_motion()])
	_begin(1000)
	assert_eq(_book(500.0, Stage.AMOUNT)["refunded_by"], "")
	assert_eq(run.uses_left(0), 1)
	assert_eq(_book(500.0, Stage.AMOUNT)["refunded_by"], Charm.PERPETUAL_MOTION)
	assert_eq(run.uses_left(0), 1)
	assert_eq(_book(5000.0, Stage.CENTER)["refunded_by"], "", "die Mitte zählt nicht")

func test_the_carbon_paper_copies_the_first_hand() -> void:
	_own([Charm.carbon_paper()])
	_begin(1000)
	_book(300.0, Stage.AMOUNT)
	assert_eq([_points(0), _points(1), _points(2)], [300.0, 300.0, 300.0])
	_book(300.0, Stage.AMOUNT)
	assert_eq([_points(0), _points(1), _points(2)], [600.0, 300.0, 300.0])

func test_the_canister_fills_a_side_twice_per_hand() -> void:
	engine.begin_stage()
	var need := Stage.cost_of(0, 0) + Stage.cost_of(0, 1)
	assert_eq(int(_book(need + 5000.0, Stage.AMOUNT)["assignment"]["level_after"]), 1, "ohne ihn einmal")
	before_each()
	_own([Charm.spare_canister()])
	engine.begin_stage()
	var open := (run.stage.bars[Stage.CENTER]["kinds"] as Array).size()
	var out := _book(need + 5000.0, Stage.AMOUNT)
	assert_eq(int(out["assignment"]["level_after"]), 2)
	assert_eq(float(out["assignment"]["wasted"]), 5000.0)
	assert_eq(int(out["assignment"]["raised"]), open)
	assert_eq(int(run.stage.bars[Stage.CENTER]["kinds"][0]["bonus"]), 2)
	assert_string_contains(StageText.gain_text(run.stage_state(), Stage.AMOUNT, {"receipt": out["assignment"]}), "2× voll, +2 Stücke")

func test_all_bar_charms_together_match_their_preview() -> void:
	_own([Charm.carbon_paper(), Charm.bar_tap(), Charm.relief_valve(), Charm.spare_canister(), Charm.perpetual_motion()])
	_begin(700)
	_book(9000.0, Stage.CENTER)
	_book(5000.0, Stage.RARITY, 1)
	_book(12000.0, Stage.CENTER, 2)
	var plan := AssignTimeline.plan([run.book_hand(0.0, "", 0)["assignment"]])
	assert_gt(float(plan["end"]), 0.0)

func test_extra_receipts_play_in_the_light() -> void:
	_own([Charm.carbon_paper(), Charm.relief_valve()])
	engine.begin_stage()
	var out := _book(3000.0, Stage.AMOUNT)
	var receipts: Array = [out["assignment"]]
	receipts.append_array(out["flows"])
	var bars := {}
	for event: Dictionary in AssignTimeline.plan(receipts)["events"]:
		if event["do"] == AssignTimeline.FILL:
			bars[event["bar"]] = true
	assert_eq(bars.size(), Stage.BAR_COUNT)
	assert_eq(StageText.flow_text({"flows": out["flows"]}).count(" an "), 2)

# --- Stempel ---

func test_the_flashbulb_stamps_the_last_charge_twice() -> void:
	_fixed_pool(1)
	_own([Charm.flashbulb()])
	var pack := Pack.number_pack()
	pack.stamp = BossStamp.make(BossStamp.PUNKT, [StampNet.value_cell(3)])
	pack.charges = 2
	run.grant_pack(pack)
	var plan := [{"uid": pack.pack_uid, "seat": GameRun.PRESS_SEAT_BOARD, "col": 0, "row": 0, "cell": 0, "turns": 0}]
	var top: int = DieNet.LINE[0]
	assert_eq(run.press_preview(plan)["boards"][0][0].faces[top], 4)
	pack.charges = 1
	assert_eq(run.press_preview(plan)["boards"][0][0].faces[top], 7, "das Brett zeigt das Ergebnis")
	var out := run.press_cards(plan, _rng())
	assert_eq((out["steps"] as Array).size(), 2)
	assert_eq(run.owned_pool[0].faces[top], 7)
	assert_eq(run.pack_by_uid(pack.pack_uid), null)
