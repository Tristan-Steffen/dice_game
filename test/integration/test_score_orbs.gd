extends GutTest
## Tests der Orb-Zustandswechsel im TableScreen: Zähler-Orbs vs. Gesamt-Orb,
## Wertsetzung und Ziel-Blitz, Reset auf Ruhe. Baut einen echten TableScreen.

func _screen() -> TableScreen:
	var ts: TableScreen = add_child_autofree(TableScreen.new())
	ts.configure_pit_score(Vector2(600, 600), Vector2(1800, 600), Vector2(400, 400))
	return ts

func test_update_pit_score_shows_side_orbs_and_hides_total() -> void:
	var ts := _screen()
	ts.pit_total.visible = true
	ts.update_pit_score(120, 6)
	assert_true(ts.base_counter.visible, "Basis-Orb sichtbar")
	assert_true(ts.mult_counter.visible, "Mult-Orb sichtbar")
	assert_false(ts.pit_total.visible, "Gesamt-Orb ausgeblendet")
	assert_eq(ts.base_counter.value, 120)
	assert_eq(ts.mult_counter.value, 6)

func test_update_pit_total_sets_value() -> void:
	var ts := _screen()
	watch_signals(ts)
	ts.update_pit_total(900)
	assert_eq(ts.pit_total.value, 900.0)
	assert_signal_emitted(ts, "pit_total_raised")

func test_reset_collapses_to_dormant_side_orbs() -> void:
	var ts := _screen()
	ts.update_pit_score(120, 6)
	ts.reset_pit_score()
	assert_false(ts.pit_total.visible, "Gesamt-Orb weg")
	assert_true(ts.base_counter.visible)
	assert_true(ts.mult_counter.visible)
	assert_eq(ts.base_counter.value, 0, "Basis auf 0")
	assert_eq(ts.mult_counter.value, 0, "Mult auf 0")

## Eine Zählung mit einem Krit ×3: Basis 10, Mult 2 -> 6.
func _count_plan() -> Dictionary:
	var steps: Array[Dictionary] = []
	for x: float in [1.0, 3.0]:
		steps.append({"kind": CountPlan.DIE, "src": {}, "slot": 0, "crit": x, "base_after": 10.0, "mult_after": 2.0 * x,
			"who": "Würfel · Glas", "before": [], "after": []})
	return CountPlan.lay(steps, 60.0, 500.0)

func test_the_count_takes_the_place_of_the_corner_counters() -> void:
	var ts := _table()
	ts.show_count(_count_plan(), 0.0)
	assert_true(ts.count_view.visible)
	assert_false(ts.base_counter.is_visible_in_tree())

func test_the_total_slams_where_it_was_counted() -> void:
	var ts := _table()
	watch_signals(ts)
	var plan := _count_plan()
	ts.show_count(plan, plan["end"])
	ts.slam_total(60.0, false)
	assert_true(ts.pit_total.visible)
	assert_eq(ts.pit_total.value, 60.0)
	assert_almost_eq(ts.pit_total.center(), CountView.field_center(WELL), Vector2.ONE)
	assert_true(ts.count_view.formula_shown)
	assert_signal_emitted(ts, "pit_total_slammed")
	ts.update_pit_total(120.0)
	assert_false(ts.count_view.formula_shown, "ein Nach-Schritt macht die Rechnung ungültig")

func test_a_mark_answers_the_pointer_only_after_the_total() -> void:
	var ts := _table()
	var plan := _count_plan()
	ts.show_count(plan, plan["end"])
	var at := ts.count_view.mark_px(0)
	assert_true(WELL.has_point(at), "die Marke liegt in der Grube")
	assert_eq(ts.count_view.mark_at(at), 0)
	assert_eq(ts.count_view.mark_at(WELL.position), -1)
	var said := CountView.readout(plan["marks"][0])
	assert_eq([said["who"], said["factor"], said["before"], said["after"]], ["Würfel · Glas", "×3", "2", "6"])
	ts.show_count(plan, float(plan["end"]) - 0.1)
	assert_eq(ts.count_view.mark_at(at), -1)

func test_reset_clears_the_count() -> void:
	var ts := _table()
	ts.show_count(_count_plan(), 1.0)
	ts.reset_pit_score()
	assert_false(ts.count_view.running())
	assert_false(ts.count_view.visible)

