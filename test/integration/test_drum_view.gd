extends GutTest
## Die WALZE als Lack-Rotor: Seite je Sorte, leer liegt die Mulde oben, idempotent,
## Endzustand zuerst; die Achse läuft Bild-links → Bild-rechts (Welt +Z).

var drum: DrumView

func before_each() -> void:
	drum = DrumView.new()
	add_child_autofree(drum)
	var centers: Array[Vector3] = []
	for i in DrumView.SLICES:
		centers.append(Vector3(0.0, 0.0, 5.5 * float(i)))
	drum.setup(centers, 3.6, 5.5)

func _pack(category: String) -> Pack:
	var pack := Pack.new()
	pack.type = Pack.pack_type_of_shelf(category)
	return pack

func test_empty_slices_lie_with_the_well_up() -> void:
	drum.seat_hard([])
	assert_almost_eq(DrumView.EMPTY_ANGLE, 0.0, 0.0001, "keine Scheibe steht mehr auf Kante")
	for i in DrumView.SLICES:
		assert_almost_eq(drum.shown_angle(i), DrumView.EMPTY_ANGLE, 0.0001)

func test_each_sort_has_its_own_face() -> void:
	var seen := {}
	for rank in Pack.SHELF_ORDER.size():
		seen[snappedf(DrumView.face_angle(rank), 0.0001)] = true
	assert_eq(seen.size(), Pack.SHELF_ORDER.size())

func test_seat_writes_end_state_first_then_turns() -> void:
	var pack := _pack(Engraving.CATEGORY_MATERIAL)
	drum.seat([pack])
	var want := DrumView.face_angle(Pack.shelf_rank(pack))
	assert_almost_eq(drum.target_angle(0), want, 0.0001)
	assert_true(drum.turning(0))
	await wait_seconds(DrumView.QUARTER_TIME * 2.0 + 0.1)
	assert_almost_eq(drum.shown_angle(0), want, 0.001)

func test_seat_is_idempotent() -> void:
	var pack := _pack(Engraving.CATEGORY_NUMBER)
	drum.seat_hard([pack])
	drum.seat([pack])
	assert_false(drum.turning(0))

func test_top_point_is_on_glass() -> void:
	assert_almost_eq(drum.top_point(2).y, 0.0, 0.0001)
	assert_almost_eq(drum.top_point(2).z, 11.0, 0.0001)

## Die Scheibe dreht um die Achse der Walze: Welt-Z.
func test_slices_turn_about_the_drum_axis() -> void:
	var pack := _pack(Engraving.CATEGORY_DICE)
	drum.seat_hard([pack])
	var pivot := drum.get_node("Scheibe1") as Node3D
	assert_almost_eq(pivot.rotation.x, 0.0, 0.0001)
	assert_almost_eq(pivot.rotation.z, DrumView.face_angle(Pack.shelf_rank(pack)), 0.0001)

func test_the_stream_runs_from_slice_one_to_the_right() -> void:
	for i in range(1, DrumView.SLICES + 1):
		assert_gt(drum.light_stop(i).z, drum.light_stop(i - 1).z, "Stopp %d liegt weiter rechts" % i)
	assert_gt(drum.light_stop(0).y, 0.0, "über der liegenden Karte")

## Das Ende der Walze liegt hinter Scheibe 6, auf dem Glas.
func test_the_end_point_follows_the_last_slice() -> void:
	assert_gt(drum.end_point().z, drum.top_point(DrumView.SLICES - 1).z)
	assert_almost_eq(drum.end_point().y, 0.0, 0.0001)

func test_the_same_geometry_keeps_the_light_rider() -> void:
	var rider := Node3D.new()
	drum.attach_to_light(rider)
	var centers: Array[Vector3] = []
	for i in DrumView.SLICES:
		centers.append(drum.top_point(i))
	drum.setup(centers, 3.6, 5.5)
	assert_true(is_instance_valid(rider) and rider.is_inside_tree(),
		"ein gleicher Abgleich baut nichts neu - das Licht-Netz reitet weiter")

# --- Der Körper: Lichtkanten statt Leser -------------------------------------------------

func test_the_seated_face_lights_its_edge_the_others_barely() -> void:
	var pack := _pack(Engraving.CATEGORY_MATERIAL)
	var rank := Pack.shelf_rank(pack)
	drum.seat_hard([pack])
	var lit := drum.edge_color(0, rank)
	assert_almost_eq(lit.g, DrumView.rank_tint(rank).g * DrumView.EDGE_ON, 0.001)
	for face in 4:
		if face == rank:
			continue
		assert_lt(drum.edge_color(0, face).get_luminance(), lit.get_luminance() * 0.2,
			"Seite %d glimmt nur" % face)
	assert_eq(drum.ground_color(0, rank), DrumView.GROUND)

