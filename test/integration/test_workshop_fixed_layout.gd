extends GutTest
## Die Werkstatt unter dem Pool (drum_layout, Layout E): das Fenster steht auf der
## gemeldeten Kette, und nichts darf sich je verschieben. Die Stabilität IST die
## Prüfung - gemessen werden Magazin-Fach, Scheiben und Handlungs-Sitz, danach wird
## die Bank benutzt und jedes Rechteck muss auf denselben Pixeln liegen wie vorher.

## Gemessene Eingaben vom 2026-11-18, 1280 × 720 (siehe test_workshop_drum_layout).
const POOL := Rect2(2916.4, 1994.8, 585.0, 487.5)
const CELL := Vector2(16.4, 40.5)
const FACE := 55.46
const U := 5.042
const HUB_BOTTOM := 3127.3

var view: WorkshopView
var run: GameRun
var frame: Dictionary

func before_each() -> void:
	run = GameRun.new_run()
	view = WorkshopView.new()
	add_child_autofree(view)
	view.unit_px = U
	view.data_cell_px = CELL
	view.die_face_px = FACE
	frame = WorkshopView.drum_layout(POOL, PackDrawerView.lie_cell(CELL), FACE, U, HUB_BOTTOM)
	var bounds: Rect2 = frame["bounds"]
	view.position = bounds.position
	view.size = bounds.size
	view.drum_frame = frame
	view.run = run

func _drawer_rect() -> Rect2:
	return view._drawer.get_global_rect() if view._drawer != null else Rect2()

func _slice_rects() -> Array[Rect2]:
	var rects: Array[Rect2] = []
	for slot in view._slot_buttons:
		rects.append(slot.get_global_rect())
	return rects

func _seat_rect() -> Rect2:
	var seat: Control = view.get_node("Street/ActionSeat")
	return seat.get_global_rect()

func _assert_same(before: Array[Rect2], after: Array[Rect2], what: String) -> void:
	assert_eq(after.size(), before.size(), "%s: dieselbe Zahl Scheiben" % what)
	for i in before.size():
		assert_eq(after[i], before[i], "%s: Scheibe %d steht unverrückt" % [what, i + 1])

# --- Die Kette --------------------------------------------------------------------

func test_the_slices_stand_on_the_reported_chain() -> void:
	await wait_frames(2)
	var slices: Array = frame["slices"]
	var rects := _slice_rects()
	assert_eq(rects.size(), view.slot_count(), "je belegbarer Scheibe ein Knopf")
	for i in rects.size():
		assert_true(rects[i].is_equal_approx(slices[i]), "Scheibe %d liegt auf der Kette" % (i + 1))
		if i > 0:
			assert_gt(rects[i].position.x, rects[i - 1].position.x, "Scheibe 1 LINKS")
	assert_eq(view.drum_pit_rect(), frame["pit"], "der Graben ist die Kette")

func test_slot_at_finds_the_slice_under_the_pointer() -> void:
	await wait_frames(2)
	for i in view.slot_count():
		assert_eq(view.slot_at((frame["slices"][i] as Rect2).get_center()), i)
	assert_eq(view.slot_at(POOL.get_center()), -1, "neben der Walze trifft nichts")

func test_the_equation_stands_on_the_chain() -> void:
	await wait_frames(2)
	for pair: Array in [["PodiumScreen", "podium_net"], ["UpgradesScreen", "upgrades"],
			["PreviewScreen", "preview"]]:
		assert_true(view.get_node("Street/%s" % pair[0]).get_global_rect().is_equal_approx(
			frame[pair[1]]), "%s steht auf der Kette" % pair[0])
	for gone in ["UpgradesScreenHead", "ResultScreenHead", "PlusSign", "EqualsSign",
			"OriginalScreen", "ResultScreen"]:
		assert_null(view.get_node_or_null("Street/%s" % gone), "%s ist ein Körper bzw. fort" % gone)
	assert_eq(view.sign_rects_px().size(), 1, "das Zeichen-Feld des Umschalters ist gemeldet")
	assert_true(view.get_node("Street/ResultToggle").get_global_rect().is_equal_approx(
		view.sign_rects_px()[0]), "der Umschalter liegt auf dem +")
	assert_true((frame["podium_net"] as Rect2).encloses(Rect2(view.ist_net_center() - Vector2.ONE,
		Vector2.ONE * 2.0)), "der Parkplatz des Ergebnis-Netzes liegt in der Die-View")
	assert_lt(view.info_rect_px().end.y, view.drum_pit_rect().position.y,
		"der Info-Schirm liegt über der Walze")
	assert_true(view.preview_rect_px().is_equal_approx(frame["preview"]))

