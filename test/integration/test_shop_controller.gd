extends GutTest
## Das REGAL der Theke (ShopController) mit einem ECHTEN GameRun: es malt nichts, meldet
## Wannen, Schilder und Tasten und bucht jeden Kauf über GameRun.

var shop: ShopController
var run: GameRun

## So viele gewonnene Etappen heben die Ladenstufe auf tier.
static func _stages_for(tier: int) -> int:
	return ceili(float(tier - 1) / float(GameRun.SHOP_TIERS_PER_STAGE))

func before_each() -> void:
	run = GameRun.new_run()
	run.money = 100
	run.stages_won = _stages_for(3)
	shop = ShopController.new()
	add_child_autofree(shop)
	shop.size = SecretShopView.UNITS * 37.5
	shop.run = run
	shop.refresh()
	shop.open()

## Stellt die Paket-Plätze fest - das echte Angebot ist zufällig.
func _force_packs(list: Array) -> void:
	var typed: Array[Resource] = []
	typed.assign(list)
	shop.spread.packs = typed
	var prices: Array[int] = []
	for pack in typed:
		prices.append(ShopStock.pack_price(run, pack))
	shop.spread.pack_prices = prices
	var bought: Array[bool] = []
	bought.resize(typed.size())
	bought.fill(false)
	shop.spread.pack_bought = bought
	shop.spread.pack_held = bought.duplicate()
	shop._show()

func _force_charm_options(charms: Array) -> void:
	var typed: Array[Charm] = []
	typed.assign(charms)
	shop.spread.charm_options = typed
	var bought: Array[bool] = []
	bought.resize(typed.size())
	bought.fill(false)
	shop.spread.charm_bought = bought
	shop.spread.charm_held = bought.duplicate()
	shop._show()

## Zahlen, Material, Essenzen, Module - die festen Bahnen.
func _mixed() -> Array:
	return [CardPack.make(CardPack.SORT_NUMBER),
		CardPack.make(CardPack.SORT_MATERIAL),
		CardPack.make(CardPack.SORT_SOUL),
		ModulePack.make(ModulePack.GRADE_COMMON)]

# --- Angebot ------------------------------------------------------------------

func test_the_shelf_carries_four_charms_and_four_lanes() -> void:
	for tier in [1, 7, GameRun.TIER_MAX]:
		run.stages_won = _stages_for(tier)
		shop.open()
		assert_eq(shop.charm_options.size(), run.shop_charm_slots(), "Stufe %d: vier Charms" % tier)
		assert_eq(shop.packs.size(), GameRun.SHOP_PACK_PLACES, "Stufe %d: vier Pakete" % tier)
		assert_eq(shop.place_count(), 4)
		for seat in shop.packs.size():
			var pack: Resource = shop.packs[seat]
			if pack is Pack:
				assert_eq(GameRun.shop_pack_kind_for(seat), GameRun.LANE_EXTRA,
					"die Sonder-Stempel nur in der zweiten Bahn")
			else:
				assert_eq(GameRun.pack_kind_of(pack), GameRun.shop_pack_kind_for(seat),
					"Platz %d trägt seine Bahn" % seat)

func test_owned_charms_never_appear_again() -> void:
	run.owned_charms.append(Charm.rabbits_foot())
	for i in 10:
		shop.open()
		assert_gt(shop.charm_options.size(), 0, "das Angebot bleibt gefüllt")
		for option in shop.charm_options:
			assert_ne(option.id, Charm.RABBITS_FOOT, "besessener Charm liegt wieder aus")

func test_an_all_owned_pool_falls_back_instead_of_leaving_slots_empty() -> void:
	for charm in Charm.all():
		run.owned_charms.append(charm)
	shop.open()
	assert_gt(shop.charm_options.size(), 0, "kein leerer Platz")
	var seen := {}
	for option in shop.charm_options:
		assert_false(seen.has(option.id), "Archetyp '%s' liegt doppelt aus" % option.id)
		seen[option.id] = true

func test_the_first_won_stage_brings_a_non_common_charm() -> void:
	run.stages_won = 1
	shop.open()
	var has_premium := false
	for charm in shop.charm_options:
		if charm.rarity != Charm.RARITY_COMMON:
			has_premium = true
	assert_true(has_premium, "nach der ersten Etappe liegt immer ein besserer Charm aus")

