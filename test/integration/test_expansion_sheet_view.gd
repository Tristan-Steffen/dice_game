extends GutTest
## Das Datenblatt auf dem Grubenboden: Zeilen je Platz, Markierung, Lage unter der Würfelreihe,
## Schweigen der Grubenschilder.

var run: GameRun

func before_each() -> void:
	run = GameRun.new_run()
	run.rig.add(Expansion.PROGNOSE)
	run.rig.install(Patch.make(Patch.MODEL_SIZE, Patch.Rarity.COMMON))
	run.rig.install(Patch.make(Patch.MODEL_SIZE, Patch.Rarity.RARE))
	run.rig.install(Patch.make(Patch.ENSEMBLE))

func _view(data: Dictionary) -> ExpansionSheetView:
	var view := ExpansionSheetView.new()
	add_child_autofree(view)
	view.position = Vector2(100, 400)
	view.size = Vector2(1600, 460)
	view.show_sheet(data)
	return view

func test_rows_follow_slot_order_with_count_firmware_and_free() -> void:
	var view := _view(RigTable.sheet(run, 0, 2))
	assert_true(view.shown())
	assert_string_contains(view.row_text(0), Patch.name_of(Patch.MODEL_SIZE) + " ×2")
	assert_string_contains(view.row_text(1), "zählt zu Platz 1")
	assert_string_contains(view.row_text(2), "Firmware")
	assert_string_contains(view.row_text(3), "frei")
	assert_string_contains(view.row_text(4), "frei")
	assert_eq(view.rule_label().text, Expansion.RULES[Expansion.PROGNOSE])

func test_focus_frames_the_hovered_row_or_the_left_column() -> void:
	var view := _view(RigTable.sheet(run, 0, 3))
	var lay := view.current_layout()
	assert_eq(view.focus(), 3)
	assert_eq(view.focus_rect_px(3), Rect2(view.position + (lay["rows"][3] as Rect2).position, (lay["rows"][3] as Rect2).size))
	view.show_sheet(RigTable.sheet(run, 0))
	assert_eq(view.focus(), -1, "die Maschine hebt die linke Spalte hervor")
	assert_eq(view.focus_rect_px(-1).position, view.position + (view.current_layout()["left"] as Rect2).position)

func test_layout_keeps_every_cell_inside_the_sheet_and_apart() -> void:
	for headline in [false, true]:
		var area := Vector2(1500, 420)
		var lay := ExpansionSheetView.layout(area, headline, 2)
		var whole := Rect2(Vector2.ZERO, area)
		var rows: Array = lay["rows"]
		assert_eq(rows.size(), Expansion.SLOTS)
		assert_true(whole.encloses(lay["left"]))
		for i in rows.size():
			assert_true(whole.encloses(rows[i]), "Zeile %d im Blatt" % i)
			assert_false((rows[i] as Rect2).intersects(lay["left"]), "Zeile %d neben der linken Spalte" % i)
			for j in range(i + 1, rows.size()):
				assert_false((rows[i] as Rect2).grow(-0.5).intersects(rows[j]), "Zeilen %d und %d getrennt" % [i, j])
		assert_true((lay["left"] as Rect2).encloses(lay["live"]), "der Zustand unten in der linken Spalte")
		if headline:
			assert_lt((lay["head"] as Rect2).end.y, (lay["left"] as Rect2).position.y, "der Kopf über allem")

func test_floor_rect_starts_below_the_dice_row() -> void:
	var pit := Rect2(300, 200, 1600, 900)
	var r := ExpansionSheetView.floor_rect(pit, 560.0, 20.0, 45.0)
	assert_eq(r.position.y, 560.0, "nichts unter der Würfelreihe")
	assert_eq(r.end.y, pit.end.y - 45.0)
	assert_true(pit.encloses(r))
	var high := ExpansionSheetView.floor_rect(pit, 50.0, 20.0, 45.0)
	assert_eq(high.position.y, pit.position.y + 20.0, "über der Grube beginnt es nie")

func test_shown_sheet_hides_pit_captions_and_hides_again() -> void:
	var view := _view(RigTable.sheet(run, 1))
	assert_true(view.hides_pit_captions(), "auch der verschlossene Platz hat ein Blatt")
	assert_not_null(view.find_child("Closed", true, false))
	view.show_sheet({})
	assert_false(view.shown())
	assert_false(view.hides_pit_captions(), "fort, sobald der Zeiger das Feld verläßt")