## Vorschau, Podest, Prägen und seit der AUSLAGE (Runde 2) auch UPGRADES, Umschalter und Busse
## bleiben nach einem Neuaufbau fort, solange die Öffnung steht.
func test_an_opening_hides_the_equation_across_a_rebuild() -> void:
	await wait_frames(2)
	view.opening_shown = true
	view.refresh()
	await wait_frames(1)
	for node_name in ["ActionSeat", "PodiumPlate", "PreviewScreen", "Traces", "ResultToggle",
			"UpgradesScreen"]:
		assert_false((view.get_node("Street/%s" % node_name) as CanvasItem).visible,
			"%s auch nach einem Neuaufbau fort" % node_name)
	assert_false(view._podium_view_host.visible, "die Die-View des Podests auch")
	view.opening_shown = false
	assert_true((view.get_node("Street/ActionSeat") as CanvasItem).visible)

func test_the_magazine_stands_under_the_drum_with_four_columns() -> void:
	await wait_frames(2)
	var shelf: Rect2 = frame["shelf"]
	assert_true(_drawer_rect().is_equal_approx(shelf), "genau das Sorten-Rechteck der Kette")
	assert_true(view.shelf_rect_global().is_equal_approx(shelf))
	assert_gt(_drawer_rect().position.y, view.drum_pit_rect().end.y)
	assert_eq(PackDrawerView.places_for(view.shelf_pit_rect().size, CELL),
		PackDrawerView.PLACES, "jede Spalte zeigt PLACES Reihen")
	assert_eq(view.shelf_window_cards(), PackDrawerView.PLACES * PackDrawerView.ACROSS)
	var columns: Array = frame["columns"]
	for column in PackDrawerView.COLUMNS:
		assert_true(view.shelf_column_rect(column).is_equal_approx(columns[column]),
			"Spalte %d" % column)
		assert_true(view.shelf_pit_rect().encloses(view.shelf_column_rect(column)))
		assert_true(view.shelf_tray_rects()[column].is_equal_approx(frame["trays"][column]),
			"Tray %d samt Fassung" % column)

## Die Gruben des Magazins enden auf der Hub-Unterkante, Fassung und Leisten auf der Anzeige.
func test_the_shelf_pits_end_on_the_hub_bottom() -> void:
	await wait_frames(2)
	for column in PackDrawerView.COLUMNS:
		assert_almost_eq(view.shelf_column_rect(column).end.y, HUB_BOTTOM, 0.01)
	assert_lte(view.bench_rect().end.y, float(TableScreen.RESOLUTION.y))
	assert_lt(view.stamp_seat_px().end.y, HUB_BOTTOM)

func test_the_stamp_seat_stands_beside_the_preview() -> void:
	await wait_frames(2)
	var seat := _seat_rect()
	var preview: Rect2 = frame["preview"]
	assert_true(seat.is_equal_approx(view.stamp_seat_px()), "der Sitz IST der gemeldete")
	assert_gt(seat.position.x, preview.end.x, "rechts von der Vorschau")
	assert_almost_eq(seat.get_center().y, preview.get_center().y, 0.01, "mittig zu ihr")

