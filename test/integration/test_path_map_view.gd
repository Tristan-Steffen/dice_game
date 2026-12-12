extends GutTest
## Die LEITERBAHN-Seite (PathMapView): reine Lage der Knoten und Bahnen, Wahl nur erreichbarer
## Knoten, Unterschrift nur mit Wahl, und das LÖTEN nach der Boss-Runde.

const AREA := Vector2(1000, 1180)

var view: PathMapView
var run: GameRun

func before_each() -> void:
	view = add_child_autofree(PathMapView.new())
	view.size = AREA
	run = GameRun.new_run()

func _open() -> void:
	view.open(run.path_view_state(), run.circuit_board_state())

# --- Reine Lage ---------------------------------------------------------------------

func test_rows_climb_from_start_to_boss() -> void:
	var l := PathMapView.layout(AREA)
	var boss: Rect2 = l["boss"]
	var start: Rect2 = l["start"]
	for row in GameRun.PATH_ROWS:
		for lane in GameRun.PATH_LANES:
			var r := PathMapView.node_rect(AREA, row, lane)
			assert_gt(r.position.y, boss.end.y - 0.01, "unter dem Boss")
			assert_lt(r.end.y, start.position.y + 0.01, "über dem Start")
			assert_true((l["lanes"] as Rect2).encloses(r), "in den Bahnen")
		if row > 0:
			assert_lt(PathMapView.row_center_y(AREA, row), PathMapView.row_center_y(AREA, row - 1),
				"Reihe %d steht über der vorigen" % row)

func test_nodes_never_overlap() -> void:
	var rects: Array[Rect2] = []
	for row in GameRun.PATH_ROWS:
		for lane in GameRun.PATH_LANES:
			rects.append(PathMapView.node_rect(AREA, row, lane))
	for i in rects.size():
		for j in range(i + 1, rects.size()):
			assert_false(rects[i].intersects(rects[j]), "Knoten %d und %d" % [i, j])

func test_node_at_finds_every_node_and_nothing_between() -> void:
	for row in GameRun.PATH_ROWS:
		for lane in GameRun.PATH_LANES:
			var c := PathMapView.node_rect(AREA, row, lane).get_center()
			assert_eq(PathMapView.node_at_point(AREA, c), Vector2i(row, lane))
	assert_eq(PathMapView.node_at_point(AREA, Vector2(-5, -5)), Vector2i(-1, -1))
	assert_eq(PathMapView.node_at_point(AREA, (PathMapView.layout(AREA)["info"] as Rect2).get_center()),
		Vector2i(-1, -1))

func test_traces_run_up_with_45_degree_chamfers() -> void:
	for from in GameRun.PATH_LANES:
		for to in GameRun.PATH_LANES:
			var points := PathMapView.trace_points(AREA, 1, from, to)
			assert_almost_eq(points[0].y, PathMapView.node_rect(AREA, 1, from).position.y, 0.01, "an der Oberkante")
			assert_almost_eq(points[-1].y, PathMapView.node_rect(AREA, 2, to).end.y, 0.01, "an der Unterkante")
			for i in range(1, points.size()):
				var d := points[i] - points[i - 1]
				assert_lte(d.y, 0.001, "nie abwärts")
				var straight := is_zero_approx(d.x) or is_zero_approx(d.y)
				var diagonal := is_equal_approx(absf(d.x), absf(d.y))
				assert_true(straight or diagonal, "%d -> %d: Segment %s" % [from, to, d])

func test_left_and_right_traces_use_two_tracks() -> void:
	var right := PathMapView.trace_points(AREA, 0, 0, 1)
	var left := PathMapView.trace_points(AREA, 0, 1, 0)
	assert_ne(right[2].y, left[2].y, "zwei Spuren, keine Kreuzung auf einer Linie")

# --- Wahl und Unterschrift ----------------------------------------------------------

func test_only_reachable_nodes_can_be_selected() -> void:
	_open()
	var reach := run.path_reachable()
	for lane in GameRun.PATH_LANES:
		assert_eq(view.select(lane), reach.has(lane), "Bahn %d" % lane)

func test_sign_needs_a_selection_and_reports_the_lane() -> void:
	_open()
	var signed: Array[int] = []
	view.node_signed.connect(func(lane: int) -> void: signed.append(lane))
	assert_false(view.can_sign())
	assert_false(view.sign_node())
	var lane: int = run.path_reachable()[0]
	assert_true(view.select(lane))
	assert_true(view.can_sign())
	assert_true(view.sign_node())
	assert_eq(signed, [lane] as Array[int])

