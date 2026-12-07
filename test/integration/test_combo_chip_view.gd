extends GutTest
## Die ANSAGE am Kombinations-Chip: der Chip merkt sich, ob seine Kombination liegt, zeigt aber
## immer nur Grundwert und Mult - und bleibt neutral.

func _chip() -> ComboChipView:
	var chip := ComboChipView.new()
	add_child_autofree(chip)
	chip.setup(1.5)
	return chip

func _labels(chip: ComboChipView) -> Array:
	return chip.find_child("ScreenLabels", true, false).get_children()

func _state(chip: ComboChipView) -> Label3D:
	return _labels(chip)[3]

func test_ohne_ansage_schweigt_die_marke() -> void:
	var chip := _chip()
	assert_eq(chip.option(), ComboChipView.Option.OFF)
	assert_eq(_state(chip).text, "")

func test_eine_liegende_kombination_nennt_keine_punkte() -> void:
	var chip := _chip()
	chip.set_option(ComboChipView.Option.POSSIBLE, 240)
	assert_eq(chip.option(), ComboChipView.Option.POSSIBLE)
	assert_eq(chip.option_score(), 240)
	assert_eq(_state(chip).text, "")
	chip.set_option(ComboChipView.Option.BEST, 480)
	assert_eq(_state(chip).text, "", "die gewählte ebenso")

func test_die_drossel_gewinnt_gegen_die_ansage() -> void:
	var chip := _chip()
	chip.set_option(ComboChipView.Option.POSSIBLE, 90)
	chip.set_throttled(true)
	assert_eq(_state(chip).text, "AUS")
	chip.set_throttled(false)
	assert_eq(_state(chip).text, "")

func test_die_ansage_faellt_zurueck() -> void:
	var chip := _chip()
	chip.set_option(ComboChipView.Option.POSSIBLE, 40)
	chip.set_option(ComboChipView.Option.OFF)
	assert_eq(chip.option(), ComboChipView.Option.OFF)

func test_eine_liegende_kombination_aendert_die_anzeige_nicht() -> void:
	var chip := _chip()
	var labels := _labels(chip)
	var before: Array = []
	for label: Label3D in labels:
		before.append([label.modulate, label.pixel_size, label.position])
	chip.set_option(ComboChipView.Option.BEST, 90)
	for i in labels.size():
		var label: Label3D = labels[i]
		assert_eq([label.modulate, label.pixel_size, label.position], before[i])
