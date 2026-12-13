extends GutTest
## Das STEMPELLAGER (Welle 3): die Packung ist eine reine Funktion, das Fenster rollt in
## ganzen Spalten und meldet Plätze, Treffer und Liefer-Anker.

const CELL := 72.0

var _uid := 0

func _stamp(shape: String, shelf := Engraving.CATEGORY_NUMBER) -> Pack:
	var pack: Pack
	match shelf:
		Engraving.CATEGORY_MATERIAL:
			pack = Pack.material_pack()
		Engraving.CATEGORY_DICE:
			pack = Pack.dice_mod_pack()
		_:
			pack = Pack.number_pack()
	var cells: Array = []
	for i in (BossStamp.SHAPES[shape] as Array).size():
		cells.append(StampNet.value_cell(2))
	pack.stamp = BossStamp.make(shape, cells)
	_uid += 1
	pack.pack_uid = _uid
	return pack

func _mix() -> Array:
	return [_stamp(BossStamp.RING4), _stamp(BossStamp.RING3), _stamp(BossStamp.PUNKT),
		_stamp(BossStamp.LINIE4), _stamp(BossStamp.X3, Engraving.CATEGORY_MATERIAL),
		_stamp(BossStamp.PAAR, Engraving.CATEGORY_MATERIAL),
		_stamp(BossStamp.T4, Engraving.CATEGORY_DICE), _stamp(BossStamp.KREUZ),
		_stamp(BossStamp.WINKEL3), _stamp(BossStamp.L5)]

func _view(packs: Array) -> StampStoreView:
	var view := StampStoreView.new()
	add_child_autofree(view)
	view.cell = CELL
	view.position = Vector2(100, 50)
	view.size = StampStoreView.size_for(CELL)
	view.set_packs(packs)
	return view

func test_every_stamp_lies_once_inside_its_section_without_touching() -> void:
	var packs := _mix()
	var layout := StampStoreView.pack_layout(packs)
	var places: Dictionary = layout["places"]
	assert_eq(places.size(), packs.size(), "jeder Stempel genau einmal")
	var owner := {}
	var sections: Array = layout["sections"]
	for pack: Pack in packs:
		var place: Dictionary = places[pack.pack_uid]
		var section: Dictionary = sections[int(place["section"])]
		assert_eq(int(place["section"]), Pack.shelf_rank(pack), "in der Sorte")
		for at: Vector2i in place["cells"]:
			assert_false(owner.has(at), "kein Feld doppelt")
			owner[at] = pack.pack_uid
			assert_between(at.x, int(section["col"]), int(section["col"]) + int(section["cols"]) - 1)
			assert_between(at.y, 0, StampStoreView.ROWS - 1)
	for at: Vector2i in owner:
		for d: Vector2i in BossStamp.DIRECTIONS:
			var other: int = owner.get(at + d, owner[at])
			assert_eq(other, owner[at], "nie Kante an Kante")

func test_the_packing_is_deterministic_and_keeps_cell_zero_first() -> void:
	var packs := _mix()
	assert_eq(StampStoreView.pack_layout(packs), StampStoreView.pack_layout(packs))
	var place: Dictionary = StampStoreView.pack_layout(packs)["places"][packs[3].pack_uid]
	var shape := StampStoreView.shape_of(packs[3])
	assert_eq((place["cells"] as Array)[1] - (place["cells"] as Array)[0], shape[1] - shape[0],
		"Zelle 0 vorn, Ausgangslage")

func test_sections_stand_in_shelf_order_with_a_free_column_between() -> void:
	var layout := StampStoreView.pack_layout(_mix())
	var sections: Array = layout["sections"]
	assert_eq(sections.size(), Pack.SHELF_ORDER.size())
	for i in sections.size():
		assert_eq(String(sections[i]["sort"]), String(Pack.SHELF_ORDER[i]))
		assert_gte(int(sections[i]["cols"]), StampStoreView.MIN_SECTION_COLS)
		if i > 0:
			assert_eq(int(sections[i]["col"]), int(sections[i - 1]["col"]) + int(sections[i - 1]["cols"]) + 1)
	assert_eq(String(sections[3]["text"]), "Sonder 0", "ein leerer Abschnitt nennt 0")

