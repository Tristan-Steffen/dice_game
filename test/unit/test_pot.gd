extends GutTest
## Der Topf (docs/plan_apparate_und_topf.md, Abschnitt 3): Waren, Reihe, Einzahlung je
## Balken, Auszahlen. Zahlen aus dem Regel-Plan.

var run: GameRun

func before_each() -> void:
	run = GameRun.new_run()
	run.money = 0
	run.energy = 0

func _rng(seed_value := 7) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng

func _deposit(ware: String, number: int, streak: float, seed_value := 7) -> Dictionary:
	var pot := Pot.new()
	pot.next_ware = ware
	return pot.deposit(number, streak, _rng(seed_value))

# --- Waren ------------------------------------------------------------------------------

## Erwartung aus den Konstanten: Stücke = Wert ÷ Preis (abgerundet), der Rest wird Geld.
func _expect(ware: String, value: float) -> Dictionary:
	if not Pot.covers(ware, value):
		ware = Pot.WARE_MONEY
	if ware == Pot.WARE_MONEY:
		return {"ware": ware, "count": 0, "money": int(floor(value * Pot.MONEY_PER_VALUE + Pot.EPS))}
	var price := float(Pot.WARE_PRICE[ware])
	var count := int(floor(value / price + Pot.EPS))
	return {"ware": ware, "count": count, "money": int(floor((value - count * price) * Pot.MONEY_PER_VALUE + Pot.EPS))}

func _assert_split(ware: String, number: int, streak: float) -> void:
	var r := _deposit(ware, number, streak)
	var want := _expect(ware, number * streak)
	assert_eq(String(r["ware"]), String(want["ware"]), ware)
	assert_eq(int(r["money"]), int(want["money"]), "%s: Restgeld" % ware)
	var count := int(r["energy"]) + int(r["coins"]) + (r["packs"] as Array).size() + (r["parts"] as Array).size()
	assert_eq(count, int(want["count"]), "%s: Stücke" % ware)

func test_value_two_point_four_splits_per_ware() -> void:
	for ware in Pot.WARES:
		_assert_split(ware, 1, 2.4)

func test_value_twelve_splits_per_ware() -> void:
	for ware in Pot.WARES:
		_assert_split(ware, 5, 2.4)
	assert_gt(int(_deposit(Pot.WARE_COIN, 5, 2.4)["coins"]), 0, "Wert 12 deckt Münzen")

func test_an_uncovered_ware_falls_back_to_money() -> void:
	var r := _deposit(Pot.WARE_COIN, 1, 1.0)
	assert_eq(String(r["ware"]), Pot.WARE_MONEY, "Wert 1 deckt keine Münze")
	assert_eq(int(r["money"]), Pot.MONEY_PER_VALUE)

func test_the_next_ware_is_drawn_only_among_covered_ones() -> void:
	var pot := Pot.new()
	var rng := _rng(3)
	for i in 200:
		var ware := pot.draw_next(1, 1.0, rng)
		assert_true(ware == Pot.WARE_MONEY or ware == Pot.WARE_ENERGY, ware)
	var seen := {}
	for i in 400:
		seen[pot.draw_next(5, 1.0, rng)] = true
	assert_eq(seen.size(), 4, "Wert 5 deckt jede Ware")

func test_goods_are_stamps_or_modules() -> void:
	var stamps := 0
	var parts := 0
	for i in 40:
		var r := _deposit(Pot.WARE_GOODS, 1, float(Pot.WARE_PRICE[Pot.WARE_GOODS]), i)
		stamps += (r["packs"] as Array).size()
		parts += (r["parts"] as Array).size()
	assert_eq(stamps + parts, 40)
	assert_gt(stamps, 0)
	assert_gt(parts, 0)

# --- Reihe und Einzahlung --------------------------------------------------------------

func test_the_streak_climbs_by_a_fifth_up_to_ten_steps() -> void:
	var pot := Pot.new()
	assert_almost_eq(pot.streak(), 1.0, 0.0001)
	for i in 7:
		pot.raise_streak()
	assert_almost_eq(pot.streak(), 2.4, 0.0001)
	for i in 10:
		pot.raise_streak()
	assert_eq(pot.steps, Pot.MAX_STEPS)
	assert_almost_eq(pot.streak(), 3.0, 0.0001)

func test_five_bars_at_streak_two_point_four_are_worth_thirty_six() -> void:
	run.round_goal = 100
	run.pot.steps = 7
	var receipts := run.pay_overcharge(0, run.cumulative_threshold(5))
	assert_eq(receipts.size(), 5)
	var value := 0.0
	for r in receipts:
		value += float(r["value"])
	assert_almost_eq(value, 36.0, 0.0001)
	assert_eq(run.pot.steps, 8, "EIN Schritt je Hand, nicht je Balken")

func test_each_bar_pays_once_per_round() -> void:
	run.round_goal = 100
	assert_eq(run.pay_overcharge(0, 100).size(), 1)
	assert_eq(run.pay_overcharge(0, 100).size(), 0, "schon gezahlt")
	assert_eq(run.pay_overcharge(100, 160).size(), 1, "Balken 2")
	run.apply_round_start_charms()
	assert_eq(run.bars_paid, 0, "neue Runde, neue Balken")

func test_a_hand_without_a_new_bar_keeps_the_streak() -> void:
	run.round_goal = 100
	run.pay_overcharge(0, 50)
	assert_eq(run.pot.steps, 0)

func test_the_boss_round_pays_nothing_per_bar() -> void:
	run.round_goal = 100
	run.in_boss_round = true
	assert_true(run.pay_overcharge(0, 10000).is_empty())
	assert_true(run.pot.is_empty())

# --- Auszahlen -------------------------------------------------------------------------

func test_cash_out_books_everything_and_halves_the_steps() -> void:
	run.pot.money = 10
	run.pot.energy = 2
	run.pot.coins = 1
	run.pot.packs.append(Pack.number_pack())
	run.pot.parts.append(ComboPart.resistor())
	run.pot.steps = 5
	var r := run.cash_out_pot()
	assert_false(r.is_empty())
	assert_eq(run.money, 10)
	assert_eq(run.energy, 2)
	assert_eq(run.station_coins, 1)
	assert_eq(run.owned_packs.size(), 1)
	assert_eq(run.pending_parts.size(), 1)
	assert_eq(run.pot.steps, 2, "abgerundet halbiert")
	assert_true(run.pot.is_empty())
	assert_true(run.cash_out_pot().is_empty(), "leer zahlt nichts")
	assert_eq(run.pot_cash_refusal(), "empty")

func test_energy_over_the_cap_becomes_three_dollars() -> void:
	run.energy = run.energy_cap() - 1
	run.pot.energy = 3
	var r := run.cash_out_pot()
	assert_eq(run.energy, run.energy_cap())
	assert_eq(int(r["energy_money"]), 2 * GameRun.POT_ENERGY_MONEY)
	assert_eq(run.money, 2 * GameRun.POT_ENERGY_MONEY)

func test_the_pot_state_previews_the_next_bar() -> void:
	run.round_goal = 100
	run.pot.next_ware = Pot.WARE_MONEY
	var state := run.pot_state()
	assert_eq(int(state["next_number"]), 1)
	assert_eq(int(state["next"]["money"]), Pot.MONEY_PER_VALUE)
	assert_eq(int(state["missing"]), 100)
	assert_false(bool(state["cash_allowed"]))
