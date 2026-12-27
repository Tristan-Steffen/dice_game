extends GutTest
## Die STECKPLÄTZE am Tisch: Modul-Paket im Laden, die Belegung an den Plätzen der Reihe, der Weg aus pending_parts in einen Platz, Tausch und
## Umstecken nur im Bearbeitungs-Fenster, die Ware des Schwarzmarkts und das Feld.

var run: GameRun

func before_each() -> void:
	run = GameRun.new_run()
	run.money = 200

## Eine Reihe in ihrer echten Tischgröße und Lage.
func _view(row := 0) -> ComboRowView:
	var view := ComboRowView.new()
	add_child_autofree(view)
	view.rotation.y = -PI / 2.0
	view.setup(row, 25.85, 3.36)
	return view

func _sync(view: ComboRowView) -> void:
	view.set_sockets(run.parts_of(view.row))

func _plug(part: ComboPart, row: int, slot: int) -> void:
	run.stash_part(part)
	assert_true(run.install_pending_part(row, slot))

func _fill_every_socket() -> void:
	for row in ComboRows.ROWS:
		for slot in run.socket_count(row):
			run.stash_part(ComboPart.series_resistor())
			run.install_pending_part(row, slot)

# --- Der Laden ------------------------------------------------------------------

## Ein Modul-Paket liegt in seiner festen Bahn des Regals.
func test_the_shop_can_lay_out_a_module_pack() -> void:
	var seen := false
	for i in 20:
		for pack in ShopStock.roll(run).packs:
			if pack is ModulePack:
				seen = true
	assert_true(seen, "die Modul-Bahn trägt Modul-Pakete")

func test_the_module_has_one_size_everywhere() -> void:
	assert_eq(ComboPartBody.SIDE, maxf(ComboPartBody.HULL.x, ComboPartBody.HULL.y), "die lange Kante")
	var view := _view()
	_plug(ComboPart.relay(), 0, 0)
	_sync(view)
	assert_almost_eq(view.slot_body(0).global_basis.get_scale().x, 1.0, 0.001, "in der Reihe in seiner einen Größe")

# --- Die Plätze ------------------------------------------------------------------

func test_every_row_shows_its_slots() -> void:
	for row in ComboRows.ROWS:
		var view := _view(row)
		_sync(view)
		assert_eq(view.socket_count(), ComboRows.slots_of(row))
		for slot in view.socket_count():
			assert_null(view.socket_part(slot))
			assert_null(view.slot_body(slot), "leer: der freie Platz")
		assert_eq(view.find_child("Blende", true, false) == null, ComboRows.slots_of(row) == ComboRows.SLOTS.max(),
			"die Blende schließt, was an Plätzen fehlt")

func test_the_row_shows_the_instance_of_the_run() -> void:
	var view := _view()
	_plug(ComboPart.relay(), 0, 4)
	_sync(view)
	assert_eq(view.socket_part(4), run.parts_of(0)[4], "auch der fünfte Platz")
	assert_eq(view.slot_body(4).part, run.parts_of(0)[4])
	assert_null(view.socket_part(0))

func test_the_slots_start_at_the_same_edge_in_every_row() -> void:
	for row in ComboRows.ROWS:
		var view := _view(row)
		assert_almost_eq(view.slot_center(0).x, _view(0).slot_center(0).x, 0.0001)
		for slot in view.socket_count():
			var at := view.to_local(view.slot_world(slot))
			assert_almost_eq(at.y, 0.0, 0.001, "der Platz liegt auf dem Tisch")
			assert_gt(at.x - ComboPartBody.HULL.x * 0.5, view.seam_x(), "rechts der Anzeige")
			assert_lt(at.x + ComboPartBody.HULL.x * 0.5, 25.85 * 0.5, "im Gehäuse")
	assert_gt(ComboRowView.PITCH, ComboPartBody.HULL.x, "die Module berühren sich nicht")
	assert_lt(ComboPartBody.HULL.y, 3.36, "und passen in die Tiefe der Reihe")

func test_a_module_stands_upright_in_the_picture() -> void:
	var view := _view()
	_plug(ComboPart.relay(), 0, 0)
	_sync(view)
	assert_almost_eq(view.slot_body(0).global_basis.x.x, 1.0, 0.001, "lokal +X zeigt Bild-oben")

func test_a_plugged_module_drops_onto_its_place() -> void:
	var view := _view()
	_plug(ComboPart.relay(), 0, 2)
	_sync(view)
	var body := view.slot_body(2)
	assert_eq(body.position, Vector3.ZERO, "es steht auf seinem Platz")
	view.play_plug(2)
	assert_gt(body.position.y, 0.0, "der Einbau fährt von oben hinein")
	await wait_seconds(ComboRowView.PLUG_TIME + 0.1)
	assert_almost_eq(body.position.y, 0.0, 0.001, "und steckt")

