extends GutTest
## Die PRÄGEBANK als Fenster: Layout, Leser, Hand, Andocken, Entlade-Schlitz, Plan, Vorschau, Zeremonie.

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

func test_bench_is_flush_on_top_and_holds_board_band_and_keys() -> void:
	var bench := view.part_rect("bench")
	assert_almost_eq(bench.position.y, POOL.position.y, 0.01)
	assert_true(bench.size.y >= POOL.size.y - 0.01)
	for part in [view.board_rect(), view.band_rect(), view.press_rect(), view.digits_rect()]:
		assert_true(bench.grow(0.01).encloses(part), "in der Bank")
	assert_almost_eq(view.band_rect().position.y, view.board_rect().end.y, 0.01, "das Band an der Vorderkante")
	assert_gt(view.press_rect().position.x, view.board_rect().end.x, "die Tasten rechts am Brett")
	assert_gt(view.digits_rect().position.y, view.press_rect().end.y, "ENDZIFFER unter PRÄGEN")
	assert_true(view.sockel_rect().encloses(view.board_rect()), "das Brett steht auf dem Sockel")

func test_rise_lifts_the_bench_top_to_the_pool_frame() -> void:
	var raised := PressBenchView.layout(POOL, U, 0.0, EDGE, 34.5)
	assert_almost_eq((raised["bench"] as Rect2).position.y, POOL.position.y - 34.5, 0.01)

func test_board_is_one_even_grid_of_die_edges() -> void:
	var pitch := EDGE * DieBloom.LINE_PITCH
	assert_almost_eq(view.cell_size(), pitch, 0.01, "Zelle = Würfelkante samt Luft")
	assert_gt(view.cell_size(), EDGE, "die Platten stehen mit Luft")
	assert_almost_eq(view.board_rect().size.x, pitch * 6.0, 0.01, "ohne Spaltenfuge")
	for col in 6:
		assert_almost_eq(view.net_rect(col).size.x, pitch, 0.01)
		assert_almost_eq(view.net_rect(col).size.y, pitch * 6.0, 0.01)
		for row in 6:
			var hit := view.cell_at(_over(col, row))
			assert_eq(int(hit["die"]), col)
			assert_eq(int(hit["face"]), int(DieNet.LINE[row]))
	assert_almost_eq(view.board_cell_rect(Vector2i(1, 0)).position.x,
		view.board_cell_rect(Vector2i(0, 0)).end.x, 0.01, "Kante an Kante")

func test_band_holds_four_readers() -> void:
	var band := view.band_rect()
	for k in PressBenchView.READERS:
		var window := view.window_rect(k)
		assert_true(band.grow(0.01).encloses(window), "Fenster %d im Band" % k)
		assert_true(view.reader_rect(k).encloses(window))
		assert_almost_eq(view.stub_rect(k).position.y, band.end.y, 0.01, "der Stummel vor dem Band")
		if k > 0:
			assert_gt(window.position.x, view.window_rect(k - 1).end.x, "nebeneinander")
	var wide := PressBenchView.layout(POOL, U, 0.0, EDGE, 0.0, 99999.0)
	assert_lt((wide["info"] as Rect2).position.y, (wide["strip"] as Rect2).position.y,
		"mit Platz steht der Info-Schirm unter den Tasten")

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
	assert_true(returned.is_empty(), "die alte bleibt in ihrem Leser stecken")
	assert_eq(view.active_uid(), b.pack_uid, "der zuletzt gesteckte ist aktiv")
	assert_eq(view.reader_of(a.pack_uid), 0)
	assert_eq(view.reader_of(b.pack_uid), 1)
	assert_true(view.plan().is_empty(), "ohne Lage prägt keiner")
	assert_true(view.click(view.window_rect(0).get_center()), "ein Klick aufs Fenster macht ihn aktiv")
	assert_eq(view.active_uid(), a.pack_uid)
	assert_eq(view.reader_of(a.pack_uid), 0, "er behält seinen Leser")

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

func test_stamps_may_stack() -> void:
	var a := _card(StampNet.value_cell(2))
	var b := _card(StampNet.value_cell(1))
	assert_true(_dock_on_board(a, 1, 1))
	assert_true(_dock_on_board(b, 1, 1), "der zweite liegt auf dem ersten")
	assert_eq(view.laid().size(), 2)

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
	assert_true(view.right_click(view.window_rect(view.reader_of(a.pack_uid)).get_center()),
		"ein Rechtsklick auf sein Fenster wirft ihn aus")
	assert_eq(returned, [a.pack_uid])
	assert_true(view.laid().is_empty())

