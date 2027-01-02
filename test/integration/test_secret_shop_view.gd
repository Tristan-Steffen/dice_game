extends GutTest
## Das Schwarzmarkt-Fenster seit den SCHUBFÄCHERN (2026-11-26): es malt nichts, MELDET die
## Teile in Stations-Einheiten und je Fach Name, Preis und Zustand; unsichtbare Knöpfe über
## Fach und Neuwurf-Taste tragen den Klick. Gemessen an einem ECHTEN GameRun.

var view: SecretShopView
var run: GameRun

func after_all() -> void:
	GameRun.secret_projector_chance = GameRun.SECRET_PROJECTOR_CHANCE
	GameRun.secret_powerbank_chance = GameRun.SECRET_POWERBANK_CHANCE
	GameRun.secret_charm_chance = GameRun.SECRET_CHARM_CHANCE

## Fach 0 trägt einen Charm, Fach 1 Ware.
func before_each() -> void:
	GameRun.secret_projector_chance = 0.0
	GameRun.secret_powerbank_chance = 0.0
	GameRun.secret_charm_chance = 1.0
	run = GameRun.new_run()
	GameRun.secret_charm_chance = 0.0
	run.storage_rows = 4
	run.energy = run.energy_cap()
	view = SecretShopView.new()
	add_child_autofree(view)
	view.size = SecretShopView.UNITS * 37.5  # die Welt-Maße am Tisch
	view.run = run
	view.refresh()

# --- Rechtecke ------------------------------------------------------------------------

func test_the_unit_is_one_world_unit_at_the_table() -> void:
	assert_almost_eq(view.unit(), 37.5, 0.001, "die Teile stehen in Welt-Maßen")

## Die ganze Theke liegt im Grundriß; die Kontaktleiste sitzt rechts auf der Thekenleiste.
func test_every_part_lies_inside_the_footprint() -> void:
	var frame := Rect2(Vector2.ZERO, view.size).grow(0.01)
	for key: String in SecretShopView.PARTS:
		assert_true(frame.encloses(view.part_rect(key)), "%s liegt im Grundriß" % key)
	var contacts := view.part_rect("contacts")
	var leiste := view.part_rect("leiste")
	assert_true(leiste.grow(0.01).encloses(contacts), "die Kontaktleiste liegt auf der Thekenleiste")
	assert_gt(contacts.get_center().x, leiste.get_center().x, "rechts, wo die Ader mündet")

func test_the_rects_are_stable_through_every_state() -> void:
	var before := view.layout()
	view.buy_offer(0)
	run.reroll_secret_offer(1)
	view.refresh()
	assert_eq(view.layout(), before, "kein Zustand verschiebt ein Teil")

func test_equal_bays_side_by_side_under_the_housing() -> void:
	var leiste := view.part_rect("leiste")
	for i in SecretShopView.BAYS:
		var bay := view.bay_rect(i)
		assert_eq(bay.size, view.bay_rect(0).size, "gleich groß")
		assert_almost_eq(bay.position.y, leiste.end.y, 0.01, "es fährt unter der Thekenleiste hervor")
		assert_almost_eq(view.nose_rect(i).position.y, bay.end.y, 0.01, "die Nase vorn daran")
		if i > 0:
			assert_false(bay.intersects(view.bay_rect(i - 1)), "Fächer berühren sich nicht")

## EINE Größe je Ding: der größte Körper liegt ganz im Fach (das Kabel des Projektors steckt
## unter der Thekenleiste), nichts wird skaliert.
func test_the_largest_ware_fits_a_bay() -> void:
	var inner := SecretShopView.BAY_INNER
	var reader := CharmReaderView.local_bounds()
	assert_lte(reader.size.z, inner.x, "der Projektor quer")
	assert_lte(CharmReaderView.SIZE.x, inner.y, "und längs")
	assert_lte(CharmDiskView.SIZE.z, inner.x, "die Diskette quer")
	assert_lte(CharmDiskView.SIZE.x, inner.y, "und längs")

# --- Fach und Angebot -----------------------------------------------------------------

