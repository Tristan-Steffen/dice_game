extends GutTest
## Die Würfelreihe der Grube (PitRow): Endzustand zuerst, EIN Schreiber, harter Weg, Sprung ans Ende.

var row: PitRow
var bodies: Array = []

func before_each() -> void:
	row = PitRow.new()
	bodies.clear()
	for i in 3:
		var body := RigidBody3D.new()
		body.freeze = true
		add_child_autofree(body)
		body.global_position = Vector3(PitRow.x_of(false), -0.4, -3.6 + 3.6 * i)
		bodies.append(body)

func test_raising_books_first_then_glides() -> void:
	assert_true(row.seat(true, bodies, self))
	assert_true(row.raised, "der Zustand steht vor der Fahrt")
	assert_almost_eq(row.row_x(), PitRow.x_of(true), 0.001)
	assert_true(row.busy())
	await wait_seconds(PitRow.SHIFT_TIME + 0.15)
	assert_false(row.busy())
	for i in bodies.size():
		var p: Vector3 = (bodies[i] as Node3D).global_position
		assert_almost_eq(p.x, PitRow.x_of(true), 0.001, "Würfel %d oben" % i)
		assert_almost_eq(p.z, -3.6 + 3.6 * i, 0.001, "die Reihenfolge bleibt")
		assert_almost_eq(p.y, -0.4, 0.001, "die Höhe bleibt")

func test_the_writer_is_idempotent() -> void:
	row.seat(true, bodies, self, true)
	assert_false(row.seat(true, bodies, self), "derselbe Wunsch schreibt nichts")
	assert_false(row.busy())

func test_hard_and_soft_end_identically() -> void:
	row.seat(true, bodies, self)
	row.finish()
	var soft: Array = []
	for b: Node3D in bodies:
		soft.append(b.global_position)
	var hard := PitRow.new()
	for b: Node3D in bodies:
		b.global_position.x = PitRow.x_of(false)
	hard.seat(true, bodies, null, true)
	for i in bodies.size():
		assert_almost_eq((bodies[i] as Node3D).global_position, soft[i], Vector3.ONE * 0.001)

func test_a_click_jumps_to_the_end_and_back_down() -> void:
	row.seat(true, bodies, self)
	row.finish()
	assert_false(row.busy())
	assert_almost_eq((bodies[0] as Node3D).global_position.x, PitRow.x_of(true), 0.001)
	row.seat(false, bodies, self)
	row.finish()
	assert_almost_eq((bodies[2] as Node3D).global_position.x, PitRow.x_of(false), 0.001, "zurück in die Mitte")

func test_rolling_dice_are_left_alone() -> void:
	var loose := bodies[1] as RigidBody3D
	loose.freeze = false
	loose.global_position.x = 0.5
	row.seat(true, bodies, null, true)
	assert_almost_eq(loose.global_position.x, 0.5, 0.001, "die Physik führt ihn")

func test_the_raised_row_stays_inside_the_pit() -> void:
	var half := DiceTrayView.DIE_SCALE * DieBuilder.HALF_EXTENT
	assert_lt(PitRow.x_of(true) + half, DicePit.PIT_CENTER.x + DicePit.PIT_HALF_X - 0.5, "Luft zur oberen Wand")
	assert_gt(PitRow.x_of(true), PitRow.x_of(false))