func test_right_click_over_board_turns_over_a_reader_ejects() -> void:
	var a := _card(StampNet.value_cell(2), 1, BossStamp.LINIE3)
	view.pick_up(a.pack_uid)
	assert_true(view.right_click(_over(2, 2)))
	assert_eq(int(view.held()["turns"]), 1, "über dem Brett dreht er")
	var returned: Array = []
	view.card_returned.connect(func(uid: int) -> void: returned.append(uid))
	assert_true(view.right_click(view.stub_rect(0).get_center()))
	assert_eq(returned, [a.pack_uid], "über dem Leser fährt er heraus und heim")
	assert_true(view.reserved_uids().is_empty())

# --- Der ENTLADER ---------------------------------------------------------------------------

func test_entlader_stamps_follow_the_bench_entries_in_the_plan() -> void:
	run.station = Station.DISCHARGER
	var a := _card(StampNet.value_cell(1))
	assert_true(_dock_on_board(a, 0, 0))
	var b := _card(StampNet.value_cell(1))
	var c := _card(StampNet.value_cell(1))
	view.set_discharge_uids([b.pack_uid, -1, c.pack_uid])
	var plan := view.plan()
	assert_eq(plan.size(), 3)
	assert_eq(String(plan[0]["seat"]), GameRun.PRESS_SEAT_BOARD, "erst die Bank")
	for i in [1, 2]:
		assert_eq(String(plan[i]["seat"]), GameRun.PRESS_SEAT_DOCK, "dann der Entlader")
		assert_eq(String(plan[i]["mode"]), GameRun.PRESS_BLIND)
	assert_eq(view.plan_error(), "")
	assert_false(bool(view.reader_state(0)["discharge"]), "die Leser prägen genau")

func test_entlader_alone_makes_the_press_ready() -> void:
	run.station = Station.DISCHARGER
	var b := _card(StampNet.value_cell(1))
	view.set_discharge_uids([b.pack_uid])
	assert_true(view.laid().is_empty())
	assert_true(view.plan_ready(), "PRÄGEN entlädt auch ohne Brett")

func test_entlader_without_station_is_refused() -> void:
	run.station = ""
	var b := _card(StampNet.value_cell(1))
	view.set_discharge_uids([b.pack_uid])
	assert_eq(view.plan_error(), "no_station")
	assert_ne(String(PressBenchView.ERROR_TEXTS.get("no_station", "")), "")

func test_bench_has_no_mode_key() -> void:
	assert_false(view.has_method("mode_rect"))
	assert_false(view.has_method("set_discharge"))

func test_the_bench_takes_four_stamps_at_most() -> void:
	for i in GameRun.PRESS_READERS:
		assert_true(_dock_on_board(_card(StampNet.value_cell(1)), i, 0), "Stempel %d" % i)
	var fourth := _card(StampNet.value_cell(1))
	assert_false(view.pick_up(fourth.pack_uid), "ein fünfter wird abgewiesen")
	assert_true(view.held().is_empty())
	assert_eq(view.deny_reason(), "readers")
	assert_ne(String(PressBenchView.ERROR_TEXTS.get("readers", "")), "")

func test_dock_line_counts_shots_and_energy() -> void:
	run.station = Station.DISCHARGER
	var card := _card(StampNet.value_cell(1), 2)
	view.set_discharge_uids([card.pack_uid])
	assert_eq(view.discharge_count(), run.discharge_shots(card))
	assert_eq(view.discharge_cost(), run.discharge_cost(view.plan()))
	assert_true(view.dock_line().contains("Energie"))

func test_hovering_a_pinned_stamp_shows_only_its_change() -> void:
	var a := _card(StampNet.value_cell(3))
	var b := _card(StampNet.value_cell(2))
	assert_true(_dock_on_board(a, 0, 0))
	assert_true(_dock_on_board(b, 1, 0))
	var both: DieDefinition = view.shown_dice()[1]
	view.hover_at(view.board_cell_rect(Vector2i(0, 0)).get_center())
	assert_eq(view.focus_uid(), a.pack_uid)
	var face := int(DieNet.LINE[0])
	var booked: DieDefinition = run.owned_pool[1]
	assert_eq((view.shown_dice()[1] as DieDefinition).faces[face], booked.faces[face], "der andere schweigt")
	assert_eq(view.bay_state(1)["pins"], [], "seine Heftung auch")
	view.hover_at(Vector2(-1e9, -1e9))
	assert_eq(view.focus_uid(), -1)
	assert_eq((view.shown_dice()[1] as DieDefinition).faces[face], both.faces[face])

# --- Plan und Vorschau -----------------------------------------------------------------------

func test_plan_uses_the_seat_format() -> void:
	var a := _card(StampNet.value_cell(2))
	var b := _card(StampNet.value_cell(1))
	_dock_on_board(a, 1, 2)
	_dock_on_board(b, 3, 0)
	var plan := view.plan()
	assert_eq(plan.size(), 2)
	assert_eq(String(plan[0]["seat"]), GameRun.PRESS_SEAT_BOARD)
	assert_eq(int(plan[0]["col"]), 1)
	assert_eq(int(plan[0]["row"]), 2)
	assert_eq(String(plan[1]["mode"]), GameRun.PRESS_PRECISE)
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

