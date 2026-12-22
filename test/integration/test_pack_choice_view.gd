extends GutTest
## Die AUSLAGE als Seite im HUB: das Fenster malt seinen Schirm, meldet Teile und Buchten
## (Tablett, Raster, Schild) und trägt Auskunft-Display und Tasten. Nur Stempel-Pakete -
## auch das Essenz-Paket - öffnen hier.

## Gemessen 1280 × 720: die Würfelkante (1,92 Welt) in Display-Pixeln.
const CELL := Vector2(72.0, 72.0)
## Die Seite im Hub (gemessen am echten Tisch, 1280 × 720).
const PAGE := Rect2(1823.2, 1893.5, 1027.5, 1213.1)

func _card_choice(sort := CardPack.SORT_NUMBER) -> PackChoice:
	var run := GameRun.new_run()
	run.money = 999
	return run.purchase_card_pack(CardPack.make(sort), 1)

func _card_choice_of(count: int) -> PackChoice:
	var choice := _card_choice()
	var base: Array = choice.options.duplicate()
	choice.options.clear()
	for i in count:
		choice.options.append(base[i % base.size()])
	return choice

func _view() -> PackChoiceView:
	var view := PackChoiceView.new()
	add_child_autofree(view)
	view.position = Vector2(40, 30)
	view.size = Vector2(1040, 530)
	return view

## Das Fenster IST die Seite im Hub - so stellt scene_root es.
func _page_view() -> PackChoiceView:
	var view := _view()
	view.position = PAGE.position
	view.size = PAGE.size
	return view

# --- Die BUCHTEN ------------------------------------------------------------------

## Drei Buchten (Druck 4 × 4 in mindestens voller Würfelkante, Bett darunter) passen auf die Seite, in EINER Reihe.
func test_three_full_trays_fit_the_page() -> void:
	var view := _page_view()
	view.open(_card_choice_of(3), CELL, 1, 5)
	assert_true(view.bays_fit(), "drei Raster in voller Würfelkante")
	var area := view.lineup_area()
	for i in 3:
		var grid := view.grid_rect(i)
		assert_gte(grid.size.x, CELL.x * PackChoiceView.GRID - 0.01, "nie kleiner")
		assert_almost_eq(grid.size.y, grid.size.x, 0.01)
		assert_true(area.grow(0.01).encloses(view.bay_rect(i)), "Bucht %d in der Fläche" % i)
		assert_true(view.bay_rect(i).encloses(grid), "Raster in seiner Bucht")
		var bed := view.bed_rect(i)
		assert_true(view.bay_rect(i).encloses(bed), "Bett in seiner Bucht")
		assert_false(bed.intersects(grid), "Bett unter dem Druck")
		assert_almost_eq(bed.size, PackChoiceView.bed_px(CELL.x), Vector2.ONE * 0.01, "Bett im Riegel-Maß")
		assert_true(view.bay_rect(i).encloses(view.part_rect("label%d" % i)), "Schild in seiner Bucht")
		if i > 0:
			assert_false(view.bay_rect(i).intersects(view.bay_rect(i - 1)), "keine Überlappung")
			assert_almost_eq(view.bay_rect(i).position.y, view.bay_rect(0).position.y, 0.01, "eine Reihe")

## Die reine Rechnung schrumpft Ränder, nie die Zelle.
func test_tight_pages_shrink_margins_not_cells() -> void:
	var tight := PackChoiceView.tray_layout(Rect2(0, 0, 900.0, 500.0), 3, 72.0, 10.0)
	assert_true(bool(tight["fits"]))
	assert_almost_eq((tight["grids"][0] as Rect2).size.x, 288.0, 0.01)
	assert_lt(float(tight["pad"]), 10.0 * PackChoiceView.BAY_PAD_MAX_UNITS)
	var none := PackChoiceView.tray_layout(Rect2(0, 0, 800.0, 500.0), 3, 72.0, 10.0)
	assert_false(bool(none["fits"]), "zu schmal: gemeldet, nicht geschrumpft")

## Jede Form liegt mittig im Raster.
func test_every_shape_sits_centered_in_the_grid() -> void:
	for shape: String in BossStamp.SHAPES:
		var offs: Array[Vector2i] = []
		for at in BossStamp.SHAPES[shape]:
			offs.append(Vector2i(at))
		var cells := PackChoiceView.centered_cells(offs, PackChoiceView.GRID, PackChoiceView.GRID)
		assert_eq(cells.size(), offs.size(), shape)
		var low := Vector2i(PackChoiceView.GRID, PackChoiceView.GRID)
		var high := Vector2i(-1, -1)
		for c in cells:
			low = Vector2i(mini(low.x, c.x), mini(low.y, c.y))
			high = Vector2i(maxi(high.x, c.x), maxi(high.y, c.y))
		var span := high - low + Vector2i.ONE
		assert_eq(low, Vector2i((PackChoiceView.GRID - span.x) / 2, (PackChoiceView.GRID - span.y) / 2), shape)

