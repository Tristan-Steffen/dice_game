extends GutTest
## Tests der Seiten-Verwaltung des Hubs (HubView): zu jeder Zeit ist höchstens
## EINE angehängte Seite ODER die Home-Übersicht (content_root) sichtbar. Die
## Seiten öffnen/schließen sich selbst über ihr visible (wie Shop.open() /
## Shop.close()); der Hub hört auf visibility_changed und
## setzt die Regel durch. Verdrängte Seiten kehren beim Schließen der
## verdrängenden zurück (LIFO); reset_pages räumt hart auf (Spiel-Neustart).

var hub: HubView
var page_a: Control
var page_b: Control

func before_each() -> void:
	hub = HubView.new()
	hub.size = Vector2(1000, 600)
	add_child_autofree(hub)
	hub.layout()
	page_a = Control.new()
	page_a.visible = false
	page_b = Control.new()
	page_b.visible = false
	hub.attach_panel(page_a)
	hub.attach_panel(page_b)

## Anzahl der sichtbaren "Flächen" (Seiten + Home) - die Ein-Seiten-Regel
## verlangt genau 1.
func _visible_surfaces() -> int:
	var count := 0
	for surface in [page_a, page_b, hub.content_root]:
		if surface.visible:
			count += 1
	return count

func test_home_is_visible_while_no_page_is_open() -> void:
	assert_true(hub.content_root.visible)
	assert_eq(_visible_surfaces(), 1)

func test_opening_a_page_hides_home() -> void:
	page_a.visible = true
	assert_false(hub.content_root.visible, "Home weicht der Seite")
	assert_eq(_visible_surfaces(), 1)

func test_opening_a_second_page_suppresses_the_first() -> void:
	page_a.visible = true
	page_b.visible = true
	assert_false(page_a.visible, "die ältere Seite ist verdrängt")
	assert_true(page_b.visible)
	assert_false(hub.content_root.visible, "Home blutet nicht durch")
	assert_eq(_visible_surfaces(), 1)

func test_closing_the_top_page_restores_the_suppressed_one() -> void:
	page_a.visible = true
	page_b.visible = true
	page_b.visible = false  # z.B. Gravur-Station "Fertig"
	assert_true(page_a.visible, "die verdrängte Seite kehrt zurück (Shop-Fall)")
	assert_false(hub.content_root.visible)
	assert_eq(_visible_surfaces(), 1)

func test_closing_the_last_page_restores_home() -> void:
	page_a.visible = true
	page_a.visible = false
	assert_true(hub.content_root.visible, "ohne Seite zeigt der Hub die Übersicht")
	assert_eq(_visible_surfaces(), 1)

func test_a_manually_closed_page_does_not_come_back() -> void:
	# Wird eine VERDRÄNGTE Seite von außen wieder geöffnet und normal geschlossen,
	# ist sie aus dem Verdrängungs-Gedächtnis raus - sie taucht nicht doppelt auf.
	page_a.visible = true
	page_b.visible = true   # a verdrängt
	page_a.visible = true   # a von außen zurückgeholt -> b verdrängt
	assert_false(page_b.visible)
	page_a.visible = false  # a geschlossen -> b kehrt zurück, a wartet nirgends mehr
	assert_true(page_b.visible)
	page_b.visible = false
	assert_true(hub.content_root.visible, "danach ist Home dran, nicht wieder a")
	assert_false(page_a.visible)

func test_reset_pages_closes_everything_and_shows_home() -> void:
	page_a.visible = true
	page_b.visible = true  # a verdrängt, würde ohne Reset zurückkehren
	hub.reset_pages()
	assert_false(page_a.visible)
	assert_false(page_b.visible)
	assert_true(hub.content_root.visible)
	# Das Verdrängungs-Gedächtnis ist leer: eine neue Seite auf und zu -> Home.
	page_b.visible = true
	page_b.visible = false
	assert_false(page_a.visible, "a kehrt nach dem Reset nicht mehr zurück")
	assert_true(hub.content_root.visible)

