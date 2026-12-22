extends GutTest
## Die ZUSAMMENFASSUNG eines Blocks: eine Matrix Ziffer × Würfel (Spalte = Würfel), der Zeiger
## trifft Spalte und Zeile, darunter EINE Zeile Augen/Essenzen/Material. Gemalt wird nichts.

func _dice() -> Array:
	var run := GameRun.new_run()
	var dice: Array = run.owned_pool.slice(0, 6)
	dice[3] = null
	return dice

func test_columns_answer_the_pointer() -> void:
	var view := BlockSummaryView.new()
	add_child_autofree(view)
	view.size = Vector2(290, 380)
	view.show_block(_dice(), 4)
	assert_eq(view.hovered_digit(), 4)
	for d in 10:
		assert_eq(view.digit_at(view.digit_rect(d).get_center()), d)
	assert_eq(view.digit_at(Vector2(view.size.x * 0.5, view.size.y - 2.0)), -1,
		"unter der Matrix keine Ziffer")
	# Je Würfel eine SPALTE wie auf dem Brett: Sitz 1 steht rechts von Sitz 0, Ziffern laufen abwärts.
	for seat in 6:
		assert_eq(view.die_at(view.cell_rect(seat, 3).get_center()), seat)
		assert_true(view.columns_rect().encloses(view.die_rect(seat)), "jede Spalte in der Matrix")
	assert_gt(view.cell_rect(1, 0).position.x, view.cell_rect(0, 0).position.x)
	assert_almost_eq(view.cell_rect(1, 0).position.y, view.cell_rect(0, 0).position.y, 0.01)
	assert_gt(view.cell_rect(0, 1).position.y, view.cell_rect(0, 0).position.y)
	assert_eq(view.die_at(view.foot_rect().get_center()), -1)
	assert_eq(view.cell(3, 4)["kind"], "empty", "der leere Sitz")
	var first := _dice()[0] as DieDefinition
	assert_eq(int(view.cell(0, 4)["count"]), BlockCardView._count(first, 4))
	var lines := view.lines()
	assert_eq(lines.size(), 2)
	assert_string_starts_with(lines[0], "Augen %d · Schnitt" % BlockCardView.eye_total(_dice()))
	assert_eq(lines[1], BlockCardView.trait_line(_dice()))
	assert_eq(view.stat_line(), " · ".join(lines))
	assert_gte(view.columns_rect().size.y, view.size.y * 0.8, "die Matrix trägt die Höhe")
	assert_false(view.foot_rect().intersects(view.columns_rect()))
	assert_lte(view.foot_rect().end.y, view.size.y, "die Zeile im Display")

## Ziffer links und Summe rechts treffen ihre Zeile, nie eine Zelle.
func test_label_and_total_hit_their_row() -> void:
	var view := BlockSummaryView.new()
	add_child_autofree(view)
	view.size = Vector2(290, 380)
	view.show_block(_dice())
	for d in 10:
		assert_eq(view.row_at(view.label_rect(d).get_center()), d)
		assert_eq(view.row_at(view.total_rect(d).get_center()), d)
		assert_eq(view.die_at(view.label_rect(d).get_center()), -1)
		assert_eq(view.die_at(view.total_rect(d).get_center()), -1)
		assert_false(view.label_rect(d).intersects(view.digit_rect(d)))
	assert_eq(view.row_at(view.cell_rect(2, 4).get_center()), -1, "eine Zelle ist keine Zeile")

