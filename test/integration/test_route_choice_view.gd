extends GutTest
## Die Deal-Wahl in der Grube (RouteChoiceView): drei Karten aus GameRun.route_view_state,
## Kopf mit Risiko-Stufe, der Stempel für den Boss-Würfel, volle Klausel-Texte, Fuß mit Blind.

var view: RouteChoiceView
var run: GameRun

## Das Maß des echten Grubenbodens (gemessen am Tisch).
const PIT_FLOOR := Vector2(985, 484)

func before_each() -> void:
	view = add_child_autofree(RouteChoiceView.new())
	view.size = PIT_FLOOR
	run = GameRun.new_run()

func _open() -> void:
	run.roll_route_offers()
	view.open(run.route_view_state())

func _cards() -> Array:
	var found := []
	_collect(view, found, "Button")
	return found

func _collect(node: Node, out: Array, kind: String) -> void:
	for child in node.get_children():
		if child.is_class(kind):
			out.append(child)
		_collect(child, out, kind)

func _label_texts() -> Array:
	var labels := []
	_collect(view, labels, "Label")
	var texts := []
	for label: Label in labels:
		texts.append(label.text)
	return texts

func _texts_contain(needle: String) -> bool:
	for text: String in _label_texts():
		if text.contains(needle):
			return true
	return false

func test_open_builds_three_cards() -> void:
	_open()
	assert_true(view.visible)
	assert_eq(_cards().size(), 3)

func test_the_head_names_the_risk_tier() -> void:
	_open()
	for name in ["Standardvertrag", "Risikovertrag", "Knebelvertrag"]:
		assert_true(_label_texts().has(name), "Stufenname %s" % name)

func test_every_card_shows_its_stamp() -> void:
	_open()
	await wait_frames(2)
	var state := run.route_view_state()
	for i in 3:
		var card: Dictionary = state["cards"][i]
		var grid := (_cards()[i] as Node).find_child("Grid", true, false) as Control
		assert_not_null(grid, "Karte %d trägt ihren Stempel" % i)
		var cells: Array = card["stamp"]["cells"]
		assert_eq(grid.get_child_count(), cells.size())
		for c in cells.size():
			var entry: Dictionary = cells[c]
			if entry["kind"] == StampNet.KIND_VALUE:
				var value := grid.get_child(c).find_child("Value", true, false) as Label
				assert_eq(value.text, "+%d" % int(entry["value"]))
		var column := grid.get_parent() as Control
		assert_true(Rect2(Vector2.ZERO, column.size).grow(0.5).encloses(Rect2(grid.position, grid.size)),
			"das Gitter bleibt in seinem Feld")

func test_a_material_cell_wears_its_baked_side() -> void:
	var tile := DealDeskView.stamp_cell({"kind": StampNet.KIND_MATERIAL,
		"material": DieMaterial.all()[0].id}, 80.0)
	add_child_autofree(tile)
	var picture := tile.find_child("Material", true, false) as TextureRect
	assert_not_null(picture)
	assert_not_null(picture.texture)

func test_every_clause_stands_with_value_and_word() -> void:
	run.owned_charms.append(Charm.shyster())
	_open()
	for card: Dictionary in run.route_view_state()["cards"]:
		for clause: Dictionary in card["bonus"] + card["malus"]:
			var parts := RouteChoiceView.clause_parts(String(clause["text"]))
			assert_true(_label_texts().has(parts["label"]), String(clause["id"]))
			if parts["value"] != "":
				assert_true(_label_texts().has(parts["value"]), String(clause["id"]))

func test_a_clause_text_splits_into_value_and_word() -> void:
	var cases := {
		"Glück +10 diese Runde.": ["+10", "Glück diese Runde"],
		"+1 ⚡ je geöffnetem Paket.": ["+1 ⚡", "je geöffnetem Paket"],
		"Auszahlung −25 %.": ["−25 %", "Auszahlung"],
		"Fumble: +$15.": ["+$15", "Fumble"],
		"Nachschub 3× gratis.": ["3×", "Nachschub gratis"],
		"Module ×2.": ["×2", "Module"],
		"+$1 je $10 Besitz.": ["+$1", "je $10 Besitz"],
		"Kein Geld.": ["", "Kein Geld"],
		"Laden: 2 Pakete weniger.": ["", "Laden: 2 Pakete weniger"],
	}
	for text: String in cases:
		var parts := RouteChoiceView.clause_parts(text)
		assert_eq([parts["value"], parts["label"]], cases[text], text)

## Jede Klausel hat ihre eigene Zeile: erst die Boni grün, dann der Malus rot.
func test_bonus_rows_stand_green_above_the_malus() -> void:
	seed(4)
	for i in 20:
		_open()
		var card: Dictionary = run.route_view_state()["cards"][0]
		if (card["malus"] as Array).is_empty():
			continue
		var bonus_row := (_cards()[0] as Node).find_child("Bonus_0", true, false) as Control
		var malus_row := (_cards()[0] as Node).find_child("Malus_0", true, false) as Control
		assert_not_null(bonus_row)
		assert_not_null(malus_row)
		assert_not_null(bonus_row.find_child("Icon", true, false), "jede Zeile trägt ihr Zeichen")
		assert_eq((bonus_row.find_child("Icon", true, false).get_child(0) as DealIconView).tint,
			CasinoStyle.DEAL_BONUS)
		assert_eq((malus_row.find_child("Icon", true, false).get_child(0) as DealIconView).tint,
			CasinoStyle.DEAL_MALUS)
		assert_lt(bonus_row.get_index(), malus_row.get_index(), "Boni vor dem Malus")
		return
	fail_test("kein Standardvertrag mit Malus gefallen")

