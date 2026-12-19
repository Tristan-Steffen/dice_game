extends GutTest
## Der Topf (docs/plan_topf_buendel.md): Kristalle je Stufe, Wert, Faktor, Einzahlung je
## Balken, Nehmen als Bündel nach dem Boss. Zahlen aus den Konstanten.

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
	run.pot_offers = PotBundle.roll(run, run.pot.value_with(run.rig.take_bonus()), _rng(seed_value))

# --- Stufen und Wert --------------------------------------------------------------------

func test_three_tiers_with_values_and_chances() -> void:
	assert_eq(Pot.TIERS.size(), 3)
	assert_eq(int(Pot.VALUE[Pot.TIER_PLAIN]), 1)
	assert_eq(int(Pot.VALUE[Pot.TIER_RARE]), 3)
	assert_eq(int(Pot.VALUE[Pot.TIER_JACKPOT]), 10)
	var total := 0
	for tier in Pot.TIERS:
		total += int(Pot.DRAW_CHANCE[tier])
	assert_eq(total, 100)

func test_each_crystal_draws_its_tier_by_the_weights() -> void:
	var rng := _rng(3)
	var seen := {}
	var n := 20000
	for i in n:
		var tier := Pot.draw_tier(rng)
		seen[tier] = int(seen.get(tier, 0)) + 1
	for tier in Pot.TIERS:
		assert_almost_eq(float(seen.get(tier, 0)) / float(n), float(Pot.DRAW_CHANCE[tier]) / 100.0, 0.01, tier)

func test_value_sums_the_tiers_and_total_counts_crystals() -> void:
	var pot := Pot.new()
	pot.crystals = {Pot.TIER_PLAIN: 4, Pot.TIER_RARE: 2, Pot.TIER_JACKPOT: 1}
	assert_eq(pot.total(), 7)
	assert_eq(pot.value(), 4 + 6 + 10)
	assert_eq(pot.value_with(0.1), 22, "20 × 1,1")
	assert_eq(pot.value_with(0.15), 23, "abgerundet")

# --- Einzahlen --------------------------------------------------------------------------

func test_a_deposit_is_roll_times_number_times_factor_rounded_up() -> void:
	var pot := Pot.new()
	for i in 60:
		var before := pot.total()
		var r := pot.deposit(3, 1.5, 0.0, _rng(i))
		var roll := int(r["roll"])
		assert_between(roll, Pot.ROLL_MIN, Pot.ROLL_MAX)
		assert_eq(int(r["amount"]), ceili(roll * 3 * 1.5 - 0.000001))
		var added := 0
		for tier in Pot.TIERS:
			added += int(r["added"][tier])
		assert_eq(added, int(r["amount"]), "jeder Kristall hat eine Stufe")
		assert_eq(pot.total() - before, int(r["amount"]))

func test_the_rule_example_fifth_bar_at_two_and_a_half() -> void:
	assert_eq(Pot.amount_for(5, 5, 2.5, 0.0), 63, "5 × 5 × 2,5 = 62,5 → 63")
	assert_eq(Pot.range_for(5, 2.5), Vector2i(25, 63))
	assert_eq(Pot.range_for(1, 1.0), Vector2i(Pot.ROLL_MIN, Pot.ROLL_MAX))

func test_a_bonus_adds_crystals() -> void:
	assert_eq(Pot.amount_for(4, 2, 1.0, 0.1), 9, "8 × 1,1 = 8,8 → 9")

func test_seeded_deposits_repeat() -> void:
	var a := Pot.new()
	var b := Pot.new()
	assert_eq(a.deposit(4, 2.0, 0.0, _rng(9)), b.deposit(4, 2.0, 0.0, _rng(9)))

func test_add_drawn_adds_new_crystals() -> void:
	var pot := Pot.new()
	var added := pot.add_drawn(30, _rng(4))
	assert_eq(Pot.empty_crystals().size(), added.size())
	assert_eq(pot.total(), 30)
	assert_eq(pot.crystals, added)

func test_each_bar_pays_once_per_round() -> void:
	run.round_goal = 100
	assert_eq(run.pay_overcharge(0, 100).size(), 1)
	assert_eq(run.pay_overcharge(0, 100).size(), 0, "schon gezahlt")
	assert_eq(run.pay_overcharge(100, 160).size(), 1, "Balken 2")
	run.apply_round_start_charms()
	assert_eq(run.bars_paid, 0, "neue Runde, neue Balken")

func test_bars_pay_with_their_number_and_the_factor() -> void:
	run.round_goal = 100
	run.pot.keeps = 2
	var receipts := run.pay_overcharge(0, run.cumulative_threshold(3), _rng())
	assert_eq(receipts.size(), 3)
	for i in receipts.size():
		var r: Dictionary = receipts[i]
		assert_eq(int(r["number"]), i + 1)
		assert_eq(int(r["amount"]), Pot.amount_for(int(r["roll"]), i + 1, 2.0, 0.0))
	assert_eq(run.pot.keeps, 2, "Einzahlen ändert den Faktor nicht")

func test_the_boss_round_pays_double_above_its_goal() -> void:
	run.round_goal = 100
	run.in_boss_round = true
	assert_true(run.pay_overcharge(0, run.cumulative_threshold(1), _rng()).is_empty(), "das Ziel zahlt erst beim Sieg")
	var receipts := run.pay_overcharge(run.cumulative_threshold(1), run.cumulative_threshold(3), _rng())
	assert_eq(receipts.size(), 2)
	for i in receipts.size():
		var r: Dictionary = receipts[i]
		assert_eq(int(r["number"]), i + 2)
		assert_eq(int(r["amount"]), Pot.amount_for(int(r["roll"]), i + 2, 2.0, 0.0), "doppelt")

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

