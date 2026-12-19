extends GutTest
## Die Spalten der BÜNDEL im Hub (docs/plan_topf_haufen.md): je Feld (Kasse, Ware, Hauptgewinn)
## eine Spalte mit Zeilen in den Kennfarben, unter ihrem Haufen; Wahl meldet den Index genau einmal.

var view: PotBundleView
var run: GameRun

func before_each() -> void:
	view = add_child_autofree(PotBundleView.new())
	view.position = Vector2(100, 50)
	view.size = Vector2(1200, 430)
	run = GameRun.new_run()

func _offers(value: int) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	return PotBundle.roll(run, value, rng)

func test_one_column_per_field_with_name_and_lines() -> void:
	var offers := _offers(240)
	assert_eq(offers.size(), 3, "Kasse, Ware, Hauptgewinn")
	view.open(offers, 240, 1)
	for i in offers.size():
		var field := PotBundleView.field_of(offers[i])
		assert_eq(field, i, "die Felder liegen fest: links Kasse, Mitte Ware, rechts Hauptgewinn")
		var card := view.card_of(field)
		assert_not_null(card, "Spalte %d" % field)
		var name_label := card.find_child("Name", true, false) as Label
		assert_eq(name_label.text, String(offers[i]["name"]))
		assert_eq(view.line_texts(field).size(), PotBundleView.lines_of(offers[i]).size())
		assert_gt(view.line_texts(field).size(), 0, "jedes Bündel nennt seinen Inhalt")

func test_columns_stand_under_their_heaps() -> void:
	view.open(_offers(240), 240, 1)
	view.set_columns([200.0, 600.0, 1000.0], 300.0)
	for field in 3:
		assert_almost_eq(view.column_center(field).x, [200.0, 600.0, 1000.0][field], 0.5)
		assert_almost_eq((view.current_layout()["columns"][field] as Rect2).size.x, 300.0, 0.5)
	view.max_height = 300.0
	assert_lte((view.current_layout()["columns"][0] as Rect2).end.y, 300.0)

func test_a_missing_bundle_leaves_its_field_empty() -> void:
	var offers := _offers(240)
	offers.remove_at(2)
	view.open(offers, 240, 1)
	view.visible = true
	assert_null(view.card_of(2), "ohne Hauptgewinn bleibt das rechte Feld leer")
	assert_eq(view.column_at(view.column_center(2)), -1)
	assert_eq(view.column_at(view.column_center(1)), 1)

func test_lines_wear_the_colour_law() -> void:
	var money := PotBundleView.item_line({"kind": PotBundle.ITEM_MONEY, "amount": 12})
	assert_eq(String(money["text"]), "$12")
	assert_eq(money["color"], CasinoStyle.MONEY)
	var energy := PotBundleView.item_line({"kind": PotBundle.ITEM_ENERGY, "amount": 3})
	assert_eq(energy["color"], CasinoStyle.ENERGY)
	var pack := Pack.material_pack()
	var stamp := PotBundleView.item_line({"kind": PotBundle.ITEM_STAMP, "pack": pack})
	assert_eq(stamp["color"], StampStoreView.pack_tint(pack), "Stempel in ihrer Sortenfarbe")
	var same := PotBundleView.lines_of({"items": [{"kind": PotBundle.ITEM_STAMP, "pack": pack},
		{"kind": PotBundle.ITEM_STAMP, "pack": pack}]})
	assert_eq(same.size(), 1, "gleiche Stücke stehen in einer Zeile")
	assert_string_starts_with(String(same[0]["text"]), "2× ")

func test_a_pick_reports_the_index_once() -> void:
	var offers := _offers(240)
	view.open(offers, 240, 2)
	view.visible = true
	var got: Array[int] = []
	view.chosen.connect(func(i: int) -> void: got.append(i))
	var center := view.column_center(1)
	assert_eq(view.column_at(center), 1)
	view.set_hovered(1)
	assert_eq(view.hovered, 1, "Hover hebt die Spalte")
	view.pick_field(view.column_at(center))
	view.pick_field(0)
	assert_eq(got, [1] as Array[int], "nur die erste Wahl zählt")

func test_one_bundle_means_no_choice() -> void:
	var offers := _offers(PotBundle.cheapest_ware() - 1)
	assert_eq(offers.size(), 1)
	view.open(offers, PotBundle.cheapest_ware() - 1, 1)
	assert_false(view.has_choice())
	assert_null(view.card_of(0), "ein Bündel: keine Spalten")
	var got: Array[int] = []
	view.chosen.connect(func(i: int) -> void: got.append(i))
	view.pick(0)
	assert_true(got.is_empty())

func test_text_is_readable_and_inside_the_columns() -> void:
	view.open(_offers(900), 900, 3)
	await wait_frames(2)
	for field in 3:
		var card := view.card_of(field)
		if card == null:
			continue
		assert_gte(view.text_px(field), 14, "Spalte %d bleibt lesbar" % field)
		for node in card.find_children("Line*", "Label", true, false):
			var label := node as Label
			assert_true(card.get_global_rect().grow(1.0).encloses(label.get_global_rect()),
				"'%s' bleibt in der Spalte" % label.text)
