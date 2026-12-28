extends GutTest
## Die Ladenstufe (shop_tier, aus den gewonnenen Etappen) samt den Leitern, die an ihr hängen.

func _run(money: int = 0) -> GameRun:
	var run := GameRun.new_run()
	run.money = money
	return run

func _after(stages: int) -> GameRun:
	var run := _run(9999)
	run.stages_won = stages
	return run

func test_rarity_tiers_scale_with_the_tier() -> void:
	var expected := [0, 1, 1, 2, 2, 3]
	for stages in expected.size():
		assert_eq(_after(stages).shop_rarity_tier(), expected[stages], "nach Etappe %d" % stages)

func test_the_shop_tier_follows_the_stages_not_the_bosses() -> void:
	var expected := [1, 3, 5, 7, 9, 10, 10]
	for stages in expected.size():
		var run := _after(stages)
		run.bosses_beaten = 18
		assert_eq(run.shop_tier(), expected[stages], "nach Etappe %d" % stages)

func test_cheap_restock_after_the_fourth_stage() -> void:
	assert_eq(_after(3).shop_flip_fee_factor(), 1.0)
	assert_eq(_after(4).shop_flip_fee_factor(), 0.5)

func test_shop_slots_are_fixed_on_every_tier() -> void:
	# Vier Charms (einer auf dem Platz des Patch-Felds) und vier Paket-Plätze - die Stufe hebt nur die Qualität.
	for stages in 6:
		var run := _after(stages)
		assert_eq(run.shop_charm_slots(), 4, "Etappe %d: vier Charms" % stages)
		assert_eq(run.shop_pack_places(), 4, "Etappe %d: vier Paket-Plätze" % stages)

# --- Sonderposten im normalen Regal (ab Etappe 2) ------------------------------

## Vor der Schwelle gibt es sie einzig im Hinterzimmer.
func test_the_shelf_carries_no_special_before_its_tier() -> void:
	for stages in 2:
		assert_eq(_after(stages).shop_special_chance(), 0.0, "Etappe %d führt keinen" % stages)

## Ab der Schwelle steigt die Chance mit jeder Etappe des Laufs.
func test_the_special_chance_climbs_with_the_tier() -> void:
	var previous := 0.0
	for stages in range(2, 5):
		var chance := _after(stages).shop_special_chance()
		assert_gt(chance, previous, "Etappe %d liegt über dem vorigen" % stages)
		assert_lte(chance, 1.0, "eine Chance bleibt eine Chance")
		previous = chance

## Der Endlos-Modus behält die Spitzen-Chance.
func test_endless_keeps_the_top_chance() -> void:
	assert_eq(_after(20).shop_special_chance(), _after(4).shop_special_chance())
