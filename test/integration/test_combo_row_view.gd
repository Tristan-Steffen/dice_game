extends GutTest
## Die ANZEIGE einer Ebene der Pyramide: Zahlen aus der Zelle, Licht, Rampenlicht, liegende Kombination und Ansage - je
## Platte, ohne die anderen zu berühren. Ebene 3 trägt drei Platten.

var view: ComboRowView
var keys: Array[String]

func before_each() -> void:
	view = ComboRowView.new()
	add_child_autofree(view)
	view.setup(3)
	keys = ComboRows.keys_of(3)

func _text(part_name: String, line: int) -> Label3D:
	return view.find_child("%s%d" % [part_name, line], true, false) as Label3D

func _sync(key: String, points: int, mult: int) -> void:
	var cell := ComboCellView.new()
	add_child_autofree(cell)
	cell.combo_name = DiceScoring.label_for(key)
	cell.set_score(points, mult)
	view.sync_cell(key, cell)

func _span(label: Label3D) -> Vector2:
	var width := ThemeDB.fallback_font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, label.font_size).x * label.pixel_size
	return Vector2(label.position.x - width * 0.5, label.position.x + width * 0.5)

func test_a_plate_shows_the_own_values_of_its_cell() -> void:
	_sync(keys[1], 60, 15)
	assert_eq(_text("Name", 1).text, ComboRowView.plate_name(keys[1]))
	assert_eq(_text("Points", 1).text, "+60")
	assert_eq(_text("Mult", 1).text, "+15")
	assert_eq(_text("Name", 0).text, "", "die Nachbarplatte bleibt")

func test_name_and_numbers_stay_on_their_plate() -> void:
	for row in ComboRows.ROWS:
		var level := ComboRowView.new()
		add_child_autofree(level)
		level.setup(row)
		for slot in ComboRows.slots_of(row):
			var cell := ComboCellView.new()
			add_child_autofree(cell)
			cell.set_score(123456789, 98765)
			level.sync_cell(ComboRows.key_at(row, slot), cell)
			var plate := ComboRowView.text_rect(row, slot)
			var spans: Array[Vector2] = []
			for part_name in ["Name", "Points", "Mult"]:
				spans.append(_span(level.find_child("%s%d" % [part_name, slot], true, false)))
				assert_true(spans[-1].x >= plate.position.x and spans[-1].y <= plate.end.x, "%s: %s" % [ComboRows.key_at(row, slot), part_name])
			assert_lt(spans[1].y, spans[2].x, "die Punkte vor dem Mult")

func _body_color(slot: int) -> Color:
	return ((view.find_child("Platte%d" % slot, true, false) as MeshInstance3D).material_override as StandardMaterial3D).albedo_color

func test_light_marks_only_its_plate() -> void:
	view.set_light(keys[1], ComboRowView.LIT)
	assert_eq(view.light(keys[1]), ComboRowView.LIT)
	assert_eq(view.light(keys[0]), 0.0)
	assert_true(_body_color(1).is_equal_approx(ComboRowView.BODY_LIT))
	assert_true(_body_color(0).is_equal_approx(ComboRowView.BODY_REST))
	assert_eq(_text("Name", 1).modulate, ComboRowView.NAME_LIT)
	assert_eq(_text("Name", 0).modulate, ComboRowView.NAME_COLOR)
	view.set_light(keys[1], 1.0)
	assert_true(_body_color(1).is_equal_approx(ComboRowView.BODY_SOURCE), "die Quelle leuchtet stärker")

func test_only_lit_modules_shine() -> void:
	view.set_sockets([ComboPart.relay(), ComboPart.relay(), null])
	view.set_light(keys[0], ComboRowView.LIT)
	view.set_light(keys[1], 0.0, 1.0)
	assert_false(view.slot_body(0).resting(), "getroffen")
	assert_false(view.slot_body(0).dimmed())
	assert_true(view.slot_body(1).resting())
	assert_true(view.slot_body(1).dimmed(), "außerhalb des Lichts")
	view.set_light(keys[1], 0.0)
	assert_false(view.slot_body(1).dimmed(), "in Ruhe zeigt es seine Farbe")

func test_the_arrival_flash_leaves_the_light_alone() -> void:
	view.set_light(keys[0], 1.0)
	view.play_arrival_flash(keys[0])
	await wait_seconds(0.1)
	assert_gt(view.plate_flash(keys[0]), 0.5)
	assert_eq(view.light(keys[0]), 1.0)
	await wait_seconds(1.3)
	assert_almost_eq(view.plate_flash(keys[0]), 0.0, 0.001)
	assert_true(_body_color(0).is_equal_approx(ComboRowView.BODY_SOURCE), "die liegende bleibt golden")

func test_the_spotlight_falls_on_one_plate() -> void:
	view.set_spotlight(keys[2], true)
	assert_true(view.spotlit(keys[2]))
	assert_false(view.spotlit(keys[0]))
	assert_true(view.is_processing(), "die Platte atmet")
	view.set_spotlight(keys[2], false)
	assert_false(view.is_processing())

func test_two_spotlights_breathe_until_each_goes_out() -> void:
	view.set_spotlight(keys[0], true)
	view.set_spotlight(keys[2], true)
	view.set_spotlight(keys[0], false)
	assert_eq([view.spotlit(keys[0]), view.spotlit(keys[1]), view.spotlit(keys[2])], [false, false, true])
	assert_true(view.is_processing(), "die andere atmet weiter")

