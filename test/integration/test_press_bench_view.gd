extends GutTest
## Die PRÄGEBANK als Fenster: Layout, Hand, Andocken, Dock, Plan, Vorschau, Zeremonie.

## Der Vorrat im Spiel (1280 × 720, Würfel 0,96).
const POOL := Rect2(2916.4, 1994.8, 664.2, 551.2)
const U := 5.042
## Die Würfelkante im Spiel (1,92 Welt × 37,5 px).
const EDGE := 72.0

var run: GameRun
var view: PressBenchView

func before_each() -> void:
	run = GameRun.new_run()
	run.route_offers.clear()
	run.energy = 3
	var pool: Array[DieDefinition] = []
	for i in 30:
		pool.append(DieDefinition.fixed(3, "fest %d" % i))
	run.owned_pool = pool
	view = PressBenchView.new()
	add_child_autofree(view)
	view.place(POOL, U, 0.0, EDGE)
	view.set_run(run)
	view.show_block(1)

func _card(cell: Dictionary, charges := 1, shape := BossStamp.PUNKT) -> Pack:
	var pack := Pack.number_pack()
	var cells: Array = []
	for i in (BossStamp.SHAPES[shape] as Array).size():
		cells.append(cell)
	pack.stamp = BossStamp.make(shape, cells)
	pack.charges = charges
	pack.charges_max = charges
	return run.grant_pack(pack)

func _rng(seed_value := 3) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng

func _over(col: int, row: int) -> Vector2:
	return view.board_cell_rect(Vector2i(col, row)).get_center()

## Hand nehmen, über (col, row) führen, andocken.
func _dock_on_board(pack: Pack, col: int, row: int) -> bool:
	view.pick_up(pack.pack_uid)
	view.hover_at(_over(col, row))
	return view.click(_over(col, row))

# --- Layout --------------------------------------------------------------------------------

func test_bench_is_flush_on_top_and_holds_board_and_dock() -> void:
	var bench := view.part_rect("bench")
	assert_almost_eq(bench.position.y, POOL.position.y, 0.01)
	assert_true(bench.size.y >= POOL.size.y - 0.01)
	for part in [view.board_rect(), view.dock_rect(), view.press_rect(), view.digits_rect()]:
		assert_true(bench.grow(0.01).encloses(part), "in der Bank")
	assert_gt(view.dock_rect().position.x, view.board_rect().end.x, "das Dock rechts am Brett")
	assert_gt(view.press_rect().position.y, view.dock_rect().end.y, "die Tasten unter dem Dock")
	assert_almost_eq(view.press_rect().end.y, view.digits_rect().end.y, 0.01, "unten bündig")

func test_rise_lifts_the_bench_top_to_the_pool_frame() -> void:
	var raised := PressBenchView.layout(POOL, U, 0.0, EDGE, 34.5)
	assert_almost_eq((raised["bench"] as Rect2).position.y, POOL.position.y - 34.5, 0.01)

func test_board_is_one_even_grid_of_die_edges() -> void:
	assert_almost_eq(view.cell_size(), EDGE, 0.01, "Zelle = Würfelkante")
	assert_almost_eq(view.board_rect().size.x, EDGE * 6.0, 0.01, "ohne Spaltenfuge")
	for col in 6:
		assert_eq(view.net_rect(col).size, Vector2(EDGE, EDGE * 6.0))
		for row in 6:
			var hit := view.cell_at(_over(col, row))
			assert_eq(int(hit["die"]), col)
			assert_eq(int(hit["face"]), int(DieNet.LINE[row]))
	assert_almost_eq(view.board_cell_rect(Vector2i(1, 0)).position.x,
		view.board_cell_rect(Vector2i(0, 0)).end.x, 0.01, "Kante an Kante")

func test_dock_grid_has_four_rows_and_grows_to_twelve() -> void:
	assert_eq(view.dock_cols(), PressBenchView.DOCK_MIN_COLS)
	assert_eq(view.dock_grid_rect().size, Vector2(EDGE * 8.0, EDGE * 4.0))
	var wide := PressBenchView.layout(POOL, U, 0.0, EDGE, 0.0, 99999.0)
	assert_eq(int(wide["dock_cols"]), PressBenchView.DOCK_MAX_COLS)
	assert_almost_eq((wide["dock_grid"] as Rect2).size.y, EDGE * 4.0, 0.01, "die Zelle bleibt")

