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

func test_the_drum_has_three_slices_and_no_hoods() -> void:
	assert_eq(DrumView.SLICES, 3)
	assert_eq(drum.find_children("Scheibe*", "Node3D", false, false).size(), 3)
	assert_eq(drum.find_children("Haube*", "", false, false).size(), 0)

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

func test_power_off_dims_the_light_edges() -> void:
	var pack := _pack(Pack.SHELF_ORDER[0])
	drum.seat_hard([pack])
	var on := drum.edge_color(0, 0).get_luminance()
	drum.set_powered(false, true)
	assert_false(drum.powered())
	assert_lt(drum.edge_color(0, 0).get_luminance(), on * 0.2)
	drum.set_powered(true, true)
	assert_almost_eq(drum.edge_color(0, 0).get_luminance(), on, 0.001)