func test_shatter_keeps_the_rounded_down_rest_over_all_tiers() -> void:
	var pot := Pot.new()
	pot.crystals = {Pot.TIER_PLAIN: 5, Pot.TIER_RARE: 1, Pot.TIER_JACKPOT: 1}
	var lost := pot.shatter(0.5, _rng(2))
	assert_eq(pot.total(), 3, "7 × 0,5 = 3,5 → 3 behalten")
	var gone := 0
	for tier in Pot.TIERS:
		gone += int(lost[tier])
		assert_gte(int(pot.crystals[tier]), 0)
	assert_eq(gone, 4)

func test_shatter_draws_per_crystal_not_per_tier() -> void:
	var kept_jackpot := 0
	for i in 200:
		var pot := Pot.new()
		pot.crystals = {Pot.TIER_PLAIN: 9, Pot.TIER_RARE: 0, Pot.TIER_JACKPOT: 1}
		pot.shatter(0.5, _rng(i))
		kept_jackpot += int(pot.crystals[Pot.TIER_JACKPOT])
	assert_between(kept_jackpot, 60, 140, "ein Hauptgewinn fällt oder bleibt")

func test_take_spends_value_and_leaves_plain_crystals() -> void:
	var pot := Pot.new()
	pot.keeps = 3
	pot.crystals = {Pot.TIER_PLAIN: 5, Pot.TIER_RARE: 2, Pot.TIER_JACKPOT: 1}
	var r := pot.take(19)
	assert_eq(int(r["value"]), 21)
	assert_eq(int(r["left"]), 2)
	assert_eq(pot.crystals, {Pot.TIER_PLAIN: 2, Pot.TIER_RARE: 0, Pot.TIER_JACKPOT: 0}, "der Rest als einfache Kristalle")
	assert_eq(pot.keeps, 0, "der Faktor fällt auf ×1")

func test_take_counts_the_bonus() -> void:
	var pot := Pot.new()
	pot.crystals[Pot.TIER_PLAIN] = 20
	var r := pot.take(21, 0.1)
	assert_eq(int(r["value"]), 22, "Snapshot hebt den Wert")
	assert_eq(int(r["left"]), 1)

# --- Nehmen im Lauf ---------------------------------------------------------------------

func _fill() -> void:
	run.pot.crystals = {Pot.TIER_PLAIN: 40, Pot.TIER_RARE: 5, Pot.TIER_JACKPOT: 1}

func test_no_boss_win_no_take() -> void:
	_fill()
	assert_false(run.pot_payout_pending)
	assert_true(run.take_pot().is_empty())
	assert_eq(run.pot.value(), 65, "nichts gebucht")

func test_an_invalid_index_books_nothing() -> void:
	_fill()
	_open_take()
	assert_true(run.take_pot(-1).is_empty())
	assert_true(run.take_pot(run.pot_offers.size()).is_empty())
	assert_true(run.pot_payout_pending, "die Wahl bleibt offen")
	assert_eq(run.pot.value(), 65)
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
	assert_eq(int(r["value"]), 65)
	assert_eq(run.money * PotBundle.POINTS_PER_DOLLAR + run.energy * PotBundle.ENERGY_POINTS, int(bundle["spent"]))
	assert_eq(run.pot.value(), 65 - int(bundle["spent"]))
	assert_eq(int(r["left"]), run.pot.value())
	assert_almost_eq(float(r["factor_before"]), 2.0, 0.0001)
	assert_almost_eq(run.pot.factor(), 1.0, 0.0001)
	assert_true(run.take_pot().is_empty(), "nur einmal je Boss")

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
	run.pot.crystals = {Pot.TIER_PLAIN: 200, Pot.TIER_RARE: 20, Pot.TIER_JACKPOT: 5}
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
		"items": [{"kind": PotBundle.ITEM_ENERGY, "amount": 3}], "spent": 18}])
	run.pot.crystals[Pot.TIER_PLAIN] = 18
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
	assert_eq(int(receipt["number"]), GameRun.BOSS_POT_NUMBER + 1)
	assert_eq(run.pot.total(), int(receipt["amount"]))
	assert_true(run.pot_payout_pending)
	assert_false(run.pot_offers.is_empty())
	assert_eq(String(run.pot_offers[0]["id"]), PotBundle.CASH)
	assert_false(reward.has("soul_card"), "der Boss gibt keine Seele mehr")
	assert_true(run.owned_packs.is_empty())

func test_the_pot_state() -> void:
	run.round_goal = 100
	run.pot.keeps = 1
	run.pot.crystals = {Pot.TIER_PLAIN: 3, Pot.TIER_RARE: 1, Pot.TIER_JACKPOT: 1}
	var state := run.pot_state()
	assert_eq(int(state["next_number"]), 1)
	assert_eq(state["next_range"], Pot.range_for(1, 1.5))
	assert_almost_eq(float(state["factor"]), 1.5, 0.0001)
	assert_eq(int(state["total"]), 5)
	assert_eq(int(state["value"]), 16)
	assert_eq(int(state["crystals"][Pot.TIER_RARE]), 1)
	assert_true((state["offers"] as Array).is_empty())
	assert_false(state.has("pieces"))
	assert_false(state.has("prices"))
	assert_eq(int(state["missing"]), 100)
	assert_false(bool(state["payout"]))
	assert_eq(String(state["locked"]), "")

func test_a_fumble_halves_crystals() -> void:
	run.pot.crystals[Pot.TIER_PLAIN] = 10
	run.pot.keeps = 2
	var r := run.book_fumble(false)
	assert_eq(int(run.pot.crystals[Pot.TIER_PLAIN]), 5)
	assert_eq(int((r["pot_lost"] as Dictionary)[Pot.TIER_PLAIN]), 5)
