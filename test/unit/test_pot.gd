extends GutTest
## Der Topf (docs/plan_gems.md): Gems je Stückelung, Wert, Faktor, Einzahlung je Hand,
## Verschmelzen, Beute, Nehmen nach dem Boss. Zahlen aus den Konstanten.

var run: GameRun

func before_each() -> void:
	run = GameRun.new_run()
	run.money = 0
	run.energy = 0

func _rng(seed_value := 7) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng

func _open_take(seed_value := 7) -> void:
	run.pot_payout_pending = true
	run.pot_prizes = PotPrize.roll(run, run.pot.value_with(run.rig.take_bonus()), _rng(seed_value))

# --- Stückelung und Wert ---------------------------------------------------------------

func _gems(pairs: Dictionary) -> Dictionary:
	var out := Pot.empty_gems()
	for d: int in pairs:
		out[d] = int(pairs[d])
	return out

func test_the_ladder_is_two_five_ten_in_three_sizes() -> void:
	assert_eq(Pot.DENOMS, [1, 2, 5, 10, 20, 50, 100, 200, 500, 1000, 5000] as Array[int])
	assert_eq(Pot.SIZE_WEIGHTS, [94, 5, 1] as Array[int])
	assert_eq(int(Pot.COLOR_OF[2]), Pot.COLOR_SAPPHIRE)
	assert_eq(int(Pot.COLOR_OF[50]), Pot.COLOR_GOLD)
	assert_eq(int(Pot.COLOR_OF[1000]), Pot.COLOR_PINK)
	assert_eq(int(Pot.COLOR_OF[5000]), Pot.COLOR_PRISM)

func test_value_sums_the_denominations_and_total_counts_pieces() -> void:
	var pot := Pot.new()
	pot.gems = _gems({1: 4, 2: 2, 10: 1})
	assert_eq(pot.total(), 7)
	assert_eq(pot.value(), 4 + 4 + 10)
	assert_eq(pot.value_with(0.1), 19, "18 × 1,1 = 19,8 → 19")

# --- Einzahlung je Hand ------------------------------------------------------------------

func test_the_formula_hits_its_targets_before_roll_and_gain() -> void:
	assert_eq(roundi(Pot.hand_worth(2.5, 1.0)), 104, "10× Handanteil ≈ 104")
	assert_eq(roundi(Pot.hand_worth(2.5e49, 1.0)), 5000, "10^50× Handanteil = 5000")
	assert_almost_eq(Pot.hand_worth(0.25, 1.0), 30.103, 0.01, "der Handanteil selbst")
	assert_almost_eq(Pot.hand_worth(1.0, 1.0), 69.897, 0.01, "der ganze Blind in einer Hand")
	assert_eq(Pot.hand_value(2.5, 1.0, 1.0), 104)
	assert_eq(Pot.hand_value(2.5, 1.0, 2.0), 208, "der Gewinn vervielfacht")

func test_infinite_points_stay_finite() -> void:
	var worth := Pot.hand_worth(INF, 400.0)
	assert_false(is_inf(worth) or is_nan(worth))
	assert_almost_eq(worth, 30060.2, 1.0, "geklemmt auf 1e300")
	assert_eq(Pot.hand_worth(NAN, 400.0), 0.0)
	assert_eq(Pot.hand_value(INF, 400.0, 3.0), roundi(worth * 3.0))

func test_every_taken_hand_pays_at_least_the_floor() -> void:
	assert_eq(Pot.hand_value(0.0, 400.0, 1.0), Pot.GEM_MIN)
	assert_eq(Pot.hand_value(1.0, 400.0, 1.0), Pot.GEM_MIN)
	assert_eq(Pot.hand_value(-5.0, 400.0, 1.0), Pot.GEM_MIN)

func test_pay_hand_gems_books_the_value_with_roll_lever_and_weight() -> void:
	run.round_goal = 100
	run.round_gem_mult = 2
	for i in 30:
		var before := run.pot.value()
		var r := run.pay_hand_gems(1000.0, _rng(i))
		var v := int(r["hand"])
		var raw := Pot.hand_worth(1000.0, 100.0) * 2.0
		assert_between(v, roundi(raw * 0.9) - 1, roundi(raw * 1.1) + 1)
		assert_eq(int(r["value"]) + int(r["minted"]), v, "geprägt und eingezahlt ergeben die Hand")
		assert_eq(run.pot.value() - before, int(r["value"]), "der Rest ist gebucht")
		assert_eq(Pot.value_of(r["added"]), int(r["value"]), "die Stücke ergeben den Rest")
	assert_eq(run.round_gem_mult, 2, "Einzahlen ändert den Hebel nicht")

