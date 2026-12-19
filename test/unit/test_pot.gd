extends GutTest
## Der Topf (docs/plan_topf_kristalle.md): gemischte Kristalle, Faktor, Einzahlung je
## Balken, Entscheidung am Rundenende. Zahlen aus den Konstanten.

var run: GameRun

func before_each() -> void:
	run = GameRun.new_run()
	run.money = 0
	run.energy = 0

func _rng(seed_value := 7) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng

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
		for ware in Pot.WARES:
			added += int(r["added"][ware])
		assert_eq(added, int(r["amount"]), "jeder Kristall ist eine Sorte")
		assert_eq(pot.total() - before, int(r["amount"]))
		assert_false(r.has("coins"), "es gibt keine Münzen")

func test_the_rule_example_fifth_bar_at_two_and_a_half() -> void:
	assert_eq(Pot.amount_for(5, 5, 2.5, 0.0), 63, "5 × 5 × 2,5 = 62,5 → 63")
	assert_eq(Pot.range_for(5, 2.5), Vector2i(25, 63))
	assert_eq(Pot.range_for(1, 1.0), Vector2i(Pot.ROLL_MIN, Pot.ROLL_MAX))

func test_a_bonus_adds_crystals() -> void:
	assert_eq(Pot.amount_for(4, 2, 1.0, 0.1), 9, "8 × 1,1 = 8,8 → 9")

func test_each_crystal_draws_its_kind_by_the_weights() -> void:
	var rng := _rng(3)
	var seen := {}
	var n := 20000
	for i in n:
		var kind := Pot.draw_kind(rng)
		seen[kind] = int(seen.get(kind, 0)) + 1
	var total := 0
	for kind in Pot.DRAW_ORDER:
		total += int(Pot.DRAW_CHANCE[kind])
	for kind in Pot.DRAW_ORDER:
		var want := float(Pot.DRAW_CHANCE[kind]) / float(total)
		assert_almost_eq(float(seen.get(kind, 0)) / float(n), want, 0.015, kind)
	assert_gt(int(Pot.DRAW_CHANCE[Pot.WARE_MONEY]), int(Pot.DRAW_CHANCE[Pot.WARE_ENERGY]), "leicht zu Geld hin")

func test_a_big_payout_mixes_the_kinds() -> void:
	for i in 20:
		var pot := Pot.new()
		var r := pot.deposit(5, 3.0, 0.0, _rng(100 + i))
		var kinds := 0
		for ware in Pot.WARES:
			if int(r["added"][ware]) > 0:
				kinds += 1
		assert_eq(kinds, Pot.WARES.size(), "%d Kristalle in einer Einzahlung: alle Sorten" % int(r["amount"]))

func test_seeded_deposits_repeat() -> void:
	var a := Pot.new()
	var b := Pot.new()
	assert_eq(a.deposit(4, 2.0, 0.0, _rng(9)), b.deposit(4, 2.0, 0.0, _rng(9)))

func test_every_drawn_kind_is_a_ware() -> void:
	assert_eq(Pot.DRAW_ORDER, Pot.WARES, "nur die drei Sorten")
	var total := 0
	for kind in Pot.DRAW_ORDER:
		total += int(Pot.DRAW_CHANCE[kind])
	assert_eq(total, 100)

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

func test_shatter_keeps_the_rounded_down_rest() -> void:
	var pot := Pot.new()
	pot.crystals[Pot.WARE_MONEY] = 7
	pot.crystals[Pot.WARE_GOODS] = 1
	var lost := pot.shatter(0.5)
	assert_eq(int(pot.crystals[Pot.WARE_MONEY]), 3)
	assert_eq(int(lost[Pot.WARE_MONEY]), 4)
	assert_eq(int(pot.crystals[Pot.WARE_GOODS]), 0, "abgerundet behalten")

func test_take_converts_whole_pieces_and_leaves_the_rest() -> void:
	var pot := Pot.new()
	pot.keeps = 3
	var price := int(Pot.PRICE[Pot.WARE_GOODS])
	pot.crystals[Pot.WARE_GOODS] = price + 5
	pot.crystals[Pot.WARE_MONEY] = 7
	assert_eq(pot.left_after(), 5 + 7 % int(Pot.PRICE[Pot.WARE_MONEY]))
	var r := pot.take()
	assert_eq(int(r["pieces"][Pot.WARE_GOODS]), 1)
	assert_eq(int(r["left"][Pot.WARE_GOODS]), 5)
	assert_eq(int(pot.crystals[Pot.WARE_GOODS]), 5, "der Rest bleibt als Saat")
	assert_eq(int(r["pieces"][Pot.WARE_MONEY]), 7 / int(Pot.PRICE[Pot.WARE_MONEY]))
	assert_eq(pot.keeps, 0, "der Faktor fällt auf ×1")

