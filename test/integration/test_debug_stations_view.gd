extends GutTest
## Das Debug-Werkzeug im Hub: jede Station steht zur Wahl, dazu „Keine“.

func _view() -> DebugStationsView:
	var view := DebugStationsView.new()
	add_child_autofree(view)
	return view

func test_every_station_has_a_button_and_there_is_none() -> void:
	var view := _view()
	assert_eq(view.buttons.size(), Station.IDS.size() + 1)
	for id in Station.IDS:
		assert_eq((view.buttons[id] as Button).text, Station.by_id(id).display_name)
	assert_eq((view.buttons[""] as Button).text, DebugStationsView.NONE_TEXT)

func test_a_click_reports_the_station_and_keeps_the_list_open() -> void:
	var view := _view()
	view.toggle_list()
	var chosen: Array[String] = []
	view.station_chosen.connect(func(id: String) -> void: chosen.append(id))
	(view.buttons[Station.MILL] as Button).pressed.emit()
	(view.buttons[""] as Button).pressed.emit()
	assert_eq(chosen, [Station.MILL, ""] as Array[String])
	assert_true(view.is_open())
	view.toggle_list()
	assert_false(view.is_open())

func test_it_fits_the_hub_and_only_buttons_take_clicks() -> void:
	var view := _view()
	var hub := Vector2(1068.0, 1125.0)
	view.center_in(hub)
	assert_lte(view.size.x, hub.x)
	assert_lte(view.size.y, hub.y)
	await wait_frames(1)
	var button: Button = view.buttons[Station.FUSER]
	assert_false(TableScreen.interactive_under(view, button.get_global_rect().get_center()), "die Liste ist zu")
	view.toggle_list()
	assert_true(TableScreen.interactive_under(view, button.get_global_rect().get_center()))
