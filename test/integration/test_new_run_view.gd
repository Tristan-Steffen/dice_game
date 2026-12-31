extends GutTest
## Ohne Prestige.ENABLED: die Karte NEUER LAUF, das Ergebnis am Ende und das Menü; kein Wort von Prestige, Punkten oder Wahlen.

const Drive := preload("res://test/stage_drive.gd")
const PAGE := Vector2(1068, 1252)  # das Maß des echten Hubs
const DEAD_WORDS := ["restige", "PRESTIGE", "Aufwertung", "Wahl", "WAHL", "Auszahlung", "zahlt"]

var title: TitleView
var view: NewRunView

func before_each() -> void:
	Prestige.ENABLED = false
	title = TitleView.new()
	title.size = PAGE
	add_child_autofree(title)
	title.layout()
	view = title.prestige_view as NewRunView

func after_each() -> void:
	Prestige.ENABLED = false

func _prestige(open := 0, step := 0) -> Prestige:
	var prestige := Prestige.new()
	for s in open:
		prestige.cleared[s] = true
		prestige.best[s] = 12 + s
	prestige.step = step
	return prestige

func _show(prestige: Prestige, unsaved := false) -> void:
	view.set_state(PrestigeView.state_of(prestige, unsaved))
	title.show_prestige()

func _lost() -> Dictionary:
	var run := GameRun.new_run()
	Drive.skip_to(run, Stage.STAGES_PER_GOAL)
	Drive.begin(run, 600)
	var state := run.stage_state()
	state["phase"] = "lost"
	state["lost_reason"] = Stage.LOST_NO_GOAL
	return state

func _receipt(more := {}) -> Dictionary:
	var out := {"level": 29, "step": 1, "best": false, "step_best": 31, "step_won": false, "given_up": false, "won": false,
		"quarters": [15] as Array[int], "run_goal": 54, "ways": [] as Array[String], "total": 0.0,
		"choices": 0}
	out.merge(more, true)
	return out

func _texts() -> Array[String]:
	var out: Array[String] = []
	for node in title.find_children("*", "", true, false):
		if (node is Label or node is Button) and (node as Control).is_visible_in_tree() and node.text != "":
			out.append(node.text)
	return out

## Alles Sichtbare liegt auf der Seite und steht ganz in seinem Platz; keine Zeile spricht vom Prestige.
func _check(what: String) -> void:
	await wait_frames(2)
	for node in title.find_children("*", "", true, false):
		var control := node as Control
		if control == null or not control.is_visible_in_tree():
			continue
		assert_true(title.get_global_rect().grow(1.0).encloses(control.get_global_rect()), "%s: %s ragt hinaus" % [what, control])
		if control is Label and control.has_meta("px") and control.text != "":
			assert_true(PrestigeView.fits(control), "%s: „%s“ paßt nicht" % [what, control.text])
			assert_gt(control.get_theme_font_size("font_size"), 20, "%s: „%s“ ist unlesbar klein" % [what, control.text])
	for text in _texts():
		for word: String in DEAD_WORDS:
			assert_false(text.contains(word), "%s: „%s“" % [what, text])

# --- Die Karte vor dem Lauf ---

func test_the_tiles_turn_around_the_chosen_step() -> void:
	assert_not_null(view)
	_show(_prestige())
	assert_eq(range(3).map(func(i: int) -> String: return view._tile_parts[i]["word"].text), ["STUFE 1", "STUFE 2", "STUFE 3"])
	assert_eq(range(3).map(func(i: int) -> String: return view._tile_parts[i]["cost"].text), ["500", "1.500", "4.500"])
	assert_eq(range(3).map(func(i: int) -> bool: return view.tiles[i].disabled), [false, true, true])
	assert_eq(view._tile_parts[0]["best"].text, "noch kein Lauf")
	assert_eq(view._tile_parts[1]["best"].text, "erst Sieg\nauf Stufe 1")
	_show(_prestige(2, 2))
	assert_eq(view._tile_parts[1]["word"].text, "STUFE 3", "die gewählte steht in der Mitte")
	assert_eq(view._tile_parts[0]["best"].text, "bestes Level 13")
	assert_eq(range(3).map(func(i: int) -> bool: return view.tiles[i].disabled), [false, false, true])

## Ein Sieg steht vor jeder Niederlage, auch vor einer mit mehr Leveln.
func test_a_won_record_says_so() -> void:
	var prestige := _prestige(1)
	prestige.best[0] = 61
	prestige.wins[0] = 52
	_show(prestige)
	assert_eq(view._tile_parts[0]["best"].text, "Sieg mit Level 52")
	await _check("Sieg")

