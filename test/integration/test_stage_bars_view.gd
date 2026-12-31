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

func _kinds(count: int, bonus := 0) -> Array[Dictionary]:
	var kinds := StageRewards.KIND_WEIGHTS.keys()
	var out: Array[Dictionary] = []
	for k in count:
		out.append({"kind": kinds[k % kinds.size()], "big": k == count - 1, "count": 2 if k == count - 1 else 1, "bonus": bonus})
	return out

func test_the_model_carries_state_and_preview() -> void:
	var run := _run()
	run.stage.set_kinds(_kinds(2, 1))
	run.stage.assign(1, 200.0)
	var state := run.stage_state()
	var m := StageBarsView.bar_model(state, 1, run.preview_assign(1, 250.0))
	assert_eq(m["mode"], StageBarsView.MODE_BAR)
	assert_eq(m["title"], "LEVEL 0 / 10")
	assert_eq(m["number"], "200 / 600")
	assert_eq(m["parts"], 2)
	assert_eq(m["gain"], 250.0)
	assert_eq(StageBarsView.bar_model(state, 1)["foot"][0], "", "die Mitte sagt ohne Hand nichts")
	for i in [Stage.AMOUNT, Stage.RARITY]:
		assert_eq(StageBarsView.bar_model(state, i)["parts"], 1, "die Seiten sind EIN Balken")
		assert_eq(StageBarsView.bar_model(state, i, run.preview_assign(i, 9000.0))["foot"][0], "", "die Seiten sagen nur per Schraffur, was die Hand bringt")
		assert_eq(StageBarsView.bar_model(state, i)["side"], "Level 0")
	assert_eq(StageBarsView.bar_model(state, Stage.AMOUNT)["growth"], "Kosten ×1,2")
	assert_eq(StageBarsView.bar_model(state, Stage.RARITY)["growth"], "Kosten ×1,5")
	assert_eq(StageBarsView.bar_model(state, Stage.CENTER)["growth"], "Kosten ×1,15")

## Der Wechsel des Viertels: der Faktor springt und blitzt, Preis und Füllung stehen still.
func test_the_price_stands_still_when_the_quarter_turns() -> void:
	var run := GameRun.new_run()
	Drive.skip_to(run, Stage.STAGES_PER_GOAL)
	Drive.begin(run, 600)
	Drive.fill_center(run, 12)
	Drive.assign(run, Stage.CENTER, 200.0)
	run.hand_open = false
	run.finish_stage()
	var view := _view()
	view.seat(run.stage_state(true), true)
	var before := view.model(1)
	assert_eq([before["title"], before["growth"]], ["LEVEL 12 / 10", "Kosten ×1,15"])
	var drawn := view._drawn[1]
	view.seat(run.stage_state())
	var after := view.model(1)
	assert_eq([after["title"], after["growth"]], ["LEVEL 0 / 10", "Kosten ×1,2"])
	assert_eq([after["number"], after["points"], after["parts"]], [before["number"], before["points"], before["parts"]])
	assert_false(view.filling())
	await wait_seconds(0.2)
	assert_eq(view._drawn[1], drawn)
	assert_gt(view._growth_flash, 0.0)
	await wait_seconds(StageBarsView.GROWTH_FLASH)
	assert_eq(view._growth_flash, 0.0)

## Jeder Schritt einer Buchung zählt im Viertel, nicht im Lauf.
func test_the_steps_of_a_later_quarter_count_from_its_base() -> void:
	var run := GameRun.new_run()
	Drive.skip_to(run, 4)
	run.quarter_levels.assign([14])
	Drive.begin(run, 600)
	run.stage.bars[1]["runs"] = 14
	var view := _view()
	view.seat(run.stage_state(), true)
	var receipt := Drive.assign(run, 1, 700.0)
	view.seat(run.stage_state())
	view.play_step(1, receipt["steps"][0]["view"], 0.0)
	assert_eq(view.model(1)["title"], "LEVEL 0 / 10")
	view.settle_hard()
	assert_eq(view.model(1)["title"], "LEVEL 1 / 10")

