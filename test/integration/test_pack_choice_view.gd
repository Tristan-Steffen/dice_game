extends GutTest
## Die Seite ÖFFNUNG im HUB: Kopf, drei Karten (Band, Bild, Bett, Name, Wirkung, Fuß), darunter die
## Tasten, unten die Auskunft. Nur Stempel-Pakete - auch das Essenz-Paket - öffnen hier.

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
		for part: String in ["band", "name", "text", "foot"]:
			assert_true(view.bay_rect(i).grow(0.01).encloses(view.part_rect("%s%d" % [part, i])), part)
		assert_gt(view.part_rect("text%d" % i).size.y, 50.0, "die Wirkung hat Platz")
		if i > 0:
			assert_false(view.bay_rect(i).intersects(view.bay_rect(i - 1)), "keine Überlappung")
			assert_almost_eq(view.bay_rect(i).position.y, view.bay_rect(0).position.y, 0.01, "eine Reihe")

## Die reine Rechnung schrumpft Ränder, nie die Zelle.
func test_tight_pages_shrink_margins_not_cells() -> void:
	var tight := PackChoiceView.tray_layout(Rect2(0, 0, 890.0, 700.0), 3, 72.0, 10.0)
	assert_true(bool(tight["fits"]))
	assert_almost_eq((tight["grids"][0] as Rect2).size.x, 288.0, 0.01)
	assert_lt(float(tight["pad"]), 10.0 * PackChoiceView.PAD_UNITS)
	var none := PackChoiceView.tray_layout(Rect2(0, 0, 800.0, 700.0), 3, 72.0, 10.0)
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

## Jede Karte sagt Name und Wirkung, ohne daß der Zeiger darauf liegt.
func test_every_card_states_name_and_effect() -> void:
	for sort: String in [CardPack.SORT_NUMBER, CardPack.SORT_MATERIAL, CardPack.SORT_SOUL]:
		var view := _page_view()
		view.open(_card_choice(sort), CELL, 1, 5, true)
		assert_true(view.bays_fit(), sort)
		for i in 3:
			var card := view.get_node("Karte%d" % i)
			var pack := view.option_pack(i)
			assert_eq((card.get_node("Name") as Label).text, PackChoiceView.title_of(pack))
			assert_eq((card.get_node("Wirkung") as RichTextLabel).get_parsed_text(), PackChoiceView.effect_of(pack))
			assert_ne(PackChoiceView.effect_of(pack), "")
			assert_eq((card.get_node("Seltenheit") as Label).text, Pack.rarity_name(pack.rarity).to_upper())

func test_titles_and_effects_per_sort() -> void:
	var essence := Pack.essence_card(Essence.SODIUM_VAPOR)
	assert_eq(PackChoiceView.title_of(essence), "Natriumdampf")
	assert_eq(PackChoiceView.effect_of(essence), "+$3 je Mitwürfel")
	assert_eq(PackChoiceView.shape_line(essence), "")
	var ruby := Pack.material_stamp_pack(DieMaterial.RUBY, 2)
	assert_eq(PackChoiceView.title_of(ruby), "Rubin · Stufe II")
	assert_eq(PackChoiceView.effect_of(ruby), "+10 Mult")
	var number := Pack.number_pack()
	assert_eq(PackChoiceView.title_of(number), number.stamp.shape_name())
	assert_string_contains(PackChoiceView.effect_of(number), "Augen")

## Jedes Sonder-Stück findet Namen und Wirkung.
func test_special_options_speak_too() -> void:
	for op: String in [StampNet.OP_MIRROR, StampNet.OP_DOUBLER, StampNet.OP_TWIN]:
		var pack := Pack.operator_pack(op)
		assert_eq(PackChoiceView.title_of(pack), pack.display_name)
		assert_ne(PackChoiceView.effect_of(pack), "")
	assert_eq(PackChoiceView.effect_of(Pack.catalyst(Pack.CATALYST_GROUND)), Pack.catalyst_effect(Pack.CATALYST_GROUND))

