extends GutTest
## Der Topf (docs/plan_gems.md): Gems je Stückelung, Wert, Faktor, Einzahlung je Hand,
## Verschmelzen, Nehmen als Bündel nach dem Boss. Zahlen aus den Konstanten.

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
	run.pot_offers = PotBundle.roll(run, Pot.take_budget(run.pot.value_with(run.rig.take_bonus())), _rng(seed_value))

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

func test_the_formula_hits_its_targets_before_roll_and_factor() -> void:
	assert_eq(roundi(Pot.hand_worth(10.0, 1.0)), 104, "10× Blind ≈ 104")
	assert_eq(roundi(Pot.hand_worth(1e50, 1.0)), 5000, "10^50× Blind = 5000")
	assert_almost_eq(Pot.hand_worth(1.0, 1.0), 30.103, 0.01, "der Blind selbst")
	assert_eq(Pot.hand_value(10.0, 1.0, 1.0), 104)
	assert_eq(Pot.hand_value(10.0, 1.0, 2.0), 208, "Faktor vervielfacht")

func test_infinite_points_stay_finite() -> void:
	var worth := Pot.hand_worth(INF, 400.0)
	assert_false(is_inf(worth) or is_nan(worth))
	assert_almost_eq(worth, 30000.0, 1.0, "geklemmt auf 1e300")
	assert_eq(Pot.hand_worth(NAN, 400.0), 0.0)
	assert_eq(Pot.hand_value(INF, 400.0, 3.0), roundi(worth * 3.0))

func test_every_taken_hand_pays_at_least_the_floor() -> void:
	assert_eq(Pot.hand_value(0.0, 400.0, 1.0), Pot.GEM_MIN)
	assert_eq(Pot.hand_value(1.0, 400.0, 1.0), Pot.GEM_MIN)
	assert_eq(Pot.hand_value(-5.0, 400.0, 1.0), Pot.GEM_MIN)

func test_pay_hand_gems_books_the_value_with_roll_factor_and_weight() -> void:
	run.round_goal = 100
	run.pot.keeps = 2
	for i in 30:
		var before := run.pot.value()
		var r := run.pay_hand_gems(1000.0, _rng(i))
		var v := int(r["value"])
		var raw := Pot.hand_worth(1000.0, 100.0) * 2.0
		assert_between(v, roundi(raw * 0.9) - 1, roundi(raw * 1.1) + 1)
		assert_eq(run.pot.value() - before, v, "der Wert ist gebucht")
		assert_eq(Pot.value_of(r["added"]), v, "die Stücke ergeben den Wert")
	assert_eq(run.pot.keeps, 2, "Einzahlen ändert den Faktor nicht")

func test_the_boss_round_doubles_each_hand() -> void:
	run.round_goal = 100
	var normal := run.pay_hand_gems(1000.0, _rng(4))
	run.in_boss_round = true
	var boss := run.pay_hand_gems(1000.0, _rng(4))
	assert_almost_eq(float(boss["value"]), float(normal["value"]) * 2.0, 1.0)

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

# --- Faktor -----------------------------------------------------------------------------

func test_the_factor_climbs_by_half_up_to_three() -> void:
	var pot := Pot.new()
	assert_almost_eq(pot.factor(), 1.0, 0.0001)
	for i in 10:
		pot.keep()
	assert_eq(pot.keeps, Pot.MAX_KEEPS)
	assert_almost_eq(pot.factor(), 3.0, 0.0001)
	pot.lower(2)
	assert_almost_eq(pot.factor(), 2.0, 0.0001)
	pot.lower(9)
	assert_almost_eq(pot.factor(), 1.0, 0.0001, "nie unter ×1")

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

func test_take_spends_value_and_splits_the_rest_anew() -> void:
	var pot := Pot.new()
	pot.keeps = 3
	pot.gems = _gems({1: 5, 2: 3, 10: 1})
	var r := pot.take(15, 0.0, _rng(1))
	assert_eq(int(r["value"]), 21)
	assert_eq(int(r["left"]), 6)
	assert_eq(pot.value(), 6, "der Rest liegt neu gestückelt im Topf")
	assert_eq(int(pot.gems[5000]), 0)
	assert_eq(pot.keeps, 0, "der Faktor fällt auf ×1")

