extends GutTest
## Die drei Bündel nach dem Boss (docs/plan_topf_buendel.md): Preise, Kasse, Ware, Hauptgewinn.

var run: GameRun

func before_each() -> void:
	run = GameRun.new_run()
	run.energy = 0

func _rng(seed_value := 7) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng

func _kinds(bundle: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for item: Dictionary in bundle["items"]:
		out.append(String(item["kind"]))
	return out

func _sum(bundle: Dictionary) -> int:
	var n := 0
	for item: Dictionary in bundle["items"]:
		n += PotBundle.item_points(item)
	return n

# --- Preise -----------------------------------------------------------------------------

func test_prices_come_from_the_shop_prices() -> void:
	assert_eq(PotBundle.ware_points(4), 36, "4 × 12 × 0,75")
	assert_eq(PotBundle.ware_points(5), 45, "5 × 12 × 0,75")
	assert_eq(PotBundle.stamp_points(Pack.TYPE_NUMBER, Pack.TIER_NORMAL), PotBundle.ware_points(Pack.NUMBER_PRICE))
	assert_eq(PotBundle.stamp_points(Pack.TYPE_DICE_MOD, Pack.TIER_GROSS),
		PotBundle.ware_points(Pack.tier_price(Pack.DICE_MOD_PRICE, Pack.TIER_GROSS)))
	assert_eq(PotBundle.part_points(ComboPart.shunt()), PotBundle.ware_points(ComboPart.shunt().price))
	assert_eq(PotBundle.soul_points(Essence.Rarity.EPIC),
		PotBundle.ware_points(int(Pack.ESSENCE_CARD_PRICES[Essence.Rarity.EPIC])))
	assert_eq(PotBundle.cheapest_ware(), PotBundle.stamp_points(Pack.TYPE_NUMBER, Pack.TIER_NORMAL))

func test_ware_is_cheaper_than_cash() -> void:
	assert_lt(PotBundle.ware_points(8), 8 * PotBundle.POINTS_PER_DOLLAR, "Rabatt auf Ware")

# --- Würfeln ----------------------------------------------------------------------------

func test_below_the_cheapest_ware_only_cash() -> void:
	var offers := PotBundle.roll(run, PotBundle.cheapest_ware() - 1, _rng())
	assert_eq(offers.size(), 1)
	assert_eq(String(offers[0]["id"]), PotBundle.CASH)

func test_three_bundles_spend_at_most_the_value() -> void:
	for value in [36, 60, 120, 240, 480, 1600]:
		for s in 5:
			var offers := PotBundle.roll(run, value, _rng(s))
			assert_gte(offers.size(), 2, "ab dem billigsten Stück gibt es eine Wahl")
			for bundle in offers:
				assert_lte(int(bundle["spent"]), value)
				assert_eq(int(bundle["spent"]), _sum(bundle))
				assert_lt(value - int(bundle["spent"]), PotBundle.POINTS_PER_DOLLAR, "der Rest ist kleiner als $1")

func test_cash_is_mostly_money_and_respects_the_bank() -> void:
	run.energy = 0
	var cash := PotBundle.cash(400, run.energy_cap())
	var energy := 0
	var money := 0
	for item: Dictionary in cash["items"]:
		if String(item["kind"]) == PotBundle.ITEM_ENERGY:
			energy = int(item["amount"])
		elif String(item["kind"]) == PotBundle.ITEM_MONEY:
			money = int(item["amount"])
	assert_eq(energy, mini(5, run.energy_cap()), "30 % von 400 = 120 Punkte = 5 Energie")
	assert_gt(money * PotBundle.POINTS_PER_DOLLAR, energy * PotBundle.ENERGY_POINTS)
	var full := PotBundle.cash(400, 0)
	assert_false(_kinds(full).has(PotBundle.ITEM_ENERGY), "volle Bank: keine Energie")
	assert_eq(int(full["spent"]), 396)

func test_goods_alternate_stamps_and_modules() -> void:
	var goods := PotBundle.goods_bundle(200, _rng(3))
	var kinds := _kinds(goods)
	assert_true(kinds.has(PotBundle.ITEM_STAMP))
	assert_true(kinds.has(PotBundle.ITEM_PART))
	assert_eq(kinds[0], PotBundle.ITEM_STAMP, "Stempel zuerst")
	assert_eq(kinds[1], PotBundle.ITEM_PART)
	for item: Dictionary in goods["items"]:
		if String(item["kind"]) == PotBundle.ITEM_STAMP:
			assert_lte((item["pack"] as Pack).tier, Pack.TIER_GROSS, "lose Stempel höchstens Groß")
		if String(item["kind"]) == PotBundle.ITEM_PART:
			assert_false((item["part"] as ComboPart).secret, "keine Schwarzmarkt-Module")

func test_stamps_take_a_weighted_size_and_top_takes_the_biggest() -> void:
	var budget := PotBundle.stamp_points(Pack.TYPE_DICE_MOD, Pack.TIER_GROSS)
	var tiers := {}
	for s in 40:
		tiers[(PotBundle.pick_stamp(budget, _rng(s))["pack"] as Pack).tier] = true
	assert_true(tiers.has(Pack.TIER_NORMAL) and tiers.has(Pack.TIER_GROSS), "die Größe ist gewichtet, nicht immer die höchste")
	assert_eq((PotBundle.pick_stamp(budget, _rng(), true)["pack"] as Pack).tier, Pack.TIER_GROSS)
	var small := PotBundle.pick_stamp(PotBundle.cheapest_ware(), _rng())
	assert_eq((small["pack"] as Pack).type, Pack.TYPE_NUMBER)
	assert_eq((small["pack"] as Pack).tier, Pack.TIER_NORMAL)
	assert_true(PotBundle.pick_stamp(PotBundle.cheapest_ware() - 1, _rng()).is_empty())

func test_modules_are_weighted_over_every_affordable_rarity() -> void:
	var ids := {}
	var rarities := {}
	for s in 60:
		var part: ComboPart = PotBundle.pick_part(10000, _rng(s))["part"]
		ids[part.id] = true
		rarities[part.rarity] = true
	assert_true(rarities.has(ComboPart.RARITY_COMMON), "nicht nur die höchste Rarität")
	assert_gt(ids.size(), 5, "viele verschiedene Module")
	var highest := ""
	for rarity in PotBundle.PART_RARITIES:
		for part in ComboPart.pool(false):
			if highest == "" and part.rarity == rarity:
				highest = rarity
	var top: ComboPart = PotBundle.pick_part(10000, _rng(), true)["part"]
	assert_eq(top.rarity, highest, "top nimmt die höchste Rarität des Ladens")

func test_a_big_goods_bundle_is_not_a_pile_of_copies() -> void:
	var goods := PotBundle.goods_bundle(400, _rng(5))
	var ids := {}
	var count := 0
	for item: Dictionary in goods["items"]:
		if String(item["kind"]) == PotBundle.ITEM_PART:
			ids[(item["part"] as ComboPart).id] = true
			count += 1
	assert_gt(count, 2)
	assert_gt(ids.size(), 2, "der gemeldete Fehler: zwei Module je fünfmal")

func test_modules_never_exceed_the_free_sockets() -> void:
	var goods := PotBundle.goods_bundle(400, _rng(2), 2)
	assert_eq(_kinds(goods).count(PotBundle.ITEM_PART), 2)
	assert_eq(_kinds(PotBundle.goods_bundle(400, _rng(2), 0)).count(PotBundle.ITEM_PART), 0)
	var free := run.free_socket_count()
	for i in free - 1:
		run.stash_part(ComboPart.shunt())
	assert_eq(PotBundle.part_room(run), 1)
	for s in 10:
		for bundle in PotBundle.roll(run, 300, _rng(s)):
			assert_lte(_kinds(bundle).count(PotBundle.ITEM_PART), 1, "wartende Module zählen mit")

func _legendary_charm_points() -> int:
	return PotBundle.ware_points(int(Charm.RARITY_PRICES[Charm.RARITY_LEGENDARY]))

func test_the_jackpot_fills_with_legendary_souls_and_charms() -> void:
	var value := PotBundle.soul_points(Essence.Rarity.LEGENDARY) * 2 + _legendary_charm_points() * 2
	var jackpot := PotBundle.jackpot_bundle(value, [] as Array[String], _rng())
	var kinds := _kinds(jackpot)
	assert_eq(kinds.count(PotBundle.ITEM_SOUL), 2, "Seelen und Charms im Wechsel")
	assert_eq(kinds.count(PotBundle.ITEM_CHARM), 2)
	var tradeable: Array[String] = []
	for essence in Essence.tradeable():
		tradeable.append(essence.id)
	var seen: Array[String] = []
	for item: Dictionary in jackpot["items"]:
		match String(item["kind"]):
			PotBundle.ITEM_SOUL:
				var card: Pack = item["pack"]
				assert_eq(card.essence_rarity(), int(Essence.Rarity.LEGENDARY))
				assert_true(tradeable.has(card.essence_id), "keine Schwarzmarkt-Seele")
				assert_false(seen.has(card.essence_id), "keine doppelt")
				seen.append(card.essence_id)
			PotBundle.ITEM_CHARM:
				var charm: Charm = item["charm"]
				assert_eq(charm.rarity, Charm.RARITY_LEGENDARY)
				assert_false(seen.has(charm.id), "keine doppelt")
				seen.append(charm.id)

func test_the_jackpot_charms_need_a_free_projector() -> void:
	var value := _legendary_charm_points() * 20
	var none := PotBundle.jackpot_bundle(value, [] as Array[String], _rng(), -1, 0)
	assert_false(_kinds(none).has(PotBundle.ITEM_CHARM))
	var two := PotBundle.jackpot_bundle(value, [] as Array[String], _rng(), -1, 2)
	assert_eq(_kinds(two).count(PotBundle.ITEM_CHARM), 2)

func test_below_a_legendary_the_jackpot_is_the_best_affordable_piece() -> void:
	var value := _legendary_charm_points() - 1
	var jackpot := PotBundle.jackpot_bundle(value, [] as Array[String], _rng())
	var kinds := _kinds(jackpot)
	assert_eq(kinds.count(PotBundle.ITEM_SOUL) + kinds.count(PotBundle.ITEM_CHARM), 1)
	var piece: Dictionary = jackpot["items"][0]
	assert_lte(PotBundle.item_points(piece), value)
	if String(piece["kind"]) == PotBundle.ITEM_SOUL:
		assert_eq((piece["pack"] as Pack).essence_rarity(), int(Essence.Rarity.RARE))

func test_the_jackpot_skips_owned_uniques() -> void:
	var owned: Array[String] = []
	for essence in Essence.tradeable():
		if int(essence.rarity) == int(Essence.Rarity.LEGENDARY) and essence.unique:
			owned.append(essence.id)
	for s in 20:
		var jackpot := PotBundle.jackpot_bundle(2000, owned, _rng(s))
		var again := 0
		for item: Dictionary in jackpot["items"]:
			if String(item["kind"]) == PotBundle.ITEM_SOUL and owned.has((item["pack"] as Pack).essence_id):
				again += 1
		assert_eq(again, 0, "keine gehaltene einmalige Seele")

func test_without_an_affordable_soul_or_charm_the_jackpot_is_one_ware() -> void:
	var value := mini(PotBundle.soul_points(Essence.Rarity.COMMON), PotBundle.ware_points(int(Charm.RARITY_PRICES[Charm.RARITY_COMMON]))) - 1
	var jackpot := PotBundle.jackpot_bundle(value, [] as Array[String], _rng())
	var kinds := _kinds(jackpot)
	assert_false(kinds.has(PotBundle.ITEM_SOUL))
	assert_false(kinds.has(PotBundle.ITEM_CHARM))
	assert_eq(kinds.count(PotBundle.ITEM_STAMP) + kinds.count(PotBundle.ITEM_PART), 1)

func test_never_two_equal_bundles() -> void:
	for value in range(PotBundle.cheapest_ware(), 60):
		for s in 3:
			var offers := PotBundle.roll(run, value, _rng(s))
			for a in offers.size():
				for b in range(a + 1, offers.size()):
					assert_ne(PotBundle.signature(offers[a]), PotBundle.signature(offers[b]), "Wert %d" % value)

func test_the_shown_piece_is_fixed_by_the_seed() -> void:
	var a := PotBundle.roll(run, 120, _rng(11))
	var b := PotBundle.roll(run, 120, _rng(11))
	assert_eq(a.size(), b.size())
	for i in a.size():
		assert_eq(PotBundle.signature(a[i]), PotBundle.signature(b[i]))
