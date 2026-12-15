extends GutTest
## Lose Stempel (Schubfach, Sonder-Platz der Theke, Wett-Gewinn) liegen als Riegel in ihren
## Betten: das Hinterzimmer würfelt keinen aus der GROSS-Klasse, Wett-Stempel sind klein, und das
## Mini-Raster jeder Form paßt auf den Deckel.

const ROUNDS := 120

func _fits_deck(pack: Pack) -> void:
	var cells := StampStick.cells_of(pack)
	for across: bool in [false, true]:
		var box := Vector2(StampStick.SCREEN_LEN, StampStick.SCREEN_W) if across \
			else Vector2(StampStick.SCREEN_W, StampStick.SCREEN_LEN)
		var pitch := StampStick.fit_pitch(cells, box, StampStick.PIXEL_CAP)
		var bounds := pack.stamp.bounds() if pack.stamp != null else Vector2i.ONE
		assert_lte(float(bounds.x) * pitch, box.x + 0.001, pack.display_name)
		assert_lte(float(bounds.y) * pitch, box.y + 0.001, pack.display_name)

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
		_fits_deck(pack)

func test_the_shop_special_fits_its_deck() -> void:
	for _i in ROUNDS:
		_fits_deck(Pack.roll_special_pack())

func test_bet_stamps_are_small() -> void:
	assert_eq(SideBet.MAX_REWARD_TIER, Pack.TIER_NORMAL)
	for _i in ROUNDS:
		var pack := Pack.roll_engraving_pack(SideBet.MAX_REWARD_TIER)
		assert_eq(BossStamp.shape_class(pack.stamp.shape_id), BossStamp.CLASS_KLEIN)
		_fits_deck(pack)

func test_a_bed_holds_its_stick() -> void:
	for across: bool in [false, true]:
		var size := StampStick.bed_size(across)
		var stick := Vector2(StampStick.WIDTH, StampStick.LENGTH) if across \
			else Vector2(StampStick.LENGTH, StampStick.WIDTH)
		assert_gt(size.x, stick.x, "das Bett ist größer als sein Riegel")
		assert_gt(size.y, stick.y)