func test_a_merge_brings_a_new_body() -> void:
	var view := _view()
	_plug(ComboPart.relay(), 0, 0)
	_sync(view)
	var before := view.slot_body(0)
	run.stash_part(ComboPart.relay())
	assert_true(run.install_pending_part(0, 0))
	_sync(view)
	assert_ne(view.slot_body(0), before, "ein neues Exemplar, ein neuer Körper")
	assert_eq(view.slot_body(0).part.level, 2)
	assert_eq(view.slot_body(0).part, run.parts_of(0)[0])

func test_the_same_layout_keeps_its_bodies() -> void:
	var view := _view()
	_plug(ComboPart.relay(), 0, 0)
	_sync(view)
	var before := view.slot_body(0)
	_sync(view)
	assert_eq(view.slot_body(0), before)

func test_the_pick_bodies_name_line_and_slot() -> void:
	var slots := 0
	for row in ComboRows.ROWS:
		var view := _view(row)
		var lines: Array[String] = []
		for body in view.find_children("*", "StaticBody3D", true, false):
			assert_eq(body.collision_layer, ComboRowView.PICK_LAYER)
			var pick := ComboRowView.pick_of(body)
			assert_eq(pick["row"], row)
			if int(pick["slot"]) < 0:
				lines.append(pick["key"])
			else:
				slots += 1
				assert_eq(pick["key"], "", "ein Platz nennt keine Kombination")
		assert_eq(lines, ComboRows.keys_of(row), "je Zeile ihre Kombination")
	assert_eq(slots, 14)
	assert_eq(ComboRowView.pick_of(null), {})

func test_a_ray_finds_every_line_and_every_slot() -> void:
	var rows := Node3D.new()
	add_child_autofree(rows)
	var views: Array[ComboRowView] = []
	for row in ComboRows.ROWS:
		var view := _view(row)
		view.position.x = -float(row) * 3.78
		views.append(view)
	await wait_physics_frames(3)
	var space := rows.get_world_3d().direct_space_state
	for view in views:
		for slot in range(-ComboRowView.LINES, view.socket_count()):
			var at := view.slot_world(slot) if slot >= 0 \
				else view.to_global(Vector3(-6.0, 0.0, ComboRowView.line_z(slot + ComboRowView.LINES, 3.36)))
			var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 20.0,
				at + Vector3.DOWN, ComboRowView.PICK_LAYER))
			var want := {"row": view.row, "slot": maxi(slot, -1),
				"key": "" if slot >= 0 else ComboRows.keys_of(view.row)[slot + ComboRowView.LINES]}
			assert_eq(ComboRowView.pick_of(hit.get("collider")), want)

func test_beckon_marks_free_and_swappable_sockets() -> void:
	var view := _view()
	_plug(ComboPart.series_resistor(), 0, 0)
	_sync(view)
	view.set_socket_beckon(true, false)
	assert_false(view.socket_beckons(0), "belegt ruft nur im Bearbeitungs-Fenster")
	assert_true(view.socket_beckons(4))
	assert_false(view.socket_beckons(5), "einen sechsten Platz gibt es nicht")
	view.set_socket_beckon(true, true)
	assert_true(view.socket_beckons(0))

func test_beckon_and_hover_light_the_rim_of_a_place() -> void:
	var view := _view()
	_sync(view)
	assert_eq(view.rim_color(0), Color.BLACK, "in Ruhe ist der Rand fort")
	view.set_socket_beckon(true, false)
	assert_eq(view.rim_color(0), ComboRowView.BECKON_COLOR, "der freie Platz ruft")
	view.set_socket_hover(0)
	assert_eq(view.rim_color(0), ComboRowView.HOVER_COLOR, "der Zeiger säumt golden")
	view.set_socket_hover(-1)
	view.set_socket_beckon(false, false)
	assert_eq(view.rim_color(0), Color.BLACK)

# --- Der EINBAU ------------------------------------------------------------------

func test_a_tap_on_the_line_takes_the_first_free_socket() -> void:
	_plug(ComboPart.series_resistor(), 0, 0)
	run.stash_part(ComboPart.starter())
	var target := run.install_target(0, -1, false)
	assert_eq(target, 1, "die Reihe gibt ihren ersten freien Platz")
	assert_true(run.install_pending_part(0, target))
	assert_true(run.pending_parts.is_empty())
	assert_eq(run.parts_of(0)[1].id, ComboPart.STARTER)