## Die schwerste Karte: zwei lange Boni, ein langer Malus und der größte Stempel - nichts
## wird abgeschnitten.
func test_two_bonuses_a_malus_and_the_stamp_fit() -> void:
	_open()
	var state := run.route_view_state()
	var big_stamp := BossStamp.make(BossStamp.KREUZ, [StampNet.value_cell(12), StampNet.factor_cell(3),
		StampNet.value_cell(9), BossStamp.pointer_cell(Vector2i(1, 0)), StampNet.value_cell(4)],
		DealClause.Tier.THREE).view()
	var bonus_views: Array = []
	for clause_id in [DealClause.GOLDEN_HANDSHAKE, DealClause.REINSURANCE]:
		bonus_views.append({"id": clause_id, "name": "", "text": DealClause.text_for(clause_id, 2)})
	var malus_views: Array = [{"id": DealClause.BETTING_TAX, "name": "",
		"text": DealClause.text_for(DealClause.BETTING_TAX)}]
	for card: Dictionary in state["cards"]:
		card["stamp"] = big_stamp
		card["bonus"] = bonus_views
		card["malus"] = malus_views
	view.open(state)
	await wait_frames(2)
	for card: Button in _cards():
		var content: Control = card.get_child(0)
		assert_lte(content.get_combined_minimum_size().y, card.size.y + 0.5, "%s ragt über die Karte" % card.name)
		for node in card.find_children("*", "Label", true, false):
			var label := node as Label
			if label.autowrap_mode == TextServer.AUTOWRAP_OFF:
				continue
			assert_lte(label.get_line_count(), maxi(1, label.get_visible_line_count()),
				"%s: \"%s\" ist abgeschnitten" % [card.name, label.text])

func test_the_foot_names_the_blind() -> void:
	run.round_scores.assign([300])
	_open()
	var card: Dictionary = run.route_view_state()["cards"][1]
	var blind := (_cards()[1] as Node).find_child("Blind", true, false) as Label
	assert_eq(blind.text, BigNumber.short(int(card["blind_after"])))
	assert_true(_label_texts().has(RouteChoiceView.FOOT_WORD))

func test_every_card_fits_its_content() -> void:
	# Über viele Würfe, auch die Boss-Karten mit ihrer Seele: nichts ragt über die Karte.
	for i in 30:
		run.round_number = GameRun.GOAL_BLOCK if i % 3 == 0 else 1
		_open()
		await wait_frames(2)
		for card: Button in _cards():
			var content: Control = card.get_child(0)
			assert_lte(content.get_combined_minimum_size().y, card.size.y + 0.5,
				"Wurf %d: %s ragt über die Karte" % [i, card.name])

func test_clicking_a_card_selects_instead_of_signing() -> void:
	_open()
	var chosen: Array[int] = []
	view.route_selected.connect(func(index: int) -> void: chosen.append(index))
	assert_false(view.has_signal("route_chosen"), "die Karte unterschreibt nicht mehr")
	(_cards()[1] as Button).pressed.emit()
	assert_eq(chosen, [1] as Array[int])
	assert_eq(view.selected, 1)
	var rim := ((_cards()[1] as Button).get_theme_stylebox("normal") as StyleBoxFlat).border_color
	assert_eq(rim, RouteChoiceView.SELECTED_RIM, "Gold-Saum")
	(_cards()[2] as Button).pressed.emit()
	assert_eq(view.selected, 2, "die Wahl läßt sich wechseln")
	var old_rim := ((_cards()[1] as Button).get_theme_stylebox("normal") as StyleBoxFlat).border_color
	assert_ne(old_rim, RouteChoiceView.SELECTED_RIM)
	assert_true(run.route_offers.size() == 3, "gebucht ist nichts")

func test_the_boss_round_announces_itself() -> void:
	run.round_number = GameRun.GOAL_BLOCK
	run.roll_route_offers()
	view.open(run.route_view_state())
	assert_true(view.stress_round())
	assert_true(_label_texts().has(RouteChoiceView.STRESS_TITLE))
	for card: Dictionary in run.route_view_state()["cards"]:
		assert_true(_label_texts().has(String(card["soul"]["name"])), "die Seele steht auf der Karte")
	run.round_number = 1
	_open()
	assert_false(view.stress_round())

func test_reopening_replaces_the_old_cards() -> void:
	_open()
	var state := run.route_view_state()
	state["cards"] = [state["cards"][0]]
	view.open(state)
	assert_eq(_cards().size(), 1)

func test_the_unit_never_follows_the_width_alone() -> void:
	view.size = Vector2(2000, 200)
	var flat := view._unit()
	assert_almost_eq(flat, 200.0 / 46.0, 0.01, "flache Grube -> die Höhe bremst")
	view.size = Vector2(2000, 1200)
	assert_almost_eq(view._unit(), 20.0, 0.01)

func test_close_hides_the_page() -> void:
	_open()
	view.close()
	assert_false(view.visible)

func test_a_stamp_cell_answers_under_the_pointer() -> void:
	_open()
	await wait_frames(2)
	var card: Dictionary = run.route_view_state()["cards"][0]
	var grid := (_cards()[0] as Node).find_child("Grid", true, false) as Control
	var tile := grid.find_child("Cell_0", false, false) as Control
	assert_eq(view.stamp_entry_at(tile.get_global_rect().get_center()), card["stamp"]["cells"][0])
	assert_eq(view.stamp_entry_at(Vector2(-50, -50)), {})
