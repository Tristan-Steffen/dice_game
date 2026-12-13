extends GutTest
## Das Stift-Raster: Kreuzungen, Endzustand zuerst, Fahrt, Ton, harter Weg.

var pins: PinGridBody

func before_each() -> void:
	pins = PinGridBody.new()
	add_child_autofree(pins)
	pins.setup(6, 6, 2.0)

func test_crossings_span_the_grid_around_its_center() -> void:
	assert_eq(pins.crossing(Vector2i(3, 3)), Vector3.ZERO, "Mitte")
	assert_eq(pins.crossing(Vector2i(0, 0)), Vector3(6.0, 0.0, -6.0), "oben links: Bild-oben = +X")
	assert_eq(pins.crossing(Vector2i(6, 6)), Vector3(-6.0, 0.0, 6.0))

func test_corners_of_a_cell() -> void:
	var corners := PinGridBody.corners_of(Vector2i(2, 1))
	assert_eq(corners.size(), 4)
	for key in [Vector2i(2, 1), Vector2i(3, 1), Vector2i(2, 2), Vector2i(3, 2)]:
		assert_true(corners.has(key))

func test_seat_wants_first_then_rides_up_with_a_sound() -> void:
	var heard: Array = []
	pins.latched.connect(func(up: bool) -> void: heard.append(up))
	var want := {}
	for key in PinGridBody.corners_of(Vector2i(1, 1)):
		want[key] = Color.RED
	pins.seat(want)
	assert_true(pins.wanted(Vector2i(1, 1)), "das Ziel steht sofort")
	assert_eq(pins.share(Vector2i(1, 1)), 0.0, "die Fahrt kommt danach")
	assert_true(pins.moving())
	assert_eq(heard, [true])
	for i in 30:
		pins._process(1.0 / 60.0)
	assert_eq(pins.up_count(), 4)
	assert_false(pins.moving())
	pins.seat({})
	assert_eq(heard, [true, false])

func test_hard_seat_is_silent_and_instant() -> void:
	var heard: Array = []
	pins.latched.connect(func(up: bool) -> void: heard.append(up))
	pins.seat({Vector2i(0, 0): Color.GREEN}, true)
	assert_eq(pins.up_count(), 1)
	assert_true(heard.is_empty())
	assert_false(pins.moving())

func test_settle_hard_ends_the_ride() -> void:
	pins.seat({Vector2i(4, 4): Color.BLUE})
	pins.settle_hard()
	assert_eq(pins.share(Vector2i(4, 4)), 1.0)
	assert_false(pins.moving())
