extends GutTest
## Die PRÄGEBANK als Fenster: das Brett, Layout, Leser, Hand, Andocken, Plan, Vorschau, Zeremonie.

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
	run.bench_block = 1  # die Bank trägt Block 1 (Würfel 7-12)
	view = PressBenchView.new()
	add_child_autofree(view)
	view.place(POOL, U, EDGE)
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

## Der Joker ist vorher scharf, wenn der eigene Platz schon trägt.
func _plug(uid: int) -> bool:
	if not view.reserved_uids().has(uid):
		view.set_armed(view.readers()[view.target_of(run.pack_by_uid(uid))] >= 0)
	return view.pick_up(uid)

func _rng(seed_value := 3) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	return rng

func _over(col: int, row: int, board := 0) -> Vector2:
	return view.board_cell_rect(Vector2i(col, row), board).get_center()

## Hand nehmen, über (col, row) führen, andocken.
func _dock_on_board(pack: Pack, col: int, row: int) -> bool:
	_plug(pack.pack_uid)
	view.hover_at(_over(col, row))
	return view.click(_over(col, row))

func test_a_double_click_zooms_only_where_a_click_does_nothing() -> void:
	var gap := view.info_rect().get_center()
	assert_true(view.takes_zoom(_over(2, 2)), "leeres Brett")
	assert_true(view.takes_zoom(gap), "Info-Schirm")
	for rect in [view.press_rect(), view.digits_rect(), view.done_rect(), view.seat_rect(0)]:
		assert_false(view.takes_zoom(rect.get_center()), "Taste oder Leser")
	var pack := _card(StampNet.value_cell(2))
	_plug(pack.pack_uid)
	assert_false(view.takes_zoom(_over(2, 2)), "hier wird gesetzt")
	assert_true(view.takes_zoom(gap), "neben dem Brett geht es auch mit Stempel zurück")
	assert_true(view.click(_over(2, 2)))
	assert_false(view.takes_zoom(_over(2, 2)), "der gesetzte Stempel")

func test_the_idle_screen_names_the_way_between_the_zoom_steps() -> void:
	view.show_idle_info()
	assert_eq(view.info_view().action_text(), PressBenchView.ZOOM_IN_TEXT)
	view.zoomed = true
	view.show_idle_info()
	assert_eq(view.info_view().action_text(), PressBenchView.ZOOM_OUT_TEXT)

# --- Layout --------------------------------------------------------------------------------

func test_the_case_holds_board_matrix_info_and_keys_side_by_side() -> void:
	var case := view.part_rect("bench")
	var row: Array[Rect2] = [view.board_rect(), view.matrix_rect(), view.info_rect()]
	for i in row.size():
		assert_true(case.encloses(row[i]), "Teil %d im Gehäuse" % i)
		if i > 0:
			assert_gt(row[i].position.x, row[i - 1].end.x, "Teil %d daneben" % i)
			assert_lt(row[i].position.x - row[i - 1].end.x, EDGE, "und dicht daran")
	var keys: Array[Rect2] = [view.press_rect(), view.digits_rect(), view.done_rect()]
	for i in keys.size():
		assert_gt(keys[i].position.y, view.info_rect().end.y, "unter dem Schirm")
		assert_almost_eq(keys[i].position.y, keys[0].position.y, 0.01, "EINE Zeile")
		assert_true(case.encloses(keys[i]))
	assert_gt(keys[0].size.x, keys[1].size.x, "ANWENDEN ist die breite Taste")