# --- Paketkauf ----------------------------------------------------------------

func test_buying_a_card_pack_opens_it() -> void:
	_force_packs(_mixed())
	var pack: CardPack = shop.packs[0]
	var seats: Array = []
	shop.shop_pack_purchased.connect(func(seat: int) -> void: seats.append(seat))
	shop.buy_pack(0)
	assert_eq(run.money, 100 - pack.price)
	assert_eq(seats, [0], "der Kauf meldet SEINEN Platz")
	var choice := run.current_pack_choice()
	assert_not_null(choice, "gekauft ist geöffnet")
	assert_eq(choice.option_count(), PackChoice.OPTIONS)

func test_every_lane_buys_through_the_one_path() -> void:
	run.money = 500
	_force_packs(_mixed())
	var seats: Array = []
	shop.shop_pack_purchased.connect(func(seat: int) -> void: seats.append(seat))
	for seat in 4:
		shop.buy_pack(seat)
	assert_eq(run.pending_pack_choices.size(), 3, "zwei Karten- und ein Essenz-Paket")
	assert_false(run.pending_parts.is_empty(), "das Modul-Paket legt seine Module hin")
	assert_eq(seats, [0, 1, 2, 3], "EIN Signal für jede Art")

func test_pack_offer_is_single_use() -> void:
	_force_packs(_mixed())
	shop.buy_pack(0)
	var money_after: int = run.money
	shop.buy_pack(0)
	assert_eq(run.money, money_after, "nur einmal abgezogen")
	assert_true(shop.pack_bought[0], "als gekauft vermerkt")

func test_cannot_buy_pack_without_funds() -> void:
	_force_packs(_mixed())
	run.money = 0
	var denied: Array = []
	shop.purchase_denied.connect(func() -> void: denied.append(true))
	for seat in 4:
		shop.buy_pack(seat)
	assert_eq(run.money, 0, "kein Abzug bei zu wenig Geld")
	assert_null(run.current_pack_choice(), "nichts geöffnet")
	assert_eq(denied.size(), 4, "jeder Versuch klingt abgelehnt")

func test_closed_gates_sell_nothing() -> void:
	_force_packs(_mixed())
	shop.set_selling(false)
	shop.buy_pack(0)
	shop.buy_charm(0)
	assert_eq(run.money, 100, "während der Etappe verkauft das Regal nichts")
	assert_true(shop.place_sign(0)["closed"], "das Schild sagt es")
	assert_true(shop.charm_sign(0)["closed"])
	assert_true(shop.pack_buttons[0].disabled)
	assert_true(shop.charm_buttons[0].disabled)

func test_the_soul_pack_is_priced_like_a_card_pack() -> void:
	_force_packs(_mixed())
	assert_true((shop.packs[2] as CardPack).is_soul(), "die dritte Bahn trägt Essenzen")
	assert_eq(shop.pack_prices[2], ShopStock.card_pack_price(run, shop.packs[2]))

func test_bargain_hunter_discounts_every_card_pack() -> void:
	run.owned_charms.append(Charm.bargain_hunter())
	_force_packs(_mixed())
	for seat in [0, 1]:
		var pack: CardPack = shop.packs[seat]
		assert_eq(shop.pack_prices[seat], maxi(1, roundi(pack.price * 0.7)))

func test_the_module_pack_sells_even_without_a_free_socket() -> void:
	_force_packs(_mixed())
	for row in ComboRows.ROWS:
		for slot in run.socket_count(row):
			run.stash_part(ComboPart.series_resistor())
			run.install_pending_part(row, slot)
	shop.buy_pack(3)
	assert_true(shop.pack_bought[3], "volle Steckplätze sperren das Paket nicht")
	assert_false(run.pending_parts.is_empty(), "die Module warten im EINBAU")

func test_the_special_card_goes_straight_to_the_magazine() -> void:
	run.money = 999
	var list := _mixed()
	list[1] = Pack.catalyst(Pack.CATALYST_GROUND)
	_force_packs(list)
	shop.buy_pack(1)
	assert_eq(run.owned_packs.size(), 1, "die Karte liegt im Magazin")
	assert_eq(shop.pack_at(1).pack_uid, run.owned_packs[0].pack_uid)
	assert_null(run.current_pack_choice(), "keine Auswahl - sie ist eine Einzelkarte")
	assert_true(shop.pack_bought[1])

