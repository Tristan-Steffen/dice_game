extends GutTest
## Die Startseite des Hubs: Kopf, der Weg, eine Zeile, die Handleiste, die Beute; Sätze erst unter dem Zeiger.

const Drive := preload("res://test/stage_drive.gd")

func after_each() -> void:
	Prestige.ENABLED = false

func _hub() -> HubView:
	var hub: HubView = add_child_autofree(HubView.new())
	hub.size = Vector2(1068, 1252)  # das Maß des echten Hubs
	hub.layout()
	return hub

func test_the_page_shows_the_stage_state() -> void:
	var hub := _hub()
	var run := GameRun.new_run()
	Drive.begin(run, 600, false)
	hub.set_stage_state(run.stage_state())
	assert_eq(hub.home.lines(), {}, "ohne Zeiger kein Satz")
	assert_eq(hub.home.hand_log()["left"], StageText.stage_hands())
	hub.set_loot([PotPrize.money_piece(Pack.RARITY_RARE)], "−1 Stück Beute")
	assert_eq(hub.home.stake()["pieces"].size(), 1)

## Ohne Prestige steht im Fuß der Bestwert, die Plätze der Marken schweigen.
func test_the_foot_shows_the_record() -> void:
	var hub := _hub()
	var run := GameRun.new_run()
	Drive.begin(run, 600, false)
	hub.set_stage_state(run.stage_state())
	hub.set_records({0: {"level": 29, "won": false}})
	await wait_frames(2)
	var plan := StageHomeView.layout(hub.home.size)
	var origin := hub.home.get_global_rect().position
	hub.point_at(origin + (plan["worth"] as Rect2).get_center())
	assert_eq(hub.home.lines(), StageText.peek_record(run.stage_state(), {0: {"level": 29, "won": false}}))
	assert_eq(hub.home.spot, StageHomeView.SPOT_RECORD)
	hub.point_at(origin + (plan["marks"] as Rect2).get_center())
	assert_eq(hub.home.spot, "")

## Ziel, Prestige und Beute erklären sich erst unter dem Zeiger, die Matrix ebenso.
func test_details_wait_for_the_pointer() -> void:
	Prestige.ENABLED = true
	var hub := _hub()
	var run := GameRun.new_run()
	Drive.begin(run, 600, false)
	hub.set_stage_state(run.stage_state())
	hub.set_loot([PotPrize.money_piece(Pack.RARITY_RARE)], "−1 Stück Beute")
	await wait_frames(2)
	var plan := StageHomeView.layout(hub.home.size)
	var origin := hub.home.get_global_rect().position
	hub.point_at(origin + (plan["goal"] as Rect2).get_center())
	assert_eq(hub.home.lines(), StageText.peek_goal(run.stage_state()))
	hub.point_at(origin + (plan["worth"] as Rect2).get_center())
	assert_eq(hub.home.lines(), StageText.peek_prestige(run.stage_state()))
	hub.point_at(origin + (plan["marks"] as Rect2).get_center())
	assert_eq(hub.home.lines(), StageText.peek_choices(run.stage_state()))
	hub.point_at(origin + (plan["stake"] as Rect2).get_center())
	assert_string_contains(hub.home.lines()["line"], "−1 Stück Beute")
	assert_false(hub.reroll_panel.visible, "ohne Wurf keine Matrix")
	hub.set_reroll({"dice": []})
	assert_true(hub.reroll_panel.visible)
	hub.point_at(Vector2(-1, -1))
	assert_false(hub.reroll_panel.visible)
	hub.settings_button.pressed.emit()
	hub.point_at(origin + (plan["goal"] as Rect2).get_center())
	assert_eq(hub.home.spot, "", "unter dem offenen Menü schweigt die Seite")

func test_the_preview_of_a_hovered_bar_moves_the_figures() -> void:
	var hub := _hub()
	var run := GameRun.new_run()
	Drive.begin(run, 600, false)
	run.choose_block(0)
	hub.set_stage_state(run.stage_state(), run.preview_assign(0, 700.0), 0)
	assert_ne(hub.home.hand_log()["need"], StageText.log_card(run.stage_state())["need"], "eine Hand weniger verlangt mehr von jeder")
	assert_string_contains(hub.home.lines()["hint"], "100 Punkte verfallen")

## Stand und Rest des Laufs teilen sich eine Zeile, ohne zu schrumpfen.
func test_the_run_fits_its_line() -> void:
	var hub := _hub()
	var font := hub.home.get_theme_default_font()
	var k := hub.home.size.x / StageHomeView.DRAW_WIDE
	var room: float = StageHomeView.layout(hub.home.size)["line"].size.x
	for text: String in ["LAUF 188/154", "noch 150", "erreicht"]:
		assert_lte(font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, int(StageHomeView.LINE_FONT * k)).x, room * 0.4, text)

