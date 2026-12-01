extends GutTest
## Die Startseite des Hubs in der Ansicht RUNDE: die Runden-Leiter (BlockStripView) aus
## GameRun.block_strip_state - eine geschaffte Runde trägt die Farbe ihrer Deal-Stufe.

var view: BlockStripView
var run: GameRun

func before_each() -> void:
	view = add_child_autofree(BlockStripView.new())
	view.unit_px = 10.0
	view.size = Vector2(500, 600)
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
	run.take_route(2, 0, 0, 0)
	run.advance_round()
	var stops: Array = run.block_strip_state()["stops"]
	var done := BlockStripView.stop_lines(stops[0])
	assert_eq(done, ["Runde 1", BigNumber.short(int(stops[0]["blind"]))] as Array[String])
	assert_eq(BlockStripView.stop_lines(stops[5])[0], BlockStripView.BOSS_NAME)

func test_done_rows_wear_the_colour_of_their_deal_tier() -> void:
	run.take_route(2, 0, 0, 0)
	run.advance_round()
	view.set_state(run.block_strip_state())
	var stops := view.stops()
	assert_eq(view.stop_color(stops[0]), CasinoStyle.contract_tier_color(DealClause.Tier.THREE))
	assert_eq(view.stop_color(stops[1]), CasinoStyle.DEAL_TEXT, "die laufende ohne Deal hell")
	assert_eq(view.stop_color(stops[2]), CasinoStyle.DEAL_MUTED, "kommende gedämpft")
	assert_eq(view.stop_color(stops[5]), CasinoStyle.BOSS_COLOR)
	run.take_route(0, 0, 0, 0)
	view.set_state(run.block_strip_state())
	assert_eq(view.stop_color(view.stops()[1]), CasinoStyle.contract_tier_color(DealClause.Tier.ONE),
		"unterschrieben trägt auch die laufende ihre Stufe")

func test_a_finished_round_ignites() -> void:
	view.set_state(run.block_strip_state())
	assert_false(view.igniting(1))
	run.take_route(1, 0, 0, 0)
	run.advance_round()
	view.set_state(run.block_strip_state())
	assert_true(view.igniting(1), "die eben geschaffte Runde zündet")
	await wait_seconds(BlockStripView.IGNITE_TIME + 0.3)
	assert_false(view.igniting(1), "und klingt ab")

func test_draws_without_errors() -> void:
	run.take_route(1, 0, 0, 0)
	view.set_state(run.block_strip_state())
	await wait_frames(2)
	assert_eq(view.stops().size(), GameRun.GOAL_BLOCK)