func test_strip_holds_matrix_and_info() -> void:
	var strip := view.part_rect("strip")
	assert_gt(strip.position.y, POOL.end.y)
	assert_true(strip.grow(0.01).encloses(view.matrix_rect()))
	assert_true(strip.grow(0.01).encloses(view.info_rect()))
	assert_false(view.info_rect().intersects(view.matrix_rect()))

# --- Hand und Andocken ----------------------------------------------------------------------

func test_pick_up_takes_the_card_into_the_hand() -> void:
	var a := _card(StampNet.value_cell(2))
	assert_true(view.pick_up(a.pack_uid))
	assert_eq(int(view.held()["uid"]), a.pack_uid)
	assert_true(view.reserved_uids().has(a.pack_uid))
	assert_false(view.pick_up(a.pack_uid), "liegt schon in der Hand")
	var b := _card(StampNet.value_cell(1))
	var returned: Array = []
	view.card_returned.connect(func(uid: int) -> void: returned.append(uid))
	assert_true(view.pick_up(b.pack_uid))
	assert_eq(returned, [a.pack_uid], "die alte fliegt heim")

func test_empty_card_cannot_be_held() -> void:
	var empty := _card(StampNet.value_cell(1))
	empty.charges = 0
	assert_false(view.pick_up(empty.pack_uid))

func test_hand_follows_the_pointer_and_docks_on_click() -> void:
	var card := _card(StampNet.value_cell(2), 1, BossStamp.LINIE3)
	view.pick_up(card.pack_uid)
	view.hover_at(Vector2(10, 10))
	assert_eq(String(view.held()["over"]), "", "außerhalb folgt er dem Zeiger")
	view.hover_at(_over(2, 2))
	var h := view.held()
	assert_eq(String(h["over"]), "board")
	assert_true(bool(h["valid"]))
	assert_eq((h["cells"] as Array).size(), 3)
	var docked: Array = []
	view.docked.connect(func(uid: int) -> void: docked.append(uid))
	assert_true(view.click(_over(2, 2)))
	assert_eq(docked, [card.pack_uid])
	assert_true(view.held().is_empty())
	var laid := view.laid()
	assert_eq(laid.size(), 1)
	assert_eq(String(laid[0]["seat"]), GameRun.PRESS_SEAT_BOARD)
	assert_eq(int(laid[0]["col"]), 2)

func test_rotate_turns_the_held_stamp() -> void:
	var card := _card(StampNet.value_cell(2), 1, BossStamp.LINIE3)
	view.pick_up(card.pack_uid)
	view.hover_at(_over(2, 2))
	var before: Array = view.held()["cells"]
	assert_true(view.can_rotate())
	view.rotate(1)
	assert_ne(view.held()["cells"], before)
	assert_eq(int(view.held()["turns"]), 1)

func test_over_the_edge_is_invalid_and_does_not_dock() -> void:
	var card := _card(StampNet.value_cell(2), 1, BossStamp.LINIE3)
	view.pick_up(card.pack_uid)
	view.hover_at(_over(5, 2))
	var h := view.held()
	if bool(h["valid"]):
		view.rotate(1)
		view.hover_at(_over(5, 0))
		h = view.held()
	assert_false(bool(h["valid"]))
	view.click(_over(int(h["col"]), int(h["row"])))
	assert_true(view.laid().is_empty(), "ungültig dockt nichts an")
	assert_false(view.held().is_empty(), "bleibt in der Hand")

func test_overlap_is_refused() -> void:
	var a := _card(StampNet.value_cell(2))
	var b := _card(StampNet.value_cell(1))
	assert_true(_dock_on_board(a, 1, 1))
	view.pick_up(b.pack_uid)
	view.hover_at(_over(1, 1))
	assert_eq(String(view.held()["reason"]), "overlap")

