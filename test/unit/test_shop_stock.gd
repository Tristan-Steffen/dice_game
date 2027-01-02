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
			if charm.way == "":
				assert_ne(charm.id, Charm.RABBITS_FOOT, "nur sein Ausbau darf ausliegen")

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

## Der Laden vor der ersten Etappe dieses Viertels.
func _in_quarter(quarter: int) -> void:
	Drive.skip_to(run, (quarter - 1) * Stage.PER_QUARTER + 1)

func test_the_shelf_follows_the_rarity_table() -> void:
	assert_eq(run.shop_odds(), Stage.odds_at(0), "auch vor der ersten Etappe")
	for quarter: int in [1, 4]:
		_in_quarter(quarter)
		var odds := Stage.odds_at(Stage.rise_of(quarter))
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
	_in_quarter(2)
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

# --- Ausbau eigener Charms (docs/plan_charm_ausbau_laden.md, 1.2) ---

func _own(charms: Array) -> void:
	run.owned_charms.assign(charms)

static func _offers(spread: ShopStock.Spread) -> Array:
	return spread.charm_options.filter(func(c: Charm) -> bool: return c.way != "")

func test_an_upgrade_comes_only_for_an_owned_charm_and_at_most_once() -> void:
	_in_quarter(4)
	_own([Charm.house_joker(), Charm.rainbow_trout(), Charm.cash_discount()])
	var allowed := CharmWay.of(Charm.HOUSE_JOKER) + CharmWay.of(Charm.RAINBOW_TROUT)
	var seen := {}
	for i in 400:
		var spread := ShopStock.roll(run)
		assert_eq(spread.charm_options.size(), run.shop_charm_slots())
		var offers := _offers(spread)
		assert_lte(offers.size(), 1, "höchstens einer je Regal")
		for offer: Charm in offers:
			assert_has(allowed, offer.way)
			var base := int(Charm.RARITY_PRICES[CharmWay.rarity_of(offer.way)])
			assert_between(float(offer.price), base * 0.8, base * 1.2, "Preis nach der Seltenheit der Richtung")
			assert_eq(offer.sell_value, maxi(1, offer.price / 2))
			seen[offer.way] = true
	assert_eq(seen.size(), allowed.size(), "jede Richtung kommt vor")
	for way: String in allowed:
		assert_has(run.ways_seen, way, "gemerkt")

func test_an_upgrade_needs_exactly_the_rolled_rarity() -> void:
	_own([Charm.house_joker()])
	assert_eq(ShopStock.open_ways(run, Pack.RARITY_RARE), [CharmWay.JOKER_MULT] as Array[String])
	assert_eq(ShopStock.open_ways(run, Pack.RARITY_EPIC), [CharmWay.JOKER_CRIT] as Array[String])
	var spread := ShopStock.Spread.new()
	var hits := 0
	for i in 2000:
		hits += int(ShopStock.roll_way(run, Pack.RARITY_RARE, spread) != null)
	assert_almost_eq(hits / 2000.0, ShopStock.WAY_CHANCE, 0.04)
	for tier in [Pack.RARITY_COMMON, Pack.RARITY_UNCOMMON, Pack.RARITY_LEGENDARY]:
		seed(99)
		var untouched := randi()
		seed(99)
		assert_null(ShopStock.roll_way(run, tier, spread), "nie nachgerückt")
		assert_eq(randi(), untouched, "ohne passende Richtung fällt kein Würfel")

func test_no_upgrade_lies_out_twice_in_one_visit() -> void:
	_in_quarter(4)
	_own([Charm.house_joker(), Charm.rabbits_foot()])
	var spread := ShopStock.roll(run)
	var laid := {}
	for i in 80:
		for offer: Charm in _offers(spread):
			assert_false(laid.has(offer.way), "%s kam im selben Besuch wieder" % offer.way)
			laid[offer.way] = true
		spread = ShopStock.roll(run, spread, true)
	assert_eq(laid.size(), 4, "alle vier kamen einmal")
	var again := 0
	for i in 60:
		spread = ShopStock.roll(run, spread)
		again += _offers(spread).size()
	assert_gt(again, 0, "der nächste Besuch beginnt frisch")

