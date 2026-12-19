extends GutTest
## Die PRÄGEBANK als Fenster: zwei Bretter, Layout, Leser, Hand, Andocken, Spiegel, Plan, Vorschau, Zeremonie.

## Der Vorrat im Spiel (1280 × 720, Würfel 0,96).
const POOL := Rect2(2916.4, 1994.8, 664.2, 551.2)
const U := 5.042
## Die Würfelkante im Spiel (1,92 Welt × 37,5 px).
const EDGE := 72.0

var run: GameRun
var view: PressBenchView

func before_each() -> void:
	run = GameRun.new_run()
	run.energy = 3
	var pool: Array[DieDefinition] = []
	for i in 30:
		pool.append(DieDefinition.fixed(3, "fest %d" % i))
	run.owned_pool = pool
	run.round_number = 2  # die Bank trägt die Blöcke 1 und 2
	view = PressBenchView.new()
	add_child_autofree(view)
	view.place(POOL, U, 0.0, EDGE)
	view.set_run(run)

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

func _over(col: int, row: int, board := 0) -> Vector2:
	return view.board_cell_rect(Vector2i(col, row), board).get_center()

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
	for board in 2:
		assert_almost_eq(view.board_rect_of(board).size.x, pitch * 6.0, 0.01, "ohne Spaltenfuge")
		for col in 6:
			var bay := PressBenchView.bay_of(board, col)
			assert_almost_eq(view.net_rect(bay).size.x, pitch, 0.01)
			assert_almost_eq(view.net_rect(bay).size.y, pitch * 6.0, 0.01)
			for row in 6:
				var hit := view.cell_at(_over(col, row, board))
				assert_eq(int(hit["board"]), board)
				assert_eq(int(hit["die"]), col)
				assert_eq(int(hit["face"]), int(DieNet.LINE[row]))
	assert_almost_eq(view.board_cell_rect(Vector2i(1, 0)).position.x,
		view.board_cell_rect(Vector2i(0, 0)).end.x, 0.01, "Kante an Kante")

func test_two_boards_stand_side_by_side_with_a_narrow_gap() -> void:
	var a := view.board_rect_of(0)
	var b := view.board_rect_of(1)
	var gap := b.position.x - a.end.x
	assert_gt(gap, 0.0, "eine Fuge")
	assert_lt(gap, view.cell_size() * 0.5, "schmal")
	assert_almost_eq(a.position.y, b.position.y, 0.01, "auf einer Höhe")
	assert_true(view.board_rect().grow(0.01).encloses(a.merge(b)))
	var readers := view.window_rect(0).merge(view.window_rect(PressBenchView.READERS - 1))
	assert_almost_eq(readers.get_center().x, view.board_rect().get_center().x, 0.01,
		"die Leser mittig unter beiden")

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

# --- Entladen (Taste nur mit dem Entlader) -------------------------------------------------------------

func test_the_plan_carries_only_board_soul_and_clamp() -> void:
	var a := _card(StampNet.value_cell(1))
	assert_true(_dock_on_board(a, 0, 0))
	var plan := view.plan()
	assert_eq(plan.size(), 1)
	assert_eq(String(plan[0]["seat"]), GameRun.PRESS_SEAT_BOARD)
	assert_false(plan[0].has("mode"), "der Weg ist ein Schalter der Prägung, kein Feld")
	assert_false(view.discharge, "die Bank prägt genau")
	assert_false(bool(view.reader_state(0)["discharge"]))
	assert_eq(view.discharge_count(), 0)

func test_the_discharge_key_turns_the_whole_plan() -> void:
	run.rig.add(Expansion.ENTLADER)
	view.queue_redraw()
	var card := _card(StampNet.value_cell(1), 2)
	assert_true(_dock_on_board(card, 0, 0))
	assert_true(view.click(view.discharge_rect().get_center()))
	assert_true(view.discharge)
	assert_eq(view.plan_error(), "")
	assert_eq(view.plan().size(), 1)
	assert_false((view.plan()[0] as Dictionary).has("col"), "ohne Lage")
	assert_eq(view.discharge_count(), run.discharge_shots(card))
	assert_true(bool(view.reader_state(0)["discharge"]), "die Leser leuchten violett")
	assert_true(view.discharge_line().contains("1 Energie"), "1 Energie je Stempel")
	assert_true((view.bay_state(0, 0)["pins"] as Array).is_empty(), "kein Abdruck auf dem Brett")
	assert_eq(view.reserved_uids(), [card.pack_uid] as Array[int], "der Stempel bleibt im Leser")
	assert_true(view.click(view.discharge_rect().get_center()))
	assert_false(view.discharge, "zurück auf genau")

