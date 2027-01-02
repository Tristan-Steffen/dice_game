extends GutTest
## Charms rund um Turm, Hand und Beute: Urlader, Kristallkugel, Drehtür, Dominostein, Sicherungskopie, Höhenmesser,
## Zapfhahn, Überlaufventil, Perpetuum mobile, Durchschlagpapier, Münzsieb, Reservekanister, Blitzlichtbirne.

const Drive := preload("res://test/stage_drive.gd")

const GROUP: Array[String] = [Charm.BOOTSTRAP, Charm.CRYSTAL_BALL, Charm.REVOLVING_DOOR, Charm.DOMINO, Charm.BACKUP_COPY, Charm.FLASHBULB,
	Charm.ALTIMETER, Charm.BAR_TAP, Charm.RELIEF_VALVE, Charm.PERPETUAL_MOTION, Charm.CARBON_PAPER, Charm.COIN_SIEVE, Charm.SPARE_CANISTER]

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

func _begin() -> void:
	engine.begin_stage()
	Drive.strip(run)

func _rng(seed_value := 3) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng

## Eine Hand ohne Würfel; die Vorschau muß die Buchung treffen.
func _book(points: float, block := 0) -> Dictionary:
	assert_true(run.choose_block(block))
	var shown := run.preview_hand(points)
	run.hand_open = true
	var out := run.book_hand(points, DiceScoring.TWO_KIND, {}, _rng())
	var pours: Array[Dictionary] = []
	pours.assign(out["pours"])
	assert_eq([shown["refunded_by"], shown["lost_reason"], shown["won"]], [out["refunded_by"], out["lost"], out["won"]])
	assert_eq((shown["pours"] as Array).size(), pours.size())
	var joined := GameRun.joined_receipt(pours)
	for key: String in ["points", "before", "after", "torn", "bits", "money"]:
		assert_eq(shown["receipt"][key], joined[key], key)
	return out

func _hand(block: int) -> Dictionary:
	engine.choose_block(block)
	engine.throw()
	return engine.take(engine.best_selection())

## Punkte, die genau so viele Reihen zu 8 Lampen auf einmal abreißen und nichts übrig lassen.
func _rows(count: int) -> float:
	return pow(2.0, 8 * count - 1)

# --- Die Gruppe ---

func test_the_group_is_registered_and_its_texts_name_the_numbers() -> void:
	var registered := Charm.all().map(func(charm: Charm) -> String: return charm.id)
	for id in GROUP:
		assert_true(registered.has(id), id)
		assert_false(ItemPath.keys().has(ItemPath.charm(id)), "%s hat keinen Weg" % id)
	assert_string_contains(Charm.bar_tap().description, "+%d Bits" % CharmEffects.BAR_TAP_BITS)
	assert_string_contains(Charm.altimeter().description, "+%d Mult" % CharmEffects.ALTIMETER_MULT)
	assert_string_contains(Charm.domino().description, "%d %%" % roundi(CharmEffects.DOMINO_CHANCE * 100.0))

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
	assert_eq(float(engine.preview(engine.best_selection())["total"]), 0.0, "die Vorschau weiß es")
	var first := engine.take(engine.best_selection())
	assert_eq([float(first["total"]), run.stage.tower.torn, run.stage.tower.value], [0.0, 0, 0.0])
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
	assert_true(bool(run.take_score_ctx()[CharmEffects.CTX_MUTED]))
	Drive.hand(run, 1.0)
	assert_false(bool(run.take_score_ctx()[CharmEffects.CTX_MUTED]), "nur die erste der Etappe")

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
	_own([Charm.revolving_door(), Charm.patchwork_rug()])
	_fixed_pool(5)
	_begin()
	engine.choose_block(0)
	engine.throw()
	engine.throw([0, 1, 2, 3] as Array[int])
	assert_eq(run.rerolled_eyes, 10)
	engine.throw([0, 1, 2, 3, 4] as Array[int])
	assert_eq(run.rerolled_eyes, 15)
	var steps: Array = engine.take(engine.best_selection())["breakdown"]["charm_steps"]
	assert_eq(float(steps[0]["base_add"]), 15.0)
	assert_eq(run.rerolled_eyes, 0, "je Hand neu")