func test_the_cross_lies_under_the_board() -> void:
	var cross := view.cross_rect()
	assert_gt(cross.position.y, view.part_rect("bench").end.y)
	for k in PressBenchView.READERS:
		var quarter := view.reader_rect(k)
		for part: Rect2 in [view.head_rect(k), view.inlet_rect(k), view.seat_rect(k), view.merge_rect(k)]:
			assert_true(quarter.grow(0.01).encloses(part), "Platz %d" % k)
		assert_true(view.inlet_rect(k).encloses(view.seat_rect(k)))
		assert_false(view.inlet_rect(k).intersects(view.merge_rect(k)))
		for other in range(k):
			assert_false(quarter.intersects(view.reader_rect(other)))
	assert_lt(view.reader_rect(0).position.x, view.reader_rect(1).position.x)
	assert_lt(view.reader_rect(0).position.y, view.reader_rect(2).position.y)

func test_a_block_says_whether_it_can_be_chosen() -> void:
	assert_true(bool(view.block_state(1)["selected"]), "Block 2 liegt auf")
	assert_true(bool(view.block_state(2)["enabled"]))
	view.choice_locked = true
	assert_false(bool(view.block_state(2)["enabled"]), "die Etappe läuft")

func test_done_reports_itself() -> void:
	var heard := [0]
	view.done_pressed.connect(func() -> void: heard[0] += 1)
	assert_true(view.click(view.done_rect().get_center()))
	assert_eq(heard[0], 1)

func test_rise_lifts_the_bench_top_to_the_pool_frame() -> void:
	var raised := PressBenchView.layout(POOL, U, EDGE, 34.5)
	assert_almost_eq((raised["bench"] as Rect2).position.y, view.part_rect("bench").position.y - 34.5, 0.01)

func test_board_is_one_even_grid_of_die_edges() -> void:
	var pitch := EDGE * DieBloom.LINE_PITCH
	assert_almost_eq(view.cell_size(), pitch, 0.01, "Zelle = Würfelkante samt Luft")
	assert_gt(view.cell_size(), EDGE, "die Platten stehen mit Luft")
	for board in PressBenchView.BOARDS:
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

func test_one_board_fills_the_sockel_and_centers_the_readers() -> void:
	assert_eq(PressBenchView.BOARDS, 1)
	var a := view.board_rect_of(0)
	assert_almost_eq(view.board_rect().size.x, a.size.x, 0.01, "ein Brett, keine Fuge")
	assert_almost_eq(view.board_rect().position.x, a.position.x, 0.01)

# --- Die vier Plätze und der scharfe Joker ---------------------------------------------------------

func test_each_kind_goes_to_its_slot_and_special_to_the_joker() -> void:
	var packs: Array[Pack] = [Pack.number_pack(), Pack.material_pack(), Pack.essence_card(Essence.NEON), Pack.catalyst(Pack.CATALYST_GROUND)]
	for k in packs.size():
		assert_eq(view.target_of(packs[k]), k)
	view.set_armed(true)
	for pack in packs:
		assert_eq(view.target_of(pack), PressBenchView.JOKER, "scharf nimmt er jede Art")

func test_the_armed_joker_takes_one_stamp_of_any_kind() -> void:
	var soul := run.grant_pack(Pack.essence_card(Essence.NEON))
	var number := _card(StampNet.value_cell(1))
	assert_true(view.click(view.seat_rect(PressBenchView.JOKER).get_center()))
	assert_true(view.armed)
	assert_true(bool(view.reader_state(PressBenchView.JOKER)["armed"]))
	assert_true(view.pick_up(soul.pack_uid))
	assert_false(view.armed, "nach einem Stempel ist Schluß")
	assert_eq(view.readers(), [-1, -1, -1, soul.pack_uid] as Array[int])
	view.set_armed(true)
	assert_true(view.pick_up(number.pack_uid))
	assert_eq(view.readers(), [-1, -1, -1, number.pack_uid] as Array[int], "voll heißt Tausch")

func test_arming_ends_on_a_second_click_a_new_block_and_clear() -> void:
	var at := view.seat_rect(PressBenchView.JOKER).get_center()
	view.click(at)
	view.click(at)
	assert_false(view.armed)
	view.click(at)
	run.bench_block = 2
	view.sync_rows()
	assert_false(view.armed, "ein anderer Block")
	view.click(at)
	view.clear()
	assert_false(view.armed)

