extends GutTest
## Der BLOCK ist das BRETT: sechs Würfel als Spalten, ihre Seiten als Reihen; ein Stempel
## liegt mit reiner Versatz-Rechnung darauf, ohne Abrollen.

func _block(value := 3) -> Array:
	var out: Array = []
	for i in 6:
		out.append(DieDefinition.fixed(value, "fest"))
	return out

func _line(count: int, cell := StampNet.value_cell(1)) -> BossStamp:
	var cells: Array = []
	for i in count:
		cells.append(cell)
	var shape: String = [BossStamp.PUNKT, BossStamp.PAAR, BossStamp.LINIE3, BossStamp.LINIE4][count - 1]
	return BossStamp.make(shape, cells)

func test_the_board_row_is_the_face_index() -> void:
	assert_eq(DieNet.LINE, [0, 1, 2, 3, 4, 5])
	assert_eq(BossStamp.BOARD_COLUMNS, GameRun.BLOCK_SIZE)
	assert_eq(BossStamp.BOARD_ROWS, 6)

func test_a_horizontal_line_hits_neighbour_dice_in_one_row() -> void:
	var cells := _line(4).board_cells(1, 2, 0, 0)
	assert_eq(cells, [Vector2i(1, 2), Vector2i(2, 2), Vector2i(3, 2), Vector2i(4, 2)] as Array[Vector2i])

func test_a_vertical_line_hits_several_faces_of_one_die() -> void:
	var cells := _line(4).board_cells(5, 0, 0, 1)
	for at in cells:
		assert_eq(at.x, 5, "eine Spalte = ein Würfel")
	assert_eq(cells.size(), 4)

func test_the_anchor_cell_lies_under_the_given_field() -> void:
	var stamp := _line(3)
	for cell in 3:
		var cells := stamp.board_cells(2, 2, cell, 0)
		assert_eq(cells[cell], Vector2i(2, 2))

func test_a_cell_beyond_the_edge_makes_it_invalid_and_nothing_wraps() -> void:
	assert_true(_line(4).board_cells(3, 0, 0, 0).is_empty(), "über die rechte Kante")
	assert_true(_line(4).board_cells(0, 4, 0, 1).is_empty(), "über die untere Kante")
	assert_false(_line(4).board_cells(2, 0, 0, 0).is_empty())
	var dice := _block()
	var result := CardStamping.apply_board(dice, _line(4, StampNet.value_cell(5)), 3, 0, 0, 0)
	assert_false(result["valid"])
	for die: DieDefinition in dice:
		assert_eq(die.faces, [3, 3, 3, 3, 3, 3] as Array[int], "ungültig = nichts gebucht")

func test_placements_are_all_valid_and_count_right() -> void:
	assert_eq(_line(1).board_placements().size(), 36, "ein Punkt: jedes Feld genau einmal")
	assert_eq(_line(4).board_placements().size(), 4 * (3 * 6), "Linie 4: 3 × 6 je Drehung")
	for lage in BossStamp.make(BossStamp.KREUZ, []).board_placements():
		for at: Vector2i in lage["cells"]:
			assert_true(BossStamp.on_board(at))

func test_rotation_turns_clockwise_like_the_offsets() -> void:
	var stamp := _line(2)
	assert_eq(stamp.board_cells(0, 0, 0, 0), [Vector2i(0, 0), Vector2i(1, 0)] as Array[Vector2i])
	assert_eq(stamp.board_cells(0, 0, 0, 1), [Vector2i(0, 0), Vector2i(0, 1)] as Array[Vector2i],
		"eine Vierteldrehung im Uhrzeigersinn: rechts wird unten")

func test_the_pointer_targets_its_board_neighbour() -> void:
	var stamp := BossStamp.pointer_card(Vector2i(1, 0))
	assert_eq(stamp.board_pointer_target(2, 3, 0, 0, 0), Vector2i(3, 3), "rechts = Nachbar-Würfel")
	assert_eq(stamp.board_pointer_target(2, 3, 0, 1, 0), Vector2i(2, 4), "gedreht: nächste Seite")
	assert_eq(stamp.board_pointer_target(5, 3, 0, 0, 0), BossStamp.NO_CELL, "neben dem Brett")
	assert_eq(_line(1).board_pointer_target(0, 0, 0, 0, 0), BossStamp.NO_CELL, "kein Pfeil")

func test_the_pointer_copies_onto_the_other_die_and_fizzles_off_board() -> void:
	var dice := _block(2)
	(dice[2] as DieDefinition).faces[3] = 9
	var stamp := BossStamp.pointer_card(Vector2i(1, 0))
	CardStamping.apply_board(dice, stamp, 2, 3, 0, 0)
	assert_eq((dice[3] as DieDefinition).faces[3], 9)
	var off := CardStamping.apply_board(dice, stamp, 5, 3, 0, 0)
	assert_eq(String(off["fizzled"][0]["reason"]), CardStamping.FIZZLE_POINTER)

func test_a_stamp_books_on_several_dice() -> void:
	var dice := _block()
	var stamp := BossStamp.make(BossStamp.PAAR, [StampNet.value_cell(4), StampNet.material_cell("ruby")])
	var result := CardStamping.apply_board(dice, stamp, 0, 5, 0, 0)
	assert_eq((dice[0] as DieDefinition).faces[5], 7)
	assert_eq((dice[1] as DieDefinition).materials[5], "ruby")
	assert_eq(result["hits"], [{"slot": 0, "face": 5}, {"slot": 1, "face": 5}])

func test_the_pointer_runs_after_the_factor() -> void:
	var dice := _block(2)
	(dice[0] as DieDefinition).faces[0] = 5
	var stamp := BossStamp.make(BossStamp.PAAR, [BossStamp.pointer_cell(Vector2i(1, 0)),
		StampNet.factor_cell(2)])
	CardStamping.apply_board(dice, stamp, 0, 0, 0, 0)
	assert_eq((dice[1] as DieDefinition).faces[0], 5, "erst ×2 (4), dann hebt der Pfeil auf 5")

func test_the_mirror_stays_on_its_own_die() -> void:
	var dice := _block(1)
	(dice[4] as DieDefinition).faces[0] = 8
	CardStamping.apply_board(dice, BossStamp.operator_card(StampNet.OP_MIRROR), 4, 0, 0, 0)
	var other := DieDefinition.opposite_face(0)
	assert_eq((dice[4] as DieDefinition).faces[other], 8)
	for slot in [3, 5]:
		assert_eq((dice[slot] as DieDefinition).faces[other], 1)
