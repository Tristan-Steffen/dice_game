extends GutTest
## EIN LAGER: seine eine Sorte in zwei Reihen auf einem Band, das Beste links; gezogen wird es wie das Lexikon, die Tasten
## darüber wählen aus; das Fenster meldet Plätze, Treffer und Liefer-Anker in Display-Pixeln.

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

func _rect(shelf: String) -> Rect2:
	return Rect2(Vector2(100, 50), Vector2(720, StampStoreView.depth_for(CELL, shelf)))

func _view(packs: Array, shelf := Engraving.CATEGORY_NUMBER) -> StampStoreView:
	var view := StampStoreView.new(shelf)
	add_child_autofree(view)
	view.cell = CELL
	view.position = _rect(shelf).position
	view.size = _rect(shelf).size
	view.set_packs(packs)
	return view

const VISIBLE := StampStoreView.ROWS * StampStoreView.COLS

func _many(count: int) -> Array:
	var packs: Array = []
	for i in count:
		packs.append(_stamp(BossStamp.PUNKT))
	return packs

func _number(value: int) -> Pack:
	var pack := _stamp(BossStamp.PUNKT)
	pack.stamp = BossStamp.make(BossStamp.PUNKT, [StampNet.value_cell(value)])
	return pack

func _material(id: String) -> Pack:
	var pack := _stamp(BossStamp.PUNKT, Engraving.CATEGORY_MATERIAL)
	pack.stamp = BossStamp.make(BossStamp.PUNKT, [StampNet.material_cell(id)])
	return pack

## Läßt das Band ausrollen.
func _settle(view: StampStoreView) -> void:
	for i in 200:
		view._process(1.0 / 60.0)

func test_the_best_fill_the_band_column_by_column() -> void:
	var packs := _many(5)
	var seats := StampStoreView.seats_of(packs)
	assert_eq(packs.map(func(p: Pack) -> Dictionary: return seats[p.pack_uid]),
		[{"row": 0, "col": 0}, {"row": 1, "col": 0}, {"row": 0, "col": 1}, {"row": 1, "col": 1}, {"row": 0, "col": 2}])

func test_a_store_shows_only_its_own_sort() -> void:
	var packs := [_stamp(BossStamp.PAAR, Engraving.CATEGORY_MATERIAL)] + _many(1)
	var view := _view(packs)
	assert_eq(view.uid_in(0, 0), packs[1].pack_uid)
	assert_eq(view.seat_of(packs[0].pack_uid), {}, "Material liegt woanders")

func test_dragging_slides_the_band_and_it_snaps_to_a_column() -> void:
	var packs := _many(VISIBLE + 8)
	var view := _view(packs)
	assert_eq(view.max_offset(), 4.0)
	var wide := view.slot_rect(0, 0).size.x
	var at := view.window_rect(0, 5).get_center()
	var pressed: Array = []
	view.stamp_pressed.connect(func(uid: int) -> void: pressed.append(uid))
	view.press(at)
	view.drag(at - Vector2(20.0, 0.0))
	view.drag(at - Vector2(20.0 + wide * 1.4, 0.0))
	assert_almost_eq(view.offset(), 1.4, 0.01, "das Band folgt dem Zeiger")
	assert_eq((view.body_state()["slots"] as Array).size(), StampStoreView.ROWS * (StampStoreView.COLS + 1), "unterwegs schaut eine Spalte mehr herein")
	assert_true(view.moving())
	view.release(at - Vector2(20.0 + wide * 1.4, 0.0))
	_settle(view)
	assert_eq(view.offset(), 1.0)
	assert_false(view.moving())
	assert_eq(pressed, [], "ein Zug nimmt nichts")
	assert_eq(view.uid_at(view.field_in(view.store_rect(), CELL, view.shelf).position + Vector2(5, 60)), packs[2].pack_uid, "links steht jetzt Spalte 1")

func test_the_band_stops_at_both_ends() -> void:
	var view := _view(_many(VISIBLE + 2))
	var at := view.window_rect(0, 3).get_center()
	view.press(at)
	view.drag(at + Vector2(20, 0))
	view.drag(at + Vector2(900, 0))
	assert_eq(view.offset(), 0.0)
	view.drag(at - Vector2(5000, 0))
	assert_eq(view.offset(), 1.0)
	view.settle_hard()
	var short := _view(_many(3))
	assert_false(short.roll(1), "was ganz zu sehen ist, läßt sich nicht ziehen")

func test_the_band_shrinks_with_the_stock() -> void:
	var packs := _many(VISIBLE + 6)
	var view := _view(packs)
	assert_true(view.roll(2))
	_settle(view)
	assert_eq(view.offset(), 2.0)
	assert_false(bool(view.seat_of(packs[0].pack_uid)["visible"]))
	assert_eq(view.pack_anchor_px(packs[0].pack_uid), view.bar_rect().get_center(), "ungesehen geht es an die Leiste")
	view.set_packs(packs.slice(0, 3))
	assert_eq(view.offset(), 0.0, "nie ein leeres Band")
	assert_eq(view.uid_in(0, 0), packs[0].pack_uid)

func _tap(view: StampStoreView, pixel: Vector2) -> void:
	view.press(pixel)
	view.release(pixel)

