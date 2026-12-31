extends GutTest
## Zusage, Stammplatz, Eröffnungspaket, Fundstufe und Zug: was Wege und Aufwertungen am Laden ändern.

const Drive := preload("res://test/stage_drive.gd")

const JOKER := "charm:house_joker"
const LADYBUG := "charm:ladybug"
const TROUT := "charm:rainbow_trout"
const HALOGEN := "essence:halogen"
const ARGON := "essence:argon"
const RELAY := "part:relay"
const SOLDER := "part:solder_joint"

func before_all() -> void:
	Prestige.ENABLED = true

func after_all() -> void:
	Prestige.ENABLED = false

func _rng(seed_value: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng

func _run(promised: Array[String] = [], perks := {}, paths := {}) -> GameRun:
	var prestige := Prestige.new()
	prestige.levels.assign(perks)
	prestige.paths.assign(paths)
	prestige.promised = promised
	for key in promised:
		prestige.paths.get_or_add(key, 2)
	var run := GameRun.new_run(prestige)
	run.money = 1000
	return run

func _ids(list: Array) -> Array:
	return list.map(func(ware: Resource) -> String: return ware.get("id"))

func _shop(run: GameRun) -> ShopController:
	var shop := ShopController.new()
	add_child_autofree(shop)
	shop.run = run
	shop.open()
	return shop

# --- Ohne alles ändert sich nichts -------------------------------------------------

## Dieselbe Folge von Aufrufen, von Hand gezogen.
func test_without_paths_the_shelf_draws_as_before() -> void:
	for s in 20:
		var run := GameRun.new_run()
		seed(s)
		var charms := []
		var available := ShopStock.without_owned(run.offerable_charms(), run.owned_charm_ids())
		for i in run.shop_charm_slots():
			var tiers := {}
			for charm in available:
				(tiers.get_or_add(int(StageRewards.CHARM_TIERS[charm.rarity]), []) as Array).append(charm)
			var pot: Array = tiers[Pack.pick_rarity(run.shop_odds(), tiers.keys())]
			# Der Versuch legt Charms mit Ausbau öfter in den Topf; Züge kostet das keine.
			for charm: Charm in pot.duplicate():
				for n in ShopStock.TRIAL_PULL - 1 if CharmWay.has(charm.id) else 0:
					pot.append(charm)
			var pick: Charm = pot.pick_random()
			ShopStock.tag_price(pick)
			available.erase(pick)
			charms.append([pick.id, pick.price])
		var packs := []
		for pack: Resource in [CardPack.roll_shop(CardPack.SORT_NUMBER, run.shop_odds()), null, null, null]:
			var ware := pack
			match packs.size():
				1:
					ware = CardPack.roll_extra(run.shop_odds())
				2:
					ware = CardPack.roll_shop(CardPack.SORT_SOUL, run.shop_odds())
				3:
					ware = ModulePack.roll_shop(run.shop_odds())
			ShopStock.tag_price(ware)
			packs.append([ware.get("display_name"), ware.get("price")])
		randf()  # der Sonderposten
		var after := randi()
		seed(s)
		var spread := ShopStock.roll(run)
		assert_eq(spread.charm_options.map(func(c: Charm) -> Array: return [c.id, c.price]), charms)
		assert_eq(spread.packs.map(func(p: Resource) -> Array: return [p.get("display_name"), p.get("price")]), packs)
		assert_eq(randi(), after, "kein Aufruf mehr und keiner weniger")

# --- Zusage ----------------------------------------------------------------------

func test_two_promised_charms_lie_held_and_the_third_moves_in() -> void:
	var run := _run([JOKER, LADYBUG, TROUT])
	var first := ShopStock.roll(run)
	assert_eq(_ids(first.charm_options.slice(0, 2)), ["house_joker", "ladybug"])
	assert_eq(first.charm_held, [true, true, false, false] as Array[bool])
	assert_eq(first.charm_options.size(), run.shop_charm_slots())
	assert_between(float(first.charm_options[0].price), 0.8 * Charm.RARITY_PRICES[Charm.RARITY_COMMON],
		1.2 * Charm.RARITY_PRICES[Charm.RARITY_COMMON])
	assert_false(_ids(ShopStock.roll(run, first).charm_options.slice(2)).has("rainbow_trout"), "nie mehr als zwei Zusagen zugleich")
	run.owned_charms.append(first.charm_options[0])
	first.charm_bought[0] = true
	var second := ShopStock.roll(run, first)
	assert_eq(_ids(second.charm_options.slice(0, 2)), ["rainbow_trout", "ladybug"])
	assert_eq(second.charm_held.slice(0, 2), [true, true])

func test_a_promise_lies_out_once_and_outlives_the_first_stage() -> void:
	var run := _run([JOKER, LADYBUG, TROUT])
	var spread := ShopStock.roll(run)
	spread.charm_held.fill(false)
	Drive.win(run)
	var next := ShopStock.roll(run, spread)
	assert_eq(next.charm_options[0].id, "rainbow_trout", "der Rest rückt auch nach der Etappe nach")
	assert_eq(next.charm_held, [true, false, false, false] as Array[bool], "die ersten zwei sind eingelöst")
	assert_true(run.open_promises(ItemPath.CHARM).is_empty())

func test_owned_charms_are_skipped() -> void:
	var run := _run([JOKER, LADYBUG])
	run.owned_charms.append(Charm.house_joker())
	var spread := ShopStock.roll(run)
	assert_eq(spread.charm_options[0].id, "ladybug")
	assert_eq(spread.charm_held, [true, false, false, false] as Array[bool])

func test_module_and_essence_wait_in_a_held_pack_of_their_rarity() -> void:
	var run := _run([HALOGEN, RELAY, ARGON, SOLDER])
	var spread := ShopStock.roll(run)
	var souls: CardPack = spread.packs[2]
	var modules: ModulePack = spread.packs[3]
	assert_eq([souls.sure, souls.rarity, modules.sure, modules.grade], ["halogen", Pack.RARITY_COMMON, "relay", Pack.RARITY_UNCOMMON])
	assert_eq(spread.pack_held, [false, false, true, true] as Array[bool])
	assert_string_contains(CardPack.info_body(souls), "Sicher: Halogen.")
	assert_string_contains(ModulePack.info_body(modules), "Sicher: Relais.")
	assert_same(ShopStock.roll(run, spread).packs[2], souls, "je Art liegt eines")
	spread.pack_bought[2] = true
	spread.pack_bought[3] = true
	var next := ShopStock.roll(run, spread)
	assert_eq([next.packs[2].get("sure"), next.packs[2].get("rarity"), next.packs[3].get("sure")], ["argon", Pack.RARITY_UNCOMMON, "solder_joint"])

func test_the_promised_essence_is_one_of_three_also_after_reshuffling() -> void:
	var run := _run([HALOGEN])
	var places := {}
	for i in 40:
		var pack := CardPack.make(CardPack.SORT_SOUL, i % 3)
		pack.sure = Essence.HALOGEN
		var choice := run.purchase_card_pack(pack, 0, _rng(i))
		for again in 2:
			var souls := choice.options.map(func(card: Pack) -> String: return card.essence_id)
			assert_eq([souls.size(), souls.count(Essence.HALOGEN)], [3, 1])
			assert_true(choice.options.any(func(card: Pack) -> bool: return card.rarity == i % 3), "eine trägt die Seltenheit des Pakets")
			places[souls.find(Essence.HALOGEN)] = true
			run.energy = 5
			assert_eq(run.reshuffle_pack_choice(choice, _rng(i + 100)), again == 0)
	assert_eq(places.size(), 3, "ihr Platz verrät nichts")

func test_the_promised_module_is_one_of_three() -> void:
	var places := {}
	for i in 40:
		var pack := ModulePack.make(i % 4)
		pack.sure = ComboPart.SOLDER_JOINT
		var parts := ModulePack.roll_contents(pack, -1, _rng(i))
		assert_eq([parts.size(), _ids(parts).count(ComboPart.SOLDER_JOINT)], [3, 1])
		assert_eq(parts.map(ModulePack.rank_of).max(), i % 4, "die Stufe des Pakets bleibt sicher")
		places[_ids(parts).find(ComboPart.SOLDER_JOINT)] = true
	assert_eq(places.size(), 3)

# --- Aufwertungen -------------------------------------------------------------------

func test_regulars_lie_free_in_the_first_shelf_only() -> void:
	var paths := {JOKER: 1, LADYBUG: 1, TROUT: 1}
	for level in [1, 2]:
		var run := _run([TROUT], {Upgrade.REGULARS: level}, paths)
		var spread := ShopStock.roll(run)
		assert_eq(spread.charm_options[0].id, "rainbow_trout")
		for i in range(1, 1 + level):
			assert_true(spread.charm_options[i].id in ["house_joker", "ladybug"], "Platz %d" % i)
		assert_eq(spread.charm_held, [true, false, false, false] as Array[bool])
		assert_eq(spread.charm_options.size(), 4)

func test_one_opening_pack_is_free() -> void:
	var run := _run([], {Upgrade.OPENING_PACK: 1})
	var shop := _shop(run)
	assert_eq(shop.pack_prices, [0, 0, 0, 0] as Array[int])
	shop.buy_pack(3)
	assert_eq(run.money, 1000)
	assert_true(shop.pack_bought[3])
	assert_gt(shop.pack_prices[0], 0, "danach gelten die Preise")
	shop.buy_pack(0)
	assert_lt(run.money, 1000)

func test_the_free_pack_ends_with_the_opening_shop() -> void:
	var run := _run([], {Upgrade.OPENING_PACK: 1})
	Drive.win(run)
	assert_false(run.opening_free_pack)
	assert_gt(ShopStock.roll(run).pack_prices[0], 0)

func test_opening_packs_are_at_least_uncommon() -> void:
	var run := _run([HALOGEN], {Upgrade.OPENING_PACK: 2})
	var spread: ShopStock.Spread = null
	for i in 40:
		spread = ShopStock.roll(run, spread)
		for pack in spread.packs:
			assert_gte(ShopController.rarity_of(pack), Pack.RARITY_UNCOMMON)
	Drive.win(run)
	assert_eq(ShopStock.pack_floor(run), Pack.RARITY_COMMON, "nur im Eröffnungsladen")

func test_more_restocks_are_free() -> void:
	var shop := _shop(_run([], {Upgrade.RESTOCK: 2}))
	for i in 3:
		assert_eq(shop.next_restock_fee(), 0)
		assert_true(shop.restock())
	assert_eq(shop.next_restock_fee(), ShopController.FLIP_FEE_BASE)
	assert_string_contains(String(shop.key_info("key_restock")["body"]), "Die ersten 3 sind")

# --- Wege ------------------------------------------------------------------------------

func test_upgraded_ware_is_drawn_three_times_as_often() -> void:
	seed(7)
	var pool: Array[Charm] = [Charm.house_joker(), Charm.ladybug(), Charm.horseshoe()]
	var parts: Array[ComboPart] = [ComboPart.solder_joint(), ComboPart.series_resistor(), ComboPart.relay()]
	var charms := 0
	var joints := 0
	var relays := 0
	for i in 6000:
		charms += 1 if ShopStock.pick_charm(pool, Stage.odds_at(0), {JOKER: 1}).id == Charm.HOUSE_JOKER else 0
		var part := ComboPart.pick_weighted(parts, null, {SOLDER: 1})
		joints += 1 if part.id == ComboPart.SOLDER_JOINT else 0
		relays += 1 if part.id == ComboPart.RELAY else 0
	assert_almost_eq(charms / 6000.0, 0.6, 0.03)
	var common := 2.0 * float(ComboPart.RARITY_WEIGHTS[ComboPart.RARITY_COMMON])
	var share := common / (common + float(ComboPart.RARITY_WEIGHTS[ComboPart.RARITY_UNCOMMON]))
	assert_almost_eq(joints / 6000.0, share * 0.75, 0.03)
	assert_almost_eq(relays / 6000.0, 1.0 - share, 0.03, "die Seltenheiten behalten ihren Anteil")

func test_modules_are_found_at_their_path_level() -> void:
	var found := {1: 2, 2: 3, 3: 3}  # der Meisterschritt behält Stufe III
	for step: int in found:
		var paths := {SOLDER: step}
		var pack := ModulePack.make(ModulePack.GRADE_COMMON)
		pack.sure = ComboPart.SOLDER_JOINT
		for part in ModulePack.roll_contents(pack, -1, _rng(step), paths):
			assert_eq(part.level, found[step] if part.id == ComboPart.SOLDER_JOINT else 1)
		var room := PotPrize.room_of(_run([], {}, paths))
		for level in [1, StageRewards.BIG_PART_LEVEL]:
			for part in StageRewards._parts_for(Pack.RARITY_COMMON, level, room, true):
				assert_eq(part.level, level + (found[step] - 1 if part.id == ComboPart.SOLDER_JOINT else 0))

func test_mastered_krypton_takes_the_camouflage_off_every_shelf() -> void:
	for step in [0, ItemPath.last("essence:krypton")]:
		var run := _run([], {}, {"essence:krypton": step})
		run.owned_pool[0].essence_id = Essence.KRYPTON
		assert_eq(_ids(run.offerable_charms()).has(Charm.CAMOUFLAGE), step == 0)
