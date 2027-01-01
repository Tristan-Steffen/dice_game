extends GutTest
## Der Körper der Ziffern-Matrix: Sockel, 60 Glas-Tasten und gravierte Schrift, EIN Schreiber.

const PX := 37.5

var view: BlockSummaryView
var body: DigitMatrixBody

## Display +x = Welt +Z, Display +y = Welt -X (wie TableScreen.world_to_pixel).
func _to_world(px: Vector2) -> Vector3:
	return Vector3(-px.y / PX, 0.0, px.x / PX)

func _dice() -> Array:
	var dice: Array = GameRun.new_run().owned_pool.slice(0, 6)
	for seat in 6:
		var die := dice[seat] as DieDefinition
		for face in 6:
			die.faces[face] = [1, 2, 3, 11, 21, 4][face]
	(dice[0] as DieDefinition).faces[5] = 6
	dice[3] = null
	return dice

func before_each() -> void:
	view = BlockSummaryView.new()
	add_child_autofree(view)
	view.size = Vector2(560, 520)
	view.show_block(_dice())
	body = DigitMatrixBody.new()
	add_child_autofree(body)
	body.setup(view.body_rects(Vector2(2900, 2600)), _to_world)

func test_builds_sixty_keys_and_labels_once() -> void:
	assert_eq(body.key_count(), 60)
	assert_eq(body.label_count(), 10 + 10 + 6 + 2, "Ziffern, Summen, Nummern, Fußzeilen")
	var children := body.get_child_count()
	body.setup(view.body_rects(Vector2(2900, 2600)), _to_world)
	assert_eq(body.get_child_count(), children, "derselbe Grundriß baut nicht neu")

func test_seat_twice_writes_nothing_new() -> void:
	body.seat(view.body_state())
	var writes := body.writes()
	body.seat(view.body_state())
	assert_eq(body.writes(), writes)
	assert_eq(body.head_text(0), "1")
	assert_eq(body.foot_text(), " · ".join(view.lines()))

func test_an_unused_row_is_dark() -> void:
	body.seat(view.body_state(), true)
	assert_eq(body.total_text(7), "", "keine 0")
	assert_almost_eq(body.label_color(7).a, DigitMatrixBody.UNUSED_ALPHA, 0.01)
	for seat in 6:
		var key := body.key_state(seat * 10 + 7)
		assert_eq(float(key["height"]), DigitMatrixBody.KEY_FLAT, "flach")
		assert_true(Color(key["color"]).get_luminance() < 0.12, "lichtlos")
	assert_eq(body.total_text(1), str(BlockCardView.digit_total(_dice(), 1)))
	assert_eq(float(body.key_state(0 * 10 + 1)["height"]), DigitMatrixBody.KEY_H, "belegt steht")
	assert_eq(String(body.key_state(1 * 10 + 1)["count"]), "3", "ab zwei Seiten die Zahl")

func test_a_row_hover_lifts_exactly_its_used_keys() -> void:
	var dice := _dice()
	view.show_block(dice, 1)
	body.seat(view.body_state(), true)
	for seat in 6:
		for d in 10:
			var die := dice[seat] as DieDefinition
			var used := die != null and BlockCardView._count(die, d) > 0
			var lifted := float(body.key_state(seat * 10 + d)["height"]) > DigitMatrixBody.KEY_H
			assert_eq(lifted, d == 1 and used, "Sitz %d Ziffer %d" % [seat, d])
	assert_eq(body.label_color(1), DigitMatrixBody.HOVER)
	view.show_block(_dice())
	body.seat(view.body_state())
	body.settle_hard()
	assert_eq(float(body.key_state(1)["height"]), DigitMatrixBody.KEY_H, "der Hub kehrt zurück")

func test_a_lost_cell_is_framed_and_a_new_one_green() -> void:
	var before := _dice()
	var after := before.duplicate()
	var changed := (before[1] as DieDefinition).instantiate()
	changed.faces[changed.faces.find(2)] = 9
	after[1] = changed
	view.show_block(after, -1, -1, 1, before)
	body.seat(view.body_state(), true)
	assert_true(bool(body.key_state(1 * 10 + 2)["goes"]))
	assert_eq(float(body.key_state(1 * 10 + 2)["height"]), DigitMatrixBody.KEY_FLAT)
	assert_false(bool(body.key_state(1 * 10 + 9)["goes"]))
	assert_gt(Color(body.key_state(1 * 10 + 9)["color"]).g, Color(body.key_state(1 * 10 + 9)["color"]).b)
	view.show_block(after)
	body.seat(view.body_state())
	assert_false(bool(body.key_state(1 * 10 + 2)["goes"]), "nach dem Prägen ruhig")
