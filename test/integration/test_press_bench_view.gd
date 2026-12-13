extends GutTest
## Die PRÄGEBANK als Fenster: Layout, Scheiben, Geist, Plan, Vorschau, Zeremonie.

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

# --- Layout --------------------------------------------------------------------------------

func test_bench_is_flush_on_top_and_grows_for_the_board() -> void:
	var bench := view.part_rect("bench")
	assert_almost_eq(bench.position.y, POOL.position.y, 0.01)
	assert_true(bench.size.y >= POOL.size.y - 0.01, "nie niedriger als der Vorrat")
	assert_true(bench.encloses(view.part_rect("board")), "das Brett paßt, die Zelle schrumpft nicht")
	assert_true(bench.position.x > POOL.end.x, "rechts am Vorrat")

func test_rise_lifts_the_bench_top_to_the_pool_frame() -> void:
	var raised := PressBenchView.layout(POOL, U, 0.0, EDGE, 34.5)
	var bench: Rect2 = raised["bench"]
	assert_almost_eq(bench.position.y, POOL.position.y - 34.5, 0.01, "oben bündig mit der Fassung")
	assert_true(bench.end.y >= POOL.end.y - 0.01, "reicht bis ans Loch")

func test_six_columns_stand_side_by_side() -> void:
	var bench := view.part_rect("bench")
	for i in 6:
		assert_true(bench.encloses(view.net_rect(i)), "Spalte %d in der Bank" % i)
		assert_true(view.bay_rect(i).encloses(view.net_rect(i)))
		assert_eq(view.net_rect(i).size, Vector2(EDGE, EDGE * 6.0), "sechs Seiten untereinander")
		assert_almost_eq(view.socket_rect(i).end.y, view.net_rect(i).position.y, 0.01, "Fassung oben")
		assert_almost_eq(view.plate_rect(i).position.y, view.net_rect(i).end.y, 0.01, "Schild unten")
		if i > 0:
			assert_gt(view.net_rect(i).position.x, view.net_rect(i - 1).end.x, "nebeneinander")
			assert_almost_eq(view.net_rect(i).position.y, view.net_rect(0).position.y, 0.01, "auf einer Höhe")
	assert_almost_eq(view.cell_size(), EDGE, 0.01, "Zelle = Würfelkante, nichts schrumpft")

func test_row_marks_stand_left_of_the_board() -> void:
	for r in 6:
		var mark := view.mark_rect(r)
		assert_true(mark.end.x <= view.net_rect(0).position.x + 0.01)
		assert_almost_eq(mark.get_center().y, view.net_cell_rect(0, r).get_center().y, 0.01, "S%d" % (r + 1))

func test_keys_stand_right_of_the_board() -> void:
	var bench := view.part_rect("bench")
	for part in [view.mode_rect(), view.press_rect(), view.digits_rect()]:
		assert_true(bench.encloses(part), "Taste in der Bank")
		assert_gt(part.position.x, view.part_rect("board").end.x, "rechts am Brett")
	assert_gt(view.press_rect().position.y, view.mode_rect().end.y, "Schalter über PRÄGEN")
	assert_gt(view.digits_rect().position.y, view.press_rect().end.y, "ENDZIFFER unter PRÄGEN")
	assert_eq(String(view.hit_at(view.digits_rect().get_center())["kind"]), "digits")
	assert_eq(String(view.hit_at(view.mode_rect().get_center())["kind"]), "mode")

func test_info_screen_closes_the_strip_and_speaks() -> void:
	var info := view.info_rect()
	assert_true(view.part_rect("strip").grow(0.01).encloses(info))
	assert_almost_eq(info.end.x, view.part_rect("strip").end.x, 0.01)
	assert_false(info.intersects(view.matrix_rect()))
	view.show_idle_info()
	assert_eq(view.hint(), view.next_step_text())
	view.show_die_info(run.owned_pool[6], 2)
	assert_eq(view.hint(), "", "ein Würfel spricht über die Karten")
	assert_true(view.info_view().face_card().visible)