func test_the_discharge_key_is_hidden_without_the_expansion() -> void:
	assert_false(view.discharge_available())
	assert_eq(view.hit_at(view.discharge_rect().get_center()), {})
	assert_false(view.set_discharge(true))
	assert_false(view.discharge)
	assert_eq(view.deny_reason(), "no_discharge")

func test_a_plugged_soul_locks_the_discharge_key() -> void:
	run.rig.add(Expansion.ENTLADER)
	var soul := run.grant_pack(Pack.essence_card(Essence.NEON))
	assert_true(view.pick_up(soul.pack_uid))
	assert_eq(view.discharge_lock(), GameRun.PRESS_SOUL_PRECISE_ONLY)
	assert_false(view.set_discharge(true))
	assert_false(view.discharge)
	assert_eq(view.deny_reason(), GameRun.PRESS_SOUL_PRECISE_ONLY, "die Abweisung nennt den Grund")

func test_the_discharge_key_resets_after_a_press() -> void:
	run.rig.add(Expansion.ENTLADER)
	var card := _card(StampNet.value_cell(1), 1)
	view.pick_up(card.pack_uid)
	assert_true(view.set_discharge(true))
	assert_true(view.held().is_empty(), "entladen kennt keinen Geist")
	assert_true(view.request_press())
	var result := run.press_cards(view.plan(), _rng(), view.discharge)
	assert_false(result.is_empty())
	view.play_steps(result["steps"])
	assert_false(view.discharge, "nach dem Prägen wieder genau")
	assert_true(view.discharging(), "die Zeremonie entlädt")
	view.skip()
	assert_false(view.discharging())

func test_bench_has_no_mode_key() -> void:
	assert_false(view.has_method("mode_rect"))
	assert_false(view.has_method("set_discharge_uids"))

func test_the_bench_takes_four_stamps_at_most() -> void:
	for i in GameRun.PRESS_READERS:
		assert_true(_dock_on_board(_card(StampNet.value_cell(1)), i, 0), "Stempel %d" % i)
	var fourth := _card(StampNet.value_cell(1))
	assert_false(view.pick_up(fourth.pack_uid), "ein fünfter wird abgewiesen")
	assert_true(view.held().is_empty())
	assert_eq(view.deny_reason(), "readers")
	assert_ne(String(PressBenchView.ERROR_TEXTS.get("readers", "")), "")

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
	assert_eq(view.bay_state(0, 1)["pins"], [], "seine Heftung auch")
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
	assert_eq(String(plan[1]["seat"]), GameRun.PRESS_SEAT_BOARD)
	assert_eq(view.plan_error(), "")
	assert_true(view.plan_ready())

func test_docked_stamp_shows_the_result_in_its_tint() -> void:
	var a := _card(StampNet.value_cell(2))
	_dock_on_board(a, 1, 2)
	for board in 2:
		var state := view.face_state(board, 1, 2)
		assert_eq(int(state["value"]), 5, "3 + 2 unter dem Stempel, auf beiden Brettern")
		assert_true(bool(state["changed"]))
		assert_eq(state["under"], StampStoreView.pack_tint(a))
		assert_eq(view.bay_state(board, 1)["pins"][0]["faces"], [int(DieNet.LINE[2])])
		assert_true(view.face_state(board, 0, 2)["under"] == null)

## Der aktive Stempel zeigt unter dem Zeiger Geist und Ergebnis; gebucht und geheftet ist nichts.
func test_a_held_stamp_previews_under_the_pointer() -> void:
	var a := _card(StampNet.value_cell(2))
	view.pick_up(a.pack_uid)
	view.hover_at(_over(1, 2))
	assert_eq(int(view.face_state(0, 1, 2)["value"]), 5, "die Vorschau unter dem Geist")
	assert_eq(int(view.face_state(1, 1, 2)["value"]), 5, "und auf dem Spiegel")
	var ghost: Dictionary = view.bay_state(0, 1)["ghost"]
	assert_eq(ghost["faces"], [int(DieNet.LINE[2])])
	assert_true(bool(ghost["valid"]))
	assert_false(bool(ghost["mirror"]))
	var mirror: Dictionary = view.bay_state(1, 1)["ghost"]
	assert_eq(mirror["faces"], [int(DieNet.LINE[2])], "der Spiegel-Geist liegt gleich")
	assert_true(bool(mirror["mirror"]))
	assert_true(view.bay_state(0, 1)["pins"].is_empty(), "noch nicht geheftet")
	assert_true(view.plan().is_empty())
	view.hover_at(_over(3, 4, 1))
	assert_eq(int(view.face_state(0, 1, 2)["value"]), 3, "der Geist zog weiter")
	assert_true(view.bay_state(0, 1)["ghost"].is_empty())
	assert_true(bool(view.bay_state(0, 3)["ghost"]["mirror"]), "nun ist Brett A der Spiegel")
	assert_false(bool(view.bay_state(1, 3)["ghost"]["mirror"]))
	# Heften (auf Brett B geklickt, gilt beiden), dann über den Leser wieder lösen.
	view.click(_over(3, 4, 1))
	assert_eq(view.plan().size(), 1)
	assert_eq(int(view.plan()[0]["col"]), 3)
	assert_false(view.bay_state(0, 3)["pins"].is_empty(), "die Heftung liegt auf beiden")
	assert_false(view.bay_state(1, 3)["pins"].is_empty())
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

