extends GutTest
## Die Startseite des Hubs: Kopf, Boss-Kette und Register (nur Plätze und Zahlen), die vier Viertel, die Beute als Zeichen;
## Sätze erst unter dem Zeiger.

func after_each() -> void:
	Prestige.ENABLED = false

func _hub(state := {}) -> HubView:
	var hub: HubView = add_child_autofree(HubView.new())
	hub.size = Vector2(1068, 1252)  # das Maß des echten Hubs
	hub.layout()
	if not state.is_empty():
		hub.set_stage_state(state)
		hub.set_loot(state["loot"])
	return hub

func _point(hub: HubView, at: Vector2) -> void:
	hub.point_at(hub.home.get_global_rect().position + at)

func test_sentences_wait_for_the_pointer() -> void:
	var state := StageFixture.late()
	var hub := _hub(state)
	await wait_frames(2)
	assert_eq(hub.home.lines(), {}, "ohne Zeiger kein Satz")
	var plan := hub.home.plan()
	var said := {"lamps": StageText.peek_boss(state), "register": StageText.peek_register(state), "hands": StageText.peek_hands(state)}
	for part: String in said:
		_point(hub, (plan[part] as Rect2).get_center())
		assert_eq(hub.home.lines(), said[part], part)
	for q in 4:
		_point(hub, (plan["plates"][q] as Rect2).get_center())
		assert_eq(hub.home.lines(), StageText.peek_quarter(state, q))
	_point(hub, hub.home.loot_point(7))
	assert_eq(hub.home.lines(), StageText.peek_piece(state["loot"][7]))
	hub.settings_button.pressed.emit()
	_point(hub, (plan["lamps"] as Rect2).get_center())
	assert_eq(hub.home.spot, "", "unter dem offenen Menü schweigt die Seite")

## Die Matrix des Neuwurfs steht nur, solange ein Wurf liegt und der Zeiger auf den Händen ist.
func test_the_reroll_matrix_needs_a_throw_and_the_hands() -> void:
	var hub := _hub(StageFixture.early())
	await wait_frames(2)
	var hands := (hub.home.plan()["hands"] as Rect2).get_center()
	_point(hub, hands)
	assert_false(hub.reroll_panel.visible, "ohne Wurf keine Matrix")
	hub.set_reroll({"dice": []})
	assert_true(hub.reroll_panel.visible)
	_point(hub, Vector2(-5, -5))
	assert_false(hub.reroll_panel.visible)

func test_prestige_answers_only_with_its_switch() -> void:
	var state := StageFixture.state(4, 130, {"prestige": {"now": 7.0, "worth": 9.0, "step": 1, "deals": 0}})
	for on: bool in [false, true]:
		Prestige.ENABLED = on
		var hub := _hub(state)
		await wait_frames(2)
		var plan := hub.home.plan()
		_point(hub, (plan["worth"] as Rect2).get_center())
		assert_eq(hub.home.spot == StageHomeView.SPOT_WORTH, on)
		_point(hub, (plan["marks"] as Rect2).get_center())
		assert_eq(hub.home.spot == StageHomeView.SPOT_MARKS, on)

## Jede Länge des Bosses hat Platz, und nichts überdeckt etwas.
func test_the_parts_never_overlap_and_stay_inside() -> void:
	var hub := _hub()
	await wait_frames(2)
	var area := Rect2(Vector2.ZERO, hub.home.size)
	for on: bool in [false, true]:
		Prestige.ENABLED = on
		for length: int in [16, 20, 32, 48, 64, 80, 120, 200]:
			var plan := StageHomeView.layout(hub.home.size, length)
			var rects: Array[Rect2] = []
			for part: String in ["head", "hands", "title", "lamps", "register", "caption", "loot_title", "loot"]:
				rects.append(plan[part])
			rects.append_array(plan["plates"])
			if on:
				rects.append_array([plan["worth"], plan["marks"]])
			for i in rects.size():
				assert_true(area.grow(0.5).encloses(rects[i]), "%d: Teil %d liegt auf der Seite" % [length, i])
				for j in range(i + 1, rects.size()):
					assert_false(rects[i].grow(-0.5).intersects(rects[j]), "%d: %d überdeckt %d" % [length, i, j])
			assert_lte((plan["title"] as Rect2).end.y, StageHomeView.PIT_SIGHT, "von der Grube aus sichtbar")
			assert_false((plan["say"] as Rect2).intersects(plan["register"]), "die Tafel liegt nie über einem Körper")
			assert_false((plan["say_up"] as Rect2).intersects(plan["register"]))
	var menu := hub.settings_button.get_global_rect()
	menu.position -= hub.home.get_global_rect().position
	assert_false((hub.home.plan()["loot"] as Rect2).intersects(menu), "neben dem Menü")

