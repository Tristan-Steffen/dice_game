extends GutTest
## ShopStock: die Laden-Auslage als reine Regel, ohne Fenster.

var run: GameRun

func before_each() -> void:
	run = GameRun.new_run()
	run.money = 100

func _sign(ids: Array) -> void:
	var typed: Array[String] = []
	typed.assign(ids)
	run.sign_clauses(typed)

func test_a_spread_carries_charms_and_six_places() -> void:
	var spread := ShopStock.roll(run)
	assert_eq(spread.charm_options.size(), run.shop_charm_slots())
	assert_eq(spread.charm_bought.size(), spread.charm_options.size())
	assert_eq(spread.packs.size(), GameRun.SHOP_PACK_PLACES)
	assert_eq(spread.pack_prices.size(), spread.packs.size())
	assert_eq(spread.pack_bought.size(), spread.packs.size())
	assert_false(spread.presented)
	for bought in spread.pack_bought:
		assert_false(bought, "ohne Klausel liegt jeder Platz aus")

func test_empty_shelves_mark_the_back_places_sold() -> void:
	_sign([DealClause.EMPTY_SHELVES])
	var spread := ShopStock.roll(run)
	assert_eq(spread.packs.size(), GameRun.SHOP_PACK_PLACES, "die Plätze bleiben")
	for seat in spread.packs.size():
		assert_eq(spread.pack_bought[seat], seat >= run.shop_packs_offered(), "Platz %d" % seat)

func test_a_special_replaces_an_occupied_place() -> void:
	run.luck = GameRun.TIER_MAX * GameRun.LUCK_PER_TIER
	var found := 0
	for i in 80:
		var spread := ShopStock.roll(run)
		assert_eq(spread.packs.size(), GameRun.SHOP_PACK_PLACES)
		var specials := 0
		for pack in spread.packs:
			if pack is Pack:
				specials += 1
		assert_lte(specials, 1, "höchstens ein Sonderposten")
		found += specials
	assert_gt(found, 0, "auf hoher Stufe liegt einer aus")

func test_owned_charms_never_lie_out() -> void:
	run.owned_charms.append(Charm.rabbits_foot())
	for i in 20:
		for charm in ShopStock.roll(run).charm_options:
			assert_ne(charm.id, Charm.RABBITS_FOOT)

func test_prices_follow_the_old_formulas() -> void:
	run.owned_charms.append(Charm.con_artist_cuff())
	var ids := run.charm_ids()
	var dice := DicePack.roll_shop(null, run.shop_dice_pack_quality_weights())
	assert_eq(ShopStock.pack_price(run, dice), run.shop_price(CharmEffects.die_price(
		CharmEffects.pack_price(dice.price, "", ids), ids)))
	var cards := CardPack.roll_shop(null, run.shop_card_pack_quality_weights())
	assert_eq(ShopStock.pack_price(run, cards),
		run.shop_price(CharmEffects.pack_price(cards.price, "", ids)))
	var modules := ModulePack.roll_shop(null, run.shop_module_pack_grade_weights())
	assert_eq(ShopStock.pack_price(run, modules), run.module_pack_shop_price(modules))
	var charm := Charm.rabbits_foot()
	var expected := 0 if run.charm_is_free() else run.shop_price(CharmEffects.charm_price(charm.price, ids))
	assert_eq(ShopStock.charm_price(run, charm), expected)

func test_the_same_seed_rolls_the_same_spread() -> void:
	seed(4711)
	var a := ShopStock.roll(run)
	seed(4711)
	var b := ShopStock.roll(run)
	assert_eq(a.charm_options.map(func(c): return c.id), b.charm_options.map(func(c): return c.id))
	assert_eq(a.pack_prices, b.pack_prices)