func test_take_counts_the_bonus() -> void:
	var pot := Pot.new()
	pot.gems[1] = 20
	var r := pot.take(21, 0.1)
	assert_eq(int(r["value"]), 22, "Snapshot hebt den Wert")
	assert_eq(int(r["left"]), 1)

func test_take_budget_follows_the_square_root_and_never_exceeds_the_value() -> void:
	assert_eq(Pot.take_budget(0), 0)
	assert_eq(Pot.take_budget(30), 30, "kleine Töpfe nie mehr als ihr Wert")
	assert_eq(Pot.take_budget(1000) / PotBundle.POINTS_PER_DOLLAR, 20)
	assert_eq(Pot.take_budget(10000) / PotBundle.POINTS_PER_DOLLAR, 63)
	assert_eq(Pot.take_budget(100000) / PotBundle.POINTS_PER_DOLLAR, 200)
	var last := 0
	for worth: int in [100, 1000, 5000, 100000, 10000000]:
		var budget := Pot.take_budget(worth)
		assert_gt(budget, last, "mehr Wert kauft immer mehr")
		last = budget

func test_take_spends_the_budget_and_empties_the_rest() -> void:
	var pot := Pot.new()
	pot.gems[1000] = 10
	var budget := Pot.take_budget(10000)
	var r := pot.take(budget - 7, 0.0, _rng(2))
	assert_eq(int(r["value"]), 10000)
	assert_eq(int(r["budget"]), budget)
	assert_eq(int(r["left"]), 7, "nur der Rest des Budgets bleibt")
	assert_eq(pot.value(), 7)

# --- Nehmen im Lauf ---------------------------------------------------------------------

func _fill() -> void:
	run.pot.gems = _gems({1: 100, 2: 30, 10: 10})

func test_no_boss_win_no_take() -> void:
	_fill()
	assert_false(run.pot_payout_pending)
	assert_true(run.take_pot().is_empty())
	assert_eq(run.pot.value(), 260, "nichts gebucht")

func test_an_invalid_index_books_nothing() -> void:
	_fill()
	_open_take()
	assert_true(run.take_pot(-1).is_empty())
	assert_true(run.take_pot(run.pot_offers.size()).is_empty())
	assert_true(run.pot_payout_pending, "die Wahl bleibt offen")
	assert_eq(run.pot.value(), 260)
	assert_eq(run.money, 0)

func test_take_books_the_cash_bundle() -> void:
	_fill()
	run.pot.keeps = 2
	_open_take()
	var bundle: Dictionary = run.pot_offers[0]
	assert_eq(String(bundle["id"]), PotBundle.CASH)
	var r := run.take_pot(0)
	assert_false(r.is_empty())
	assert_false(run.pot_payout_pending)
	assert_true(run.pot_offers.is_empty())
	assert_eq(int(r["value"]), 260)
	assert_eq(run.money * PotBundle.POINTS_PER_DOLLAR + run.energy * PotBundle.ENERGY_POINTS, int(bundle["spent"]))
	assert_eq(run.pot.value(), Pot.take_budget(260) - int(bundle["spent"]), "nur der Rest des Budgets bleibt")
	assert_eq(int(r["left"]), run.pot.value())
	assert_almost_eq(float(r["factor_before"]), 2.0, 0.0001)
	assert_almost_eq(run.pot.factor(), 1.0, 0.0001)
	assert_true(run.take_pot().is_empty(), "nur einmal je Boss")