func test_click_on_docked_lifts_it_back_into_the_hand() -> void:
	var a := _card(StampNet.value_cell(2))
	_dock_on_board(a, 3, 3)
	assert_true(view.click(_over(3, 3)))
	assert_true(view.laid().is_empty())
	assert_eq(int(view.held()["uid"]), a.pack_uid)

func test_right_click_sends_docked_home() -> void:
	var a := _card(StampNet.value_cell(2))
	_dock_on_board(a, 3, 3)
	var returned: Array = []
	view.card_returned.connect(func(uid: int) -> void: returned.append(uid))
	assert_true(view.right_click(_over(3, 3)))
	assert_eq(returned, [a.pack_uid])
	assert_true(view.laid().is_empty())

func test_right_click_over_board_turns_else_sends_home() -> void:
	var a := _card(StampNet.value_cell(2), 1, BossStamp.LINIE3)
	view.pick_up(a.pack_uid)
	assert_true(view.right_click(_over(2, 2)))
	assert_eq(int(view.held()["turns"]), 1, "über dem Brett dreht er")
	assert_true(view.right_click(Vector2(5, 5)))
	assert_true(view.held().is_empty(), "außerhalb fliegt er heim")

# --- Dock ------------------------------------------------------------------------------------

func test_dock_takes_three_and_the_game_picks_the_spot() -> void:
	for i in 3:
		var card := _card(StampNet.value_cell(1))
		view.pick_up(card.pack_uid)
		view.hover_at(view.dock_grid_rect().get_center())
		assert_eq(String(view.held()["over"]), "dock")
		assert_true(view.click(view.dock_grid_rect().get_center()), "Stempel %d" % i)
	assert_eq(view.dock_count(), 3)
	assert_true(view.discharging())
	var cells: Array = []
	for entry in view.laid():
		cells.append_array(entry["cells"])
	for i in cells.size():
		for j in range(i + 1, cells.size()):
			var a: Vector2i = cells[i]
			var b: Vector2i = cells[j]
			assert_gt(absi(a.x - b.x) + absi(a.y - b.y), 1, "nie Kante an Kante")
	var fourth := _card(StampNet.value_cell(1))
	view.pick_up(fourth.pack_uid)
	view.hover_at(view.dock_grid_rect().get_center())
	assert_eq(String(view.held()["reason"]), "too_many")
	view.click(view.dock_grid_rect().get_center())
	assert_eq(view.deny_reason(), "too_many", "rotes Blinken samt Grund")
	assert_gt(view.deny_share(), 0.0)

func test_soul_card_cannot_enter_the_dock() -> void:
	var soul := run.grant_pack(Pack.essence_card(Essence.ARGON))
	view.pick_up(soul.pack_uid)
	view.hover_at(view.dock_grid_rect().get_center())
	assert_eq(String(view.held()["reason"]), "soul_precise_only")

func test_dock_line_counts_shots_and_energy() -> void:
	var card := _card(StampNet.value_cell(1), 2)
	view.pick_up(card.pack_uid)
	view.hover_at(view.dock_grid_rect().get_center())
	view.click(view.dock_grid_rect().get_center())
	assert_eq(view.discharge_count(), run.discharge_shots(card))
	assert_eq(view.discharge_cost(), run.discharge_cost(view.plan()))
	assert_true(view.dock_line().contains("Energie"))

# --- Plan und Vorschau -----------------------------------------------------------------------

func test_plan_uses_the_seat_format() -> void:
	var a := _card(StampNet.value_cell(2))
	var b := _card(StampNet.value_cell(1))
	_dock_on_board(a, 1, 2)
	view.pick_up(b.pack_uid)
	view.hover_at(view.dock_grid_rect().get_center())
	view.click(view.dock_grid_rect().get_center())
	var plan := view.plan()
	assert_eq(plan.size(), 2)
	assert_eq(String(plan[0]["seat"]), GameRun.PRESS_SEAT_BOARD)
	assert_eq(int(plan[0]["col"]), 1)
	assert_eq(int(plan[0]["row"]), 2)
	assert_eq(String(plan[1]["seat"]), GameRun.PRESS_SEAT_DOCK)
	assert_eq(String(plan[1]["mode"]), GameRun.PRESS_BLIND)
	assert_eq(view.plan_error(), "")
	assert_true(view.plan_ready())

