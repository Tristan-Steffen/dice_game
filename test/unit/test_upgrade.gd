extends GutTest
## Der Katalog der Aufwertungen: Reiter, Preise, Grenzen, Kombinationen und ihr Krit.

func before_all() -> void:
	Prestige.ENABLED = true

func after_all() -> void:
	Prestige.ENABLED = false

func _sum(tab: String) -> float:
	var out := 0.0
	for id in Upgrade.ids(tab):
		for level in Upgrade.max_level(id):
			out += Upgrade.price(id, level)
	return out

func test_everything_costs_what_the_plan_says() -> void:
	assert_eq(_sum(Upgrade.TAB_GENERAL), 2685.0)
	assert_eq(_sum(Upgrade.TAB_STAMPS), 935.0)
	assert_eq(_sum(Upgrade.TAB_COMBOS), 1378.0)
	assert_eq(_sum(""), 4998.0)
	var cheapest := INF
	for id in Upgrade.ids():
		cheapest = minf(cheapest, Upgrade.price(id, 0))
	assert_eq(cheapest, Prestige.FIRST_PAYOUT, "der erste Lauf zahlt den billigsten Preis")

func test_every_step_has_its_text_and_its_effect() -> void:
	for id: String in Upgrade.CATALOG:
		var row: Dictionary = Upgrade.CATALOG[id]
		assert_eq((row["texts"] as Array).size(), Upgrade.max_level(id), id)
		assert_eq((row["effects"] as Array).size(), Upgrade.max_level(id) + 1, id)

func test_prices_rise_and_end() -> void:
	for id in Upgrade.ids():
		var prices := Upgrade.prices(id)
		assert_gt(prices.size(), 0, id)
		for level in range(1, prices.size()):
			assert_gt(float(prices[level]), float(prices[level - 1]), id)
		assert_eq(Upgrade.price(id, prices.size()), Upgrade.NO_PRICE, id)
	assert_eq(Upgrade.price("fremd", 0), Upgrade.NO_PRICE)
	assert_false(Upgrade.exists("fremd"))

func test_combinations_follow_the_levels_of_the_pyramid() -> void:
	for row in ComboRows.ROWS:
		for key: String in ComboRows.keys_of(row):
			assert_eq(Upgrade.row_of(Upgrade.combo(key)), row, key)
		assert_eq(Upgrade.row_of(Upgrade.row_crit(row)), row)
		assert_eq(Upgrade.needs(Upgrade.row_crit(row)).size(), ComboRows.slots_of(row))
	assert_eq(Upgrade.ids(Upgrade.TAB_COMBOS).size(), ComboRows.SLOTS + ComboRows.ROWS)
	assert_eq(Upgrade.needs(Upgrade.PROJECTOR), [] as Array[String])

func test_combo_bonus_and_row_crit() -> void:
	assert_eq(Upgrade.combo_bonus("two_kind", 0), Vector2i.ZERO)
	assert_eq(Upgrade.combo_bonus("two_kind", 3), Vector2i(15, 3))
	assert_eq(Upgrade.combo_bonus("six_kind", 99), Vector2i(72, 12), "höchstens drei Schritte")
	assert_eq(Upgrade.combo_bonus("fremd", 2), Vector2i.ZERO)
	assert_eq(range(ComboRows.ROWS).map(func(row: int) -> float: return Upgrade.row_crit_factor(row, 1)), [2.5, 2.25, 2.0, 1.75, 1.5])
	assert_eq(Upgrade.row_crit_factor(0, 0), 1.0)
