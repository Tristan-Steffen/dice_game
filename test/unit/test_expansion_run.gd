extends GutTest
## Expansions im Lauf: Erwerb, Patch-Feld, Schulden, Topf-Regeln, Rollback, Undo, Fork und ein
## ganzer Lauf über fünf Bosse.

const LEG := Patch.Rarity.LEGENDARY

var run: GameRun
var engine: RoundEngine

func before_each() -> void:
	run = GameRun.new_run()
	run.money = 0
	engine = RoundEngine.new(run)

func _s(list: Array) -> Array[int]:
	var out: Array[int] = []
	out.assign(list)
	return out

func _fixed_pool(value: int) -> void:
	var pool: Array[DieDefinition] = []
	for i in GameRun.POOL_SIZE:
		pool.append(DieDefinition.fixed(value, "fest"))
	run.owned_pool = pool

func _install(patch_id: String, n := 1, rarity := Patch.Rarity.COMMON) -> void:
	var exp_id: String = Patch.CATALOG[patch_id]["exp"]
	if not run.rig.has(exp_id):
		run.rig.add(exp_id)
	for i in n:
		run.rig.install(Patch.make(patch_id, rarity))

func _win_boss() -> Dictionary:
	run.in_boss_round = true
	run.boss_paid = false
	return run.grant_boss_reward()

## Vor dem Neuwurf eingesetzt: keine Kombination liegt, jeder Neuwurf ist sicher.
func _safe_reroll(keep: Array) -> Dictionary:
	for i in RoundEngine.SLOT_COUNT:
		if engine.lying[i]:
			engine.values[i] = [1, 2, 3, 4, 6, 8][i]
	return engine.throw(_s(keep))

# --- Erwerb ---

func test_bosses_offer_expansions_then_patches_then_firmware() -> void:
	assert_true(run.rig_score_ctx().is_empty(), "ohne Expansion bleibt die Wertung unberührt")
	assert_eq(ExpansionRig.MAX_OWNED, 2)
	for boss in ExpansionRig.MAX_OWNED:
		_win_boss()
		assert_between(run.expansion_offers.size(), 1, ExpansionRig.OFFER_COUNT)
		for id in run.expansion_offers:
			assert_false(run.rig.has(id), "nie eine, die schon steht")
		var pick := run.expansion_offers[0]
		assert_false(run.take_expansion("gibts_nicht"))
		assert_true(run.take_expansion(pick))
		assert_true(run.expansion_offers.is_empty())
		assert_false(run.take_expansion(pick), "eine Wahl je Boss")
	assert_eq(run.rig.owned.size(), 2)
	assert_false(run.rig_score_ctx().is_empty())
	_win_boss()
	assert_true(run.expansion_offers.is_empty(), "Boss 3 bietet keine Expansion")
	assert_eq(run.firmware_offers.size(), GameRun.FIRMWARE_OFFERS, "Boss 3 bietet drei Patches")
	var pairs: Array[String] = []
	for p in run.firmware_offers:
		assert_false(p.is_firmware, "Boss 3: keine Firmware")
		assert_true(p.rarity >= Patch.Rarity.RARE, "Boss 3: ab Selten")
		assert_true(run.rig.has(p.expansion))
		var pair := "%s:%d" % [p.id, p.rarity]
		assert_false(pairs.has(pair), "nie zweimal dasselbe Paar")
		pairs.append(pair)
	var chosen := run.firmware_offers[1]
	var money := run.money
	assert_true(run.take_firmware(1))
	assert_true(run.firmware_offers.is_empty())
	assert_eq(run.rig.copies(chosen.id), 1)
	assert_eq(run.money, money, "die Wahl ist gratis")
	_win_boss()
	assert_true(run.expansion_offers.is_empty(), "Boss 4 bietet keine Expansion")
	assert_false(run.firmware_offers.is_empty(), "Boss 4 bietet Firmware")
	for p in run.firmware_offers:
		assert_true(p.is_firmware)
		assert_true(run.rig.has(p.expansion))
	assert_true(run.take_firmware(0))
	assert_true(run.firmware_offers.is_empty())
	_win_boss()
	assert_true(run.expansion_offers.is_empty() and run.firmware_offers.is_empty(), "Boss 5 ist das Finale")

