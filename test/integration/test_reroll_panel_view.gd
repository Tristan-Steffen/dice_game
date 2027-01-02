extends GutTest
## Die Neuwurf-Auskunft im Hub.

func _panel(state: Dictionary) -> RerollPanelView:
	var panel := RerollPanelView.new()
	panel.size = Vector2(440, 290)
	add_child_autofree(panel)
	panel.set_state(state)
	return panel

func test_digit_counts_zaehlen_nach_end_ziffer() -> void:
	var def := DieDefinition.new()
	var faces: Array[int] = [1, 11, 21, 4, 14, 30]
	def.faces = faces
	var counts := RerollPanelView.digit_counts(def)
	assert_eq(counts[1], 3)
	assert_eq(counts[4], 2)
	assert_eq(counts[0], 1)
	assert_eq(counts[7], 0)

## Der Preis des nächsten Fumbles nennt nur, was wirklich brennt.
func test_der_fumble_preis_nennt_nur_brennendes() -> void:
	assert_eq(RerollPanelView.fumble_line({"lamps": 9}), "Hand weg, −9 Lampen")
	assert_eq(RerollPanelView.fumble_line({"lamps": 1}), "Hand weg, −1 Lampe")
	assert_eq(RerollPanelView.fumble_line({"lamps": 0, "keeps": 0.3}), "nur die Hand weg")
	assert_eq(RerollPanelView.fumble_line({"lamps": 9, "keeps": 0.3}), "Hand weg, 30 % der Reihe bleiben")
	assert_eq(RerollPanelView.fumble_line({"lamps": 9}, Charm.PATCHWORK_RUG), "wird vergeben")
	assert_eq(RerollPanelView.reroll_line("Paar", 40.0), "Neuwurf: höher als Paar oder mehr Punkte,\nsonst Fumble.")

## Mit jeder Kombination und dem höchsten Preis paßt die Regel zwischen die Tasten auf dem Rahmen.
func test_die_neuwurf_regel_passt_auf_den_rahmen() -> void:
	var room := Vector2(681.0, 63.75)
	var font := _panel({"dice": []}).get_theme_default_font()
	for category: Dictionary in DiceScoring.CATEGORIES:
		var text := RerollPanelView.reroll_line(category["label"], 10.0,
			RerollPanelView.fumble_line({"lamps": 22}))
		assert_lte(ShopController.wrapped_height(font, text, room.x, TableScreen.PIT_RULE_FONT_MIN, 0), room.y, text)
