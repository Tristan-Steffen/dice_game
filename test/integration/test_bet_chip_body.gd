extends GutTest

var body: BetChipBody

func before_each() -> void:
	body = BetChipBody.new()
	add_child_autofree(body)
	body.setup(Vector3(10, 0, 20), Vector2(9.0, 4.3))

func test_the_cost_module_stands_left_of_the_plot():
	assert_lt(body.holder_center().z + BetChipBody.ZONE_WIDE * 0.5, 20.0 - 4.5,
		"das Einsatz-Modul liegt links neben dem Plot")
	assert_almost_eq(20.0 - 4.5 - (body.holder_center().z - BetChipBody.ZONE_WIDE * 0.5),
		BetChipBody.reach(), 0.001, "und reach() ist sein Platzbedarf")

## Jeder Chip hat SEINE Kerbe: keine zwei teilen einen Platz, alle stehen in der Mulde.
func test_every_chip_has_its_own_notch():
	var hole := body.holder_hole()
	var last := -INF
	for i in BetChipBody.NOTCHES:
		var seat := body.chip_seat(i, BetChipBody.NOTCHES)
		assert_lte(absf(seat.z - body.holder_center().z) + ChipStackView.CHIP_HEIGHT * 0.5,
			hole.y + 0.001, "Chip %d steht in der Mulde" % i)
		assert_gte(seat.z - last, ChipStackView.CHIP_HEIGHT, "Chip %d steht frei neben dem vorigen" % i)
		assert_almost_eq(seat.y, 0.0, 0.001, "und halb im Tisch")
		last = seat.z

## Der Kamm faßt den Einsatz JEDER Wette des Katalogs - und die größte Salve, die fliegt.
func test_the_comb_holds_every_stake():
	for t: Dictionary in SideBet.TEMPLATES:
		var bet := SideBet._from_template(t, 3225)
		if bet.stake_kind != SideBet.Stake.MONEY:
			continue
		assert_lte(ChipStackView.split_greedy(bet.stake).size(), BetChipBody.NOTCHES,
			"%s: $%d paßt in den Kamm" % [t["id"], bet.stake])
	var code := FileAccess.get_file_as_string("res://scripts/scene_root.gd")
	assert_string_contains(code, "const THROW_SALVO_CAP := %d" % BetChipBody.NOTCHES,
		"mehr als so viele Chips wirft ein Einsatz nie")

func test_the_recess_takes_a_standing_chip():
	assert_gte(body.holder_hole().x, ChipStackView.CHIP_RADIUS, "die Mulde ist so lang wie ein Chip hoch")
	assert_gt(BetChipBody.RECESS, ChipStackView.CHIP_RADIUS, "und tief genug für seine untere Hälfte")

func test_the_gauge_lights_with_the_share():
	body.set_state(Color.WHITE, 0.0)
	assert_eq(body._lamps[0].material_override, body._lamp_off)
	body.set_state(Color.WHITE, 0.7)
	assert_eq(body._lamps[1].material_override, body._lamp_on, "zwei von drei")
	assert_eq(body._lamps[2].material_override, body._lamp_off)

func test_the_price_window_names_the_stake():
	body.set_stake("$6", Color.WHITE)
	assert_eq(body.price_text(), "$6")
	body.set_stake("1 Legendärer Material-Stempel", Color.WHITE)
	assert_lt(body._price.pixel_size, BetChipBody.PRICE_MAX / float(StationParts.FONT_SIZE),
		"ein langer Einsatz steht kleiner")