func test_strip_holds_three_slices_matrix_and_info() -> void:
	var strip := view.part_rect("strip")
	assert_true(strip.position.y > POOL.end.y)
	var drum := view.part_rect("drum")
	for k in GameRun.PRESS_SLICES:
		assert_true(drum.encloses(view.slice_rect(k)))
		assert_true(view.slice_rect(k).grow(0.01).encloses(view.card_rect(k)))
		assert_gt(view.slice_rect(k).position.y, view.bus_y(k), "die Bahn liegt über der Scheibe")
	assert_almost_eq(drum.position.x, view.part_rect("bench").position.x, 0.01, "Walze unter dem Brett")
	assert_almost_eq(view.part_rect("bus").end.y, drum.position.y, 0.01, "der Bus-Korridor endet an der Walze")
	for part in [view.matrix_rect(), view.info_rect(), drum]:
		assert_true(strip.grow(0.01).encloses(part))
	assert_false(drum.intersects(view.matrix_rect()))
	assert_almost_eq(strip.end.x, view.part_rect("bench").end.x, 0.01)

func test_derived_width_hangs_the_cell_on_the_height() -> void:
	var snug := PressBenchView.layout(POOL, U)
	var wide := PressBenchView.layout(POOL, U, 2000.0)
	assert_almost_eq(float(snug["cell"]), float(wide["cell"]), 0.01)
	assert_almost_eq((wide["bench"] as Rect2).size.x, 2000.0, 0.01)

func test_net_cell_rect_is_the_column() -> void:
	for face in 6:
		var rect := view.net_cell_rect(2, face)
		var hit := view.cell_at(rect.get_center())
		assert_eq(int(hit["die"]), 2)
		assert_eq(int(hit["face"]), face)
	var net := view.net_rect(2)
	assert_eq(view.net_cell_rect(2, 0).position, net.position)
	assert_eq(view.net_cell_rect(2, 5).position, net.position + Vector2(0.0, 5.0 * EDGE), "ohne Fuge")
	assert_true(view.cell_at(view.socket_rect(2).get_center()).is_empty(), "die Fassung ist keine Seite")

func test_bay_state_reports_number_die_and_ghost() -> void:
	var state := view.bay_state(0)
	assert_eq(int(state["index"]), 6, "Block 1, Sitz 0")
	assert_true(bool(state["exists"]))
	assert_true(state["ghost"].is_empty())
	view.lay_card(_card(StampNet.value_cell(2)).pack_uid)
	view.hover_cell(0, 3)
	var ghost: Dictionary = view.bay_state(0)["ghost"]
	assert_eq(ghost["faces"], [3])
	assert_true(view.bay_state(1)["ghost"].is_empty(), "ein Punkt liegt auf EINER Spalte")
	view.pin()
	var pins: Array = view.bay_state(0)["pins"]
	assert_eq(pins.size(), 1)
	assert_eq(pins[0]["faces"], [3])
	view.show_block(-1)
	assert_true(view.bay_state(0).is_empty())

# --- Scheiben ------------------------------------------------------------------------------

func test_lay_take_and_activate() -> void:
	var a := _card(StampNet.value_cell(2), 2)
	var b := _card(StampNet.value_cell(1), 1)
	assert_eq(view.lay_card(a.pack_uid), 0)
	assert_eq(view.lay_card(a.pack_uid), -1, "liegt schon")
	assert_eq(view.lay_card(b.pack_uid), 1)
	assert_eq(view.active_slice(), 1, "die neue trägt den Geist")
	assert_eq(String(view.lane_state(1)["state"]), PressBenchView.LANE_LAID)
	assert_eq(String(view.lane_state(2)["state"]), PressBenchView.LANE_OFF)
	var returned: Array = []
	view.card_returned.connect(func(uid: int) -> void: returned.append(uid))
	assert_true(view.take_card(0))
	assert_eq(returned, [a.pack_uid])
	assert_true(view.slice_state(0).is_empty())

