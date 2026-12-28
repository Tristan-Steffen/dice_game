extends GutTest
## Die drei Balken über der Grube: Grundriß, Modell, Vorschau, Klick und Füllung.

const Drive := preload("res://test/stage_drive.gd")
const PIT := Rect2(1861, 1351, 952, 459)
const PPW := 37.5

func _view() -> StageBarsView:
	var view: StageBarsView = add_child_autofree(StageBarsView.new())
	view.place(StageBarsView.layout(PIT, 1068.0, PPW))
	return view

func _run(goal := 600) -> GameRun:
	var run := GameRun.new_run()
	Drive.begin(run, goal)
	return run

func _previews(run: GameRun, points := 100.0) -> Array:
	var out := []
	for i in Stage.BAR_COUNT:
		out.append(run.preview_assign(i, points))
	return out

func _at(view: StageBarsView, i: int, share: float, y: float) -> Vector2:
	var frame := view.frames[i]
	var u := frame.size.y / StageBarsView.DRAW_HIGH
	var bar := view.section_rects(i, 1)[0]
	return Vector2(bar.position.x + share * bar.size.x, frame.position.y + y * u)

func test_three_frames_in_one_row_above_the_pit() -> void:
	var frames := StageBarsView.layout(PIT, 1068.0, PPW)
	assert_eq(frames.size(), 3)
	for i in 3:
		assert_eq(frames[i].position.y, frames[0].position.y)
		assert_eq(frames[i].size.y, frames[0].size.y)
		assert_lt(frames[i].end.y, PIT.position.y)
	assert_lt(frames[0].end.x, frames[1].position.x)
	assert_lt(frames[1].end.x, frames[2].position.x)
	assert_almost_eq(frames[1].get_center().x, PIT.get_center().x, 0.01)
	assert_almost_eq(frames[0].size.x, frames[2].size.x, 0.01, "die Flanken spiegeln sich")

func _kinds(count: int) -> Array[Dictionary]:
	var kinds := StageRewards.KIND_WEIGHTS.keys()
	var out: Array[Dictionary] = []
	for k in count:
		out.append({"kind": kinds[k % kinds.size()], "big": k == count - 1, "count": 2 if k == count - 1 else 1})
	return out

func test_the_model_carries_state_and_preview() -> void:
	var run := _run()
	run.stage.set_kinds(_kinds(3))
	run.stage.assign(1, 200.0)
	var state := run.stage_state()
	var m := StageBarsView.bar_model(state, 1, run.preview_assign(1, 250.0))
	assert_eq(m["mode"], StageBarsView.MODE_BAR)
	assert_eq(m["title"], "ZIEL 1×")
	assert_eq(m["number"], "200 / 600")
	assert_eq(m["parts"], 3)
	assert_eq(m["gain"], 250.0)
	assert_eq(StageBarsView.bar_model(state, 1)["foot"][0], "", "die Mitte sagt ohne Hand nichts")
	for i in [Stage.AMOUNT, Stage.RARITY]:
		assert_eq(StageBarsView.bar_model(state, i)["parts"], 1, "die Seiten sind EIN Balken")
		assert_string_contains(StageBarsView.bar_model(state, i)["foot"][0], "Voll: ")

## Die Wanne liegt unter den Abschnitten und faßt je Platz einen liegenden Riegel oder ein Modul (Welt).
func test_the_well_holds_a_piece_below_every_section() -> void:
	var view := _view()
	var well := view.well_rect()
	assert_true(view.frames[1].encloses(well))
	assert_gte(well.size.y, 3.0 * PPW)
	assert_gt(well.position.y, view.section_rects(1, 1)[0].end.y)
	for parts in range(3, Stage.MAX_SECTIONS + 1):
		var cells := view.well_cells(parts)
		assert_eq(cells.size(), parts)
		for k in parts:
			assert_true(well.grow(0.01).encloses(cells[k]))
			assert_gte(cells[k].size.x, 4.8 * PPW)
			assert_almost_eq(cells[k].get_center().x, view.section_center(1, k, parts).x, 0.01)

func test_the_well_is_open_only_while_sections_show() -> void:
	var view := _view()
	assert_false(view.well_open(), "ohne Etappe")
	view.seat(GameRun.new_run().stage_state(), true)
	assert_false(view.well_open(), "im Laden")
	var run := GameRun.new_run()
	Drive.begin(run, 600, false)
	view.seat(run.stage_state(), true)
	assert_true(view.well_open())
	Drive.fill(run, Stage.CENTER)
	view.seat(run.stage_state())
	assert_true(view.passing(1) and view.well_open(), "der volle Durchgang steht noch")
	view.settle_hard()
	assert_false(view.well_open(), "bei der Regelwahl")

