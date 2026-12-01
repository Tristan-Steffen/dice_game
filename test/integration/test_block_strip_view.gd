extends GutTest
## Die Startseite des Hubs in der Ansicht RUNDE: die Runden-Leiter (BlockStripView) und
## die runde Hitze-Anzeige (HeatGaugeView), beide aus GameRun.block_strip_state.

var view: BlockStripView
var gauge: HeatGaugeView
var run: GameRun

func before_each() -> void:
	view = add_child_autofree(BlockStripView.new())
	view.unit_px = 10.0
	view.size = Vector2(500, 600)
	gauge = add_child_autofree(HeatGaugeView.new())
	gauge.unit_px = 10.0
	gauge.size = Vector2(430, 600)
	run = GameRun.new_run()

func test_six_rows_stack_inside_the_view() -> void:
	view.set_state(run.block_strip_state())
	var rects := view.stop_rects()
	assert_eq(rects.size(), GameRun.GOAL_BLOCK)
	for i in range(1, rects.size()):
		assert_gt(rects[i].position.y, rects[i - 1].end.y - 0.01, "untereinander")
		assert_false(rects[i].intersects(rects[i - 1]))
		assert_true(Rect2(Vector2.ZERO, view.size).encloses(rects[i]))

func test_a_row_names_round_and_blind_only() -> void:
	run.heat = 2
	run.roll_route_offers()
	run.take_route(2)
	run.advance_round()
	var stops: Array = run.block_strip_state()["stops"]
	var done := BlockStripView.stop_lines(stops[0])
	assert_eq(done, ["Runde 1", BigNumber.short(int(stops[0]["blind"]))] as Array[String])
	assert_eq(BlockStripView.stop_lines(stops[5])[0], BlockStripView.BOSS_NAME)

func test_done_rows_wear_the_colour_of_their_heat() -> void:
	run.heat = 2
	run.roll_route_offers()
	run.take_route(2)
	run.advance_round()
	view.set_state(run.block_strip_state())
	var stops := view.stops()
	assert_eq(view.stop_color(stops[0]), HeatStyle.color(3))
	assert_eq(view.stop_color(stops[1]), HeatStyle.color(run.heat), "die laufende in der Hitze von jetzt")
	assert_eq(view.stop_color(stops[2]), HeatStyle.MUTED_COLOR, "kommende gedämpft")
	assert_eq(view.stop_color(stops[5]), HeatStyle.BOSS_COLOR)

func test_a_finished_round_ignites() -> void:
	view.set_state(run.block_strip_state())
	assert_false(view.igniting(1))
	run.roll_route_offers()
	run.take_route(1)
	run.advance_round()
	view.set_state(run.block_strip_state())
	assert_true(view.igniting(1), "die eben geschaffte Runde zündet")
	await wait_seconds(BlockStripView.IGNITE_TIME + 0.3)
	assert_false(view.igniting(1), "und klingt ab")

func test_the_gauge_has_five_fields_and_white_heat_behind() -> void:
	gauge.set_state(run.block_strip_state())
	var last := HeatGaugeView.START_DEG
	for level in range(GameRun.HEAT_MIN, GameRun.HEAT_WHITE + 1):
		var bounds := HeatGaugeView.wedge_bounds(level)
		assert_lt(bounds.x, last + 0.01, "Feld %d folgt im Uhrzeigersinn" % level)
		assert_lt(bounds.y, bounds.x)
		last = bounds.y
	assert_almost_eq(last, HeatGaugeView.END_DEG, 0.01, "Weißglut schließt den Bogen")
	var frame := Rect2(Vector2.ZERO, gauge.size).grow(0.5)
	for level in range(GameRun.HEAT_MIN, GameRun.HEAT_WHITE + 1):
		for point in gauge.wedge_points(level):
			assert_true(frame.has_point(point), "Feld %d liegt in der Anzeige" % level)

func test_the_needle_points_into_the_field_of_the_heat() -> void:
	for level in range(GameRun.HEAT_MIN, GameRun.HEAT_MAX + 1):
		var bounds := HeatGaugeView.wedge_bounds(level)
		var angle := HeatGaugeView.level_angle(float(level))
		assert_lt(angle, bounds.x)
		assert_gt(angle, bounds.y)

func test_the_needle_follows_the_heat() -> void:
	gauge.set_state(run.block_strip_state())
	assert_almost_eq(gauge.needle_level(), 1.0, 0.01, "der erste Stand steht sofort")
	run.heat = 4
	gauge.set_state(run.block_strip_state())
	await wait_seconds(1.5)
	assert_almost_eq(gauge.needle_level(), 4.0, 0.05)

func test_the_pips_are_the_overcharge_stages_of_the_heat() -> void:
	run.heat = 3
	run.round_goal = 150
	run.round_points = 450
	gauge.set_state(run.block_strip_state())
	assert_eq(gauge.pip_count(), 3)
	assert_eq(gauge.pips_lit(), 2)
	var frame := Rect2(Vector2.ZERO, gauge.size)
	for center in gauge.pip_centers(gauge.size.y - 20.0):
		assert_true(frame.has_point(center))

func test_names_come_from_one_source() -> void:
	for level in range(1, GameRun.HEAT_WHITE + 1):
		assert_ne(HeatStyle.level_name(level), "")

func test_both_draw_without_errors() -> void:
	run.heat = 4
	view.set_state(run.block_strip_state())
	gauge.set_state(run.block_strip_state())
	await wait_frames(2)
	assert_eq(view.heat(), 4)
	assert_eq(gauge.heat(), 4)
