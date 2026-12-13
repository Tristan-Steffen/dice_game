extends GutTest
## Der Körper des SCHALTFELDS: EIN Schreiber, Steigen, Löten, harter Weg.

var run: GameRun
var board: CircuitBoardBody

func before_each() -> void:
	run = GameRun.new_run()
	board = CircuitBoardBody.new()
	add_child_autofree(board)
	board.setup(CircuitBoardView.PARTS, 1.0)

func test_builds_plate_sockets_and_contacts() -> void:
	for part in ["Feld", "Fase", "Messingkante", "KopfAkt", "KopfDauerhaft", "Trennlicht",
			"Sockelrahmen", "Sockelbett", "Kontakte", "Kontaktleiste", "Licht_r0", "Licht_b3",
			"Nummer_r4", "AuskunftTitel"]:
		assert_not_null(board.get_node_or_null(part), part)

func test_seat_writes_only_the_change() -> void:
	board.seat(run.circuit_board_state(), true)
	var writes := board.writes()
	board.seat(run.circuit_board_state())
	assert_eq(board.writes(), writes)
	run.akt_circuits[1] = Circuit.ASH_PAYS
	board.seat(run.circuit_board_state())
	assert_eq(board.writes(), writes + 1)
	assert_not_null(board.cart_at(1, false))

func test_hard_seat_places_carts_in_their_sockets() -> void:
	run.akt_circuits[0] = Circuit.ASH_PAYS
	run.permanent_circuits[2] = Circuit.SECOND_PRESS
	board.seat(run.circuit_board_state(), true)
	assert_eq(board.cart_count(), 2)
	assert_eq(board.cart_at(0, false).position, board.socket_center(0, false))
	assert_eq(board.cart_at(2, true).position, board.socket_center(2, true))
	assert_true(board.cart_at(2, true).permanent())
	assert_false(board.riding())

func test_new_cart_rises_end_state_first() -> void:
	board.seat(run.circuit_board_state(), true)
	run.akt_circuits[3] = Circuit.ASH_PAYS
	board.seat(run.circuit_board_state())
	var cart := board.cart_at(3, false)
	assert_lt(cart.position.y, board.socket_center(3, false).y)
	assert_true(board.riding())
	board.settle_hard()
	assert_eq(cart.position, board.socket_center(3, false))

func test_lights_take_the_circuit_color() -> void:
	board.seat(run.circuit_board_state(), true)
	assert_eq(board.socket_light(0, false), CircuitBoardBody.EMPTY_LIGHT)
	run.akt_circuits[0] = Circuit.ASH_PAYS
	board.seat(run.circuit_board_state(), true)
	assert_eq(board.socket_light(0, false),
		CircuitCartBody.light_of(CircuitCartBody.tint_of(Circuit.by_id(Circuit.ASH_PAYS).kind)))

func test_solder_carries_the_same_cart_and_sinks_the_rest() -> void:
	run.akt_circuits = [Circuit.ASH_PAYS, Circuit.SECOND_PRESS, "", "", ""] as Array[String]
	run.solder_pending = true
	board.seat(run.circuit_board_state(), true)
	var chosen := board.cart_at(1, false)
	var other := board.cart_at(0, false)
	assert_true(run.solder(1))
	board.seat(run.circuit_board_state())
	assert_same(board.cart_at(0, true), chosen, "dieselbe Kartusche fährt")
	assert_true(chosen.permanent())
	assert_eq(chosen.clamp_count(), 2)
	assert_null(board.cart_at(0, false))
	assert_true(board.riding())
	board.settle_hard()
	assert_eq(chosen.position, board.socket_center(0, true))
	assert_eq(chosen.clamp_share(), 1.0)
	assert_false(is_instance_valid(other), "die übrigen sind fort")
	assert_eq(board.cart_count(), 1)

func test_hard_seat_of_an_empty_run_clears_everything() -> void:
	run.akt_circuits[0] = Circuit.ASH_PAYS
	board.seat(run.circuit_board_state(), true)
	board.seat(GameRun.new_run().circuit_board_state(), true)
	assert_eq(board.cart_count(), 0)
	assert_false(board.riding())

func test_info_writes_name_and_text_and_falls_back() -> void:
	board.set_info({"name": "Aschegeld", "text": "Ausgebrannter Stempel: +$2.", "kind": Circuit.KIND_MONEY})
	assert_eq(board.info_title(), "Aschegeld")
	assert_eq(board.info_text(), "Ausgebrannter Stempel: +$2.")
	board.set_info({})
	assert_eq(board.info_title(), CircuitBoardView.IDLE_TITLE)

func test_nothing_rests_above_the_cart_height() -> void:
	run.akt_circuits[0] = Circuit.ASH_PAYS
	run.permanent_circuits[0] = Circuit.SECOND_PRESS
	board.seat(run.circuit_board_state(), true)
	for cart in [board.cart_at(0, false), board.cart_at(0, true)]:
		assert_lte(cart.position.y + CircuitCartBody.HEIGHT,
			CircuitBoardBody.BASE + CircuitBoardBody.BED + CircuitCartBody.HEIGHT + 0.001)