func test_new_blocks_send_everything_home() -> void:
	var a := _card(StampNet.value_cell(2))
	_dock_on_board(a, 1, 2)
	var returned: Array = []
	view.card_returned.connect(func(uid: int) -> void: returned.append(uid))
	assert_false(view.sync_rows(), "dieselbe Runde, dieselben Blöcke")
	run.round_number = 3
	assert_true(view.sync_rows())
	assert_eq(view.rows(), [2, 3] as Array[int])
	assert_eq(returned, [a.pack_uid])
	assert_true(view.laid().is_empty())

func test_a_block_swap_keeps_the_rows() -> void:
	run.swap_blocks(1, 4)
	assert_false(view.sync_rows(), "die Bank zeigt Reihen, keine Blöcke")
	assert_eq(int(view.bay_state(0, 0)["index"]), 6)

func test_a_soul_pins_on_one_board_only() -> void:
	var soul := run.grant_pack(Pack.essence_card(Essence.NEON))
	view.pick_up(soul.pack_uid)
	var socket := view.socket_rect(PressBenchView.bay_of(1, 4)).get_center()
	view.hover_at(socket)
	assert_eq(String(view.held()["over"]), "soul")
	assert_eq(int(view.held()["board"]), 1)
	assert_true(view.click(socket))
	var plan := view.plan()
	assert_eq(plan.size(), 1)
	assert_eq(int(plan[0]["die"]), 2 * 6 + 4, "Block 2, Würfel 5")
	assert_eq(int(plan[0]["block"]), 1)
	assert_false(view.bay_state(1, 4)["soul_pin"].is_empty())
	assert_true(view.bay_state(0, 4)["soul_pin"].is_empty(), "die Seele spiegelt nicht")
	assert_eq((view.shown_dice()[PressBenchView.bay_of(1, 4)] as DieDefinition).essence_id, Essence.NEON)
	assert_eq((view.shown_dice()[4] as DieDefinition).essence_id, "")

func test_a_short_pool_lays_one_board() -> void:
	var pool: Array[DieDefinition] = []
	for i in 4:
		pool.append(DieDefinition.fixed(3, "fest %d" % i))
	run.owned_pool = pool
	view.sync_rows()
	assert_eq(view.rows(), [0] as Array[int])
	assert_true(view.bay_state(1, 0).is_empty(), "Brett B bleibt leer")
	var card := _card(StampNet.value_cell(2), 1, BossStamp.LINIE3)
	view.pick_up(card.pack_uid)
	view.hover_at(_over(3, 2))
	assert_false(bool(view.held()["valid"]), "nur wo Würfel liegen")
	view.hover_at(_over(1, 2))
	assert_true(bool(view.held()["valid"]))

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
	var result := run.press_cards(view.plan(), _rng())
	assert_false(result.is_empty())
	var done := [false]
	view.play_steps(result["steps"], func() -> void: done[0] = true)
	assert_true(view.ceremony_running())
	assert_eq(view.ceremony_progress(), Vector2i(0, 1), "ein Schlag trifft beide Bretter")
	assert_eq(view.laid().size(), 1, "der Stempel liegt während der Zeremonie")
	assert_eq(int(view.face_state(0, 1, 2)["value"]), 3, "der alte Stand bis zum Einschlag")
	view.click(Vector2(1, 1))
	assert_false(view.ceremony_running(), "ein Klick springt ans Ende")
	assert_true(done[0])
	assert_true(view.laid().is_empty())
	assert_eq(int(view.face_state(0, 1, 2)["value"]), 5, "der gebuchte Stand")
	assert_eq(int(view.face_state(1, 1, 2)["value"]), 5, "auf beiden")

