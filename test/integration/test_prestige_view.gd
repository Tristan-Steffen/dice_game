extends GutTest
## Die Prestige-Karte: Stand aus Prestige, gemeldete Klicks, gedimmte Knöpfe, Sätze nur unter dem Zeiger, nichts beschnitten.

const PAGE := Vector2(1068, 1252)  # das Maß des echten Hubs

var view: PrestigeView

func before_all() -> void:
	Prestige.ENABLED = true

func after_all() -> void:
	Prestige.ENABLED = false

func before_each() -> void:
	view = PrestigeView.new()
	view.size = PAGE
	add_child_autofree(view)
	view.layout()

## Ein Stand ohne Datei.
func _prestige(points := 0.0, levels := {}, open := 0) -> Prestige:
	var prestige := Prestige.new()
	prestige.points = points
	prestige.levels = levels.duplicate()
	for step in open:
		prestige.cleared[step] = true
		prestige.best[step] = 12 + step
	return prestige

## Alle Beschriftungen passen in ihren Platz und bleiben auf der Seite.
func assert_nothing_clipped(root: Control, what: String) -> void:
	var page := root.get_global_rect()
	for node in root.find_children("*", "", true, false):
		var control := node as Control
		if control == null or not control.is_visible_in_tree():
			continue
		assert_true(page.grow(1.0).encloses(control.get_global_rect()), "%s: %s ragt hinaus" % [what, control])
		if control is Label and control.has_meta("px"):
			assert_true(PrestigeView.fits(control), "%s: „%s“ paßt nicht" % [what, control.text])
			assert_gt(control.get_theme_font_size("font_size"), 20, "%s: „%s“ ist unlesbar klein" % [what, control.text])
		if control is Button and control.text != "":
			var wide: float = control.get_theme_font("font").get_string_size(control.text, HORIZONTAL_ALIGNMENT_LEFT, -1,
				control.get_theme_font_size("font_size")).x
			assert_lt(wide, control.size.x, "%s: Knopf „%s“" % [what, control.text])

## Alle drei Schritte der Kombinationen einer Ebene (Index wie ComboRows).
func _row_done(row: int) -> Dictionary:
	var out := {}
	for id in Upgrade.needs(Upgrade.row_crit(row)):
		out[id] = Upgrade.max_level(id)
	return out

func test_the_state_follows_the_prestige() -> void:
	var state := PrestigeView.state_of(_prestige(20.0, {Upgrade.RESTOCK: 1, Upgrade.combo(DiceScoring.TWO_KIND): 2}, 1))
	assert_eq(state["points"], 20.0)
	assert_eq(state["rows"][Upgrade.TAB_GENERAL].size(), Upgrade.ids(Upgrade.TAB_GENERAL).size())
	assert_eq(state["rows"][Upgrade.TAB_STAMPS].size(), Upgrade.ids(Upgrade.TAB_STAMPS).size())
	var row: Dictionary = state["rows"][Upgrade.TAB_GENERAL][0]
	assert_eq([row["id"], row["now"], row["next"], row["price"], row["can_buy"]], [Upgrade.RESTOCK, "2 gratis", "3 gratis", 40.0, false])
	var pair: Dictionary = state["combos"][Upgrade.combo(DiceScoring.TWO_KIND)]
	assert_eq([pair["now"], pair["price"], pair["level"], pair["max"]], [[DiceScoring.points_for(DiceScoring.TWO_KIND) + 10, DiceScoring.mult_for(DiceScoring.TWO_KIND) + 2], 14.0, 2, 3])
	assert_eq(state["affordable"][Upgrade.TAB_GENERAL], 1, "nur das Eröffnungspaket")
	assert_eq(state["affordable"][Upgrade.TAB_STAMPS], 1, "nur Höhere Augen")
	assert_true(state["can_refund"])
	assert_eq(state["start_set"], "", "ohne die Aufwertung keine Wahl")
	assert_eq(state["steps"].map(func(s: Dictionary) -> bool: return s["open"]), [true, true, false], "genau eine gesperrte dahinter")
	assert_eq(state["steps"].map(func(s: Dictionary) -> String: return s["bosses"]), ["16–64", "20–68", "24–72"])
	assert_eq(state["steps"][0]["best"], 12)