func test_the_chamber_lies_under_the_podium_plate() -> void:
	await wait_frames(2)
	var chamber := view.chamber_rect_px()
	var plate := view.podium_plate_px()
	assert_eq(chamber, frame["chamber"])
	assert_true(view.podium_rect_px().grow(0.05).encloses(chamber),
		"die Grube bleibt im Podest-Platz")
	assert_true(chamber.is_equal_approx(plate), "sie ist so groß wie die Platte")
	var die_edge := FACE  # eine Würfelfläche = eine Kante
	assert_gt(chamber.size.x, die_edge * 3.0, "Würfel und Kabel haben Platz")
	# Der Pool-Schacht (Wand und Fuge) reicht nicht an sie heran, nichts sonst liegt darauf.
	var wall_px := LiftShaftView.WALL * 2.0 * 37.5
	assert_gt(chamber.position.x, POOL.end.x + wall_px, "der Pool-Hohlraum schneidet sie nie")
	for rect: Rect2 in [view.drum_pit_rect(), _seat_rect(), view.shelf_rect_global(),
			view.info_rect_px(), frame["upgrades"], view._global(view.podium_net_rect())]:
		assert_false(chamber.intersects(rect), "die Kammer überlappt nichts der Kette")

func test_the_podium_anchor_is_the_chamber_centre() -> void:
	await wait_frames(2)
	var centre := view.chamber_rect_px().get_center()
	assert_almost_eq(view.podium_stage_center().distance_to(centre), 0.0, 0.01,
		"der Würfel sinkt senkrecht genau in die Mitte der Grube")
	assert_eq(view.target_net_center(), view.podium_stage_center(), "EIN Platz für den Würfel")
	var plate := view.podium_plate_px()
	assert_almost_eq(centre.x, plate.get_center().x, 0.01, "quer mittig auf der Platte")
	assert_gte(centre.y - plate.position.y,
		WorkshopView.PODIUM_TILT_TRIM + FACE * WorkshopView.PODIUM_HEAD_FACES,
		"oben bleibt Platte für den schwebenden Würfel")

func test_the_hit_rects_cover_column_magazine_and_podium() -> void:
	await wait_frames(2)
	var hits := view.hit_rects()
	var covered := func(point: Vector2) -> bool:
		for rect in hits:
			if rect.has_point(point):
				return true
		return false
	assert_true(covered.call((frame["slices"][0] as Rect2).get_center()), "die Scheiben")
	for tray: Rect2 in frame["trays"]:
		assert_true(covered.call(tray.get_center()), "jeder Tray des Magazins")
	var felt := ((frame["trays"][0] as Rect2).end.x + (frame["trays"][1] as Rect2).position.x) * 0.5
	assert_false(covered.call(Vector2(felt, (frame["trays"][0] as Rect2).get_center().y)),
		"der Filz zwischen zwei Trays nicht")
	assert_true(covered.call(_seat_rect().get_center()), "der Präge-Sitz")
	assert_true(covered.call(view.chamber_rect_px().get_center()), "das Podest samt Kammer")
	assert_true(covered.call(view.info_rect_px().get_center()), "der Info-Schirm")
	assert_true(covered.call((frame["upgrades"] as Rect2).get_center()), "UPGRADES")
	assert_true(covered.call(view.sign_rects_px()[0].get_center()), "der Umschalter")
	assert_true(covered.call(view.preview_rect_px().get_center()), "die Vorschau")
	assert_true(view.bench_rect().encloses(_drawer_rect()), "bench_rect deckt das Magazin")

## Eine Öffnung braucht die Zone: Vorschau, Podest, Prägen, Info-Schirm und seit der AUSLAGE
## (Runde 2) auch UPGRADES samt Umschalter sind fort und nehmen keinen Klick; Walze und
## Magazin bleiben und antworten.
func test_an_opening_hides_preview_podium_and_stamp() -> void:
	await wait_frames(2)
	var before := view.hit_rects().size()
	view.opening_shown = true
	var street := view.get_node("Street")
	for node_name in WorkshopView.EQUATION_NODES:
		var node := street.get_node_or_null(node_name) as CanvasItem
		assert_not_null(node, "%s steht im Fenster" % node_name)
		if node != null:
			assert_false(node.visible, "%s ist fort" % node_name)
	var hits := view.hit_rects()
	assert_eq(hits.size(), before - 5, "Vorschau, Info, Podest, Präge-Sitz und UPGRADES melden nichts")
	for point: Vector2 in [view.podium_plate_px().get_center(), _seat_rect().get_center(),
			view.preview_rect_px().get_center(), (frame["upgrades"] as Rect2).get_center(),
			view.sign_rects_px()[0].get_center()]:
		for rect in hits:
			assert_false(rect.has_point(point), "die Zone nimmt keinen Klick")
	for point: Vector2 in [(frame["slices"][0] as Rect2).get_center(),
			(frame["trays"][0] as Rect2).get_center()]:
		var hit := false
		for rect in hits:
			hit = hit or rect.has_point(point)
		assert_true(hit, "außerhalb der Zone nimmt es weiter")
	assert_false(view._podium_view_host.visible, "die Die-View des Podests ist fort")
	view.opening_shown = false
	for node_name in WorkshopView.EQUATION_NODES:
		var node := street.get_node_or_null(node_name) as CanvasItem
		if node != null:
			assert_true(node.visible, "%s kommt zurück" % node_name)
	assert_eq(view.hit_rects().size(), before)

