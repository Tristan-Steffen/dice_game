extends GutTest
## Der STEMPEL als Körper: Zellen, Drehung, Anker, Zustand, Lampen, Abgang.

var body: StampBody
var pack: Pack

func _card(shape: String, charges := 2) -> Pack:
	var p := Pack.number_pack()
	var cells: Array = []
	for i in (BossStamp.SHAPES[shape] as Array).size():
		cells.append(StampNet.value_cell(2))
	p.stamp = BossStamp.make(shape, cells)
	p.charges = charges
	p.charges_max = 3
	return p

func before_each() -> void:
	pack = _card(BossStamp.LINIE3)
	body = StampBody.new()
	add_child_autofree(body)
	body.setup(pack, 2.0)

func test_one_cell_size_is_the_die_edge() -> void:
	assert_almost_eq(StampBody.default_cell(), DieBuilder.HALF_EXTENT * 2.0 * DiceTrayView.DIE_SCALE, 0.0001)

func test_cells_follow_the_stamp_offsets() -> void:
	assert_eq(body.cell_count(), 3)
	assert_eq(body.cell_local(0), Vector3.ZERO)
	var offs := pack.stamp.offsets(0)
	for i in 3:
		var d := offs[i] - offs[0]
		assert_eq(body.cell_local(i), Vector3(-float(d.y), 0.0, float(d.x)) * 2.0, "Zelle %d" % i)
		assert_eq(body.cell_at(body.cell_local(i)), i)

func test_origin_for_puts_the_anchor_on_the_point() -> void:
	var at := Vector3(3.0, 0.5, -2.0)
	for turns in 4:
		for anchor in 3:
			body.place(at, anchor, turns)
			assert_true(body.cell_world(anchor).is_equal_approx(at), "Anker %d, Drehung %d" % [anchor, turns])
	assert_eq(body.turns(), 3)

func test_turning_matches_the_board_offsets() -> void:
	# Eine Vierteldrehung des Körpers dreht wie BossStamp.offsets(turns) im Bild.
	body.place(Vector3.ZERO, 0, 1)
	var offs := pack.stamp.offsets(1)
	for i in 3:
		var d := offs[i] - offs[0]
		var want := Vector3(-float(d.y), 0.0, float(d.x)) * 2.0
		assert_true(body.cell_world(i).is_equal_approx(want), "Zelle %d" % i)

func test_state_shrinks_marks_and_contour_goes_red() -> void:
	body.set_state(StampBody.STATE_LOOSE)
	assert_eq(body.mark_scale(0), 1.0)
	body.set_state(StampBody.STATE_HELD)
	assert_almost_eq(body.mark_scale(0), StampBody.MARK_SMALL, 0.001)
	assert_eq(body.state(), StampBody.STATE_HELD)
	body.set_valid(false)
	assert_eq(body.contour_color(), StampBody.INVALID)
	body.set_valid(true)
	assert_ne(body.contour_color(), StampBody.INVALID)

func test_lamps_count_charges() -> void:
	assert_eq(body.lamp_count(), pack.charges_max)
	assert_eq(body.lit_lamps(), 2)
	pack.charges = 1
	body.set_pack(pack)
	assert_eq(body.lit_lamps(), 1)

func test_arc_to_writes_the_end_on_settle() -> void:
	body.arc_to(Vector3(5.0, 0.0, 5.0), 0.5, 1.0)
	assert_true(body.moving())
	body.settle()
	assert_false(body.moving())
	assert_true(body.global_position.is_equal_approx(Vector3(5.0, 0.0, 5.0)))

func test_dematerialize_frees_itself() -> void:
	var loose := StampBody.new()
	add_child(loose)
	loose.setup(_card(BossStamp.PUNKT, 1))
	loose.dematerialize()
	assert_true(loose.dematerializing())
	await wait_seconds(StampBody.DEMATERIALIZE_TIME + 0.15)
	assert_false(is_instance_valid(loose))