## Nach dem Kassieren wechselt das Viertel: der Stand ist sofort der neue, die Tafeln fahren nur den Weg.
func test_the_quarter_turns_once_and_ends_at_the_new_state() -> void:
	var hub := _hub()
	var run := GameRun.new_run()
	Drive.skip_to(run, Stage.STAGES_PER_GOAL)
	hub.set_stage_state(run.stage_state())
	assert_false(hub.quarter_turning(), "der erste Stand steht")
	Drive.begin(run, 600)
	Drive.win(run, 14)
	hub.set_stage_state(run.stage_state(true))
	assert_false(hub.quarter_turning(), "bis zum Kassieren bleibt das alte")
	hub.set_stage_state(run.stage_state())
	assert_true(hub.quarter_turning())
	assert_eq(StageText.goal_card(hub.home.state())["goal"], "0/10", "Endzustand zuerst")
	hub.set_stage_state(run.stage_state(), {}, -1, {"line": "x", "hint": "", "tone": StageText.TONE_ASK})
	assert_true(hub.quarter_turning(), "derselbe Stand bricht ihn nicht ab")
	await wait_seconds(StageHomeView.QUARTER_TURN + 0.2)
	assert_false(hub.quarter_turning())

func test_the_quarter_turn_settles_and_skips_jumps() -> void:
	var hub := _hub()
	var run := GameRun.new_run()
	hub.set_stage_state(run.stage_state())
	Drive.skip_to(run, 9)
	hub.set_stage_state(run.stage_state())
	assert_false(hub.quarter_turning(), "zwei Viertel auf einmal fahren nicht")
	Drive.skip_to(run, 12)
	hub.set_stage_state(run.stage_state())
	assert_true(hub.quarter_turning())
	for n in 2:
		hub.settle_quarter()
		assert_false(hub.quarter_turning())
	hub.set_stage_state(GameRun.new_run().stage_state())
	assert_false(hub.quarter_turning(), "ein neuer Lauf fährt nicht zurück")

func test_the_header_carries_money_and_energy() -> void:
	var hub := _hub()
	hub.set_money(12)
	assert_eq(hub.money_label.text, "$12")
	hub.set_energy_display(3, 5)
	assert_eq(hub.energy_label.text, "3 / 5")

func test_the_parts_never_overlap_and_stay_inside() -> void:
	var hub := _hub()
	await wait_frames(2)
	var area := Rect2(Vector2.ZERO, hub.home.size)
	var plan := StageHomeView.layout(hub.home.size)
	var rects: Array[Rect2] = [plan["head"], plan["hands"], plan["path"], plan["line"], plan["log"], plan["stake"], plan["foot"]]
	for i in rects.size():
		assert_true(area.grow(0.5).encloses(rects[i]), "Teil %d liegt auf der Seite" % i)
		for j in range(i + 1, rects.size()):
			assert_false(rects[i].intersects(rects[j]), "%d überdeckt %d" % [i, j])
	for quarter in range(1, Stage.QUARTERS + 1):
		var plate: Rect2 = StageHomeView.layout(hub.home.size, quarter)["goal"]
		assert_true((plan["path"] as Rect2).grow(0.5).encloses(plate))
		assert_almost_eq(plate.get_center().x, StageHomeView.stops(plan["path"], Stage.QUARTERS, plate.size.x * 0.5)[quarter - 1].x, 0.5)
	assert_true((plan["line"] as Rect2).grow(0.5).encloses(plan["run"]))
	assert_true((plan["foot"] as Rect2).grow(0.5).encloses(plan["worth"]))
	assert_lt((plan["worth"] as Rect2).end.x, (plan["marks"] as Rect2).position.x)
	assert_lt((plan["marks"] as Rect2).end.x, hub.settings_button.get_global_rect().position.x - hub.global_position.x, "neben dem Menü")
	assert_lte((plan["path"] as Rect2).end.y, StageHomeView.PIT_SIGHT * hub.home.size.x / StageHomeView.DRAW_WIDE, "von der Grube aus sichtbar")
	assert_true(Rect2(Vector2.ZERO, hub.size).grow(0.5).encloses(
		Rect2(hub.footer.global_position - hub.global_position, hub.footer.size)))

## In der Fußzeile steht nur das Menü; Debug ist sein Eintrag.
func test_the_footer_carries_only_the_menu() -> void:
	var hub := _hub()
	assert_eq(hub.footer.find_children("*", "Button", true, false), [hub.settings_button])
	assert_not_null(hub.settings_button.get_node_or_null("Glyph"))
	assert_true(hub.settings_menu.is_ancestor_of(hub.debug_button))

func test_a_long_hint_breaks_near_its_middle() -> void:
	assert_eq(StageHomeView.split_lines("eins zwei drei vier"), PackedStringArray(["eins zwei", "drei vier"]))
	assert_eq(StageHomeView.split_lines("Der erste Satz geht so. Ein zweiter ist dann länger."),
		PackedStringArray(["Der erste Satz geht so.", "Ein zweiter ist dann länger."]))
	assert_eq(StageHomeView.split_lines("Wort"), PackedStringArray(["Wort"]))

## Die Linie bleibt lesbar, ob die Hände winzig oder riesig sind.
func test_the_line_of_the_log_stays_in_view() -> void:
	for most: float in [0.0, 100.0, 1.0e300, INF]:
		var share := StageHomeView.column_share(400.0, StageHomeView.scale_top(most, 400.0))
		assert_between(share, StageHomeView.NEED_LEAST - 0.001, StageHomeView.NEED_MOST + 0.001)
		assert_between(StageHomeView.column_share(most, StageHomeView.scale_top(most, 400.0)), 0.0, 1.0)
	assert_eq(StageHomeView.column_share(50.0, StageHomeView.scale_top(50.0, 0.0)), 1.0)
