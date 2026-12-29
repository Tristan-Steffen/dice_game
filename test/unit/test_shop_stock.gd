extends GutTest
## ShopStock: die Laden-Auslage als reine Regel, ohne Fenster.

const Drive := preload("res://test/stage_drive.gd")

var run: GameRun

func before_each() -> void:
	run = GameRun.new_run()
	run.money = 100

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
	assert_eq(GameRun.shop_pack_kind_for(0), GameRun.LANE_NUMBERS)
	assert_eq(GameRun.shop_pack_kind_for(1), GameRun.LANE_EXTRA)
	assert_eq(GameRun.shop_pack_kind_for(2), GameRun.LANE_SOULS)
	assert_eq(GameRun.shop_pack_kind_for(3), GameRun.LANE_MODULES)
	for i in 30:
		var spread := ShopStock.roll(run)
		for seat in spread.packs.size():
			var pack: Resource = spread.packs[seat]
			if pack is Pack:
				assert_eq(GameRun.shop_pack_kind_for(seat), GameRun.LANE_EXTRA, "Sonder nur in der zweiten Bahn")
				continue
			assert_eq(GameRun.pack_kind_of(pack), GameRun.shop_pack_kind_for(seat), "Platz %d" % seat)
			if seat == 2:
				assert_true((pack as CardPack).is_soul(), "die dritte Bahn führt Essenz-Pakete")

func test_a_special_replaces_an_occupied_card_lane() -> void:
	run.stages_won = GameRun.TIER_MAX
	var found := 0
	for i in 80:
		var spread := ShopStock.roll(run)
		assert_eq(spread.packs.size(), GameRun.SHOP_PACK_PLACES)
		var specials := 0
		for seat in spread.packs.size():
			if spread.packs[seat] is Pack:
				specials += 1
				assert_eq(GameRun.shop_pack_kind_for(seat), GameRun.LANE_EXTRA, "nur die zweite Bahn")
		assert_lte(specials, 1, "höchstens ein Sonderposten")
		found += specials
	assert_gt(found, 0, "auf hoher Stufe liegt einer aus")

func test_owned_charms_never_lie_out() -> void:
	run.owned_charms.append(Charm.rabbits_foot())
	for i in 20:
		for charm in ShopStock.roll(run).charm_options:
			assert_ne(charm.id, Charm.RABBITS_FOOT)

func test_prices_follow_the_old_formulas() -> void:
	run.owned_charms.append(Charm.bargain_hunter())
	var ids := run.charm_ids()
	var souls := ShopStock.roll_pack(run, GameRun.LANE_SOULS)
	assert_eq(ShopStock.pack_price(run, souls),
		run.shop_price(CharmEffects.pack_price(souls.get("price"), "", ids)))
	var cards := CardPack.roll_shop(CardPack.SORT_NUMBER, run.shop_odds())
	assert_eq(ShopStock.pack_price(run, cards),
		run.shop_price(CharmEffects.pack_price(cards.price, "", ids)))
	var modules := ModulePack.roll_shop(run.shop_odds())
	assert_eq(ShopStock.pack_price(run, modules), run.module_pack_shop_price(modules))
	var charm := Charm.rabbits_foot()
	var expected := run.shop_price(CharmEffects.charm_price(charm.price, ids))
	assert_eq(ShopStock.charm_price(run, charm), expected)

## Ein Lauf mit so vielen vollen Balken rechts.
func _with_bars(fulls: int) -> void:
	Drive.begin(run)
	run.stage.bars[Stage.RARITY]["runs"] = fulls

func test_the_shelf_follows_the_rarity_table() -> void:
	assert_eq(run.shop_odds(), Stage.odds_at(0), "auch vor der ersten Etappe")
	for fulls in [0, 20]:
		_with_bars(fulls)
		var odds := Stage.odds_at(fulls)
		assert_eq(run.shop_odds(), odds)
		var packs := [0, 0, 0, 0, 0]
		var charms := [0, 0, 0, 0, 0]
		var pool := run.offerable_charms()
		for i in 3000:
			packs[(ShopStock.roll_pack(run, GameRun.LANE_NUMBERS) as CardPack).rarity] += 1
			charms[StageRewards.CHARM_TIERS[ShopStock.pick_charm(pool, odds).rarity]] += 1
		for tier in Pack.RARITIES:
			assert_almost_eq(packs[tier] / 3000.0, float(odds[tier]), 0.04)
			assert_almost_eq(charms[tier] / 3000.0, float(odds[tier]), 0.04)

