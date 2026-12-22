extends GutTest
## Der aufklappbare Würfel: Pose 0/1, Kreuz = Netz, dann die Spalte des Bretts, Kugel, harter Weg.

var bloom: DieBloom

func _def(soul := true) -> DieDefinition:
	var def := DieDefinition.standard()
	def.faces = [3, 8, 5, 12, 6, 4]
	def.set_face_material(3, "ruby")
	def.essence_id = Essence.NEON if soul else ""
	return def

func before_each() -> void:
	bloom = DieBloom.new()
	add_child_autofree(bloom)
	bloom.setup(_def())
	bloom.configure(2.0, 0.2)

func _normal(face: int) -> Vector3:
	return bloom.relative(bloom.quad_of(face)).basis.z.normalized()

func test_closed_is_a_cube_with_face_zero_on_top() -> void:
	bloom.settle(false)
	assert_almost_eq(_normal(0).distance_to(Vector3.UP), 0.0, 0.001, "Mitte oben")
	for face in 6:
		var expected := DieBloom.open_basis() * DieBloom.face_normal(face)
		assert_almost_eq(_normal(face).distance_to(expected), 0.0, 0.001, "Seite %d" % face)
	assert_almost_eq(bloom.center_offset().y, 2.0, 0.001)

func test_veiled_plates_step_back_and_return() -> void:
	bloom.set_plate_veil([1, 2], 1.0)
	assert_true(bloom.plate_veiled(1))
	assert_not_null((bloom.quad_of(1) as MeshInstance3D).material_overlay)
	assert_null((bloom.quad_of(0) as MeshInstance3D).material_overlay)
	bloom.set_plate_veil([], 0.0)
	assert_null((bloom.quad_of(1) as MeshInstance3D).material_overlay)

func test_open_lays_every_face_flat_in_its_net_cell() -> void:
	bloom.set_open(1.0)
	bloom.set_line(0.0)
	var edge := DieBuilder.HALF_EXTENT * 2.0 * bloom.die_scale
	var top := bloom.cell_center(0).y
	for face in 6:
		assert_almost_eq(_normal(face).distance_to(Vector3.UP), 0.0, 0.001, "Seite %d liegt" % face)
		var at := bloom.relative(bloom.quad_of(face)).origin
		var want := bloom.cell_center(face)
		assert_almost_eq(Vector2(at.x, at.z).distance_to(Vector2(want.x, want.z)), 0.0, 0.001,
			"Seite %d in ihrer Zelle" % face)
		assert_almost_eq(at.y, top, 0.001, "alle auf einer Höhe")
		# Dieselbe Zelle wie im 2D-Netz.
		var net := DieNetView.cell_position(face, 1.0) / (1.0 + DieNetView.GAP_FACTOR)
		var cell := Vector2(at.x, at.z) / edge + Vector2(DieNet.CENTER)
		assert_almost_eq(cell.distance_to(net), 0.0, 0.001, "Netz-Zelle der Seite %d" % face)

func test_hinges_join_neighbours_on_the_die_and_in_the_net() -> void:
	for face in 6:
		var parent := DieNet.hinge_parent(face)
		if parent < 0:
			assert_eq(face, DieNet.face_at(DieNet.CENTER))
			continue
		assert_almost_eq(DieBloom.face_normal(face).dot(DieBloom.face_normal(parent)), 0.0, 0.001,
			"%d hängt an einer Nachbarseite" % face)
		var step := DieNet.cell_of(face) - DieNet.cell_of(parent)
		assert_eq(absi(step.x) + absi(step.y), 1, "%d liegt neben %d" % [face, parent])

## Danach gleiten die Platten in die SPALTE: Reihe r = Seite DieNet.LINE[r], von oben nach unten.
func test_the_column_holds_the_faces_in_line_order() -> void:
	bloom.settle(true)
	assert_true(bloom.is_open())
	var edge := bloom.edge_length()
	var top := bloom.cell_center(0).y
	for row in 6:
		var face: int = DieNet.LINE[row]
		var at := bloom.relative(bloom.quad_of(face)).origin
		assert_almost_eq(at.x, 0.0, 0.001, "Seite %d in der Spalte" % face)
		assert_almost_eq(at.z, (float(row) - 2.5) * edge * DieBloom.LINE_PITCH, 0.001, "Reihe %d" % row)
		assert_almost_eq(at.y, top, 0.001, "alle auf einer Höhe")
		assert_almost_eq(_normal(face).distance_to(Vector3.UP), 0.0, 0.001, "liegt")

func test_the_line_needs_the_open_cross() -> void:
	bloom.set_open(0.5)
	bloom.set_line(1.0)
	assert_eq(bloom.line_share(), 0.0, "erst aufklappen, dann gleiten")
	bloom.settle(true)
	bloom.set_open(0.9)
	assert_eq(bloom.line_share(), 0.0, "zuklappen holt die Platten ins Kreuz")

func test_open_digits_read_upright() -> void:
	bloom.settle(true)
	for face in 6:
		var up := bloom.relative(bloom.quad_of(face)).basis.y.normalized()
		assert_almost_eq(up.distance_to(Vector3(0, 0, -1)), 0.0, 0.001, "Ziffer %d aufrecht" % face)

func test_orb_wanders_into_its_socket() -> void:
	bloom.settle(false)
	assert_false(bloom.orb_shown(), "geschlossen im Körper")
	bloom.settle(true)
	assert_false(bloom.orb_shown(), "in die Ampulle getaucht")
	assert_almost_eq(bloom.orb_position().distance_to(bloom.socket_offset()), 0.0, 0.001)
	var socket := bloom.socket_offset()
	var edge := bloom.edge_length()
	assert_almost_eq(socket.x, 0.0, 0.001, "über der Spalte")
	assert_almost_eq(socket.z, -3.5 * edge * DieBloom.LINE_PITCH, 0.001, "eine Zelle über Reihe 0")
	bloom.set_line(0.0)
	assert_true(bloom.orb_shown(), "über dem Kreuz")
	assert_almost_eq(bloom.socket_offset().x, -edge, 0.001, "im Kreuz die freie Ecke oben links")
	bloom.apply_definition(_def(false))
	assert_false(bloom.orb_shown(), "ohne Essenz keine Kugel")

func test_open_rests_on_the_bed() -> void:
	bloom.settle(true)
	var plate_bottom := bloom.center_offset().y + (DieBuilder.HALF_EXTENT - DieBloom.THICK) * bloom.die_scale
	assert_almost_eq(plate_bottom, 0.2, 0.001)

func test_settle_is_the_hard_way() -> void:
	bloom.open(0.6)
	await wait_process_frames(3)
	assert_true(bloom.opening())
	bloom.settle(false)
	assert_true(bloom.is_closed())
	assert_false(bloom.opening())
	await wait_process_frames(3)
	assert_true(bloom.is_closed(), "kein Tween schuldet etwas")

func test_plate_lift_and_rim() -> void:
	bloom.settle(true)
	var before := bloom.relative(bloom.quad_of(4)).origin.y
	bloom.set_plate_lift(4, 0.3)
	assert_almost_eq(bloom.relative(bloom.quad_of(4)).origin.y - before, 0.3, 0.001)
	bloom.set_plate_rim(4, Color.RED, 3.0)
	assert_eq(bloom.plate_rim(4), Color.RED)
	bloom.reset_plate(4)
	assert_almost_eq(bloom.relative(bloom.quad_of(4)).origin.y, before, 0.001)
	assert_ne(bloom.plate_rim(4), Color.RED)
