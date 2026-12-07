extends GutTest
## Die ANSAGE am Kombinations-Chip: was in der Grube liegt, steht mit Punkten oben rechts,
## was höher steht, leuchtet ohne Text.

func _chip() -> ComboChipView:
	var chip := ComboChipView.new()
	add_child_autofree(chip)
	chip.setup(1.5)
	return chip

func _state(chip: ComboChipView) -> Label3D:
	return chip.find_child("ScreenLabels", true, false).get_children()[3]

func test_ohne_ansage_schweigt_die_marke() -> void:
	var chip := _chip()
	assert_eq(chip.option(), ComboChipView.Option.OFF)
	assert_eq(chip.option_text(), "")
	assert_eq(_state(chip).text, "")

func test_eine_liegende_kombination_nennt_ihre_punkte() -> void:
	var chip := _chip()
	chip.set_option(ComboChipView.Option.POSSIBLE, 240)
	assert_eq(_state(chip).text, "240")
	assert_eq(_state(chip).modulate, ComboChipView.OPTION_COLORS[ComboChipView.Option.POSSIBLE])
	chip.set_option(ComboChipView.Option.BEST, 480)
	assert_eq(_state(chip).text, "480", "die beste ebenso")
	assert_eq(_state(chip).modulate, ComboChipView.OPTION_COLORS[ComboChipView.Option.BEST])

func test_ein_hoeherer_chip_leuchtet_ohne_text() -> void:
	var chip := _chip()
	chip.set_option(ComboChipView.Option.HIGHER)
	assert_eq(chip.option_text(), "")
	assert_eq(_state(chip).text, "")

func test_die_drossel_gewinnt_gegen_die_ansage() -> void:
	var chip := _chip()
	chip.set_option(ComboChipView.Option.POSSIBLE, 90)
	chip.set_throttled(true)
	assert_eq(_state(chip).text, "AUS")
	chip.set_throttled(false)
	assert_eq(_state(chip).text, "90", "und gibt sie danach wieder frei")

func test_die_ansage_faellt_zurueck() -> void:
	var chip := _chip()
	chip.set_option(ComboChipView.Option.HIGHER)
	chip.set_option(ComboChipView.Option.OFF)
	assert_eq(_state(chip).text, "")
	assert_eq(chip.option(), ComboChipView.Option.OFF)

func test_eine_liegende_punktzahl_steht_gross_und_der_grundwert_gedimmt() -> void:
	var chip := _chip()
	var points := chip.find_child("ScreenLabels", true, false).get_children()[1] as Label3D
	var still := points.pixel_size
	chip.set_option(ComboChipView.Option.POSSIBLE, 132)
	assert_true(chip.live_score())
	assert_gt(_state(chip).pixel_size, points.pixel_size, "die liegende Zahl ist die größte")
	assert_lt(points.pixel_size, still, "der Grundwert tritt zurück")
	assert_lt(points.modulate.a, 1.0)

func test_ein_unmoeglicher_chip_verblasst() -> void:
	var chip := _chip()
	chip.set_option(ComboChipView.Option.IMPOSSIBLE)
	var name := chip.find_child("ScreenLabels", true, false).get_children()[0] as Label3D
	assert_lt(name.modulate.a, 1.0)
	assert_eq(_state(chip).text, "")

func test_die_drei_zustaende_haben_drei_farben() -> void:
	var colors := ComboChipView.OPTION_COLORS
	assert_ne(colors[ComboChipView.Option.POSSIBLE], colors[ComboChipView.Option.BEST])
	assert_ne(colors[ComboChipView.Option.BEST], colors[ComboChipView.Option.HIGHER])
	assert_ne(colors[ComboChipView.Option.POSSIBLE], colors[ComboChipView.Option.HIGHER])