func test_shader_runtime_and_recursion_need_their_material() -> void:
	for i in 20:
		_win_boss()
		for id in run.expansion_offers:
			assert_false(id in [Expansion.SHADER, Expansion.RUNTIME, Expansion.RECURSION],
				"ohne Material, Rune oder erneute Auslösung liegt %s nicht aus" % id)
		run.bosses_beaten = 0
	run.owned_pool[0].set_face_material(0, DieMaterial.RUBY)
	run.owned_pool[1].set_rune(0, Rune.ECHO)
	var facts := run.expansion_facts()
	assert_eq(int(facts["materials"]), 1)
	assert_eq(int(facts["runes"]), 1)
	assert_eq(int(facts["retriggers"]), 1, "das Echo ist eine Quelle erneuter Auslösungen")

func test_firmware_needs_a_slot_when_full_and_replacing_names_it() -> void:
	_install(Patch.CRASHDUMP, 5)
	run.firmware_offers = [Patch.make(Patch.UNDO)] as Array[Patch]
	assert_false(run.take_firmware(0), "volle Expansion: der Platz muß genannt sein")
	assert_true(run.take_firmware(0, 2))
	assert_eq(run.rig.get_expansion(Expansion.ROLLBACK).slots[2].id, Patch.UNDO)
	run.money = 200
	assert_false(run.buy_patch(Patch.make(Patch.FORK), 50, 1), "eine zweite Firmware nur an Stelle der ersten")
	assert_eq(run.money, 200, "abgewiesen heißt: nichts gezahlt")
	assert_true(run.buy_patch(Patch.make(Patch.FORK), 50, 2))
	assert_true(run.rig.firmware(Patch.FORK))
	assert_false(run.rig.firmware(Patch.UNDO))
	assert_eq(run.money, 150)

# --- Patch-Feld ---

func _shelf_ids(spread: ShopStock.Spread) -> String:
	var out: Array = []
	for c in spread.charm_options:
		out.append(c.id)
	for p in spread.packs:
		out.append([p.get_class(), p.get("price")])
	out.append(spread.pack_prices)
	return str(out)

func test_patch_field_rolls_last_and_sells_once() -> void:
	seed(77)
	var plain := ShopStock.roll(run)
	assert_true(plain.patches.is_empty(), "ohne Expansion bleibt das Feld zu")
	var other := GameRun.new_run()
	other.rig.add(Expansion.ROLLBACK)
	seed(77)
	var with_field := ShopStock.roll(other)
	assert_eq(_shelf_ids(with_field), _shelf_ids(plain), "gleicher Seed, gleiches Regal")
	assert_eq(with_field.patches.size(), ShopStock.PATCH_FIELD)
	for i in with_field.patches.size():
		assert_eq(with_field.patches[i].expansion, Expansion.ROLLBACK)
		assert_eq(with_field.patch_prices[i], other.shop_price(with_field.patches[i].price()))
	other.money = 200
	assert_true(ShopStock.buy_patch(other, with_field, 0))
	assert_true(with_field.patch_sold)
	assert_eq(other.money, 200 - with_field.patch_prices[0])
	assert_false(ShopStock.buy_patch(other, with_field, 1), "ein Kauf leert das Feld")
	ShopStock.roll_patches(other, with_field)
	assert_false(with_field.patch_sold, "Nachschub füllt es wieder")

# --- Schulden ---

func test_overflow_credit_forgiveness_and_clamps() -> void:
	run.rig.add(Expansion.OVERFLOW)
	run.money = 10
	assert_true(run.can_afford(60))
	assert_false(run.can_afford(61))
	assert_true(run.buy_patch(Patch.make(Patch.ADDRESS_SPACE), 40))
	assert_eq(run.money, -30, "Kauf auf Schulden")
	assert_eq(run.credit_limit(), ExpansionRig.CREDIT_BASE + 10)
	var ids: Array[String] = [Charm.INTEREST_PENNY, Charm.EMERGENCY_FUND]
	var income := CharmEffects.round_end_income_entries(run.money, 1, ids)
	assert_eq(income.size(), 1, "kein Zins auf Schulden")
	assert_eq(int(income[0]["amount"]), CharmEffects.EMERGENCY_FUND_FLOOR, "der Notgroschen tilgt keine Schulden")
	run.money = -40
	run.apply_round_start_charms()
	assert_eq(int(run.rig_round_begin["forgiven"]), 8)
	assert_eq(run.money, -32)
	run.money = 20
	assert_lt(run.shop_price(100), 101)
	_install(Patch.DISCOUNT_CODE, 1)
	assert_eq(run.shop_price(100), 100, "Rabatt nur mit Schulden")
	run.money = -1
	assert_eq(run.shop_price(100), 97)