## Der aktive Stempel zeigt unter dem Zeiger Geist und Ergebnis; gebucht und geheftet ist nichts.
func test_a_held_stamp_previews_under_the_pointer() -> void:
	var a := _card(StampNet.value_cell(2))
	view.pick_up(a.pack_uid)
	view.hover_at(_over(1, 2))
	assert_eq(int(view.face_state(1, 2)["value"]), 5, "die Vorschau unter dem Geist")
	var ghost: Dictionary = view.bay_state(1)["ghost"]
	assert_eq(ghost["faces"], [int(DieNet.LINE[2])])
	assert_true(bool(ghost["valid"]))
	assert_true(view.bay_state(1)["pins"].is_empty(), "noch nicht geheftet")
	assert_true(view.plan().is_empty())
	view.hover_at(_over(3, 4))
	assert_eq(int(view.face_state(1, 2)["value"]), 3, "der Geist zog weiter")
	assert_true(view.bay_state(1)["ghost"].is_empty())
	assert_false(view.bay_state(3)["ghost"].is_empty())
	# Heften, dann über den Leser wieder lösen: der Geist folgt erneut.
	view.click(_over(3, 4))
	assert_eq(view.plan().size(), 1)
	assert_true(view.click(view.window_rect(view.reader_of(a.pack_uid)).get_center()))
	assert_eq(view.active_uid(), a.pack_uid)
	assert_true(view.plan().is_empty(), "gelöst")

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

func test_the_matrix_numbers_the_dice_of_its_block() -> void:
	var matrix := view.get_node("Matrix") as BlockSummaryView
	assert_eq(matrix.first_number, 7, "Block 2 zeigt die Würfel 7-12")
	view.show_block(3)
	assert_eq(matrix.first_number, 19)

func test_a_hovered_pool_block_takes_over_the_matrix() -> void:
	var matrix := view.get_node("Matrix") as BlockSummaryView
	view.peek_block(4)
	assert_eq(view.matrix_row(), 4)
	assert_eq(matrix.first_number, 25)
	assert_eq(matrix.shown_dice()[0], run.owned_pool[24])
	view.peek_block(-1)
	assert_eq(view.matrix_row(), 1)
	assert_eq(matrix.first_number, 7)
	assert_eq(matrix.shown_dice()[0], view.shown_dice()[0])

func _matrix_pixel(seat: int, digit: int) -> Vector2:
	var matrix := view.get_node("Matrix") as BlockSummaryView
	return view.matrix_rect().position + matrix.cell_rect(seat, digit).get_center()

func test_a_matrix_cell_lights_its_faces() -> void:
	var die := run.owned_pool[view.block_row() * 6 + 5]
	for face in 6:
		die.faces[face] = [5, 15, 4, 235, 1, 50][face]
	view.show_block(0)
	view.show_block(1)
	view.hover_at(_matrix_pixel(5, 5))
	assert_eq(view.bay_state(5)["linked"], [0, 1, 3] as Array[int], "jede Seite mit End-Ziffer 5")
	for slot in 5:
		assert_true((view.bay_state(slot)["linked"] as Array).is_empty(), "nur dieser Würfel")
	var matrix := view.get_node("Matrix") as BlockSummaryView
	assert_true(matrix.cell_hovered())
	view.hover_at(_matrix_pixel(5, 9))
	assert_true((view.bay_state(5)["linked"] as Array).is_empty(), "eine leere Zelle meint keine Seite")
	view.hover_at(_matrix_pixel(5, 5))
	view.clear_link()
	assert_true((view.bay_state(5)["linked"] as Array).is_empty())
	assert_false(matrix.cell_hovered())

func test_a_face_lights_its_matrix_cell() -> void:
	var die := run.owned_pool[view.block_row() * 6 + 2]
	die.faces[4] = 238
	view.show_block(0)
	view.show_block(1)
	var matrix := view.get_node("Matrix") as BlockSummaryView
	view.hover_cell(2, 4)
	assert_eq(matrix.hovered_row(), 2)
	assert_eq(matrix.hovered_digit(), 8)
	assert_true((view.bay_state(2)["linked"] as Array).is_empty(), "die Platten bleiben ruhig")
	view.peek_block(4)
	assert_false(matrix.cell_hovered(), "ein fremder Block in der Matrix hat keine Verbindung")
	view.peek_block(-1)
	assert_true(matrix.cell_hovered())
	view.hover_cell(-1, -1)
	assert_false(matrix.cell_hovered())
