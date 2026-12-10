extends GutTest
## Die AUSLAGE als Seite im HUB: das Fenster malt seinen Schirm, meldet Teile und Buchten
## (Sitz, Chip, Fläche) und trägt Flächen, Auskunft-Display und Tasten. Nur Karten-Pakete -
## auch das Seelen-Paket - öffnen hier.

## Gemessen 1280 × 720: die liegende Karte.
const CARD := Vector2(194.4, 129.6)
## Die Seite im Hub (gerechnet am echten Tisch, 1280 × 720).
const PAGE := Rect2(1830.0, 2020.0, 1030.0, 1090.0)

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

## Drei Optionen stehen in EINER Reihe.
func test_the_bay_layout_puts_three_in_one_row() -> void:
	var seat := Vector2(120, 80)
	var wide := PackChoiceView.bay_layout(Rect2(0, 0, 2000, 400), seat, 3, 5.0, 0.0)
	assert_eq(wide["grid"], Vector2i(3, 1), "eine Reihe")
	assert_eq((wide["bays"] as Array).size(), 3)

## Die reine Rechnung: jede Bucht in der Fläche, Sitz und Chip darin, keine zwei überlappen.
func test_bays_lie_inside_the_area_without_overlap() -> void:
	var area := Rect2(10, 40, 900, 420)
	var seat := CARD * PackChoiceView.CARD_ROOM * 0.5
	for count in range(1, 4):
		var lay := PackChoiceView.bay_layout(area, seat, count, 9.0, 80.0)
		var bays: Array = lay["bays"]
		assert_eq(bays.size(), count)
		assert_lte(float(lay["cell"]), 80.0, "der Deckel hält")
		for i in count:
			var bay: Rect2 = bays[i]
			assert_true(area.grow(0.01).encloses(bay), "%d: Bucht %d in der Fläche" % [count, i])
			assert_true(bay.grow(0.01).encloses(lay["seats"][i]), "der Sitz in der Bucht")
			assert_true(bay.grow(0.01).encloses(lay["chips"][i]), "der Chip in der Bucht")
			for j in range(i + 1, count):
				assert_false(bay.intersects(bays[j]), "Bucht %d und %d überlappen nicht" % [i, j])

## Die Karte schrumpft nie: nur die Zelle ändert sich.
func test_cards_never_shrink() -> void:
	var view := _page_view()
	view.open(_card_choice_of(PackChoice.OPTIONS), CARD, 1, 5)
	for i in PackChoice.OPTIONS:
		assert_almost_eq(view.slot_rect(i).size.x, CARD.x * PackChoiceView.CARD_ROOM, 0.01,
			"die Karte schrumpft nie")
	assert_gt(view.net_cell(), 30.0, "die Flächen sind lesbar")
	assert_lte(view.net_cell(), view._unit() * PackChoiceView.CELL_CAP_UNITS + 0.01, "der Deckel")

## Oben der Kopf, unten links das Display, rechts die Tasten übereinander.
func test_head_and_foot_have_their_place() -> void:
	var cards := _page_view()
	cards.open(_card_choice(), CARD, 1, 5)
	var bounds := Rect2(Vector2.ZERO, cards.size).grow(0.01)
	var info := cards.part_rect("info")
	var key := cards.part_rect("key0")
	assert_true(bounds.encloses(info) and bounds.encloses(key))
	assert_gte(info.position.y, cards.lineup_area().end.y, "das Display unter den Buchten")
	assert_gte(key.position.x, info.end.x, "die Tasten rechts daneben")
	assert_gt(cards.part_rect("key1").position.y, key.end.y - 0.01, "Neu mischen unter Nehmen")
	assert_true(cards.part_rect("plate_energy").size.x > 0.0, "Karten zeigen die Energie")

## Die Teile in Display-Pixeln samt Fenstern: je Stempel-Zelle ein Fenster.
func test_parts_report_display_pixels_and_chip_windows() -> void:
	var cards := _page_view()
	cards.open(_card_choice_of(3), CARD, 1, 5)
	var parts := cards.parts_px()
	for name in ["frame", "plate_name", "plate_count", "info", "key0", "bay2", "seat2", "chip2"]:
		assert_true(parts.has(name), name)
	assert_eq((parts["frame"] as Rect2).position, cards.position)
	var stamp := StampShapeView.face_of(cards.choice.options[0] as Pack)
	assert_eq((parts["holes"][0] as Array).size(), StampShapeView.cell_count(stamp),
		"je Stempel-Zelle ein Fenster, kein Kreuz")
	assert_eq((parts["ranks"] as Array).size(), 3)