func test_a_held_upgrade_stays_and_counts_as_the_one() -> void:
	_in_quarter(4)
	_own([Charm.house_joker(), Charm.rabbits_foot()])
	var spread := ShopStock.roll(run)
	ShopStock.lay_way(run, spread, 1, CharmWay.JOKER_CRIT)
	for i in spread.charm_options.size():
		if i != 1 and spread.charm_options[i].way != "":
			spread.charm_options[i] = Charm.cash_discount()
	var held := spread.charm_options[1]
	spread.charm_held[1] = true
	for i in 60:
		spread = ShopStock.roll(run, spread, i % 3 != 0)
		assert_same(spread.charm_options[1], held)
		assert_true(spread.charm_held[1])
		assert_eq(_offers(spread).size(), 1, "ein gesperrter zählt mit")
	spread.charm_held[1] = false
	for i in 40:
		spread = ShopStock.roll(run, spread, true)
		assert_false(_offers(spread).any(func(c: Charm) -> bool: return c.way == CharmWay.JOKER_CRIT), "freigegeben ist er für den Besuch fort")

func test_what_counts_as_shown_really_lay_there() -> void:
	_in_quarter(4)
	_own([Charm.house_joker()])
	for i in 200:
		var spread := ShopStock.roll(run)
		for seat in 3:
			if spread.charm_options[seat].way == "":
				spread.charm_held[seat] = true
		var kept := _offers(spread).map(func(c: Charm) -> String: return c.way)
		var next := ShopStock.roll(run, spread)
		assert_eq(next.shown_ways, _offers(next).map(func(c: Charm) -> String: return c.way) as Array, "unter Gehaltenem liegt keiner verborgen (vorher %s)" % [kept])

func test_an_upgrade_lapses_with_its_charm() -> void:
	for how in ["sold", "sister", "other"]:
		_own([Charm.cash_discount(), Charm.house_joker()])
		var spread := ShopStock.roll(run)
		ShopStock.lay_way(run, spread, 0, CharmWay.JOKER_CRIT)
		spread.charm_held[0] = true
		assert_false(ShopStock.drop_lapsed(run, spread), "solange er gilt, bleibt er")
		assert_eq(ShopStock.held_charms(run, spread).keys(), [0])
		match how:
			"sold":
				run.sell_charm(1)
			"sister":
				run.money = 500
				assert_true(run.install_way(Charm.with_way(CharmWay.JOKER_MULT), 10))
			"other":
				run.sell_charm(0)
		var gone: bool = how != "other"
		assert_eq(ShopStock.held_charms(run, spread).is_empty(), gone, how)
		assert_eq(ShopStock.drop_lapsed(run, spread), gone, how)
		assert_eq([spread.charm_bought[0], spread.charm_held[0], spread.lapsed.has(0)], [gone, not gone, gone], how)

func test_the_bought_upgrade_itself_does_not_lapse() -> void:
	run.money = 500
	_own([Charm.house_joker()])
	var spread := ShopStock.roll(run)
	ShopStock.lay_way(run, spread, 0, CharmWay.JOKER_CRIT)
	assert_true(run.install_way(spread.charm_options[0], 10))
	assert_false(ShopStock.way_lapsed(run, spread.charm_options[0]), "es steckt im Dock")