func test_the_chain_breaks_into_lines_of_sixteen() -> void:
	assert_eq(StageHomeView.chain_grid(16)["lines"], 1)
	assert_eq(StageHomeView.chain_grid(64)["lines"], 4)
	assert_eq(StageHomeView.chain_grid(80)["per"], StageHomeView.PER_LINE)
	assert_eq(StageHomeView.chain_grid(200)["per"], StageHomeView.PER_LINE * 2, "sehr lange Bosse stehen dichter")

## Sechzig Stücke passen: die Zeichen werden kleiner, keines liegt auf einem anderen.
func test_much_loot_fits() -> void:
	var hub := _hub()
	await wait_frames(2)
	var plan := hub.home.plan()
	for count: int in [1, 12, 30, 60]:
		var rects: Array[Rect2] = []
		for i in count:
			rects.append(StageHomeView.tile_rect(plan["loot"], i, count, plan["unit"]))
			assert_true((plan["loot"] as Rect2).grow(0.5).encloses(rects[i]), "%d von %d" % [i, count])
			for j in i:
				assert_false(rects[j].intersects(rects[i]))
	assert_lt(StageHomeView.tile_rect(plan["loot"], 0, 60, plan["unit"]).size.x, StageHomeView.tile_rect(plan["loot"], 0, 3, plan["unit"]).size.x)

## Was noch fliegt, hat schon seinen Platz, zeigt sich aber nicht.
func test_flying_pieces_hold_their_place() -> void:
	var hub := _hub()
	await wait_frames(2)
	var loot := StageFixture.loot(5)
	hub.set_loot(loot, 2)
	assert_eq(hub.home.shown_pieces(), 3)
	var goal := hub.loot_target(4)
	_point(hub, hub.home.loot_point(4))
	assert_eq(hub.home.spot, "", "was fliegt, antwortet nicht")
	hub.set_loot(loot, 0)
	assert_eq(hub.home.shown_pieces(), 5)
	assert_eq(hub.loot_target(4), goal)
	hub.set_loot([])
	assert_eq(hub.home.shown_pieces(), 0)
	hub.home.settle_hard()

## Die Zahlen folgen den Körpern, solange Bits fliegen.
func test_the_figures_follow_the_bodies() -> void:
	var hub := _hub(StageFixture.early())
	assert_eq(hub.home.board(), {"lamps": 1, "register": 2})
	hub.home.set_board({"lamps": 0, "register": 16})
	assert_eq(hub.home.board(), {"lamps": 0, "register": 16})

func test_the_place_of_the_bodies_lies_on_the_page() -> void:
	var hub := _hub(StageFixture.boss())
	await wait_frames(2)
	var place := hub.board_place()
	assert_eq(place["length"], 32)
	assert_eq(place["per"], 16)
	assert_true(hub.get_global_rect().encloses(place["lamps"]))
	assert_true(hub.get_global_rect().encloses(place["register"]))
	assert_true(hub.board_state()["open"])
	var page := Control.new()
	page.visible = false
	hub.attach_panel(page)
	page.visible = true
	assert_false(hub.board_state()["open"], "unter einer anderen Seite fahren sie unter den Tisch")

func test_the_header_carries_money_and_energy() -> void:
	var hub := _hub()
	hub.set_money(12)
	assert_eq(hub.money_label.text, "$12")
	hub.set_energy_display(3, 5)
	assert_eq(hub.energy_label.text, "3 / 5")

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

func test_a_beaten_boss_leaves_no_digits_on_the_next_one() -> void:
	var state := StageFixture.boss()
	var hub := _hub(state)
	assert_false((hub.board_state()["chain"] as Dictionary).is_empty())
	state["hub"]["boss_length"] = 48
	hub.set_stage_state(state)
	assert_eq(hub.board_state()["chain"], {})