func test_a_poor_page_dims_what_it_cannot_do() -> void:
	view.set_state(PrestigeView.state_of(_prestige()))
	for tab in PrestigeView.TABS:
		view.show_tab(tab)
		assert_false(view.tab_buttons[tab].get_node("Badge").visible, tab)
		for id in Upgrade.ids(tab):
			assert_true(view.button_of(id).disabled, id)
	assert_true(view.refund_button.disabled, "nichts gekauft")
	assert_true(view.less_button.disabled)
	assert_true(view.more_button.disabled, "Stufe 2 ist gesperrt")
	assert_eq(view.next_note_label.text, "Stufe 2: erst Sieg auf Stufe 1")
	assert_true(view.next_lock.visible)
	assert_false(view.start_button.disabled)

func test_a_full_upgrade_says_max() -> void:
	view.set_state(PrestigeView.state_of(_prestige(1.0e6, {Upgrade.PROJECTOR: 3})))
	assert_eq(view.button_of(Upgrade.PROJECTOR).text, PrestigeView.MAX_WORD)
	assert_true(view.button_of(Upgrade.PROJECTOR).disabled)
	assert_false(view.button_of(Upgrade.RESTOCK).disabled)
	assert_eq(view.points_label.text, "1 Mio")

func test_the_crit_of_a_row_waits_for_its_three() -> void:
	view.show_tab(Upgrade.TAB_COMBOS)
	var crit := Upgrade.row_crit(3)
	view.set_state(PrestigeView.state_of(_prestige(500.0)))
	assert_true(view.button_of(crit).disabled)
	assert_eq(view._cells[crit]["mark"].kind, PrestigeView.Mark.LOCK)
	view.point_at((PrestigeView.plan_of(view.size)["cells"][crit] as Rect2).get_center())
	assert_string_contains(view.hint_label.text, "drei Kombinationen")
	view.set_state(PrestigeView.state_of(_prestige(500.0, _row_done(3))))
	assert_false(view.button_of(crit).disabled)
	assert_eq(view._cells[crit]["mark"].kind, PrestigeView.Mark.PRESTIGE)

func test_the_open_tab_survives_a_new_state() -> void:
	view.set_state(PrestigeView.state_of(_prestige(100.0)))
	view.tab_buttons[Upgrade.TAB_STAMPS].pressed.emit()
	assert_eq(view.rows()[0]["id"], Upgrade.STAMP_VALUE)
	view.set_state(PrestigeView.state_of(_prestige(60.0, {Upgrade.STAMP_CHARGE: 1})))
	assert_eq(view.tab, Upgrade.TAB_STAMPS)
	assert_eq(view.rows()[0]["id"], Upgrade.STAMP_VALUE)

func test_every_button_reports_and_books_nothing() -> void:
	var prestige := _prestige(1000.0, {Upgrade.START_SET: 1}, 2)
	prestige.step = 1
	view.set_state(PrestigeView.state_of(prestige))
	var seen: Array = []
	view.buy_requested.connect(func(id: String) -> void: seen.append(id))
	view.step_requested.connect(func(step: int) -> void: seen.append(step))
	view.start_set_requested.connect(func(id: String) -> void: seen.append("set " + id))
	view.refund_requested.connect(func() -> void: seen.append("refund"))
	view.start_requested.connect(func() -> void: seen.append("start"))
	view.back_requested.connect(func() -> void: seen.append("back"))
	for button: Button in [view.button_of(Upgrade.INSURANCE), view.less_button, view.more_button, view.set_buttons[StartSet.EVEN],
			view.refund_button, view.start_button, view.back_button]:
		assert_false(button.disabled)
		button.pressed.emit()
	view.show_tab(Upgrade.TAB_COMBOS)
	view.button_of(Upgrade.combo(DiceScoring.SIX_KIND)).pressed.emit()
	assert_eq(seen, [Upgrade.INSURANCE, 0, 2, "set even", "refund", "start", "back", Upgrade.combo(DiceScoring.SIX_KIND)])
	assert_eq(prestige.points, 1000.0)

