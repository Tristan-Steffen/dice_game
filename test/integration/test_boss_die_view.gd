extends GutTest
## Die Boss-Prämie auf der Hub-Startseite (BossDieView): alle sechs Seiten als Zellen,
## Stempel-Stand, Summe und Seele darunter, die Zell-Auskunft und das Aufblitzen.

var view: BossDieView
var run: GameRun

func before_each() -> void:
	view = add_child_autofree(BossDieView.new())
	view.unit_px = 8.0
	view.size = Vector2(420, 520)
	run = GameRun.new_run()

func _place_first(stamp: BossStamp) -> Array[int]:
	run.route_offers.clear()
	run.route_offers.append({GameRun.CARD_TIER: DealClause.Tier.ONE, GameRun.CARD_BOSS: false,
		GameRun.CARD_TREAT: true, GameRun.CARD_MALUS: [] as Array[String], GameRun.CARD_STAMP: stamp})
	var lay: Dictionary = stamp.placements()[0]
	assert_true(run.take_route(0, int(lay["face"]), int(lay["cell"]), int(lay["turns"])))
	return lay["faces"]

func test_a_blank_shows_six_cells_of_one() -> void:
	view.set_state(run.boss_die_state())
	for f in GameRun.BOSS_DIE_FACES:
		assert_not_null(view.cell_node(f), "Seite %d steht als Zelle" % f)
	assert_eq(view.sum_text(), "Summe 6")
	assert_eq(view.soul_text(), BossDieView.NO_SOUL)

func test_the_net_lies_inside_the_view() -> void:
	view.set_state(run.boss_die_state())
	var frame := Rect2(Vector2.ZERO, view.size).grow(0.5)
	for f in GameRun.BOSS_DIE_FACES:
		assert_true(frame.encloses(view.cell_rect(f)), "Zelle %d" % f)

func test_a_placed_stamp_shows_in_the_sum() -> void:
	_place_first(BossStamp.make(BossStamp.PAAR, [StampNet.value_cell(3), StampNet.value_cell(4)]))
	view.set_state(run.boss_die_state())
	assert_eq(view.sum_text(), "Summe 13")

func test_stamped_sides_stay_marked() -> void:
	view.set_state(run.boss_die_state())
	assert_false(view.stamped(0))
	var faces := _place_first(BossStamp.make(BossStamp.PUNKT, [StampNet.value_cell(4)]))
	view.set_state(run.boss_die_state())
	assert_true(view.stamped(faces[0]))
	assert_eq(view.progress_text(), "1 von 5 Stempeln · Summe 10")

func test_the_soul_shows_once_it_is_set() -> void:
	run.round_number = GameRun.GOAL_BLOCK
	run.roll_route_offers()
	run.take_route(0)
	view.set_state(run.boss_die_state())
	var essence := Essence.by_id(run.boss_die.essence_id)
	assert_eq(view.soul_text(), "Seele: %s" % essence.display_name)

func test_a_cell_speaks_about_its_side() -> void:
	var faces := _place_first(BossStamp.make(BossStamp.PUNKT, [StampNet.value_cell(4)]))
	view.set_state(run.boss_die_state())
	var face := faces[0]
	var center := view.cell_rect(face).get_center()
	assert_eq(view.face_at(center), face)
	var hint := view.hint_for(face)
	assert_string_contains(hint, "Seite %d: 5 Augen" % (face + 1))
	var motion := InputEventMouseMotion.new()
	motion.position = center
	view._gui_input(motion)
	assert_eq(view.hint_text(), hint)

func test_a_fresh_side_flashes_and_fades() -> void:
	view.set_state(run.boss_die_state())
	view.flash_faces([0, 2])
	assert_true(view.flashing(0))
	assert_true(view.flashing(2))
	await wait_seconds(BossDieView.FLASH_TIME + 0.3)
	assert_false(view.flashing(0))
	assert_eq(view.cell_node(0).modulate, Color.WHITE, "zurück auf Ruhe")

func test_the_same_state_does_not_rebuild() -> void:
	view.set_state(run.boss_die_state())
	var cell := view.cell_node(0)
	view.set_state(run.boss_die_state())
	assert_same(view.cell_node(0), cell)

func test_the_hub_shows_it_on_the_start_page() -> void:
	var hub: HubView = add_child_autofree(HubView.new())
	hub.size = Vector2(1068, 1125)
	hub.layout()
	await wait_frames(2)
	hub.set_block_state(run.block_strip_state())
	hub.set_boss_die(run.boss_die_state())
	await wait_frames(2)
	assert_true(hub.boss_die.is_visible_in_tree())
	assert_eq(hub.boss_die.sum_text(), "Summe 6")
	hub.flash_boss_face(0)
	assert_true(hub.boss_die.flashing(0))
