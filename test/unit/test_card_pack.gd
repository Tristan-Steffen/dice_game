extends GutTest
## Die PAKETE des Ladens: Sorte und Seltenheit, drei Optionen, Zusagen, Preise -
## und das SEELEN-Paket.

## Die Regal-Sorten (das Seelen-Paket würfelt DiceOffer).
func _card_sorts() -> Array:
	var out: Array = CardPack.SORTS.duplicate()
	out.erase(CardPack.SORT_SOUL)
	return out

func _rng(seed_value: int) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng

func test_every_card_pack_shows_three_options() -> void:
	assert_eq(CardPack.OPTIONS, 3)
	for pack_sort: String in _card_sorts():
		for rarity in CardPack.rarities_of(pack_sort):
			var cards := CardPack.roll_contents(CardPack.make(pack_sort, rarity), _rng(rarity + 1))
			assert_eq(cards.size(), 3, "%s / %d" % [pack_sort, rarity])

func test_one_pack_sort_per_card_sort() -> void:
	assert_eq(_card_sorts().size(), Pack.SHELF_ORDER.size(), "je Kartensorte ein Paket")

## Zahlen und Material: alle in der Seltenheit des Pakets, höchstens EINE genau eine Stufe höher.
func test_regular_packs_keep_their_rarity_with_at_most_one_step_up() -> void:
	for pack_sort: String in [CardPack.SORT_NUMBER, CardPack.SORT_MATERIAL]:
		for rarity in Pack.RARITIES:
			var stepped := 0
			for seed_value in 200:
				var higher := 0
				for card in CardPack.roll_contents(CardPack.make(pack_sort, rarity), _rng(seed_value)):
					assert_between(card.rarity, rarity, mini(rarity + 1, Pack.RARITY_LEGENDARY))
					assert_eq(card.type, String(CardPack.SORT_TYPES[pack_sort]))
					higher += int(card.rarity > rarity)
				assert_lte(higher, 1)
				stepped += higher
			if rarity == Pack.RARITY_LEGENDARY:
				assert_eq(stepped, 0)
			else:
				assert_between(stepped, 5, 45, "rund jedes zehnte Paket")

func test_a_number_pack_shows_each_phenotype_once() -> void:
	for rarity in Pack.RARITIES:
		for seed_value in 40:
			var cards := CardPack.roll_contents(CardPack.make(CardPack.SORT_NUMBER, rarity), _rng(seed_value))
			var kinds := [BossStamp.PHENO_NORMAL, BossStamp.PHENO_BIG, BossStamp.PHENO_TALL]
			for i in 3:
				var recipe := BossStamp.number_recipe(kinds[i], cards[i].rarity)
				var mags: Vector2i = recipe["magnitude"]
				var sizes: Vector2i = recipe["size"]
				assert_between(int(cards[i].stamp.cell_at(0)["value"]), mags.x, mags.y, kinds[i])
				assert_between(cards[i].stamp.size(), sizes.x, sizes.y, kinds[i])

func test_a_material_pack_shows_three_materials() -> void:
	for seed_value in 80:
		var ids := {}
		for card in CardPack.roll_contents(CardPack.make(CardPack.SORT_MATERIAL), _rng(seed_value)):
			ids[card.stamp.cell_at(0)["id"]] = true
		assert_eq(ids.size(), 3, "Seed %d" % seed_value)

## Sonder: ein Stück in der Seltenheit des Pakets, keine Dublette; nur das seltene Paket weicht
## nach oben aus, weil der Katalog zwei seltene Stücke hat.
func test_special_packs_hold_one_of_their_rarity() -> void:
	assert_eq(CardPack.rarities_of(CardPack.SORT_SPECIAL),
		[Pack.RARITY_RARE, Pack.RARITY_EPIC, Pack.RARITY_LEGENDARY] as Array[int])
	for rarity in CardPack.rarities_of(CardPack.SORT_SPECIAL):
		for seed_value in 60:
			var cards := CardPack.roll_contents(CardPack.make(CardPack.SORT_SPECIAL, rarity), _rng(seed_value))
			var names := {}
			var hit := false
			for card in cards:
				names[card.display_name] = true
				hit = hit or card.rarity == rarity
				assert_eq(Pack.shelf_of(card), Pack.SHELF_SPECIAL, "nur Sonderbestand")
				assert_lte(card.rarity, maxi(rarity, Pack.RARITY_EPIC))
			assert_true(hit, "eines ist sicher")
			assert_eq(names.size(), 3, "keine Dublette")