func test_wraparound_flips_at_the_exact_limit_once_per_leg() -> void:
	_install(Patch.WRAPAROUND)
	run.money = 0
	run.add_money(-49)
	assert_eq(run.money, -49)
	run.add_money(-1)
	assert_eq(run.money, 50, "aus −$50 werden +$50")
	assert_eq(run.last_wraparound, {"from": -50, "to": 50})
	run.add_money(-100)
	assert_eq(run.money, -50, "einmal je Etappe")
	_win_boss()
	run.add_money(-1)
	run.add_money(1)
	assert_eq(run.money, 50, "die neue Etappe lädt ihn wieder")

# --- Topf ---

func test_backup_patches_shape_the_pot() -> void:
	run.rig.add(Expansion.BACKUP)
	assert_eq(run.rig.fumble_keep_loss(4), 0)
	assert_almost_eq(run.pot_loss(), ExpansionRig.BACKUP_POT_LOSS, 0.001)
	_install(Patch.INCREMENT, 1)
	_install(Patch.SNAPSHOT, 1)
	assert_almost_eq(run.pot_deposit_bonus(), float(Patch.CATALOG[Patch.INCREMENT]["values"][0]) / 100.0, 0.0001)
	_install(Patch.ARCHIVE, 5, LEG)
	run.pot.crystals[Pot.WARE_MONEY] = 100
	run.pot.crystals[Pot.WARE_ENERGY] = 4
	run.apply_round_start_charms()
	# Zwei Plätze sind belegt: drei legendäre Archive, +30 %.
	assert_eq(int(run.pot.crystals[Pot.WARE_MONEY]), 130, "Archiv: die Kristalle wachsen zu Rundenbeginn")
	assert_eq(int(run.pot.crystals[Pot.WARE_ENERGY]), 5)
	assert_eq(int(run.rig_round_begin["pot_crystals"][Pot.WARE_MONEY]), 30)
	assert_eq(int(run.rig_round_begin["pot_added"]), 31)

func test_maintenance_pays_on_keep() -> void:
	_install(Patch.MAINTENANCE, 1)
	run.open_pot_decision()
	var r := run.keep_pot()
	assert_eq(int(r["money"]), 2)
	assert_eq(run.money, 2)

func test_snapshot_adds_crystals_before_converting() -> void:
	_install(Patch.SNAPSHOT, 2, LEG)
	run.pot.crystals[Pot.WARE_GOODS] = int(Pot.PRICE[Pot.WARE_GOODS])
	run.pot.coins = 1
	run.open_pot_decision()
	var r := run.take_pot()
	var boosted := floori(float(Pot.PRICE[Pot.WARE_GOODS]) * (1.0 + run.rig.take_bonus()) + 0.000001)
	assert_eq(int(r["pieces"][Pot.WARE_GOODS]), boosted / int(Pot.PRICE[Pot.WARE_GOODS]))
	assert_eq(int(run.pot.crystals[Pot.WARE_GOODS]), boosted % int(Pot.PRICE[Pot.WARE_GOODS]))
	assert_eq(int(r["coins"]), 1, "Münzen wachsen nicht mit")

func test_live_system_keeps_by_itself_and_clears_each_leg() -> void:
	_install(Patch.LIVE_SYSTEM)
	run.pot.crystals[Pot.WARE_MONEY] = 30
	run.apply_round_start_charms()
	var r := run.open_pot_decision()
	assert_true(bool(r["auto"]), "keine Entscheidung")
	assert_false(run.pot_decision_pending)
	assert_almost_eq(run.pot.factor(), 1.5, 0.0001, "der Faktor steigt von selbst")
	assert_true(run.take_pot().is_empty())
	run.apply_round_start_charms()
	var won := _win_boss()
	assert_true(bool(won["decision"]["auto"]), "auch nach dem Boss nicht")
	var held := run.pot.crystals.duplicate()
	run.pot.coins = 2
	var coins := run.station_coins
	run.advance_round()
	assert_true(run.pot.is_empty(), "nach dem Boss beginnt er leer")
	assert_eq(run.station_coins, coins + 2, "seine Münzen gehen an die Station")
	assert_eq(run.last_leg_pot_coins, 2)
	assert_almost_eq(run.pot.factor(), 1.0, 0.0001)
	assert_eq(run.last_leg_pot_cleared, held)
	assert_gte(int(held[Pot.WARE_MONEY]), 30)