func test_a_locked_node_stays_unsignable_after_a_step() -> void:
	assert_true(run.take_path(0))
	run.advance_round()
	_open()
	for lane in GameRun.PATH_LANES:
		if not run.path_reachable().has(lane):
			assert_false(view.select(lane), "gesperrt: %d" % lane)
			assert_false(view.can_sign())

func test_click_on_the_current_row_selects() -> void:
	_open()
	var lane: int = run.path_reachable()[0]
	view.click_at(PathMapView.node_rect(AREA, 0, lane).get_center())
	assert_eq(view.selected_lane, lane)
	view.click_at(PathMapView.node_rect(AREA, 2, 0).get_center())
	assert_eq(view.selected_lane, lane, "eine spätere Reihe wählt nichts")

func test_hover_names_the_node_in_the_info() -> void:
	_open()
	view.hover_at(PathMapView.node_rect(AREA, 3, 1).get_center())
	var data := view.node(3, 1)
	assert_string_contains(view.info_text(), String((data["circuit"] as Dictionary)["name"]))
	assert_string_contains(view.info_text(), PathMapView.AFTER_TEXT)
	view.hover_at(Vector2(-1, -1))
	assert_string_contains(view.info_text(), PathMapView.PICK_HINT)

func test_reopening_the_same_round_keeps_the_selection() -> void:
	_open()
	var lane: int = run.path_reachable()[0]
	view.select(lane)
	_open()
	assert_eq(view.selected_lane, lane)

func test_the_page_builds_nodes_and_strips() -> void:
	assert_true(run.take_path(run.path_reachable()[0]))
	_open()
	await wait_frames(2)
	assert_not_null(view.find_child("Node_4_2", true, false))
	assert_not_null(view.find_child("Akt_0", true, false), "die genommene Schaltung in DIESER AKT")
	assert_eq((view.find_child("Title", true, false) as Label).text, PathMapView.TITLE % 1)
	assert_gt(view.min_font_px(), 0.0)

func test_every_name_and_malus_fits_a_node_uncut() -> void:
	# Das gemessene Maß der Seite im Spiel (1280 × 720).
	view.size = Vector2(1068.8, 1252.5)
	var node_size := PathMapView.node_size(view.size)
	var longest := ""
	for tier in [DealClause.Tier.ONE, DealClause.Tier.TWO, DealClause.Tier.THREE]:
		for id in DealClause.ids_for(tier):
			var text := DealClause.text_for(id)
			var plan := view.node_text_plan(node_size, "Paar +2 Mult", text)
			assert_true(bool(plan["fits"]), "Malus „%s“" % text)
			if text.length() > longest.length():
				longest = text
	for c in Circuit.all():
		var plan := view.node_text_plan(node_size, c.short_name(), longest)
		assert_true(bool(plan["fits"]), "Name „%s“" % c.short_name())
		assert_gte(float(plan["name_units"]), PathMapView.NODE_FONT_MIN)
		assert_gte(float(plan["malus_units"]), PathMapView.MALUS_FONT_MIN)

func test_family_nodes_show_the_short_name() -> void:
	var id := Circuit.family_id(Circuit.COMBO_BASE, "full_house")
	run.path_map["nodes"][0][1]["circuit"] = id
	_open()
	await wait_frames(1)
	var holder := view.find_child("Node_0_1", true, false)
	assert_eq((holder.find_child("Name", true, false) as Label).text, Circuit.by_id(id).short_name())
	assert_string_contains(Circuit.by_id(id).short_name(), "+")

# --- Löten ---------------------------------------------------------------------------

func test_solder_selects_only_candidates() -> void:
	for i in 5:
		assert_true(run.take_path(run.path_reachable()[0]))
		run.advance_round()
	var board := run.circuit_board_state()
	view.open_solder(board, [1, 3], 1)
	assert_true(view.is_solder())
	assert_false(view.solder_select(0))
	assert_false(view.can_solder())
	var chosen: Array[int] = []
	view.solder_chosen.connect(func(row: int) -> void: chosen.append(row))
	assert_true(view.solder_select(3))
	assert_true(view.solder())
	assert_eq(chosen, [3] as Array[int])
	assert_eq(view.node_at(PathMapView.node_rect(AREA, 0, 0).get_center()), Vector2i(-1, -1),
		"im Löten trägt die Bahn nichts")

func test_solder_rects_answer_the_pointer() -> void:
	view.open_solder(run.circuit_board_state(), [0, 1, 2, 3, 4], 1)
	for row in GameRun.PATH_ROWS:
		assert_eq(view.solder_at(PathMapView.solder_rect(AREA, row).get_center()), row)
	assert_eq(view.solder_at(Vector2(-3, -3)), -1)