func test_the_preview_ends_with_the_run() -> void:
	var run := _run()
	assert_eq(StageBarsView.bar_model(run.stage_state(), 1, run.preview_assign(1, 5000.0))["gain"], 600.0)

func test_the_center_carries_its_rules_in_the_next_run() -> void:
	var run := _run()
	Drive.fill_center(run)
	Drive.rule(run, 1, [BarRule.NARROW])
	var m := StageBarsView.bar_model(run.stage_state(), 1)
	assert_eq(m["mode"], StageBarsView.MODE_BAR)
	assert_eq(m["title"], "GESICHERT")
	assert_eq(m["parts"], 4, "ein Abschnitt mehr")
	assert_eq(m["marks"].size(), 1)

func test_broken_rules_turn_their_mark_red() -> void:
	var run := _run()
	Drive.rule(run, 0, [BarRule.NARROW, BarRule.FLAT])
	var preview := run.preview_assign(0, 0.0)
	preview.merge({"free": 120.0, "broken": [BarRule.NARROW], "hidden": 0, "facts": {"dice": 6}})
	var m := StageBarsView.bar_model(run.stage_state(), 0, preview)
	assert_true(m["marks"][0]["broken"])
	assert_false(m["marks"][1]["broken"])
	assert_true(m["bad"])

func test_many_marks_stay_on_their_bar() -> void:
	var ids := [BarRule.STANDARD_PROTOCOL, BarRule.NARROW, BarRule.TILTED_FLOOR, BarRule.SWIFT, BarRule.ROTATION]
	for i in Stage.BAR_COUNT:
		var view := _view()
		var run := _run()
		Drive.rule(run, i, ids)
		view.seat(run.stage_state(), true)
		var places := view.mark_rects(i)
		assert_eq(places.size(), 5)
		for k in places.size():
			assert_true(view.frames[i].encloses(places[k]), "Marke %d" % k)
			assert_false(places[k].intersects(view.well_rect()))
			assert_false(places[k].intersects(view.section_rects(i, 1)[0]))
			assert_eq(view.part_at(places[k].get_center()), Vector2i(i, StageText.PART_RULE + k))
			if k > 0:
				assert_gt(places[k].position.x, places[k - 1].end.x)
		await wait_frames(2)

func test_only_offered_bars_react() -> void:
	var run := _run()
	var view := _view()
	var chosen: Array[int] = []
	view.bar_chosen.connect(func(i: int) -> void: chosen.append(i))
	view.seat(run.stage_state(), true)
	assert_eq(view.hit_at(view.frames[1].get_center()), -1, "ohne Angebot nimmt er nichts")
	var previews := _previews(run)
	previews[0] = {}
	view.offer(previews)
	assert_false(view.click_at(view.frames[0].get_center()))
	assert_true(view.click_at(view.frames[2].get_center()))
	assert_eq(chosen, [2] as Array[int])
	view.set_hovered(0)
	assert_eq(view.hovered(), -1)
	view.set_hovered(1)
	assert_eq(view.hovered(), 1)
	view.offer([])
	assert_eq(view.hovered(), -1, "ohne Angebot kein Zeigen")

## Endzustand zuerst: das Modell steht sofort, nur die Füllung läuft nach und springt mit settle_hard.
func test_the_fill_runs_after_the_state() -> void:
	var run := _run()
	var view := _view()
	view.seat(run.stage_state(), true)
	Drive.assign(run, 1, 300.0)
	view.seat(run.stage_state())
	assert_eq(view.model(1)["number"], "300 / 600")
	assert_true(view.filling())
	assert_lt(view._drawn[1], 300.0)
	view.settle_hard()
	assert_false(view.filling())
	assert_eq(view._drawn[1], 300.0)

func test_a_full_run_fills_up_before_the_fresh_bar_stands() -> void:
	var run := _run()
	var view := _view()
	view.seat(run.stage_state(), true)
	Drive.assign(run, 1, 600.0)
	view.seat(run.stage_state())
	assert_eq(view.model(1)["parts"], 4, "der Stand gilt sofort")
	assert_true(view.passing(1))
	await wait_seconds(StageBarsView.FILL_TIME + 0.1)
	assert_true(view.passing(1), "voll bleibt er kurz stehen")
	assert_almost_eq(view._drawn[1], 600.0, 0.5)
	await wait_seconds(StageBarsView.FULL_HOLD + 0.1)
	assert_false(view.passing(1))
	assert_eq(view._drawn[1], 0.0)