func test_cards_report_their_seats_in_display_pixels() -> void:
	var view := _page_view()
	view.open(_card_choice_of(3), CARD, 1, 5)
	var centers := view.slot_centers()
	assert_eq(centers.size(), 3)
	for i in 3:
		assert_true(centers[i].is_equal_approx(view.position + view.slot_rect(i).get_center()))
		assert_true(PAGE.has_point(centers[i]), "Platz %d liegt auf der Seite" % i)

# --- Die BÜHNE ---------------------------------------------------------------------

func test_cards_open_their_faces_when_they_landed() -> void:
	var view := _page_view()
	view.open(_card_choice(), CARD, 1, 5)
	assert_false(view.net_shown(0), "die Flächen gehen erst mit der Landung auf")
	assert_false(view.choosing())
	view.options_landed()
	assert_true(view.net_shown(0))
	assert_true(view.choosing())
	assert_eq(view.body_state()["count"], view.counter_text().to_upper())
	assert_eq(view.counter_text(), "Wähle 1 von 3")

## Eine Wahl: die neue Karte löst die alte ab.
func test_one_pick_replaces_the_last() -> void:
	var view := _page_view()
	view.open(_card_choice(), CARD, 1, 5, true)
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
	view.open(choice, CARD, 1, 5)
	for i in choice.option_count():
		assert_eq(view.option_shelf_column(i), Pack.shelf_rank(choice.options[i] as Pack))
	assert_eq(view.option_shelf_column(-1), -1)
	view.magazin_counts = [3, 1, 0, 2]
	assert_eq(view.magazin_line(0), "Im Magazin: %d dieser Sorte"
		% [3, 1, 0, 2][view.option_shelf_column(0)])
	view._on_slot_hover(0, true)
	assert_string_contains(view.info_text(), "Im Magazin:", "die Auskunft nennt das Magazin")

## Nehmen und Neu mischen; die Energie steht im Kopf.
func test_the_keys_take_and_reshuffle() -> void:
	var view := _page_view()
	view.open(_card_choice(), CARD, 2, 7, true)
	var keys := view.key_states()
	assert_eq(keys.size(), 2)
	assert_string_contains(String(keys[1]["text"]), "NEU MISCHEN")
	assert_true(bool(keys[1]["enabled"]))
	assert_eq(view.body_state()["energy"], "ENERGIE 7")
	assert_false(view.body_state().has("rule"), "keine Tausch-Regel mehr")

func test_take_reports_through_confirmed() -> void:
	var view := _page_view()
	view.open(_card_choice(), CARD, 1, 5, true)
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
	view.open(choice, CARD, 1, 5, true)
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

## Das Seelen-Paket öffnet hier wie jedes Karten-Paket: drei Seelen-Karten, Wahl 1.
func test_a_soul_pack_opens_as_cards() -> void:
	var view := _page_view()
	var choice := _card_choice(CardPack.SORT_SOUL)
	assert_not_null(choice)
	view.open(choice, CARD, 1, 5, true)
	assert_eq(view.mode(), PackChoiceView.MODE_CARDS)
	for i in choice.option_count():
		var card := choice.options[i] as Pack
		assert_true(card.targets_die(), "eine Seelen-Karte")
		assert_eq(StampShapeView.soul_id(StampShapeView.face_of(card)), card.essence_id)
	assert_eq(view.counter_text(), "Wähle 1 von 3")

func test_an_option_is_found_under_its_bay() -> void:
	var view := _page_view()
	view.open(_card_choice(), CARD, 1, 5, true)
	await wait_process_frames(1)
	for i in 3:
		assert_eq(view.option_at_px(view.global_position + view.bay_rect(i).get_center()), i)
	assert_eq(view.option_at_px(view.global_position + Vector2(1, view.size.y - 1)), -1,
		"im Rahmen liegt keine Option")