func test_docked_stamp_shows_the_result_in_its_tint() -> void:
	var a := _card(StampNet.value_cell(2))
	_dock_on_board(a, 1, 2)
	var state := view.face_state(1, 2)
	assert_eq(int(state["value"]), 5, "3 + 2 unter dem Stempel")
	assert_true(bool(state["changed"]))
	assert_eq(state["under"], StampStoreView.pack_tint(a))
	assert_eq(view.bay_state(1)["pins"][0]["faces"], [int(DieNet.LINE[2])])
	assert_true(view.face_state(0, 2)["under"] == null)

func test_a_held_stamp_changes_nothing() -> void:
	var a := _card(StampNet.value_cell(2))
	view.pick_up(a.pack_uid)
	view.hover_at(_over(1, 2))
	assert_eq(int(view.face_state(1, 2)["value"]), 3, "unter der Hand bleibt der Stand")
	assert_false(bool(view.face_state(1, 2)["changed"]))

func test_check_pins_releases_a_stamp_over_a_swapped_die() -> void:
	var a := _card(StampNet.value_cell(2))
	_dock_on_board(a, 1, 2)
	var returned: Array = []
	view.card_returned.connect(func(uid: int) -> void: returned.append(uid))
	run.swap_pool(7, 8)
	view.check_pins()
	assert_eq(returned, [a.pack_uid])
	assert_true(view.laid().is_empty())

func test_new_block_sends_everything_home() -> void:
	var a := _card(StampNet.value_cell(2))
	_dock_on_board(a, 1, 2)
	var returned: Array = []
	view.card_returned.connect(func(uid: int) -> void: returned.append(uid))
	view.show_block(2)
	assert_eq(returned, [a.pack_uid])
	assert_true(view.laid().is_empty())

func test_clear_empties_without_returning() -> void:
	var a := _card(StampNet.value_cell(2))
	_dock_on_board(a, 1, 2)
	var returned: Array = []
	view.card_returned.connect(func(uid: int) -> void: returned.append(uid))
	view.clear()
	assert_true(returned.is_empty())
	assert_true(view.laid().is_empty())
	assert_true(view.reserved_uids().is_empty())

# --- Zeremonie -------------------------------------------------------------------------------

func test_press_books_first_then_plays_and_keeps_stamps_until_the_end() -> void:
	var a := _card(StampNet.value_cell(2))
	_dock_on_board(a, 1, 2)
	var asked := [0]
	view.press_requested.connect(func() -> void: asked[0] += 1)
	assert_true(view.click(view.press_rect().get_center()))
	assert_eq(asked[0], 1)
	var result := run.press_cards(view.plan(), view.block_row(), _rng())
	assert_false(result.is_empty())
	var done := [false]
	view.play_steps(result["steps"], func() -> void: done[0] = true)
	assert_true(view.ceremony_running())
	assert_eq(view.laid().size(), 1, "der Stempel liegt während der Zeremonie")
	assert_eq(int(view.face_state(1, 2)["value"]), 3, "der alte Stand bis zum Einschlag")
	view.click(Vector2(1, 1))
	assert_false(view.ceremony_running(), "ein Klick springt ans Ende")
	assert_true(done[0])
	assert_true(view.laid().is_empty())
	assert_eq(int(view.face_state(1, 2)["value"]), 5, "der gebuchte Stand")

func test_ceremony_time_is_capped() -> void:
	var steps: Array = []
	for i in 40:
		steps.append({"mode": GameRun.PRESS_BLIND})
	assert_true(PressBenchView.ceremony_time(steps) <= PressBenchView.BLIND_BUDGET + 1.0)

func test_digits_toggle() -> void:
	assert_true(view.click(view.digits_rect().get_center()))
	assert_true(view.digits_only())
	assert_true(bool(view.bay_state(0)["digits"]))

func test_press_title_counts_presses() -> void:
	assert_eq(view.press_title(), PressBenchView.PRESS_TEXT if run.press_limit() == 1
		else PressBenchView.PRESS_COUNT_TEXT % [run.presses_this_round + 1, run.press_limit()])
