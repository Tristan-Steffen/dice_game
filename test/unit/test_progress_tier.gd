extends GutTest
## Tests der Fortschrittsstufe (progress_tier, aus der Runde) und der Ladenstufe (shop_tier, aus
## den geschlagenen Bossen) samt den Leitern, die an ihr hängen.

func _run(money: int = 0) -> GameRun:
	var run := GameRun.new_run()
	run.money = money
	return run

func _after(bosses: int) -> GameRun:
	var run := _run(9999)
	run.bosses_beaten = bosses
	return run

func test_the_tier_follows_the_round() -> void:
	assert_eq(GameRun.ROUNDS_PER_TIER, 3)
	var expected := {1: 1, 3: 1, 4: 2, 6: 2, 7: 3, 25: 9, 27: 9, 28: 10, 40: 10, 999: 10}
	var run := _run()
	for round_number: int in expected:
		assert_eq(GameRun.tier_for_round(round_number), int(expected[round_number]),
			"Runde %d" % round_number)
		run.round_number = round_number
		assert_eq(run.progress_tier(), int(expected[round_number]), "Runde %d" % round_number)

func test_the_tier_climbs_with_advance_round() -> void:
	var run := _run()
	for i in 30:
		assert_eq(run.progress_tier(), clampi(1 + (run.round_number - 1) / 3, 1, GameRun.TIER_MAX),
			"Runde %d" % run.round_number)
		run.advance_round()

func test_the_tier_never_drops_below_one() -> void:
	assert_eq(GameRun.tier_for_round(0), 1)
	assert_eq(GameRun.tier_for_round(-4), 1)

func test_rarity_tiers_scale_with_the_tier() -> void:
	var expected := [0, 1, 1, 2, 2, 3]
	for bosses in expected.size():
		assert_eq(_after(bosses).shop_rarity_tier(), expected[bosses], "nach Boss %d" % bosses)

func test_the_shop_tier_follows_the_bosses_not_the_rounds() -> void:
	var expected := [1, 3, 5, 7, 9, 10, 10]
	for bosses in expected.size():
		var run := _after(bosses)
		run.round_number = 99
		assert_eq(run.shop_tier(), expected[bosses], "nach Boss %d" % bosses)

func test_every_boss_of_a_run_unlocks_a_step() -> void:
	for bosses in range(1, GameRun.BOSS_COUNT):
		assert_ne(ShopController.tier_news(_after(bosses - 1).shop_tier(), _after(bosses).shop_tier()), "",
			"Boss %d bringt etwas" % bosses)

func test_cheap_restock_after_the_fourth_boss() -> void:
	assert_eq(_after(3).shop_flip_fee_factor(), 1.0)
	assert_eq(_after(4).shop_flip_fee_factor(), 0.5)

func test_shop_slots_are_fixed_on_every_tier() -> void:
	# Drei Charms und vier Paket-Plätze - die Stufe hebt nur die Qualität.
	for bosses in 6:
		var run := _after(bosses)
		assert_eq(run.shop_charm_slots(), 3, "Boss %d: drei Charms" % bosses)
		assert_eq(run.shop_pack_places(), 4, "Boss %d: vier Paket-Plätze" % bosses)

# --- Sonderposten im normalen Regal (ab Boss 2) ------------------------------

## Vor der Schwelle gibt es sie einzig im Hinterzimmer.
func test_the_shelf_carries_no_special_before_its_tier() -> void:
	for bosses in 2:
		assert_eq(_after(bosses).shop_special_chance(), 0.0, "Boss %d führt keinen" % bosses)

## Ab der Schwelle steigt die Chance mit jedem Boss des Laufs.
func test_the_special_chance_climbs_with_the_tier() -> void:
	var previous := 0.0
	for bosses in range(2, GameRun.BOSS_COUNT):
		var chance := _after(bosses).shop_special_chance()
		assert_gt(chance, previous, "Boss %d liegt über dem vorigen" % bosses)
		assert_lte(chance, 1.0, "eine Chance bleibt eine Chance")
		previous = chance

## Der Endlos-Modus behält die Spitzen-Chance.
func test_endless_keeps_the_top_chance() -> void:
	assert_eq(_after(20).shop_special_chance(), _after(4).shop_special_chance())