func test_the_revolving_door_never_saves_a_reroll() -> void:
	_own([Charm.revolving_door()])
	_fixed_pool(5)
	_begin()
	engine.choose_block(0)
	engine.throw()
	assert_true(bool(engine.throw([0] as Array[int])["fumble"]))

func test_the_altimeter_reads_the_lamps_of_the_hub() -> void:
	_fixed_pool()
	_own([Charm.altimeter()])
	_begin()
	var flat := float(_hand(0)["breakdown"]["mult"])
	run.bits = 7 * GameRun.BITS_PER_LAMP + 15
	assert_eq(float(_hand(1)["breakdown"]["mult"]), flat + 7.0, "ein halbes Register ist keine Lampe")
	_own([Charm.altimeter()])
	run.bits = 7 * GameRun.BITS_PER_LAMP
	assert_eq(float(_hand(2)["breakdown"]["mult"]), flat + 14.0)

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

# --- Beute, Geld, Bits ---

func test_the_backup_copy_doubles_the_first_row_of_every_stage() -> void:
	_own([Charm.backup_copy()])
	for stage in 2:
		run.begin_stage(_rng(stage))
		var first: Dictionary = run.stage.tower.rows[0]["prizes"][0]
		var items: Array = _book(_rows(1))["pours"][0]["items"]
		assert_eq(items.map(func(item: Dictionary) -> Array: return [item["kind"], item["tier"]]),
			[[first["kind"], first["tier"]], [first["kind"], first["tier"]]], "zweimal, was die Reihe zeigte")
		assert_eq((_book(Drive.missing(run), 1)["pours"][0]["items"] as Array).size(), 1, "die zweite Reihe einfach")
		run.finish_stage()

func test_the_valve_doubles_every_further_row_of_one_hand() -> void:
	_own([Charm.relief_valve(), Charm.relief_valve()])
	run.begin_stage(_rng())
	var copies := func(out: Dictionary) -> Array:
		return (out["pours"][0]["steps"] as Array).map(func(s: Dictionary) -> int: return s["copies"])
	assert_eq(copies.call(_book(_rows(3))), [1, 3, 3], "je Exemplar einmal mehr")
	assert_eq(copies.call(_book(Drive.missing(run), 1)), [1], "jede Hand fängt neu an")
	assert_eq(run.pot.loot.size(), 8)

func test_the_valve_counts_the_second_writing_of_the_paper_to_the_same_hand() -> void:
	_own([Charm.relief_valve(), Charm.carbon_paper()])
	run.begin_stage(_rng())
	var pours: Array = _book(_rows(1))["pours"]
	assert_eq(pours.map(func(r: Dictionary) -> Array: return [r["torn"], r["steps"][0]["copies"], r["by"]]),
		[[1, 1, ""], [1, 2, Charm.CARBON_PAPER]])

func test_the_coin_sieve_pays_dark_lamps_too() -> void:
	_own([Charm.coin_sieve(), Charm.coin_sieve()])
	_begin()
	assert_eq(int(_book(_rows(1))["pours"][0]["money"]), 8, "mehr als alle Lampen gibt es nicht")
	_book(3.0, 1)
	assert_eq(run.money, 8, "nur eine abgerissene Reihe zahlt")

func test_the_tap_adds_two_bits_per_row() -> void:
	_own([Charm.bar_tap(), Charm.bar_tap()])
	_begin()
	var receipt: Dictionary = _book(_rows(2))["pours"][0]
	assert_eq([receipt["bits"], run.bits, receipt["money"]], [2 * (8 + 4), 24, 1], "Geld zahlen nur die Lampen")
	_book(1.0, 1)
	assert_eq(run.bits, 24)

