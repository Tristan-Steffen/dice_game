extends GutTest
## Tests des Titel-HUDs (TitleView): Karten auf einer Fläche, von denen immer
## genau EINE sichtbar ist, der Rückweg zur Heimat-Karte (nach einer verlorenen
## Partie ist das die Ende-Karte) und die Meldung geänderter Einstellungen
## (anwenden/sichern tut scene_root).

const Drive := preload("res://test/stage_drive.gd")

var view: TitleView

func after_each() -> void:
	Prestige.ENABLED = false

## Hier mit Prestige, ohne steht es in test_new_run_view; der Schalter wählt die Karten beim Bauen.
func before_each() -> void:
	Prestige.ENABLED = true
	view = TitleView.new()
	view.size = Vector2(1000, 1050)
	add_child_autofree(view)
	view.layout()

func _visible_cards() -> int:
	var count := 0
	for key: TitleView.Card in view._cards:
		if view._cards[key].visible:
			count += 1
	return count

func test_the_menu_card_opens_first() -> void:
	assert_eq(_visible_cards(), 1)
	assert_true(view._cards[TitleView.Card.MENU].visible)

func test_only_one_card_shows_at_a_time() -> void:
	view.show_card(TitleView.Card.SETTINGS)
	assert_eq(_visible_cards(), 1)
	assert_true(view._cards[TitleView.Card.SETTINGS].visible)
	assert_false(view._cards[TitleView.Card.MENU].visible)

func test_going_back_returns_to_the_menu() -> void:
	view.show_card(TitleView.Card.CREDITS)
	assert_true(view.go_back(), "die Unterkarte verbraucht den Rückwärts-Klick")
	assert_true(view._cards[TitleView.Card.MENU].visible)

func test_the_menu_card_has_nowhere_to_go_back_to() -> void:
	assert_false(view.go_back(), "auf der Menü-Karte bleibt der Klick frei")

# --- Spielende ---------------------------------------------------------------

## Eine Ziel-Etappe, deren Level fehlt.
func _lost() -> Dictionary:
	var run := GameRun.new_run()
	Drive.skip_to(run, Stage.STAGES_PER_GOAL)
	Drive.begin(run, 600)
	var state := run.stage_state()
	state["phase"] = "lost"
	state["lost_reason"] = Stage.LOST_NO_GOAL
	return state

func _payout(level: int, more := {}) -> Dictionary:
	var out := {"level": level, "step": 0, "deals": 0, "base": level * level / 10.0, "step_bonus": 1.0, "deal_bonus": 1.0,
		"total": ceilf(level * level / 10.0), "best": false, "given_up": false, "first": false, "choices": 0, "won": false, "quarters": [] as Array[int]}
	out.merge(more, true)
	return out

func _lines(payout: Dictionary) -> Array:
	return TitleView.receipt_lines(payout).map(func(line: Dictionary) -> String: return ("%s %s" % [line["name"], line["value"]]).strip_edges())

func test_a_lost_run_shows_the_result() -> void:
	view.set_resumable(true)
	var state := _lost()
	view.show_game_over(state, 1234.0, _payout(29, {"best": true}))
	assert_true(view._cards[TitleView.Card.GAME_OVER].visible)
	assert_eq(_visible_cards(), 1)
	assert_eq(view.game_over_heading.text, "VIERTEL 1 VERFEHLT")
	assert_eq(view.game_over_level.text, "LEVEL 29")
	assert_true(view.game_over_best.visible)
	assert_eq(view.game_over_result.text, StageText.lost_text(Stage.LOST_NO_GOAL, state))
	assert_eq(view.game_over_round.text, "Etappe 3 · beste Hand 1.234")
	assert_eq(view.receipt_total.text, "+85")
	assert_false(view.is_resumable(), "die verlorene Partie lässt sich nicht fortsetzen")

func test_the_receipt_only_has_lines_that_matter() -> void:
	assert_eq(_lines(_payout(27)), ["Level 27² / 10 = 73"])
	assert_eq(_lines(_payout(27, {"step_bonus": 1.4, "deal_bonus": 1.5, "total": 154.0})),
		["Level 27² / 10 = 72,9", "Startkosten ×1,4", "Angebote ×1,5"], "73 × 1,4 × 1,5 wäre nicht 154")
	assert_eq(_lines(_payout(2, {"total": 4.0, "first": true})), ["Level 2² / 10 = 1", "Allererster Lauf mindestens 4"])
	assert_eq(_lines(_payout(6, {"total": 0.0, "given_up": true})), [TitleView.NO_GOAL_LINE])
	assert_eq(_lines({}), [])