func test_a_full_slot_dims_its_store_until_the_joker_is_armed() -> void:
	var a := _card(StampNet.value_cell(2))
	assert_false(view.store_dimmed(0))
	view.pick_up(a.pack_uid)
	assert_true(view.store_dimmed(0))
	assert_false(view.store_dimmed(1))
	view.set_armed(true)
	assert_false(view.store_dimmed(0), "scharf sind alle hell")

func test_the_merge_keys_report_their_sort() -> void:
	var heard: Array = []
	view.stop_pressed.connect(func(shelf: String, rarity: int) -> void: heard.append([shelf, rarity]))
	view.merge_pressed.connect(func(sorts: Array[String]) -> void: heard.append(sorts))
	view.click(view.count_rect(1, Pack.RARITY_RARE).get_center())
	assert_eq(heard, [[Engraving.CATEGORY_MATERIAL, Pack.RARITY_RARE]])
	view.click(view.merge_rect(0).get_center())
	view.click(view.merge_all_rect().get_center())
	assert_eq(heard.size(), 1, "ohne Ware schlafen die Tasten")
	view.goods = {Engraving.CATEGORY_NUMBER: {"counts": [3, 0, 0, 0, 0], "stop": Pack.RARITY_RARE, "ready": true}}
	view.all_ready = true
	view.click(view.merge_rect(0).get_center())
	view.click(view.merge_all_rect().get_center())
	assert_eq(heard[1], [Engraving.CATEGORY_NUMBER])
	assert_eq(heard[2], GameRun.MERGE_SORTS)

func test_a_tap_into_a_full_slot_swaps() -> void:
	var a := _card(StampNet.value_cell(2))
	var b := _card(StampNet.value_cell(1))
	view.pick_up(a.pack_uid)
	var returned: Array = []
	view.card_returned.connect(func(uid: int) -> void: returned.append(uid))
	assert_true(view.pick_up(b.pack_uid))
	assert_eq(returned, [a.pack_uid], "der alte fliegt heim")
	assert_eq(view.readers(), [b.pack_uid, -1, -1, -1] as Array[int])

# --- Hand und Andocken ----------------------------------------------------------------------

func test_pick_up_takes_the_card_into_the_hand() -> void:
	var a := _card(StampNet.value_cell(2))
	assert_true(_plug(a.pack_uid))
	assert_eq(int(view.held()["uid"]), a.pack_uid)
	assert_true(view.reserved_uids().has(a.pack_uid))
	assert_false(_plug(a.pack_uid), "liegt schon in der Hand")
	var b := _card(StampNet.value_cell(1))
	var returned: Array = []
	view.card_returned.connect(func(uid: int) -> void: returned.append(uid))
	assert_true(_plug(b.pack_uid))
	assert_true(returned.is_empty(), "die alte bleibt in ihrem Leser stecken")
	assert_eq(view.active_uid(), b.pack_uid, "der zuletzt gesteckte ist aktiv")
	assert_eq(view.reader_of(a.pack_uid), 0)
	assert_eq(view.reader_of(b.pack_uid), PressBenchView.JOKER)
	assert_true(view.plan().is_empty(), "ohne Lage prägt keiner")
	assert_true(view.click(view.seat_rect(0).get_center()), "ein Klick aufs Fenster macht ihn aktiv")
	assert_eq(view.active_uid(), a.pack_uid)
	assert_eq(view.reader_of(a.pack_uid), 0, "er behält seinen Leser")

func test_empty_card_cannot_be_held() -> void:
	var empty := _card(StampNet.value_cell(1))
	empty.charges = 0
	assert_false(_plug(empty.pack_uid))

