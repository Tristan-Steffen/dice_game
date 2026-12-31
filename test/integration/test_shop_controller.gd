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
	run.money = 1000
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
			assert_true(option.id != Charm.RABBITS_FOOT or option.way != "", "besessener Charm liegt wieder aus")

func test_an_all_owned_pool_falls_back_instead_of_leaving_slots_empty() -> void:
	for charm in Charm.all():
		run.owned_charms.append(charm)
	shop.open()
	assert_gt(shop.charm_options.size(), 0, "kein leerer Platz")
	var seen := {}
	for option in shop.charm_options:
		assert_false(seen.has(option.id), "Archetyp '%s' liegt doppelt aus" % option.id)
		seen[option.id] = true

# --- Paketkauf ----------------------------------------------------------------

func test_buying_a_card_pack_opens_it() -> void:
	_force_packs(_mixed())
	var pack: CardPack = shop.packs[0]
	var seats: Array = []
	shop.shop_pack_purchased.connect(func(seat: int) -> void: seats.append(seat))
	shop.buy_pack(0)
	assert_eq(run.money, 1000 - pack.price)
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
	assert_eq(run.money, 1000, "während der Etappe verkauft das Regal nichts")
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
	assert_eq(run.money, 1000 - price)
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
	assert_eq(run.money, 1000, "gebucht ist noch nichts")
	assert_string_contains(String(shop.charm_info(0)["body"]), ShopController.SWAP_HINT)

func test_a_swap_pays_the_price_minus_the_sale_value() -> void:
	_fill_dock()
	_force_charm_options([Charm.cash_discount()])
	var price := ShopStock.charm_price(run, shop.charm_options[0])
	var value := run.charm_sell_value(1)
	assert_eq(shop.swap_cost(0, 1), price - value)
	assert_true(shop.swap_charm(0, 1))
	assert_eq(run.money, 1000 - price + value)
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
	assert_eq(run.money, 982, "die Rabattmarke selbst kostet den vollen Preis")
	shop.buy_charm(1)
	assert_eq(run.money, 977, "der nächste Charm kostet im selben Besuch 40 % weniger")

func test_the_purchase_is_announced_before_it_is_booked() -> void:
	var owned_then: Array[int] = []
	shop.charm_purchasing.connect(func(_index: int) -> void: owned_then.append(run.owned_charms.size()))
	var before: int = run.owned_charms.size()
	shop.buy_charm(0)
	assert_eq(owned_then, [before], "die Diskette wird übergeben, BEVOR GameRun bucht")

# --- Ausbau eigener Charms ----------------------------------------------------

## Der Hausjoker steckt, seine Richtung way liegt auf Platz 0.
func _lay(way: String, dock: Array = [Charm.house_joker()]) -> Charm:
	run.owned_charms.assign(dock)
	_force_charm_options([Charm.cash_discount(), Charm.bargain_hunter()])
	ShopStock.lay_way(run, shop.spread, 0, way)
	shop._show()
	return shop.charm_options[0]

func test_an_upgrade_is_bought_with_one_click_at_a_full_dock() -> void:
	var dock: Array = [Charm.cash_discount(), Charm.house_joker()]
	while dock.size() < run.charm_capacity():
		dock.append(Charm.ladybug())
	var offer := _lay(CharmWay.JOKER_CRIT, dock)
	var price := ShopStock.charm_price(run, offer)
	var asked: Array = []
	var flying: Array = []
	shop.charm_swap_requested.connect(func(i: int) -> void: asked.append(i))
	shop.charm_purchasing.connect(func(i: int) -> void: flying.append([i, run.owned_charms[1].way]))
	shop.charm_buttons[0].pressed.emit()
	assert_eq(asked, [], "keine Frage, welcher Charm weicht")
	assert_eq(flying, [[0, ""]], "gemeldet, bevor gebucht ist")
	assert_eq(run.money, 1000 - price)
	assert_eq(run.owned_charms.size(), dock.size())
	assert_same(run.owned_charms[1], offer, "am selben Platz")
	assert_eq(run.ways_bought, [CharmWay.JOKER_CRIT] as Array[String])
	assert_null(shop.charm_stock()[0])
	assert_eq(shop.charm_tag_text(0), "gekauft")
	assert_false(shop.charm_sign(0).has("state"), "verkauft, nicht verfallen")