func test_the_boss_round_doubles_each_hand() -> void:
	run.round_goal = 100
	var normal := run.pay_hand_gems(1000.0, _rng(4))
	run.in_boss_round = true
	var boss := run.pay_hand_gems(1000.0, _rng(4))
	assert_almost_eq(float(boss["hand"]), float(normal["hand"]) * 2.0, 1.0)

func test_bars_no_longer_pay_into_the_pot() -> void:
	run.round_goal = 100
	assert_eq(run.pay_overcharge(0, 100), [1] as Array[int])
	assert_eq(run.pay_overcharge(0, 100).size(), 0, "schon gezählt")
	assert_eq(run.pay_overcharge(100, 160), [2] as Array[int], "Balken 2")
	assert_eq(run.pot.total(), 0, "Balken bringen keine Gems")
	run.apply_round_start_charms()
	assert_eq(run.bars_paid, 0, "neue Runde, neue Balken")

# --- Stückeln und Verschmelzen ------------------------------------------------------------

func test_split_sums_exactly_and_never_yields_the_prism() -> void:
	for i in 200:
		var rng := _rng(i)
		var value := rng.randi_range(1, 60000)
		var gems := Pot.split(value, rng)
		assert_eq(Pot.value_of(gems), value, "Summe exakt (%d)" % value)
		assert_eq(int(gems[5000]), 0, "kein 5000er aus einer Hand")

func test_split_respects_the_max_piece_rule() -> void:
	for value: int in [1, 4, 9, 104, 500, 5000, 30000]:
		var gems := Pot.split(value, _rng(value))
		var top := maxi(1, value / Pot.MAX_PIECE_SHARE)
		for d in Pot.DENOMS:
			if int(gems[d]) > 0:
				assert_lte(d, top, "%d: kein Stück über einem Fünftel" % value)

func test_a_hand_of_104_brings_dozens_of_mostly_small_pieces() -> void:
	var gems := Pot.split(104, _rng(3))
	assert_between(Pot.count_of(gems), 20, 70)
	assert_eq(int(gems[100]), 0)

func test_split_draws_the_sizes_94_5_1() -> void:
	var gems := Pot.split(2000000, _rng(5))
	var sizes := [0, 0, 0]
	for d in Pot.DENOMS:
		if d != 5000:
			sizes[int(Pot.SIZE_OF[d])] += int(gems[d])
	var n := float(sizes[0] + sizes[1] + sizes[2])
	assert_almost_eq(float(sizes[0]) / n, 0.94, 0.01)
	assert_almost_eq(float(sizes[1]) / n, 0.05, 0.01)
	assert_almost_eq(float(sizes[2]) / n, 0.01, 0.005)

func test_fuse_keeps_the_value_and_gets_under_the_cap() -> void:
	var pot := Pot.new()
	pot.gems = _gems({1: 30000, 2: 4000, 10: 500})
	var value := pot.value()
	assert_true(pot.fuse())
	assert_eq(pot.value(), value, "wertgleich")
	assert_lte(pot.total(), Pot.GEM_CAP)
	var small := Pot.new()
	small.gems = _gems({1: 50})
	assert_false(small.fuse(), "unter der Grenze tauscht nichts")
	assert_eq(int(small.gems[1]), 50)

func test_only_a_huge_pot_fuses_up_to_the_prism() -> void:
	var pot := Pot.new()
	pot.gems = _gems({1000: 30000})
	pot.fuse()
	assert_gt(int(pot.gems[5000]), 0)
	assert_eq(pot.value(), 30000000)
	assert_lte(pot.total(), Pot.GEM_CAP)

func test_deposit_value_fuses_over_the_cap() -> void:
	var pot := Pot.new()
	pot.gems = _gems({1: Pot.GEM_CAP})
	var r := pot.deposit_value(500, _rng(2))
	assert_true(bool(r["fused"]))
	assert_eq(pot.value(), Pot.GEM_CAP + 500)
	assert_lte(pot.total(), Pot.GEM_CAP)

func test_seeded_deposits_repeat() -> void:
	var a := Pot.new()
	var b := Pot.new()
	assert_eq(a.deposit_value(300, _rng(9)), b.deposit_value(300, _rng(9)))

func test_add_value_adds_new_pieces() -> void:
	var pot := Pot.new()
	var added := pot.add_value(30, _rng(4))
	assert_eq(pot.value(), 30)
	assert_eq(pot.gems, added)

