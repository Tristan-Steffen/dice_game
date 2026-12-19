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
