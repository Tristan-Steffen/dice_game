extends GutTest
## Die Auskunft auf dem Grubenschirm: Text im Rechteck, Module als Karte.

func test_shows_and_fits_the_text() -> void:
	var view: PitModuleInfoView = add_child_autofree(PitModuleInfoView.new())
	view.size = Vector2(220, 300)
	var part := ComboPart.shunt()
	view.show_info(part.display_name, part.description + "\n\nZiehen oder antippen.", part.tint())
	assert_true(view.visible)
	assert_eq(view.text(), "Nebenschluss")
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

## Der belegte Platz zeigt immer das GESTECKTE Modul, die Notiz, was der Einbau täte.
func test_a_filled_socket_shows_its_own_module_and_the_merge() -> void:
	var there := ComboPart.series_resistor()
	var run := _run_with(3, 2, there)
	run.stash_part(ComboPart.series_resistor())
	var card := PitModuleInfoView.install_card(run, 0, 3, 2, true)
	assert_same(card["part"], there)
	assert_eq(card["tier"], 1)
	assert_eq(card["note"], "verschmilzt zu Stufe II")
	assert_eq(card["frame"], CasinoStyle.GREEN)
	assert_eq(PitModuleInfoView.twin_note(run, run.pending_parts[0], true), "", "sein Platz leuchtet schon")
	card = PitModuleInfoView.install_card(run, 0, 3, 2, false)
	assert_same(card["part"], there)
	assert_eq(card["note"], PitModuleInfoView.MERGE_LOCK_NOTE)
	assert_eq(card["frame"], CasinoStyle.RED)
	assert_eq(PitModuleInfoView.twin_note(run, run.pending_parts[0], false), "Zwilling auf Ebene 2, erst im Laden")

func test_another_level_of_the_same_module_only_swaps() -> void:
	var there := ComboPart.series_resistor()
	there.level = 3
	var run := _run_with(3, 2, there)
	run.stash_part(ComboPart.series_resistor(), false, true)
	var card := PitModuleInfoView.install_card(run, 0, 3, 2, true)
	assert_same(card["part"], there)
	assert_eq(card["note"], PitModuleInfoView.OTHER_LEVEL_NOTE)
	assert_eq(run.merge_targets(run.pending_parts[0]), [] as Array[Vector2i], "kein grüner Rand")
	assert_true(run.install_pending_part_at(0, 3, 2))
	assert_eq(run.parts_of(3)[2].level, 1)
	assert_same(run.pending_parts[0], there, "das gesteckte wartet unverändert")
	assert_eq(there.level, 3)

func test_a_counter_keeps_naming_its_stand() -> void:
	var there := ComboPart.counter_part()
	there.counter = 3
	var run := _run_with(3, 2, there)
	run.stash_part(ComboPart.counter_part())
	assert_eq(PitModuleInfoView.install_card(run, 0, 3, 2, true)["note"], "jetzt %s, verschmilzt zu Stufe II" % there.stand())

func test_another_module_reads_as_swap_or_loss() -> void:
	var run := _run_with(0, 0, ComboPart.relay())
	run.stash_part(ComboPart.starter())
	run.stash_part(ComboPart.starter(), true)
	assert_eq(PitModuleInfoView.install_card(run, 0, 0, 0, true)["note"], "tauscht mit Anlasser I")
	var loss := PitModuleInfoView.install_card(run, 1, 0, 0, true)
	assert_eq((loss["part"] as ComboPart).id, ComboPart.RELAY)
	assert_eq(loss["note"], "geht verloren")
	assert_eq(loss["frame"], CasinoStyle.RED)
	var empty := PitModuleInfoView.install_card(run, 0, 1, 0, false)
	assert_eq((empty["part"] as ComboPart).id, ComboPart.STARTER)
	assert_eq(empty["tier"], 3)
	assert_eq(PitModuleInfoView.install_card(run, 0, 0, 7, true), {})

func test_the_top_level_says_that_it_swaps() -> void:
	var top := ComboPart.relay()
	top.level = ComboPart.MAX_LEVEL
	var run := _run_with(0, 0, top)
	run.combo_parts[1] = [top.instantiate(), null]
	assert_eq(PitModuleInfoView.move_card(run, Vector2i(1, 0), Vector2i(0, 0), true)["note"], PitModuleInfoView.TOP_NOTE)
	assert_eq(PitModuleInfoView.move_card(run, Vector2i(1, 0), Vector2i(1, 0), true), {}, "auf sich selbst nichts")

# --- Die Karte ----------------------------------------------------------------------------------

func test_text_and_card_replace_each_other() -> void:
	var view: PitModuleInfoView = add_child_autofree(PitModuleInfoView.new())
	view.size = Vector2(346, 363)
	view.show_info("Titel", "Text", CasinoStyle.CREAM)
	view.show_card(ModuleCardView.data_of(ComboPart.relay()))
	assert_eq(view.text(), "Relais I")
	assert_false(view.title_label.visible)
	view.show_info("Titel", "Text", CasinoStyle.CREAM)
	assert_eq(view.text(), "Titel", "derselbe Text kehrt zurück")
	assert_true(view.title_label.visible)
	assert_false(view.card.visible)

## Jedes Modul in jeder Fassung: die leuchtenden Felder ergeben die große Zahl, und nichts ragt hinaus.
func test_every_module_fits_the_one_card() -> void:
	var view: ModuleCardView = add_child_autofree(ModuleCardView.new())
	for area: Vector2 in [Vector2(346, 363), Vector2(629, 190), Vector2(1580, 210)]:
		view.size = area
		for part in ComboPart.all():
			for level in range(1, 6 if part.has_levels() else 2):
				part.level = level
				for tier in ComboRows.ROWS:
					view.show_card(ModuleCardView.data_of(part, tier), area.x < 1000.0)
					for label: Label in [view.trigger_label, view.effect_label, view.note_label]:
						var wide := label.get_theme_font("font").get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, label.get_theme_font_size("font_size")).x
						assert_lte(label.position.x + wide, area.x, "%s: %s" % [part.id, label.text])
						assert_lte(label.position.y + label.size.y, area.y + 1.0, part.id)
					var sum := 0.0
					for strip in view._strips:
						var rect: Rect2 = strip["rect"]
						assert_true(Rect2(Vector2.ZERO, area + Vector2.ONE).encloses(Rect2(rect.position * view._unit, rect.size * view._unit)), "%s %s" % [part.id, area])
						sum += String(strip["texts"][strip["lit"]]).replace(",", ".").to_float()
					if not view._strips.is_empty():
						assert_almost_eq(sum, part.value_at(level, tier), 0.001, part.id)

func test_the_black_market_shows_one_base_value() -> void:
	var strips := ModuleCardView.strips_of(ModuleCardView.data_of(ComboPart.amplifier_tube(), 1))
	assert_eq(strips.map(func(s: Dictionary) -> String: return s["title"]), ["GRUNDWERT", "EBENE"])
	assert_eq(strips[0]["texts"], ["1,5"])
	assert_eq(ModuleCardView.strips_of(ModuleCardView.data_of(ComboPart.coupling())).size(), 0)