## Das Licht der Zählung endet auf seiner Platte und läuft nur achsenparallel.
func test_the_light_runs_into_the_plates() -> void:
	var ts := _table()
	for source in ["pit", "charm", "combos"]:
		for target in ["base", "mult"]:
			var to := ts.count_view.anchor(target)
			var path := ts.score_route(Vector2(2300, 1500), source, target, to)
			assert_almost_eq(path[path.size() - 1], to, Vector2.ONE)
			for k in path.size() - 1:
				var d := path[k + 1] - path[k]
				assert_true(is_zero_approx(d.x) or is_zero_approx(d.y), "%s, Stück %d" % [source, k])

## Die Gesamtzahl steht mit ihrer Frage auf dem Grubenboden; ohne Karte ist sie fort.
func test_the_total_asks_on_the_pit_floor() -> void:
	var ts := _screen()
	ts.ask_pit_total({"question": StageText.ASK_BAR, "tone": StageText.TONE_ASK}, 270.0)
	assert_true(ts.pit_total.visible)
	assert_eq(ts.pit_total.number_text(), "270 PUNKTE")
	assert_eq(ts.pit_total.question, StageText.ASK_BAR)
	ts.ask_pit_total({}, 0.0)
	assert_false(ts.pit_total.visible)

## Der Schacht um das Fenster der Grube.
const WELL := Rect2(1776, 1286, 1128, 588)

func _table() -> TableScreen:
	var ts: TableScreen = add_child_autofree(TableScreen.new())
	ts._z_span = TableScreen.RESOLUTION.x / TableScreen.COMBO_NOMINAL_PPW  # das Maß des echten Tisches
	var pit := Rect2(Vector2(1840, 1350), Vector2(1000, 460))
	ts.place_stage_bars(pit, 1068.0)
	ts.place_combo_cluster(Vector2(700, 1500))
	ts.place_hub(Vector2(2340, 2436), Vector2(1068, 1252), true)
	ts.place_pit_window(pit, 0.0, true)
	ts.place_pit_counters(WELL)
	ts.link_score_strips()
	return ts

## Die Zähler stehen in den oberen Ecken der Grube, und jedes Licht endet auf ihrer Zahl.
func test_the_light_runs_into_the_pit_corners() -> void:
	var ts := _table()
	for source in ["pit", "charm", "combos"]:
		for target in ["base", "mult"]:
			var counter := ts.base_counter if target == "base" else ts.mult_counter
			assert_true(WELL.encloses(Rect2(counter.position, counter.size)))
			var path := ts.score_route(Vector2(2300, 1500), source, target)
			var end := path[path.size() - 1]
			assert_almost_eq(end, counter.position + counter.value_anchor(), Vector2.ONE)
			assert_lt(end.y, WELL.position.y + WELL.size.y * 0.15, "auf dem oberen Rahmen")
			assert_eq(end.x < WELL.get_center().x, target == "base")
			for k in path.size() - 1:
				var d := path[k + 1] - path[k]
				assert_true(is_zero_approx(d.x) or is_zero_approx(d.y), "%s, Stück %d" % [source, k])

## Auch riesige Zahlen bleiben in ihrem Feld, bündig zur Ecke, und lassen den Lampen Platz.
func test_huge_counters_stay_in_their_corner() -> void:
	var ts := _table()
	ts.update_pit_score(123456789.0, 98765432.0)
	for counter: PitScoreView in [ts.base_counter, ts.mult_counter]:
		var wide := counter._wide(counter.number_text(), counter.fitted_px())
		assert_lte(wide, counter.size.x + 1.0)
		assert_almost_eq(counter.value_anchor().x, wide * 0.5 if counter == ts.base_counter else counter.size.x - wide * 0.5, 1.0)
	assert_lt(ts.base_counter.position.x + ts.base_counter.size.x, WELL.get_center().x)
	assert_gt(ts.mult_counter.position.x, WELL.get_center().x)

## Deckt etwas die Grube, sind sie fort und kehren mit ihrem Stand zurück.
func test_the_counters_leave_with_the_pit_screen() -> void:
	var ts := _table()
	ts.update_pit_score(120, 6)
	ts.set_counters_shown(false)
	assert_false(ts.base_counter.is_visible_in_tree())
	ts.set_counters_shown(true)
	assert_true(ts.base_counter.is_visible_in_tree())
	assert_eq(ts.base_counter.value, 120.0)

func test_the_bar_well_opens_and_closes_its_hole() -> void:
	var ts := _table()
	ts.set_bar_well(true)
	assert_eq(ts.pit_rect(TableScreen.PIT_BAR), ts.stage_bars.well_rect())
	ts.clear_lift_pits()
	assert_true(ts.pit_open(TableScreen.PIT_BAR), "ein Möbel bleibt offen")
	ts.set_bar_well(false)
	assert_false(ts.pit_open(TableScreen.PIT_BAR))
