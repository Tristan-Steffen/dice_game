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

func test_a_spread_carries_charms_and_four_places() -> void:
	var spread := ShopStock.roll(run)
	assert_eq(spread.charm_options.size(), run.shop_charm_slots())
	assert_eq(spread.charm_bought.size(), spread.charm_options.size())
	assert_eq(GameRun.SHOP_PACK_PLACES, 4)
	assert_eq(spread.packs.size(), GameRun.SHOP_PACK_PLACES)
	assert_eq(spread.pack_prices.size(), spread.packs.size())
	assert_eq(spread.pack_bought.size(), spread.packs.size())
	for bought in spread.pack_bought:
		assert_false(bought, "ohne Klausel liegt jeder Platz aus")

func test_every_place_holds_its_lane() -> void:
	assert_eq(GameRun.SHOP_PACK_LANES.size(), GameRun.SHOP_PACK_PLACES)
	assert_eq(GameRun.shop_pack_kind_for(0), GameRun.LANE_CARDS)
	assert_eq(GameRun.shop_pack_kind_for(1), GameRun.LANE_CARDS)
	assert_eq(GameRun.shop_pack_kind_for(2), GameRun.LANE_SOULS)
	assert_eq(GameRun.shop_pack_kind_for(3), GameRun.LANE_MODULES)
	for i in 30:
		var spread := ShopStock.roll(run)
		for seat in spread.packs.size():
			var pack: Resource = spread.packs[seat]
			if pack is Pack:
				assert_eq(GameRun.shop_pack_kind_for(seat), GameRun.LANE_CARDS, "Sonder nur in Kartenbahnen")
				continue
			assert_eq(GameRun.pack_kind_of(pack), GameRun.shop_pack_kind_for(seat), "Platz %d" % seat)
			if seat == 2:
				assert_true((pack as CardPack).is_soul(), "die dritte Bahn führt Seelen-Pakete")

func test_empty_shelves_empty_lanes_two_and_four() -> void:
	_sign([DealClause.EMPTY_SHELVES])
	var spread := ShopStock.roll(run)
	assert_eq(spread.packs.size(), GameRun.SHOP_PACK_PLACES, "die Plätze bleiben")
	assert_eq(run.shop_packs_offered(), 2)
	assert_eq(spread.pack_bought, [false, true, false, true] as Array[bool])
	assert_false(run.shop_seat_offered(1))
	assert_false(run.shop_seat_offered(3))

func test_a_special_replaces_an_occupied_card_lane() -> void:
	run.round_number = GameRun.TIER_MAX * GameRun.ROUNDS_PER_TIER
	_sign([DealClause.EMPTY_SHELVES])
	var found := 0
	for i in 80:
		var spread := ShopStock.roll(run)
		assert_eq(spread.packs.size(), GameRun.SHOP_PACK_PLACES)
		var specials := 0
		for seat in spread.packs.size():
			if spread.packs[seat] is Pack:
				specials += 1
				assert_eq(seat, 0, "nur die belegte Kartenbahn")
		assert_lte(specials, 1, "höchstens ein Sonderposten")
		found += specials
	assert_gt(found, 0, "auf hoher Stufe liegt einer aus")

func test_soulless_leaves_the_soul_lane_empty() -> void:
	_sign([DealClause.SOULLESS])
	var spread := ShopStock.roll(run)
	assert_eq(spread.pack_bought, [false, false, true, false] as Array[bool], "kein Seelen-Paket")

func test_owned_charms_never_lie_out() -> void:
	run.owned_charms.append(Charm.rabbits_foot())
	for i in 20:
		for charm in ShopStock.roll(run).charm_options:
			assert_ne(charm.id, Charm.RABBITS_FOOT)

func test_prices_follow_the_old_formulas() -> void:
	run.owned_charms.append(Charm.con_artist_cuff())
	var ids := run.charm_ids()
	var souls := ShopStock.roll_pack(run, GameRun.LANE_SOULS)
	assert_eq(ShopStock.pack_price(run, souls),
		run.shop_price(CharmEffects.pack_price(souls.get("price"), "", ids)))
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

func test_a_passed_boss_restocks_sold_drawers_free() -> void:
	assert_eq(run.secret_stock.size(), 3)
	var kept: Dictionary = run.secret_stock[1]
	run.secret_stock[0][GameRun.OFFER_SOLD] = true
	run.secret_stock[2][GameRun.OFFER_SOLD] = true
	var energy := run.energy
	run.grant_stress_reward()
	assert_eq(run.energy, energy, "gratis")
	assert_false(bool(run.secret_stock[0][GameRun.OFFER_SOLD]), "verkauftes Fach neu bestückt")
	assert_false(bool(run.secret_stock[2][GameRun.OFFER_SOLD]))
	assert_same(run.secret_stock[1], kept, "unverkauftes behält seine Ware")
