extends GutTest
## Die ESSENZ-KARTE: Sonderbestand, eine Ladung, nur genau, Ziel ist ein ganzer Würfel.

func test_every_soul_has_its_card() -> void:
	for essence in Essence.all():
		var card := Pack.essence_card(essence.id)
		assert_not_null(card, essence.id)
		assert_eq(card.essence_id, essence.id)
		assert_eq(card.display_name, essence.display_name)
		assert_null(card.stamp)
		assert_eq(card.charges, 1)
		assert_eq(card.charges_max, 1)
		assert_true(card.targets_die())
		assert_true(card.needs_placement())
		assert_false(card.blind_allowed(), "nur genau")
		assert_eq(Pack.shelf_of(card), Pack.SHELF_ESSENCE)
		assert_eq(card.price, int(Pack.ESSENCE_CARD_PRICES[essence.rarity]))
		assert_eq(Pack.stamp_line(card), "Essenz · 1 Ladung", "die Seltenheit steht im Titel, nicht doppelt")
		assert_eq(Essence.rarity_name(essence.rarity), Pack.rarity_name(card.rarity), "EIN Wort je Seltenheit")
	assert_null(Pack.essence_card("gibt_es_nicht"))
	assert_false(Pack.number_pack().targets_die())

func test_soul_cards_are_no_stake_and_no_shelf_ware() -> void:
	assert_false(Pack.regular(Pack.essence_card(Essence.NEON)))

func test_soul_cards_are_their_own_sort_before_the_specials_the_rarest_first() -> void:
	var run := GameRun.new_run()
	var legendary := ""
	var common := ""
	for essence in Essence.tradeable():
		if legendary == "" and essence.rarity == Essence.Rarity.LEGENDARY:
			legendary = essence.id
		if common == "" and essence.rarity == Essence.Rarity.COMMON:
			common = essence.id
	run.grant_pack(Pack.essence_card(legendary))
	run.grant_pack(Pack.essence_card(common))
	run.grant_pack(Pack.operator_pack(StampNet.OP_MIRROR))
	run.grant_pack(Pack.catalyst(Pack.CATALYST_GROUND))
	run.grant_pack(Pack.number_pack())
	var specials: Array[Pack] = []
	for pack in run.owned_packs:
		if Pack.shelf_rank(pack) >= 2:
			specials.append(pack)
	assert_eq(specials.size(), 4)
	assert_eq(specials[0].essence_id, legendary)
	assert_eq(specials[1].essence_id, common)
	assert_eq([Pack.shelf_of(specials[2]), Pack.shelf_of(specials[3])], [Pack.SHELF_SPECIAL, Pack.SHELF_SPECIAL])

func test_the_unique_lock_counts_cards_and_dice() -> void:
	var run := GameRun.new_run()
	var unique := ""
	for essence in Essence.tradeable():
		if essence.unique:
			unique = essence.id
			break
	assert_ne(unique, "")
	assert_false(run.owned_essence_ids().has(unique))
	run.grant_pack(Pack.essence_card(unique))
	assert_true(run.owned_essence_ids().has(unique), "als Karte im Magazin")
	assert_false(run.pool_essence_ids().has(unique), "im Vorrat noch nicht")
	run.owned_packs.clear()
	run.owned_pool[0].set_essence(unique)
	assert_true(run.owned_essence_ids().has(unique), "auf einem Würfel")
	var card_pack := CardPack.make(CardPack.SORT_SOUL, Pack.RARITY_LEGENDARY)
	for i in 200:
		for card in DiceOffer.roll_soul_cards(card_pack, run.owned_essence_ids()):
			assert_ne(card.essence_id, unique, "ein besessenes Unikat liegt nicht mehr aus")

func test_set_essence_is_the_one_write_and_returns_the_old() -> void:
	var die := DieDefinition.standard()
	assert_eq(die.set_essence(Essence.NEON), "")
	assert_eq(die.set_essence(Essence.ARGON), Essence.NEON)
	assert_eq(die.essence_id, Essence.ARGON)
