extends GutTest
## Das PATCH-FELD im Regal der Theke (ShopController): EIN Platz, Grundriß, Schild, Kauf mit und ohne freien
## Platz, Nachschub und Sperre, Schulden über den Overflow-Rahmen.

var shop: ShopController
var run: GameRun

func after_each() -> void:
	ExpansionRig.ENABLED = false

func before_each() -> void:
	ExpansionRig.ENABLED = true
	run = GameRun.new_run()
	run.money = 100
	shop = ShopController.new()
	add_child_autofree(shop)
	shop.size = SecretShopView.UNITS * 37.5
	shop.run = run
	shop.refresh()
	shop.open()

func _force(list: Array) -> void:
	shop.spread.patches.clear()
	shop.spread.patch_prices.clear()
	shop.spread.patch_sold = false
	for p: Patch in list:
		shop.spread.patches.append(p)
		shop.spread.patch_prices.append(ShopStock.patch_price(run, p))
	shop._show()

func _rollback_one() -> void:
	run.rig.add(Expansion.ROLLBACK)
	_force([Patch.make(Patch.DIFF, 2)])

# --- Grundriß -------------------------------------------------------------------------

func test_the_field_lies_inside_the_counter_beside_the_charms() -> void:
	var counter := Rect2(Vector2.ZERO, shop.size)
	var plates := shop.patch_plate_rects()
	assert_eq(plates.size(), 1, "das Feld hat EINEN Platz")
	assert_eq(SecretShopView.PATCHES, ShopStock.PATCH_FIELD)
	for k in plates.size():
		assert_true(counter.encloses(plates[k]), "Platz %d liegt in der Theke" % k)
		for i in SecretShopView.CHARMS:
			assert_false(plates[k].intersects(shop.charm_plate_rects()[i]), "kein Charm überdeckt Platz %d" % k)
		for seat in shop.place_count():
			assert_false(plates[k].intersects(shop.place_plate_rects()[seat]), "kein Paket überdeckt Platz %d" % k)
		for key: String in ShopController.KEYS:
			assert_false(plates[k].intersects(shop.part_px(key)))

func test_a_tile_fits_its_tub_at_its_one_size() -> void:
	var u := shop.unit()
	var pads := shop.patch_seat_rects()
	for k in pads.size():
		var tub := shop.part_px("patch%d" % k)
		assert_true(tub.encloses(pads[k]), "die Mulde liegt in der Wanne %d" % k)
		assert_gte(pads[k].size.x, PatchTileBody.outer_radius() * 2.0 * u)
		assert_gte(pads[k].size.y, PatchTileBody.INRADIUS * 2.0 * u)

func test_the_charm_tubs_still_hold_the_projector() -> void:
	for i in SecretShopView.CHARMS:
		assert_gte(shop.part_px("charm%d" % i).size.x / shop.unit(), CharmProjectorView.WIDTH + 0.3)

func test_hit_at_names_the_patch_places() -> void:
	for k in SecretShopView.PATCHES:
		assert_eq(shop.hit_at(shop.part_px("patch_sign%d" % k).get_center()), {"kind": "patch", "index": k})
		assert_eq(shop.hit_at(shop.part_px("patch%d" % k).get_center()), {"kind": "patch", "index": k})

# --- Zustände -------------------------------------------------------------------------

func test_without_expansion_the_field_is_closed() -> void:
	assert_false(shop.patch_field_open())
	assert_true(shop.spread.patches.is_empty(), "ohne Expansion würfelt das Feld nichts")
	var sign := shop.patch_sign(0)
	assert_eq(sign["state"], ShopController.NO_EXPANSION_TEXT)
	assert_true(bool(sign["closed"]))
	assert_string_contains(String(shop.patch_info(0)["title"]), ShopController.NO_EXPANSION_TEXT)
	assert_ne(shop.patch_refusal(0), "")

func test_the_patch_sign_carries_expansion_name_effect_and_price() -> void:
	_rollback_one()
	var patch: Patch = shop.patch_at(0)
	var sign := shop.patch_sign(0)
	assert_eq(sign["word"], "ROLLBACK", "die Expansion steht immer auf dem Schild")
	assert_eq(sign["line"], patch.display_name)
	assert_eq(sign["effect"], patch.text(), "die Wirkung steht auf dem Schild")
	assert_eq(sign["price"], ShopController.price_text(patch.price()))
	assert_eq(sign["tint"], Patch.rarity_color(patch.rarity))
	var info := shop.patch_info(0)
	assert_string_contains(String(info["title"]), "Diff")
	assert_string_contains(String(info["body"]), Patch.make(Patch.DIFF, 2).text())

