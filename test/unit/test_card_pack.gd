extends GutTest
## Die KARTEN-PAKETE des Ladens: drei Optionen, eine Wahl, Güte, Garantien, Preise -
## und das SEELEN-Paket (drei Seelen-Stempel, die Güte hebt die Seltenheit).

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
		for pack_quality in CardPack.qualities_of(pack_sort):
			var card_pack := CardPack.make(pack_sort, pack_quality)
			var cards := CardPack.roll_contents(card_pack, _rng(pack_quality + 1))
			assert_eq(cards.size(), 3, "%s / %d" % [pack_sort, pack_quality])

func test_shop_packs_carry_a_known_quality() -> void:
	for i in 60:
		var pack := CardPack.roll_shop(_rng(i))
		assert_true(CardPack.qualities_of(pack.sort).has(pack.quality))

func test_one_pack_sort_per_card_sort() -> void:
	assert_eq(_card_sorts().size(), Pack.SHELF_ORDER.size(), "je Kartensorte ein Paket")
	assert_false(CardPack.SORTS.has("mixed"), "kein Misch-Paket mehr")
	for i in 40:
		assert_true(_card_sorts().has(CardPack.roll_shop().sort), "Seelen haben ihre eigene Bahn")

## Die vorderste Karte steht fest und ist IMMER Option 0 - auch nach einem neuen Wurf.
func test_the_front_card_is_always_the_first_option() -> void:
	for pack_sort: String in _card_sorts():
		for seed_value in 20:
			var card_pack := CardPack.make(pack_sort, CardPack.QUALITY_FINE)
			var shown := card_pack.front_card(_rng(seed_value))
			assert_eq(card_pack.front_card(), shown, "einmal gewürfelt, dann fest")
			var face := StampShapeView.face_of(shown)
			var first := CardPack.roll_contents(card_pack, _rng(seed_value + 100))
			var again := CardPack.roll_contents(card_pack, _rng(seed_value + 200))
			assert_eq(first[0], shown, "%s: Option 0 ist die sichtbare Karte" % pack_sort)
			assert_eq(again[0], shown, "auch nach Neu mischen")
			assert_eq(StampShapeView.face_of(shown), face, "und sie bleibt, wie sie ist")
			assert_eq(Pack.shelf_of(shown), _shelf_of_sort(pack_sort), "ihre Sorte")

func _shelf_of_sort(pack_sort: String) -> String:
	if not CardPack.SORT_TYPES.has(pack_sort):
		return Pack.SHELF_SPECIAL
	return Pack.shelf_for_pack_type(String(CardPack.SORT_TYPES[pack_sort]))

func test_the_front_card_survives_a_copy_of_the_pack() -> void:
	var card_pack := CardPack.make(CardPack.SORT_MATERIAL)
	var shown := card_pack.front_card()
	assert_eq((card_pack.duplicate() as CardPack).front_card(), shown, "der Kauf kopiert das Paket")

func test_special_packs_hold_only_special_cards() -> void:
	for seed_value in 40:
		for card in CardPack.roll_contents(CardPack.make(CardPack.SORT_SPECIAL), _rng(seed_value)):
			assert_eq(Pack.shelf_of(card), Pack.SHELF_SPECIAL, "nur Sonderbestand")
	assert_eq(CardPack.make(CardPack.SORT_SPECIAL, CardPack.QUALITY_ROYAL).quality,
		CardPack.QUALITY_STANDARD, "das Sonder-Paket gibt es nur in Standard")
	assert_eq(CardPack.make(CardPack.SORT_SPECIAL).guaranteed_rarity(), -1,
		"Sonder-Stempel tragen ihre feste Seltenheit, also keine Garantie")

func test_regular_sorts_hold_only_their_own_cards() -> void:
	var expected := {CardPack.SORT_NUMBER: Pack.TYPE_NUMBER,
		CardPack.SORT_MATERIAL: Pack.TYPE_MATERIAL}
	for pack_sort: String in expected:
		for seed_value in 30:
			for card in CardPack.roll_contents(CardPack.make(pack_sort), _rng(seed_value)):
				assert_eq(card.type, String(expected[pack_sort]), pack_sort)
				assert_false(card.is_catalyst() or card.is_operator(), "keine Sonderware")

func test_royal_keeps_its_guarantee_among_the_options() -> void:
	assert_eq(CardPack.make(CardPack.SORT_NUMBER, CardPack.QUALITY_FINE).guaranteed_rarity(), -1)
	for pack_sort: String in [CardPack.SORT_NUMBER, CardPack.SORT_MATERIAL]:
		for seed_value in 60:
			var royal := CardPack.roll_contents(CardPack.make(pack_sort, CardPack.QUALITY_ROYAL),
				_rng(seed_value + 1000))
			assert_true(_max_rarity(royal) >= Pack.RARITY_EPIC, "Royal: eine ab episch")

## Die Gewichte je Güte sind die Tabelle: Standard 70/25/5/0, Edel 40/40/17/3, Royal 15/40/35/10.
func test_quality_rarity_weights_are_the_table() -> void:
	assert_eq(CardPack.QUALITY_RARITY_WEIGHTS, [[70, 25, 5, 0], [40, 40, 17, 3], [15, 40, 35, 10]])

func test_quality_lifts_the_card_rarity() -> void:
	var sums := [0, 0, 0]
	for pack_quality in CardPack.QUALITIES:
		for seed_value in 200:
			for card in CardPack.roll_contents(CardPack.make(CardPack.SORT_NUMBER, pack_quality),
					_rng(seed_value)):
				sums[pack_quality] += card.rarity
	assert_gt(sums[1], sums[0], "Edel seltener als Standard")
	assert_gt(sums[2], sums[1], "Royal seltener als Edel")

