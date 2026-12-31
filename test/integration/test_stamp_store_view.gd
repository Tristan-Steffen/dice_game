extends GutTest
## Die SPEICHERBANK: 5 × 6 feste Plätze in Sorten- und Listenordnung, je Platz ein Schlitz samt
## Fenster; das Fenster meldet Plätze, Treffer und Liefer-Anker in Display-Pixeln.

const CELL := 72.0

var _uid := 0

func _stamp(shape: String, shelf := Engraving.CATEGORY_NUMBER) -> Pack:
	var pack: Pack
	match shelf:
		Engraving.CATEGORY_MATERIAL:
			pack = Pack.material_pack()
		_:
			pack = Pack.number_pack()
	var cells: Array = []
	for i in (BossStamp.SHAPES[shape] as Array).size():
		cells.append(StampNet.value_cell(2))
	pack.stamp = BossStamp.make(shape, cells)
	_uid += 1
	pack.pack_uid = _uid
	return pack

func _view(packs: Array) -> StampStoreView:
	var view := StampStoreView.new()
	add_child_autofree(view)
	view.cell = CELL
	view.position = Vector2(100, 50)
	view.size = StampStoreView.size_for(CELL)
	view.set_packs(packs)
	return view

func test_order_is_by_sort_then_list_and_capped_at_the_capacity() -> void:
	var packs := [_stamp(BossStamp.PAAR, Engraving.CATEGORY_MATERIAL), _stamp(BossStamp.KREUZ),
		_stamp(BossStamp.PUNKT)]
	var order := StampStoreView.order_of(packs)
	assert_eq(int(order[packs[1].pack_uid]), 0, "Zahlen zuerst")
	assert_eq(int(order[packs[2].pack_uid]), 1)
	assert_eq(int(order[packs[0].pack_uid]), 2, "dann Material")
	var many: Array = []
	for i in StampStoreView.ROWS * StampStoreView.COLS + 5:
		many.append(_stamp(BossStamp.PUNKT))
	assert_eq(StampStoreView.order_of(many).size(), StampStoreView.ROWS * StampStoreView.COLS)

func test_slots_tile_the_store_without_overlap() -> void:
	var store := Rect2(Vector2(10, 20), StampStoreView.size_for(CELL))
	for row in StampStoreView.ROWS:
		for col in StampStoreView.COLS:
			var slot := StampStoreView.slot_rect_in(store, CELL, row, col)
			assert_true(store.encloses(slot), "im Lager")
			var window := StampStoreView.window_rect_in(store, CELL, row, col)
			var maw := StampStoreView.maw_rect_in(store, CELL, row, col)
			assert_true(slot.encloses(window) and slot.encloses(maw), "Fenster und Maul im Platz")
			assert_false(window.intersects(maw), "das Fenster liegt vor dem Maul")
			var bar := StampStoreView.rarity_rect_in(store, CELL, row, col)
			assert_true(slot.encloses(bar), "die Leiste liegt im Platz")
			assert_false(bar.intersects(window) or bar.intersects(maw), "und verdeckt nichts")
			if col + 1 < StampStoreView.COLS:
				assert_false(slot.intersects(StampStoreView.slot_rect_in(store, CELL, row, col + 1)))

func test_the_lip_names_the_one_value() -> void:
	var pack := _stamp(BossStamp.LINIE3)
	assert_eq(StampStoreView.lip_text(pack), "+2", "Augen je Zelle, nicht die Summe")
	assert_eq(StampStoreView.lip_text(Pack.operator_pack(StampNet.OP_DOUBLER)), "×2")

func test_slot_state_reports_the_stamp_and_its_absence() -> void:
	var packs := [_stamp(BossStamp.LINIE3)]
	var view := _view(packs)
	var state := view.slot_state(0, 0)
	assert_eq(int(state["uid"]), packs[0].pack_uid)
	assert_eq(String(state["word"]), "+2")
	assert_false(bool(state["away"]))
	assert_eq(state["rarity"], Pack.rarity_color(packs[0].rarity))
	assert_eq(int(view.slot_state(0, 1)["uid"]), 0, "leer")
	view.set_absent([packs[0].pack_uid])
	assert_true(bool(view.slot_state(0, 0)["away"]))
	view.set_absent([])
	view.set_hover(packs[0].pack_uid)
	assert_true(bool(view.slot_state(0, 0)["hover"]))

func test_a_tap_names_the_stamp_a_drag_does_not() -> void:
	var packs: Array = []
	for i in 12:
		packs.append(_stamp(BossStamp.LINIE4))
	var view := _view(packs)
	await wait_frames(2)
	var first: int = packs[0].pack_uid
	var at := view.pack_seat_px(first)
	assert_eq(view.uid_at(at), first)
	assert_eq(view.slot_of(packs[11].pack_uid), {"row": 11 / StampStoreView.COLS, "col": 11 % StampStoreView.COLS})
	var pressed: Array = []
	view.stamp_pressed.connect(func(uid: int) -> void: pressed.append(uid))
	view.press(at)
	view.release(at)
	assert_eq(pressed, [first], "ein Tipp nimmt den Stempel")
	view.press(at)
	view.release(at + Vector2(0, 40))
	assert_eq(pressed.size(), 1, "ein Zug nimmt nichts")
	view.set_absent([first])
	assert_eq(view.uid_at(at), 0, "ein freigehaltener Platz ist nicht greifbar")

func test_anchors_and_the_arrival_prediction() -> void:
	var packs: Array = []
	for i in 5:
		packs.append(_stamp(BossStamp.PUNKT))
	var view := _view(packs)
	await wait_frames(2)
	var last: int = packs[-1].pack_uid
	assert_true(view.stub_rect(0, 4).has_point(view.pack_anchor_px(last)), "das Licht zielt aufs Maul")
	var fresh := _stamp(BossStamp.T4, Engraving.CATEGORY_MATERIAL)
	var predicted := view.arrival_anchor_px(fresh, 5)
	var after := packs.duplicate()
	after.append(fresh)
	view.set_packs(after)
	assert_eq(view.pack_anchor_px(fresh.pack_uid), predicted)

## Die Sortenfarbe ist für jede Seltenheit dieselbe: nichts wird entsättigt.
func test_the_tint_follows_the_sort_not_the_rarity() -> void:
	for pack_type: String in [Pack.TYPE_NUMBER, Pack.TYPE_MATERIAL]:
		var common := Pack.by_type(pack_type)
		for rarity in Pack.RARITIES:
			assert_eq(StampStoreView.pack_tint(Pack.by_type(pack_type, rarity)),
				StampStoreView.pack_tint(common), "%s / %d" % [pack_type, rarity])
