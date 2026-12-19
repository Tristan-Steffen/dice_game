extends GutTest
## Die BÜNDEL des Topfs auf dem Grubenboden: eine Karte je Bündel mit Zeilen in den Kennfarben,
## Klick meldet den Index genau einmal, ein Bündel heißt keine Wahl.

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

func test_one_card_per_bundle_with_name_and_lines() -> void:
	var offers := _offers(240)
	assert_eq(offers.size(), 3, "Kasse, Ware, Hauptgewinn")
	view.open(offers, 240, 1)
	assert_true(view.visible)
	for i in offers.size():
		var card := view.get_node_or_null("Card%d" % i)
		assert_not_null(card, "Karte %d" % i)
		var name_label := card.find_child("Name", true, false) as Label
		assert_eq(name_label.text, String(offers[i]["name"]))
		assert_eq(view.line_texts(i).size(), PotBundleView.lines_of(offers[i]).size())
		assert_gt(view.line_texts(i).size(), 0, "jedes Bündel nennt seinen Inhalt")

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

func test_click_reports_the_index_once() -> void:
	var offers := _offers(240)
	view.open(offers, 240, 2)
	var got: Array[int] = []
	view.chosen.connect(func(i: int) -> void: got.append(i))
	var center := view.card_center_px(1)
	assert_eq(view.column_at(center), 1)
	view.hover_at(center)
	assert_eq(view.hovered, 1, "Hover hebt die Karte")
	view.pick(view.column_at(center))
	view.pick(0)
	assert_eq(got, [1] as Array[int], "nur die erste Wahl zählt")

func test_one_bundle_means_no_choice() -> void:
	var offers := _offers(PotBundle.cheapest_ware() - 1)
	assert_eq(offers.size(), 1)
	view.open(offers, PotBundle.cheapest_ware() - 1, 1)
	assert_false(view.visible, "ein Bündel: keine Karten")
	assert_eq(view.column_at(view.card_center_px(0)), -1)
	var got: Array[int] = []
	view.chosen.connect(func(i: int) -> void: got.append(i))
	view.pick(0)
	assert_true(got.is_empty())

func test_text_is_readable_and_inside_the_cards() -> void:
	view.open(_offers(900), 900, 3)
	await wait_frames(2)
	for i in view.bundles.size():
		assert_gte(view.text_px(i), 14, "Karte %d bleibt lesbar" % i)
		var card := view.get_node("Card%d" % i) as Control
		for node in card.find_children("Line*", "Label", true, false):
			var label := node as Label
			assert_true(card.get_global_rect().grow(1.0).encloses(label.get_global_rect()),
				"'%s' bleibt in der Karte" % label.text)