func test_bay_i_carries_offer_i() -> void:
	for i in run.secret_stock.size():
		var state := view.bay_state(i)
		assert_eq(String(state["kind"]), String(run.secret_stock[i][GameRun.OFFER_KIND]))
		assert_true(bool(state["open"]), "unverkauft steht es offen")
		assert_eq(String(state["price"]), str(run.secret_offer_price(run.secret_stock[i])))
	assert_eq(String(view.bay_state(0)["name"]), (run.secret_stock[0][GameRun.OFFER_ITEM] as Charm).display_name)

func test_a_click_on_the_bay_button_buys() -> void:
	var charms := run.owned_charms.size()
	var order: Array[String] = []
	view.offer_buying.connect(func(i: int) -> void: order.append("fach%d" % i))
	view.charm_buying.connect(func() -> void: order.append("charm"))
	view.bay_buttons[0].pressed.emit()
	assert_eq(run.owned_charms.size(), charms + 1, "gebucht über GameRun")
	assert_eq(order, ["fach0", "charm"], "erst das Fach, dann die Diskette - beides vor der Buchung")
	assert_false(view.bay_open(0), "verkauft fährt es ein")
	assert_eq(String(view.bay_state(0)["state"]), SecretShopView.STATE_SOLD)
	assert_eq(String(view.bay_state(0)["name"]), SecretShopView.SOLD_NAME)

func test_the_buttons_cover_tray_and_nose() -> void:
	for i in SecretShopView.BAYS:
		var button := view.bay_buttons[i]
		assert_eq(Rect2(button.position, button.size), view.bay_hit_rect(i))
		var key := view.reroll_buttons[i]
		assert_eq(Rect2(key.position, key.size), view.reroll_hit_rect(i))
		assert_true(Rect2(key.position, key.size).encloses(view.reroll_rect(i)), "der Knopf ist größer als die Taste")
		if view.bay_open(i):
			assert_true(view.nose_rect(i).encloses(view.reroll_rect(i)), "die Taste sitzt auf der Nase")
		assert_gt(key.get_index(), button.get_index(), "sie liegt über dem Fach-Knopf")

func test_too_dear_dims_and_answers_denied() -> void:
	run.energy = 0
	view.refresh()
	for i in run.secret_stock.size():
		assert_eq(String(view.bay_state(i)["state"]), SecretShopView.STATE_DEAR)
		assert_false(bool(view.reroll_state(i)["afford"]))
	var denied: Array = []
	view.purchase_denied.connect(func() -> void: denied.append(true))
	view.bay_buttons[0].pressed.emit()
	view.reroll_buttons[0].pressed.emit()
	assert_eq(denied.size(), 2, "Fach und Taste antworten")

func test_the_vault_waits_for_the_first_boss() -> void:
	var last := SecretShopView.BAYS - 1
	assert_false(view.bay_open(last))
	assert_eq(String(view.bay_state(last)["name"]), SecretShopView.VAULT_NAME)
	assert_true(view.bay_buttons[last].disabled)
	run.stages_won = Stage.PER_QUARTER
	run.bosses_beaten = 1
	run._open_vault()
	assert_true(view.bay_open(last))
	assert_eq(String(view.bay_state(last)["kind"]), GameRun.KIND_PROJECTOR)

func test_a_purchase_reports_its_goods() -> void:
	run.secret_stock[1] = run._secret_engraving_offer()
	var reported: Array = []
	view.goods_purchased.connect(func(uids: Array[int]) -> void: reported.append(uids))
	view.buy_offer(1)
	assert_eq(reported.size(), 1, "die Karte reist als Licht ins Magazin")

func test_a_soul_pack_offer_reports_its_opening() -> void:
	run.secret_stock[1] = run._secret_offer(GameRun.KIND_SOUL_PACK, CardPack.secret_soul_pack(),
		10)
	view.refresh()
	var info := view.bay_info(1)
	assert_null(info["net"], "ein Paket hat kein Netz")
	assert_eq(String(info["body"]), CardPack.info_body(run.secret_stock[1][GameRun.OFFER_ITEM]))
	var bought: Array = []
	view.soul_pack_purchased.connect(func(choice: PackChoice) -> void: bought.append(choice))
	view.buy_offer(1)
	assert_eq(bought.size(), 1, "geöffnet, die Wahl wartet")
	assert_true(run.pending_pack_choices.has(bought[0]))