func test_hand_follows_the_pointer_and_docks_on_click() -> void:
	var card := _card(StampNet.value_cell(2), 1, BossStamp.LINIE3)
	_plug(card.pack_uid)
	var h := view.held()
	assert_eq(String(h["over"]), "board", "gewählt liegt er sofort auf dem Brett")
	assert_eq((h["cells"] as Array).size(), 3)
	view.hover_at(_over(2, 2))
	var left := view.board_cell_rect(Vector2i(0, 4)).get_center() - Vector2(view.cell_size() * 3.0, 0.0)
	view.hover_at(left)
	assert_eq(view.nearest_cell(left), Vector2i(0, 4))
	assert_true((view.held()["cells"] as Array).has(Vector2i(0, 4)), "außerhalb liegt er am nächsten Rand")
	view.click(left)
	assert_true(view.laid().is_empty(), "neben dem Brett dockt nichts")
	view.hover_at(Vector2(-1e9, -1e9))
	assert_true((view.held()["cells"] as Array).has(Vector2i(0, 4)), "ist der Zeiger fort, bleibt er liegen")
	view.hover_at(_over(2, 2))
	assert_true(view.laid().is_empty())
	h = view.held()
	assert_true(bool(h["valid"]))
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
	_plug(card.pack_uid)
	view.hover_at(_over(2, 2))
	var before: Array = view.held()["cells"]
	assert_true(view.can_rotate())
	view.rotate(1)
	assert_ne(view.held()["cells"], before)
	assert_eq(int(view.held()["turns"]), 1)

func test_the_board_edge_stops_the_shape() -> void:
	var card := _card(StampNet.value_cell(2), 1, BossStamp.LINIE3)
	_plug(card.pack_uid)
	for turns in 2:
		for at: Vector2i in [Vector2i(5, 2), Vector2i(0, 0), Vector2i(5, 5), Vector2i(0, 5)]:
			view.hover_at(_over(at.x, at.y))
			var cells: Array = view.held()["cells"]
			assert_eq(cells.size(), 3, "die ganze Form bleibt auf dem Brett")
			for field: Vector2i in cells:
				assert_true(BossStamp.on_board(field), "%s im Brett" % field)
			assert_true(bool(view.held()["valid"]))
		view.rotate(1)
	assert_true(view.click(_over(5, 5)))
	assert_eq(view.laid().size(), 1, "am Rand dockt er, wo er steht")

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
	assert_true(view.right_click(view.seat_rect(view.reader_of(a.pack_uid)).get_center()),
		"ein Rechtsklick auf sein Fenster wirft ihn aus")
	assert_eq(returned, [a.pack_uid])
	assert_true(view.laid().is_empty())

func test_right_click_over_board_turns_over_a_reader_ejects() -> void:
	var a := _card(StampNet.value_cell(2), 1, BossStamp.LINIE3)
	_plug(a.pack_uid)
	assert_true(view.right_click(_over(2, 2)))
	assert_eq(int(view.held()["turns"]), 1, "über dem Brett dreht er")
	var returned: Array = []
	view.card_returned.connect(func(uid: int) -> void: returned.append(uid))
	assert_true(view.right_click(view.seat_rect(0).get_center()))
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
	ExpansionRig.ENABLED = true
	view.place(POOL, U, EDGE)
	ExpansionRig.ENABLED = false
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
	assert_true(_plug(soul.pack_uid))
	assert_eq(view.discharge_lock(), GameRun.PRESS_SOUL_PRECISE_ONLY)
	assert_false(view.set_discharge(true))
	assert_false(view.discharge)
	assert_eq(view.deny_reason(), GameRun.PRESS_SOUL_PRECISE_ONLY, "die Abweisung nennt den Grund")

