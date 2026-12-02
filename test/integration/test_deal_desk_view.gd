extends GutTest
## Die Hub-Seite BOSS-WÜRFEL der Deal-Wahl (DealDeskView): wählen, wechseln (Lage je Karte
## gemerkt), anheften, drehen, über die Kante legen, Unterschreiben erst mit Lage, Boss-Runde.

var view: DealDeskView
var run: GameRun

func before_each() -> void:
	view = add_child_autofree(DealDeskView.new())
	view.size = Vector2(1068, 1125)
	run = GameRun.new_run()

## Legt die Auslage aus den Stempeln (je Karte einer) und schlägt die Seite auf.
func _open_with(stamps: Array) -> void:
	run.route_offers.clear()
	for stamp: BossStamp in stamps:
		run.route_offers.append({GameRun.CARD_TIER: stamp.tier, GameRun.CARD_BOSS: false,
			GameRun.CARD_TREAT: true, GameRun.CARD_MALUS: [] as Array[String], GameRun.CARD_STAMP: stamp})
	view.open(run)

func _sorted(list: Array) -> Array:
	var out := []
	for item in list:
		out.append(item)
	out.sort()
	return out

func test_nothing_is_selected_and_signing_is_dead() -> void:
	_open_with([BossStamp.make(BossStamp.PUNKT, [StampNet.value_cell(4)])])
	assert_eq(view.selected(), -1)
	assert_false(view.can_sign())
	assert_true(view.sign_button.disabled)
	assert_eq(view.hint_text(), DealDeskView.PICK_HINT)
	assert_false(view.sign_deal(), "ohne Wahl meldet nichts")
	assert_gt(view.cell_size(), 100.0, "das Netz ist groß")

func test_the_net_and_the_stamp_lie_on_the_page() -> void:
	_open_with([BossStamp.make(BossStamp.LINIE4, [StampNet.value_cell(1), StampNet.value_cell(1),
		StampNet.value_cell(1), StampNet.value_cell(1)])])
	view.select(0)
	var page := Rect2(Vector2.ZERO, view.size)
	assert_true(page.encloses(view.focus_rect()))
	for f in GameRun.BOSS_DIE_FACES:
		assert_true(view.focus_rect().encloses(view.cell_rect(f)), "Zelle %d im Rahmen" % f)
		assert_false(view.cell_rect(f).intersects(view.stamp_rect()), "Netz und Stempel überlappen nicht")
	for button: Button in [view.rotate_back_button, view.rotate_button, view.sign_button]:
		assert_true(view.focus_rect().encloses(button.get_rect()), "%s im Rahmen" % button.name)
		assert_false(button.get_rect().intersects(view.net_rect()))
	var stamp := view.find_child("Stamp", true, false) as Control
	assert_not_null(stamp)
	assert_almost_eq((stamp.find_child("Cell_0", false, false) as Control).size.x, view.stamp_cell_size(), 0.5)
	assert_lt(view.stamp_cell_size(), view.cell_size(), "der Stempel liegt kleiner neben dem Netz")

func test_the_pointer_shows_a_ghost_and_books_nothing() -> void:
	_open_with([BossStamp.make(BossStamp.PUNKT, [StampNet.value_cell(4)])])
	view.select(0)
	view.hover_at(view.cell_rect(0).get_center())
	var ghost := view.ghost()
	assert_true(bool(ghost.get("valid", false)))
	assert_eq(ghost["faces"], [0] as Array[int])
	var cell := view.find_child("Face_0", true, false) as Panel
	var digit := cell.get_child(0) as Label
	assert_eq(digit.text, "5")
	assert_eq(digit.get_theme_color("font_color"), DieFaceDisplay.PREVIEW_NUMBER_COLOR)
	assert_eq(run.boss_die.faces[0], 1, "der Geist bucht nichts")
	assert_false(view.can_sign(), "nur gezeigt, nicht angeheftet")

func test_a_fizzling_cell_says_why() -> void:
	_open_with([BossStamp.make(BossStamp.PUNKT, [StampNet.dope_cell()])])
	view.select(0)
	view.hover_at(view.cell_rect(4).get_center())
	assert_eq((view.ghost()["fizzled"] as Array).size(), 1)
	assert_string_contains(view.hint_text(), "kein Material")