func test_no_free_slice_and_no_charges() -> void:
	for i in 3:
		view.lay_card(_card(StampNet.value_cell(1)).pack_uid)
	assert_eq(view.lay_card(_card(StampNet.value_cell(1)).pack_uid), -1)
	view.clear()
	var empty := _card(StampNet.value_cell(1))
	empty.charges = 0
	assert_eq(view.lay_card(empty.pack_uid), -1)

func test_hover_rotate_and_pin() -> void:
	var card := _card(StampNet.value_cell(2), 1, BossStamp.LINIE3)
	view.lay_card(card.pack_uid)
	view.hover_cell(2, 2)
	var g := view.ghost()
	assert_true(bool(g["valid"]))
	assert_eq((g["cells"] as Array).size(), 3)
	var before: Array = g["cells"]
	view.rotate(1)
	assert_ne(view.ghost()["cells"], before, "gedreht trifft andere Felder")
	assert_true(view.pin())
	var s := view.slice_state(0)
	assert_true(bool(s["pinned"]))
	assert_eq(int(s["col"]), 2)
	assert_eq(int(s["row"]), 2)
	assert_eq(int(s["turns"]), 1)
	assert_eq(String(view.lane_state(0)["state"]), PressBenchView.LANE_LIVE)
	assert_eq(view.active_slice(), -1)

func test_a_line_spans_three_columns() -> void:
	view.lay_card(_card(StampNet.value_cell(2), 1, BossStamp.LINIE3).pack_uid)
	view.hover_cell(2, 4)
	for slot in [1, 2, 3]:
		assert_eq(view.bay_state(slot)["ghost"]["faces"], [4], "Spalte %d" % slot)
	assert_true(view.bay_state(0)["ghost"].is_empty())
	assert_true(view.bay_state(4)["ghost"].is_empty())

func test_over_the_edge_is_invalid_and_red() -> void:
	view.lay_card(_card(StampNet.value_cell(2), 1, BossStamp.LINIE3).pack_uid)
	view.hover_cell(0, 0)
	var g := view.ghost()
	assert_false(bool(g["valid"]), "kein Umlauf über den Rand")
	assert_false(view.pin())

func test_a_swap_under_a_pin_releases_it() -> void:
	view.lay_card(_card(StampNet.value_cell(2), 1, BossStamp.PAAR).pack_uid)
	view.hover_cell(2, 0)
	assert_true(view.pin())
	view.check_pins()
	assert_true(bool(view.slice_state(0)["pinned"]), "ohne Tausch bleibt sie")
	run.swap_pool(6 + 4, 6 + 5)
	view.check_pins()
	assert_true(bool(view.slice_state(0)["pinned"]), "ein Tausch außerhalb rührt sie nicht")
	run.swap_pool(6 + 2, 6 + 5)
	view.check_pins()
	assert_false(bool(view.slice_state(0)["pinned"]), "ein anderer Würfel darunter löst sie")
	assert_eq(view.active_slice(), 0, "die gelöste Scheibe führt wieder den Geist")

func test_pin_needs_a_hovered_cell_and_a_living_die() -> void:
	var card := _card(StampNet.value_cell(1))
	view.lay_card(card.pack_uid)
	assert_false(view.pin(), "ohne Zeiger nichts")
	view.show_block(4)
	view.hover_cell(0, 0)
	assert_true(view.ghost().is_empty() == false)
	view.show_block(5)
	view.hover_cell(0, 0)
	assert_true(view.ghost().is_empty(), "Block 6 hat keine Würfel")
	assert_false(view.pin())

func test_a_click_on_a_pinned_slice_makes_it_active_again() -> void:
	view.lay_card(_card(StampNet.value_cell(1)).pack_uid)
	view.hover_cell(0, 0)
	view.pin()
	assert_eq(view.active_slice(), -1)
	assert_true(view.click(view.card_rect(0).get_center()))
	assert_eq(view.active_slice(), 0)
	view.click(view.net_cell_rect(4, 3).get_center())
	assert_eq(int(view.slice_state(0)["col"]), 4, "ein weiterer Klick versetzt")
	assert_eq(int(view.slice_state(0)["row"]), 3)