func test_the_discharge_key_resets_after_a_press() -> void:
	run.rig.add(Expansion.ENTLADER)
	var card := _card(StampNet.value_cell(1), 1)
	_plug(card.pack_uid)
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
	var material := Pack.material_pack()
	material.charges = 1
	assert_true(_dock_on_board(_card(StampNet.value_cell(1)), 0, 0))
	assert_true(_dock_on_board(run.grant_pack(material), 1, 0))
	assert_true(_dock_on_board(run.grant_pack(Pack.essence_card(Essence.NEON)), 2, 0))
	assert_true(_dock_on_board(_card(StampNet.value_cell(1)), 3, 0))
	assert_false(view.readers().has(-1), "alle vier Plätze tragen")
	assert_eq(view.plan().size(), GameRun.PRESS_READERS)
	assert_eq(view.plan_error(), "")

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

## Ein Stempel, der noch keinen Platz hat, hält ANWENDEN auf: sonst verfiele die Prägung ohne ihn.
func test_a_stamp_without_a_place_blocks_the_press() -> void:
	var a := _card(StampNet.value_cell(2))
	var b := _card(StampNet.value_cell(1))
	_dock_on_board(a, 1, 2)
	_plug(b.pack_uid)
	assert_false(view.plan_ready(), "b liegt noch in der Hand")
	assert_false(view.request_press())
	assert_eq(view.deny_reason(), "unplaced")
	assert_gt(float(view.reader_state(view.reader_of(b.pack_uid))["deny"]), 0.0, "sein Leser blinkt")
	assert_eq(float(view.reader_state(view.reader_of(a.pack_uid))["deny"]), 0.0)
	view.activate(a.pack_uid)
	assert_eq(view.unplaced_uids().size(), 2, "auch ein geparkter zählt")
	view.eject(b.pack_uid)
	assert_true(view.click(_over(1, 2)))
	assert_true(view.plan_ready(), "herausgezogen hält er nichts auf")

func test_the_matrix_compares_with_the_booked_block() -> void:
	var matrix := view.get_node("Matrix") as BlockSummaryView
	_dock_on_board(_card(StampNet.value_cell(2)), 1, 2)
	assert_eq(matrix.cell(1, 5)["kind"], "comes", "3 + 2")
	assert_eq(matrix.cell(1, 3)["kind"], "goes")

func test_the_target_slot_answers_the_store() -> void:
	var soul := Pack.essence_card(Essence.NEON)
	view.point_at_store(soul)
	assert_true(bool(view.reader_state(2)["next"]), "ihr Platz")
	assert_false(bool(view.reader_state(0)["next"]))
	view.point_at_store(null)
	assert_false(bool(view.reader_state(2)["next"]))

func test_the_print_lamp_goes_out_with_the_print() -> void:
	assert_eq(view.print_lamp(1), 1)
	run.pressed_blocks.append(1)
	assert_eq(view.print_lamp(1), 0)
	assert_false(bool(view.tag_state()["free"]))
	assert_eq(String(view.tag_state()["text"]), "2")
	assert_eq(view.print_lamp(run.block_count()), -1, "ein Block, den es nicht gibt")

func test_docked_stamp_shows_the_result_in_its_tint() -> void:
	var a := _card(StampNet.value_cell(2))
	_dock_on_board(a, 1, 2)
	for board in PressBenchView.BOARDS:
		var state := view.face_state(board, 1, 2)
		assert_eq(int(state["value"]), 5, "3 + 2 unter dem Stempel")
		assert_true(bool(state["changed"]))
		assert_eq(state["under"], StampStoreView.pack_tint(a))
		assert_eq(view.bay_state(board, 1)["pins"][0]["faces"], [int(DieNet.LINE[2])])
		assert_true(view.face_state(board, 0, 2)["under"] == null)