## Standard gibt nie Legendäres.
func test_standard_never_mints_legendary() -> void:
	for seed_value in 150:
		for pack_sort: String in [CardPack.SORT_NUMBER, CardPack.SORT_MATERIAL]:
			var cards := CardPack.roll_contents(CardPack.make(pack_sort), _rng(seed_value))
			assert_lt(_max_rarity(cards), Pack.RARITY_LEGENDARY, pack_sort)

func _max_rarity(cards: Array[Pack]) -> int:
	var best := -1
	for card in cards:
		best = maxi(best, card.rarity)
	return best

func test_no_duplicate_card_inside_one_pack() -> void:
	for seed_value in 60:
		var cards := CardPack.roll_contents(CardPack.make(CardPack.SORT_MATERIAL,
			CardPack.QUALITY_ROYAL), _rng(seed_value))
		var keys := {}
		for card in cards:
			keys[CardPack.content_key(card)] = true
		assert_eq(keys.size(), cards.size(), "keine Dublette (Seed %d)" % seed_value)

## Die Preise Zahl für Zahl: Sorte, dann Güte Standard/Edel/Royal (Sonder nur Standard).
func test_prices_are_the_table() -> void:
	var expected := {
		CardPack.SORT_NUMBER: [9, 12, 17],
		CardPack.SORT_MATERIAL: [11, 15, 21],
		CardPack.SORT_SPECIAL: [25],
		CardPack.SORT_SOUL: [27, 46, 76],
	}
	for pack_sort: String in expected:
		var row: Array = expected[pack_sort]
		assert_eq(CardPack.qualities_of(pack_sort).size(), row.size(), pack_sort)
		for pack_quality in row.size():
			assert_eq(CardPack.price_of(pack_sort, pack_quality), int(row[pack_quality]),
				"%s / %d" % [pack_sort, pack_quality])
			assert_eq(CardPack.make(pack_sort, pack_quality).price, int(row[pack_quality]))

func test_names_and_info_never_tell_the_contents() -> void:
	assert_eq(CardPack.make(CardPack.SORT_SPECIAL).display_name, CardPack.sort_name(CardPack.SORT_SPECIAL))
	assert_eq(CardPack.make(CardPack.SORT_MATERIAL, CardPack.QUALITY_FINE).display_name,
		"%s · Edel" % CardPack.sort_name(CardPack.SORT_MATERIAL))
	var info := CardPack.info_body(CardPack.make(CardPack.SORT_NUMBER, CardPack.QUALITY_ROYAL))
	assert_string_contains(info, CardPack.CHOICE_LINE)
	assert_string_contains(info, "ab episch")
	assert_false(info.contains("Kolossal") or info.contains("Groß"), "keine Größen mehr")
	assert_false(info.contains("Glück"), "kein Glück mehr")

## Die Gewichte der Stempel-Bahnen im Laden: Zahlen 18, Material 12, Sonder 4.
func test_shop_sort_weights_are_the_table() -> void:
	assert_eq(CardPack.SHOP_SORT_WEIGHTS, {CardPack.SORT_NUMBER: 18, CardPack.SORT_MATERIAL: 12,
		CardPack.SORT_SPECIAL: 4})
	var seen := {}
	for i in 200:
		seen[CardPack.roll_shop(_rng(i)).sort] = true
	assert_eq(seen.size(), 3, "jede Sorte kommt vor")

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
	return DiceOffer.roll_soul_cards(card_pack, owned, 0, _rng(seed_value))

func test_a_soul_pack_holds_three_soul_cards_pick_one() -> void:
	var card_pack := CardPack.make(CardPack.SORT_SOUL)
	assert_true(card_pack.is_soul())
	assert_null(card_pack.front_card(), "das Seelen-Paket zeigt keine Karte")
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

func _rarity_sum(pack_quality: int) -> int:
	var total := 0
	for seed_value in 200:
		for card in _souls(CardPack.make(CardPack.SORT_SOUL, pack_quality), seed_value):
			total += card.essence_rarity()
	return total

func test_quality_lifts_the_rarity() -> void:
	var standard := _rarity_sum(CardPack.QUALITY_STANDARD)
	var fine := _rarity_sum(CardPack.QUALITY_FINE)
	var royal := _rarity_sum(CardPack.QUALITY_ROYAL)
	assert_gt(fine, standard, "Edel hebt")
	assert_gt(royal, standard, "Royal hebt")

func test_royal_guarantees_an_epic() -> void:
	for seed_value in 100:
		var best := -1
		for card in _souls(CardPack.make(CardPack.SORT_SOUL, CardPack.QUALITY_ROYAL), seed_value):
			best = maxi(best, card.essence_rarity())
		assert_true(best >= int(Essence.Rarity.EPIC), "Seed %d" % seed_value)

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

func test_the_soul_market_lifts_the_shop_souls() -> void:
	var plain := 0
	var lifted := 0
	var card_pack := CardPack.make(CardPack.SORT_SOUL)
	for seed_value in 150:
		for card in DiceOffer.roll_soul_cards(card_pack, [], 0, _rng(seed_value)):
			plain += card.essence_rarity()
		for card in DiceOffer.roll_soul_cards(card_pack, [], 1, _rng(seed_value)):
			lifted += card.essence_rarity()
	assert_gt(lifted, plain)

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