func test_an_occupied_socket_swaps_only_in_the_edit_window() -> void:
	_plug(ComboPart.series_resistor(), 0, 0)
	run.stash_part(ComboPart.relay())
	assert_eq(run.install_target(0, 0, false), -1, "mitten in der Runde kein Tausch")
	assert_eq(run.install_target(0, 1, false), 1, "ein freier Platz geht immer")
	assert_eq(run.install_target(0, 0, true), 0, "im Laden tauscht der Tipp")
	run.install_pending_part(0, 0)
	assert_eq(run.parts_of(0)[0].id, ComboPart.RELAY)
	assert_eq(run.pending_parts[0].id, ComboPart.SERIES_RESISTOR, "das alte wird der nächste Einbau")

func test_a_full_table_waits_outside_the_edit_window() -> void:
	_fill_every_socket()
	run.pending_parts.append(ComboPart.relay())
	assert_false(run.can_install_pending(false), "ohne Platz hält der Einbau niemanden fest")
	assert_true(run.can_install_pending(true), "im Laden geht es per Tausch")

# --- UMSTECKEN -------------------------------------------------------------------

func test_moving_a_part_reaches_both_rows() -> void:
	var a := _view(0)
	var b := _view(1)
	_plug(ComboPart.relay(), 0, 0)
	_sync(a)
	_sync(b)
	a.set_socket_lifted(0)
	assert_eq(a.socket_lifted(), 0, "in der Hand zeigt der Platz leer")
	assert_false(a.slot_body(0).visible)
	assert_false(run.move_part(0, 0, 1, 2, false), "außerhalb des Fensters nichts")
	assert_true(run.move_part(0, 0, 1, 2, true))
	a.set_socket_lifted(-1)
	_sync(a)
	_sync(b)
	assert_null(a.socket_part(0))
	assert_eq(b.socket_part(2).id, ComboPart.RELAY)
	assert_not_null(b.slot_body(2))

# --- Der SCHWARZMARKT ------------------------------------------------------------

func test_a_secret_part_offer_lies_as_a_pin_and_sells() -> void:
	run.storage_rows = 4  # volle Börse (25)
	run.energy = run.energy_cap()
	var view := SecretShopView.new()
	add_child_autofree(view)
	view.size = SecretShopView.UNITS * 37.5
	view.run = run
	run.secret_stock[1] = run._secret_part_offer()
	view.refresh()
	await wait_frames(2)
	var state := view.bay_state(1)
	var part: ComboPart = state["item"]
	assert_not_null(part, "das Modul liegt in Fach 1")
	assert_eq(String(state["kind"]), GameRun.KIND_PART)
	var host := Node3D.new()
	add_child_autofree(host)
	var body := SecretShopBody.spawn_ware(GameRun.KIND_PART, part, host)
	assert_true(body is ComboPartBody, "ein Körper für das Modul")
	assert_eq((body as ComboPartBody).part, part, "der Pin des Moduls")
	assert_eq(view.bay_info(1)["title"], part.display_name)
	var bought: Array = []
	view.part_purchased.connect(func(p: ComboPart) -> void: bought.append(p))
	view.buy_offer(1)
	assert_eq(run.pending_parts.size(), 1, "gekauft wartet es auf den Einbau")
	assert_eq(bought.size(), 1, "und meldet sein Licht")
	assert_eq(run.pending_parts[0].id, part.id)

func test_a_full_table_sells_a_part_only_in_the_edit_window() -> void:
	run.storage_rows = 4
	run.energy = run.energy_cap()
	_fill_every_socket()
	run.secret_stock[0] = run._secret_part_offer()
	var view := SecretShopView.new()
	add_child_autofree(view)
	view.size = SecretShopView.UNITS * 37.5
	view.run = run
	assert_eq(view.bay_state(0)["state"], SecretShopView.STATE_BLOCKED)
	assert_eq(SecretShopView.blocked_tag(GameRun.KIND_PART), "STECKPLÄTZE VOLL")
	assert_string_contains(view.bay_info(0)["body"], SecretShopView.PART_LOCKED_NOTE)
	view.buy_offer(0)
	assert_true(run.pending_parts.is_empty(), "gesperrt wird nichts gebucht")
	view.parts_editable = true
	assert_eq(view.bay_state(0)["state"], SecretShopView.STATE_AFFORD)
	assert_string_contains(view.bay_info(0)["body"], SecretShopView.PART_FULL_NOTE, "der Verlust steht vor dem Kauf da")
	view.buy_offer(0)
	assert_eq(run.pending_parts.size(), 1)
	assert_true(run.install_loses_displaced(0))

# --- Die Wertung ---------------------------------------------------------------