## Der aktive Stempel zeigt unter dem Zeiger Geist und Ergebnis; gebucht und geheftet ist nichts.
func test_a_held_stamp_previews_under_the_pointer() -> void:
	var a := _card(StampNet.value_cell(2))
	_plug(a.pack_uid)
	view.hover_at(_over(1, 2))
	assert_eq(int(view.face_state(0, 1, 2)["value"]), 5, "die Vorschau unter dem Geist")
	var ghost: Dictionary = view.bay_state(0, 1)["ghost"]
	assert_eq(ghost["faces"], [int(DieNet.LINE[2])])
	assert_true(bool(ghost["valid"]))
	assert_false(bool(ghost["mirror"]))
	assert_true(view.bay_state(0, 1)["pins"].is_empty(), "noch nicht geheftet")
	assert_true(view.plan().is_empty())
	var area := view.ghost_area()
	assert_eq(area["cells"], [Vector2i(1, 2)], "die Fläche des Geists")
	assert_true(bool(area["valid"]))
	view.hover_at(_over(3, 4))
	assert_eq(int(view.face_state(0, 1, 2)["value"]), 3, "der Geist zog weiter")
	assert_true(view.bay_state(0, 1)["ghost"].is_empty())
	assert_false(bool(view.bay_state(0, 3)["ghost"]["mirror"]))
	# Heften, dann über den Leser wieder lösen.
	view.click(_over(3, 4))
	assert_eq(view.plan().size(), 1)
	assert_eq(int(view.plan()[0]["col"]), 3)
	assert_false(view.bay_state(0, 3)["pins"].is_empty())
	assert_true(view.click(view.seat_rect(view.reader_of(a.pack_uid)).get_center()))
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

func test_a_new_block_sends_everything_home() -> void:
	var a := _card(StampNet.value_cell(2))
	_dock_on_board(a, 1, 2)
	var returned: Array = []
	view.card_returned.connect(func(uid: int) -> void: returned.append(uid))
	assert_false(view.sync_rows(), "derselbe Block")
	run.bench_block = 2
	assert_true(view.sync_rows())
	assert_eq(view.rows(), [2] as Array[int])
	assert_eq(returned, [a.pack_uid])
	assert_true(view.laid().is_empty())

func test_a_soul_pins_on_its_die() -> void:
	var soul := run.grant_pack(Pack.essence_card(Essence.NEON))
	_plug(soul.pack_uid)
	var socket := view.socket_rect(PressBenchView.bay_of(0, 4)).get_center()
	view.hover_at(socket)
	assert_eq(String(view.held()["over"]), "soul")
	assert_eq(int(view.held()["board"]), 0)
	assert_true(view.click(socket))
	var plan := view.plan()
	assert_eq(plan.size(), 1)
	assert_eq(int(plan[0]["die"]), 6 + 4, "Block 1, Würfel 5")
	assert_eq(int(plan[0]["block"]), 0)
	assert_false(view.bay_state(0, 4)["soul_pin"].is_empty())
	assert_true(view.bay_state(0, 3)["soul_pin"].is_empty(), "nur dieser Würfel")
	assert_eq((view.shown_dice()[4] as DieDefinition).essence_id, Essence.NEON)
	assert_eq((view.shown_dice()[3] as DieDefinition).essence_id, "")

func test_a_short_pool_lays_its_dice() -> void:
	var pool: Array[DieDefinition] = []
	for i in 4:
		pool.append(DieDefinition.fixed(3, "fest %d" % i))
	run.owned_pool = pool
	view.sync_rows()
	assert_eq(view.rows(), [0] as Array[int])
	assert_true(view.bay_state(1, 0).is_empty(), "ein zweites Brett gibt es nicht")
	var card := _card(StampNet.value_cell(2), 1, BossStamp.LINIE3)
	_plug(card.pack_uid)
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
	assert_eq(view.ceremony_progress(), Vector2i(0, 1), "ein Schlag")
	assert_eq(view.laid().size(), 1, "der Stempel liegt während der Zeremonie")
	assert_eq(int(view.face_state(0, 1, 2)["value"]), 3, "der alte Stand bis zum Einschlag")
	view.click(Vector2(1, 1))
	assert_false(view.ceremony_running(), "ein Klick springt ans Ende")
	assert_true(done[0])
	assert_true(view.laid().is_empty())
	assert_eq(int(view.face_state(0, 1, 2)["value"]), 5, "der gebuchte Stand")

