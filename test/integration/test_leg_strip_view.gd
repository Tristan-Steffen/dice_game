extends GutTest
## Die Etappe der Hub-Startseite (LegStripView): LEG_ROUNDS Runden, jede aufgeschobene dazu, dann der Boss.

var view: LegStripView
var run: GameRun

func before_each() -> void:
	view = add_child_autofree(LegStripView.new())
	view.unit_px = 10.0
	view.size = Vector2(500, 600)
	run = GameRun.new_run()

func _state() -> Dictionary:
	var leg := run.leg_state()
	leg["stops"] = LegStripView.leg_stops(run)
	return leg

func _finish_round(points: int) -> void:
	run.round_points = points
	run.advance_round()

func test_four_rounds_and_the_boss_stand_side_by_side() -> void:
	view.set_state(_state())
	var rects := view.stop_rects()
	assert_eq(rects.size(), GameRun.LEG_ROUNDS + 1)
	for i in range(1, rects.size()):
		assert_false(rects[i].intersects(rects[i - 1]))
		assert_true(Rect2(Vector2.ZERO, view.size).encloses(rects[i]))
	var stops := view.stops()
	assert_eq(String(stops[0]["state"]), LegStripView.STOP_NOW)
	assert_eq(String(stops[1]["state"]), LegStripView.STOP_AHEAD)
	assert_true(bool(stops[-1]["boss"]))
	assert_eq(LegStripView.stop_lines(stops[0], 0)[0], "R1")
	assert_eq(LegStripView.stop_lines(stops[-1], 4)[0], LegStripView.BOSS_NAME)

func test_played_rounds_keep_score_and_blind() -> void:
	var blind := run.effective_goal()
	_finish_round(blind + 40)
	var stops: Array = LegStripView.leg_stops(run)
	assert_eq(String(stops[0]["state"]), LegStripView.STOP_DONE)
	assert_eq(int(stops[0]["score"]), blind + 40)
	assert_eq(int(stops[0]["blind"]), blind)
	assert_eq(String(stops[1]["state"]), LegStripView.STOP_NOW)

func test_the_offer_waits_and_postponing_adds_a_column() -> void:
	for i in GameRun.LEG_ROUNDS:
		_finish_round(run.effective_goal())
	assert_true(run.boss_pending())
	var stops: Array = LegStripView.leg_stops(run)
	assert_eq(stops.size(), GameRun.LEG_ROUNDS + 1)
	assert_eq(String(stops[-1]["state"]), LegStripView.STOP_WAIT)
	assert_eq(int(stops[-1]["blind"]), int(run.boss_offer["goal"]))
	run.postpone_boss()
	stops = LegStripView.leg_stops(run)
	assert_eq(stops.size(), GameRun.LEG_ROUNDS + 2, "der Aufschub ist eine weitere Spalte")
	assert_eq(String(stops[GameRun.LEG_ROUNDS]["state"]), LegStripView.STOP_NOW)

func test_the_boss_round_is_now() -> void:
	for i in GameRun.LEG_ROUNDS:
		_finish_round(run.effective_goal())
	run.accept_boss()
	var stops: Array = LegStripView.leg_stops(run)
	assert_eq(String(stops[-1]["state"]), LegStripView.STOP_NOW)
	assert_eq(int(stops[-1]["blind"]), run.effective_goal())
	assert_eq(String(stops[0]["state"]), LegStripView.STOP_DONE)

func test_a_finished_round_ignites() -> void:
	view.set_state(_state())
	assert_false(view.igniting(1))
	_finish_round(run.effective_goal())
	view.set_state(_state())
	assert_true(view.igniting(1), "die eben geschaffte Runde zündet")
	await wait_seconds(LegStripView.IGNITE_TIME + 0.3)
	assert_false(view.igniting(1), "und klingt ab")