func test_the_group_switch_sets_every_card() -> void:
	var a := _card(StampNet.value_cell(1), 2)
	var b := _card(StampNet.value_cell(1), 3)
	view.lay_card(a.pack_uid)
	assert_false(view.blind_mode())
	assert_false(view.discharging())
	assert_true(view.click(view.mode_rect().get_center()), "ein Klick kippt den Schalter")
	assert_true(view.blind_mode())
	assert_true(view.slice_ready(0), "entladen braucht keine Lage")
	view.lay_card(b.pack_uid)
	for k in 2:
		assert_eq(String(view.slice_state(k)["mode"]), GameRun.PRESS_BLIND, "die Gruppe teilt den Modus")
	assert_eq(String(view.lane_state(1)["state"]), PressBenchView.LANE_FLOOD)
	assert_eq((view.lane_state(1)["cols"] as Array).size(), PressBenchView.BLOCK, "Entladen flutet jede Spalte")
	assert_eq(view.discharge_counts(), [4, 9] as Array[int])
	assert_eq(view.discharge_line(), "4 + 9 Stempel")
	assert_eq(view.discharge_cost(), 2)
	assert_true(view.discharging())
	assert_true(bool(view.bay_state(0)["discharge"]))
	assert_true(view.ghost().is_empty(), "kein Geist im Entladen")
	assert_eq(view.accent(), PressBenchView.VIOLET)
	assert_true(view.set_blind(false))
	assert_eq(String(view.slice_state(0)["mode"]), GameRun.PRESS_PRECISE)
	assert_eq(view.accent(), PressBenchView.GOLD)

func test_a_special_card_locks_the_discharge() -> void:
	var card := _card(StampNet.value_cell(1), 2)
	view.lay_card(card.pack_uid)
	assert_true(view.set_blind(true))
	var special := run.grant_pack(Pack.operator_pack(StampNet.OP_DOUBLER))
	assert_false(special.blind_allowed())
	view.lay_card(special.pack_uid)
	assert_false(view.blind_mode(), "die Sonderkarte stellt die Gruppe auf GENAU")
	assert_false(view.discharge_allowed())
	assert_false(view.set_blind(true), "gesperrt")
	assert_eq(String(view.slice_state(0)["mode"]), GameRun.PRESS_PRECISE)

func test_discharge_without_energy_is_not_ready() -> void:
	var card := _card(StampNet.value_cell(1), 2)
	view.lay_card(card.pack_uid)
	view.set_blind(true)
	assert_true(view.plan_ready())
	run.energy = 0
	assert_false(view.plan_ready())
	assert_eq(view.error_text(), PressBenchView.ERROR_TEXTS["energy"])

# --- Plan ----------------------------------------------------------------------------------

func test_three_cards_on_three_dice() -> void:
	var cards: Array[Pack] = []
	for i in 3:
		cards.append(_card(StampNet.value_cell(i + 1)))
		view.lay_card(cards[i].pack_uid)
		view.hover_cell(i * 2, 0)
		assert_true(view.pin())
	var plan := view.plan()
	assert_eq(plan.size(), 3)
	for i in 3:
		var entry: Dictionary = plan[i]
		assert_eq(int(entry["uid"]), cards[i].pack_uid)
		assert_eq(String(entry["mode"]), GameRun.PRESS_PRECISE)
		assert_eq(int(entry["col"]), i * 2, "Spalte")
		assert_eq(int(entry["slice"]), i)
		for field in ["row", "cell", "turns"]:
			assert_true(entry.has(field))
	assert_eq(run.press_plan_error(plan, 1), "")
	assert_true(view.plan_ready())
	assert_eq(view.plan_error(), "")

func test_unpinned_plan_names_its_error() -> void:
	assert_eq(view.plan_error(), "empty")
	assert_eq(view.error_text(), PressBenchView.ERROR_TEXTS["empty"])
	view.lay_card(_card(StampNet.value_cell(1)).pack_uid)
	assert_false(view.plan_ready())
	assert_eq(view.plan_error(), "die")
	for key: String in ["row", "empty", "too_many", "slice", "duplicate", "unknown_card", "no_charges",
			"mode", "blind_forbidden", "blueprint_nothing", "no_stamp", "die", "placement", "banned",
			"spent"]:
		assert_true(PressBenchView.ERROR_TEXTS.has(key), key)

