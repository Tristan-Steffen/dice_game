extends GutTest
## Tests der Musik-Regie: die Phasen-Tabelle (MusicDirector.MIX) und die Takt-
## Konstanten, die jede Blende benutzt. Die Player selbst bleiben hier außen vor -
## sie fassen den AudioServer an, das gehört nicht in einen Unit-Test.

const MOODS := [MusicDirector.Mood.TITLE, MusicDirector.Mood.HUB,
	MusicDirector.Mood.ROLL, MusicDirector.Mood.SCORE, MusicDirector.Mood.PAYOUT,
	MusicDirector.Mood.SHOP, MusicDirector.Mood.OVER]

func test_every_phase_names_every_layer() -> void:
	for mood: int in MOODS:
		var row: Dictionary = MusicDirector.MIX[mood]
		assert_eq(row.size(), MusicDirector.LAYERS.size(),
			"Phase %d nennt nicht genau die vier Schichten" % mood)
		for layer: StringName in MusicDirector.LAYERS:
			assert_true(row.has(layer), "Phase %d fehlt die Schicht %s" % [mood, layer])
			var gain := MusicDirector.gain_for(mood, layer)
			assert_between(gain, 0.0, 1.0, "Pegel von %s in Phase %d" % [layer, mood])

func test_every_phase_is_audible() -> void:
	for mood: int in MOODS:
		var loudest := 0.0
		for layer: StringName in MusicDirector.LAYERS:
			loudest = maxf(loudest, MusicDirector.gain_for(mood, layer))
		assert_gt(loudest, 0.0, "Phase %d wäre still" % mood)

func test_a_silent_layer_is_muted_not_quiet() -> void:
	# Pegel 0 muss auf den Stille-Wert fallen - linear_to_db(0) wäre -inf.
	assert_eq(MusicDirector.db_for(MusicDirector.Mood.TITLE, MusicDirector.DRUMS),
		MusicDirector.SILENT_DB)
	assert_gt(MusicDirector.db_for(MusicDirector.Mood.ROLL, MusicDirector.DRUMS),
		MusicDirector.SILENT_DB)

## Volle Lautstärke heißt genau der Grundpegel der Schicht, ohne Zuschlag.
func test_full_gain_is_the_layer_level() -> void:
	assert_almost_eq(MusicDirector.db_for(MusicDirector.Mood.ROLL, MusicDirector.DRUMS),
		float(MusicDirector.LAYER_DB[MusicDirector.DRUMS]), 0.0001)

## Die Drums sind der Einsatz: ruhige Phasen tragen keine.
func test_drums_mark_the_active_phases() -> void:
	for mood: int in [MusicDirector.Mood.TITLE, MusicDirector.Mood.HUB,
			MusicDirector.Mood.SHOP, MusicDirector.Mood.OVER]:
		assert_eq(MusicDirector.gain_for(mood, MusicDirector.DRUMS), 0.0,
			"Phase %d sollte ohne Schlagzeug stehen" % mood)
	for mood: int in [MusicDirector.Mood.ROLL, MusicDirector.Mood.SCORE,
			MusicDirector.Mood.PAYOUT]:
		assert_gt(MusicDirector.gain_for(mood, MusicDirector.DRUMS), 0.0,
			"Phase %d sollte Schlagzeug tragen" % mood)

## Die Schleife ist ein ganzzahliges Vielfaches des Takts - sonst liefe die
## Taktrechnung von _time_to_next_bar aus dem Ruder.
func test_the_loop_is_whole_bars() -> void:
	assert_almost_eq(MusicDirector.BAR_TIME, 2.0, 0.0001)
	assert_almost_eq(MusicDirector.LOOP_TIME,
		MusicDirector.BAR_TIME * MusicDirector.LOOP_BARS, 0.0001)
	assert_eq(MusicDirector.STEPS, MusicDirector.LOOP_BARS * 16)
	assert_almost_eq(MusicDirector.STEP_TIME * 16.0, MusicDirector.BAR_TIME, 0.0001)

## Jede Figur liegt innerhalb ihrer zwei Takte, sonst stampfte sie in den
## nächsten Durchlauf.
func test_the_figures_fit_their_two_bars() -> void:
	for note: Array in MusicDirector.BASS_A + MusicDirector.BASS_B:
		assert_between(int(note[0]), 0, 31, "Bass-Schritt außerhalb der zwei Takte")
	for stab: Array in MusicDirector.KEYS_A + MusicDirector.KEYS_B:
		assert_between(int(stab[0]), 0, 31, "Keys-Schritt außerhalb der zwei Takte")
	for step: int in MusicDirector.KICK_STEPS + MusicDirector.SNARE_STEPS \
			+ MusicDirector.GHOST_STEPS:
		assert_between(step, 0, 31, "Drum-Schritt außerhalb der zwei Takte")

## Der Song-Pegel je Phase: nie still, nie über dem Grundpegel.
func test_every_phase_keeps_the_track_audible() -> void:
	for mood: int in MOODS:
		assert_true(MusicDirector.TRACK_MIX.has(mood), "Phase %d fehlt im Song-Pegel" % mood)
		var db := MusicDirector.track_db_for(mood)
		assert_gt(db, MusicDirector.SILENT_DB)
		assert_lte(db, MusicDirector.TRACK_DB + 0.0001)

func test_the_track_folder_loads() -> void:
	for stream: AudioStream in MusicDirector._load_tracks():
		assert_gt(stream.get_length(), 30.0, "ein Song, kein Schnipsel")

func test_next_track_skips_switched_off_songs_left_to_right() -> void:
	var none: Array[int] = []
	var off: Array[int] = [1, 2]
	assert_eq(MusicDirector.next_track(0, 4, none), 1)
	assert_eq(MusicDirector.next_track(3, 4, none), 0, "im Kreis")
	assert_eq(MusicDirector.next_track(0, 4, off), 3, "abgeschaltete übersprungen")
	assert_eq(MusicDirector.next_track(3, 4, off), 0)
	var all_but_one: Array[int] = [0, 1, 3]
	assert_eq(MusicDirector.next_track(2, 4, all_but_one), 2, "der letzte an wiederholt sich")

## Mit Wechsler und nur einem Song an: er beginnt von vorn, statt auf eine Nadel zu warten, die nie kommt.
func test_the_only_song_on_loops_with_the_changer() -> void:
	var director := MusicDirector.new()
	add_child_autofree(director)
	if director.track_count() < 2:
		pending("braucht mindestens zwei Songs im Ordner")
		return
	director.deferred = true
	for i in director.track_count():
		if i != director.track_index():
			director.toggle_enabled(i)
	var only := director.track_index()
	director._play_next_track()
	assert_eq(director.track_index(), only)
	assert_false(director._cued, "wartet auf keine Nadel")
	assert_true(director.is_playing_track())

func test_jukebox_settings_survive_save_and_load() -> void:
	var path := "user://test_jukebox_settings.cfg"
	var settings := GameSettings.new()
	settings.jukebox_disabled = PackedStringArray(["02_b.mp3"])
	settings.save(path)
	var loaded := GameSettings.load_saved(path)
	assert_eq(loaded.jukebox_disabled, PackedStringArray(["02_b.mp3"]))
	DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