# --- Zerspringen und Nehmen -------------------------------------------------------------

func test_shatter_keeps_the_rounded_down_rest_of_the_pieces() -> void:
	var pot := Pot.new()
	pot.gems = _gems({1: 5, 5: 1, 10: 1})
	var lost := pot.shatter(0.5, _rng(2))
	assert_eq(pot.total(), 3, "7 × 0,5 = 3,5 → 3 behalten")
	assert_eq(Pot.count_of(lost), 4)
	assert_eq(pot.value() + Pot.value_of(lost), 20)
	for d in Pot.DENOMS:
		assert_gte(int(pot.gems[d]), 0)

func test_shatter_draws_per_piece_not_per_denomination() -> void:
	var kept_big := 0
	for i in 200:
		var pot := Pot.new()
		pot.gems = _gems({1: 9, 100: 1})
		pot.shatter(0.5, _rng(i))
		kept_big += int(pot.gems[100])
	assert_between(kept_big, 60, 140, "ein großes Stück fällt oder bleibt")

func test_withdraw_takes_exactly_the_amount() -> void:
	var pot := Pot.new()
	pot.gems = _gems({1: 5, 2: 3, 10: 1})
	var r := pot.withdraw(15, _rng(1))
	assert_eq(Pot.value_of(r["taken"]) - Pot.value_of(r["change"]), 15, "gezahlt minus Wechselgeld")
	assert_eq(pot.value(), 6)
	assert_true(pot.withdraw(7).is_empty(), "nie mehr als liegt")
	assert_eq(pot.value(), 6, "nichts gebucht")

func test_withdraw_breaks_one_big_gem_when_nothing_small_lies() -> void:
	for amount in [1, 85, 565, 999]:
		var pot := Pot.new()
		pot.gems[1000] = 2
		var r := pot.withdraw(amount, _rng(amount))
		assert_eq(int((r["taken"] as Dictionary)[1000]), 1)
		assert_eq(Pot.value_of(r["change"]), 1000 - amount)
		assert_eq(pot.value(), 2000 - amount)
		assert_eq(int(pot.gems[1000]), 1)

func _piece(tier := Pack.RARITY_COMMON) -> Dictionary:
	return {"kind": PotPrize.ITEM_STAMP, "tier": tier, "pack": Pack.number_pack(_rng(), tier)}

func test_loot_shatters_by_count() -> void:
	var pot := Pot.new()
	for i in 4:
		pot.add_loot(_piece())
	assert_true(pot.shatter_loot(0, _rng()).is_empty(), "keines")
	assert_eq(pot.loot.size(), 4)
	var lost := pot.shatter_loot(3, _rng())
	assert_eq(lost.size(), 3)
	assert_eq(pot.loot.size(), 1)
	assert_false(pot.has_loot(lost[0]), "das gefallene liegt nicht mehr")
	assert_eq(pot.shatter_loot(5, _rng()).size(), 1, "liegen weniger, fallen alle")
	assert_true(pot.loot.is_empty())
	var first := 0
	for i in 200:
		var two := Pot.new()
		var a := _piece()
		two.add_loot(a)
		two.add_loot(_piece())
		two.shatter_loot(1, _rng(i))
		first += 0 if two.has_loot(a) else 1
	assert_between(first, 70, 130, "welches fällt, ist Zufall")

func test_take_loot_takes_exactly_this_piece() -> void:
	var pot := Pot.new()
	pot.add_loot(PotPrize.money_piece(0))
	var wanted := PotPrize.money_piece(0)
	pot.add_loot(wanted)
	assert_true(pot.take_loot(wanted))
	assert_eq(pot.loot.size(), 1)
	assert_false(pot.take_loot(wanted), "nur einmal")
	assert_eq(pot.loot.size(), 1)

func test_clear_keeps_the_loot_and_clear_loot_empties_it() -> void:
	var pot := Pot.new()
	pot.gems[1] = 5
	pot.add_loot(_piece())
	pot.clear()
	assert_eq(pot.loot.size(), 1, "das Leeren der Gems läßt die Beute liegen")
	assert_eq(pot.clear_loot().size(), 1)
	assert_true(pot.loot.is_empty())

# --- Nehmen im Lauf ---------------------------------------------------------------------

func _fill() -> void:
	run.pot.gems = _gems({1: 100, 2: 30, 10: 10})