## Die Wanne liegt unter den Abschnitten und faßt je Platz einen liegenden Riegel oder ein Modul (Welt).
func test_the_well_holds_a_piece_below_every_section() -> void:
	var view := _view()
	var well := view.well_rect()
	assert_true(view.frames[1].encloses(well))
	assert_gte(well.size.y, 3.0 * PPW)
	assert_gt(well.position.y, view.section_rects(1, 1)[0].end.y)
	for parts in range(Stage.START_SECTIONS, Stage.MAX_SECTIONS + 1):
		var cells := view.well_cells(parts)
		assert_eq(cells.size(), parts)
		for k in parts:
			assert_true(well.grow(0.01).encloses(cells[k]))
			assert_gte(cells[k].size.x, 4.8 * PPW)
			assert_almost_eq(cells[k].get_center().x, view.section_rects(1, parts)[k].get_center().x, 0.01)

func test_the_well_closes_only_before_the_first_stage() -> void:
	var view := _view()
	assert_false(view.well_open(), "ohne Etappe")
	view.seat(GameRun.new_run().stage_state(), true)
	assert_false(view.well_open(), "im Eröffnungsladen")
	var run := GameRun.new_run()
	Drive.begin(run)
	view.seat(run.stage_state(), true)
	assert_true(view.well_open())
	Drive.win(run)
	view.seat(run.stage_state())
	assert_true(view.well_open(), "die Ware gehört zum bleibenden Balken")

func test_only_a_rule_marks_its_bar() -> void:
	var run := _run()
	Drive.rule(run, 1, [BarRule.NARROW])
	var preview := run.preview_assign(1, 0.0)
	preview.merge({"free": 120.0, "broken": [BarRule.NARROW], "hidden": 0, "facts": {"dice": 6}})
	var m := StageBarsView.bar_model(run.stage_state(), 1, preview)
	assert_true(m["mark"]["broken"])
	assert_true(m["bad"])
	assert_eq(StageBarsView.bar_model(run.stage_state(), 0)["mark"], {})

## Jede Regel paßt neben Titel und Zahl, auch mit liegender Hand.
func test_every_mark_stays_in_the_title_row() -> void:
	var view := _view()
	for id in BarRule.ids():
		var run := _run(240000)
		run.stage_number = 9
		Drive.rule(run, 1, [id])
		run.stage.bars[1]["runs"] = 29
		view.offer([])
		view.seat(run.stage_state(), true)
		for previews: Array in [[], _previews(run, 123456.0)]:
			view.offer(previews)
			var place := view.mark_rect()
			assert_true(view.frames[1].encloses(place), id)
			assert_false(place.intersects(view.section_rects(1, 1)[0]), id)
			assert_eq(view.part_at(place.get_center()), Vector2i(1, StageText.PART_RULE), id)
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
	Drive.assign(run, 1, 700.0)
	view.seat(run.stage_state())
	assert_true(view.passing(1))
	assert_eq(view.model(1)["title"], "LEVEL 0 / 10")
	await wait_seconds(StageBarsView.FILL_TIME + 0.1)
	assert_true(view.passing(1), "voll bleibt er kurz stehen")
	assert_almost_eq(view._drawn[1], 600.0, 0.5)
	await wait_seconds(StageBarsView.FULL_HOLD + StageBarsView.FILL_TIME + 0.2)
	assert_false(view.passing(1))
	assert_eq(view.model(1)["title"], "LEVEL 1 / 10")
	assert_almost_eq(view._drawn[1], 100.0, 0.01, "was überlief, steht im neuen")

## Viele Level ohne einzelne Schritte: der alte füllt sich, dann steht der Endstand.
func test_many_levels_at_once_end_at_the_booked_state() -> void:
	var run := _run()
	var view := _view()
	view.seat(run.stage_state(), true)
	Drive.assign(run, 1, 1.0e300)
	view.seat(run.stage_state())
	assert_true(view.passing(1))
	view.settle_hard()
	assert_eq(view.shown_bar(1)["runs"], run.stage.level())
	assert_eq(view._drawn[1], float(run.stage.bars[1]["points"]))
	await wait_frames(2)