func test_a_projector_offer_takes_one_bay() -> void:
	GameRun.secret_projector_chance = 1.0
	run._roll_secret_stock()
	GameRun.secret_projector_chance = 0.0
	assert_eq(run.secret_stock.size(), GameRun.SECRET_BAYS)
	assert_eq(String(view.bay_state(0)["kind"]), GameRun.KIND_PROJECTOR)
	assert_true(view.bay_open(1), "das andere Fach trägt seine Ware")
	var order: Array[String] = []
	view.projector_buying.connect(func() -> void: order.append("projektor"))
	view.buy_offer(0)
	assert_eq(order, ["projektor"], "der Körper fliegt vor der Buchung")
	assert_eq(run.projectors, GameRun.START_PROJECTORS + 1)

func test_a_powerbank_reports_its_bay() -> void:
	GameRun.secret_powerbank_chance = 1.0
	run._roll_secret_stock()
	GameRun.secret_powerbank_chance = 0.0
	var bay := -1
	for i in run.secret_stock.size():
		if run.secret_stock[i][GameRun.OFFER_KIND] == GameRun.KIND_POWERBANK:
			bay = i
	assert_gt(bay, -1, "eine Powerbank liegt aus")
	var from: Array = []
	view.powerbank_purchased.connect(func(px: Vector2) -> void: from.append(px))
	view.buy_offer(bay)
	assert_eq(from.size(), 1)
	assert_true(Rect2(view.position + view.bay_rect(bay).position, view.bay_rect(bay).size).has_point(from[0]),
		"sie fliegt aus ihrem Fach")

func test_a_sold_bay_says_nothing_and_takes_no_pointer() -> void:
	view.buy_offer(0)
	assert_eq(view.bay_info(0), {})
	assert_eq(view.bay_at(view.bay_rect(0).get_center()), -1, "eingefahren ist dort nichts")
	assert_eq(view.bay_at(view.bay_rect(1).get_center()), 1)

func test_a_reroll_key_swaps_only_its_bay_and_reports_energy() -> void:
	var before := run.secret_stock.duplicate()
	var spent: Array = []
	view.energy_spent.connect(func(amount: int) -> void: spent.append(amount))
	view.reroll_buttons[1].pressed.emit()
	assert_eq(spent, [GameRun.SECRET_REROLL_BASE])
	assert_ne(run.secret_stock[1], before[1], "Fach 1 ist neu")
	assert_same(run.secret_stock[0], before[0], "das andere bleibt")

## Eingefahren steht die Taste eine Fachtiefe weiter oben - dort, wo die Nase dann ist.
func test_the_key_of_a_sold_bay_rides_in_with_the_nose_and_restocks() -> void:
	var open_key := view.reroll_rect(0)
	view.buy_offer(0)
	var closed_key := view.reroll_rect(0)
	assert_almost_eq(open_key.position.y - closed_key.position.y, view.bay_rect(0).size.y, 0.01)
	assert_true(Rect2(view.reroll_buttons[0].position, view.reroll_buttons[0].size).encloses(closed_key),
		"der Knopf folgt ihr")
	view.reroll_buttons[0].pressed.emit()
	assert_true(view.bay_open(0), "der verkaufte Platz ist neu bestückt")
	assert_eq(view.reroll_rect(0), open_key)

func test_a_full_dock_asks_which_charm_leaves() -> void:
	while not run.charms_full():
		run.owned_charms.append(Charm.rabbits_foot())
	var asked: Array = []
	var denied: Array = []
	view.charm_swap_requested.connect(func(i: int) -> void: asked.append(i))
	view.purchase_denied.connect(func() -> void: denied.append(true))
	assert_eq(String(view.bay_state(0)["state"]), SecretShopView.STATE_AFFORD)
	assert_string_contains(String(view.bay_info(0)["body"]), ShopController.SWAP_HINT)
	var energy := run.energy
	view.bay_buttons[0].pressed.emit()
	assert_eq([asked, denied.size(), run.energy], [[0], 0, energy], "gefragt, nichts gebucht")
	var charm: Charm = view.offer_at(0)[GameRun.OFFER_ITEM]
	var count := run.owned_charms.size()
	assert_false(view.swap_charm(0, 99), "kein solcher Platz")
	assert_true(view.swap_charm(0, 1))
	assert_eq([run.owned_charms.size(), run.owned_charms.back()], [count, charm])
	assert_eq(String(view.bay_state(0)["state"]), SecretShopView.STATE_SOLD)
	assert_false(view.swap_charm(0, 0), "je Auslage einmal")