func test_a_lying_combination_changes_nothing_in_the_display() -> void:
	_sync(keys[0], 60, 15)
	var before := [_text("Name", 0).modulate, _text("Points", 0).text, _body_color(0)]
	assert_eq(view.option(keys[0]), ComboRowView.Option.OFF)
	view.set_option(keys[0], ComboRowView.Option.BEST, 480)
	assert_eq(view.option(keys[0]), ComboRowView.Option.BEST)
	assert_eq(view.option_score(keys[0]), 480.0)
	assert_eq(view.option(keys[1]), ComboRowView.Option.OFF)
	assert_eq([_text("Name", 0).modulate, _text("Points", 0).text, _body_color(0)], before)
	view.set_option(keys[0], ComboRowView.Option.OFF)
	assert_eq(view.option(keys[0]), ComboRowView.Option.OFF)

func test_the_call_mark_stands_above_its_plate() -> void:
	view.set_call(keys[1], "ANSAGE ×3", Color.CYAN)
	assert_eq(view.call_text(keys[1]), "ANSAGE ×3")
	assert_eq(view.call_text(keys[0]), "")
	var mark := view.find_child("Ansage1", true, false) as Node3D
	assert_almost_eq(mark.position.x, view.plate_center(1).x, 0.001)
	assert_lte(mark.position.z + ComboRowView.CALL_DEEP * 0.5, -ComboRowView.DEEP * 0.5 + 0.001, "es deckt nichts auf der Platte")
	assert_lt(ComboRowView.CALL_DEEP, ComboRowView.FALL, "und keine darüber")
	view.set_call(keys[1], "", Color.CYAN)
	assert_false(mark.visible)

# --- Zwilling und Verschmelzen ----------------------------------------------------------------

func test_a_twin_glows_green_apart_from_free_and_hovered_places() -> void:
	view.set_sockets([ComboPart.relay(), ComboPart.starter(), null])
	view.set_socket_beckon(true, true)
	view.set_socket_twins([0])
	assert_true(view.socket_twin(0))
	assert_eq(view.rim_color(0), ComboRowView.TWIN_COLOR)
	assert_eq(view.rim_color(1), ComboRowView.BECKON_COLOR)
	view.set_socket_hover(0)
	assert_eq(view.rim_color(0), ComboRowView.TWIN_COLOR, "auch unter dem Zeiger grün")
	view.set_socket_twins([])
	assert_eq(view.rim_color(0), ComboRowView.HOVER_COLOR)

func test_merging_shows_the_old_twin_until_the_new_one_rises() -> void:
	var old := ComboPart.relay()
	view.set_sockets([old, null, null])
	var merged := old.merged(ComboPart.relay())
	view.set_sockets([merged, null, null])
	view.hold_twin(0, old)
	assert_eq(view.socket_part(0), merged, "die Belegung steht schon")
	assert_false(view.slot_body(0).visible)
	view.contract_twin(0)
	await wait_seconds(ComboPartBody.CONTRACT_TIME + 0.05)
	view.rise_twin(0)
	assert_true(view.slot_body(0).visible)
	assert_lt(view.slot_body(0).shape_share(), 0.5, "die Form wächst erst heraus")
	await wait_seconds(ComboPartBody.RISE_TIME + 0.1)
	assert_almost_eq(view.slot_body(0).shape_share(), 1.0, 0.001)
	assert_eq(view.find_children("Modul*", "ComboPartBody", true, false).size(), 1, "der alte ist fort")

func test_the_hard_way_owes_nothing() -> void:
	var old := ComboPart.relay()
	var merged := old.merged(ComboPart.relay())
	view.set_sockets([merged, ComboPart.starter(), null])
	view.hold_twin(0, old)
	view.contract_twin(0)
	view.set_slot_away(1, true)
	view.show_gain(1, "+4", Color.CYAN)
	assert_false(view.slot_body(1).visible)
	view.settle_hard()
	for slot in 2:
		assert_true(view.slot_body(slot).visible)
		assert_eq(view.slot_body(slot).position, Vector3.ZERO)
		assert_eq(view.slot_body(slot).shape_share(), 1.0)
	assert_eq(view.gain_text(1), "")
	assert_false(view.holds_twin(0))

func test_the_gain_of_a_module_stands_above_it_and_fades() -> void:
	view.set_sockets([ComboPart.series_resistor(), null, null])
	view.show_gain(0, "+4", Color.CYAN)
	view.show_gain(0, "+10", Color.CYAN)
	assert_eq(view.gain_text(0), "+10", "die neue löst die alte ab")
	var label := view.find_children("Zuwachs*", "Label3D", true, false).back() as Label3D
	assert_gt(label.position.y, ComboPartBody.HULL.z, "über dem Modul")
	await wait_seconds(ComboRowView.GAIN_TIME + 0.5)
	assert_eq(view.gain_text(0), "")

func test_a_held_counter_shows_the_old_value_until_its_beat() -> void:
	var part := ComboPart.counter_part()
	view.set_sockets([part, null, null])
	var body := view.slot_body(0)
	body.hold_state()
	part.counter = 4
	view.flash_socket(0)
	view.set_part_context({"first_hand": true})
	assert_eq(body.digits_text(), "001", "gebucht, aber noch nicht gezeigt")
	body.release_state()
	assert_eq(body.digits_text(), "005")
	assert_false(body.holds_state())

func test_a_foreign_key_is_harmless() -> void:
	var foreign := ComboRows.keys_of(1)[0]
	view.set_light(foreign, 1.0)
	view.flash_plate(foreign)
	view.set_call(foreign, "X", Color.RED)
	view.set_option(foreign, ComboRowView.Option.BEST, 1)
	assert_eq(view.light(foreign), 0.0)
	assert_true(_body_color(0).is_equal_approx(ComboRowView.BODY_REST))