func test_a_four_by_four_fills_the_four_rows() -> void:
	var big := _stamp(BossStamp.RING4)
	var place: Dictionary = StampStoreView.pack_layout([big])["places"][big.pack_uid]
	var rows := {}
	for at: Vector2i in place["cells"]:
		rows[at.y] = true
	assert_eq(rows.size(), 4)

func test_scroll_is_bounded_and_snaps_to_whole_columns() -> void:
	var packs: Array = []
	for i in 30:
		packs.append(_stamp(BossStamp.LINIE4))
	var view := _view(packs)
	assert_gt(view.max_scroll(), 0, "genug zum Rollen")
	assert_false(view.wheel(-1), "vorn geht es nicht weiter")
	assert_true(view.wheel(3))
	assert_eq(view.scroll(), 3)
	view.drag_scroll(2.4)
	assert_eq(view.snap_scroll(), 5, "auf die nächste ganze Spalte")
	view.set_scroll(9999)
	assert_eq(view.scroll(), view.max_scroll())
	view.reset_scroll()
	assert_eq(view.scroll(), 0)
	assert_almost_eq(view.scroll_live(), 0.0, 0.0001)

func test_a_tap_names_the_stamp_and_a_drag_scrolls() -> void:
	var packs: Array = []
	for i in 30:
		packs.append(_stamp(BossStamp.LINIE4))
	var view := _view(packs)
	await wait_frames(2)
	var first: int = packs[0].pack_uid
	var at := view.pack_seat_px(first)
	assert_eq(view.uid_at(at), first)
	assert_eq(int(view.hit_at(at)["index"]), 0)
	var pressed: Array = []
	view.stamp_pressed.connect(func(uid: int) -> void: pressed.append(uid))
	view.press(at)
	view.release(at)
	assert_eq(pressed, [first], "ein Tipp nimmt den Stempel")
	view.press(at)
	view.move_to(at - Vector2(CELL * 2.1, 0.0))
	assert_true(view.dragging())
	view.release(at - Vector2(CELL * 2.1, 0.0))
	assert_eq(pressed.size(), 1, "ein Zug nimmt nichts")
	assert_eq(view.scroll(), 2)
	view.set_absent([first])
	view.set_scroll(0)
	view.settle_scroll()
	assert_eq(view.uid_at(at), 0, "ein freigehaltener Platz ist nicht greifbar")

func test_anchors_follow_the_window_and_the_hoods() -> void:
	var packs: Array = []
	for i in 30:
		packs.append(_stamp(BossStamp.LINIE4))
	var view := _view(packs)
	await wait_frames(2)
	var window := view.window_rect()
	var last: int = packs[-1].pack_uid
	assert_almost_eq(view.pack_anchor_px(last).x, window.end.x, 0.01, "hinausgerollt an die rechte Haube")
	view.set_scroll(view.max_scroll())
	view.settle_scroll()
	assert_almost_eq(view.pack_anchor_px(packs[0].pack_uid).x, window.position.x, 0.01, "links an die Haube")
	assert_true(window.has_point(view.pack_anchor_px(last)), "im Fenster auf dem Platz")

func test_the_arrival_prediction_is_the_place_after_granting() -> void:
	var packs := _mix()
	var view := _view(packs)
	await wait_frames(2)
	var fresh := _stamp(BossStamp.T4, Engraving.CATEGORY_MATERIAL)
	var predicted := view.arrival_anchor_px(fresh, 6)
	var after := packs.duplicate()
	after.insert(6, fresh)
	view.set_packs(after)
	assert_eq(view.pack_anchor_px(fresh.pack_uid), predicted)