func test_a_new_block_releases_the_lays() -> void:
	view.lay_card(_card(StampNet.value_cell(1)).pack_uid)
	view.hover_cell(0, 0)
	view.pin()
	view.show_block(2)
	assert_false(bool(view.slice_state(0)["pinned"]))
	assert_eq(view.active_slice(), 0)

# --- Vorschau ------------------------------------------------------------------------------

func test_result_changes_only_cells_of_precise_slices() -> void:
	var precise := _card(StampNet.value_cell(2))
	view.lay_card(precise.pack_uid)
	view.hover_cell(1, 0)
	view.pin()
	view.hover_cell(-1, -1)
	var shown := view.shown_dice()
	assert_eq((shown[1] as DieDefinition).faces[0], 5)
	assert_eq(view.changed_faces(1), [0])
	for slot in 6:
		if slot != 1:
			assert_eq(view.changed_faces(slot), [], "Sitz %d bleibt" % slot)
	assert_eq(run.owned_pool[7].faces[0], 3, "nichts gebucht")
	assert_true(view.take_card(0))
	assert_eq((view.shown_dice()[1] as DieDefinition).faces[0], 3, "ohne Karte der gebuchte Stand")

# --- Leiterbahnen, Drehen, Endziffer --------------------------------------------------------

func test_a_pinned_stamp_addresses_its_columns_and_rows() -> void:
	var card := _card(StampNet.value_cell(2))
	view.lay_card(card.pack_uid)
	assert_eq((view.lane_state(0)["cols"] as Array).size(), 0, "ungeheftet nur der Stumpf")
	view.hover_cell(1, 0)
	view.pin()
	var lane := view.lane_state(0)
	assert_eq(lane["cols"], [1])
	assert_eq(lane["rows"], [0])
	var paths: Array = view.lane_paths(0, lane["cols"], lane["rows"])
	assert_gt(paths.size(), 2, "Stamm, Spalten-Abgang und Reihen-Abgriff")
	assert_almost_eq(view.lane_col_x(0, 1), view.net_rect(1).get_center().x, view.net_rect(1).size.x * 0.5)
	assert_almost_eq(view.lane_row_y(0, 0), view.mark_rect(0).get_center().y, view.mark_rect(0).size.y * 0.5)

func test_right_click_over_the_board_turns_the_ghost() -> void:
	assert_false(view.can_rotate(), "ohne Karte dreht nichts")
	var card := _card(StampNet.value_cell(2))
	view.lay_card(card.pack_uid)
	assert_true(view.can_rotate())
	assert_true(view.rotate_rect().encloses(view.part_rect("board")))
	view.hover_cell(1, 1)
	var before := int(view.ghost()["turns"])
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_RIGHT
	click.pressed = true
	click.position = view.net_cell_rect(1, 1).get_center() - view.global_position
	view._gui_input(click)
	assert_eq(int(view.ghost()["turns"]), (before + 1) % 4)
	assert_eq(int(view.slice_state(0)["uid"]), card.pack_uid, "die Karte bleibt liegen")

func test_the_digit_key_shows_only_the_last_digit() -> void:
	var def := DieDefinition.new()
	def.faces = [157, 20, 3, 80008, 9, 10] as Array[int]
	assert_eq(PressBenchView.digit_copy(def).faces, [7, 0, 3, 8, 9, 0] as Array[int])
	assert_eq(def.faces[0], 157, "der Würfel selbst bleibt")
	assert_false(view.digits_only())
	var seen: Array = []
	view.digits_changed.connect(func(on: bool) -> void: seen.append(on))
	assert_true(view.click(view.digits_rect().get_center()))
	assert_true(view.digits_only())
	assert_true(bool(view.bay_state(0)["digits"]))
	assert_eq(seen, [true])

# --- Zeremonie -----------------------------------------------------------------------------