func test_a_digit_key_shows_only_that_last_digit() -> void:
	var packs := [_number(21), _number(7), _number(11), _number(20), _number(1)]
	var view := _view(packs)
	var keys := StampStoreView.filters_of(view.shelf)
	_tap(view, view.filter_rect(keys.find("1")).get_center())
	assert_eq(view.filter(), "1")
	assert_eq([view.uid_in(0, 0), view.uid_in(1, 0), view.uid_in(0, 1), view.uid_in(1, 1)],
		[packs[0].pack_uid, packs[2].pack_uid, packs[4].pack_uid, 0], "+21, +11, +1")
	assert_eq(view.count(), 5, "gezählt wird weiter das ganze Lager")
	var filters: Array = view.body_state()["filters"]
	assert_eq(filters.filter(func(f: Dictionary) -> bool: return f["on"]).size(), 1, "genau eine Taste ist gewählt")
	assert_eq(int(filters[keys.find("1")]["count"]), 3)
	assert_eq(view.seat_of(packs[1].pack_uid), {"row": 0, "col": 0, "visible": false}, "verborgen, aber noch da")
	_tap(view, view.filter_rect(keys.find("0")).get_center())
	assert_eq(view.uid_in(0, 0), packs[3].pack_uid, "+20 liegt unter der 0")
	_tap(view, view.filter_rect(0).get_center())
	assert_eq(view.uid_in(1, 0), packs[1].pack_uid, "ALLE zeigt wieder alles")

func test_a_material_key_shows_only_that_material() -> void:
	var packs := [_material(DieMaterial.LOOKS[2]), _material(DieMaterial.LOOKS[5]), _material(DieMaterial.LOOKS[2])]
	var view := _view(packs, Engraving.CATEGORY_MATERIAL)
	assert_eq(StampStoreView.filters_of(view.shelf).size(), DieMaterial.LOOKS.size() + 1)
	view.set_filter(DieMaterial.LOOKS[2])
	assert_eq([view.uid_in(0, 0), view.uid_in(1, 0), view.uid_in(0, 1)], [packs[0].pack_uid, packs[2].pack_uid, 0])
	assert_eq(view.arrival_seat(_material(DieMaterial.LOOKS[5]), 0)["visible"], false, "was nicht zur Auswahl paßt, landet an der Leiste")

func test_a_fresh_stamp_is_framed_until_the_pointer_comes() -> void:
	var packs := [_stamp(BossStamp.PUNKT)]
	var view := _view(packs)
	view.mark_fresh([packs[0].pack_uid])
	assert_true(bool(view.slot_state(0, 0)["fresh"]))
	view.set_hover(packs[0].pack_uid)
	view.set_hover(0)
	assert_false(bool(view.slot_state(0, 0)["fresh"]))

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
	var at := view.stub_rect(0, 0).get_center()
	assert_eq(view.uid_at(at), first)
	assert_eq(view.seat_of(packs[11].pack_uid), {"row": 1, "col": 5, "visible": true})
	var pressed: Array = []
	view.stamp_pressed.connect(func(uid: int) -> void: pressed.append(uid))
	view.press(at)
	view.release(at)
	assert_eq(pressed, [first], "ein Tipp nimmt den Stempel")
	view.press(at)
	view.release(at + Vector2(40, 0))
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
	assert_true(view.stub_rect(0, 2).has_point(view.pack_anchor_px(last)), "das Licht zielt aufs Maul")
	var fresh := _stamp(BossStamp.T4)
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

func test_it_counts_what_lies_here() -> void:
	var packs := [_stamp(BossStamp.PUNKT), _stamp(BossStamp.PUNKT)]
	packs[1].rarity = Pack.RARITY_EPIC
	var view := _view(packs)
	assert_eq(view.rarity_counts(), [1, 0, 0, 1, 0])
	view.set_absent([packs[1].pack_uid])
	view.set_packs(packs)
	assert_eq(view.count(), 1, "was auf der Bank steckt, zählt nicht")

func test_slots_tile_every_store_without_overlap() -> void:
	for shelf: String in Pack.SHELF_ORDER:
		var store := _rect(shelf)
		var all: Array[Rect2] = []
		for row in StampStoreView.ROWS:
			for col in StampStoreView.COLS:
				var slot := StampStoreView.slot_rect_in(store, CELL, shelf, row, col)
				assert_true(store.encloses(slot), "im Lager")
				var window := StampStoreView.window_in(slot, CELL)
				var maw := StampStoreView.maw_in(slot, CELL)
				var bar := StampStoreView.rarity_in(slot, CELL)
				assert_true(slot.grow(0.01).encloses(window) and slot.grow(0.01).encloses(maw) and slot.grow(0.01).encloses(bar))
				assert_false(window.intersects(maw), "das Fenster liegt vor dem Maul")
				assert_false(bar.grow(-0.01).intersects(window) or bar.intersects(maw), "die Leiste verdeckt nichts")
				for other in all:
					assert_false(slot.grow(-0.01).intersects(other))
				all.append(slot)
		var field := StampStoreView.field_in(store, CELL, shelf)
		var bar := StampStoreView.bar_rect_in(store, CELL, shelf)
		assert_true(store.encloses(bar) and bar.position.y >= field.end.y, "die Leiste steht vor den Reihen")
		for i in StampStoreView.filters_of(shelf).size():
			var key := StampStoreView.filter_rect_in(store, CELL, shelf, i)
			assert_true(store.grow(0.01).encloses(key) and key.end.y <= field.position.y + 0.01, "die Tasten stehen dahinter")
