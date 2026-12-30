extends GutTest
## Die ANZEIGE einer Kombinations-Reihe: Zahlen aus der Zelle, Gold, Drossel, Rampenlicht, liegende
## Kombination und Ansage - je Zeile, ohne die anderen zu berühren.

var view: ComboRowView
var keys: Array[String]

func before_each() -> void:
	view = ComboRowView.new()
	add_child_autofree(view)
	view.setup(0, 25.85, 3.36)
	keys = ComboRows.keys_of(0)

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

func test_a_line_shows_the_values_of_its_cell() -> void:
	_sync(keys[1], 60, 15)
	assert_eq(_text("Name", 1).text, DiceScoring.label_for(keys[1]))
	assert_eq(_text("Points", 1).text, "60")
	assert_eq(_text("Mult", 1).text, "×15")
	assert_eq(_text("State", 1).text, "")
	assert_eq(_text("Name", 0).text, "", "die Nachbarzeile bleibt")

func test_the_numbers_stand_in_fixed_columns() -> void:
	_sync(keys[0], 60, 15)
	_sync(keys[1], 8, 4)
	_sync(keys[2], 123456789, 98765)
	for column in ["Points", "Mult"]:
		for line in [1, 2]:
			assert_almost_eq(_span(_text(column, line)).y, _span(_text(column, 0)).y, 0.001, "%s rechtsbündig" % column)
	for line in 3:
		assert_lt(_span(_text("Name", line)).y, _span(_text("Points", line)).x, "der Name endet vor den Punkten")
		assert_lt(_span(_text("Points", line)).y, _span(_text("Mult", line)).x, "die Punkte vor dem Mult")
		assert_lt(_span(_text("Mult", line)).y, view.seam_x(), "alles in der Anzeige")

func test_gold_marks_only_its_line() -> void:
	view.set_glow(keys[1], 1.0)
	assert_eq(view.glow(keys[1]), 1.0)
	assert_eq(view.glow(keys[0]), 0.0)
	assert_true((view.find_child("Grund1", true, false) as Node3D).visible)
	assert_false((view.find_child("Grund0", true, false) as Node3D).visible)
	assert_eq(_text("Name", 1).modulate, ComboRowView.NAME_LIT)
	assert_eq(_text("Name", 0).modulate, ComboRowView.NAME_COLOR)
	assert_true(view.band_color().is_equal_approx(ComboRowView.HIGHLIGHT_COLOR), "die Leiste geht mit")
	view.set_glow(keys[1], 0.0)
	assert_eq(view.band_color(), ComboRowView.BAND_COLOR)

func test_the_arrival_flash_returns_to_the_rest_of_its_line() -> void:
	view.set_glow(keys[0], 1.0)
	view.play_arrival_flash(keys[0])
	view.play_arrival_flash(keys[2])
	await wait_seconds(0.1)
	assert_gt(view.glow(keys[0]), 1.0)
	await wait_seconds(1.3)
	assert_almost_eq(view.glow(keys[0]), 1.0, 0.001, "die liegende bleibt golden")
	assert_almost_eq(view.glow(keys[2]), 0.0, 0.001)

func test_the_spotlight_falls_on_one_line() -> void:
	view.set_spotlight(keys[2], true)
	assert_true(view.spotlit(keys[2]))
	assert_false(view.spotlit(keys[0]))
	assert_true(view.is_processing(), "die Zeile atmet")
	view.set_spotlight(keys[2], false)
	assert_false(view.is_processing())

func test_two_spotlights_breathe_until_each_goes_out() -> void:
	view.set_spotlight(keys[0], true)
	view.set_spotlight(keys[2], true)
	view.set_spotlight(keys[0], false)
	assert_eq([view.spotlit(keys[0]), view.spotlit(keys[1]), view.spotlit(keys[2])], [false, false, true])
	assert_true(view.is_processing(), "die andere atmet weiter")

func test_a_throttled_line_reads_aus_and_leaves_the_modules_alone() -> void:
	view.set_sockets([ComboPart.relay(), null, null, null, null])
	_sync(keys[0], 60, 15)
	view.set_throttled(keys[0], true)
	assert_eq(_text("State", 0).text, "AUS")
	assert_eq(_text("Points", 0).text, "", "kein Wert daneben")
	assert_true(view.throttled(keys[0]))
	assert_false(view.throttled(keys[1]))
	assert_false(view.slot_body(0).dimmed(), "für die anderen Zeilen wirkt das Modul weiter")
	view.set_throttled(keys[1], true)
	view.set_throttled(keys[2], true)
	assert_true(view.slot_body(0).dimmed(), "ist die ganze Reihe still, sind es auch ihre Module")
	assert_eq(view.band_color(), ComboRowView.THROTTLE_COLOR)
	view.set_throttled(keys[0], false)
	assert_eq(_text("State", 0).text, "")
	assert_eq(_text("Points", 0).text, "60")
	assert_false(view.slot_body(0).dimmed())