func test_a_full_dock_without_energy_is_denied() -> void:
	while not run.charms_full():
		run.owned_charms.append(Charm.rabbits_foot())
	run.energy = 0
	watch_signals(view)
	view.buy_offer(0)
	assert_signal_not_emitted(view, "charm_swap_requested")
	assert_signal_emitted(view, "purchase_denied")
	assert_false(view.can_swap(0, 0))

func test_the_window_paints_nothing() -> void:
	for child in view.get_children():
		assert_true(child is Button, "nur unsichtbare Knöpfe")
		for style in ["normal", "hover", "pressed", "disabled"]:
			assert_true((child as Button).get_theme_stylebox(style) is StyleBoxEmpty)

# --- Grundriß und Etappe -------------------------------------------------------------

## Mit geparkten Expansions nimmt ein vierter Charm den Platz des Patch-Felds.
func test_the_parked_shelf_carries_a_fourth_charm() -> void:
	assert_eq(SecretShopView.charm_seats(), 4)
	assert_eq(SecretShopView.patch_seats(), 0)
	_check_plan(SecretShopView.parts())
	assert_false(SecretShopView.parts().has("patch0"))
	ExpansionRig.ENABLED = true
	assert_eq(SecretShopView.charm_seats(), 3)
	assert_eq(SecretShopView.patch_seats(), 1)
	_check_plan(SecretShopView.parts())
	ExpansionRig.ENABLED = false

## Kein Teil liegt auf einem anderen, die Charm-Wannen fassen den Projektor.
func _check_plan(parts: Dictionary) -> void:
	var inside := {"info": true, "key_restock": true, "key_lock": true, "key_done": true, "housing": true, "leiste": true,
		"contacts": true}
	var field := Rect2(-SecretShopView.UNITS * 0.5, SecretShopView.UNITS)
	var rects := {}
	for key: String in parts:
		var part: Rect2 = parts[key]
		var rect := Rect2(part.position - part.size * 0.5, part.size)
		assert_true(field.grow(0.01).encloses(rect), "%s liegt in der Theke" % key)
		if not inside.has(key) and not key.begins_with("label") and not key.begins_with("reroll"):
			rects[key] = rect
	var keys := rects.keys()
	for i in keys.size():
		for j in range(i + 1, keys.size()):
			assert_false((rects[keys[i]] as Rect2).grow(-0.01).intersects(rects[keys[j]]), "%s auf %s" % [keys[i], keys[j]])
	for i in SecretShopView.charm_seats():
		assert_gte((parts["charm%d" % i] as Rect2).size.x, CharmProjectorView.WIDTH + 0.3)

func test_the_black_market_is_closed_during_a_stage() -> void:
	var run := GameRun.new_run()
	var shelf := SecretShopView.new()
	add_child_autofree(shelf)
	shelf.run = run
	assert_false(shelf.closed(), "im Laden offen")
	run.begin_stage()
	assert_true(shelf.closed())
	assert_eq(SecretShopView.HELD_NAME, "ETAPPE LÄUFT")

## Nach der Etappe kommt kein Signal mehr: allein das Öffnen muß die Knöpfe wecken.
func test_opening_the_shop_wakes_the_buttons() -> void:
	view.held_back = true
	run.energy_changed.emit(run.energy)
	assert_true(view.bay_buttons[0].disabled)
	assert_true(view.reroll_buttons[0].disabled)
	view.held_back = false
	assert_false(view.bay_buttons[0].disabled, "das Fach verkauft")
	assert_false(view.reroll_buttons[0].disabled, "und würfelt neu")
	view.held_back = true
	assert_true(view.bay_buttons[0].disabled, "und schließt ebenso")