func test_the_pack_button_is_a_real_buy_button() -> void:
	_force_packs(_mixed())
	shop.pack_buttons[2].pressed.emit()
	assert_true(shop.pack_bought[2], "der Klick auf die Wanne kauft")

# --- Charmkauf ----------------------------------------------------------------

func test_buy_charm_grants_and_deducts() -> void:
	var charm := shop.charm_options[0]
	var price := ShopStock.charm_price(run, charm)
	shop.buy_charm(0)
	assert_eq(run.money, 100 - price)
	assert_true(run.owned_charm_ids().has(charm.id))
	assert_null(shop.charm_stock()[0], "verkauft liegt keine Diskette mehr")
	assert_eq(shop.charm_tag_text(0), "gekauft")

func test_charm_cannot_be_bought_twice() -> void:
	shop.buy_charm(0)
	var money_after: int = run.money
	shop.buy_charm(0)
	assert_eq(run.money, money_after)
	assert_eq(run.owned_charms.size(), 1)

func _fill_dock() -> void:
	for i in run.charm_capacity():
		run.owned_charms.append(Charm.rabbits_foot())

func test_a_full_dock_asks_which_charm_leaves() -> void:
	_fill_dock()
	_force_charm_options([Charm.cash_discount()])
	var asked: Array[int] = []
	shop.charm_swap_requested.connect(func(i: int) -> void: asked.append(i))
	shop.charm_buttons[0].pressed.emit()
	assert_eq(asked, [0] as Array[int], "der Klick fragt")
	assert_eq(run.money, 100, "gebucht ist noch nichts")
	assert_string_contains(String(shop.charm_info(0)["body"]), ShopController.SWAP_HINT)

func test_a_swap_pays_the_price_minus_the_sale_value() -> void:
	_fill_dock()
	_force_charm_options([Charm.cash_discount()])
	var price := ShopStock.charm_price(run, shop.charm_options[0])
	var value := run.charm_sell_value(1)
	assert_eq(shop.swap_cost(0, 1), price - value)
	assert_true(shop.swap_charm(0, 1))
	assert_eq(run.money, 100 - price + value)
	assert_eq(run.owned_charms.size(), run.charm_capacity(), "der Platz ist getauscht")
	assert_eq(run.owned_charms.back().id, Charm.CASH_DISCOUNT)
	assert_true(shop.charm_bought[0])

func test_the_sale_value_may_pay_for_the_swap() -> void:
	_fill_dock()
	_force_charm_options([Charm.cash_discount()])
	var price := ShopStock.charm_price(run, shop.charm_options[0])
	run.money = price - run.charm_sell_value(0)
	assert_true(shop.charm_affordable(0), "der Erlös zählt mit")
	assert_true(shop.swap_charm(0, 0))
	assert_eq(run.money, 0)

func test_a_swap_out_of_reach_books_nothing() -> void:
	_fill_dock()
	_force_charm_options([Charm.cash_discount()])
	run.money = ShopStock.charm_price(run, shop.charm_options[0]) - run.charm_sell_value(0) - 1
	var denied: Array = []
	shop.purchase_denied.connect(func() -> void: denied.append(true))
	assert_false(shop.swap_charm(0, 0))
	shop.buy_charm(0)
	assert_eq(denied.size(), 2)
	assert_false(run.owned_charm_ids().has(Charm.CASH_DISCOUNT))
	assert_false(shop.swap_charm(0, 99), "kein solcher Platz")

func test_a_dear_charm_answers_the_click_with_the_denied_sound() -> void:
	run.money = 0
	var denied: Array = []
	shop.purchase_denied.connect(func() -> void: denied.append(true))
	assert_false(shop.charm_buttons[0].disabled)
	shop.charm_buttons[0].pressed.emit()
	assert_eq(denied.size(), 1)

func test_the_charm_sign_names_the_rarity_the_disk_names_the_charm() -> void:
	var sign := shop.charm_sign(0)
	assert_eq(sign["word"], String(Lexikon.CHARM_RARITY_NAMES[shop.charm_options[0].rarity]).to_upper())
	assert_eq(sign["gem"], shop.charm_options[0].rarity_color())
	shop.buy_charm(0)
	assert_eq(shop.charm_sign(0)["word"], ShopController.CHARM_WORD, "verkauft nennt es die Bahn")