func test_a_lying_combination_changes_nothing_in_the_display() -> void:
	_sync(keys[0], 60, 15)
	var before := [_text("Name", 0).modulate, _text("Points", 0).text, view.band_color()]
	assert_eq(view.option(keys[0]), ComboRowView.Option.OFF)
	view.set_option(keys[0], ComboRowView.Option.BEST, 480)
	assert_eq(view.option(keys[0]), ComboRowView.Option.BEST)
	assert_eq(view.option_score(keys[0]), 480.0)
	assert_eq(view.option(keys[1]), ComboRowView.Option.OFF)
	assert_eq([_text("Name", 0).modulate, _text("Points", 0).text, view.band_color()], before)
	view.set_option(keys[0], ComboRowView.Option.OFF)
	assert_eq(view.option(keys[0]), ComboRowView.Option.OFF)

func test_the_call_mark_covers_neither_name_nor_numbers() -> void:
	view.set_call(keys[1], "ANSAGE ×3", Color.CYAN)
	assert_eq(view.call_text(keys[1]), "ANSAGE ×3")
	assert_eq(view.call_text(keys[0]), "")
	var mark := view.find_child("Ansage1", true, false) as Node3D
	var plate := mark.find_child("Schild", true, false) as MeshInstance3D
	var at := view.to_local(plate.global_position)
	var left := -25.85 * 0.5
	assert_lte(at.x + ComboRowView.CALL_PLATE.x * 0.5, left + 0.16, "links vor der Reihe, am Rahmen")
	assert_almost_eq(at.z, ComboRowView.line_z(1, 3.36), 0.001, "auf Höhe seiner Zeile")
	assert_eq((mark.find_child("Wort", true, false) as Label3D).text, "ANSAGE")
	assert_eq((mark.find_child("Faktor", true, false) as Label3D).text, "×3")
	assert_eq(ComboRowView.call_lines("ANSAGE ×3 · MONOCHROM ×5"), PackedStringArray(["ANSAGE ×3", "MONOCHROM ×5"]))
	view.set_call(keys[1], "", Color.CYAN)
	assert_false(mark.visible)

func test_two_calls_in_one_row_do_not_touch() -> void:
	view.set_call(keys[0], "ANSAGE ×3", Color.CYAN)
	var plate := view.find_child("Ansage0", true, false).find_child("Anhang", true, false) as Node3D
	assert_eq(plate.scale.z, 1.0)
	view.set_call(keys[1], "ANSAGE ×4", Color.CYAN)
	assert_lt(plate.scale.z * ComboRowView.CALL_PLATE.y, ComboRowView.line_pitch(3.36), "beide schrumpfen auf ihre Zeile")
	view.set_call(keys[1], "", Color.CYAN)
	assert_eq(plate.scale.z, 1.0)

# --- Zwilling und Verschmelzen ----------------------------------------------------------------

func test_a_twin_glows_green_apart_from_free_and_hovered_places() -> void:
	view.set_sockets([ComboPart.relay(), ComboPart.starter(), null, null, null])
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
	view.set_sockets([old, null, null, null, null])
	var merged := old.merged(ComboPart.relay())
	view.set_sockets([merged, null, null, null, null])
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
	view.set_sockets([merged, ComboPart.starter(), null, null, null])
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
	view.set_sockets([ComboPart.series_resistor(), null, null, null, null])
	view.show_gain(0, "+4", Color.CYAN)
	view.show_gain(0, "+10", Color.CYAN)
	assert_eq(view.gain_text(0), "+10", "die neue löst die alte ab")
	var label := view.find_children("Zuwachs*", "Label3D", true, false).back() as Label3D
	assert_gt(label.position.y, ComboPartBody.HULL.z, "über dem Modul")
	await wait_seconds(ComboRowView.GAIN_TIME + 0.5)
	assert_eq(view.gain_text(0), "")

func test_a_held_counter_shows_the_old_value_until_its_beat() -> void:
	var part := ComboPart.counter_part()
	view.set_sockets([part, null, null, null, null])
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
	view.set_glow(foreign, 1.0)
	view.set_throttled(foreign, true)
	view.set_call(foreign, "X", Color.RED)
	view.set_option(foreign, ComboRowView.Option.BEST, 1)
	assert_eq(view.glow(foreign), 0.0)
	assert_eq(view.band_color(), ComboRowView.BAND_COLOR)