func test_the_board_strikes_on_the_beat() -> void:
	var a := _card(StampNet.value_cell(2))
	_dock_on_board(a, 1, 2)
	view.request_press()
	var result := run.press_cards(view.plan(), _rng())
	var hits: Array = []
	view.struck.connect(func(bay: int, face: int) -> void: hits.append([bay, face]))
	view.play_steps(result["steps"])
	view._process(PressBenchView.PRECISE_STEP * 0.5)
	var face := int(DieNet.LINE[2])
	assert_eq(hits, [[1, face]])
	assert_eq(int(view.face_state(0, 1, 2)["value"]), 5)

func test_ceremony_time_is_capped() -> void:
	var steps: Array = []
	for i in 40:
		steps.append({"mode": GameRun.PRESS_BLIND})
	assert_true(PressBenchView.ceremony_time(steps) <= PressBenchView.BLIND_BUDGET + 1.0)

func test_digits_toggle() -> void:
	assert_true(view.click(view.digits_rect().get_center()))
	assert_true(view.digits_only())
	assert_true(bool(view.bay_state(0, 0)["digits"]))

func test_the_next_step_says_why_nothing_can_be_stamped() -> void:
	run.owned_packs.clear()
	assert_eq(view.next_step_text(), PressBenchView.STEP_NO_STAMP, "leeres Lager")
	assert_true(bool(view.key_state()["done"]), "FERTIG ruft")
	_card({"kind": StampNet.KIND_VALUE, "value": 1})
	assert_eq(view.next_step_text(), PressBenchView.STEP_CARD)
	assert_false(bool(view.key_state()["done"]))
	run.pressed_blocks = [1] as Array[int]
	assert_eq(view.next_step_text(), PressBenchView.STEP_NEXT_BLOCK, "nur dieser Block ist geprägt")
	assert_false(bool(view.key_state()["done"]), "andere Blöcke sind noch frei")
	assert_true(bool(view.block_state(1)["pressed"]))
	assert_true(bool(view.block_state(2)["enabled"]))
	run.pressed_blocks.assign(range(run.block_count()))
	assert_eq(view.next_step_text(), WorkshopInfoView.STEP_SPENT, "geprägt")
	view.choice_locked = true
	assert_eq(view.next_step_text(), PressBenchView.STEP_LOCKED, "die Etappe läuft")

func test_the_second_press_shows_on_plate_and_key() -> void:
	run.perks = {Upgrade.SECOND_PRESS: 1}
	_card(StampNet.value_cell(1))
	run.pressed_blocks = [1] as Array[int]
	assert_true(bool(view.block_state(1)["pressed"]) and bool(view.block_state(1)["second"]))
	assert_false(bool(view.block_state(2)["second"]), "der ist noch gar nicht geprägt")
	assert_eq(view.next_step_text(), PressBenchView.STEP_SECOND)
	assert_eq(view.idle_block(), "")
	run.pressed_blocks = [1, 1] as Array[int]
	assert_false(bool(view.block_state(1)["second"]))
	assert_eq(view.next_step_text(), PressBenchView.STEP_NEXT_BLOCK)

func test_a_reader_names_the_charges_of_an_essence() -> void:
	run.paths = {ItemPath.essence(Essence.HELIUM): ItemPath.last(ItemPath.essence(Essence.HELIUM))}
	var soul := run.grant_pack(Pack.essence_card(Essence.HELIUM))
	_plug(soul.pack_uid)
	assert_eq(view.reader_state(2)["word"], "2 He")
	soul.charges = 1
	assert_eq(view.reader_state(2)["word"], "He")

func test_a_pinned_stamp_reports_its_area_and_ends_the_aim() -> void:
	var pack := _card(StampNet.value_cell(2))
	_plug(pack.pack_uid)
	assert_true(view.aiming())
	assert_true(view.pin_areas().is_empty())
	view.hover_at(_over(1, 2))
	view.click(_over(1, 2))
	assert_false(view.aiming(), "geheftet ist die Hand leer")
	assert_eq(view.pin_areas()[0]["cells"], [Vector2i(1, 2)])