## Essenz-Karten zeigen statt des Drucks das Feld ihrer Essenz; die Auskunft nennt den Bestand.
func test_soul_cards_show_their_tile() -> void:
	var view := _page_view()
	view.stock_note = "24 von 24 Würfeln tragen noch keine Essenz."
	view.open(_card_choice(CardPack.SORT_SOUL), CELL, 1, 5, true)
	assert_true(view.labeled())
	var card := view.get_node("Karte0")
	assert_eq((card.get_node("Zeichen") as Label).text, Essence.symbol_of(view.option_pack(0).essence_id))
	assert_not_null(card.get_node("Feld"))
	view.magazin_counts = [3, 1, 0, 2, 4]
	view._on_slot_hover(0, true)
	assert_string_contains(view.info_text(), Essence.by_id(view.option_pack(0).essence_id).description)
	assert_string_contains(view.info_text(), view.stock_note)
	assert_false(view.info_text().contains("Im Lager:"))
	assert_eq(view.net_face_at(0, view.grid_rect(0).get_center()), PackChoiceView.NO_FACE)

## Die Teile in Display-Pixeln: je Bucht Rahmen, Raster, Bett, Schild.
func test_parts_report_display_pixels() -> void:
	var cards := _page_view()
	cards.open(_card_choice_of(3), CELL, 1, 5)
	var parts := cards.parts_px()
	for name in ["frame", "plate_name", "plate_count", "info", "key0", "key2", "bay2", "grid2", "bed2", "text2"]:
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
	assert_eq(view.body_state()["count"], "WÄHLE 1 VON 3")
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
	view.open(choice, CELL, 1, 5, true)
	for i in choice.option_count():
		assert_eq(view.option_shelf_column(i), Pack.shelf_rank(choice.options[i] as Pack))
	assert_eq(view.option_shelf_column(-1), -1)
	view.magazin_counts = [3, 1, 0, 2]
	assert_eq(view.magazin_line(0), "Im Lager: %d dieser Sorte"
		% [3, 1, 0, 2][view.option_shelf_column(0)])
	view._on_slot_hover(0, true)
	assert_string_contains(view.info_text(), "Im Lager:", "die Auskunft nennt das Lager")

## Verdeckt bleibt eine Option, bis sie an der Reihe ist; die Landung deckt den Rest auf.
func test_options_stay_covered_until_revealed() -> void:
	var view := _page_view()
	view.open(_card_choice(), CELL, 1, 5)
	assert_false((view.get_node("Karte1") as Control).visible)
	view.reveal(1)
	assert_true(view.is_revealed(1))
	assert_true((view.get_node("Karte1") as Control).visible)
	assert_false(view.is_revealed(0))
	view._on_slot_hover(0, true)
	assert_false(view.info_text().contains(PackChoiceView.title_of(view.option_pack(0))), "die Auskunft verrät nichts")
	view.options_landed()
	for i in 3:
		assert_true(view.is_revealed(i))

## Die beste Option kommt zuletzt und hält vorher inne, wenn sie herausragt.
func test_the_best_option_is_revealed_last() -> void:
	var plan := PackChoiceView.reveal_plan([0, 3, 1], 0.2)
	assert_almost_eq(plan[0], 0.0, 0.001)
	assert_almost_eq(plan[2], 0.2, 0.001)
	assert_almost_eq(plan[1], 0.4 + PackChoiceView.REVEAL_HOLD, 0.001)
	assert_almost_eq(PackChoiceView.reveal_plan([1, 1, 1], 0.2)[2], 0.4, 0.001, "gleich gute warten nicht")
	assert_eq(PackChoiceView.reveal_plan([], 0.2).size(), 0)

## Gewählt bleibt die Beschreibung stehen, wenn der Zeiger geht; die anderen bleiben wählbar.
func test_a_pick_keeps_its_description_and_the_others_answer() -> void:
	var view := _page_view()
	view.open(_card_choice(), CELL, 1, 5, true)
	view._on_slot_hover(0, true)
	view.toggle(0)
	view._on_slot_hover(0, false)
	assert_string_contains(view.info_text(), PackChoiceView.title_of(view.option_pack(0)))
	assert_eq(view.bay_state(1), "rest")
	view._on_slot_hover(1, true)
	assert_eq(view.bay_state(1), "hover")
	assert_string_contains(view.info_text(), PackChoiceView.title_of(view.option_pack(1)))
	assert_eq(view.mark_text(0), "GEWÄHLT")