func test_the_special_rarity_table_matches_the_cards() -> void:
	for key: String in Pack.SPECIAL_ROLL_WEIGHTS:
		assert_eq(Pack.special_by_key(key).rarity, Pack.special_rarity(key), key)

func test_prices_are_the_table() -> void:
	var expected := {
		CardPack.SORT_NUMBER: [6, 12, 20, 34],
		CardPack.SORT_MATERIAL: [8, 15, 24, 38],
		CardPack.SORT_SPECIAL: [18, 18, 25, 34],
		CardPack.SORT_SOUL: [20, 32, 50, 76],
	}
	for pack_sort: String in expected:
		for rarity in Pack.RARITIES:
			assert_eq(CardPack.price_of(pack_sort, rarity), int(expected[pack_sort][rarity]), pack_sort)
			assert_eq(CardPack.make(pack_sort, rarity).price, int(expected[pack_sort][rarity]))

## Bezahlt wird die Wahl: ein Paket kostet mehr als der lose Stempel derselben Seltenheit.
func test_a_pack_costs_more_than_its_loose_stamp() -> void:
	for pack_sort: String in CardPack.SORT_TYPES:
		for rarity in Pack.RARITIES:
			assert_gt(CardPack.price_of(pack_sort, rarity), Pack.rarity_price(CardPack.SORT_TYPES[pack_sort], rarity))

func test_names_and_info_never_tell_the_contents() -> void:
	assert_eq(CardPack.make(CardPack.SORT_NUMBER).display_name, "Zahlen-Paket")
	assert_eq(CardPack.make(CardPack.SORT_MATERIAL, Pack.RARITY_LEGENDARY).display_name, "Material-Paket · Legendär")
	for pack_sort: String in CardPack.SORTS:
		for rarity in CardPack.rarities_of(pack_sort):
			var info := CardPack.info_body(CardPack.make(pack_sort, rarity))
			assert_string_contains(info, CardPack.CHOICE_LINE)
			assert_string_contains(info, Pack.rarity_name(rarity))
			assert_false(info.contains("Multiplikator"), "Faktoren liegen nur im Sonderbestand")

func test_the_shelf_gets_rarer_with_the_tier() -> void:
	for pack_sort: String in CardPack.SORTS:
		var low := CardPack.shop_weights(pack_sort, 1)
		var high := CardPack.shop_weights(pack_sort, GameRun.TIER_MAX)
		assert_eq(low, CardPack.SHOP_WEIGHTS[pack_sort])
		for i in low.size():
			assert_gte(float(high[i]), 0.0)
		assert_gte(float(high[3]), float(low[3]), pack_sort)
		for seed_value in 40:
			var pack := CardPack.roll_shop(pack_sort, 1, _rng(seed_value))
			assert_eq(pack.sort, pack_sort)
			assert_true(CardPack.rarities_of(pack_sort).has(pack.rarity))

func test_the_second_lane_holds_material_and_sometimes_special() -> void:
	var seen := {CardPack.SORT_MATERIAL: 0, CardPack.SORT_SPECIAL: 0}
	for i in 400:
		seen[CardPack.roll_extra(1, _rng(i)).sort] += 1
	assert_between(int(seen[CardPack.SORT_SPECIAL]), 60, 140, "rund ein Viertel")

func test_bargain_hunter_works_on_packs() -> void:
	var ids: Array[String] = [Charm.BARGAIN_HUNTER]
	assert_eq(CharmEffects.pack_price(20, "", ids), 14, "30 % weniger")

