extends GutTest

const NAMES: Array[String] = ["Neon Lounge", "Second Song", "Third Song"]

func _jukebox() -> JukeboxView:
	var view := JukeboxView.new()
	add_child_autofree(view)
	view.set_tracks(NAMES)
	return view

func test_title_from_file_name() -> void:
	assert_eq(MusicDirector.title_of("01_neon_lounge.mp3"), "Neon Lounge")
	assert_eq(MusicDirector.title_of("ambient.ogg"), "Ambient")

func test_songs_spread_around_the_drum_and_empty_slots_are_bare_holders() -> void:
	var view := _jukebox()
	for k in JukeboxView.SLOTS:
		assert_eq(view.record_shown(k), k < NAMES.size(), "Platte %d" % k)
		assert_not_null(view.get_node("Modell").find_child("Halter%d" % k, true, false), "Halter %d" % k)
	for n in [0, 1, 3, 5, 13, 20]:
		var places := JukeboxView.spread(n)
		var sorted := places.duplicate()
		sorted.sort()
		assert_eq(sorted, range(JukeboxView.SLOTS), "%d Songs: jeder Platz genau einmal" % n)
	assert_eq(JukeboxView.spread(3).slice(0, 3), [0, 4, 9] as Array[int])

func test_the_old_lights_are_gone() -> void:
	var view := _jukebox()
	for old in ["Taste0", "Wahl0", "TastenBogen"]:
		assert_null(view.get_node("Modell").find_child(old + "*", true, false), "%s ist gestorben" % old)

func test_screen_stands_in_a_housing_on_the_table() -> void:
	var view := _jukebox()
	var case := view.get_node("Gehaeuse") as Node3D
	for part in ["Ruecken", "BlendeOben", "Pult", "Fuge", "Anschluss", "Laufschrift", "Strebe"]:
		assert_not_null(case.find_child(part + "*", false, false), part)
	var low := INF
	for mi in case.find_children("*", "MeshInstance3D", false, false):
		var box := (mi as MeshInstance3D).global_transform * (mi as MeshInstance3D).get_aabb()
		low = minf(low, box.position.y)
	assert_lt(low, view.global_position.y + 0.02, "es steht auf dem Tisch")

func test_no_text_lies_on_the_felt() -> void:
	var view := _jukebox()
	for label in view.find_children("*", "Label3D", true, false):
		var y := view.to_local((label as Label3D).global_position).y
		assert_gt(y, JukeboxView.DESK_LOW, "%s steht auf dem Pult, nicht auf dem Filz" % label.name)

func test_housing_reaches_from_pillar_to_pillar() -> void:
	for r in [10.0, 12.47, 14.7]:
		var phi: float = JukeboxView.wall_angle(r)
		var p: Vector3 = JukeboxView.RING_AT + (JukeboxView.OUT * cos(phi) + JukeboxView.ROW * sin(phi)) * r
		assert_almost_eq(p.z, -JukeboxView.WALL_GAP, 0.001, "rechte Säule bei r %s" % r)
	assert_lt(deg_to_rad(JukeboxView.SCREEN_SPAN * 0.5), JukeboxView.wall_angle(12.47), "das Bild endet vor der Säule")

func test_playing_record_leaves_the_drum_and_its_gap_turns_to_the_front() -> void:
	var view := _jukebox()
	view.set_playing(2, true, true)
	assert_false(view.record_shown(2))
	assert_true(view.record_shown(1))
	var changer := view.get_node("Wechsler") as JukeboxChanger
	assert_almost_eq(view.drum_angle(), changer.drum_angle_for(2), 0.001)
	assert_almost_eq(absf(changer.drum_angle_for(0)), PI * 0.5, 0.001, "der Wechselplatz liegt seitlich")
	view.set_playing(0)
	assert_almost_eq(view.drum_angle(), changer.drum_angle_for(0), 0.001, "Endzustand zuerst")
	assert_true(view.changing())
	assert_eq(view.on_platter(), 2, "die alte Platte liegt noch auf dem Teller")
	view.settle()
	assert_true(view.record_shown(2), "die alte Platte steht wieder in der Trommel")
	assert_false(view.record_shown(0))
	assert_eq(view.on_platter(), 0)

