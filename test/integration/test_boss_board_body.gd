extends GutTest
## Boss-Kette und Register als Körper: der gezeigte Stand, gehaltene Bits, das volle Register.

var board: BossBoardBody

func before_each() -> void:
	board = add_child_autofree(BossBoardBody.new())
	board.set_process(false)

func _place(length := 16) -> Dictionary:
	return {"lamps": Rect2(0, 0, 700, 50.0 * ceilf(length / 16.0)), "register": Rect2(0, 300, 700, 64), "length": length, "per": 16}

func _to_world(pixel: Vector2) -> Vector3:
	return Vector3(-pixel.y, 0.0, pixel.x) / 37.5

func _state(bits: int, length := 16, chain := {}) -> Dictionary:
	return {"bits": bits, "lamps": bits / 16, "register": bits % 16, "per_lamp": 16, "boss_length": length, "chain": chain, "open": true}

func _seat(bits: int, length := 16, chain := {}) -> void:
	board.setup(_place(length), _to_world)
	board.seat(_state(bits, length, chain), true)

func _run(sec: float) -> void:
	for i in ceili(sec / 0.02):
		board.advance(0.02)

func test_the_first_state_stands_at_once() -> void:
	board.setup(_place(), _to_world)
	board.seat(_state(6 * 16 + 2))
	assert_eq(board.shown(), {"lamps": 6, "register": 2})
	assert_false(board.animating())
	assert_eq(board.bits_lying, 2)
	assert_eq(Array(board.lamp_states), [1, 1, 1, 1, 1, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0])

## Gold vom oberen Ende, die Zahl der Hände als Binärzahl vom unteren: 5 = 101.
func test_the_running_boss_shows_both_ends() -> void:
	_seat(4 * 16, 20, {"length": 20, "gold": 4, "value": 5.0})
	var lit := Array(board.lamp_states)
	assert_eq(lit.slice(0, 5), [1, 1, 1, 1, 0])
	assert_eq(lit.slice(16), [0, 2, 0, 2])

func test_held_bits_wait_for_their_landing() -> void:
	_seat(5)
	board.hold(4)
	board.seat(_state(9))
	_run(1.0)
	assert_eq(board.shown()["register"], 5, "sie fliegen noch")
	assert_eq(board.next_bit(), 5)
	board.arrive(1)
	_run(0.1)
	assert_eq(board.shown()["register"], 6, "jede Landung hebt um eins")
	board.arrive(3)
	_run(0.5)
	assert_eq(board.shown()["register"], 9)
	_run(1.0)
	assert_false(board.animating())

func test_a_full_register_empties_and_lights_the_next_lamp() -> void:
	_seat(14)
	watch_signals(board)
	board.seat(_state(18))
	_run(0.1)
	assert_eq(board.shown(), {"lamps": 0, "register": 16}, "erst steht es voll")
	_run(1.5)
	assert_eq(board.shown(), {"lamps": 1, "register": 2})
	assert_eq(board.lamp_states[0], 1)
	assert_signal_emitted_with_parameters(board, "lamp_lit", [0])
	assert_signal_emit_count(board, "lamp_lit", 1)

## Auch ein Regen aus Bits ist schnell vorbei.
func test_many_bits_take_no_longer() -> void:
	_seat(0, 64)
	board.seat(_state(300, 64))
	_run(4.0)
	assert_eq(board.shown(), {"lamps": 18, "register": 12})
	assert_false(board.animating())

func test_the_hard_way_owes_nothing() -> void:
	_seat(3)
	board.hold(20)
	board.seat(_state(23))
	board.settle_hard()
	assert_eq(board.shown(), {"lamps": 1, "register": 7})
	assert_false(board.animating())
	board.seat(_state(2))
	assert_eq(board.shown(), {"lamps": 0, "register": 2}, "ein neuer Lauf steht sofort")

func test_the_places_count_from_the_right() -> void:
	_seat(0)
	assert_gt(board.bit_target(0).z, board.bit_target(15).z)
	assert_eq(board.bit_target(16), board.bit_target(0), "nach dem vollen wieder von vorn")
	assert_true(Rect2(0, 300, 700, 64).encloses(board.hole()))

func test_it_sinks_under_another_page() -> void:
	_seat(3)
	assert_true(board.hole_open())
	var away := _state(3)
	away["open"] = false
	board.seat(away)
	_run(0.5)
	assert_false(board.hole_open())
	board.seat(_state(3))
	_run(0.5)
	assert_true(board.hole_open())

func test_it_rebuilds_only_for_a_new_place() -> void:
	_seat(3)
	assert_true(board.is_built_for(_place()))
	var stage := board.get_node("Buehne")
	board.setup(_place(), _to_world)
	assert_eq(board.get_node("Buehne"), stage)
	_seat(3, 80)
	assert_eq(board.lamp_states.size(), 80)