func test_every_button_reports_and_books_nothing() -> void:
	var prestige := _prestige(3, 1)
	_show(prestige)
	var seen: Array = []
	view.step_requested.connect(func(step: int) -> void: seen.append(step))
	view.start_set_requested.connect(func(id: String) -> void: seen.append(id))
	view.start_requested.connect(func() -> void: seen.append("start"))
	view.back_requested.connect(func() -> void: seen.append("back"))
	for button: Button in [view.tiles[0], view.tiles[2]] + view.set_buttons.values() + [view.start_button, view.back_button]:
		button.pressed.emit()
	assert_eq(seen, [0, 2] + StartSet.ids() + ["start", "back"])
	assert_eq(prestige.step, 1)

func test_all_four_sets_stand_with_their_faces() -> void:
	_show(_prestige())
	assert_eq(view.set_buttons.keys(), StartSet.ids())
	for id: String in view.set_buttons:
		var faces := (view.set_buttons[id] as Button).find_children("*", "", true, false).filter(func(node: Node) -> bool: return node is NewRunView.FaceRow)
		assert_eq(faces.size(), 1)
		assert_eq(Array(faces[0].faces), StartSet.CATALOG[id]["faces"])

## Sonst nur, was die Seiten nicht zeigen.
func test_the_note_names_the_price_of_a_set() -> void:
	assert_eq(StartSet.ids().map(func(id: String) -> String: return NewRunView.kit_note(StartSet.CATALOG[id])),
		["die üblichen Würfel", "Startgeld $10", "1 Projektor weniger", "Rubin I auf jeder 6 · 1 Projektor weniger"])

func test_nothing_overlaps() -> void:
	var plan := NewRunView.plan_of(PAGE)
	var stack: Array[Rect2] = [plan["title"], plan["cost_head"], plan["tiles"][0], plan["set_head"]]
	stack.append_array(plan["sets"])
	stack.append_array([plan["hint"], plan["start"]] as Array[Rect2])
	for i in range(1, stack.size()):
		assert_gte(stack[i].position.y, stack[i - 1].end.y, "Streifen %d" % i)
	assert_lte(stack[-1].end.y, PAGE.y)
	assert_lt((plan["back"] as Rect2).end.x, (plan["start"] as Rect2).position.x)

func test_the_card_reads_well() -> void:
	for prestige: Prestige in [_prestige(), _prestige(4, 2), _prestige(150, 149)]:
		_show(prestige)
		await _check("Stufe %d" % prestige.step)
	_show(_prestige(), true)
	assert_eq(view.hint_label.text, PrestigeView.UNSAVED_PLAIN)
	await _check("ungespeichert")

# --- Das Ergebnis ---

func test_the_end_shows_goal_record_and_upgrades() -> void:
	title.show_game_over(_lost(), 1234.0, _receipt({"ways": [CharmWay.JOKER_CRIT, CharmWay.TROUT_TRIGGER] as Array[String]}))
	assert_eq(title.game_over_level.text, "LEVEL 29")
	assert_eq(title.game_over_round.text, "Etappe 3 · beste Hand 1.234")
	assert_false(title.game_over_best.visible)
	var texts := _texts()
	for text: String in [TitleView.GOAL_WORD, "29 von 54", "Bestwert auf Stufe 2", "Level 31", TitleView.WAYS_WORD, "Hausjoker", "Krit ×2",
			CharmWay.short(CharmWay.TROUT_TRIGGER)]:
		assert_has(texts, text)
	assert_eq(title.game_over_button.text, "Neues Spiel")
	await _check("Ende")

## Eine Ziel-Etappe des letzten Viertels nach drei gebuchten, die Mitte bei level; behind: ein Nachlaß ist genommen.
func _last_quarter(before: Array[int], level: int, behind := false) -> GameRun:
	var run := GameRun.new_run()
	run.quarter_levels = before.duplicate()
	run.stages_won = Stage.LAST_STAGE - 1
	run.stage_number = Stage.LAST_STAGE
	if behind:
		run.goal_relief = RunOffer.RELIEF
		run.run_goal_shift = -RunOffer.RELIEF
	Drive.begin(run)
	run.stage.bars[Stage.CENTER]["runs"] = run.quarter_base(Stage.QUARTERS) + level
	return run

func _lose(run: GameRun) -> Dictionary:
	run.block_uses.fill(0)
	run.stage.conclude(0)
	assert_true(run.run_lost())
	return run.stage_state()

func _end(run: GameRun, state: Dictionary) -> void:
	title.show_game_over(state, 9.87e20, Prestige.new().book_run(run, false))

func test_the_heading_names_the_goal_that_was_missed() -> void:
	var run := _last_quarter([10, 11, 12], 10)
	_end(run, _lose(run))
	assert_eq(title.game_over_heading.text, "LAUFZIEL VERFEHLT")
	assert_eq(title.game_over_level.text, "LEVEL 43")
	assert_eq(title.game_over_quarters.text, "10 · 11 · 12 · 10")
	await _check("Laufziel")
	run = _last_quarter([10, 11, 12], 9)
	_end(run, _lose(run))
	assert_eq(title.game_over_heading.text, "VIERTEL 4 VERFEHLT")

