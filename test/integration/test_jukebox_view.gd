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

func test_every_slot_has_key_card_and_record() -> void:
	var view := _jukebox()
	for k in JukeboxView.SLOTS:
		assert_true(view.record_shown(k), "Platte %d" % k)
		assert_ne(view.key_global_position(k), view.global_position, "Taste %d" % k)

func test_playing_record_leaves_the_drum_and_its_gap_turns_to_the_front() -> void:
	var view := _jukebox()
	view.set_playing(2, true, true)
	assert_false(view.record_shown(2))
	assert_true(view.record_shown(1))
	assert_almost_eq(view.drum_angle(), -TAU * 2.0 / JukeboxView.SLOTS, 0.001)
	view.set_playing(0)
	assert_true(view.record_shown(2), "die alte Platte steht wieder in der Trommel")
	assert_almost_eq(view.drum_angle(), 0.0, 0.001, "Endzustand zuerst")

func test_key_ray_hits_only_keys_with_a_song() -> void:
	var view := _jukebox()
	var key := view.key_global_position(1)
	assert_eq(view.key_at(key + Vector3(0, 20, 0), Vector3.DOWN), 1)
	assert_eq(view.key_at(key + Vector3(3, 20, 0), Vector3.DOWN), -1)
	var empty := view.key_global_position(7)
	assert_eq(view.key_at(empty + Vector3(0, 20, 0), Vector3.DOWN), -1, "ohne Song taub")

func test_plaque_names_the_hovered_light_and_the_playing_song() -> void:
	var view := _jukebox()
	view.set_playing(0, true, true)
	assert_eq(view.plaque_text(), "NEON LOUNGE\n3 VON 3 SONGS AN")
	view.set_hovered(2)
	assert_eq(view.plaque_text(), "THIRD SONG\nAN · KLICK SCHALTET AUS")
	view.set_hover(Vector2i(JukeboxView.KIND_CARD, 1))
	assert_eq(view.plaque_text(), "SECOND SONG\nJETZT SPIELEN")
	view.set_hovered(-1)
	assert_eq(view.plaque_text(), "NEON LOUNGE\n3 VON 3 SONGS AN")

func test_switched_off_songs_read_off_and_cards_carry_names() -> void:
	var view := _jukebox()
	view.set_playing(0, true, true)
	var off: Array[int] = [1]
	view.set_disabled(off)
	assert_false(view.is_on(1))
	assert_true(view.is_on(2))
	assert_false(view.is_on(5), "ohne Song nie an")
	assert_eq(view.card_name(1), "Second Song")
	assert_eq(view.card_name(6), "")
	assert_eq(view.plaque_text(), "NEON LOUNGE\n2 VON 3 SONGS AN")
	view.set_hovered(1)
	assert_eq(view.plaque_text(), "SECOND SONG\nAUS · KLICK SCHALTET AN")

func test_pick_finds_lights_and_cards_from_above() -> void:
	var view := _jukebox()
	var card := view.get_node("Modell").find_child("Wahl1", true, false) as Node3D
	assert_eq(view.pick(card.global_position + Vector3(0, 20, 0), Vector3.DOWN),
		Vector2i(JukeboxView.KIND_CARD, 1))
	var key := view.key_global_position(2)
	assert_eq(view.pick(key + Vector3(0, 20, 0), Vector3.DOWN), Vector2i(JukeboxView.KIND_KEY, 2))
	var empty_card := view.get_node("Modell").find_child("Wahl9", true, false) as Node3D
	assert_eq(view.pick(empty_card.global_position + Vector3(0, 20, 0), Vector3.DOWN).x,
		JukeboxView.KIND_NONE, "Karte ohne Song ist taub")

func test_table_wall_leaves_the_corner_to_the_jukebox() -> void:
	var inner := TableBodyView.inner_rect()
	var r := TableBodyView.RADIUS
	var mid := Vector2(inner.end.x - r, inner.end.y - r) + Vector2(1, 1).normalized() * r
	assert_true(TableBodyView.in_jukebox_corner(mid))
	assert_false(TableBodyView.in_jukebox_corner(Vector2(inner.end.x, inner.end.y - r - 1.0)))
	assert_false(TableBodyView.in_jukebox_corner(Vector2(inner.position.x, inner.end.y)))

func test_records_and_cards_carry_the_song_cover() -> void:
	var names: Array[String] = ["Neon Lounge", "Unbekannt"]
	var view := JukeboxView.new()
	add_child_autofree(view)
	view.set_tracks(names)
	assert_not_null(JukeboxView.cover_of("Neon Lounge"), "Cover nach Titel")
	assert_eq(view.disc_cover(0), view.cover(0), "das Etikett trägt das Cover")
	assert_null(view.disc_cover(1), "ohne Cover die Songfarbe")
	var card := view.get_node("Modell").find_child("Wahl0", true, false) as Node3D
	assert_true((card.get_node("Cover") as MeshInstance3D).visible)
	var bare := view.get_node("Modell").find_child("Wahl1", true, false) as Node3D
	assert_false((bare.get_node("Cover") as MeshInstance3D).visible)