## Der Körper-Stand: ungenutzte Zeilen sind gedämpft und ohne Summe; die Zeile unter dem Zeiger
## hebt genau ihre belegten Zellen.
func test_body_state_mutes_unused_rows() -> void:
	var view := BlockSummaryView.new()
	add_child_autofree(view)
	view.size = Vector2(290, 380)
	var dice := _dice()
	for seat in [0, 1, 2, 4, 5]:
		var die := dice[seat] as DieDefinition
		for face in 6:
			die.faces[face] = [1, 2, 3, 11, 21, 4][face]
	(dice[0] as DieDefinition).faces[5] = 6
	view.show_block(dice, 1)
	var state := view.body_state()
	var rows: Array = state["rows"]
	assert_eq(rows.size(), 10)
	assert_true(bool(rows[7]["unused"]), "die 7 trägt niemand")
	assert_eq(String(rows[7]["total"]), "", "leer statt 0")
	assert_false(bool(rows[1]["unused"]))
	assert_eq(String(rows[1]["total"]), str(BlockCardView.digit_total(dice, 1)))
	assert_true(bool(rows[1]["lit"]), "die Zeile ist gemeint")
	var cells: Array = state["cells"]
	assert_eq(cells.size(), 60)
	for seat in 6:
		for d in 10:
			var entry: Dictionary = cells[seat * 10 + d]
			assert_eq(bool(entry["lit"]), d == 1 and int(entry["count"]) > 0, "Sitz %d Ziffer %d" % [seat, d])
	assert_eq((state["heads"] as Array).size(), 6)
	assert_eq(String(state["heads"][0]["text"]), "1")
	assert_eq(String(state["heads"][3]["tone"]), "muted", "der leere Sitz")
	assert_eq(String(state["foot"]), view.stat_line())
	view.show_block(dice, 1, -1, null, 2)
	cells = view.body_state()["cells"]
	for seat in 6:
		assert_eq(bool(cells[seat * 10 + 1]["lit"]), seat == 2, "eine Zelle hebt nur sich")

func test_body_rects_lay_out_every_part() -> void:
	var view := BlockSummaryView.new()
	add_child_autofree(view)
	view.size = Vector2(290, 380)
	view.show_block([null, null], -1)
	var origin := Vector2(100, 50)
	var parts := view.body_rects(origin)
	assert_eq((parts["cells"] as Array).size(), 60, "der Grundriß hängt nie am Inhalt")
	assert_eq((parts["labels"] as Array).size(), 10)
	assert_eq((parts["totals"] as Array).size(), 10)
	assert_eq((parts["heads"] as Array).size(), 6)
	assert_eq(parts["plinth"], Rect2(origin, view.size))
	assert_eq((parts["cells"] as Array)[13], Rect2(view.cell_rect(1, 3).position + origin, view.cell_rect(1, 3).size))

## Die Spalte des gewählten Würfels ist golden; ein Kandidat schreibt sie zur Probe neu, und
## was der gewählte trug, bleibt als Umriß.
func test_pick_and_candidate_share_a_column() -> void:
	var view := BlockSummaryView.new()
	add_child_autofree(view)
	view.size = Vector2(290, 380)
	var dice := _dice()
	var picked := dice[0] as DieDefinition
	var candidate := GameRun.new_run().owned_pool[5]
	candidate.faces[0] = 9
	view.show_block(dice, -1, 0)
	for d in 10:
		var entry := view.cell(0, d)
		assert_eq(entry["kind"], "pick")
		assert_eq(int(entry["count"]), BlockCardView._count(picked, d))
		assert_eq(view.cell(1, d)["kind"], "base")
		assert_eq(view.column_delta(d), 0, "ohne Kandidat ändert sich nichts")
	view.show_block(dice, -1, 0, candidate)
	assert_true(view.comparing())
	var shown := dice.duplicate()
	shown[0] = candidate
	for d in 10:
		var entry := view.cell(0, d)
		assert_eq(entry["kind"], "candidate")
		assert_eq(int(entry["count"]), BlockCardView._count(candidate, d))
		assert_eq(int(entry["ghost"]), BlockCardView._count(picked, d))
		assert_eq(view.column_total(d), BlockCardView.digit_total(shown, d))
		assert_eq(view.column_delta(d),
			BlockCardView._count(candidate, d) - BlockCardView._count(picked, d))
	assert_eq(view.delta_text(9), "+1")
	assert_string_starts_with(view.lines()[0], "Augen %d" % BlockCardView.eye_total(shown))

## Ohne Wahl ändert ein Kandidat nichts am Block.
func test_a_candidate_without_a_pick_changes_nothing() -> void:
	var view := BlockSummaryView.new()
	add_child_autofree(view)
	view.size = Vector2(290, 380)
	var dice := _dice()
	view.show_block(dice, -1, -1, GameRun.new_run().owned_pool[5])
	assert_false(view.comparing())
	assert_eq(view.shown_dice().size(), dice.size(), "kein siebter Würfel")
	assert_string_starts_with(view.lines()[0], "Augen %d" % BlockCardView.eye_total(dice))
	assert_eq(view.foot_text(), BlockCardView.trait_line(dice))
	view.show_block(dice, -1, -1, null, 2)
	assert_eq(view.hovered_row(), 2)
	assert_eq(view.foot_text(), BlockCardView.trait_line(dice))
