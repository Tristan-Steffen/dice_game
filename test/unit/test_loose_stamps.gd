extends GutTest
## Lose Stempel (Schubfach, Sonder-Platz der Theke, Wett-Gewinn) liegen 1:1 auf ihren
## Stift-Rastern: keiner aus der GROSS-Klasse, und jeder paßt in sein Raster.

const ROUNDS := 120

func _fits(pack: Pack, grid: Vector2i) -> bool:
	var box := pack.stamp.bounds() if pack.stamp != null else Vector2i.ONE
	return (box.x <= grid.x and box.y <= grid.y)

func test_the_back_room_never_offers_a_large_stamp() -> void:
	var run := GameRun.new_run()
	for _i in ROUNDS:
		var offer := run._secret_special_offer()
		var pack := offer.get(GameRun.OFFER_ITEM) as Pack
		if pack == null:
			continue
		if pack.stamp != null:
			assert_ne(BossStamp.shape_class(pack.stamp.shape_id), BossStamp.CLASS_GROSS,
				pack.display_name)
		assert_true(_fits(pack, SecretShopBody.DRAWER_GRID), "%s paßt ins Fach" % pack.display_name)

func test_the_shop_special_fits_its_small_plate() -> void:
	for _i in ROUNDS:
		var pack := Pack.roll_special_pack()
		assert_true(_fits(pack, SecretShopBody.SPECIAL_GRID), "%s paßt in die Wanne" % pack.display_name)

func test_bet_stamps_are_small() -> void:
	assert_eq(SideBet.MAX_REWARD_TIER, Pack.TIER_NORMAL)
	for _i in ROUNDS:
		var pack := Pack.roll_engraving_pack(SideBet.MAX_REWARD_TIER)
		assert_eq(BossStamp.shape_class(pack.stamp.shape_id), BossStamp.CLASS_KLEIN)
		assert_true(_fits(pack, Vector2i(3, 2)) or _fits(pack, Vector2i(2, 3)), pack.display_name)