func test_a_dear_upgrade_books_nothing() -> void:
	var offer := _lay(CharmWay.JOKER_CRIT)
	run.money = ShopStock.charm_price(run, offer) - 1
	var denied: Array = []
	shop.purchase_denied.connect(func() -> void: denied.append(true))
	assert_false(shop.charm_affordable(0))
	assert_false(bool(shop.charm_sign(0)["affordable"]))
	var before := run.money
	shop.charm_buttons[0].pressed.emit()
	assert_eq(denied.size(), 1)
	assert_eq([run.money, run.owned_charms[0].way, shop.charm_bought[0]], [before, "", false])
	run.money += 1
	assert_true(shop.charm_affordable(0), "bezahlen genügt")

func test_the_upgrade_sign_wears_the_rarity_of_its_way() -> void:
	var offer := _lay(CharmWay.JOKER_CRIT)
	var sign := shop.charm_sign(0)
	assert_eq(sign["word"], ShopController.WAY_WORD)
	assert_eq(sign["gem"], Charm.RARITY_COLORS[Charm.RARITY_EPIC])
	assert_ne(sign["gem"], offer.rarity_color(), "nicht die des Charms")
	assert_eq(sign["price"], ShopController.price_text(ShopStock.charm_price(run, offer)))

func test_the_upgrade_info_says_now_then_and_never_again() -> void:
	_lay(CharmWay.JOKER_CRIT)
	var info := shop.charm_info(0)
	assert_eq(info["title"], "Hausjoker · AUSBAU · EPISCH")
	var lines := String(info["body"]).split("\n")
	assert_eq(lines[0], "Krit ×2.")
	assert_eq(lines[1], "Bisher: +4 Mult.")
	assert_string_starts_with(lines[2], "Danach nicht mehr: +20 Mult (selten).")
	assert_string_contains(lines[2], ShopController.HOLD_HINT)
	while not run.charms_full():
		run.owned_charms.append(Charm.ladybug())
	assert_false(String(shop.charm_info(0)["body"]).contains(ShopController.SWAP_HINT), "kein Tausch")
	assert_false(shop.can_swap(0, 0))
	assert_eq(shop.way_target(0), 0)
	assert_eq(shop.way_target(1), -1, "ein gewöhnlicher Charm meint keinen Projektor")

func test_a_middle_click_ignores_and_takes_it_back() -> void:
	_force_charm_options([Charm.rabbits_foot(), Charm.cash_discount()])
	assert_string_contains(String(shop.charm_info(0)["body"]), ShopController.IGNORE_HINT)
	assert_true(shop.toggle_ignore(0))
	assert_null(shop.charm_stock()[0])
	assert_eq(shop.charm_sign(0)["state"], ShopController.IGNORED_TEXT)
	assert_eq(shop.charm_info(0)["title"], "Hasenpfote · IGNORIERT")
	assert_false(shop.can_hold("charm", 0))
	var money := run.money
	shop.buy_charm(0)
	assert_eq(run.money, money, "nicht mehr käuflich")
	assert_true(shop.toggle_ignore(0))
	assert_not_null(shop.charm_stock()[0])
	assert_true(run.ignored.is_empty())
	shop.buy_charm(1)
	assert_false(shop.toggle_ignore(1), "Gekauftes läßt sich nicht ignorieren")
	shop.toggle_ignore(0)
	shop.restock()
	assert_not_null(shop.charm_stock()[0], "der Nachschub füllt den Platz")
	assert_false(shop.is_ignored(0))
	shop.set_selling(false)
	assert_false(shop.toggle_ignore(0), "nur bei offenem Laden")

