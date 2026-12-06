extends GutTest
## Die BLOCK-RECHNUNG (BlockCardView): die reine Rechnung je End-Ziffer und Sitz, leere Sitze,
## Mehrstellige und die Ziffer, die die meisten Würfel tragen.

func _die(faces: Array) -> DieDefinition:
	var def := DieDefinition.standard()
	for i in 6:
		def.faces[i] = int(faces[i])
	return def

func test_the_matrix_counts_faces_per_seat_and_marks_empty_seats() -> void:
	var dice := [_die([1, 1, 2, 3, 4, 4]), null, _die([12, 2, 5, 5, 5, 6])]
	var matrix := BlockCardView.digit_matrix(dice)
	assert_eq(matrix.map(func(row: Array) -> int: return int(row[0])), [1, 2, 3, 4, 5, 6],
		"nur Ziffern, die vorkommen, aufsteigend")
	assert_eq(matrix[0][1], [2, -1, 0], "leerer Sitz = -1")
	assert_eq(matrix[1][1], [1, -1, 2], "12 zählt als 2")
	assert_eq(BlockCardView.digit_total(dice, 2), 3)
	assert_eq(BlockCardView.dice_with(dice, 5), 1)
	assert_eq(BlockCardView.die_count(dice), 2)

func test_best_share_names_the_digit_most_dice_carry() -> void:
	var dice := [_die([4, 1, 1, 1, 1, 1]), _die([4, 2, 2, 2, 2, 2]), _die([4, 3, 3, 3, 3, 3])]
	assert_eq(BlockCardView.best_share(dice), "3 / 3 Würfel mit 4")
	var tie := [_die([1, 1, 1, 2, 3, 3]), _die([1, 2, 5, 5, 5, 5])]
	assert_eq(BlockCardView.best_share(tie), "2 / 2 Würfel mit 1",
		"Gleichstand: die Ziffer mit mehr Seiten")
	assert_eq(BlockCardView.best_share([null, null]), "", "leerer Block")

func test_eyes_and_average() -> void:
	var dice := [_die([1, 2, 3, 4, 5, 6]), null, _die([6, 6, 6, 6, 6, 6])]
	assert_eq(BlockCardView.eye_total(dice), 57)
	assert_eq(BlockCardView.average_text(dice), "4,8")

func test_traits_and_best_digit() -> void:
	var soul := _die([1, 2, 3, 4, 5, 6])
	soul.essence_id = "x"
	soul.materials[0] = "gold"
	soul.runes[1] = "echo"
	var dice := [soul, null, _die([4, 4, 4, 1, 1, 1])]
	assert_eq(BlockCardView.trait_counts(dice), [1, 1, 1] as Array[int])
	assert_eq(BlockCardView.trait_line(dice), "Seelen 1 · Material 1 · Runen 1")
	assert_eq(BlockCardView.best_digit(dice), 4)
	assert_eq(BlockCardView.best_digit([null]), -1)
