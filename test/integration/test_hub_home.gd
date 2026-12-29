extends GutTest
## Die Startseite des Hubs: Kopf, eine Zeile, ein Hinweis, vier Zahlen, der Boss, drei Balken-Karten.

const Drive := preload("res://test/stage_drive.gd")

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
	assert_eq(hub.home.lines(), StageText.hub_lines(run.stage_state()))
	assert_eq(hub.home.figures().size(), 4)
	assert_eq(hub.home.cards().size(), Stage.BAR_COUNT)

func test_the_preview_of_a_hovered_bar_moves_the_figures() -> void:
	var hub := _hub()
	var run := GameRun.new_run()
	Drive.begin(run, 600, false)
	run.choose_block(0)
	hub.set_stage_state(run.stage_state(), run.preview_assign(0, 700.0), 0)
	assert_eq(hub.home.figures()[0].slice(0, 2), ["%d" % (StageText.stage_hands() - 1), "Hände danach"])
	assert_eq(hub.home.figures()[2], ["+1", "Menge", StageText.TONE_GOOD])
	assert_string_contains(hub.home.lines()["hint"], "100 Punkte verfallen")

## Der längste Satz jeder Regel in jeder Stufe bleibt in seiner Zeile lesbar.
func test_every_boss_rule_fits_its_line() -> void:
	var hub := _hub()
	var font := hub.home.get_theme_default_font()
	var k := hub.home.size.x / StageHomeView.DRAW_WIDE
	var room: float = StageHomeView.layout(hub.home.size)["boss"].size.x - 100.0 * k
	for id in BarRule.ids():
		for step in BarRule.step_count(id):
			var rule := BarRule.make(id, step)
			assert_lte(font.get_string_size(rule.text(), HORIZONTAL_ALIGNMENT_LEFT, -1, int(30.0 * k)).x, room, id)

func test_the_header_carries_money_and_energy() -> void:
	var hub := _hub()
	hub.set_money(12)
	assert_eq(hub.money_label.text, "$12")
	hub.set_energy_display(3, 5)
	assert_eq(hub.energy_label.text, "3 / 5 Energie")

func test_the_parts_never_overlap_and_stay_inside() -> void:
	var hub := _hub()
	await wait_frames(2)
	var area := Rect2(Vector2.ZERO, hub.home.size)
	var plan := StageHomeView.layout(hub.home.size)
	var rects: Array[Rect2] = [plan["base"], plan["mult"], plan["head"], plan["foot"], plan["boss"]]
	rects.append_array(plan["figures"])
	rects.append_array(plan["cards"])
	for i in rects.size():
		assert_true(area.grow(0.5).encloses(rects[i]), "Teil %d liegt auf der Seite" % i)
		for j in range(i + 1, rects.size()):
			assert_false(rects[i].intersects(rects[j]), "%d überdeckt %d" % [i, j])
	assert_true(Rect2(Vector2.ZERO, hub.size).grow(0.5).encloses(
		Rect2(hub.footer.global_position - hub.global_position, hub.footer.size)))

func test_the_counters_belong_to_the_home_page() -> void:
	var hub := _hub()
	assert_eq(hub.home_alpha(), 1.0)
	var page := Control.new()
	page.visible = false
	hub.attach_panel(page)
	page.visible = true
	assert_eq(hub.home_alpha(), 0.0)
	page.visible = false
	assert_eq(hub.home_alpha(), 1.0)
	for rect in hub.counter_rects():
		assert_true(Rect2(hub.position, hub.size).encloses(rect))

func test_the_footer_carries_no_emoji() -> void:
	var hub := _hub()
	for button: Button in [hub.lexikon_button, hub.debug_button, hub.settings_button]:
		for c in button.text:
			assert_lt(c.unicode_at(0), 0x2000, "%s: nur Schrift" % button.name)
		assert_not_null(button.get_node_or_null("Glyph"), "das Zeichen ist gezeichnet")

func test_a_long_hint_breaks_near_its_middle() -> void:
	assert_eq(StageHomeView.split_lines("eins zwei drei vier"), PackedStringArray(["eins zwei", "drei vier"]))
	assert_eq(StageHomeView.split_lines("Wort"), PackedStringArray(["Wort"]))