func test_the_rule_choice_lies_on_the_bar() -> void:
	for i in [Stage.AMOUNT, Stage.CENTER]:
		var run := GameRun.new_run()
		Drive.begin(run, 600, false)
		var view := _view()
		Drive.fill(run, i)
		view.seat(run.stage_state(), true)
		var m := view.model(i)
		assert_eq(m["mode"], StageBarsView.MODE_CHOICE)
		assert_eq(m["number"], StageText.FULL_WORD)
		assert_eq(m["options"].size(), 2)
		var got: Array[Vector2i] = []
		view.rule_chosen.connect(func(bar: int, k: int) -> void: got.append(Vector2i(bar, k)))
		for k in 2:
			var at := view.option_rects(i)[k].get_center()
			assert_true(view.frames[i].encloses(view.option_rects(i)[k]))
			assert_eq(view.option_at(at), Vector2i(i, k))
			assert_true(view.click_at(at))
		assert_eq(got, [Vector2i(i, 0), Vector2i(i, 1)] as Array[Vector2i])
		assert_eq(view.option_at(view.frames[Stage.RARITY].get_center()), StageBarsView.NOTHING)
		await wait_frames(2)

## Solange die Beute reist, bleibt der volle Durchgang samt Wanne stehen; settle_hard gibt ihn frei.
func test_a_held_bar_stays_full_until_its_loot_is_shown() -> void:
	var run := _run()
	var view := _view()
	view.seat(run.stage_state(), true)
	var parts := int(view.well_state()["bars"][Stage.CENTER]["sections"])
	view.hold_full = true
	Drive.assign(run, Stage.CENTER, 600.0)
	view.seat(run.stage_state())
	await wait_seconds(StageBarsView.FILL_TIME + StageBarsView.FULL_HOLD + 0.2)
	assert_true(view.passing(Stage.CENTER))
	assert_true(view.well_open())
	assert_eq(int(view.well_state()["bars"][Stage.CENTER]["sections"]), parts, "die Wanne zeigt den alten Durchgang")
	view.settle_hard()
	assert_false(view.passing(Stage.CENTER))
	assert_false(view.hold_full)
	assert_eq(int(view.well_state()["bars"][Stage.CENTER]["sections"]), parts + 1)

## Der harte Weg mitten im Übergang: der neue Durchgang steht da, ohne nachzulaufen.
func test_hard_cleanup_ends_a_passing_run() -> void:
	var run := _run()
	var view := _view()
	view.seat(run.stage_state(), true)
	Drive.fill(run, Stage.CENTER)
	view.seat(run.stage_state())
	assert_true(view.passing(1))
	view.settle_hard()
	assert_false(view.passing(1))
	assert_eq(view._drawn[1], 0.0)

func test_an_empty_state_draws_dark_frames() -> void:
	var view := _view()
	view.seat({}, true)
	for i in 3:
		assert_eq(view.model(i)["mode"], StageBarsView.MODE_OFF)
	await wait_frames(2)
	assert_eq(view.bar_count(), 0)

## Die Gruben-Karte trägt eine Überschrift statt der Zahl; das Zählen räumt sie ab.
func test_a_headline_replaces_the_number_until_counting() -> void:
	var total := PitTotalView.new()
	add_child_autofree(total)
	total.seat(0.0, "Zwei Hände bleiben.", StageText.TONE_ASK, "BEENDEN?")
	assert_eq(total.number_text(), "BEENDEN?")
	total.set_value(120.0)
	assert_eq(total.number_text(), StageText.pit_number(120.0))

func test_the_pointer_finds_section_well_and_mark() -> void:
	var view := _view()
	assert_eq(view.part_at(view.frames[0].get_center()), StageBarsView.NOTHING, "ohne Etappe nichts")
	var run := _run()
	Drive.rule(run, 0, [BarRule.FLAT])
	view.seat(run.stage_state(), true)
	for k in 3:
		assert_eq(view.part_at(_at(view, 1, (k + 0.5) / 3.0, StageBarsView.CENTER_BAR_Y + 10.0)), Vector2i(1, k))
		assert_eq(view.part_at(view.well_cells(3)[k].get_center()), Vector2i(1, k), "der Platz in der Wanne")
	assert_eq(view.part_at(_at(view, 0, 0.9, StageBarsView.BAR_Y + 10.0)), Vector2i(0, 0))
	assert_eq(view.part_at(_at(view, 0, 0.5, StageBarsView.MARK_Y + 20.0)), Vector2i(0, StageText.PART_RULE))
	assert_eq(view.part_at(view.frames[1].position + Vector2(3, 3)), StageBarsView.NOTHING)
