extends GutTest
## Ohne Prestige.ENABLED: die Karte NEUER LAUF, das Ergebnis am Ende und das Menü; kein Wort von Prestige, Punkten oder Wahlen.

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
	return StageFixture.state(6, 20 * 16, {"phase": "lost", "lost_reason": "boss"})

func _receipt(more := {}) -> Dictionary:
	var out := {"bits": 325, "step": 1, "best": false, "step_best": 410, "step_won": false, "given_up": false, "won": false,
		"bosses": 1, "ways": [] as Array[String], "total": 0.0, "choices": 0}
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
	assert_eq(range(3).map(func(i: int) -> String: return view._tile_parts[i]["bosses"].text), ["16–64", "20–68", "24–72"])
	assert_eq(range(3).map(func(i: int) -> bool: return view.tiles[i].disabled), [false, true, true])
	assert_eq(view._tile_parts[0]["best"].text, "noch kein Lauf")
	assert_eq(view._tile_parts[1]["best"].text, "erst Sieg\nauf Stufe 1")
	_show(_prestige(2, 2))
	assert_eq(view._tile_parts[1]["word"].text, "STUFE 3", "die gewählte steht in der Mitte")
	assert_eq(view._tile_parts[0]["best"].text, "beste 13 Bits")
	assert_eq(range(3).map(func(i: int) -> bool: return view.tiles[i].disabled), [false, false, true])

## Ein Sieg steht vor jeder Niederlage, auch vor einer mit mehr Bits.
func test_a_won_record_says_so() -> void:
	var prestige := _prestige(1)
	prestige.best[0] = 61
	prestige.wins[0] = 52
	_show(prestige)
	assert_eq(view._tile_parts[0]["best"].text, "Sieg mit 52 Bits")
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
	var stack: Array[Rect2] = [plan["title"], plan["step_head"], plan["tiles"][0], plan["set_head"]]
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
	assert_string_contains(view.hint_label.text, "%d Lampen länger" % Stage.BOSS_PER_STEP)
	_show(_prestige(), true)
	assert_eq(view.hint_label.text, PrestigeView.UNSAVED_PLAIN)
	await _check("ungespeichert")

# --- Das Ergebnis ---

func test_the_end_shows_bits_bosses_record_and_upgrades() -> void:
	title.show_game_over(_lost(), 1234.0, _receipt({"ways": [CharmWay.JOKER_CRIT, CharmWay.TROUT_TRIGGER] as Array[String]}))
	assert_eq(title.game_over_heading.text, StageText.LOST_WORD)
	assert_eq(title.game_over_bits.text, "325 BITS")
	assert_eq(title.game_over_result.text, "Der Boss steht noch: 20 von 32 Lampen.")
	assert_eq(title.game_over_round.text, "Etappe 6 · beste Hand 1.234")
	assert_false(title.game_over_best.visible)
	var texts := _texts()
	for text: String in [TitleView.BOSSES_WORD, "1 von 4", "Bestwert auf Stufe 2", "410 Bits", TitleView.WAYS_WORD, "Hausjoker", "Krit ×2",
			CharmWay.short(CharmWay.TROUT_TRIGGER)]:
		assert_has(texts, text)
	assert_eq(title.game_over_button.text, "Neues Spiel")
	await _check("Ende")

func test_a_won_run_is_celebrated() -> void:
	title.show_game_over(StageFixture.won(), 9.87e20, _receipt({"bits": 1234, "won": true, "bosses": 4, "best": true, "step_best": 1234, "step_won": true}))
	assert_eq(title.game_over_heading.text, TitleView.WON_HEADING)
	assert_eq(title.game_over_bits.text, "1.234 BITS")
	assert_false(title.game_over_result.visible)
	assert_true(title.game_over_best.visible)
	for text: String in ["4 von 4", "Sieg mit 1.234 Bits"]:
		assert_has(_texts(), text)
	await _check("Sieg")

func test_a_given_up_run_reproaches_nothing() -> void:
	title.show_game_over(StageFixture.early(), 50.0, _receipt({"given_up": true}))
	assert_eq(title.game_over_heading.text, TitleView.GIVEN_UP_HEADING)
	assert_false(title.game_over_result.visible)
	await _check("aufgegeben")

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
		title.show_game_over(_lost(), 9.87e20, _receipt({"bits": 1888, "step_best": 1888, "best": true, "ways": all.slice(i, i + TitleView.MAX_WAY_LINES)}))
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