func test_the_strip_has_no_window_background() -> void:
	await wait_frames(2)
	assert_true(view.get_theme_stylebox("panel") is StyleBoxEmpty, "das Fenster malt nichts")
	for slot in view._slot_buttons:
		assert_true(slot.get_theme_stylebox("normal") is StyleBoxEmpty,
			"die Scheibe malt nichts - dort ist ohnehin das Loch")

# --- Eine Karte stecken, zurücknehmen, leerlaufen, liefern: nichts wandert ---------

func test_slotting_a_card_moves_nothing_on_the_page() -> void:
	run.grant_pack(Pack.number_pack())
	run.grant_pack(Pack.number_pack())
	await wait_frames(2)
	var fach := _drawer_rect()
	var slices := _slice_rects()
	var seat := _seat_rect()
	assert_true(view._action_button.visible, "der Knopf steht schon vorher")
	assert_true(view._action_button.disabled, "grau, solange nichts steckt")
	view.slot_pack(run.owned_packs[0].pack_uid)
	await wait_frames(2)
	assert_true(view._action_button.visible, "der Knopf ist da")
	assert_eq(_seat_rect(), seat, "sein Sitz steht")
	assert_eq(_drawer_rect(), fach, "das Fach steht unverrückt")
	_assert_same(slices, _slice_rects(), "gesteckt")

func test_taking_the_card_back_out_moves_nothing_either() -> void:
	run.grant_pack(Pack.number_pack())
	view.slot_pack(run.owned_packs[0].pack_uid)
	await wait_frames(2)
	var fach := _drawer_rect()
	var slices := _slice_rects()
	view.clear_press_slot(0)
	await wait_frames(2)
	assert_true(view._action_button.disabled, "ohne Karte steht er wieder grau")
	assert_eq(_drawer_rect(), fach, "zurückgenommen: das Fach steht")
	_assert_same(slices, _slice_rects(), "zurückgenommen")

func test_a_click_on_a_filled_slice_sends_the_card_home() -> void:
	run.grant_pack(Pack.number_pack())
	view.slot_pack(run.owned_packs[0].pack_uid)
	await wait_frames(2)
	var slot: Button = view._slot_buttons[0]
	assert_false(slot.disabled, "die belegte Scheibe nimmt den Klick")
	assert_true(view._slot_buttons[1].disabled, "die leere nicht")
	slot.pressed.emit()
	await wait_frames(2)
	assert_true(view.press_slot_uids().is_empty(), "die Karte ist zurück im Magazin")

func test_an_emptied_magazine_keeps_its_drawer() -> void:
	run.grant_pack(Pack.number_pack())
	await wait_frames(2)
	var fach := _drawer_rect()
	view.slot_pack(run.owned_packs[0].pack_uid)
	await wait_frames(2)
	assert_true(view.drawer_entries().is_empty(), "das Magazin ist leer")
	assert_eq(_drawer_rect(), fach, "leergelaufen: das Fach steht weiter")

func test_a_delivery_lands_on_the_standing_anchor() -> void:
	run.grant_pack(Pack.number_pack())
	var uid := run.owned_packs[0].pack_uid
	view.expect_pack_delivery(uid)
	await wait_frames(2)
	var fach := _drawer_rect()
	var anchor := view.pack_anchor_px(uid)
	view.deliver_pack(uid)
	await wait_frames(2)
	assert_not_null(view._drawer.pack_button(uid), "die Ware liegt da")
	assert_eq(_drawer_rect(), fach, "geliefert: das Fach steht")
	assert_eq(view.pack_anchor_px(uid), anchor, "auf demselben Anker wie vorher")