func test_changer_carries_old_record_home_then_brings_the_new_one() -> void:
	var view := _jukebox()
	view.set_playing(2, true, true)
	var slot2 := view.record_of(2).get_node("Scheibe") as Node3D
	var home := slot2.position
	var changer := view.get_node("Wechsler") as JukeboxChanger
	watch_signals(view)
	view.set_playing(0)
	var held: Array[int] = []
	for i in 600:
		changer._process(1.0 / 30.0)
		if changer.held() >= 0 and (held.is_empty() or held.back() != changer.held()):
			held.append(changer.held())
		if not changer.busy():
			break
	assert_false(changer.busy(), "der Wechsel endet")
	assert_eq(held, [2, 0] as Array[int], "erst die alte heim, dann die neue")
	assert_signal_emitted_with_parameters(view, "needle_down", [0])
	assert_true(slot2.position.is_equal_approx(home), "die alte steht an ihrem Platz")
	assert_almost_eq(slot2.global_basis.y.normalized().dot(Vector3.UP), 0.0, 0.001, "aufrecht")
	assert_eq(view.on_platter(), 0)

## Ein Strahl von der Station auf die Mitte eines Pixels im Schirmbild.
func _ray_at(view: JukeboxView, pixel: Vector2) -> Array:
	var uv := pixel / Vector2(JukeboxScreenView.SIZE)
	var target := view.to_global(JukeboxView.screen_point(uv.x, 1.0 - uv.y))
	var eye := view.station_eye().origin
	return [eye, (target - eye).normalized()]

func test_screen_ray_finds_its_own_pixel() -> void:
	var view := _jukebox()
	for px in [Vector2(1200, 200), Vector2(300, 70), Vector2(2100, 350)]:
		var ray := _ray_at(view, px)
		assert_almost_eq(view.screen_pixel(ray[0], ray[1]).distance_to(px), 0.0, 1.0, str(px))
	assert_eq(view.screen_pixel(Vector3(0, 50, 0), Vector3.UP), Vector2(-1, -1), "vorbei")

func test_plaque_names_the_hovered_light_and_the_playing_song() -> void:
	var view := _jukebox()
	view.set_playing(0, true, true)
	assert_eq(view.plaque_text(), "NEON LOUNGE\n3 VON 3 SONGS AN")
	view.set_hover(Vector2i(JukeboxView.KIND_LAMP, 2))
	assert_eq(view.plaque_text(), "THIRD SONG\nAN · KLICK SCHALTET AUS")
	view.set_hover(Vector2i(JukeboxView.KIND_COVER, 1))
	assert_eq(view.plaque_text(), "SECOND SONG\nKLICK SPIELT · ZIEHEN TAUSCHT")
	view.set_hover(Vector2i(JukeboxView.KIND_NEXT, -1))
	assert_eq(view.plaque_text(), "WEITER\nSONGS 1–3 VON 3")
	view.set_hover(Vector2i(JukeboxView.KIND_NONE, -1))
	assert_eq(view.plaque_text(), "NEON LOUNGE\n3 VON 3 SONGS AN")

func test_switched_off_songs_read_off() -> void:
	var view := _jukebox()
	view.set_playing(0, true, true)
	var off: Array[int] = [1]
	view.set_disabled(off)
	assert_false(view.is_on(1))
	assert_true(view.is_on(2))
	assert_false(view.is_on(5), "ohne Song nie an")
	assert_eq(view.plaque_text(), "NEON LOUNGE\n2 VON 3 SONGS AN")
	view.set_hover(Vector2i(JukeboxView.KIND_LAMP, 1))
	assert_eq(view.plaque_text(), "SECOND SONG\nAUS · KLICK SCHALTET AN")