## Zahlen-Stempel tragen kein Schild: Druck und Riegel sagen alles, der Druck wächst in die freie Höhe.
func test_stamp_options_show_print_and_bar_without_label() -> void:
	var view := _page_view()
	view.open(_card_choice_of(3), CELL, 1, 5)
	assert_false(view.labeled())
	for i in 3:
		assert_eq(view.bay_label(i), "", "kein Schild unter Bucht %d" % i)
		assert_null(view.get_node_or_null("Schild%d" % i))
		assert_gt(view.grid_rect(i).size.x, CELL.x * PackChoiceView.GRID, "der Druck wächst")
		assert_almost_eq(view.bed_rect(i).size, PackChoiceView.bed_px(CELL.x), Vector2.ONE * 0.01, "der Riegel behält sein Maß")
		assert_false(view.bed_rect(i).intersects(view.grid_rect(i)))

## Material-Stempel sagen Material und Stufe auf dem Schild, der Druck bleibt.
func test_material_options_name_material_and_level() -> void:
	var view := _page_view()
	view.open(_card_choice(CardPack.SORT_MATERIAL), CELL, 1, 5)
	assert_true(view.captioned())
	assert_true(view.printed())
	assert_true(view.bays_fit())
	for i in 3:
		var cell := (view.choice.options[i] as Pack).stamp.cell_at(0)
		var name := DieMaterial.by_id(String(cell["id"])).display_name
		assert_eq(view.bay_label(i), "%s\nStufe %s" % [name, ["I", "II", "III"][StampNet.cell_level(cell) - 1]])
		var sign := view.get_node("Schild%d" % i) as Label
		assert_true(view.bay_rect(i).grow(0.5).encloses(Rect2(sign.position, sign.size)), "Schild in seiner Bucht")
		assert_lte(float(sign.get_line_count() * sign.get_line_height()), sign.size.y + 0.5, "beide Zeilen haben Platz")

## Essenz-Stempel: kein Druck, das Schild nennt nur die Essenz; die Auskunft heißt sie Essenz, ohne Lager-Zeile.
func test_soul_options_show_only_bar_and_name() -> void:
	var view := _page_view()
	var choice := _card_choice(CardPack.SORT_SOUL)
	view.open(choice, CELL, 1, 5, true)
	assert_true(view.labeled())
	assert_false(view.printed())
	var pack := choice.options[0] as Pack
	assert_eq(view.bay_label(0), Essence.by_id(pack.essence_id).display_name)
	assert_not_null(view.get_node_or_null("Schild0"))
	assert_eq(view.grid_rect(0).size.x, 0.0, "kein Raster")
	assert_true(view.bay_rect(0).encloses(view.bed_rect(0)), "Bett in seiner Bucht")
	view.magazin_counts = [3, 1, 0, 2, 4]
	view._on_slot_hover(0, true)
	assert_string_contains(view.info_text(), "Essenz")
	assert_false(view.info_text().contains(Pack.SHELF_NAME_SPECIAL))
	assert_false(view.info_text().contains("Im Lager:"))

## Die Teile in Display-Pixeln: je Bucht Rahmen, Raster, Bett, Schild.
func test_parts_report_display_pixels() -> void:
	var cards := _page_view()
	cards.open(_card_choice_of(3), CELL, 1, 5)
	var parts := cards.parts_px()
	for name in ["frame", "plate_name", "plate_count", "info", "key0", "bay2", "grid2", "bed2", "label2"]:
		assert_true(parts.has(name), name)
	assert_eq((parts["frame"] as Rect2).position, cards.position)
	assert_eq(int(parts["grid_cells"]), PackChoiceView.GRID)

## Die Stempel-Zelle unter dem Zeiger: erst wenn die Stempel stehen.
func test_the_cell_under_the_pointer_is_found_in_the_grid() -> void:
	var view := _page_view()
	view.open(_card_choice_of(3), CELL, 1, 5)
	var cells := view.option_cells(0)
	var grid := view.grid_rect(0)
	var at := grid.position + (Vector2(cells[0]) + Vector2(0.5, 0.5)) * grid.size.x / float(PackChoiceView.GRID)
	assert_eq(view.net_face_at(0, at), PackChoiceView.NO_FACE, "vor der Landung schweigt sie")
	view.options_landed()
	assert_eq(view.net_face_at(0, at), 0)
	assert_eq(view.net_face_at(0, grid.position - Vector2.ONE), PackChoiceView.NO_FACE)

func test_cards_report_their_seats_in_display_pixels() -> void:
	var view := _page_view()
	view.open(_card_choice_of(3), CELL, 1, 5)
	var centers := view.slot_centers()
	assert_eq(centers.size(), 3)
	for i in 3:
		assert_true(centers[i].is_equal_approx(view.position + view.slot_rect(i).get_center()))
		assert_true(PAGE.has_point(centers[i]), "Platz %d liegt auf der Seite" % i)