func test_no_boss_win_no_take() -> void:
	_fill()
	assert_false(run.pot_payout_pending)
	assert_true(run.take_pot().is_empty())
	assert_eq(run.pot.value(), 260, "nichts gebucht")

## Der Boss räumt den Topf: der Rest verfällt ohne Gegenwert.
func test_the_rest_expires() -> void:
	run.pot.gems = _gems({100: 2, 5: 1, 2: 2})
	assert_eq(run.pot.value(), 209, "ein Gem unter dem gewöhnlichen Stück")
	_open_take()
	assert_true(run.pot_prizes.is_empty())
	var money := run.money
	var r := run.take_pot(_rng())
	assert_eq(run.pot.value(), 0)
	assert_eq(Pot.value_of(r["expired"]), 209)
	assert_eq(int(r["left"]), 209)
	assert_eq(int(r["spent"]), 0)
	assert_eq(run.money, money, "keine Kleingeld-Zeile")

func test_the_rest_of_a_purchase_expires_too() -> void:
	run.pot.gems = _gems({100: 7})
	_open_take()
	var r := run.take_pot(_rng())
	assert_eq(int(r["spent"]), 560)
	assert_eq(Pot.value_of(r["expired"]), 140)
	assert_true(run.pot.is_empty())

# --- Powerbank --------------------------------------------------------------------------

func test_a_powerbank_is_booked_before_the_energy() -> void:
	run.energy = run.energy_cap()
	var cap := run.energy_cap()
	run.pot.add_loot(PotPrize.energy_piece(Pack.RARITY_COMMON))
	run.pot.add_loot(PotPrize.powerbank_piece())
	run.pot_payout_pending = true
	var r := run.take_pot()
	assert_eq(run.energy_cap(), cap + GameRun.ENERGY_ROW)
	assert_eq(int(r["powerbanks"]), 1)
	var amount := mini(GameRun.ENERGY_ROW, int(PotPrize.ENERGY_AMOUNTS[Pack.RARITY_COMMON]))
	assert_eq(int(r["energy"]), amount, "die Energie paßt in die neue Reihe")

func test_a_powerbank_on_a_full_storage_pays_energy() -> void:
	run.storage_rows = GameRun.ENERGY_CAP_LIMIT / GameRun.ENERGY_ROW - GameRun.START_ENERGY_ROWS
	run.energy = 0
	run.pot.add_loot(PotPrize.powerbank_piece())
	run.pot_payout_pending = true
	var r := run.take_pot()
	assert_eq(run.energy_cap(), GameRun.ENERGY_CAP_LIMIT)
	assert_eq(int(r["powerbanks"]), 0)
	assert_eq(run.energy, int(PotPrize.ENERGY_AMOUNTS[Pack.RARITY_EPIC]))

func test_take_books_loot_and_prizes() -> void:
	run.pot.gems = _gems({1000: 1, 100: 3, 10: 3})
	var loot := _piece(Pack.RARITY_RARE)
	run.pot.add_loot(loot)
	_open_take()
	var prizes := run.pot_prizes.duplicate()
	assert_eq(prizes.size(), 3, "1330: 2 selten, 1 gewöhnlich")
	var r := run.take_pot()
	assert_false(r.is_empty())
	assert_false(run.pot_payout_pending)
	assert_true(run.pot_prizes.is_empty())
	assert_true(run.pot.loot.is_empty(), "die Beute ist genommen")
	assert_eq((r["loot"] as Array).size(), 1)
	assert_eq(int(r["value"]), 1330)
	assert_eq(int(r["left"]), 0)
	assert_eq(run.pot.value(), 0)
	assert_true(run.owned_packs.has(loot["pack"]), "das gezeigte Stück ist das gebuchte")
	for item: Dictionary in prizes:
		match String(item["kind"]):
			PotPrize.ITEM_STAMP, PotPrize.ITEM_SOUL:
				assert_true(run.owned_packs.has(item["pack"]))
	assert_true(run.take_pot().is_empty(), "nur einmal je Boss")

func _legendary_charm() -> Charm:
	return Charm.all().filter(func(c: Charm) -> bool: return c.rarity == Charm.RARITY_LEGENDARY)[0] as Charm