func test_after_a_relief_the_last_quarter_only_owes_seven() -> void:
	var run := _last_quarter([10, 11, 12], 7, true)
	_end(run, _lose(run))
	assert_eq(title.game_over_heading.text, "LAUFZIEL VERFEHLT")
	assert_has(_texts(), "40 von 47")
	run = _last_quarter([10, 11, 12], 6, true)
	_end(run, _lose(run))
	assert_eq(title.game_over_heading.text, "VIERTEL 4 VERFEHLT")

func test_a_lost_quarter_stands_behind_the_won_ones() -> void:
	var run := GameRun.new_run()
	run.quarter_levels = [14] as Array[int]
	run.stages_won = 5
	run.stage_number = 6
	Drive.begin(run)
	run.stage.bars[Stage.CENTER]["runs"] = 18
	_end(run, _lose(run))
	assert_eq(title.game_over_heading.text, "VIERTEL 2 VERFEHLT")
	assert_eq(title.game_over_quarters.text, "14 · 4")

func test_a_won_run_is_celebrated_with_its_four_quarters() -> void:
	var run := _last_quarter([14, 12, 13], 11)
	assert_false(run.finish_stage().is_empty())
	assert_true(run.run_won())
	_end(run, run.stage_state(true))
	assert_eq(title.game_over_heading.text, "LAUF GESCHAFFT")
	assert_eq(title.game_over_level.text, "LEVEL 50")
	assert_eq(title.game_over_quarters.text, "14 · 12 · 13 · 11", "das letzte steht nur einmal da")
	assert_false(title.game_over_result.visible)
	assert_true(title.game_over_best.visible)
	for text: String in ["50 von 50", "Sieg mit Level 50"]:
		assert_has(_texts(), text)
	await _check("Sieg")

## Zwischen zwei Vierteln aufgegeben: das nächste hat noch nichts zu zeigen.
func test_an_unbegun_quarter_is_not_listed() -> void:
	var run := GameRun.new_run()
	Drive.skip_to(run, Stage.STAGES_PER_GOAL)
	Drive.win(run)
	for closing: bool in [false, true]:
		assert_eq(TitleView.quarters_text(run.stage_state(closing), {"quarters": run.quarter_levels}), "10")

func test_without_upgrades_the_list_is_gone() -> void:
	title.show_game_over(_lost(), 1234.0, _receipt({"ways": [CharmWay.JOKER_CRIT] as Array[String]}))
	var tall := title._receipt.custom_minimum_size.y
	title.show_game_over(_lost(), 1234.0, _receipt({"best": true}))
	assert_does_not_have(_texts(), TitleView.WAYS_WORD)
	assert_does_not_have(_texts(), "Hausjoker")
	assert_lt(title._receipt.custom_minimum_size.y, tall)
	assert_true(title.game_over_best.visible)
	assert_eq(title._receipt_lines[1]["value"].modulate, CasinoStyle.GOLD, "der neue Bestwert ist markiert")
	await _check("Ende ohne Ausbau")

## Jeder Satz des Katalogs steht ganz da, auch wenn mehr gekauft wurden, als Zeilen da sind.
func test_every_upgrade_fits_the_result() -> void:
	var all: Array[String] = []
	all.assign(CharmWay.CATALOG.keys())
	for i in range(0, all.size(), TitleView.MAX_WAY_LINES):
		title.show_game_over(_lost(), 9.87e20, _receipt({"level": 188, "best": true, "ways": all.slice(i, i + TitleView.MAX_WAY_LINES)}))
		await _check("Ausbauten ab %d" % i)
	assert_eq(TitleView.way_lines(all).size(), TitleView.MAX_WAY_LINES)
	assert_eq(TitleView.way_lines(all)[-1]["name"], "und %d weitere" % (all.size() - TitleView.MAX_WAY_LINES + 1))
	assert_eq(TitleView.way_lines(["fremd"]), [] as Array[Dictionary])

# --- Das Menü ---

func test_menu_give_up_and_wipe_never_mention_prestige() -> void:
	title.set_give_up(true, 0.0)
	title.set_resumable(true)
	for card: TitleView.Card in [TitleView.Card.MENU, TitleView.Card.GIVE_UP, TitleView.Card.SETTINGS, TitleView.Card.WIPE]:
		title.show_card(card)
		await _check("Karte %d" % card)
	assert_false(title.choices_button.visible)

func test_a_new_game_leads_over_the_card() -> void:
	var starts := [0]
	title.new_game_requested.connect(func() -> void: starts[0] += 1)
	title.show_game_over(_lost(), 0.0, _receipt())
	title.game_over_button.pressed.emit()
	assert_true(view.visible)
	view.start_button.pressed.emit()
	assert_eq(starts[0], 1)