func test_missing_rarities_share_out_in_proportion() -> void:
	_with_bars(5)
	var odds := run.shop_odds()
	var rest := 1.0 - float(odds[Pack.RARITY_LEGENDARY])
	var hits := [0, 0, 0, 0, 0]
	for i in 3000:
		hits[(ShopStock.roll_pack(run, GameRun.LANE_MODULES) as ModulePack).grade] += 1
	assert_eq(hits[Pack.RARITY_LEGENDARY], 0, "legendäre Module gibt es nur im Schwarzmarkt")
	assert_almost_eq(hits[Pack.RARITY_COMMON] / 3000.0, float(odds[Pack.RARITY_COMMON]) / rest, 0.04)
	var low := run.shop_odds(GameRun.SECRET_FROM)
	assert_eq([low[Pack.RARITY_COMMON], low[Pack.RARITY_UNCOMMON]], [0.0, 0.0])
	assert_almost_eq(float(low[Pack.RARITY_EPIC]) / float(low[Pack.RARITY_RARE]),
		float(odds[Pack.RARITY_EPIC]) / float(odds[Pack.RARITY_RARE]), 0.0001, "gleiches Verhältnis wie an der Tafel")

func test_prices_vary_by_a_fifth_and_stay_on_their_ware() -> void:
	var seen := {}
	for i in 3000:
		seen[ShopStock.vary_price(100)] = true
	assert_eq([seen.keys().min(), seen.keys().max()], [80, 120])
	assert_gt(seen.size(), 35)
	for base in range(1, 60):
		for i in 20:
			assert_between(float(ShopStock.vary_price(base)), base * 0.8 - 0.001, base * 1.2 + 0.001)
	for i in 30:
		var spread := ShopStock.roll(run)
		for charm in spread.charm_options:
			var base := int(Charm.RARITY_PRICES[charm.rarity])
			assert_between(float(charm.price), base * 0.8, base * 1.2)
			assert_eq(charm.sell_value, maxi(1, charm.price / 2))
		spread.charm_held.fill(true)
		spread.pack_held.fill(true)
		var again := ShopStock.roll(run, spread)
		assert_eq(again.charm_options.map(func(c: Charm) -> int: return c.price), spread.charm_options.map(func(c: Charm) -> int: return c.price))
		assert_eq(again.pack_prices, spread.pack_prices, "Gesperrtes behält seinen Preis")

func test_the_same_seed_rolls_the_same_spread() -> void:
	seed(4711)
	var a := ShopStock.roll(run)
	seed(4711)
	var b := ShopStock.roll(run)
	assert_eq(a.charm_options.map(func(c): return c.id), b.charm_options.map(func(c): return c.id))
	assert_eq(a.pack_prices, b.pack_prices)

func test_a_won_stage_restocks_sold_drawers_free() -> void:
	assert_eq(run.secret_stock.size(), GameRun.SECRET_BAYS)
	var kept: Dictionary = run.secret_stock[1]
	run.secret_stock[0][GameRun.OFFER_SOLD] = true
	var energy := run.energy
	Drive.win(run)
	assert_eq(run.energy, energy + int(run.last_win["energy"]), "gratis")
	assert_false(bool(run.secret_stock[0][GameRun.OFFER_SOLD]), "verkauftes Fach neu bestückt")
	assert_same(run.secret_stock[1], kept, "unverkauftes behält seine Ware")

func test_a_fourth_charm_stands_on_the_parked_patch_seat() -> void:
	assert_eq(run.shop_charm_slots(), 4)
	assert_true(ShopStock.roll(run).patches.is_empty())
	ExpansionRig.ENABLED = true
	assert_eq(run.shop_charm_slots(), 3)
	ExpansionRig.ENABLED = false

func test_parked_charms_never_lie_out() -> void:
	var offered := run.offerable_charms().map(func(c: Charm) -> String: return c.id)
	assert_false(offered.has(Charm.GRANDFATHER_CLOCK))
	assert_true(offered.has(Charm.JACKPOT_BELL))