func test_take_grants_charms_into_free_projectors_else_money() -> void:
	var charm := _legendary_charm()
	run.pot_payout_pending = true
	run.pot_prizes.assign([{"kind": PotPrize.ITEM_CHARM, "tier": Pack.RARITY_LEGENDARY, "charm": charm}])
	run.pot.gems[1000] = 5
	run.pot.gems[500] = 1
	run.pot.gems[100] = 1
	var before := run.owned_charms.size()
	var r := run.take_pot()
	assert_eq(run.owned_charms.size(), before + 1, "der Charm steckt im Projektor")
	assert_eq((r["charms"] as Array), [charm.id])
	assert_eq(int(r["left"]), 0)
	while not run.charms_full():
		run.owned_charms.append(Charm.all()[run.owned_charms.size()])
	run.pot_payout_pending = true
	run.pot_prizes.assign([{"kind": PotPrize.ITEM_CHARM, "tier": Pack.RARITY_LEGENDARY, "charm": charm}])
	var money := run.money
	var full := run.take_pot()
	assert_true((full["charms"] as Array).is_empty())
	assert_eq(run.money - money, charm.price, "ohne Projektor zahlt der Ladenpreis")

func test_take_turns_chips_into_money_and_charges_the_storage() -> void:
	run.energy = run.energy_cap() - 1
	run.pot.add_loot(PotPrize.money_piece(Pack.RARITY_RARE))
	run.pot.add_loot(PotPrize.energy_piece(Pack.RARITY_RARE))
	run.pot_payout_pending = true
	run.pot_prizes.assign([PotPrize.money_piece(Pack.RARITY_COMMON)])
	run.pot.gems[100] = 3
	var money := run.money
	var r := run.take_pot()
	var paid := int(PotPrize.MONEY_AMOUNTS[Pack.RARITY_RARE]) + int(PotPrize.MONEY_AMOUNTS[Pack.RARITY_COMMON])
	assert_eq(run.money - money, paid)
	assert_eq(int(r["money"]), paid)
	assert_eq(int(r["energy"]), 1, "der Überlauf verfällt")
	assert_eq(run.energy, run.energy_cap())
	assert_true(run.pot.loot.is_empty())

func test_pot_modules_wait_in_the_pit_and_are_all_kept() -> void:
	var parts_in: Array[Dictionary] = []
	for i in 2:
		parts_in.append({"kind": PotPrize.ITEM_PART, "tier": 0, "part": ComboPart.pool(false)[i].instantiate()})
	run.pot_payout_pending = true
	run.pot_prizes.assign(parts_in)
	var r := run.take_pot()
	var parts: Array = r["parts"]
	assert_eq(parts.size(), 2)
	assert_eq(run.pending_parts.size(), parts.size())
	for part: ComboPart in parts:
		assert_true(run.pending_parts.has(part), "der Beleg nennt die wartenden Instanzen")
		assert_true(part.from_pot)
		assert_false(part.from_pack, "kein Paket: kein Verfall, kein Wurf")
	assert_eq(run.module_keeps, 0)
	assert_false(run.discard_pending_part(0), "Topf-Module werden nie verworfen")
	assert_false(run.install_loses_displaced(0))
	assert_true(run.install_pending_part_at(0, 0, run.first_free_socket(0)))
	assert_eq(run.pending_parts.size(), parts.size() - 1, "ein Einbau läßt die übrigen liegen")
	assert_false((parts[0] as ComboPart).from_pot)

## Volles Brett mit EINEM Relais: das erste Topf-Relais findet seinen Zwilling, das zweite zahlt.
func test_a_pot_module_takes_its_twin_on_a_full_board_or_pays() -> void:
	for row in ComboRows.ROWS:
		var sockets: Array = []
		for slot in run.socket_count(row):
			sockets.append(ComboPart.amplifier_tube())
		run.combo_parts[row] = sockets
	run.combo_parts[2][1] = ComboPart.relay()
	run.pot_payout_pending = true
	run.pot_prizes.assign([
		{"kind": PotPrize.ITEM_PART, "tier": 1, "part": ComboPart.relay()},
		{"kind": PotPrize.ITEM_PART, "tier": 1, "part": ComboPart.relay()}])
	var r := run.take_pot()
	assert_eq((r["parts"] as Array).size(), 1)
	assert_eq(int(r["money"]), ComboPart.relay().price)

func test_a_full_store_lets_stamps_wait() -> void:
	for i in GameRun.STORE_CAPACITY:
		run.grant_pack(Pack.number_pack(_rng(i)))
	run.pot_payout_pending = true
	run.pot_prizes.assign([_piece()])
	run.pot.gems[100] = 3
	var r := run.take_pot()
	assert_false(r.is_empty(), "ein volles Lager sperrt nichts")
	assert_eq(run.owned_packs.size(), GameRun.STORE_CAPACITY)
	assert_eq(run.store_waiting.size(), 1)