func test_a_plain_charm_names_both_ways() -> void:
	_force_charm_options([Charm.house_joker(), Charm.ladybug()])
	assert_string_contains(String(shop.charm_info(0)["body"]), PathText.ways_text(Charm.house_joker()))
	assert_string_contains(String(shop.charm_info(0)["body"]), ShopController.HOLD_HINT)
	assert_false(String(shop.charm_info(1)["body"]).contains("Ausbau"), "ohne Ausbau kein Wort davon")

## Alle 24 Angebote und jeder Charm, auch am vollen Dock, bleiben auf dem INFO-DISPLAY lesbar; nur der Hinweis auf die Sperre weicht.
func test_every_upgrade_text_fits_the_info_display() -> void:
	for way: String in CharmWay.CATALOG:
		var base: Charm = Charm.all().filter(func(c: Charm) -> bool: return c.id == CharmWay.base_of(way))[0]
		_lay(way, [base])
		var body := String(shop.charm_info(0)["body"])
		assert_true(SecretShopInfoView.fits(body), body)
		while not run.charms_full():
			run.owned_charms.append(Charm.ladybug())
		run.owned_charms[0] = Charm.ladybug()
		_force_charm_options([base])
		var plain := String(shop.charm_info(0)["body"])
		assert_true(SecretShopInfoView.fits(plain), plain)
		assert_string_contains(plain, ShopController.SWAP_HINT)

func test_a_sale_takes_the_upgrade_off_the_shelf_at_once() -> void:
	_lay(CharmWay.JOKER_CRIT)
	assert_true(shop.toggle_hold("charm", 0), "sperren geht wie bei jeder Ware")
	assert_true(bool(shop.charm_sign(0)["locked"]))
	var changed: Array = []
	shop.vitrine_changed.connect(func() -> void: changed.append(shop.charm_stock()[0]))
	run.sell_charm(0)
	assert_eq(changed, [null], "das Regal stellt sofort nach")
	assert_false(shop.is_held("charm", 0))
	assert_false(shop.can_hold("charm", 0))
	assert_eq(shop.charm_info(0), {})
	assert_true(bool(shop.charm_sign(0)["sold"]))
	assert_eq(shop.charm_sign(0)["state"], ShopController.LAPSED_TEXT)
	assert_true(shop.charm_buttons[0].disabled)
	var money := run.money
	shop.buy_charm(0)
	assert_eq(run.money, money)
	run.purchase_charm(Charm.house_joker(), 0)
	assert_null(shop.charm_stock()[0], "leer bis zum Nachschub, auch wenn der Charm zurückkommt")
	shop.restock()
	assert_not_null(shop.charm_stock()[0])

func test_buying_one_way_takes_the_other_off_the_shelf() -> void:
	_lay(CharmWay.JOKER_CRIT)
	ShopStock.lay_way(run, shop.spread, 1, CharmWay.JOKER_MULT)
	shop._show()
	shop.toggle_hold("charm", 0)
	var stands: Array = []
	shop.vitrine_changed.connect(func() -> void: stands.append(shop.charm_stock()))
	shop.buy_charm(1)
	assert_eq(run.owned_charms[0].way, CharmWay.JOKER_MULT)
	assert_eq(stands, [[null, null]], "EIN Abgleich, nach der Buchung")
	assert_eq([shop.charm_tag_text(0), shop.charm_tag_text(1)], ["leer", "gekauft"])

func test_swapping_the_charm_away_takes_its_upgrade_along() -> void:
	var dock: Array = [Charm.house_joker()]
	while dock.size() < run.charm_capacity():
		dock.append(Charm.ladybug())
	_lay(CharmWay.JOKER_CRIT, dock)
	var stands: Array = []
	shop.vitrine_changed.connect(func() -> void: stands.append(shop.charm_stock()))
	assert_true(shop.swap_charm(1, 0))
	assert_eq(stands, [[null, null]], "die fliegende Diskette wird nicht noch einmal aufgestellt")
	assert_eq(shop.charm_tag_text(0), "leer")