func _press_blind_plan() -> Dictionary:
	var a := _card(StampNet.value_cell(1), 3)
	var b := _card(StampNet.value_cell(2))
	view.lay_card(a.pack_uid)
	view.set_mode(0, GameRun.PRESS_BLIND)
	view.lay_card(b.pack_uid)
	var asked: Array = []
	view.press_requested.connect(func() -> void: asked.append(true))
	assert_true(view.request_press())
	assert_eq(asked.size(), 1)
	return run.press_cards(view.plan(), 1, _rng())

func _booked_faces() -> Array:
	var out: Array = []
	for die in run.block_dice(1):
		out.append(die.faces.duplicate())
	return out

func _shown_faces() -> Array:
	var out: Array = []
	for die in view.shown_dice():
		out.append((die as DieDefinition).faces.duplicate())
	return out

func test_skip_lands_on_the_booked_state() -> void:
	var result := _press_blind_plan()
	assert_eq((result["steps"] as Array).size(), 10)
	var finished: Array = []
	view.play_steps(result["steps"], func() -> void: finished.append(true))
	assert_true(view.ceremony_running())
	var total := 0
	for faces: Array in _shown_faces():
		for v: int in faces:
			total += v
	assert_eq(total, 6 * 6 * 3, "die Anzeige hält den alten Stand")
	view.skip()
	assert_false(view.ceremony_running())
	assert_eq(finished.size(), 1)
	assert_eq(_shown_faces(), _booked_faces())

func test_running_ceremony_replays_to_the_same_state() -> void:
	var result := _press_blind_plan()
	var finished: Array = []
	view.play_steps(result["steps"], func() -> void: finished.append(true))
	var replay: Array = []
	var guard := 0
	while view.ceremony_running() and guard < 400:
		view._process(1.0 / 60.0)
		if view.ceremony_running() and view.ceremony_progress().x == (result["steps"] as Array).size() \
				and replay.is_empty():
			replay = _shown_faces()
		guard += 1
	assert_eq(finished.size(), 1)
	assert_eq(replay, _booked_faces(), "die Einschläge rechnen dasselbe")
	assert_eq(_shown_faces(), _booked_faces())
	assert_true(view.slice_state(0).is_empty(), "die Karten sind verbraucht")

func test_twenty_seven_blind_stamps_stay_under_six_seconds() -> void:
	var steps: Array = []
	for i in 27:
		steps.append({"mode": GameRun.PRESS_BLIND})
	assert_true(PressBenchView.ceremony_time(steps) < 6.0)

# --- Seelen-Karten -----------------------------------------------------------------------

func _soul_card(soul := Essence.ARGON) -> Pack:
	return run.grant_pack(Pack.essence_card(soul))

## Eine Seelen-Karte führt den WÜRFEL-GEIST: die Bucht unter dem Zeiger, kein Stempel, das Rad
## dreht nichts, ENTLADEN ist gesperrt.
func test_a_soul_card_carries_the_die_ghost() -> void:
	var card := _soul_card()
	assert_eq(view.lay_card(card.pack_uid), 0)
	assert_false(view.discharge_allowed(), "Seelen prägen nur genau")
	assert_false(view.set_blind(true))
	assert_eq(view.next_step_text(), PressBenchView.STEP_SOUL)
	view.hover_cell(2, -1)
	var ghost := view.soul_ghost()
	assert_eq(int(ghost["die"]), 2)
	assert_eq(String(ghost["essence"]), Essence.ARGON)
	assert_true(bool(ghost["hover"]))
	assert_true(view.ghost().is_empty(), "kein Stempel-Geist")
	assert_eq(String(view.bay_state(2)["soul_ghost"]["essence"]), Essence.ARGON)
	assert_true((view.bay_state(1)["soul_ghost"] as Dictionary).is_empty(), "nur die Bucht unter dem Zeiger")
	view.rotate(1)
	assert_eq(int(view.slice_state(0)["turns"]), 0, "das Rad dreht nichts")