func test_cash_discount_lowers_the_second_charm_in_the_same_visit() -> void:
	_force_charm_options([Charm.cash_discount(), Charm.rabbits_foot()])
	shop.buy_charm(0)
	assert_eq(run.money, 92, "die Rabattmarke selbst kostet den vollen Preis")
	shop.buy_charm(1)
	assert_eq(run.money, 88, "der nächste Charm kostet im selben Besuch 40 % weniger")

func test_the_purchase_is_announced_before_it_is_booked() -> void:
	var owned_then: Array[int] = []
	shop.charm_purchasing.connect(func(_index: int) -> void: owned_then.append(run.owned_charms.size()))
	var before: int = run.owned_charms.size()
	shop.buy_charm(0)
	assert_eq(owned_then, [before], "die Diskette wird übergeben, BEVOR GameRun bucht")

# --- NACHSCHUB ----------------------------------------------------------------

func test_restock_replaces_the_shelf_with_a_rising_fee() -> void:
	var old_packs := shop.packs
	assert_true(shop.restock())
	assert_eq(run.money, 100, "der erste Nachschub des Besuchs ist gratis")
	assert_true(shop.restock())
	assert_eq(run.money, 96, "der zweite kostet $4")
	assert_false(shop.packs == old_packs, "neue Ware")
	assert_eq(shop.vitrine_grade(), ShopController.GRADE_RISE, "unter den Toren getauscht")
	assert_true(shop.restock())
	assert_eq(run.money, 91, "der dritte $5")

func test_restock_refills_sold_places() -> void:
	_force_packs(_mixed())
	shop.buy_pack(0)
	shop.restock()
	assert_false(shop.pack_bought[0], "ein verkaufter Platz ist neu bestückt")

func test_restock_needs_money_and_open_gates() -> void:
	shop.restock()  # der freie
	run.money = 1
	assert_false(shop.restock(), "zu wenig Geld")
	assert_eq(run.money, 1)
	run.money = 100
	shop.set_selling(false)
	assert_false(shop.restock(), "zu bei laufender Etappe")
	assert_false(bool(shop.key_state("key_restock")["enabled"]))

func test_the_fee_resets_with_the_next_visit() -> void:
	assert_eq(shop.next_restock_fee(), 0)
	shop.restock()
	assert_eq(shop.next_restock_fee(), ShopController.FLIP_FEE_BASE)
	shop.open()
	assert_eq(shop.next_restock_fee(), 0, "der neue Besuch bringt wieder einen freien")

func test_a_dear_restock_dims_but_answers() -> void:
	shop.restock()  # der freie
	run.money = 1
	run.money_changed.emit(run.money)
	var denied: Array = []
	shop.purchase_denied.connect(func() -> void: denied.append(true))
	assert_false(bool(shop.key_state("key_restock")["enabled"]))
	assert_false(shop.key_buttons["key_restock"].disabled)
	shop.key_buttons["key_restock"].pressed.emit()
	assert_eq(denied.size(), 1)
	run.add_money(10)
	assert_true(bool(shop.key_state("key_restock")["enabled"]), "nach Geldzuwachs wieder frei")

func test_restock_has_no_way_back() -> void:
	assert_false(shop.has_method("flip_back"), "Blättern zurück ist gestorben")
	assert_false("spreads" in shop, "es gibt keine Seiten mehr")

# --- Sperre je Ware ------------------------------------------------------------

func test_the_lock_key_keeps_the_whole_shelf_and_refills_sold_places() -> void:
	_force_packs(_mixed())
	shop.buy_pack(0)
	var charms := shop.charm_options.duplicate()
	var packs := shop.packs.duplicate()
	shop.toggle_lock()
	assert_eq(shop.key_state("key_lock")["text"], "GESPERRT")
	shop.open()
	assert_eq(shop.charm_options, charms, "dieselben Charms")
	assert_eq(shop.packs.slice(1), packs.slice(1), "dieselben Pakete")
	assert_false(shop.pack_bought[0], "der verkaufte Platz ist neu bestückt")
	assert_true(shop.any_held(), "die Sperre hält bis zum Kauf")