func test_take_grants_the_jackpot_charms_into_free_projectors() -> void:
	run.pot.gems = _gems({1000: 3})
	_open_take()
	var charm := Charm.all().filter(func(c: Charm) -> bool: return c.rarity == Charm.RARITY_LEGENDARY)[0] as Charm
	var points := PotBundle.charm_points(charm)
	run.pot_offers = [PotBundle._bundle(PotBundle.JACKPOT, [{"kind": PotBundle.ITEM_CHARM, "charm": charm}] as Array[Dictionary])]
	var before := run.owned_charms.size()
	var r := run.take_pot(0)
	assert_eq(run.owned_charms.size(), before + 1, "der Charm steckt im Projektor")
	assert_eq((r["charms"] as Array), [charm.id])
	assert_eq(int(r["left"]), Pot.take_budget(3000) - points)

func test_take_books_the_goods_bundle() -> void:
	_fill()
	_open_take()
	var bundle: Dictionary = run.pot_offers[1]
	assert_eq(String(bundle["id"]), PotBundle.GOODS)
	var packs := 0
	var parts := 0
	for item: Dictionary in bundle["items"]:
		packs += 1 if String(item["kind"]) == PotBundle.ITEM_STAMP else 0
		parts += 1 if String(item["kind"]) == PotBundle.ITEM_PART else 0
	var r := run.take_pot(1)
	assert_eq(run.owned_packs.size(), packs, "das gezeigte Stück ist das gebuchte")
	assert_eq(run.pending_parts.size(), parts)
	assert_eq((r["uids"] as Array).size(), packs)
	for item: Dictionary in bundle["items"]:
		if String(item["kind"]) == PotBundle.ITEM_STAMP:
			assert_true(run.owned_packs.has(item["pack"]))

func test_pot_modules_wait_in_the_pit_and_are_all_kept() -> void:
	run.pot.gems = _gems({1: 600, 2: 300, 10: 300, 100: 6})
	_open_take(3)
	var r := run.take_pot(1)
	var parts: Array = r["parts"]
	assert_gt(parts.size(), 0)
	assert_eq(run.pending_parts.size(), parts.size())
	for part: ComboPart in parts:
		assert_true(run.pending_parts.has(part), "der Beleg nennt die wartenden Instanzen")
		assert_true(part.from_pot)
		assert_false(part.from_pack, "kein Paket: kein Verfall, kein Wurf")
	assert_eq(run.module_keeps, 0)
	assert_false(run.discard_pending_part(0), "Topf-Module werden nie verworfen")
	assert_false(run.install_loses_displaced(0))
	assert_lte(run.pending_parts.size(), run.free_socket_count(), "nie mehr als freie Steckplätze")
	var key: String = DiceScoring.HAND_PRIORITY[0]
	assert_true(run.install_pending_part_at(0, key, run.first_free_socket(key)))
	assert_eq(run.pending_parts.size(), parts.size() - 1, "ein Einbau läßt die übrigen liegen")
	assert_false((parts[0] as ComboPart).from_pot)

func test_a_full_store_lets_stamps_wait() -> void:
	_fill()
	for i in GameRun.STORE_CAPACITY:
		run.grant_pack(Pack.number_pack(_rng(i)))
	_open_take()
	var r := run.take_pot(1)
	assert_false(r.is_empty(), "ein volles Lager sperrt nichts")
	assert_eq(run.owned_packs.size(), GameRun.STORE_CAPACITY)
	assert_false(run.store_waiting.is_empty())

func test_a_cleared_round_raises_the_factor_once() -> void:
	_fill()
	var r := run.raise_pot()
	assert_almost_eq(float(r["factor_before"]), 1.0, 0.0001)
	assert_almost_eq(float(r["factor"]), 1.5, 0.0001)
	assert_eq(int(r["money"]), 0)
	assert_eq(run.money, 0, "nichts genommen")
	assert_true(run.raise_pot().is_empty(), "einmal je Runde")
	run.advance_round()
	assert_eq(run.round_number, 2)
	run.apply_round_start_charms()
	assert_almost_eq(float(run.raise_pot()["factor"]), 2.0, 0.0001)

