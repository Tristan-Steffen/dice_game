extends GutTest
## Die vier Reihen: Zuordnung, Plätze, Titel und der Platz für weitere Module.

func test_every_combination_belongs_to_the_row_of_its_rank() -> void:
	assert_eq(ComboRows.ROWS * ComboRows.KEYS_PER_ROW, DiceScoring.HAND_PRIORITY.size())
	for i in DiceScoring.HAND_PRIORITY.size():
		assert_eq(ComboRows.row_of(DiceScoring.HAND_PRIORITY[i]), i / 3)
	assert_eq(ComboRows.row_of(DiceScoring.SIX_KIND), 0)
	assert_eq(ComboRows.row_of(DiceScoring.TWO_KIND), 3)
	assert_eq(ComboRows.row_of(DiceScoring.NO_HAND), -1)

func test_keys_and_row_answer_each_other() -> void:
	assert_eq(ComboRows.keys_of(0), [DiceScoring.SIX_KIND, DiceScoring.FIVE_KIND, DiceScoring.LARGE_STRAIGHT] as Array[String])
	for row in ComboRows.ROWS:
		for key in ComboRows.keys_of(row):
			assert_eq(ComboRows.row_of(key), row)
	assert_true(ComboRows.keys_of(4).is_empty())
	assert_true(ComboRows.keys_of(-1).is_empty())

func test_rarer_rows_have_more_sockets() -> void:
	assert_eq(ComboRows.SLOTS, [5, 4, 3, 2] as Array[int])
	assert_eq(ComboRows.slots_of(0), 5)
	assert_eq(ComboRows.slots_of(-1), 0)
	assert_eq(ComboRows.title_of(0), "Reihe 4")
	assert_eq(ComboRows.title_of(3), "Reihe 1")

func test_all_combinations_of_a_row_share_its_parts() -> void:
	var sockets := [ComboPart.relay(), null]
	for key in ComboRows.keys_of(3):
		assert_same(ComboPartEffects.chip({3: sockets}, key)[0], sockets[0])
	assert_true(ComboPartEffects.chip({3: sockets}, DiceScoring.FULL_HOUSE).is_empty())

# --- Platz -----------------------------------------------------------------------

func test_the_room_prefers_the_twin_and_keeps_the_free_socket() -> void:
	var room := ComboRows.room_of({3: [ComboPart.relay(), null]})
	assert_eq(int(room["free"]), 13)
	assert_true(ComboRows.claim(room, ComboPart.relay()))
	assert_eq(int(room["free"]), 13, "verschmolzen, kein Platz verbraucht")
	assert_true(ComboRows.claim(room, ComboPart.relay()))
	assert_eq(int(room["free"]), 12, "der Zwilling ist schon vergeben")

func test_a_full_room_takes_a_twin_only_once() -> void:
	var room := {"free": 0, "twins": {}}
	assert_false(ComboRows.claim(room, ComboPart.relay()))
	room = ComboRows.room_of(_full_with(ComboPart.relay()))
	assert_eq(int(room["free"]), 0)
	assert_false(ComboRows.fits(room, ComboPart.starter()))
	assert_true(ComboRows.claim(room, ComboPart.relay()))
	assert_false(ComboRows.claim(room, ComboPart.relay()), "ein Relais II hat keinen Zwilling der Stufe I")

func test_level_three_and_secret_parts_offer_no_twin() -> void:
	var top := ComboPart.relay()
	top.level = 3
	assert_false(ComboRows.fits(ComboRows.room_of(_full_with(top)), top.instantiate()))
	assert_false(ComboRows.fits(ComboRows.room_of(_full_with(ComboPart.amplifier_tube())), ComboPart.amplifier_tube()))

func _full_with(part: ComboPart) -> Dictionary:
	var layout := {}
	for row in ComboRows.ROWS:
		var sockets: Array = []
		for slot in ComboRows.slots_of(row):
			sockets.append(ComboPart.amplifier_tube())
		layout[row] = sockets
	layout[3][0] = part
	return layout