func test_one_held_ware_survives_restock_and_visit_alone() -> void:
	_force_packs(_mixed())
	var pack := shop.packs[1]
	var other := shop.packs[3]
	var charm := shop.charm_options[2]
	assert_true(shop.toggle_hold("pack", 1))
	assert_true(shop.toggle_hold("charm", 2))
	assert_true(bool(shop.place_sign(1)["locked"]))
	for i in 5:
		run.money = 100
		assert_true(shop.restock())
		assert_eq(shop.packs[1], pack)
		assert_eq(shop.charm_options[2], charm)
		assert_ne(shop.packs[3], other, "der Rest wechselt")
		var ids := shop.charm_options.map(func(c: Charm) -> String: return c.id)
		assert_eq(ids.count(charm.id), 1, "nie doppelt neben der gesperrten")
	shop.open()
	assert_eq(shop.packs[1], pack)
	assert_true(shop.is_held("charm", 2))

func test_buying_frees_the_lock() -> void:
	_force_packs(_mixed())
	shop.toggle_hold("pack", 0)
	shop.toggle_hold("charm", 0)
	shop.buy_pack(0)
	shop.buy_charm(0)
	assert_false(shop.any_held())
	assert_false(shop.toggle_hold("pack", 0), "auf leerem Platz liegt nichts zum Sperren")

func test_a_held_charm_owned_meanwhile_leaves_the_shelf() -> void:
	_force_charm_options([Charm.rabbits_foot(), Charm.cash_discount(), Charm.bargain_hunter()])
	shop.toggle_hold("charm", 0)
	run.owned_charms.append(Charm.rabbits_foot())
	shop.restock()
	assert_ne(shop.charm_options[0].id, Charm.RABBITS_FOOT)
	assert_false(shop.is_held("charm", 0))

func test_unlocking_resumes_the_reroll() -> void:
	shop.toggle_lock()
	shop.toggle_lock()
	var charms := shop.charm_options
	shop.open()
	assert_false(shop.charm_options == charms, "frisch gewürfelt")

func test_a_new_run_clears_the_lock() -> void:
	shop.toggle_lock()
	shop.run = GameRun.new_run()
	assert_false(shop.any_held())

# --- Geometrie und Schilder ------------------------------------------------------

func test_every_place_reports_its_tub_and_sign() -> void:
	_force_packs(_mixed())
	var rects := shop.place_rects()
	var plates := shop.place_plate_rects()
	for seat in 4:
		var sign: Dictionary = shop.place_sign(seat)
		assert_eq(sign["word"], ShopController.LANE_WORDS[GameRun.shop_pack_kind_for(seat)])
		assert_eq(sign["price"], ShopController.price_text(shop.pack_prices[seat]))
		assert_true(plates[seat].encloses(rects[seat]), "die Mulde liegt im Bauteil (%d)" % seat)
		assert_true(rects[seat].has_point(shop.place_anchor(seat)))

func test_the_places_stand_apart_in_one_row() -> void:
	var anchors := shop.place_anchors()
	for i in range(1, anchors.size()):
		assert_gt(anchors[i].x, anchors[i - 1].x, "Platz %d liegt rechts von seinem Nachbarn" % i)
		assert_almost_eq(anchors[i].y, anchors[0].y, 0.01)

func test_the_charm_seats_fit_the_disk() -> void:
	shop.charm_disk_px = Vector2(240, 250)
	var tubs := shop.charm_plate_rects()
	var seats := shop.charm_seat_rects()
	for i in seats.size():
		assert_true(seats[i].size.x >= 240.0 and seats[i].size.y >= 250.0)
		assert_true(tubs[i].encloses(seats[i]), "die Diskette liegt in ihrer Wanne (%d)" % i)

func test_the_sign_dims_when_the_purse_is_short() -> void:
	_force_packs(_mixed())
	run.money = 999
	assert_true(shop.place_sign(0)["affordable"])
	assert_eq(shop.place_sign(0)["price_color"], CasinoStyle.MONEY)
	run.money = 0
	assert_false(shop.place_sign(0)["affordable"], "der Geldstand gilt sofort")