## Der Ausbau einer Essenz: ihre wirkliche Zahl, und ab zwei Ladungen nennt das Band sie.
func test_a_mastered_essence_names_its_number_and_charges() -> void:
	var before := PathText.paths
	var paths := {"essence:halogen": ItemPath.last("essence:halogen")}
	var choice := _card_choice(CardPack.SORT_SOUL)
	choice.options = [Pack.essence_card(Essence.HALOGEN).lift({}, paths), Pack.essence_card(Essence.NEON).lift({}, paths)]
	PathText.paths = paths
	var view := _page_view()
	view.open(choice, CELL, 1, 5, true)
	assert_eq([view.mark_text(0), view.mark_text(1)], ["2 LADUNGEN", ""])
	assert_string_contains(PackChoiceView.effect_of(view.option_pack(0)), "+16 Mult")
	PathText.paths = before

## NEHMEN ruht ohne Wahl und nennt sonst, was es nimmt; der Preis steht bei der Energie.
func test_the_keys_take_and_reshuffle() -> void:
	var view := _page_view()
	view.open(_card_choice(CardPack.SORT_SOUL), CELL, 2, 7, true)
	var keys := view.key_states()
	assert_eq(keys.size(), 3)
	assert_false(bool(keys[0]["enabled"]), "ohne Wahl nimmt nichts")
	assert_eq(String(keys[1]["text"]), "NEU MISCHEN · 2 ENERGIE\nEINMAL · DU HAST 7")
	assert_true(bool(keys[1]["enabled"]))
	view.toggle(1)
	assert_eq(String(view.key_states()[0]["text"]), "%s NEHMEN" % view.option_pack(1).display_name.to_upper())
	view.open(view.choice, CELL, -1, 7, true)
	assert_eq(String(view.key_states()[1]["text"]), "SCHON GEMISCHT")
	assert_false(bool(view.key_states()[1]["enabled"]))
	view.open(view.choice, CELL, 2, 1, true)
	assert_false(bool(view.key_states()[1]["enabled"]), "zu wenig Energie")

## NICHTS NEHMEN fragt einmal nach; Wahl oder Weggehen vergißt die Frage.
func test_skipping_asks_once() -> void:
	var view := _page_view()
	view.open(_card_choice(), CELL, 1, 5, true)
	var got: Array = []
	view.confirmed.connect(func(indices: Array) -> void: got.append(indices))
	view._on_key_pressed(0)
	view._on_key_pressed(2)
	assert_eq(got, [], "weder NEHMEN ohne Wahl noch der erste Klick")
	view._on_key_left(2)
	view._on_key_pressed(2)
	view.toggle(0)
	view._on_key_pressed(2)
	assert_eq(got, [], "die Frage war vergessen")
	view._on_key_pressed(2)
	assert_eq(got, [[]])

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
	view._on_slot_hover(0, true)
	var pack := choice.options[0] as Pack
	assert_string_contains(view.info_text(), PackChoiceView.title_of(pack))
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

func test_the_longest_heading_fits_its_plate() -> void:
	for sort: String in [CardPack.SORT_NUMBER, CardPack.SORT_MATERIAL, CardPack.SORT_SOUL]:
		var run := GameRun.new_run()
		run.money = 999
		var view := PackChoiceView.new()
		add_child_autofree(view)
		view.size = PAGE.size
		view.open(run.purchase_card_pack(CardPack.make(sort, Pack.RARITY_UNCOMMON), 1), CELL, 1, 5, true)
		for plate: Label in view._plates.values():
			var used := plate.get_theme_font("font").get_string_size(plate.text, HORIZONTAL_ALIGNMENT_LEFT, -1,
				plate.get_theme_font_size("font_size")).x
			assert_gt(used, 0.0)
			assert_lte(used, plate.size.x, plate.text)