func test_a_scoring_part_flashes_its_place_and_fades() -> void:
	_plug(ComboPart.amplifier_tube(), 0, 1)
	var view := _view()
	_sync(view)
	var body := view.slot_body(1)
	view.flash_socket(1, 2.0)
	await wait_frames(2)
	assert_gt(body.flash_level(), 0.5, "das Modul leuchtet auf")
	assert_gt(view.socket_flash(1), 0.5, "und sein Rand mit")
	assert_eq(view.rim_color(1), body.part.tint())
	assert_gt(body.scale.x, 1.0, "der Krit-Schlag poppt")
	await wait_seconds(ComboPartBody.FLASH_TIME * 2.0 + 0.2)
	assert_almost_eq(body.flash_level(), 0.0, 0.001, "und klingt ab")
	assert_almost_eq(body.scale.x, 1.0, 0.001)
	assert_eq(view.rim_color(1), Color.BLACK)

func test_flashing_an_empty_or_foreign_socket_is_harmless() -> void:
	var view := _view()
	_sync(view)
	view.flash_socket(0)
	view.flash_socket(99)
	view.flash_socket(-1)
	await wait_frames(2)
	assert_gt(view.socket_flash(0), 0.0, "ein leerer Platz blitzt nur am Rand")
	assert_eq(view.socket_flash(99), 0.0)

func test_a_resting_module_glows_bright_and_flashes_full() -> void:
	_plug(ComboPart.relay(), 0, 0)
	var view := _view()
	_sync(view)
	var body := view.slot_body(0)
	assert_true(body.resting())
	assert_almost_eq(body.light_energy(), ComboPartBody.LIGHT_ENERGY * ComboPartBody.REST_SHARE, 0.001)
	view.flash_socket(0)
	await wait_frames(1)
	assert_gt(body.light_energy(), ComboPartBody.LIGHT_ENERGY, "feuernd voll")

func test_the_module_reads_the_state_of_its_row() -> void:
	_plug(ComboPart.counter_part(), 0, 0)
	_plug(ComboPart.series_terminal(), 0, 1)
	run.parts_of(0)[0].counter = 4
	var view := _view()
	_sync(view)
	assert_eq(view.slot_body(0).digits_text(), "005")
	assert_eq(view.slot_body(1).lit_state_parts(), 2, "die Reihenklemme zählt die Module der Reihe")
	view.set_part_context({"first_hand": false})
	assert_false(bool(view.slot_body(0).state().get("first_hand", true)), "der Kontext erreicht das Modul")

# --- Das Feld des Clusters ------------------------------------------------------------------

func _screen() -> TableScreen:
	var world := Node3D.new()
	add_child_autofree(world)
	var mesh := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(31.2, 0.2, 21.2)
	mesh.mesh = box
	world.add_child(mesh)
	mesh.global_transform = Transform3D(Basis(Vector3(0, 0, 4), Vector3(0, 4, 0), Vector3(-4, 0, 0)),
		Vector3(0, -3.8, 0))
	var screen := TableScreen.new()
	world.add_child(screen)
	screen.attach_to(mesh)
	return screen

func test_the_card_stands_flush_left_with_the_slot_machines() -> void:
	var screen := _screen()
	var pit := Rect2(1801.5, 1304.8, 1071.0, 570.0)
	screen.place_combo_cluster(Vector2(1000, 1500), pit)
	assert_almost_eq(screen.cluster_rect.position.x, screen.cluster_anchor_rect.position.x, 0.01,
		"Kartenrand links bündig mit den Automaten")
	assert_gt(screen.cluster_rect.position.x, 0.0, "nichts über den linken Rand")
	assert_lte(screen.cluster_rect.end.y, pit.end.y + TableScreen.CLUSTER_PADDING + 0.01, "nichts unter die Grube")
	for rect in screen.combo_row_rects():
		assert_lte(rect.end.x, pit.position.x - TableScreen.PIT_SIDE_GAP + 0.01, "nie näher an der Grube als die Fuge")
		assert_true(rect.position.y >= pit.position.y and rect.end.y <= pit.end.y, "so hoch wie die Grube")

func test_the_rows_share_the_field_without_touching() -> void:
	var screen := _screen()
	screen.place_combo_cluster(Vector2(1000, 1500), Rect2(1801.5, 1304.8, 1071.0, 570.0))
	var rects := screen.combo_row_rects()
	assert_eq(rects.size(), ComboRows.ROWS)
	for i in range(1, rects.size()):
		assert_gt(rects[i].position.y, rects[i - 1].end.y)
		assert_eq(rects[i].size, rects[0].size, "alle gleich lang und tief")
	for key: String in DiceScoring.HAND_PRIORITY:
		var cell: ComboCellView = screen.combo_cells[key]
		assert_true(rects[ComboRows.row_of(key)].grow(1.0).encloses(Rect2(cell.position, cell.size)), "%s liegt in seiner Reihe" % key)