func test_slot_pick_puts_question_and_hint_on_top() -> void:
	var data := RigTable.sheet(run, 0, -1, "WELCHER PATCH WEICHT?")
	data["hint"] = "Klick auf eine Kachel"
	data["focus"] = -2
	var view := _view(data)
	var head := view.find_child("Headline", true, false) as Label
	assert_not_null(head)
	assert_string_contains(head.text, "WELCHER PATCH WEICHT?")
	assert_string_contains(head.text, "Klick auf eine Kachel")
	assert_lt(head.position.y + head.size.y, view.rule_label().position.y, "die Frage steht über dem Blatt")

## Gemessen 1280 × 720 an der Grubenkamera (tools/godot_grube_wahl_probe.gd): das Blatt unter der Reihe am oberen
## Rand und Bildschirm-px je Display-px auf dem Grubenboden.
const PIT_SHEET := Vector2(985.3, 422.4)
const SCREEN_PER_DISPLAY := 0.622

## Die längste Regel (Rollback) mit fünf belegten Plätzen bleibt lesbar, auch mit der Frage der Platzwahl als Kopf.
func test_rollback_with_five_slots_reads_at_the_pit_camera() -> void:
	var r := GameRun.new_run()
	r.rig.add(Expansion.ROLLBACK)
	for spec: Array in [[Patch.VERSIONING, 2], [Patch.UNDO, 0], [Patch.CRASHDUMP, 3], [Patch.DIFF, 2], [Patch.VERSIONING, 4]]:
		r.rig.install(Patch.make(String(spec[0]), int(spec[1])))
	for headline in [false, true]:
		var data := RigTable.sheet(r, 0, -1, "WELCHER PATCH WEICHT?" if headline else "")
		if headline:
			data["hint"] = "Klick auf eine Kachel · Rechtsklick bricht ab"
		var view := ExpansionSheetView.new()
		add_child_autofree(view)
		view.size = PIT_SHEET
		view.show_sheet(data)
		var rule := view.rule_label()
		var rule_px := rule.get_theme_font_size("font_size")
		assert_gte(rule_px * SCREEN_PER_DISPLAY, 12.0, "Regel lesbar (Kopf %s)" % headline)
		var h := ShopController.wrapped_height(rule.get_theme_font("font"), rule.text, rule.size.x, rule_px, 0)
		assert_lte(h * ExpansionSheetView.WRAP_SAFETY, rule.size.y + 1.0, "die Regel steht ganz (Kopf %s)" % headline)
		for i in Expansion.SLOTS:
			var row := view.row_label(i)
			assert_ne(row.text, "", "Platz %d belegt" % i)
			assert_gte(row.get_theme_font_size("font_size") * SCREEN_PER_DISPLAY, 11.0, "Zeile %d lesbar (Kopf %s)" % [i, headline])

func test_every_patch_text_fits_its_row() -> void:
	for id: String in Patch.CATALOG:
		var r := GameRun.new_run()
		var p := Patch.make(id, Patch.Rarity.LEGENDARY)
		r.rig.add(p.expansion)
		r.rig.install(p)
		var view := _view(RigTable.sheet(r, 0))
		var row := view.row_label(0)
		var px := row.get_theme_font_size("font_size")
		var h := ShopController.wrapped_height(row.get_theme_font("font"), row.text, row.size.x, px, 0)
		assert_lte(h, row.size.y + 1.0, "Zeile von %s paßt" % id)
		view.queue_free()

func test_texts_fit_their_cells_for_every_expansion_rule() -> void:
	for id in Expansion.IDS:
		var r := GameRun.new_run()
		r.rig.add(id)
		# Volle Plätze: jeder Patch kann eine Zeile Zustand beitragen.
		var placed := 0
		for pid: String in Patch.CATALOG:
			var p := Patch.make(pid, Patch.Rarity.LEGENDARY)
			if p.expansion == id and placed < Expansion.SLOTS and r.rig.install_error(p) == "":
				r.rig.install(p)
				placed += 1
		var view := _view(RigTable.sheet(r, 0))
		var rule := view.rule_label()
		var px := rule.get_theme_font_size("font_size")
		var h := ShopController.wrapped_height(rule.get_theme_font("font"), rule.text, rule.size.x, px, 0)
		assert_lte(h, rule.size.y + 1.0, "Regel von %s paßt" % id)
		var live: Rect2 = view.current_layout()["live"]
		if live.size.y > 0.0:
			assert_lte(rule.position.y + rule.size.y, live.position.y + 1.0, "die Regel von %s endet über dem Zustand" % id)
		assert_lte(rule.size.x, (view.current_layout()["left"] as Rect2).size.x + 1.0, "die Regel bricht in ihrer Spalte um")
		for i in Expansion.SLOTS:
			assert_ne(view.row_text(i), "", "jede Zeile trägt Text")
		view.queue_free()