func test_settings_button_sits_on_the_home_page() -> void:
	assert_not_null(hub.settings_button, "der Einstellungen-Knopf ist gebaut")
	assert_true(hub.content_root.is_ancestor_of(hub.settings_button), "auf der Home-Seite")
	assert_true(hub.settings_button.is_visible_in_tree(), "sichtbar, solange Home dran ist")

func test_settings_button_hides_with_the_home_page() -> void:
	page_a.visible = true  # eine Seite verdrängt Home
	assert_false(hub.settings_button.is_visible_in_tree(), "mit der Home-Seite ausgeblendet")
	page_a.visible = false
	assert_true(hub.settings_button.is_visible_in_tree(), "kehrt mit der Home-Seite zurück")

## Der Laden steht als Theke auf dem Tisch - der Hub trägt keinen Laden-Knopf mehr.
func test_the_hub_has_no_shop_button() -> void:
	assert_false("shop_button" in hub)
	assert_false(hub.has_signal("shop_reopen_requested"))

func test_settings_button_emits_signal_when_pressed() -> void:
	watch_signals(hub)
	hub.settings_button.pressed.emit()
	assert_signal_emitted(hub, "settings_pressed")

func test_settings_menu_is_built_hidden_and_toggles_on_the_display() -> void:
	# Das Einstellungs-Menü lebt jetzt AUF dem Hub (kein 2D-Dropdown mehr):
	# anfangs verborgen, der Knopf klappt es auf und wieder zu.
	assert_not_null(hub.settings_menu, "das Menü ist gebaut")
	assert_false(hub.settings_menu.visible, "anfangs zu")
	hub.settings_button.pressed.emit()
	assert_true(hub.settings_menu.visible, "erster Druck öffnet")
	hub.settings_button.pressed.emit()
	assert_false(hub.settings_menu.visible, "zweiter Druck schließt")

func test_settings_menu_entries_emit_their_action_and_close_the_menu() -> void:
	watch_signals(hub)
	hub.settings_button.pressed.emit()  # aufklappen
	var box: VBoxContainer = hub.settings_menu.get_node("Box")
	var wanted := {
		"Neues Spiel": "new_game_requested",
		"Hauptmenü": "menu_requested",
	}
	for button: Button in box.get_children():
		for label: String in wanted:
			if button.text == label:
				button.pressed.emit()
				assert_signal_emitted(hub, wanted[label], "'%s' meldet %s" % [label, wanted[label]])
	assert_false(hub.settings_menu.visible, "eine Aktion schließt das Menü wieder")

func test_debug_money_button_emits_and_keeps_menu_open() -> void:
	watch_signals(hub)
	hub.debug_button.pressed.emit()  # aufklappen
	var box: VBoxContainer = hub.debug_menu.get_node("Box")
	var found := false
	for button: Button in box.get_children():
		if button.text == "+100$":
			found = true
			button.pressed.emit()
			button.pressed.emit()  # zweimal für Mehrfach-Klick
	assert_true(found, "der +100$-Knopf ist im Menü")
	assert_signal_emit_count(hub, "debug_money_requested", 2, "je Klick ein Signal")
	assert_true(hub.debug_menu.visible, "Menü bleibt für Mehrfach-Klick offen")

func test_debug_energy_button_emits_and_keeps_menu_open() -> void:
	watch_signals(hub)
	hub.debug_button.pressed.emit()  # aufklappen
	var box: VBoxContainer = hub.debug_menu.get_node("Box")
	var found := false
	for button: Button in box.get_children():
		if button.text == "+10 ⚡":
			found = true
			button.pressed.emit()
			button.pressed.emit()  # zweimal für Mehrfach-Klick
	assert_true(found, "der Energie-Knopf ist im Menü")
	assert_signal_emit_count(hub, "debug_energy_requested", 2, "je Klick ein Signal")
	assert_true(hub.debug_menu.visible, "Menü bleibt für Mehrfach-Klick offen")