func test_take_converts_with_the_bonus() -> void:
	var pot := Pot.new()
	pot.crystals[Pot.WARE_GOODS] = int(Pot.PRICE[Pot.WARE_GOODS]) - 1
	assert_eq(int(pot.pieces()[Pot.WARE_GOODS]), 0)
	assert_eq(int(pot.take(0.1)["pieces"][Pot.WARE_GOODS]), 1, "Snapshot: Kristalle obendrauf vor dem Umwandeln")

# --- Faktor und Nehmen ------------------------------------------------------------------

func _fill() -> void:
	run.pot.crystals[Pot.WARE_MONEY] = 20
	run.pot.crystals[Pot.WARE_ENERGY] = 2 * int(Pot.PRICE[Pot.WARE_ENERGY])
	run.pot.crystals[Pot.WARE_GOODS] = 2 * int(Pot.PRICE[Pot.WARE_GOODS]) + 3

func test_no_boss_win_no_take() -> void:
	_fill()
	assert_false(run.pot_payout_pending)
	assert_true(run.take_pot().is_empty())
	assert_eq(run.pot.total(), 20 + 2 * int(Pot.PRICE[Pot.WARE_ENERGY])
		+ 2 * int(Pot.PRICE[Pot.WARE_GOODS]) + 3, "nichts gebucht")

func test_take_books_every_piece() -> void:
	_fill()
	run.pot.keeps = 2
	run.pot_payout_pending = true
	var r := run.take_pot(_rng())
	assert_false(r.is_empty())
	assert_false(run.pot_payout_pending)
	assert_eq(run.money, 20 / int(Pot.PRICE[Pot.WARE_MONEY]))
	assert_eq(run.energy, 2)
	assert_eq(run.owned_packs.size() + run.pending_parts.size(), 2, "je Stück Stempel oder Modul")
	assert_eq((r["packs"] as Array).size() + (r["parts"] as Array).size(), 2)
	assert_eq(int(run.pot.crystals[Pot.WARE_GOODS]), 3)
	assert_almost_eq(float(r["factor_before"]), 2.0, 0.0001)
	assert_almost_eq(run.pot.factor(), 1.0, 0.0001)
	assert_true(run.take_pot().is_empty(), "nur einmal je Boss")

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

func test_an_untaken_pot_is_taken_before_the_next_round() -> void:
	_fill()
	run.in_boss_round = true
	run.boss_paid = false
	run.grant_boss_reward(_rng())
	assert_true(run.pot_payout_pending)
	run.advance_round()
	assert_false(run.pot_payout_pending)
	assert_gt(run.money, 0, "nichts verfällt")

func test_energy_over_the_cap_becomes_money() -> void:
	run.energy = run.energy_cap() - 1
	run.pot.crystals[Pot.WARE_ENERGY] = 3 * int(Pot.PRICE[Pot.WARE_ENERGY])
	run.pot_payout_pending = true
	var r := run.take_pot()
	assert_eq(run.energy, run.energy_cap())
	assert_eq(int(r["energy_money"]), 2 * GameRun.POT_ENERGY_MONEY)
	assert_eq(run.money, 2 * GameRun.POT_ENERGY_MONEY)

func test_the_boss_win_deposits_and_opens_the_take() -> void:
	run.in_boss_round = true
	run.boss_paid = false
	run.postponed = 1
	var reward := run.grant_boss_reward(_rng())
	var receipt: Dictionary = reward["receipt"]
	assert_eq(int(receipt["number"]), GameRun.BOSS_POT_NUMBER + 1)
	assert_eq(run.pot.total(), int(receipt["amount"]))
	assert_true(run.pot_payout_pending)

func test_the_pot_state() -> void:
	run.round_goal = 100
	run.pot.keeps = 1
	run.pot.crystals[Pot.WARE_GOODS] = int(Pot.PRICE[Pot.WARE_GOODS]) + 1
	var state := run.pot_state()
	assert_eq(int(state["next_number"]), 1)
	assert_eq(state["next_range"], Pot.range_for(1, 1.5))
	assert_almost_eq(float(state["factor"]), 1.5, 0.0001)
	assert_eq(int(state["pieces"][Pot.WARE_GOODS]), 1)
	assert_eq(int(state["total"]), int(Pot.PRICE[Pot.WARE_GOODS]) + 1)
	assert_false(state.has("coins"))
	assert_eq(int(state["left"]), 1)
	assert_false(state.has("next_ware"), "die Sorte ist nicht mehr vorab gezogen")
	assert_eq(int(state["missing"]), 100)
	assert_false(bool(state["payout"]))
	assert_eq(String(state["locked"]), "")
	assert_eq(int(state["prices"][Pot.WARE_GOODS]), int(Pot.PRICE[Pot.WARE_GOODS]))

func test_a_fumble_halves_crystals() -> void:
	run.pot.crystals[Pot.WARE_MONEY] = 10
	run.pot.keeps = 2
	var r := run.book_fumble(false)
	assert_eq(int(run.pot.crystals[Pot.WARE_MONEY]), 5)
	assert_eq(int((r["pot_lost"] as Dictionary)[Pot.WARE_MONEY]), 5)