func test_pick_finds_covers_lamps_and_arrows() -> void:
	var view := _jukebox()
	var screen := view.screen_view()
	var cover := _ray_at(view, screen.cell_rect(1).get_center())
	assert_eq(view.pick(cover[0], cover[1]), Vector2i(JukeboxView.KIND_COVER, 1))
	var lamp := _ray_at(view, screen.lamp_center(2))
	assert_eq(view.pick(lamp[0], lamp[1]), Vector2i(JukeboxView.KIND_LAMP, 2))
	var blank := _ray_at(view, Vector2(60, 280))
	assert_eq(view.pick(blank[0], blank[1]).x, JukeboxView.KIND_NONE, "leerer Schirm ist taub")
	var arrow := view.get_node("Blaettern1") as Node3D
	assert_eq(view.pick(arrow.global_position + Vector3(0, 20, 0), Vector3.DOWN),
		Vector2i(JukeboxView.KIND_NEXT, -1))

func test_many_songs_scroll_and_the_playing_one_comes_into_view() -> void:
	var names: Array[String] = []
	for i in 24:
		names.append("Song %d" % i)
	var view := JukeboxView.new()
	add_child_autofree(view)
	view.set_tracks(names)
	var screen := view.screen_view()
	assert_eq(screen.max_scroll(), 24 - JukeboxScreenView.visible_columns())
	assert_false(view.can_scroll(0), "am Anfang geht es nicht zurück")
	assert_true(view.scroll(1))
	assert_eq(view.scroll_target(), 1)
	view.settle()
	var first := _ray_at(view, screen.cell_rect(1).get_center())
	assert_eq(view.pick(first[0], first[1]), Vector2i(JukeboxView.KIND_COVER, 1), "Spalte 1 steht vorn")
	view.set_playing(23, true, true)
	assert_eq(view.scroll_target(), screen.max_scroll(), "der laufende Song kommt ins Bild")
	assert_false(view.scroll(1), "am Ende ist Schluß")

func test_few_songs_stand_centred_and_do_not_scroll() -> void:
	var view := _jukebox()
	var screen := view.screen_view()
	assert_eq(screen.max_scroll(), 0)
	assert_false(view.scroll(1))
	var left := screen.cell_rect(0).position.x
	var right := JukeboxScreenView.SIZE.x - screen.cell_rect(2).end.x
	assert_almost_eq(left, right, 0.5, "mittig")

func test_table_wall_leaves_the_corner_to_the_jukebox() -> void:
	var inner := TableBodyView.inner_rect()
	var r := TableBodyView.RADIUS
	var mid := Vector2(inner.end.x - r, inner.end.y - r) + Vector2(1, 1).normalized() * r
	assert_true(TableBodyView.in_jukebox_corner(mid))
	assert_false(TableBodyView.in_jukebox_corner(Vector2(inner.end.x, inner.end.y - r - 1.0)))
	assert_false(TableBodyView.in_jukebox_corner(Vector2(inner.position.x, inner.end.y)))

func test_records_carry_the_song_cover() -> void:
	var names: Array[String] = ["Neon Lounge", "Unbekannt"]
	var view := JukeboxView.new()
	add_child_autofree(view)
	view.set_tracks(names)
	assert_not_null(JukeboxView.cover_of("Neon Lounge"), "Cover nach Titel")
	assert_eq(view.disc_cover(0), view.cover(0), "das Etikett trägt das Cover")
	assert_null(view.disc_cover(1), "ohne Cover die Songfarbe")