func test_cold_storage_takes_only_after_a_boss() -> void:
	_install(Patch.COLD_STORAGE)
	run.pot.crystals[Pot.WARE_MONEY] = 30
	run.pot.keeps = 2
	assert_true(bool(run.open_pot_decision()["auto"]), "normale Runde: stehen lassen")
	run.round_goal = 100
	run.round_points = 300
	var f := run.book_fumble(false)
	assert_eq(int(run.pot.crystals[Pot.WARE_MONEY]), 30, "Fumbles zerstören keine Kristalle")
	assert_almost_eq(float(f["factor"]), 1.0, 0.0001, "der Faktor fällt auf ×1")
	run.apply_round_start_charms()
	_win_boss()
	assert_true(run.pot_decision_pending, "nach dem Boss darf er genommen werden")
	assert_eq(run.pot_take_refusal(), "")
	assert_false(run.take_pot().is_empty())

# --- Fumble: Rollback, Undo, Fork ---

func test_rollback_restores_the_table_and_halves_the_pot() -> void:
	_fixed_pool(5)
	run.rig.add(Expansion.ROLLBACK)
	run.pot.crystals[Pot.WARE_MONEY] = 20
	run.pot.keeps = 4
	engine.begin_round()
	run.round_goal = 100000
	engine.throw()
	engine.take(engine.best_selection())
	var points := run.round_points
	engine.throw()
	var values := engine.values.duplicate()
	var faces := engine.faces.duplicate()
	var result := engine.throw(_s([0, 1]))
	assert_false(result["fumble"])
	assert_eq(result["reason"], "rollback")
	assert_eq(engine.values, values)
	assert_eq(engine.faces, faces)
	assert_eq(engine.selected.slice(0, 2), [true, true], "die gehaltenen Würfel bleiben gehalten")
	assert_true(engine.has_rolled, "die Hand läuft weiter")
	assert_eq(run.round_points, points, "die Punkte sind gerettet")
	assert_eq(int(run.pot.crystals[Pot.WARE_MONEY]), 10, "die Kristalle halbieren sich trotzdem")
	assert_eq(run.pot.keeps, 4, "der Faktor bleibt")
	assert_eq(run.farkle_count, 0, "kein Fumble")
	result = engine.throw(_s([0, 1]))
	assert_true(result["fumble"], "der zweite zählt ganz")
	assert_eq(run.farkle_count, 1)
	assert_eq(run.round_points, points - points / 2)

func test_manual_undo_costs_nothing_and_a_fumble_after_it_costs_everything() -> void:
	_fixed_pool(5)
	_install(Patch.UNDO)
	run.pot.crystals[Pot.WARE_MONEY] = 20
	run.pot.keeps = 4
	engine.begin_round()
	run.round_goal = 100000
	engine.throw()
	engine.take(engine.best_selection())
	engine.throw()
	var values := engine.values.duplicate()
	_safe_reroll([0])
	assert_false(engine.undo().is_empty())
	assert_eq(engine.values, values)
	assert_eq(run.pot.keeps, 4, "von Hand bleibt der Faktor")
	assert_eq(int(run.pot.crystals[Pot.WARE_MONEY]), 20)
	assert_true(engine.undo().is_empty(), "einmal je Hand")
	var result := engine.throw(_s([0]))
	assert_eq(result["reason"], "rollback", "der Rollback der Runde greift nach dem Undo")
	result = engine.throw(_s([0]))
	assert_true(result["fumble"])
	assert_eq(run.round_points, 0, "Undo: ein echter Fumble kostet alle Punkte")

func test_undo_takes_back_a_fumble_first() -> void:
	_fixed_pool(5)
	_install(Patch.UNDO)
	engine.begin_round()
	engine.throw()
	var result := engine.throw(_s([0]))
	assert_eq(result["reason"], "undo")
	assert_true(run.rig.rollback_ready(), "der Rollback der Runde bleibt übrig")