## Leer liegt Seite 0 oben und zeigt IHRE Sorte, gedämpft; ein Rangwechsel auf demselben
## Winkel schreibt trotzdem.
func test_an_empty_slice_shows_its_up_sort_and_a_number_card_rewrites() -> void:
	drum.seat_hard([])
	assert_eq(drum.up_face(0), 0)
	var empty := drum.edge_color(0, 0)
	assert_almost_eq(empty.g, DrumView.rank_tint(0).g * DrumView.EDGE_EMPTY, 0.001,
		"leer: die obere Seite in ihrer Sortenfarbe")
	assert_gt(empty.get_luminance(), drum.edge_color(0, 1).get_luminance() * 2.0)
	var pack := _pack(Pack.SHELF_ORDER[0])
	drum.seat([pack])
	assert_eq(drum.rank_of(0), 0)
	assert_gt(drum.edge_color(0, 0).get_luminance(), empty.get_luminance())
	assert_false(drum.turning(0), "derselbe Winkel dreht nicht")

## Von Hand gedreht liegt eine andere Sorte oben - und ihre Lichtkante leuchtet.
func test_spinning_an_empty_slice_lights_the_new_up_face() -> void:
	drum.spin_by(0, 2)
	assert_eq(drum.up_face(0), 2, "Endzustand zuerst")
	assert_gt(drum.edge_color(0, 2).get_luminance(), drum.edge_color(0, 0).get_luminance() * 2.0)
	drum.spin_by(0, -3)
	assert_eq(drum.up_face(0), 3)

## Jede Seite trägt das Bild IHRER Sorte: Umriß, Gravur, Wort und Lichtkante mit Takt.
func test_each_face_carries_its_sort() -> void:
	var pivot: Node3D = drum.get_node("Scheibe1")
	var counts := []
	for rank in 4:
		var face: Node3D = pivot.get_node("Seite%d" % rank)
		var word: Label3D = face.get_node("Sortenwort")
		assert_eq(word.text, DrumFaceDress.WORDS[rank])
		var strip: MeshInstance3D = face.get_node("Lichtkante")
		counts.append(strip.mesh.surface_get_array_len(0))
		assert_gt(face.find_children("Seitenbild*", "MeshInstance3D", false, false).size(), 2,
			"Einlage, Mulde, Gravur")
	var distinct := {}
	for c in counts:
		distinct[c] = true
	assert_eq(distinct.size(), 4, "jede Sorte hat ihren eigenen Takt")
	assert_eq(pivot.get_node("Seite0").find_children("Ziffer*", "", false, false).size(), 7)

## Die Umrisse unterscheiden sich: gekappte Ecke, Fasen, Rundungen, Schlüssel.
func test_the_pocket_outlines_differ_per_sort() -> void:
	var sizes := {}
	for rank in 4:
		sizes[DrumFaceDress.outline(rank, 2.4, 1.6, 1.0).size()] = rank
	assert_eq(sizes.size(), 4)
	var sonder := DrumFaceDress.outline(3, 2.4, 1.6, 1.0)
	var reach := 0.0
	for p in sonder:
		reach = maxf(reach, p.x)
	assert_gt(reach, 2.4, "die Zunge steht an der Stirn vor")

func test_no_readers_live_on_the_faces() -> void:
	var pivot: Node3D = drum.get_node("Scheibe1")
	for child in pivot.find_children("Leser_*", "", true, false):
		fail_test("Leser %s lebt noch" % child.name)
	assert_eq(pivot.find_children("Lichtkante", "", true, false).size(), 4)
	assert_eq(pivot.find_children("Einlage", "", true, false).size(), 0, "Roségold ist fort")

## Gravur und Mulde liegen unter der Karte (sie liegt PROUD über dem Muldenboden).
func test_the_face_picture_stays_under_the_card() -> void:
	var face: Node3D = drum.get_node("Scheibe1/Seite0")
	var card_bottom := 3.6 * 0.5 - DrumView.card_sink(3.6)
	for node in face.find_children("Seitenbild*", "MeshInstance3D", false, false):
		var box := (node as MeshInstance3D).mesh.get_aabb()
		assert_lt(box.end.y, card_bottom, "%s unter der Karte" % node.name)

## Nichts an der Scheibe ragt aus dem Drehkreis des Vierkants - sonst schlüge sie beim
## Drehen durch den Graben.
func test_the_slice_stays_inside_the_turning_circle() -> void:
	drum.seat_hard([])
	var limit := 3.6 * sqrt(2.0) * 0.5 + 0.001
	var pivot: Node3D = drum.get_node("Scheibe1")
	for node in pivot.find_children("*", "MeshInstance3D", true, false):
		var mesh := node as MeshInstance3D
		var to_pivot := pivot.global_transform.affine_inverse() * mesh.global_transform
		var reach := 0.0
		for v: Vector3 in mesh.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]:
			var at := to_pivot * v
			reach = maxf(reach, Vector2(at.x, at.y).length())
		assert_lt(reach, limit, "%s/%s ragt aus dem Drehkreis" % [mesh.get_parent().name, mesh.name])

