extends GutTest
## Die drei Balken über der Grube: Grundriß, Modell, Vorschau, Klick und Füllung.

const Drive := preload("res://test/stage_drive.gd")
const PIT := Rect2(1861, 1351, 952, 459)
const PPW := 37.5

func _view() -> StageBarsView:
	var view: StageBarsView = add_child_autofree(StageBarsView.new())
	view.place(StageBarsView.layout(PIT, 1068.0, PPW)["frames"])
	return view

func _run(goal := 600) -> GameRun:
	var run := GameRun.new_run()
	Drive.begin(run, goal)
	return run

func _previews(run: GameRun) -> Array:
	var out := []
	for i in Stage.BAR_COUNT:
		out.append(run.preview_assign(i))
	return out

func test_three_frames_in_one_row_above_the_pit() -> void:
	var plan := StageBarsView.layout(PIT, 1068.0, PPW)
	var frames: Array = plan["frames"]
	assert_eq(frames.size(), 3)
	for i in 3:
		assert_eq(frames[i].position.y, frames[0].position.y)
		assert_eq(frames[i].size.y, frames[0].size.y)
		assert_lt(frames[i].end.y, PIT.position.y)
	assert_lt(frames[0].end.x, frames[1].position.x)
	assert_lt(frames[1].end.x, frames[2].position.x)
	assert_almost_eq(frames[1].get_center().x, PIT.get_center().x, 0.01)
	assert_almost_eq(frames[0].size.x, frames[2].size.x, 0.01, "die Flanken spiegeln sich")
	var bar := StageBarsView.BAR_WIDE * PPW * 0.5
	assert_lt((plan["base"] as Vector2).x, PIT.get_center().x - bar, "BASIS links neben dem Balken")
	assert_gt((plan["mult"] as Vector2).x, PIT.get_center().x + bar)

func test_the_bar_model_marks_paid_and_reached_sections() -> void:
	var run := _run()
	run.pending_points = 200.0
	run.assign_points(0)
	run.pending_points = 250.0
	var m := StageBarsView.bar_model(run.stage_state(), 0, run.preview_assign(0))
	assert_eq(m["mode"], StageBarsView.MODE_BAR)
	assert_eq(m["number"], "200 / 600")
	assert_true(m["labels"][0]["paid"])
	assert_true(m["labels"][1]["reached"])
	assert_false(m["labels"][2]["reached"])
	assert_eq(m["gain"], 250.0)

func test_the_fight_shows_one_bar_per_called_boss() -> void:
	var run := _run()
	Drive.fight(run, 2)
	var state := run.stage_state()
	assert_eq(StageBarsView.mode_of(state, 0), StageBarsView.MODE_FIGHT)
	assert_eq(StageBarsView.mode_of(state, 2), StageBarsView.MODE_OFF, "ohne Ruf bleibt er dunkel")
	run.stage.assign(0, 600.0)
	var m := StageBarsView.bar_model(run.stage_state(), 0)
	assert_true(m["beaten"])
	assert_eq(m["number"], StageText.BEATEN_WORD)

func test_each_boss_values_the_hand_for_itself() -> void:
	var run := _run()
	Drive.fight(run, 2)
	run.pending_points = 100.0
	var view := _view()
	view.seat(run.stage_state(), true)
	view.offer([run.preview_assign(0, 100.0), run.preview_assign(1, 40.0), {}])
	assert_eq(view.model(0)["gain"], 100.0)
	assert_eq(view.model(1)["gain"], 40.0)

func test_an_assignment_that_loses_the_run_is_flagged() -> void:
	var run := _run()
	Drive.fill(run, 0)
	run.stage.bars[0]["boss"]["clause"] = DealClause.ALL_IN
	run.call_bosses()
	run.pending_points = 10.0
	assert_true(StageBarsView.bar_model(run.stage_state(), 0, run.preview_assign(0))["loses"])

func test_only_offered_bars_react() -> void:
	var run := _run()
	Drive.fill(run, 0)
	run.pending_points = 100.0
	var view := _view()
	var chosen: Array[int] = []
	view.bar_chosen.connect(func(i: int) -> void: chosen.append(i))
	view.seat(run.stage_state(), true)
	assert_eq(view.hit_at(view.frames[1].get_center()), -1, "ohne Angebot nimmt er nichts")
	view.offer(_previews(run))
	assert_eq(view.hit_at(view.frames[0].get_center()), -1, "der volle Balken nimmt nichts mehr")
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
	run.pending_points = 300.0
	run.assign_points(1)
	view.seat(run.stage_state())
	assert_eq(view.model(1)["number"], "300 / 600")
	assert_true(view.filling())
	assert_lt(view._drawn[1], 300.0)
	view.settle_hard()
	assert_false(view.filling())
	assert_eq(view._drawn[1], 300.0)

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
	total.seat(0.0, "Trotzdem rufen?", StageText.TONE_DANGER, "BOSS RUFEN?")
	assert_eq(total.number_text(), "BOSS RUFEN?")
	total.set_value(120.0)
	assert_eq(total.number_text(), StageText.pit_number(120.0))

func test_the_pointer_finds_section_and_boss() -> void:
	var view := _view()
	assert_eq(view.part_at(view.frames[0].get_center()), Vector2i(-1, -1), "ohne Etappe nichts")
	var run := _run()
	view.seat(run.stage_state(), true)
	var frame := view.frames[1]
	var high := StageBarsView.BAR_Y + 10.0
	var u := frame.size.y / StageBarsView.DRAW_HIGH
	var third := StageBarsView.BAR_WIDE / StageBarsView.FRAME_HIGH * frame.size.y / 3.0
	for k in 3:
		assert_eq(view.part_at(Vector2(frame.get_center().x + (k - 1) * third, frame.position.y + high * u)), Vector2i(1, k))
	assert_eq(view.part_at(Vector2(frame.get_center().x, frame.end.y - 4.0)), Vector2i(1, Stage.SECTIONS))
	assert_eq(view.part_at(frame.position + Vector2(3, 3)), Vector2i(-1, -1))
	Drive.fight(run)
	view.seat(run.stage_state(), true)
	assert_eq(view.part_at(view.frames[0].get_center()), Vector2i(0, Stage.SECTIONS))
	assert_eq(view.part_at(view.frames[2].get_center()), Vector2i(-1, -1), "ohne Boss dunkel")