func test_a_click_pins_and_another_moves() -> void:
	_open_with([BossStamp.make(BossStamp.PAAR, [StampNet.value_cell(2), StampNet.value_cell(3)])])
	view.select(0)
	assert_true(view.click_at(view.cell_rect(5).get_center()))
	assert_eq(int(view.pin_of(0)["face"]), 5)
	assert_true(view.can_sign())
	assert_false(view.sign_button.disabled)
	view.hover_at(Vector2(-1000, -1000))
	assert_true(bool(view.ghost().get("valid", false)), "die Lage bleibt stehen, wenn der Zeiger geht")
	assert_eq(view.hint_text(), "", "angeheftet schweigt die Hinweis-Zeile")
	assert_true(view.click_at(view.cell_rect(2).get_center()))
	assert_eq(int(view.pin_of(0)["face"]), 2, "versetzt")

func test_rotate_turns_a_pinned_placement_in_place() -> void:
	_open_with([BossStamp.make(BossStamp.LINIE3, [StampNet.value_cell(1), StampNet.value_cell(1),
		StampNet.value_cell(1)])])
	view.select(0)
	view.click_at(view.cell_rect(0).get_center())
	view.hover_at(Vector2(-1000, -1000))
	var flat := _sorted(view.ghost()["faces"])
	assert_eq(flat, [0, 1, 4], "waagerecht um Seite 0")
	var shape := (view.find_child("Stamp", true, false) as Control).size
	view.rotate_button.pressed.emit()
	assert_eq(view.turns(), 1)
	assert_eq(int(view.pin_of(0)["face"]), 0, "gedreht an Ort")
	assert_eq(int(view.pin_of(0)["turns"]), 1)
	assert_eq(_sorted(view.ghost()["faces"]), [0, 2, 3], "senkrecht über Deckel und Boden")
	var upright := (view.find_child("Stamp", true, false) as Control).size
	assert_almost_eq(upright.x, shape.y, 0.5)
	assert_true(view.click_at(view.stamp_rect().get_center()), "ein Klick auf den Stempel dreht ebenso")
	assert_eq(view.turns(), 2)

func test_a_placement_runs_over_the_edge() -> void:
	_open_with([BossStamp.make(BossStamp.LINIE4, [StampNet.value_cell(1), StampNet.value_cell(2),
		StampNet.value_cell(3), StampNet.value_cell(4)])])
	view.select(0)
	view.hover_at(view.cell_rect(5).get_center())
	var faces: Array = view.ghost()["faces"]
	assert_eq(_sorted(faces), [0, 1, 4, 5], "über die Kante auf den ganzen Ring")
	for f in faces:
		assert_true(view.find_child("Face_%d" % f, true, false) != null)

func test_each_card_remembers_its_placement() -> void:
	_open_with([BossStamp.make(BossStamp.PUNKT, [StampNet.value_cell(2)]),
		BossStamp.make(BossStamp.PAAR, [StampNet.value_cell(1), StampNet.value_cell(1)])])
	view.select(0)
	view.click_at(view.cell_rect(3).get_center())
	view.select(1)
	assert_false(view.can_sign(), "die zweite Karte liegt noch nicht")
	view.rotate()
	view.click_at(view.cell_rect(4).get_center())
	view.hover_at(Vector2(-1000, -1000))
	view.select(0)
	assert_eq(int(view.pin_of(0)["face"]), 3)
	assert_eq(view.ghost()["faces"], [3] as Array[int])
	view.select(1)
	assert_eq(int(view.pin_of(1)["face"]), 4)
	assert_eq(view.turns(), 1)
	view.open(run)
	assert_eq(view.selected(), 1, "dieselbe Auslage läßt alles stehen")
	run.roll_route_offers()
	view.open(run)
	assert_eq(view.selected(), -1, "eine neue Auslage räumt")
	assert_true(view.pin_of(0).is_empty())

func test_signing_reports_the_pinned_placement() -> void:
	_open_with([BossStamp.make(BossStamp.PUNKT, [StampNet.value_cell(2)]),
		BossStamp.make(BossStamp.T4, [StampNet.value_cell(1), StampNet.value_cell(1),
			StampNet.value_cell(1), StampNet.value_cell(1)])])
	var reports: Array = []
	view.deal_signed.connect(func(index: int, face: int, cell: int, turns: int) -> void:
		reports.append([index, face, cell, turns]))
	view.select(1)
	view.rotate()
	view.click_at(view.cell_rect(3).get_center())
	view.sign_button.pressed.emit()
	assert_eq(reports, [[1, 3, view.grip_cell(), 1]])
	assert_eq(view.grip_cell(), 1, "beim T-Stück liegt die Mitte unter dem Zeiger")
	var preview := run.stamp_preview(1, 3, 1, 1)
	assert_true(run.take_route(1, 3, 1, 1))
	assert_eq(run.boss_die_state()["faces"], preview["after"])
	view.seal()
	assert_false(view.can_sign())
	assert_false(view.sign_button.visible)