func test_debug_storage_button_emits_and_keeps_menu_open() -> void:
	watch_signals(hub)
	hub.debug_button.pressed.emit()
	var box: VBoxContainer = hub.debug_menu.get_node("Box")
	var found := 0
	for button: Button in box.get_children():
		assert_ne(button.text, "+5 Glück", "das Glück ist gestorben")
		if button.text == "+5 ⚡-Speicher":
			found += 1
			button.pressed.emit()
	assert_eq(found, 1, "der Knopf ist im Menü")
	assert_signal_emit_count(hub, "debug_energy_cap_requested", 1)
	assert_true(hub.debug_menu.visible, "Menü bleibt für Mehrfach-Klick offen")

func test_debug_stage_and_bit_buttons_emit_and_keep_the_menu_open() -> void:
	watch_signals(hub)
	hub.debug_button.pressed.emit()
	for button: Button in hub.debug_menu.get_node("Box").get_children():
		if button.text in ["+1 Etappe", "+%d Bits" % HubView.DEBUG_BITS]:
			button.pressed.emit()
			button.pressed.emit()
	assert_signal_emit_count(hub, "debug_add_stage_requested", 2)
	assert_signal_emit_count(hub, "debug_add_bits_requested", 2)
	assert_true(hub.debug_menu.visible, "Menü bleibt für Mehrfach-Klick offen")

func test_settings_menu_holds_only_real_menu_entries() -> void:
	var box: VBoxContainer = hub.settings_menu.get_node("Box")
	for button: Button in box.get_children():
		assert_false(button.text.begins_with("+") or button.text.begins_with("🧪"),
			"'%s' gehört ins Debug-Menü" % button.text)

func test_debug_menu_toggles_and_closes_the_settings_menu() -> void:
	hub.settings_button.pressed.emit()
	hub.debug_button.pressed.emit()
	assert_true(hub.debug_menu.visible, "der Debug-Knopf öffnet sein Menü")
	assert_false(hub.settings_menu.visible, "nur ein Menü zugleich")
	hub.debug_button.pressed.emit()
	assert_false(hub.debug_menu.visible, "zweiter Druck schließt")

func test_debug_entries_emit_their_action_and_close_the_menu() -> void:
	watch_signals(hub)
	var wanted := {
		"Etappe gewinnen": "debug_win_round_requested",
		"Charms": "debug_charms_requested",
	}
	for label: String in wanted:
		hub.debug_button.pressed.emit()
		var box: VBoxContainer = hub.debug_menu.get_node("Box")
		for button: Button in box.get_children():
			if button.text == label:
				button.pressed.emit()
		assert_signal_emitted(hub, wanted[label], "'%s' meldet %s" % [label, wanted[label]])
		assert_false(hub.debug_menu.visible, "eine Aktion schließt das Menü wieder")

func test_settings_menu_hides_when_a_page_takes_the_hub() -> void:
	hub.settings_button.pressed.emit()  # Menü offen auf der Home-Seite
	assert_true(hub.settings_menu.visible)
	page_a.visible = true  # eine Seite verdrängt Home
	assert_false(hub.settings_menu.visible, "das Menü gehört zur Home-Seite und weicht mit ihr")
	page_a.visible = false
	hub.debug_button.pressed.emit()
	page_a.visible = true
	assert_false(hub.debug_menu.visible, "das Debug-Menü ebenso")

func test_interactive_at_detects_buttons_but_not_empty_felt() -> void:
	# Grundlage der neuen Klick-Regel (scene_root): ein Klick auf einen Knopf
	# DRÜCKT ihn, ein Klick auf leere Hub-Fläche ZOOMT in den Hub.
	await wait_frames(2)  # Container erst sortieren lassen (echte Knopf-Rechtecke)
	var on_button := hub.settings_button.get_global_rect().get_center()
	assert_true(hub.interactive_at(on_button), "der Einstellungen-Knopf ist ein interaktiver Punkt")
	# Ein Punkt WEIT über dem (unten sitzenden) Knopf - in der Kopfzeile (nur
	# Labels mit mouse IGNORE) - ist leere Fläche.
	var top_center := Vector2(hub.get_global_rect().get_center().x, hub.get_global_rect().position.y + 4)
	assert_false(hub.interactive_at(top_center),
		"die Kopfzeile ist leere Hub-Fläche (dort wird gezoomt, nicht gedrückt)")