func test_a_full_store_closes_card_and_soul_packs_but_not_modules() -> void:
	_force_packs(_mixed())
	run.owned_packs.clear()
	var packs: Array[Pack] = []
	for i in GameRun.STORE_CAPACITY:
		packs.append(Pack.number_pack())
	run.grant_packs(packs)
	shop._show()
	var money := run.money
	for seat in 3:
		assert_eq(shop.place_sign(seat)["price"], ShopController.STORE_FULL_TEXT)
		assert_false(shop.place_sign(seat)["affordable"])
		shop.buy_pack(seat)
		assert_false(shop.pack_bought[seat], "nichts gekauft (%d)" % seat)
	assert_eq(run.money, money, "kein Geld abgezogen")
	assert_ne(shop.place_sign(3)["price"], ShopController.STORE_FULL_TEXT, "Module bleiben kaufbar")

func test_the_place_stock_stays_index_true_across_a_purchase() -> void:
	_force_packs(_mixed())
	var before := shop.place_stock()
	shop.buy_pack(2)
	var after := shop.place_stock()
	assert_eq(after.size(), before.size())
	assert_null(after[2], "verkauft = leerer Platz")
	assert_eq(after[3], before[3], "der Nachbar rückt nicht auf")
	assert_true(shop.place_sign(2)["sold"])

func test_hit_at_names_every_part() -> void:
	assert_eq(shop.hit_at(shop.part_px("charm1").get_center())["kind"], "charm")
	assert_eq(shop.hit_at(shop.part_px("pack_sign2").get_center()), {"kind": "pack", "index": 2})
	assert_eq(shop.hit_at(shop.part_px("key_done").get_center())["key"], "key_done")
	assert_true(shop.hit_at(shop.part_px("bay0").get_center()).is_empty(),
		"die Schubfächer gehören dem Schwarzmarkt")

func test_the_display_speaks_for_every_ware() -> void:
	_force_packs(_mixed())
	assert_string_contains(String(shop.pack_info(0)["title"]), "Stempel-Paket")
	assert_eq(shop.charm_info(0)["title"], shop.charm_options[0].display_name)
	assert_string_contains(String(shop.key_info("key_restock")["title"]), "NACHSCHUB")
	shop.set_selling(false)
	assert_eq(shop.idle_info()["title"], ShopController.CLOSED_TITLE)

func test_the_bet_notice_stands_while_nothing_is_hovered() -> void:
	shop.pending_bet_notice = "Wette gewonnen"
	shop.open()
	assert_eq(shop.idle_info()["sub"], "Wette gewonnen")
	assert_string_contains(String(shop.idle_info()["status"]), "$100")
	shop.set_selling(false)
	assert_eq(shop.bet_notice, "", "mit der Etappe ist sie fort")

func test_a_new_tier_is_announced_once() -> void:
	run.stages_won = 2
	shop.open()
	assert_string_contains(String(shop.idle_info()["sub"]),
		String(ShopController.TIER_NEWS[GameRun.SHOP_SPECIAL_TIER]))
	shop.open()
	assert_eq(shop.idle_info()["sub"], ShopController.IDLE_SELLING)

# --- Fertig und Grade ------------------------------------------------------------

func test_done_emits_closed_only_while_selling() -> void:
	var heard: Array = []
	shop.closed.connect(func() -> void: heard.append(true))
	shop.press_key("key_done")
	assert_eq(heard.size(), 1)
	shop.set_selling(false)
	shop.press_key("key_done")
	assert_eq(heard.size(), 1, "zu ist FERTIG stumm")

func test_a_fresh_shop_raises_its_goods() -> void:
	assert_eq(shop.vitrine_grade(), ShopController.GRADE_RISE)

func test_a_purchase_leaves_the_shelf_standing() -> void:
	_force_packs(_mixed())
	shop.buy_pack(0)
	assert_eq(shop.vitrine_grade(), ShopController.GRADE_STAND, "ein Kauf tauscht nichts")

func test_the_price_line_is_a_pure_function() -> void:
	assert_eq(ShopController.price_text(7), "$7")
	assert_eq(ShopController.price_tint(5, 4), CasinoStyle.RED, "zu teuer")
	assert_eq(ShopController.price_tint(5, 5), CasinoStyle.MONEY)

func test_sign_words_name_each_kind() -> void:
	var words := ShopController.sign_words(CardPack.make(CardPack.SORT_SOUL, Pack.RARITY_EPIC))
	assert_eq(words["word"], ShopController._sort_word(CardPack.sort_name(CardPack.SORT_SOUL)))
	assert_eq(words["line"], "Stempel-Paket")
	assert_eq(words["grade"], "EPISCH")

