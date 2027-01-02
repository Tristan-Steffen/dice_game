extends GutTest
## Der Flug der Bits und Zeichen zum Hub: jeder meldet seine Ankunft genau einmal, hart räumt still.

func _points(count: int, x: float) -> PackedVector3Array:
	var out := PackedVector3Array()
	for i in count:
		out.append(Vector3(x, 0.0, float(i)))
	return out

func _flight() -> BitFlight:
	var flight := BitFlight.new()
	add_child_autofree(flight)
	return flight

func _run(flight: BitFlight, seconds: float) -> void:
	for i in ceili(seconds / 0.05) + 1:
		flight.tick(0.05)

func test_every_bit_lands_once_within_the_told_time() -> void:
	var flight := _flight()
	var down: Array[int] = []
	flight.landed.connect(func(i: int) -> void: down.append(i))
	var told := flight.launch(_points(10, 0.0), _points(10, -20.0))
	assert_eq(flight.in_flight(), 10)
	_run(flight, told * 0.5)
	assert_gt(flight.in_flight(), 0)
	_run(flight, told * 0.5)
	down.sort()
	assert_eq(down, range(10))
	assert_false(flight.animating())
	assert_lte(flight.launch(_points(300, 0.0), _points(300, 1.0)), BitFlight.STAGGER_MAX + BitFlight.FLIGHT_TIME + 0.001, "auch viele brauchen nicht länger")

func test_icons_fly_beside_the_bits_and_hard_clears_silently() -> void:
	var flight := _flight()
	watch_signals(flight)
	flight.launch(_points(3, 0.0), _points(3, 1.0))
	flight.launch_icons([{"kind": PotPrize.ITEM_SOUL, "tier": 3}], _points(1, 0.0), _points(1, 1.0))
	assert_eq(flight.in_flight(true), 1)
	flight.settle_hard()
	assert_false(flight.animating())
	assert_signal_not_emitted(flight, "landed")
	assert_signal_not_emitted(flight, "icon_landed")

func test_the_path_is_an_arc() -> void:
	var from := Vector3(1.0, -1.0, 0.0)
	var to := Vector3(-20.0, 0.0, 3.0)
	assert_almost_eq(BitFlight.path(from, to, 0.0), from, Vector3.ONE * 0.001)
	assert_almost_eq(BitFlight.path(from, to, 1.0), to, Vector3.ONE * 0.001)
	assert_gt(BitFlight.path(from, to, 0.5).y, 2.0)

func test_an_empty_launch_costs_nothing() -> void:
	assert_eq(_flight().launch(PackedVector3Array(), PackedVector3Array()), 0.0)