## Die Debug-Lieferung würfelt auf hoher Stufe deutlich mehr seltene Karten als auf Stufe 1.
func test_debug_cards_roll_at_the_given_tier() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var cards := GameRun.debug_cards(60, GameRun.TIER_MAX, rng)
	assert_eq(cards.size(), 120, "je Sorte 60: Zahlen und Material")
	var big := 0
	for card in cards:
		if card.rarity > Pack.RARITY_COMMON:
			big += 1
	rng.seed = 7
	var low := 0
	for card in GameRun.debug_cards(60, 1, rng):
		if card.rarity > Pack.RARITY_COMMON:
			low += 1
	assert_gt(big, low)

# --- Das SEELEN-PAKET ---------------------------------------------------------------

func _souls(card_pack: CardPack, seed_value: int, owned: Array[String] = []) -> Array[Pack]:
	return DiceOffer.roll_soul_cards(card_pack, owned, _rng(seed_value))

func test_a_soul_pack_holds_three_soul_cards_pick_one() -> void:
	var card_pack := CardPack.make(CardPack.SORT_SOUL)
	assert_true(card_pack.is_soul())
	assert_true(CardPack.roll_contents(card_pack).is_empty(), "den Inhalt würfelt core/")
	assert_string_contains(CardPack.info_body(card_pack), CardPack.CHOICE_LINE)
	for seed_value in 60:
		var cards := _souls(card_pack, seed_value)
		assert_eq(cards.size(), 3)
		var ids := {}
		for card in cards:
			assert_true(card.targets_die())
			assert_false(Essence.by_id(card.essence_id).secret, "keine Schwarzmarkt-Seele im Laden")
			ids[card.essence_id] = true
		assert_eq(ids.size(), 3, "ohne Dublette")
	var run := GameRun.new_run()
	run.money = 200
	var choice := run.purchase_card_pack(card_pack, card_pack.price)
	assert_eq(choice.options.size(), 3)
	assert_eq(choice.picks, 1)
	assert_true(choice.is_souls())
	var booked := run.confirm_pack_choice(choice, [2])
	assert_eq((booked["cards"] as Array).size(), 1)
	assert_true(run.owned_packs.has(choice.options[2]))

func test_a_soul_pack_holds_one_of_its_rarity_and_none_above() -> void:
	for rarity in Pack.RARITIES:
		for seed_value in 60:
			var best := -1
			for card in _souls(CardPack.make(CardPack.SORT_SOUL, rarity), seed_value):
				best = maxi(best, card.essence_rarity())
			assert_eq(best, rarity, "Seed %d" % seed_value)

func test_the_back_room_pack_starts_at_rare_and_knows_secret_souls() -> void:
	var card_pack := CardPack.secret_soul_pack()
	assert_true(card_pack.secret)
	assert_string_contains(card_pack.display_name, CardPack.SECRET_NAME)
	var secret := false
	for seed_value in 200:
		for card in _souls(card_pack, seed_value):
			assert_true(card.essence_rarity() >= int(Essence.Rarity.RARE), "ab selten")
			secret = secret or Essence.by_id(card.essence_id).secret
	assert_true(secret, "Schwarzmarkt-Seelen eingeschlossen")

## Lose Quellen nennen ihre Seltenheit: eine Wette zahlt die höchste, die ihr Wert trägt.
func test_bet_cards_take_the_best_affordable_rarity() -> void:
	for template: Dictionary in SideBet.TEMPLATES:
		var bet := SideBet._from_template(template)
		bet.payout_kind = SideBet.Payout.PACKS
		for factor in [1.0, 2.0, 5.0]:
			var rarity := bet.reward_rarity(factor)
			assert_lte(bet.card_price(rarity), maxi(bet.payout_value(factor), bet.card_price(Pack.RARITY_COMMON)))
			if rarity < Pack.RARITY_LEGENDARY:
				assert_gt(bet.card_price(rarity + 1), bet.payout_value(factor))
			for card in bet.reward_cards(factor):
				assert_eq(card.rarity, rarity)