func test_a_cassette_tap_reaches_the_slice_through_the_forward_region() -> void:
	for i in 6:
		run.grant_pack(Pack.number_pack())
	await wait_frames(2)
	var uid := run.owned_packs[0].pack_uid
	var chip := view._drawer.pack_button(uid)
	assert_not_null(chip, "die Kassette hat einen Chip-Knopf")
	var px := chip.get_global_rect().get_center()
	assert_true(TableScreen.window_takes_pixel(view, view.shelf_rect_global(), px, true,
		false), "der Klick auf die Kassette wird an das Fenster weitergereicht")
	chip.pressed.emit()
	await wait_frames(2)
	assert_eq(view.press_slot_uids(), [uid] as Array[int], "sie liegt auf Scheibe 1")

func test_the_pit_hangs_on_the_standing_drawer_rect() -> void:
	run.grant_pack(Pack.number_pack())
	run.grant_pack(Pack.material_pack())
	await wait_frames(2)
	var pit := view.shelf_pit_rect()
	assert_true(_drawer_rect().encloses(pit), "das Loch liegt IM Fach")
	view.slot_pack(run.owned_packs[0].pack_uid)
	await wait_frames(2)
	assert_eq(view.shelf_pit_rect(), pit, "gesteckt: die Grube steht")

# --- Der Sitz ---------------------------------------------------------------------