## Der Klick heftet die Seele an ihren Würfel; der Plan trägt nur den Würfel.
func test_a_click_pins_the_soul_to_its_die() -> void:
	var card := _soul_card()
	view.lay_card(card.pack_uid)
	assert_true(view.click(view.bay_rect(3).get_center()), "ein Klick auf die Bucht genügt")
	var s := view.slice_state(0)
	assert_true(bool(s["pinned"]))
	assert_eq(int(s["die"]), 3)
	assert_eq(view.active_slice(), -1)
	assert_eq(String(view.bay_state(3)["soul_pin"]["essence"]), Essence.ARGON)
	var entry: Dictionary = view.plan()[0]
	assert_eq(int(entry["die"]), 1 * PressBenchView.BLOCK + 3)
	assert_eq(String(entry["mode"]), GameRun.PRESS_PRECISE)
	assert_eq(view.plan_error(), "")
	assert_true(view.plan_ready())

## Die Bank zeigt immer das ERGEBNIS, also die neue Seele; der Vergleich nennt, was verloren geht.
func test_result_shows_the_new_soul_and_compare_names_the_old() -> void:
	run.owned_pool[PressBenchView.BLOCK + 2].set_essence(Essence.OZONE)
	view.lay_card(_soul_card().pack_uid)
	view.hover_cell(2, -1)
	view.pin()
	view.hover_cell(-1, -1)
	assert_eq(run.owned_pool[PressBenchView.BLOCK + 2].essence_id, Essence.OZONE, "gebucht ist nichts")
	assert_eq((view.shown_dice()[2] as DieDefinition).essence_id, Essence.ARGON, "ERGEBNIS")
	assert_true(bool(view.bay_state(2)["soul_changed"]))
	assert_false(bool(view.bay_state(1)["soul_changed"]))
	var compare := view.soul_compare(2)
	assert_eq(String(compare["old"]), Essence.OZONE)
	assert_eq(String(compare["fresh"]), Essence.ARGON)
	assert_eq(String(compare["replaces"]), PressBenchView.SOUL_REPLACES % Essence.by_id(Essence.OZONE).display_name)
	assert_eq(String(view.soul_compare(1)["fresh"]), "", "kein Tausch am Nachbarn")

## Der INFO-SCHIRM vergleicht vorher und nachher und nennt rot, welche Seele weicht.
func test_info_screen_compares_the_soul_swap() -> void:
	var old := run.owned_pool[PressBenchView.BLOCK + 2]
	old.set_essence(Essence.OZONE)
	var fresh := old.instantiate()
	fresh.essence_id = Essence.ARGON
	view.show_soul_compare(old, fresh, "Ersetzt Ozon")
	await wait_frames(2)
	var info := view.info_view()
	assert_true(info.die_card().visible, "die Würfel-Karte steht")
	assert_true(info.die_card().comparing(), "und vergleicht")
	assert_eq(info.compare_note(), "Ersetzt Ozon")
	view.show_die_info(old)
	assert_false(info.die_card().comparing(), "ein schlichter Würfel vergleicht nicht mehr")
	assert_eq(info.compare_note(), "")

## Die Zeremonie zündet die Seele im Einschlag und landet auf dem gebuchten Stand.
func test_the_ceremony_ignites_the_soul() -> void:
	view.lay_card(_soul_card().pack_uid)
	view.hover_cell(4, -1)
	view.pin()
	assert_true(view.request_press())
	var result := run.press_cards(view.plan(), 1, _rng())
	assert_false(result.is_empty(), "gebucht")
	assert_eq(run.owned_pool[PressBenchView.BLOCK + 4].essence_id, Essence.ARGON)
	var struck: Array = []
	view.soul_struck.connect(func(slot: int, soul: String) -> void: struck.append([slot, soul]))
	view.play_steps(result["steps"])
	var guard := 0
	while view.ceremony_running() and guard < 200:
		view._process(1.0 / 60.0)
		guard += 1
	assert_eq(struck, [[4, Essence.ARGON]])
	assert_eq((view.shown_dice()[4] as DieDefinition).essence_id, Essence.ARGON)
