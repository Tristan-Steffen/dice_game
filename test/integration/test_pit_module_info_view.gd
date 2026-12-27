extends GutTest
## Die Modul-Auskunft auf dem Grubenschirm: Titel, Wirkung, Text bleibt im Rechteck.

func test_shows_and_fits_the_text() -> void:
	var view: PitModuleInfoView = add_child_autofree(PitModuleInfoView.new())
	view.size = Vector2(220, 300)
	var part := ComboPart.shunt()
	view.show_info("Wohin mit %s?" % part.with_dative(), part.description + "\n\nZiehen oder antippen.", part.tint())
	assert_true(view.visible)
	assert_string_starts_with(view.text(), "Wohin mit")
	await wait_frames(2)
	assert_true(view.body_label.position.y + view.body_label.size.y <= view.size.y + 1.0)
	assert_gte(view.title_label.get_theme_font_size("font_size"), 8)
	view.hide_info()
	assert_false(view.visible)
	assert_eq(view.text(), "")

# --- Was ein Platz mit dem Modul täte -----------------------------------------------------------

func _run_with(row: int, slot: int, part: ComboPart) -> GameRun:
	var run := GameRun.new()
	run.combo_parts[row] = run.parts_of(row).duplicate()
	run.combo_parts[row][slot] = part
	return run

func test_a_twin_reads_as_merging_with_its_result() -> void:
	var there := ComboPart.counter_part()
	there.counter = 3
	var run := _run_with(1, 2, there)
	run.stash_part(ComboPart.counter_part())
	run.pending_parts[0].counter = 2
	var text := PitModuleInfoView.install_text(run, 0, 1, 2, true)
	assert_eq(text["title"], "Verschmelzen: Zählwerk II")
	assert_string_contains(text["body"], ComboPart.counter_part().text_at(2))
	assert_string_contains(text["body"], "+6 Mult")
	assert_eq(text["accent"], CasinoStyle.GREEN)
	assert_string_contains(PitModuleInfoView.twin_note(run, run.pending_parts[0], true), "Zählwerk II")
	text = PitModuleInfoView.install_text(run, 0, 1, 2, false)
	assert_eq(text["title"], "Jetzt gesperrt")
	assert_string_contains(text["body"], "Laden")
	assert_string_contains(PitModuleInfoView.twin_note(run, run.pending_parts[0], false), "Reihe 3")

func test_another_module_reads_as_swap_or_loss() -> void:
	var run := _run_with(0, 0, ComboPart.relay())
	run.stash_part(ComboPart.starter())
	run.stash_part(ComboPart.starter(), true)
	assert_eq(PitModuleInfoView.install_text(run, 0, 0, 0, true)["title"], "Tausch mit Relais")
	var loss := PitModuleInfoView.install_text(run, 1, 0, 0, true)
	assert_eq(loss["title"], "Ersetzt Relais")
	assert_string_contains(loss["body"], "Relais geht verloren")
	assert_eq(PitModuleInfoView.install_text(run, 0, 0, 1, false)["title"], "Einbau in Reihe 4")
	assert_eq(PitModuleInfoView.install_text(run, 0, 0, 7, true), {})
	assert_eq(PitModuleInfoView.twin_note(run, run.pending_parts[0], true), "")

func test_level_three_says_that_it_swaps() -> void:
	var top := ComboPart.relay()
	top.level = ComboPart.MAX_LEVEL
	var run := _run_with(0, 0, top)
	run.combo_parts[1] = [top.instantiate(), null, null, null]
	var text := PitModuleInfoView.move_text(run, Vector2i(1, 0), Vector2i(0, 0), true)
	assert_eq(text["title"], "Tausch mit Relais III")
	assert_string_contains(text["body"], "Stufe III verschmilzt nicht mehr")
	assert_eq(PitModuleInfoView.move_text(run, Vector2i(1, 0), Vector2i(1, 0), true), {}, "auf sich selbst nichts")

func test_a_bridge_over_the_last_row_says_it_is_idle() -> void:
	var run := GameRun.new()
	run.stash_part(ComboPart.bridge())
	assert_string_contains(PitModuleInfoView.install_text(run, 0, 3, 0, true)["body"], "Hier wirkt die Brücke nicht")
	assert_eq(PitModuleInfoView.install_text(run, 0, 2, 0, true)["body"], ComboPart.bridge().description)