# --- Die BÜHNE ---------------------------------------------------------------------

func test_cards_open_their_faces_when_they_landed() -> void:
	var view := _page_view()
	view.open(_card_choice(), CELL, 1, 5)
	assert_false(view.choosing(), "gewählt wird erst, wenn die Stempel stehen")
	view.options_landed()
	assert_true(view.choosing())
	assert_eq(view.body_state()["count"], view.counter_text().to_upper())
	assert_eq(view.counter_text(), "Wähle 1 von 3")

## Eine Wahl: die neue Karte löst die alte ab.
func test_one_pick_replaces_the_last() -> void:
	var view := _page_view()
	view.open(_card_choice(), CELL, 1, 5, true)
	view.toggle(0)
	assert_eq(view.selected_indices(), [0])
	assert_eq(view.bay_state(0), "picked", "der Gold-Saum")
	view.toggle(2)
	assert_eq(view.selected_indices(), [2], "die neue ersetzt die alte")
	assert_eq(view.selected_index(), 2)

## Der Zeiger über einer Karten-Option nennt die Magazin-Spalte ihrer Sorte.
func test_a_card_option_names_its_shelf_column() -> void:
	var choice := _card_choice()
	var view := _view()
	view.open(choice, CELL, 1, 5)
	for i in choice.option_count():
		assert_eq(view.option_shelf_column(i), Pack.shelf_rank(choice.options[i] as Pack))
	assert_eq(view.option_shelf_column(-1), -1)
	view.magazin_counts = [3, 1, 0, 2]
	assert_eq(view.magazin_line(0), "Im Lager: %d dieser Sorte"
		% [3, 1, 0, 2][view.option_shelf_column(0)])
	view._on_slot_hover(0, true)
	assert_string_contains(view.info_text(), "Im Lager:", "die Auskunft nennt das Lager")

## Nehmen und Neu mischen; die Energie steht im Kopf.
func test_the_keys_take_and_reshuffle() -> void:
	var view := _page_view()
	view.open(_card_choice(), CELL, 2, 7, true)
	var keys := view.key_states()
	assert_eq(keys.size(), 2)
	assert_string_contains(String(keys[1]["text"]), "NEU MISCHEN")
	assert_true(bool(keys[1]["enabled"]))
	assert_eq(view.body_state()["energy"], "ENERGIE 7")
	assert_false(view.body_state().has("rule"), "keine Tausch-Regel mehr")

func test_take_reports_through_confirmed() -> void:
	var view := _page_view()
	view.open(_card_choice(), CELL, 1, 5, true)
	var got: Array = []
	view.confirmed.connect(func(indices: Array) -> void: got.append(indices))
	view.toggle(1)
	view._on_key_pressed(0)
	assert_eq(got, [[1]])

# --- Die AUSKUNFT ------------------------------------------------------------------

## Karten sprechen in Worten: die überfahrene Option, ihre Zelle.
func test_cards_speak_their_name_and_cell() -> void:
	var view := _page_view()
	var choice := _card_choice_of(3)
	view.open(choice, CELL, 1, 5, true)
	assert_string_contains(view.info_text(), "Ungewähltes verfällt.")
	assert_string_contains(view.info_text(), choice.display_name)
	view._on_slot_hover(0, true)
	var pack := choice.options[0] as Pack
	assert_string_contains(view.info_text(), String(WorkshopInfoView.pack_info(pack)["title"]))
	var stamp := StampShapeView.face_of(pack)
	view._hover_face = 0
	view._refresh_info()
	assert_string_contains(view.info_text(), "Zelle 1")
	assert_string_contains(view.info_text(), StampShapeView.cell_hint(StampShapeView.entry(stamp, 0)))

## Das Essenz-Paket öffnet hier wie jedes Stempel-Paket: drei Essenz-Stempel, Wahl 1.
func test_a_soul_pack_opens_as_cards() -> void:
	var view := _page_view()
	var choice := _card_choice(CardPack.SORT_SOUL)
	assert_not_null(choice)
	view.open(choice, CELL, 1, 5, true)
	assert_eq(view.mode(), PackChoiceView.MODE_CARDS)
	for i in choice.option_count():
		var card := choice.options[i] as Pack
		assert_true(card.targets_die(), "eine Essenz-Stempel")
		assert_eq(StampShapeView.soul_id(StampShapeView.face_of(card)), card.essence_id)
	assert_eq(view.counter_text(), "Wähle 1 von 3")

func test_an_option_is_found_under_its_bay() -> void:
	var view := _page_view()
	view.open(_card_choice(), CELL, 1, 5, true)
	await wait_process_frames(1)
	for i in 3:
		assert_eq(view.option_at_px(view.global_position + view.bay_rect(i).get_center()), i)
	assert_eq(view.option_at_px(view.global_position + Vector2(1, view.size.y - 1)), -1,
		"im Rahmen liegt keine Option")