func test_a_restock_in_the_same_visit_never_repeats_an_upgrade() -> void:
	_lay(CharmWay.JOKER_CRIT)
	for i in 40:
		run.money = 1000
		shop.restock()
		for charm in shop.charm_options:
			assert_ne(charm.way, CharmWay.JOKER_CRIT)
	assert_has(shop.spread.shown_ways, CharmWay.JOKER_CRIT)
	shop.open()
	assert_lte(shop.spread.shown_ways.size(), 1, "ein neuer Besuch beginnt frisch")

func test_the_debug_key_lays_one_way_then_the_other() -> void:
	_lay(CharmWay.JOKER_CRIT, [Charm.ladybug(), Charm.with_way(CharmWay.DRINK_BIG), Charm.rabbits_foot()])
	assert_true(shop.debug_lay_way())
	assert_eq(shop.charm_options[0].way, CharmWay.FOOT_TWICE, "der erste ausbaubare Charm")
	assert_true(shop.debug_lay_way())
	assert_eq(shop.charm_options[0].way, CharmWay.FOOT_CHAIN)
	assert_true(shop.debug_lay_way())
	assert_eq(shop.charm_options[0].way, CharmWay.FOOT_TWICE)
	assert_has(run.ways_seen, CharmWay.FOOT_CHAIN)

func test_the_debug_key_brings_the_joker_when_nothing_can_be_upgraded() -> void:
	run.owned_charms.clear()
	assert_true(shop.debug_lay_way())
	assert_eq(run.owned_charms[0].id, Charm.HOUSE_JOKER)
	assert_eq(run.money, 1000, "geschenkt")
	assert_eq(shop.charm_options[0].way, CharmWay.JOKER_MULT)
	run.owned_charms.clear()
	while not run.charms_full():
		run.owned_charms.append(Charm.ladybug())
	assert_false(shop.debug_lay_way(), "kein Projektor frei")
	run.owned_charms.clear()
	shop.set_selling(false)
	assert_false(shop.debug_lay_way(), "zu bei laufender Etappe")
	assert_true(run.owned_charms.is_empty())

# --- NACHSCHUB ----------------------------------------------------------------

func test_restock_replaces_the_shelf_with_a_rising_fee() -> void:
	var old_packs := shop.packs
	assert_true(shop.restock())
	assert_eq(run.money, 1000, "der erste Nachschub des Besuchs ist gratis")
	assert_true(shop.restock())
	assert_eq(run.money, 996, "der zweite kostet $4")
	assert_false(shop.packs == old_packs, "neue Ware")
	assert_eq(shop.vitrine_grade(), ShopController.GRADE_RISE, "unter den Toren getauscht")
	assert_true(shop.restock())
	assert_eq(run.money, 991, "der dritte $5")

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
	run.money = 1000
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
		run.money = 1000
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
	var held := shop.charm_options[0]
	shop.toggle_hold("charm", 0)
	run.owned_charms.append(Charm.rabbits_foot())
	shop.restock()
	assert_ne(shop.charm_options[0], held)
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

## Auch die längste Stand-Zeile bleibt an der Theke lesbar.
func test_the_status_names_quarter_and_run() -> void:
	run.quarter_levels = [14] as Array[int]
	run.stages_won = 3
	run.stage_number = 4
	shop.open()
	assert_string_contains(shop.status_line(), "Viertel 2: Level 10 bis Etappe 6 · Lauf ")
	run.quarter_levels = [18, 12, 13] as Array[int]
	run.stage_number = 10
	run.money = 12345
	var info: SecretShopInfoView = add_child_autofree(SecretShopInfoView.new())
	info.show_idle("THEKE", "", Color.WHITE, shop.status_line())
	assert_gte(info._idle_status.get_theme_font_size("font_size"), SecretShopInfoView.READABLE_PX, shop.status_line())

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