func test_a_new_stage_goes_on_with_the_same_bars() -> void:
	var run := _run()
	var view := _view()
	Drive.assign(run, 1, 300.0)
	view.seat(run.stage_state(), true)
	run.finish_stage()
	Drive.begin(run)
	Drive.assign(run, 1, 100.0)
	view.seat(run.stage_state())
	assert_true(view.filling(), "sie füllt weiter, statt neu zu stehen")
	assert_eq(view._drawn[1], 300.0)
	view.seat(_run().stage_state())
	assert_true(view.filling())
	Drive.fill(run, 1)
	view.seat(run.stage_state(), true)
	view.seat(_run().stage_state())
	assert_false(view.filling(), "ein neuer Lauf steht sofort")

## Die Zeremonie: je Durchgang ein Schritt, jeder weitere beginnt leer; der letzte bleibt bis settle_hard.
func test_the_steps_show_every_level() -> void:
	var run := _run()
	var view := _view()
	view.seat(run.stage_state(), true)
	var receipt := Drive.assign(run, 1, 600.0 + Stage.cost_of(1, 1) + 50.0)
	view.seat(run.stage_state())
	view.play_step(1, receipt["steps"][0]["view"], 0.2)
	assert_eq(view.well_state()["bars"][1]["runs"], 0)
	assert_eq(view.well_state()["number"], 1)
	await wait_seconds(0.3)
	assert_almost_eq(view._drawn[1], 600.0, 0.01)
	view.play_step(1, receipt["steps"][1]["view"], 0.2)
	assert_eq(view._drawn[1], 0.0, "der nächste beginnt leer")
	assert_eq(view.model(1)["title"], "LEVEL 1 / 10")
	view.seat(run.stage_state())
	await wait_seconds(StageBarsView.FILL_TIME + StageBarsView.FULL_HOLD + 0.2)
	assert_true(view.passing(1), "er wartet auf den nächsten Schritt")
	view.play_step(1, receipt["steps"][2]["view"], 0.0)
	assert_eq(view._drawn[1], 50.0)
	view.settle_hard()
	assert_false(view.passing(1))
	assert_eq(view.shown_bar(1)["runs"], 2)
	assert_eq(view._drawn[1], 50.0)

## Solange die Beute reist, bleibt der volle Durchgang samt Wanne stehen; settle_hard gibt ihn frei.
func test_a_held_bar_stays_full_until_its_loot_is_shown() -> void:
	var run := _run()
	var view := _view()
	view.seat(run.stage_state(), true)
	view.hold_full = true
	Drive.fill(run, Stage.CENTER)
	view.seat(run.stage_state())
	await wait_seconds(StageBarsView.FILL_TIME + StageBarsView.FULL_HOLD + 0.2)
	assert_true(view.passing(Stage.CENTER))
	assert_eq(int(view.well_state()["bars"][Stage.CENTER]["runs"]), 0, "die Wanne zeigt den alten Durchgang")
	view.settle_hard()
	assert_false(view.hold_full)
	assert_eq(int(view.well_state()["bars"][Stage.CENTER]["runs"]), 1)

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

func test_the_pointer_finds_section_and_well() -> void:
	var view := _view()
	assert_eq(view.part_at(view.frames[0].get_center()), StageBarsView.NOTHING, "ohne Etappe nichts")
	view.seat(_run().stage_state(), true)
	for k in 2:
		assert_eq(view.part_at(_at(view, 1, (k + 0.5) / 2.0, StageBarsView.CENTER_BAR_Y + 10.0)), Vector2i(1, k))
		assert_eq(view.part_at(view.well_cells(2)[k].get_center()), Vector2i(1, k), "der Platz in der Wanne")
	assert_eq(view.part_at(_at(view, 0, 0.9, StageBarsView.BAR_Y + 10.0)), Vector2i(0, 0))
	assert_eq(view.part_at(view.frames[1].position + Vector2(3, 3)), StageBarsView.NOTHING)