func test_fork_appends_the_block() -> void:
	_fixed_pool(5)
	_install(Patch.FORK)
	engine.begin_round()
	var blocks := engine.block_sizes.size()
	engine.throw()
	engine.throw(_s([0]))
	assert_eq(engine.block_sizes.size(), blocks + 1, "der Block kommt am Ende noch einmal")

func test_rollback_restores_the_hot_swap_credit() -> void:
	_fixed_pool(5)
	run.rig.add(Expansion.ROLLBACK)
	run.rig.add(Expansion.HOT_SWAP)
	engine.begin_round()
	engine.throw()
	_safe_reroll([0, 1])
	var carry: Dictionary = run.rig.carry.duplicate(true)
	assert_gt(float(carry["base"]), 0.0)
	var result := engine.throw(_s([0, 1]))
	assert_eq(result["reason"], "rollback")
	assert_eq(run.rig.carry, carry, "das Guthaben steht wie vor dem Neuwurf")

func test_round_end_income_is_booked_once() -> void:
	_fixed_pool(5)
	_install(Patch.STANDBY)
	engine.begin_round()
	for hand in 2:
		engine.throw()
		engine.take(engine.best_selection())
	var before := run.money
	var won := engine.finish_round()
	assert_true(won["won"])
	assert_eq(engine.last_rig_income.size(), 1)
	assert_eq(int(engine.last_rig_income[0]["money"]), 2 * 3, "Standby zahlt je ungeworfenem Block")
	assert_eq(engine.last_rig_income[0]["expansion"], Expansion.BOOTLOADER)
	assert_gte(run.money - before, 6)
	assert_true(run.round_end_rig_income(4).is_empty(), "einmal je Runde")

# --- Ein ganzer Lauf ---

func test_a_whole_run_of_five_bosses() -> void:
	seed(31)
	_fixed_pool(600)
	var rounds := 0
	var postpones := 0
	while not run.run_won() and rounds < 40:
		rounds += 1
		engine.begin_round()
		if engine.boss_pending:
			# Feste gerade Würfel: ungerade Parität wertet nichts, All-in verträgt keinen Bootloader.
			var clause := String(run.boss_offer["clause"])
			if postpones == 0 or clause == DealClause.TILTED_FLOOR \
					or (clause == DealClause.ALL_IN and run.rig.has(Expansion.BOOTLOADER)):
				postpones += 1
				assert_true(engine.postpone_boss())
			else:
				assert_true(engine.accept_boss())
		if run.call_pending():
			var keys: Array = DiceScoring.HAND_PRIORITY.slice(0, run.call_needed())
			assert_true(run.announce(keys))
		if run.monochrome_pending():
			run.choose_monochrome(DiceScoring.SIX_KIND)
		var guard := 0
		while not engine.round_over() and guard < 12:
			guard += 1
			if engine.throw().is_empty():
				break
			engine.take(engine.best_selection())
		var finished := engine.finish_round()
		assert_true(finished.get("won", false), "Runde %d geschafft" % run.round_number)
		if not finished.get("won", false):
			return
		if not run.expansion_offers.is_empty():
			assert_true(run.take_expansion(run.expansion_offers[0]))
		elif not run.firmware_offers.is_empty():
			var pick := 0
			for i in run.firmware_offers.size():
				if run.firmware_offers[i].id != Patch.ENSEMBLE:
					pick = i
					break
			var target := run.rig.get_expansion(run.firmware_offers[pick].expansion)
			assert_true(run.take_firmware(pick, 0 if target.is_full() else -1))
		if run.run_won():
			break
		if run.pot_decision_pending:
			assert_false((engine.take_pot() if run.pot.factor() >= 2.0 else engine.keep_pot()).is_empty())
		run.advance_round()
	assert_true(run.run_won(), "fünf Bosse geschafft")
	assert_eq(run.bosses_beaten, GameRun.BOSS_COUNT)
	assert_eq(run.rig.owned.size(), ExpansionRig.MAX_OWNED)
	var firmware := 0
	for e in run.rig.owned:
		if e.firmware() != null:
			firmware += 1
	assert_eq(firmware, 1, "Boss 4 brachte eine Firmware")
	assert_eq(rounds, 5 * GameRun.LEG_ROUNDS + 5 + postpones, "20 Runden, 5 Bosse und die Aufschübe")
