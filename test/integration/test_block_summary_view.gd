extends GutTest
## Die ZUSAMMENFASSUNG eines Blocks: zehn Ziffern-Spalten, der Zeiger trifft seine Spalte,
## darunter Augen, häufigste Ziffer und Seelen/Material/Runen.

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
		assert_eq(view.digit_at(view.column_rect(d).get_center()), d)
	assert_eq(view.digit_at(Vector2(view.size.x * 0.5, view.size.y - 2.0)), -1,
		"unter den Spalten keine Ziffer")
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

## Der gewählte Würfel steht als Stück oben auf seinen Balken; ein Kandidat ersetzt ihn zur Probe.
func test_pick_and_candidate_split_the_bars() -> void:
	var view := BlockSummaryView.new()
	add_child_autofree(view)
	view.size = Vector2(290, 380)
	var dice := _dice()
	var picked := dice[0] as DieDefinition
	var candidate := GameRun.new_run().owned_pool[5]
	view.show_block(dice, -1, 0)
	for d in 10:
		var seg := view.segments(d)
		assert_eq(int(seg["lead"]), BlockCardView._count(picked, d))
		assert_eq(int(seg["base"]) + int(seg["lead"]), BlockCardView.digit_total(dice, d))
	view.show_block(dice, -1, 0, candidate)
	for d in 10:
		var seg := view.segments(d)
		assert_eq(int(seg["lead"]), BlockCardView._count(candidate, d))
		assert_eq(int(seg["ghost"]), BlockCardView._count(picked, d))
		assert_eq(int(seg["before"]), BlockCardView.digit_total(dice, d))
	var shown := dice.duplicate()
	shown[0] = candidate
	assert_eq(view.tiles()[0]["value"], str(BlockCardView.eye_total(shown)))
