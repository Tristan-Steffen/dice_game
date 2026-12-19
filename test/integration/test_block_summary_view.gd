extends GutTest
## Die ZUSAMMENFASSUNG eines Blocks: eine Matrix Ziffer × Würfel (Spalte = Würfel), der Zeiger
## trifft Spalte und Zeile, darunter Augen, häufigste Ziffer und Seelen/Material/Runen.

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
	assert_eq(view.die_at(view.tile_rect(0).get_center()), -1)
	assert_eq(view.cell(3, 4)["kind"], "empty", "der leere Sitz")
	var first := _dice()[0] as DieDefinition
	assert_eq(int(view.cell(0, 4)["count"]), BlockCardView._count(first, 4))
	var lines := view.lines()
	assert_eq(lines.size(), 3)
	assert_string_starts_with(lines[0], "Augen gesamt %d" % BlockCardView.eye_total(_dice()))
	assert_string_contains(lines[1], "Häufigste Ziffer")
	assert_eq(lines[2], BlockCardView.trait_line(_dice()))
	var tiles := view.tiles()
	assert_eq(tiles.size(), 2)
	assert_eq(tiles[0]["value"], str(BlockCardView.eye_total(_dice())))
	assert_gte(view.columns_rect().size.y, view.size.y * 0.55, "die Spalten tragen das meiste")
	assert_false(view.tile_rect(0).intersects(view.tile_rect(1)))
	assert_lt(view.tile_rect(0).end.y, view.size.y, "die Kacheln im Display")

func test_an_empty_block_says_so() -> void:
	var view := BlockSummaryView.new()
	add_child_autofree(view)
	view.size = Vector2(290, 380)
	view.show_block([null, null], -1)
	assert_eq(view.lines()[1], "Kein Würfel im Block")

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
	assert_eq(view.tiles()[0]["value"], str(BlockCardView.eye_total(shown)))

## Ohne Wahl ändert ein Kandidat nichts am Block.
func test_a_candidate_without_a_pick_changes_nothing() -> void:
	var view := BlockSummaryView.new()
	add_child_autofree(view)
	view.size = Vector2(290, 380)
	var dice := _dice()
	view.show_block(dice, -1, -1, GameRun.new_run().owned_pool[5])
	assert_false(view.comparing())
	assert_eq(view.shown_dice().size(), dice.size(), "kein siebter Würfel")
	assert_eq(view.tiles()[0]["value"], str(BlockCardView.eye_total(dice)))
	assert_eq(view.foot_text(), BlockCardView.trait_line(dice))
	view.show_block(dice, -1, -1, null, 2)
	assert_eq(view.hovered_row(), 2)
	assert_eq(view.foot_text(), BlockCardView.trait_line(dice))

## Große Summen samt Schnitt (und Änderung im Vergleich) passen ganz in ihre Kachel.
func test_tile_text_is_never_cut_off() -> void:
	var view := BlockSummaryView.new()
	add_child_autofree(view)
	view.size = Vector2(661.5, 552.7)
	var font := view.get_theme_default_font()
	var dice: Array = GameRun.new_run().owned_pool.slice(0, 6)
	view.show_block(dice)
	var normal := view.tile_sizes(font, 0)
	for value: int in [959, 45678, 9876543]:
		for die: DieDefinition in dice:
			for face in 6:
				die.faces[face] = value
		for candidate: DieDefinition in [null, GameRun.new_run().owned_pool[5]]:
			view.show_block(dice, -1, 0, candidate)
			for i in 2:
				var tile: Dictionary = view.tiles()[i]
				var sizes := view.tile_sizes(font, i)
				var rect := view.tile_rect(i)
				var wide := BlockSummaryView._text_width(font, String(tile["value"]), sizes.x) \
					+ BlockSummaryView._text_width(font, String(tile["note"]), sizes.y)
				assert_lte(wide, rect.size.x - rect.size.y * 0.36, "%s %s" % [tile["value"], tile["note"]])
				assert_lte(sizes.x, normal.x)
