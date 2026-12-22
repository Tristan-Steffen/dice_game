extends GutTest
## Die Neuwurf-Auskunft im Hand-Band des Hubs.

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

func test_das_risiko_spricht_in_stufen() -> void:
	var panel := _panel({"dice": [], "risk": 0.45})
	assert_eq(panel.risk_text(), RerollOdds.risk_word(0.45))
	assert_eq(panel.lit_steps(), RerollOdds.risk_step(0.45) + 1)
	panel.set_state({"dice": [], "risk": -1.0})
	assert_eq(panel.risk_text(), "", "ohne Rechnung kein Wort")
	assert_eq(panel.lit_steps(), 0)
	panel.set_state({"dice": [], "risk": 0.0})
	assert_eq(panel.lit_steps(), 0, "sicher leuchtet nichts")

func test_eine_notiz_ersetzt_das_risiko() -> void:
	var panel := _panel({"dice": [], "risk": 0.8, "note": "Anker schützt"})
	assert_eq(panel.risk_text(), "Anker schützt")
	assert_eq(panel.lit_steps(), 0)

func test_nie_eine_prozentzahl() -> void:
	for risk in [0.05, 0.2, 0.35, 0.45, 0.8]:
		var panel := _panel({"dice": [], "risk": risk})
		assert_false(panel.risk_text().contains("%"), "die Leiste nennt keine Prozent")

func test_fuenf_stufen_fuenf_farben() -> void:
	assert_eq(RerollPanelView.STEP_COLORS.size(), 5)
	for i in 5:
		for j in range(i + 1, 5):
			assert_ne(RerollPanelView.STEP_COLORS[i], RerollPanelView.STEP_COLORS[j])

func test_die_runde_traegt_das_band_bis_ein_wurf_liegt() -> void:
	var hub := HubView.new()
	hub.size = Vector2(1068, 1200)
	add_child_autofree(hub)
	hub.layout()
	await wait_frames(2)
	assert_false(hub.reroll_panel.visible)
	assert_false("pot_panel" in hub, "der Topf steht nicht mehr im Hub")
	var band := hub.hand_band.get_global_rect()
	assert_lt(hub.round_hero.tier_label.get_global_rect().position.x - band.position.x, band.size.x * 0.1,
		"ohne Wurf beginnt die Runde links im Band")
	hub.set_reroll({"dice": [{"label": "W1", "digits": [0, 1, 1, 1, 1, 1, 1, 0, 0, 0]}], "risk": 0.3})
	assert_true(hub.reroll_panel.visible)
	assert_lt(hub.reroll_panel.get_global_rect().end.x, hub.round_hero.tier_label.get_global_rect().position.x + 1.0,
		"der Vertrag bleibt frei")
	hub.set_reroll({})
	assert_false(hub.reroll_panel.visible)
	assert_lt(hub.round_hero.tier_label.get_global_rect().position.x - band.position.x, band.size.x * 0.1)

func test_das_risiko_steht_unter_geld_und_energie() -> void:
	var hub := HubView.new()
	hub.size = Vector2(1068, 1200)
	add_child_autofree(hub)
	hub.layout()
	await wait_frames(2)
	var tier_before := hub.round_hero.tier_label.get_global_rect().position.y
	hub.set_reroll({"dice": [{"label": "W1", "digits": [0, 1, 1, 1, 1, 1, 1, 0, 0, 0]}], "risk": 0.45})
	assert_true(hub.reroll_risk.visible)
	assert_true(hub.reroll_risk.risk_only)
	assert_gte(hub.reroll_risk.get_global_rect().position.y, hub.header.get_global_rect().end.y - 1.0)
	assert_gt(hub.round_hero.tier_label.get_global_rect().position.y, tier_before, "der Vertrag rückt hinab")
	assert_gte(hub.round_hero.tier_label.get_global_rect().position.y, hub.reroll_risk.get_global_rect().end.y - 1.0)
	hub.set_reroll({})
	assert_false(hub.reroll_risk.visible)
	assert_almost_eq(hub.round_hero.tier_label.get_global_rect().position.y, tier_before, 0.5)

## Der Preis des nächsten Fumbles nennt nur, was wirklich liegt.
func test_der_fumble_preis_nennt_nur_liegendes() -> void:
	assert_eq(RerollPanelView.fumble_line({"share": 0.4, "items": 2}, true), "−40 % Gems, 2 Stücke")
	assert_eq(RerollPanelView.fumble_line({"share": 0.2, "items": 1}, false), "1 Stück")
	assert_eq(RerollPanelView.fumble_line({"share": 0.2, "items": 0}, true), "−20 % Gems")
	assert_eq(RerollPanelView.fumble_line({"share": 0.2, "items": 0}, false), "")
	assert_eq(RerollPanelView.reroll_line("Paar", 40.0), "Neuwurf: höher als Paar oder mehr Punkte,\nsonst Fumble.")

## Mit jeder Kombination und dem höchsten Preis paßt die Regel zwischen die Tasten auf dem Rahmen.
func test_die_neuwurf_regel_passt_auf_den_rahmen() -> void:
	var room := Vector2(681.0, 63.75)
	var font := _panel({"dice": [], "risk": 0.4}).get_theme_default_font()
	for category: Dictionary in DiceScoring.CATEGORIES:
		var text := RerollPanelView.reroll_line(category["label"], 10.0,
			RerollPanelView.fumble_line({"share": 1.0, "items": 12}, true))
		assert_lte(ShopController.wrapped_height(font, text, room.x, TableScreen.PIT_RULE_FONT_MIN, 0), room.y, text)