func test_a_given_up_run_has_its_own_heading() -> void:
	view.show_game_over(_lost(), 0.0, _payout(20, {"given_up": true}))
	assert_eq(view.game_over_heading.text, TitleView.GIVEN_UP_HEADING)
	assert_false(view.game_over_result.visible, "kein verfehltes Ziel")

func test_the_end_leads_to_prestige_and_from_there_to_the_run() -> void:
	var starts := [0]
	view.new_game_requested.connect(func() -> void: starts[0] += 1)
	view.show_game_over(_lost(), 0.0, _payout(29))
	view.game_over_button.pressed.emit()
	assert_true(view._cards[TitleView.Card.PRESTIGE].visible)
	assert_eq(starts[0], 0)
	view.prestige_view.start_button.pressed.emit()
	assert_eq(starts[0], 1)
	view.prestige_view.back_button.pressed.emit()
	assert_true(view._cards[TitleView.Card.MENU].visible)

func test_a_new_game_without_a_run_opens_prestige() -> void:
	view.new_game_button.pressed.emit()
	assert_true(view._cards[TitleView.Card.PRESTIGE].visible)
	assert_true(view.go_back())
	assert_true(view._cards[TitleView.Card.MENU].visible)

func test_giving_up_asks_and_names_the_amount() -> void:
	var given := [0]
	view.give_up_requested.connect(func() -> void: given[0] += 1)
	assert_false(view.give_up_button.visible, "ohne Lauf nichts aufzugeben")
	view.set_give_up(true, 38.0)
	for button: Button in [view.give_up_button, view.new_game_button]:
		view.show_card(TitleView.Card.MENU)
		button.pressed.emit()
		assert_true(view._cards[TitleView.Card.GIVE_UP].visible)
	assert_eq(view.give_up_amount.text, "Aufgeben: +38 Prestige")
	assert_eq(given[0], 0, "erst die Rückfrage")
	view.give_up_confirm.pressed.emit()
	assert_eq(given[0], 1)
	view.set_give_up(true, 0.0)
	assert_string_contains(view.give_up_amount.text, "kein Prestige")
	view.set_give_up(false, 0.0)
	assert_true(view._cards[TitleView.Card.MENU].visible, "ohne Lauf fällt die Rückfrage weg")

## Solange Wahlen offen sind, führt kein Weg in einen Lauf an ihnen vorbei.
func test_open_choices_come_first() -> void:
	var seen: Array[String] = []
	view.choices_requested.connect(func() -> void: seen.append("choices"))
	view.resume_requested.connect(func() -> void: seen.append("resume"))
	view.new_game_requested.connect(func() -> void: seen.append("new"))
	assert_false(view.choices_button.visible)
	view.set_choices_open(2)
	assert_true(view.choices_button.visible)
	assert_eq(view.choices_button.text, "2 WAHLEN OFFEN")
	var ways: Array[Button] = [view.choices_button, view.resume_button, view.new_game_button, view.prestige_view.start_button]
	for button in ways:
		button.pressed.emit()
	assert_eq(seen, ["choices", "choices", "choices", "choices"] as Array[String])
	assert_false(view._cards[TitleView.Card.PRESTIGE].visible)
	view.set_choices_open(1)
	assert_eq(view.choices_button.text, "1 WAHL OFFEN")
	view.set_choices_open(0)
	assert_false(view.choices_button.visible)
	view.resume_button.pressed.emit()
	assert_eq(seen[-1], "resume")

## Die Klicks kommen als weitergereichte Maus-Ereignisse in den SubViewport.
func test_forwarded_clicks_reach_the_end_card() -> void:
	var port := SubViewport.new()
	port.size = Vector2i(1068, 1252)
	add_child_autofree(port)
	var title := TitleView.new()
	title.size = port.size
	port.add_child(title)
	title.layout()
	title.show_game_over(_lost(), 0.0, _payout(29))
	await wait_frames(2)
	_click(port, title.game_over_button)
	assert_true(title._cards[TitleView.Card.PRESTIGE].visible)
	title.prestige_view.set_state(PrestigeView.state_of(Prestige.new()))
	var starts := [0]
	title.new_game_requested.connect(func() -> void: starts[0] += 1)
	await wait_frames(2)
	_click(port, title.prestige_view.start_button)
	assert_eq(starts[0], 1)