func test_a_cleared_round_pays_its_income_once() -> void:
	_fill()
	var r := run.round_cleared_income()
	assert_eq(int(r["money"]), 0)
	assert_eq(run.money, 0, "nichts genommen")
	assert_eq(run.pot.value(), 260, "der Topf bleibt, wie er ist")
	assert_true(run.round_cleared_income().is_empty(), "einmal je Runde")
	run.advance_round()
	assert_eq(run.round_number, 2)
	run.apply_round_start_charms()
	assert_false(run.round_cleared_income().is_empty(), "die nächste Runde zahlt wieder")

func test_the_boss_round_pays_no_round_income() -> void:
	run.in_boss_round = true
	assert_true(run.round_cleared_income().is_empty())

func test_an_untaken_pot_is_taken_before_the_next_round() -> void:
	run.pot.gems[100] = 10
	run.pot.add_loot(_piece())
	run.in_boss_round = true
	run.boss_paid = false
	run.grant_boss_reward(_rng())
	assert_true(run.pot_payout_pending)
	run.advance_round()
	assert_false(run.pot_payout_pending)
	assert_true(run.pot.loot.is_empty(), "nichts verfällt")
	assert_false(run.owned_packs.is_empty())

func test_the_boss_win_deposits_and_rolls_the_prizes() -> void:
	run.in_boss_round = true
	run.boss_paid = false
	run.postponed = 1
	run.pot.gems[100] = 6
	var reward := run.grant_boss_reward(_rng())
	var receipt: Dictionary = reward["receipt"]
	assert_eq(int(receipt["value"]), GameRun.BOSS_POT_GEMS, "genau, ohne Zufall, Aufschübe heben nichts")
	assert_true(run.pot_payout_pending)
	assert_eq(PotPrize.signature(run.pot_prizes).size(), PotPrize.counts(run.pot.value()).reduce(
		func(a: int, b: int) -> int: return a + b, 0))
	assert_eq((reward["prizes"] as Array).size(), run.pot_prizes.size(), "das gezeigte Stück ist das gebuchte")
	assert_false(reward.has("soul_card"), "der Boss gibt keine Essenz mehr")
	assert_true(run.owned_packs.is_empty())

func test_the_pot_state() -> void:
	run.round_goal = 100
	run.round_gem_mult = 4
	run.pot.gems = _gems({1: 3, 5: 1, 10: 1})
	var state := run.pot_state()
	assert_false(state.has("next_range"), "keine Spanne der nächsten Einzahlung")
	assert_false(state.has("factor"), "kein Faktor mehr")
	assert_eq(int(state["gem_mult"]), 4, "der Hebel der Runde")
	assert_eq(int(state["total"]), 5)
	assert_eq(int(state["value"]), 18)
	assert_eq(int(state["gems"][5]), 1)
	assert_eq(int(state["boss_gems"]), GameRun.BOSS_POT_GEMS)
	assert_true((state["prizes"] as Array).is_empty())
	assert_true((state["loot"] as Array).is_empty())
	assert_eq(state["counts"], [0, 0, 0, 0] as Array[int], "18 Gems kaufen nichts")
	assert_false(state.has("pieces"))
	assert_false(state.has("prices"))
	assert_eq(int(state["missing"]), 100)
	assert_false(bool(state["payout"]))
	assert_eq(String(state["locked"]), "")
	assert_eq(int(state["fumbles"]), 0)
	assert_eq(state["next_fumble"], run.next_fumble_cost())
	assert_eq(state["next_gap"], {"tier": Pack.RARITY_COMMON, "gems": 192})

func test_a_fumble_takes_a_fifth_of_the_gems() -> void:
	run.pot.gems[1] = 10
	var r := run.book_fumble(false)
	assert_eq(int(run.pot.gems[1]), 8)
	assert_eq(int((r["pot_lost"] as Dictionary)[1]), 2)
	assert_true((r["loot_lost"] as Array).is_empty())

func test_the_boss_deposit_is_exact_and_only_the_increment_raises_it() -> void:
	run.postponed = 2
	assert_eq(run.boss_pot_value(), GameRun.BOSS_POT_GEMS, "Aufschübe heben ihn nicht")
	run.rig.add(Expansion.BACKUP)
	run.rig.install(Patch.make(Patch.INCREMENT, Patch.Rarity.RARE))
	assert_eq(run.boss_pot_value(), roundi(GameRun.BOSS_POT_GEMS * (1.0 + run.pot_deposit_bonus())))