func test_the_start_set_needs_its_upgrade() -> void:
	view.set_state(PrestigeView.state_of(_prestige()))
	assert_false(view._set_row.visible)
	var prestige := _prestige(0.0, {Upgrade.START_SET: 1})
	prestige.start_set = StartSet.RUBY
	view.set_state(PrestigeView.state_of(prestige))
	assert_true(view._set_row.visible)
	var button: Button = view.set_buttons[StartSet.RUBY]
	view.point_at(view._set_row.position + button.position + button.size * 0.5)
	assert_eq(view.hint_label.text, StartSet.CATALOG[StartSet.RUBY]["text"])

func test_the_steps_show_bosses_bonus_and_best() -> void:
	var prestige := _prestige(0.0, {}, 1)
	prestige.step = 1
	view.set_state(PrestigeView.state_of(prestige))
	assert_eq(view.cost_label.text, "20–68")
	assert_eq(view.bonus_label.text, "Stufe 2 · ×1,4")
	assert_eq(view.best_label.text, "noch kein Lauf")
	assert_eq(view.next_cost_label.text, "24–72 · ×1,8")
	prestige.best[1] = 70
	prestige.wins[1] = 52
	view.set_state(PrestigeView.state_of(prestige))
	assert_eq(view.best_label.text, "Sieg mit 52 Bits")
	assert_nothing_clipped(view, "Sieg")

func test_sentences_wait_for_the_pointer() -> void:
	view.set_state(PrestigeView.state_of(_prestige(0.0, {Upgrade.INSURANCE: 1})))
	assert_eq(view.hint_label.text, "")
	var plan := PrestigeView.plan_of(view.size)
	view.point_at((plan["rows"][Upgrade.ids(Upgrade.TAB_GENERAL).find(Upgrade.INSURANCE)] as Rect2).get_center())
	assert_eq(view.hint_label.text, String(Upgrade.CATALOG[Upgrade.INSURANCE]["texts"][1]) + " Schritt 1 von 3.")
	view.point_at((plan["steps"] as Rect2).get_center())
	assert_string_contains(view.hint_label.text, "gewöhnliche Länge")
	view.point_at(Vector2(-1, -1))
	assert_eq(view.hint_label.text, "")

func test_nothing_overlaps() -> void:
	var plan := PrestigeView.plan_of(PAGE)
	var stack: Array[Rect2] = [plan["head"], plan["points"], plan["tabs"][0], plan["rows"][0], plan["rows"][-1], plan["hint"], plan["sets"],
		plan["steps"], plan["start"]]
	for i in range(1, stack.size()):
		assert_gte(stack[i].position.y, stack[i - 1].end.y - 3.0, "Streifen %d" % i)
	var cells: Array = (plan["cells"] as Dictionary).values()
	assert_eq(cells.size(), Upgrade.ids(Upgrade.TAB_COMBOS).size())
	for i in cells.size():
		for j in i:
			assert_false((cells[i] as Rect2).intersects(cells[j]))
		assert_lte((cells[i] as Rect2).end.y, (plan["hint"] as Rect2).position.y)

func test_nothing_is_clipped() -> void:
	var levels := {}
	for id in Upgrade.ids():
		levels[id] = Upgrade.max_level(id)
	for prestige: Prestige in [_prestige(), _prestige(237.0, {Upgrade.OPENING_PACK: 1, Upgrade.STAMP_CHARGE: 1, Upgrade.START_SET: 1}, 3), _prestige(9.87e14, levels, 9)]:
		prestige.step = prestige.open_steps()
		view.set_state(PrestigeView.state_of(prestige))
		for tab in PrestigeView.TABS:
			view.show_tab(tab)
			var spots: Array[String] = Upgrade.ids(tab)
			for id in StartSet.ids():
				spots.append(PrestigeView.SPOT_SET + id)
			for id: String in spots + ([PrestigeView.SPOT_STEPS, PrestigeView.SPOT_REFUND] as Array[String]):
				view.spot = id
				view._write_hint()
				assert_true(PrestigeView.fits(view.hint_label), view.hint_label.text)
			await wait_frames(2)
			assert_nothing_clipped(view, "%s, %s Punkte" % [tab, prestige.points])