func test_the_boss_round_signs_once_selected() -> void:
	run.round_number = GameRun.GOAL_BLOCK
	run.roll_route_offers()
	view.open(run)
	assert_false(view.can_sign())
	view.select(2)
	assert_true(view.can_sign(), "eine Boss-Karte braucht keine Lage")
	assert_false(view.rotate_button.visible)
	var soul := String(run.route_offers[2][GameRun.CARD_SOUL])
	var chip := view.find_child("Net", true, false)
	assert_not_null(chip)
	assert_string_contains(view._summary.text, Essence.by_id(soul).display_name)
	assert_eq(view.hint_text(), DealDeskView.BOSS_HINT)
	var reports: Array = []
	view.deal_signed.connect(func(index: int, face: int, _cell: int, _turns: int) -> void:
		reports.append([index, face]))
	assert_true(view.sign_deal())
	assert_eq(reports, [[2, -1]])

func test_the_mouse_reaches_it_through_gui_input() -> void:
	_open_with([BossStamp.make(BossStamp.PUNKT, [StampNet.value_cell(2)])])
	view.select(0)
	var motion := InputEventMouseMotion.new()
	motion.position = view.cell_rect(2).get_center()
	view._gui_input(motion)
	assert_true(bool(view.ghost().get("valid", false)))
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = motion.position
	view._gui_input(press)
	assert_eq(int(view.pin_of(0)["face"]), 2)

func test_a_flash_lights_the_stamped_cells() -> void:
	_open_with([BossStamp.make(BossStamp.PUNKT, [StampNet.value_cell(2)])])
	view.flash_faces([1, 4])
	assert_true(view.flashing(1))
	assert_true(view.flashing(4))
	assert_false(view.flashing(0))
	await wait_seconds(DealDeskView.FLASH_TIME + 0.2)
	assert_false(view.flashing(1), "und klingt ab")

func test_reset_clears_everything() -> void:
	_open_with([BossStamp.make(BossStamp.PUNKT, [StampNet.value_cell(2)])])
	view.select(0)
	view.click_at(view.cell_rect(0).get_center())
	view.reset()
	assert_eq(view.selected(), -1)
	assert_true(view.pin_of(0).is_empty())
	assert_null(view.run)

## Die AUSKUNFT unter den Knöpfen: Netz-Seite vor Stempel-Zelle der Seite vor Karten-Zelle.
func test_the_info_card_explains_the_cell_under_the_pointer() -> void:
	var rune_id: String = Rune.all()[0].id
	_open_with([BossStamp.make(BossStamp.PAAR, [StampNet.value_cell(6), StampNet.rune_cell(rune_id)])])
	view.select(0)
	var page := view.focus_rect()
	assert_true(page.encloses(view.info_rect()), "die Auskunft liegt im Rahmen")
	assert_false(view.info_rect().intersects(view.net_rect()))
	assert_false(view.info_rect().intersects(view.stamp_rect()))
	assert_string_contains(view.info_card().shown_key(), "+6", "ohne Zeiger spricht die Griff-Zelle")
	var stamp := view.find_child("Stamp", true, false) as Control
	var tile := stamp.find_child("Cell_0", false, false) as Control
	view.hover_at(stamp.position + tile.position + tile.size * 0.5)
	assert_string_contains(view.info_card().shown_key(), "+6", "die Augen-Zelle nennt ihren Zuwachs")
	view.hover_at(Vector2(-10, -10))
	assert_ne(view.info_card().shown_key(), "", "die Auskunft steht immer")
	view.set_card_cell(run.route_view_state()["cards"][0]["stamp"]["cells"][1])
	assert_string_contains(view.info_card().shown_key(), rune_id, "eine Karten-Zelle der Grube")
	view.hover_at(view.cell_rect(0).get_center())
	assert_true(view.info_card().shown_key().begins_with("7|"), "die Netz-Seite, wie sie nach dem Stempel wäre")

func test_the_info_card_stands_without_a_choice_and_shows_the_pinned_side() -> void:
	_open_with([BossStamp.make(BossStamp.PUNKT, [StampNet.value_cell(4)])])
	assert_ne(view.info_card().shown_key(), "", "ohne Wahl stehen leere Fächer")
	view.select(0)
	view.click_at(view.cell_rect(2).get_center())
	view.hover_at(Vector2(-10, -10))
	assert_true(view.info_card().shown_key().begins_with("5|"), "die angeheftete Seite nach dem Stempel")