func test_interactive_at_ignores_a_hidden_button() -> void:
	# Ist der Knopf verborgen (eine Seite hat die Home-Übersicht verdrängt), ist
	# seine Fläche NICHT interaktiv - der Klick dort zoomt.
	await wait_frames(2)
	var center := hub.settings_button.get_global_rect().get_center()
	page_a.visible = true
	assert_false(hub.settings_button.is_visible_in_tree())
	assert_false(hub.interactive_at(center), "ein verborgener Knopf zählt nicht")

func test_test_materials_label_can_be_updated() -> void:
	hub.set_test_materials_label("🧪 Testmaterialien: AN")
	hub.debug_button.pressed.emit()
	var box: VBoxContainer = hub.debug_menu.get_node("Box")
	var found := false
	for button: Button in box.get_children():
		if button.text == "🧪 Testmaterialien: AN":
			found = true
	assert_true(found, "die Testmaterialien-Beschriftung ist aktualisiert")

func test_attaching_an_already_visible_panel_takes_the_page() -> void:
	var eager := Control.new()
	eager.visible = true
	hub.attach_panel(eager)
	assert_false(hub.content_root.visible, "die sichtbar angehängte Seite übernimmt sofort")
	assert_true(eager.visible)

# --- Weiche Wechsel ----------------------------------------------------------
# Der harte Schnitt fiel auf, solange die Kamera noch fährt (Titel-HUD): jetzt
# blendet die Seite aus, DANN blendet die nachrückende Fläche ein.

func test_a_fading_page_holds_the_surface_until_it_is_gone() -> void:
	page_a.visible = true
	hub.fade_page_out(page_a)
	assert_true(page_a.visible, "während der Blende steht die Seite noch")
	await wait_seconds(HubView.PAGE_FADE * 3.0)
	assert_false(page_a.visible)
	assert_almost_eq(page_a.modulate.a, 1.0, 0.001, "fürs nächste Öffnen wieder deckend")
	assert_true(hub.content_root.visible, "Home ist nachgerückt")
	assert_almost_eq(hub.content_root.modulate.a, 1.0, 0.001, "und fertig eingeblendet")
	assert_eq(_visible_surfaces(), 1)

func test_the_hand_over_gets_a_dark_moment_to_work_in() -> void:
	# Der Spiel-Neustart hängt hier ein: die alte Fläche ist weg, die neue steht
	# dunkel bereit - sein Aufbau-Ruck sitzt so in keiner Blende. Das Einblenden
	# übernimmt dann der Aufrufer.
	page_a.visible = true
	var seen := []
	hub.fade_page_out(page_a, func() -> void:
		seen.append([page_a.visible, hub.content_root.modulate.a]))
	await wait_seconds(HubView.PAGE_FADE * 3.0)
	assert_eq(seen.size(), 1, "genau einmal aufgerufen")
	assert_eq(seen[0], [false, 0.0], "alte Seite weg, nachrückende dunkel")
	assert_almost_eq(hub.content_root.modulate.a, 0.0, 0.001,
		"ohne fade_current_in bleibt sie dunkel - der Aufrufer entscheidet, wann")
	hub.fade_current_in()
	await wait_seconds(HubView.PAGE_FADE * 2.0)
	assert_almost_eq(hub.content_root.modulate.a, 1.0, 0.001)

func test_fading_a_page_in_still_obeys_the_one_page_rule() -> void:
	hub.fade_page_in(page_a)
	assert_true(page_a.visible)
	assert_false(hub.content_root.visible, "Home weicht sofort")
	await wait_seconds(HubView.PAGE_FADE * 2.0)
	assert_almost_eq(page_a.modulate.a, 1.0, 0.001)
	assert_eq(_visible_surfaces(), 1)

func test_a_reset_cancels_a_running_fade() -> void:
	page_a.visible = true
	hub.fade_page_out(page_a)
	hub.reset_pages()
	assert_false(page_a.visible)
	assert_almost_eq(page_a.modulate.a, 1.0, 0.001, "keine halbe Blende bleibt kleben")
	await wait_seconds(HubView.PAGE_FADE * 3.0)
	assert_false(page_a.visible, "die abgebrochene Blende holt die Seite nicht zurück")
	assert_true(hub.content_root.visible)