func test_never_both_keys_call() -> void:
	run.owned_packs.clear()
	var pack := _card({"kind": StampNet.KIND_VALUE, "value": 1})
	assert_true(_dock_on_board(pack, 1, 1))
	var keys := view.key_state()
	assert_true(bool(keys["press"]), "der Plan steht, ANWENDEN ruft")
	assert_false(bool(keys["done"]))

func test_the_matrix_numbers_the_dice_of_its_block() -> void:
	var matrix := view.get_node("Matrix") as BlockSummaryView
	assert_eq(matrix.first_number, 7, "Block 2 zeigt die Würfel 7-12")
	run.bench_block = 2
	view.sync_rows()
	assert_eq(matrix.first_number, 13)

func test_a_hovered_pool_block_takes_over_the_matrix() -> void:
	var matrix := view.get_node("Matrix") as BlockSummaryView
	view.hover_block(2)
	assert_eq(view.matrix_row(), 2)
	assert_eq(matrix.first_number, 13)
	assert_eq(matrix.shown_dice()[0], run.owned_pool[12])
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
	var matrix := view.get_node("Matrix") as BlockSummaryView
	assert_true(matrix.cell_hovered())
	view.hover_at(_matrix_pixel(5, 9))
	assert_true((view.bay_state(0, 5)["linked"] as Array).is_empty(), "eine leere Zelle meint keine Seite")
	view.hover_at(_matrix_pixel(5, 5))
	view.clear_link()
	assert_true((view.bay_state(0, 5)["linked"] as Array).is_empty())
	assert_false(matrix.cell_hovered())

## Ziffer links oder Summe rechts einer Zeile: auf jedem Würfel leuchten die Seiten dieser End-Ziffer.
func test_a_matrix_row_lights_its_faces_on_every_die() -> void:
	for slot in 6:
		var die := run.owned_pool[view.row_of(0) * 6 + slot]
		for face in 6:
			die.faces[face] = 10 * slot + (5 if face == slot % 3 else 2)
	view.clear()
	var matrix := view.matrix_view()
	for pixel: Vector2 in [view.matrix_rect().position + matrix.label_rect(5).get_center(),
			view.matrix_rect().position + matrix.total_rect(5).get_center()]:
		view.hover_at(pixel)
		assert_eq(view.matrix_cell_at(pixel), {"die": -1, "digit": 5})
		for slot in 6:
			assert_eq(view.bay_state(0, slot)["linked"], [slot % 3] as Array[int], "Spalte %d" % slot)
		assert_true(matrix.row_hovered())
		assert_false(matrix.cell_hovered())
	view.hover_at(view.matrix_rect().position + matrix.label_rect(7).get_center())
	for slot in 6:
		assert_true((view.bay_state(0, slot)["linked"] as Array).is_empty(), "die 7 trägt keiner")
	view.clear_link()
	assert_false(matrix.row_hovered())

func test_a_face_lights_its_matrix_cell() -> void:
	var die := run.owned_pool[view.row_of(0) * 6 + 2]
	die.faces[4] = 238
	view.clear()
	var matrix := view.get_node("Matrix") as BlockSummaryView
	view.hover_cell(0, 2, 4)
	assert_eq(matrix.hovered_row(), 2)
	assert_eq(matrix.hovered_digit(), 8)
	assert_true((view.bay_state(0, 2)["linked"] as Array).is_empty(), "die Platten bleiben ruhig")
	view.hover_block(2)
	assert_false(matrix.cell_hovered(), "ein fremder Block in der Matrix hat keine Verbindung")
	view.hover_block(-1)
	assert_true(matrix.cell_hovered())
	view.hover_cell(0, -1, -1)
	assert_false(matrix.cell_hovered())