func test_a_free_bed_buys_at_once_and_empties_the_field() -> void:
	_rollback_one()
	var price := shop.patch_price_at(0)
	assert_false(shop.patch_needs_slot(0))
	assert_true(shop.buy_patch(0))
	assert_eq(run.money, 100 - price)
	assert_eq(run.rig.get_expansion(Expansion.ROLLBACK).slots[0].id, Patch.DIFF)
	assert_null(shop.patch_at(0), "nach dem Kauf ist das Feld leer")
	assert_true(bool(shop.patch_sign(0)["sold"]))
	assert_false(shop.buy_patch(0), "ein zweiter Kauf bis zum Nachschub geht nicht")

func test_a_full_expansion_asks_for_the_slot_and_replaces() -> void:
	_rollback_one()
	for s in Expansion.SLOTS:
		run.rig.install(Patch.make(Patch.VERSIONING, 0))
	assert_true(shop.patch_needs_slot(0))
	assert_eq(shop.patch_slots(0).size(), Expansion.SLOTS)
	assert_eq(shop.patch_refusal(0), "", "voll heißt fragen, nicht ablehnen")
	assert_string_contains(String(shop.patch_info(0)["body"]), "welcher Patch weicht")
	assert_false(shop.buy_patch(0), "ohne Platz bucht nichts")
	assert_eq(run.money, 100)
	assert_true(shop.buy_patch(0, 3))
	assert_eq(run.rig.get_expansion(Expansion.ROLLBACK).slots[3].id, Patch.DIFF)

func test_firmware_names_what_it_abolishes() -> void:
	run.rig.add(Expansion.ROLLBACK)
	var fw_id := ""
	for id in Patch.firmware_for(Expansion.ROLLBACK):
		for victim in Patch.abolished_by(id):
			fw_id = id
			run.rig.install(Patch.make(victim, 0))
			break
		if fw_id != "":
			break
	if fw_id == "":
		pass_test("keine Rollback-Firmware schafft etwas ab")
		return
	_force([Patch.make(fw_id)])
	assert_false(shop.patch_conflicts(0).is_empty())
	assert_string_contains(String(shop.patch_info(0)["body"]), "Schafft ab")

func test_too_dear_dims_and_answers_denied() -> void:
	_rollback_one()
	run.money = 1
	run.money_changed.emit(run.money)
	assert_eq(shop.patch_refusal(0), "Zu wenig Geld.")
	assert_false(bool(shop.patch_sign(0)["affordable"]))
	var denied: Array = []
	shop.purchase_denied.connect(func() -> void: denied.append(true))
	shop.patch_buttons[0].pressed.emit()
	assert_eq(denied.size(), 1)

func test_closed_gates_sell_no_patch() -> void:
	_rollback_one()
	shop.set_selling(false)
	assert_false(shop.buy_patch(0))
	assert_true(bool(shop.patch_sign(0)["closed"]))

func test_restock_swaps_the_field_and_the_lock_keeps_it() -> void:
	run.rig.add(Expansion.ROLLBACK)
	shop.open()
	assert_eq(shop.patches.size(), 1)
	shop.buy_patch(0)
	assert_true(shop.restock())
	assert_false(shop.patch_sold, "der Nachschub bestückt das verkaufte Feld neu")
	assert_eq(shop.patches.size(), 1)
	var before := shop.patches.duplicate()
	shop.toggle_lock()
	shop.open()
	assert_eq(shop.patches, before, "die Sperre hält auch die Patches")

func test_the_button_reports_and_never_books() -> void:
	_rollback_one()
	var pressed: Array[int] = []
	shop.patch_pressed.connect(func(i: int) -> void: pressed.append(i))
	shop.patch_buttons[0].pressed.emit()
	assert_eq(pressed, [0] as Array[int])
	assert_eq(run.money, 100, "gebucht wird erst über buy_patch")

# --- Schulden ---------------------------------------------------------------------------

func test_overflow_debts_buy_down_to_the_frame() -> void:
	_rollback_one()
	run.rig.add(Expansion.OVERFLOW)
	run.money = 5
	var price := shop.patch_price_at(0)
	assert_true(run.can_afford(price))
	assert_true(shop.buy_patch(0))
	assert_lt(run.money, 0)

func test_debts_show_balance_frame_and_discount() -> void:
	run.rig.add(Expansion.OVERFLOW)
	run.rig.install(Patch.make(Patch.DISCOUNT_CODE, 4))
	run.money = -23
	run.money_changed.emit(run.money)
	var idle := shop.idle_info()
	assert_string_contains(String(idle["sub"]), "−$23")
	assert_string_contains(String(idle["sub"]), "Rahmen −$%d" % run.credit_limit())
	assert_eq(idle["sub_color"], CasinoStyle.RED)
	assert_gt(shop.discount_percent(), 0)
	assert_string_contains(shop.price_tag(10), "-%d%%" % shop.discount_percent())
	run.money = 10
	assert_eq(shop.discount_percent(), 0, "der Rabatt gilt nur mit Schulden")