func test_spacers_sit_between_the_slices() -> void:
	for i in range(1, DrumView.SLICES):
		var spacer := drum.get_node("Distanz%d" % i) as Node3D
		assert_almost_eq(spacer.global_position.z, 5.5 * (float(i) - 0.5), 0.001)
	assert_not_null(drum.get_node_or_null("LagerL"))
	assert_not_null(drum.get_node_or_null("LagerR"))

func test_an_empty_slice_spins_by_hand_and_snaps_to_an_edge() -> void:
	assert_true(drum.spinnable(0))
	drum.spin_drag(0, 1.3)
	drum.spin_release(0)
	await wait_seconds(0.5)
	assert_almost_eq(drum.shown_angle(0), DrumView.EMPTY_ANGLE + PI * 0.5, 0.001)
	drum.spin_by(0, 1)
	await wait_seconds(0.5)
	assert_almost_eq(drum.shown_angle(0), DrumView.EMPTY_ANGLE + PI, 0.001)

func test_a_seated_slice_does_not_spin_and_forgets_the_hand() -> void:
	drum.spin_by(0, 3)
	await wait_seconds(1.0)
	var pack := _pack(Engraving.CATEGORY_NUMBER)
	drum.seat([pack])
	assert_false(drum.spinnable(0))
	await wait_seconds(1.0)
	assert_almost_eq(drum.shown_angle(0), DrumView.angle_for(pack), 0.001)
	drum.spin_by(0, 1)
	drum.spin_drag(0, 1.0)
	assert_almost_eq(drum.shown_angle(0), DrumView.angle_for(pack), 0.001)
	drum.seat([])
	await wait_seconds(1.0)
	assert_almost_eq(drum.shown_angle(0), DrumView.EMPTY_ANGLE, 0.001)

# --- Sperre und Strom (2026-11-23) ------------------------------------------------

func test_locked_slices_lie_flat_under_a_hood() -> void:
	drum.set_lock_state(2, 3, false)
	drum.seat_hard([])
	for i in DrumView.SLICES:
		assert_eq(drum.locked(i), i >= 2)
		assert_eq(drum.hood_shown(i), i >= 2, "Haube nur ueber gesperrten")
		assert_almost_eq(drum.shown_angle(i),
			DrumView.LOCKED_ANGLE if i >= 2 else DrumView.EMPTY_ANGLE, 0.0001)
	assert_false(drum.spinnable(3), "eine gesperrte Scheibe dreht nicht")

func test_only_the_next_hood_names_the_price() -> void:
	drum.set_lock_state(2, 3, true)
	assert_string_contains(drum.hood_price_text(2), "3")
	assert_eq(drum.hood_price_text(3), "")
	assert_eq(drum.hood_price_text(1), "", "eine freie Scheibe traegt nichts")

## Nur die NÄCHSTE warnt; die übrigen sind ruhig, "GESPERRT" klein und gedämpft.
func test_only_the_next_hood_warns() -> void:
	drum.set_lock_state(2, 3, true)
	assert_true(drum.hood_warns(2), "die nächste trägt die Schraffur")
	assert_eq(drum.hood_word(2).text, "FREISCHALTEN")
	for i in range(3, DrumView.SLICES):
		assert_false(drum.hood_warns(i), "Haube %d ist ruhig" % (i + 1))
		assert_eq(drum.hood_word(i).text, "GESPERRT")
		assert_lt(drum.hood_word(i).pixel_size, drum.hood_word(2).pixel_size, "klein")
		assert_lt(drum.hood_word(i).modulate.get_luminance(),
			drum.hood_word(2).modulate.get_luminance(), "gedämpft")
	drum.set_lock_state(3, 4, true)
	assert_true(drum.hood_warns(3), "die Warnung wandert mit")
	assert_false(drum.hood_warns(4))

func test_an_unlocked_slice_ends_free_whatever_the_ride() -> void:
	drum.set_lock_state(2, 3, true)
	drum.set_lock_state(3, 4, false)
	assert_false(drum.locked(2))
	assert_almost_eq(drum.target_angle(2), DrumView.EMPTY_ANGLE, 0.0001, "Endzustand zuerst")
	assert_string_contains(drum.hood_price_text(3), "4")

func test_power_off_dims_the_light_edges() -> void:
	var pack := _pack(Pack.SHELF_ORDER[0])
	drum.seat_hard([pack])
	var on := drum.edge_color(0, 0).get_luminance()
	drum.set_powered(false, true)
	assert_false(drum.powered())
	assert_lt(drum.edge_color(0, 0).get_luminance(), on * 0.2)
	drum.set_powered(true, true)
	assert_almost_eq(drum.edge_color(0, 0).get_luminance(), on, 0.001)

func test_locked_slices_glow_amber_and_dim() -> void:
	drum.set_lock_state(2, 3, false)
	var up := drum.edge_color(3, drum.up_face(3))
	assert_gt(up.r, up.b, "bernstein")
	assert_lt(up.get_luminance(), DrumView.EDGE_EMPTY * 0.5)
	for face in 4:
		assert_lt(drum.edge_color(3, face).get_luminance(), up.get_luminance() + 0.0001)