func test_both_boards_strike_in_one_beat() -> void:
	var a := _card(StampNet.value_cell(2))
	_dock_on_board(a, 1, 2)
	view.request_press()
	var result := run.press_cards(view.plan(), _rng())
	var hits: Array = []
	view.struck.connect(func(bay: int, face: int) -> void: hits.append([bay, face]))
	view.play_steps(result["steps"])
	view._process(PressBenchView.PRECISE_STEP * 0.5)
	var face := int(DieNet.LINE[2])
	assert_eq(hits, [[1, face], [7, face]], "Brett A und B zugleich")
	assert_eq(int(view.face_state(1, 1, 2)["value"]), 5)

func test_ceremony_time_is_capped() -> void:
	var steps: Array = []
	for i in 40:
		steps.append({"mode": GameRun.PRESS_BLIND})
	assert_true(PressBenchView.ceremony_time(steps) <= PressBenchView.BLIND_BUDGET + 1.0)

func test_digits_toggle() -> void:
	assert_true(view.click(view.digits_rect().get_center()))
	assert_true(view.digits_only())
	assert_true(bool(view.bay_state(0, 0)["digits"]))

func test_press_title_counts_presses() -> void:
	assert_eq(view.press_title(), PressBenchView.PRESS_TEXT if run.press_limit() == 1
		else PressBenchView.PRESS_COUNT_TEXT % [run.presses_this_round + 1, run.press_limit()])

func test_the_matrix_numbers_the_dice_of_its_block() -> void:
	var matrix := view.get_node("Matrix") as BlockSummaryView
	assert_eq(matrix.first_number, 7, "Block 2 zeigt die Würfel 7-12")
	view.hover_at(_over(0, 0, 1))
	assert_eq(matrix.first_number, 13, "über Brett B zeigt sie dessen Block")
	run.round_number = 4
	view.sync_rows()
	assert_eq(matrix.first_number, 19)

func test_a_hovered_pool_block_takes_over_the_matrix() -> void:
	var matrix := view.get_node("Matrix") as BlockSummaryView
	view.hover_block(4)
	assert_eq(view.matrix_row(), 4)
	assert_eq(matrix.first_number, 25)
	assert_eq(matrix.shown_dice()[0], run.owned_pool[24])
	view.hover_block(-1)
	assert_eq(view.matrix_row(), 1)
	assert_eq(matrix.first_number, 7)
	assert_eq(matrix.shown_dice()[0], view.shown_dice()[0])

func _matrix_pixel(seat: int, digit: int) -> Vector2:
	var matrix := view.get_node("Matrix") as BlockSummaryView
	return view.matrix_rect().position + matrix.cell_rect(seat, digit).get_center()

func test_a_matrix_cell_lights_its_faces() -> void:
	var die := run.owned_pool[view.row_of(0) * 6 + 5]
	for face in 6:
		die.faces[face] = [5, 15, 4, 235, 1, 50][face]
	view.clear()
	view.hover_at(_matrix_pixel(5, 5))
	assert_eq(view.bay_state(0, 5)["linked"], [0, 1, 3] as Array[int], "jede Seite mit End-Ziffer 5")
	for slot in 5:
		assert_true((view.bay_state(0, slot)["linked"] as Array).is_empty(), "nur dieser Würfel")
	assert_true((view.bay_state(1, 5)["linked"] as Array).is_empty(), "nur dieses Brett")
	var matrix := view.get_node("Matrix") as BlockSummaryView
	assert_true(matrix.cell_hovered())
	view.hover_at(_matrix_pixel(5, 9))
	assert_true((view.bay_state(0, 5)["linked"] as Array).is_empty(), "eine leere Zelle meint keine Seite")
	view.hover_at(_matrix_pixel(5, 5))
	view.clear_link()
	assert_true((view.bay_state(0, 5)["linked"] as Array).is_empty())
	assert_false(matrix.cell_hovered())

func test_a_face_lights_its_matrix_cell() -> void:
	var die := run.owned_pool[view.row_of(0) * 6 + 2]
	die.faces[4] = 238
	view.clear()
	var matrix := view.get_node("Matrix") as BlockSummaryView
	view.hover_cell(0, 2, 4)
	assert_eq(matrix.hovered_row(), 2)
	assert_eq(matrix.hovered_digit(), 8)
	assert_true((view.bay_state(0, 2)["linked"] as Array).is_empty(), "die Platten bleiben ruhig")
	view.hover_block(4)
	assert_false(matrix.cell_hovered(), "ein fremder Block in der Matrix hat keine Verbindung")
	view.hover_block(-1)
	assert_true(matrix.cell_hovered())
	view.hover_cell(0, -1, -1)
	assert_false(matrix.cell_hovered())