func test_the_canister_saves_the_burning_lamps_at_the_end_of_the_stage() -> void:
	_own([Charm.spare_canister()])
	_begin()
	_book(0b101101)
	assert_eq(run.bits, 0, "erst am Etappenende")
	var win := run.finish_stage()
	assert_eq([win["canister"], win["rows"], win["bits"], run.bits], [4, 0, 4, 4])
	Drive.skip_to(run, 3)
	_begin()
	assert_eq(run.stage.chain.gold, 0)
	Drive.win(run)
	assert_eq([run.last_win["canister"], run.bits], [0, 4 + Stage.boss_length(1)], "der Boss hat keine angefangene Reihe")

# --- Hand ---

func test_the_perpetual_motion_keeps_the_use_of_a_hand_that_tears_twice() -> void:
	_own([Charm.perpetual_motion()])
	_begin()
	assert_eq(_book(_rows(1))["refunded_by"], "", "eine Reihe reicht nicht")
	assert_eq(run.uses_left(0), 1)
	assert_eq(_book(_rows(2))["refunded_by"], Charm.PERPETUAL_MOTION)
	assert_eq(run.uses_left(0), 1)
	assert_eq(_book(_rows(2))["refunded_by"], "", "einmal je Block")
	assert_eq(run.uses_left(0), 0)
	assert_eq(_book(_rows(2), 1)["refunded_by"], Charm.PERPETUAL_MOTION)
	run.finish_stage()
	_begin()
	assert_eq(_book(pow(2.0, 2 * run.stage.tower.width))["refunded_by"], Charm.PERPETUAL_MOTION, "die nächste Etappe lädt es wieder")

func test_the_boomerang_goes_before_the_perpetual_motion() -> void:
	_own([Charm.perpetual_motion(), Charm.recycling()])
	_begin()
	assert_eq(_book(_rows(2))["refunded_by"], Charm.RECYCLING)
	assert_eq(_book(_rows(2))["refunded_by"], Charm.PERPETUAL_MOTION, "das Mobile blieb ihm erhalten")

func test_the_carbon_paper_writes_the_first_hand_twice() -> void:
	_own([Charm.carbon_paper()])
	_begin()
	assert_eq((_book(50.0)["pours"] as Array).size(), 2)
	assert_eq(run.stage.tower.value, 100.0)
	_book(20.0)
	assert_eq(run.stage.tower.value, 120.0, "die zweite Hand zählt einfach")
	assert_eq(run.hand_log[0]["points"], 50.0, "die Hand ist, was sie ist")

func test_the_carbon_paper_helps_against_the_boss_and_beats_it_once() -> void:
	_own([Charm.carbon_paper()])
	Drive.skip_to(run, 3)
	_begin()
	_book(100.0)
	assert_eq(run.stage.chain.value, 200.0)
	before_each()
	_own([Charm.carbon_paper()])
	Drive.skip_to(run, 3)
	_begin()
	var out := _book(pow(2.0, 15))
	assert_true(out["won"])
	assert_eq([run.bits, run.money, run.pot.loot.size()], [16, 1, Stage.BOSS_PIECES], "der Sieg zahlt einmal")

func test_all_tower_charms_together_match_their_preview() -> void:
	_own([Charm.carbon_paper(), Charm.bar_tap(), Charm.relief_valve(), Charm.backup_copy(), Charm.coin_sieve(), Charm.perpetual_motion(),
		Charm.spare_canister()])
	run.begin_stage(_rng())
	for points: float in [9000.0, 130.0, 1.0e9, 77.0, 1.0e20]:
		for k in run.block_count():
			if run.uses_left(k) > 0:
				_book(points, k)
				break
	assert_gt(run.stage.tower.torn, 8)

func test_a_totem_copies_the_neighbour() -> void:
	_own([Charm.bar_tap(), Charm.parrot_totem()])
	_begin()
	assert_eq(int(_book(_rows(1))["pours"][0]["bits"]), 8 + 2 * CharmEffects.BAR_TAP_BITS)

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
