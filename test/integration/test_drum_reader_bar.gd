extends GutTest
## Die LESEKOPF-LEISTE: in Ruhe alle Köpfe versenkt und unsichtbar; beim Prägen steigen die
## der belegten Scheiben, legen sich auf die Karte, lesen, richten sich auf, versinken.
## Endzustand zuerst, der harte Weg versenkt alle.

var drum: DrumView

func before_each() -> void:
	drum = DrumView.new()
	add_child_autofree(drum)
	var centers: Array[Vector3] = []
	for i in DrumView.SLICES:
		centers.append(Vector3(0.0, 0.0, 5.5 * float(i)))
	drum.setup(centers, 3.6, 5.5)
	drum.setup_bar(Vector3(3.3, 0.0, 13.75), Vector2(0.27, 16.5))

func _pack(category: String) -> Pack:
	var pack := Pack.new()
	pack.type = Pack.pack_type_of_shelf(category)
	return pack

func _bar() -> DrumReaderBar:
	return drum.reader_bar()

func test_at_rest_every_head_is_sunk_and_hidden() -> void:
	assert_not_null(_bar())
	assert_eq(_bar().heads(), DrumView.SLICES)
	for i in DrumView.SLICES:
		assert_eq(drum.head_state(i), DrumReaderBar.HEAD_SUNK)
		assert_false(_bar().head_shown(i), "Kopf %d ist unsichtbar" % (i + 1))
		assert_lt(_bar().head(i).global_position.y, 0.0, "unter der Leiste")

func test_the_bar_is_flat_and_shows_windows() -> void:
	var leiste := _bar().get_node("Leiste") as MeshInstance3D
	assert_lt(leiste.global_position.y + (leiste.mesh as BoxMesh).size.y * 0.5, 0.15,
		"flach auf dem Tisch")
	drum.set_lock_state(4, 5, false)
	drum.seat_hard([_pack(Pack.SHELF_ORDER[1])])
	var seated := _bar().window_color(0)
	assert_gt(seated.r, seated.g, "belegt: Sortenfarbe (pink)")
	var empty := _bar().window_color(1)
	assert_gt(empty.b, empty.r, "leer: cyan")
	var locked := _bar().window_color(5)
	assert_gt(locked.r, locked.b, "gesperrt: bernstein")
	assert_not_null(_bar().get_node_or_null("Nummer6"))

func test_the_press_runs_the_states_end_state_first() -> void:
	drum.seat_hard([_pack(Pack.SHELF_ORDER[0]), null, _pack(Pack.SHELF_ORDER[2])])
	drum.raise_heads(0.3)
	assert_eq(drum.head_state(0), DrumReaderBar.HEAD_UP, "Endzustand zuerst")
	assert_eq(drum.head_state(1), DrumReaderBar.HEAD_SUNK, "eine leere Scheibe hat keinen Kopf")
	assert_false(_bar().head_shown(1))
	assert_eq(drum.head_state(2), DrumReaderBar.HEAD_UP)
	await wait_seconds(0.4)
	assert_true(_bar().head_shown(0))
	assert_true(_bar().head(0).transform.is_equal_approx(
		_bar().pose_of(0, DrumReaderBar.HEAD_UP)))
	drum.lay_head(0)
	assert_eq(drum.head_state(0), DrumReaderBar.HEAD_READ)
	await wait_seconds(0.3)
	var flat := _bar().head(0)
	assert_almost_eq(flat.rotation.z, PI * 0.5, 0.01, "flach auf der Karte")
	assert_gt(_bar().led_color(0).get_luminance(), 0.5, "LED hell")
	drum.read_head(0)
	assert_eq(drum.head_state(0), DrumReaderBar.HEAD_UP, "nach dem Lesen aufrecht - sofort gebucht")
	await wait_seconds(0.6)
	assert_almost_eq(_bar().head(0).rotation.z, 0.0, 0.01)
	drum.sink_heads(0.3)
	for i in DrumView.SLICES:
		assert_eq(drum.head_state(i), DrumReaderBar.HEAD_SUNK)
	await wait_seconds(0.4)
	for i in DrumView.SLICES:
		assert_false(_bar().head_shown(i))

## Der flache Kopf liegt auf dem hinteren Drittel der Karte - die Karte bleibt lesbar.
func test_a_lying_head_covers_only_the_back_third() -> void:
	drum.seat_hard([_pack(Pack.SHELF_ORDER[0])])
	drum.lay_head(0, 0.0)
	var blade := _bar().head(0).get_node("Klinge/Lack") as MeshInstance3D
	var box := blade.global_transform * (blade.mesh as BoxMesh).get_aabb()
	var center := drum.top_point(0)
	var across := 3.6 / (1.0 + WorkshopView.DRUM_SIDE_AIR)
	assert_gt(box.position.x, center.x, "nur die hintere Hälfte")
	assert_lt(box.end.x, center.x + across * 0.5 + 0.05)
	assert_gt(box.position.y, 0.0, "über der Karte")

func test_the_hard_way_sinks_every_head() -> void:
	drum.seat_hard([_pack(Pack.SHELF_ORDER[0]), _pack(Pack.SHELF_ORDER[1])])
	drum.raise_heads(0.3)
	drum.lay_head(1, 0.2)
	drum.heads_hard()
	for i in DrumView.SLICES:
		assert_eq(drum.head_state(i), DrumReaderBar.HEAD_SUNK)
		assert_false(_bar().head_shown(i))
	await wait_seconds(0.5)
	for i in DrumView.SLICES:
		assert_false(_bar().head_shown(i), "keine Fahrt läßt einen Kopf stehen")

func test_a_lying_head_rises_before_it_sinks() -> void:
	drum.seat_hard([_pack(Pack.SHELF_ORDER[0])])
	drum.lay_head(0, 0.0)
	drum.sink_heads(0.4)
	await wait_seconds(0.2)
	assert_lt(_bar().head(0).rotation.z, 0.1, "erst aufrecht, dann hinab")
	await wait_seconds(0.3)
	assert_false(_bar().head_shown(0))

func test_the_same_bar_geometry_builds_nothing_new() -> void:
	var leiste := _bar().get_node("Leiste")
	drum.setup_bar(Vector3(3.3, 0.0, 13.75), Vector2(0.27, 16.5))
	assert_true(is_instance_valid(leiste) and leiste.is_inside_tree())