func test_needle_runs_from_the_outer_groove_inward() -> void:
	var view := _jukebox()
	view.set_playing(0, true, true)
	var changer := view.get_node("Wechsler") as JukeboxChanger
	var head := changer.get_node("Tonarm/Kopf") as Node3D
	var center := view.get_node("Modell").find_child("Laeuft", true, false) as Node3D
	var radius := 0.6 * center.global_basis.get_scale().x
	var reach := func() -> float:
		var d := head.global_position - center.global_position
		return Vector2(d.x, d.z).length()
	view.set_progress(0.0)
	changer._process(0.0)
	var outer: float = reach.call()
	view.set_progress(1.0)
	changer._process(0.0)
	var inner: float = reach.call()
	assert_almost_eq(outer, radius * JukeboxChanger.GROOVE_OUT, 0.05, "Einlauf außen")
	assert_almost_eq(inner, radius * JukeboxChanger.GROOVE_IN, 0.05, "Auslauf innen")

func test_light_steps_back_during_a_change_and_returns_with_the_needle() -> void:
	var view := _jukebox()
	view.set_playing(2, true, true)
	view.settle()
	var light := view.light_view()
	var shaft := light.get_node("Lichtschacht") as Node3D
	assert_eq(light.stage_light(), 1.0)
	assert_true(shaft.visible)
	view.set_playing(0)
	for i in 60:
		view._process(1.0 / 30.0)
		light._process(1.0 / 30.0)
	assert_almost_eq(light.stage_light(), JukeboxLight.DIM, 0.02, "gedämpft, solange der Kran fährt")
	view.settle()
	assert_eq(light.stage_light(), 1.0, "mit der Nadel ist es wieder da")

func test_station_frames_arch_window_and_desk() -> void:
	var view := _jukebox()
	var eye := view.station_eye()
	var half := 37.5
	for p in [JukeboxLight.front_point(0.0, JukeboxLight.LEG + JukeboxLight.RISE, 0.0),
			JukeboxLight.wall_point(0.0, JukeboxLight.ROSE_HEIGHT + JukeboxLight.ROSE_RADIUS, 0.3),
			JukeboxView.desk_point(0.0, 1.0)]:
		var at: Vector3 = eye.affine_inverse() * view.to_global(p)
		assert_lt(absf(rad_to_deg(atan2(at.y, -at.z))), half, "im Bild: %s" % p)

func test_music_levels_stay_in_range_without_sound() -> void:
	var director := MusicDirector.new()
	add_child_autofree(director)
	for i in 5:
		var levels := director.music_levels(0.016)
		for band in 3:
			assert_between(levels[band], 0.0, 1.0)

func test_changer_sounds_its_steps() -> void:
	var view := _jukebox()
	view.set_playing(2, true, true)
	watch_signals(view)
	view.set_playing(0)
	var changer := view.get_node("Wechsler") as JukeboxChanger
	for i in 400:
		changer._process(1.0 / 30.0)
		if not changer.busy():
			break
	assert_signal_emit_count(view, "sound", 21, "je Schritt ein Klang")

func test_rotation_follows_the_order_and_skips_switched_off() -> void:
	var seq: Array[int] = [2, 0, 3, 1]
	assert_eq(MusicDirector.next_track(2, 4, [], seq), 0)
	assert_eq(MusicDirector.next_track(0, 4, [3], seq), 1, "aus fällt aus der Reihe")
	assert_eq(MusicDirector.next_track(1, 4, [], seq), 2, "im Kreis")

func test_screen_places_covers_by_order() -> void:
	var screen := JukeboxScreenView.new()
	add_child_autofree(screen)
	var names: Array[String] = ["A", "B", "C"]
	screen.set_songs(names, [] as Array[Texture2D], [] as Array[Color])
	var x0 := screen.cell_rect(0).position.x
	var order: Array[int] = [2, 1, 0]
	screen.set_order(order)
	assert_eq(screen.position_of(2), 0)
	assert_almost_eq(screen.cell_rect(2).position.x, x0, 0.01, "Song 2 steht vorn")
	assert_true(screen.set_drag(1, Vector2(100, 100)))
	assert_eq(screen.dragging(), 1)
