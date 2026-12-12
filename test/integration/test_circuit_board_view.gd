extends GutTest
## Das SCHALTFELD als Grundriß: Teile, Sockel-Treffer und Auskunft.

const PPW := 37.5

func _view() -> CircuitBoardView:
	var view := CircuitBoardView.new()
	add_child_autofree(view)
	view.size = CircuitBoardView.UNITS * PPW
	return view

func test_unit_is_pixels_per_world_at_the_designed_size() -> void:
	assert_almost_eq(_view().unit(), PPW, 0.001)

func test_every_part_lies_inside_the_plate() -> void:
	var view := _view()
	var plate := view.part_rect("plate")
	for key: String in CircuitBoardView.PARTS:
		var rect := view.part_rect(key)
		assert_true(plate.grow(0.5).encloses(rect), key)

func test_five_act_and_four_permanent_sockets_stack_bottom_up() -> void:
	var view := _view()
	for i in CircuitBoardView.AKT_SLOTS:
		assert_true(CircuitBoardView.PARTS.has("socket_r%d" % i))
		assert_true(CircuitBoardView.PARTS.has("light_r%d" % i))
		assert_true(CircuitBoardView.PARTS.has("number_r%d" % i))
	for i in CircuitBoardView.PERMANENT_SLOTS:
		assert_true(CircuitBoardView.PARTS.has("socket_b%d" % i))
	for i in range(1, CircuitBoardView.AKT_SLOTS):
		assert_lt(view.part_rect("socket_r%d" % i).position.y, view.part_rect("socket_r%d" % (i - 1)).position.y,
			"R%d steht über R%d" % [i + 1, i])
	assert_lt(view.part_rect("socket_r0").get_center().x, view.part_rect("socket_b0").get_center().x)

func test_sockets_do_not_overlap() -> void:
	var view := _view()
	var rects: Array[Rect2] = []
	for i in CircuitBoardView.AKT_SLOTS:
		rects.append(view.part_rect("socket_r%d" % i))
	for i in CircuitBoardView.PERMANENT_SLOTS:
		rects.append(view.part_rect("socket_b%d" % i))
	rects.append(view.part_rect("info"))
	rects.append(view.part_rect("contacts"))
	for a in rects.size():
		for b in range(a + 1, rects.size()):
			assert_false(rects[a].intersects(rects[b]), "%d / %d" % [a, b])

func test_socket_at_finds_each_socket() -> void:
	var view := _view()
	for i in CircuitBoardView.AKT_SLOTS:
		assert_eq(view.socket_at(view.part_rect("socket_r%d" % i).get_center()),
			{"row": i, "permanent": false})
	for i in CircuitBoardView.PERMANENT_SLOTS:
		assert_eq(view.socket_at(view.part_rect("socket_b%d" % i).get_center()),
			{"row": i, "permanent": true})
	assert_eq(view.socket_at(view.part_rect("info").get_center()), {})

func test_socket_info_names_the_circuit() -> void:
	var run := GameRun.new_run()
	run.akt_circuits[2] = Circuit.ASH_PAYS
	run.permanent_circuits[0] = Circuit.SECOND_PRESS
	var state := run.circuit_board_state()
	var info := CircuitBoardView.socket_info(state, {"row": 2, "permanent": false})
	assert_eq(info["name"], Circuit.by_id(Circuit.ASH_PAYS).display_name)
	assert_eq(info["text"], Circuit.by_id(Circuit.ASH_PAYS).text)
	var perm := CircuitBoardView.socket_info(state, {"row": 0, "permanent": true})
	assert_eq(perm["name"], Circuit.by_id(Circuit.SECOND_PRESS).display_name)
	assert_true(perm["permanent"])
	assert_eq(CircuitBoardView.socket_info(state, {"row": 1, "permanent": false}), {})
	assert_eq(CircuitBoardView.socket_info(state, {}), {})

func test_socket_numbers() -> void:
	assert_eq(CircuitBoardView.socket_number(0, false), "R1")
	assert_eq(CircuitBoardView.socket_number(3, true), "B4")