func test_an_ignored_charm_never_lies_out_again() -> void:
	var spread := ShopStock.roll(run)
	var id := spread.charm_options[0].id
	spread.charm_held[0] = true
	assert_true(ShopStock.ignore(run, spread, 0))
	assert_false(ShopStock.ignore(run, spread, 0), "nur einmal")
	assert_eq([spread.charm_bought[0], spread.charm_held[0]], [true, false], "leer und nicht mehr gesperrt")
	assert_false(run.offerable_charms().any(func(c: Charm) -> bool: return c.id == id), "auch nicht im Schwarzmarkt")
	for i in 60:
		spread = ShopStock.roll(run, spread, i % 3 != 0)
		assert_eq(spread.charm_options.size(), run.shop_charm_slots())
		assert_false(spread.charm_options.any(func(c: Charm) -> bool: return c.id == id))
	assert_true(GameRun.new_run().ignored.is_empty(), "der nächste Lauf beginnt frisch")

func test_an_ignored_way_leaves_its_sister() -> void:
	_in_quarter(4)
	_own([Charm.house_joker()])
	var spread := ShopStock.roll(run)
	ShopStock.lay_way(run, spread, 0, CharmWay.JOKER_CRIT)
	assert_true(ShopStock.ignore(run, spread, 0))
	assert_true(ShopStock.open_ways(run, Pack.RARITY_EPIC).is_empty())
	assert_eq(ShopStock.open_ways(run, Pack.RARITY_RARE), [CharmWay.JOKER_MULT] as Array[String])
	assert_true(run.offerable_charms().any(func(c: Charm) -> bool: return c.id == Charm.HOUSE_JOKER), "der Charm selbst bleibt")

func test_ignoring_is_taken_back_while_the_place_is_empty() -> void:
	_own([Charm.house_joker()])
	var spread := ShopStock.roll(run)
	ShopStock.lay_way(run, spread, 0, CharmWay.JOKER_CRIT)
	ShopStock.ignore(run, spread, 0)
	assert_true(ShopStock.unignore(run, spread, 0))
	assert_eq([run.ignored.size(), spread.charm_bought[0]], [0, false])
	ShopStock.ignore(run, spread, 0)
	run.sell_charm(0)
	assert_true(ShopStock.unignore(run, spread, 0))
	assert_true(spread.lapsed.has(0), "ohne seinen Charm bleibt der Platz leer")
	assert_false(ShopStock.unignore(run, spread, 0))
	var plain := spread.charm_options[1]
	ShopStock.ignore(run, spread, 1)
	run.owned_charms.append(plain)
	ShopStock.unignore(run, spread, 1)
	assert_true(spread.charm_bought[1] and spread.lapsed.has(1), "was man besitzt, kommt nicht zurück")

## Ohne ausbaubaren Charm ist jeder Zug derselbe wie vor dem Ausbau: Seltenheit, Charm, Preis je Platz.
func test_without_an_upgradeable_charm_the_same_seed_keeps_its_shelf() -> void:
	_own([Charm.with_way(CharmWay.JOKER_CRIT), Charm.cash_discount()])
	for n in 25:
		seed(n)
		var pool := ShopStock.without_owned(run.offerable_charms(), run.owned_charm_ids())
		var plain: Array = []
		for seat in run.shop_charm_slots():
			var pick := ShopStock.pick_charm(pool, run.shop_odds())
			ShopStock.tag_price(pick)
			pool.erase(pick)
			plain.append([pick.id, pick.price])
		seed(n)
		assert_eq(ShopStock.roll(run).charm_options.map(func(c: Charm) -> Array: return [c.id, c.price]), plain, "Seed %d" % n)

func test_the_trial_pull_never_stacks_with_the_old_one() -> void:
	var pool := run.offerable_charms()
	var joker := ItemPath.charm(Charm.HOUSE_JOKER)
	var paths := {joker: 1, ItemPath.charm(Charm.LADYBUG): 1}
	for with_paths in [{}, paths]:
		var pot := ShopStock.charm_pot(pool, Pack.RARITY_COMMON, with_paths)
		for charm in pool:
			if charm.rarity != Charm.RARITY_COMMON:
				assert_eq(pot.count(charm), 0)
				continue
			var often: bool = CharmWay.has(charm.id) or with_paths.has(ItemPath.charm(charm.id))
			assert_eq(pot.count(charm), 3 if often else 1, charm.id)