func _click(port: SubViewport, button: Button) -> void:
	var at := button.get_global_rect().get_center()
	var motion := InputEventMouseMotion.new()
	motion.position = at
	motion.global_position = at
	port.push_input(motion)
	for pressed in [true, false]:
		var event := InputEventMouseButton.new()
		event.button_index = MOUSE_BUTTON_LEFT
		event.pressed = pressed
		event.position = at
		event.global_position = at
		port.push_input(event)

func test_the_cards_fit_the_hub_page() -> void:
	var title := TitleView.new()
	title.size = Vector2(1068, 1252)
	add_child_autofree(title)
	title.layout()
	title.set_give_up(true, 1.23e9)
	title.set_resumable(true)
	title.set_choices_open(5)
	for card: TitleView.Card in [TitleView.Card.MENU, TitleView.Card.GIVE_UP]:
		title.show_card(card)
		await _check(title)
	for payout: Dictionary in [{}, _payout(1, {"step_bonus": 1.4, "deal_bonus": 1.5, "total": 4.0, "first": true, "best": true}),
			_payout(112, {"step_bonus": 1525.88, "deal_bonus": 7.6, "total": 8.6e12, "best": true})]:
		title.show_game_over(_lost(), 9.87e20, payout)
		await _check(title)

func _check(title: TitleView) -> void:
	await wait_frames(2)
	for node in title.find_children("*", "", true, false):
		var control := node as Control
		if control == null or not control.is_visible_in_tree():
			continue
		assert_true(title.get_global_rect().encloses(control.get_global_rect()), "%s ragt hinaus" % control)
		if control is Label and control.has_meta("px"):
			assert_true(PrestigeView.fits(control), "„%s“ paßt nicht" % control.text)

func test_the_way_back_ends_at_the_game_over_card() -> void:
	view.show_game_over(_lost())
	assert_false(view.go_back(), "das Ende IST die Heimat - kein Rückweg")
	view.show_card(TitleView.Card.MENU)  # über den Menü-Knopf der Ende-Karte
	assert_true(view.go_back(), "von dort führt der Rückweg wieder ans Ende")
	assert_true(view._cards[TitleView.Card.GAME_OVER].visible)

func test_a_fresh_run_makes_the_menu_home_again() -> void:
	view.show_game_over(_lost())
	view.clear_game_over()
	assert_true(view._cards[TitleView.Card.MENU].visible)
	assert_false(view.go_back(), "das Menü ist wieder die Heimat")

func test_show_home_follows_the_home_card() -> void:
	view.show_game_over(_lost())
	view.show_card(TitleView.Card.CREDITS)
	view.show_home()
	assert_true(view._cards[TitleView.Card.GAME_OVER].visible)

func test_resume_appears_only_with_a_running_game() -> void:
	assert_false(view.resume_button.visible, "am Startbildschirm wartet kein Lauf")
	assert_false(view.is_resumable())
	view.set_resumable(true)
	assert_true(view.resume_button.visible)
	assert_true(view.is_resumable())

func test_loaded_settings_reach_the_controls_without_a_report() -> void:
	var reports := []
	view.settings_changed.connect(func() -> void: reports.append(true))
	var loaded := GameSettings.new()
	loaded.master_volume = 0.3
	loaded.fullscreen = true
	view.set_settings(loaded)
	assert_almost_eq(view.volume_slider.value, 0.3, 0.0001)
	assert_true(view.fullscreen_check.button_pressed)
	assert_eq(view.fullscreen_check.text, "an", "der Schalter beschriftet sich mit")
	assert_eq(reports.size(), 0, "Übernehmen ist keine Änderung des Spielers")

func test_moving_the_slider_reports_the_change() -> void:
	var reports := []
	view.settings_changed.connect(func() -> void: reports.append(true))
	view.volume_slider.value = 0.5
	assert_almost_eq(view.settings.master_volume, 0.5, 0.0001)
	assert_eq(view.volume_value.text, "50%")
	assert_eq(reports.size(), 1)

func test_wiping_the_progress_asks_first() -> void:
	var wiped := [0]
	view.wipe_requested.connect(func() -> void: wiped[0] += 1)
	view.show_card(TitleView.Card.SETTINGS)
	await wait_process_frames(2)
	var clicked := view.wipe_button.get_global_rect().get_center()
	view.wipe_button.pressed.emit()
	await wait_process_frames(2)
	assert_false(view.wipe_confirm.get_global_rect().has_point(clicked), "ein Doppelklick löscht nicht")
	assert_true(view._cards[TitleView.Card.WIPE].visible)
	assert_eq(_visible_cards(), 1)
	assert_eq(wiped[0], 0, "erst die Rückfrage")
	view.wipe_confirm.pressed.emit()
	assert_eq(wiped[0], 1)