func test_the_factor_stops_at_three() -> void:
	for i in Pot.MAX_KEEPS + 2:
		run.apply_round_start_charms()
		run.raise_pot()
	assert_almost_eq(run.pot.factor(), 3.0, 0.0001)

func test_the_boss_round_does_not_raise_the_factor() -> void:
	run.in_boss_round = true
	assert_true(run.raise_pot().is_empty())
	assert_almost_eq(run.pot.factor(), 1.0, 0.0001)

func test_an_untaken_pot_is_taken_as_cash_before_the_next_round() -> void:
	_fill()
	run.in_boss_round = true
	run.boss_paid = false
	run.grant_boss_reward(_rng())
	assert_true(run.pot_payout_pending)
	run.advance_round()
	assert_false(run.pot_payout_pending)
	assert_gt(run.money, 0, "nichts verfällt")
	assert_true(run.owned_packs.is_empty(), "die Kasse bringt keine Ware")

func test_energy_over_the_cap_becomes_money() -> void:
	run.energy = run.energy_cap() - 1
	run.pot_payout_pending = true
	run.pot_offers.assign([{"id": PotBundle.CASH, "name": "Kasse",
		"items": [{"kind": PotBundle.ITEM_ENERGY, "amount": 3}], "spent": 72}])
	run.pot.gems[1] = 72
	var r := run.take_pot()
	assert_eq(run.energy, run.energy_cap())
	assert_eq(int(r["energy_money"]), 2 * GameRun.POT_ENERGY_MONEY)
	assert_eq(run.money, 2 * GameRun.POT_ENERGY_MONEY)

func test_the_boss_win_deposits_and_rolls_the_bundles() -> void:
	run.in_boss_round = true
	run.boss_paid = false
	run.postponed = 1
	var reward := run.grant_boss_reward(_rng())
	var receipt: Dictionary = reward["receipt"]
	assert_eq(int(receipt["value"]), GameRun.BOSS_POT_GEMS + GameRun.BOSS_POT_GEMS_STEP, "genau, ohne Zufall")
	assert_eq(run.pot.value(), int(receipt["value"]))
	assert_true(run.pot_payout_pending)
	assert_false(run.pot_offers.is_empty())
	assert_eq(String(run.pot_offers[0]["id"]), PotBundle.CASH)
	assert_false(reward.has("soul_card"), "der Boss gibt keine Seele mehr")
	assert_true(run.owned_packs.is_empty())

func test_the_pot_state() -> void:
	run.round_goal = 100
	run.pot.keeps = 1
	run.pot.gems = _gems({1: 3, 5: 1, 10: 1})
	var state := run.pot_state()
	assert_false(state.has("next_range"), "keine Spanne der nächsten Einzahlung")
	assert_almost_eq(float(state["factor"]), 1.5, 0.0001)
	assert_eq(int(state["total"]), 5)
	assert_eq(int(state["value"]), 18)
	assert_eq(int(state["gems"][5]), 1)
	assert_eq(int(state["boss_gems"]), roundi(GameRun.BOSS_POT_GEMS * 1.5))
	assert_true((state["offers"] as Array).is_empty())
	assert_false(state.has("pieces"))
	assert_false(state.has("prices"))
	assert_eq(int(state["missing"]), 100)
	assert_false(bool(state["payout"]))
	assert_eq(String(state["locked"]), "")

func test_a_fumble_halves_the_gems() -> void:
	run.pot.gems[1] = 10
	run.pot.keeps = 2
	var r := run.book_fumble(false)
	assert_eq(int(run.pot.gems[1]), 5)
	assert_eq(int((r["pot_lost"] as Dictionary)[1]), 5)

func test_the_boss_deposit_is_exact_and_grows_per_delay() -> void:
	run.pot.keeps = 2
	run.postponed = 2
	assert_eq(run.boss_pot_value(), roundi((GameRun.BOSS_POT_GEMS + 2 * GameRun.BOSS_POT_GEMS_STEP) * 2.0))
	assert_eq(run.boss_pot_value(0), roundi(GameRun.BOSS_POT_GEMS * 2.0))