func test_the_seat_still_carries_its_widest_label() -> void:
	run.grant_pack(Pack.number_pack())
	view.slot_pack(run.owned_packs[0].pack_uid)
	await wait_frames(2)
	var button := view._action_button
	var font: Font = button.get_theme_font("font")
	var px: int = button.get_theme_font_size("font_size")
	var text := font.get_string_size(WorkshopView.ACTION_WIDEST, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	assert_lte(text + U * 1.2, _seat_rect().size.x,
		"die breiteste Aufschrift paßt samt Rand in den Sitz")

func test_the_seat_rect_is_byte_stable_through_the_cycle() -> void:
	await wait_frames(2)
	var seat := _seat_rect()
	run.grant_pack(Pack.number_pack())
	await wait_frames(2)
	assert_eq(_seat_rect(), seat, "eine Kassette im Magazin")
	view.slot_pack(run.owned_packs[0].pack_uid)
	await wait_frames(2)
	assert_eq(_seat_rect(), seat, "gesteckt")
	assert_eq(view._action_button.text, "Prägen 1/%d" % run.series_slots(),
		"nur die Aufschrift zählt mit")
	view.choose_index(0)
	await wait_frames(2)
	assert_eq(_seat_rect(), seat, "mit gewähltem Ziel")

# --- Die Netze --------------------------------------------------------------------

func test_every_net_shares_the_die_view_cell() -> void:
	view.choose_index(0)
	view.slot_pack(run.grant_pack(Pack.number_pack()).pack_uid)
	await wait_frames(2)
	var cell := view.podium_cell()
	assert_almost_eq(cell, FACE * WorkshopView.PODIUM_FACE_GAIN, 0.01, "die Würfelfläche")
	assert_almost_eq(view.net_cell(U), cell, 0.001, "das Zellmaß der Gleichung")
	assert_almost_eq(view._net.cell, cell, 0.001, "ERGEBNIS")
	view.result_shown = false
	assert_almost_eq(view._podium_net.cell, cell, 0.001, "ORIGINAL")
	assert_lte(DieNetView.net_size(cell).x, (frame["upgrades"] as Rect2).size.x,
		"und es paßt in UPGRADES")

func test_without_a_die_original_is_the_empty_cross() -> void:
	await wait_frames(2)
	assert_null(view.target_die(), "kein Ziel gewählt")
	assert_null(view._podium_net, "ORIGINAL zeigt keinen Würfel")
	var cross: Control = view._podium_view_host.get_child(0)
	assert_eq(cross.name, "EmptyNet", "sondern das leere Kreuz")
	assert_eq(cross.get_child_count(), 6, "sechs leere Zellen")
	view.choose_index(0)
	await wait_frames(2)
	assert_eq(view._podium_net.def, view.chosen_die(), "gewählt steht er auf dem Podest")
	view.slot_pack(run.grant_pack(Pack.number_pack()).pack_uid)
	view.result_shown = false
	await wait_frames(2)
	assert_eq(view._podium_net.def, view.target_die(), "als Ziel bleibt er dort (ORIGINAL)")
	assert_true(view._podium_net.projection.is_empty(), "schlicht, ohne Vorschau")

func test_the_net_lives_in_the_window() -> void:
	await wait_frames(2)
	assert_eq(view._net.get_parent(), view, "das ERGEBNIS-Netz hängt im Fenster")
	assert_false("net_pane" in view, "die Glas-Scheibe ist gestorben")

## Ohne gemeldete Kette (kopflos) rechnet das Fenster sie selbst ab dem Ursprung.
func test_without_a_reported_chain_the_window_still_lays_out() -> void:
	var bare := WorkshopView.new()
	add_child_autofree(bare)
	bare.run = run
	await wait_frames(2)
	assert_eq(bare._slot_buttons.size(), bare.slot_count())
	assert_gt(bare.slice_rect(7).position.x, bare.slice_rect(0).position.x)

# --- Der UMSCHALTER und die VORSCHAU (Layout D) --------------------------------------

func _target_with_card() -> void:
	view.choose_index(0)
	var pack := run.grant_pack(Pack.number_pack())
	pack.stamp_net = StampNet.empty_net()
	pack.stamp_net[0] = StampNet.value_cell(3)
	view.slot_pack(pack.pack_uid)

## Der Umschalter wechselt die Die-View zwischen ERGEBNIS und ORIGINAL; sichtbar ist genau
## eines, und der Zustand überlebt Neuaufbau und Wahl.
func test_the_toggle_switches_the_die_view_and_survives_a_rebuild() -> void:
	_target_with_card()
	await wait_frames(2)
	var seen: Array = []
	view.result_toggled.connect(func(on: bool) -> void: seen.append(on))
	assert_true(view.result_shown, "Standard: ERGEBNIS")
	assert_eq(view.die_view_label(), "ERGEBNIS")
	assert_true(view._net.visible, "das Ergebnis-Netz steht")
	assert_false(view._podium_view_host.visible, "die schlichte Die-View nicht")
	assert_false(view._net.projection.is_empty(), "mit der Vorschau der Serie")
	(view.get_node("Street/ResultToggle") as Button).pressed.emit()
	assert_false(view.result_shown)
	assert_eq(seen, [false], "gemeldet")
	assert_eq(view.die_view_label(), "ORIGINAL")
	assert_false(view._net.visible)
	assert_true(view._podium_view_host.visible)
	assert_eq(view._podium_net.def, view.chosen_die(), "ORIGINAL zeigt den Würfel schlicht")
	view.refresh()
	await wait_frames(1)
	assert_false(view.result_shown, "der Neuaufbau rührt ihn nicht an")
	assert_false(view._net.visible)
	view.choose_index(1)
	assert_false(view.result_shown, "eine andere Wahl auch nicht")
	view.toggle_result()
	assert_true(view.result_shown)
	assert_true(view._net.visible)
	view.toggle_result()
	view.run = GameRun.new_run()
	assert_true(view.result_shown, "der Laufwechsel setzt ihn zurück")

## Ohne etwas zu rechnen zeigen beide Stellungen dasselbe.
func test_without_a_series_both_positions_show_the_same() -> void:
	view.choose_index(0)
	await wait_frames(2)
	assert_eq(view.die_view_mode(), "plain")
	view.toggle_result()
	assert_eq(view.die_view_mode(), "plain")
	assert_eq(view.die_view_label(), "ORIGINAL")

## Die VORSCHAU zeigt den überfahrenen Würfel samt der Serie auf ihm - gebucht wird nichts;
## die Die-View des Podests bleibt beim gewählten.
func test_the_preview_shows_the_hovered_die_and_the_podium_keeps_the_chosen() -> void:
	_target_with_card()
	await wait_frames(2)
	var chosen := view.chosen_die()
	var other := run.owned_pool[1]
	other.set_face_material(0, DieMaterial.GOLD)  # eine Seite, die etwas zu sagen hat
	var faces := other.faces.duplicate()
	var packs := run.owned_packs.size()
	assert_null(view.preview_die(), "ohne Zeiger das leere Kreuz")
	view.hover_die = other
	assert_eq(view.preview_die(), other, "die Vorschau zeigt den überfahrenen")
	assert_eq(view._preview_net.projection, run.resolve_series(view.press_slot_uids(), other),
		"dieselbe Rechnung wie die Vorschau des Podests")
	assert_eq(view.shown_die(), chosen, "das Podest bleibt beim gewählten")
	assert_eq(view._net.def, chosen)
	assert_eq(view.die_view_label(), "ERGEBNIS")
	assert_eq(other.faces, faces, "gebucht wird nichts")
	assert_eq(run.owned_packs.size(), packs)
	await wait_frames(2)
	var face_px := view._preview_net.get_global_rect().position + DieNetView.cell_position(0,
		view.podium_cell()) + Vector2.ONE * view.podium_cell() * 0.5
	assert_string_starts_with(view.net_hint_owner_at(face_px), "Vorschau · ")
	view.toggle_result()
	assert_eq(view.preview_die(), other)
	assert_true(view._preview_net.projection.is_empty(), "AUS: schlicht")
	view.toggle_result()
	view.hover_die = null
	assert_null(view.preview_die(), "ohne Zeiger wieder das leere Kreuz")

## Während einer Öffnung schweigen Vorschau und Podest - die Auslage der Zone spricht.
func test_preview_and_podium_are_silent_during_an_opening() -> void:
	_target_with_card()
	run.owned_pool[1].set_face_material(0, DieMaterial.GOLD)
	view.chosen_die().set_face_material(0, DieMaterial.GOLD)
	view.hover_die = run.owned_pool[1]
	await wait_frames(2)
	var podium_px := view._net.get_global_rect().position + DieNetView.cell_position(0,
		view.podium_cell()) + Vector2.ONE * view.podium_cell() * 0.5
	assert_ne(view.net_hint_at(podium_px), "", "ohne Öffnung spricht das Podest")
	var face_px := view._preview_net.get_global_rect().position + DieNetView.cell_position(0,
		view.podium_cell()) + Vector2.ONE * view.podium_cell() * 0.5
	assert_string_starts_with(view.net_hint_owner_at(face_px), "Vorschau · ")
	view.opening_shown = true
	assert_eq(view.net_hint_at(face_px), "", "die Vorschau schweigt unter der Zone")
	assert_true(view.face_hit_at(face_px).is_empty())
	assert_eq(view.net_hint_at(podium_px), "", "das Podest schweigt unter der Zone")

## Eine überfahrene Magazin-Karte zeigt ihr Prägenetz in der Vorschau.
func test_a_hovered_card_shows_its_net_in_the_preview() -> void:
	await wait_frames(2)
	var pack := run.grant_pack(Pack.number_pack())
	view.hover_die = run.owned_pool[0]
	view._hover_pack_uid = pack.pack_uid
	view._fill_preview()
	assert_eq(view.preview_mode(), "pack", "die Karte geht vor")
	assert_null(view.preview_die())
	assert_eq(view._preview_host.get_child_count(), 1)
	view._hover_pack_uid = 0
	view._fill_preview()
	assert_eq(view.preview_mode(), "die")

## Während der Zeremonie zeigt die Vorschau schlicht - das tickende Netz gehört dem Prägen.
func test_the_preview_is_plain_during_the_ceremony() -> void:
	_target_with_card()
	await wait_frames(2)
	view.pull_lever()
	assert_true(view.burning())
	var ticking := view._net.def
	view.hover_die = run.owned_pool[1]
	assert_eq(view.preview_die(), run.owned_pool[1])
	assert_true(view._preview_net.projection.is_empty(), "in der Zeremonie keine Rechnung")
	assert_eq(view._net.def, ticking, "das Netz tickt weiter")
	view.skip_ceremony()
