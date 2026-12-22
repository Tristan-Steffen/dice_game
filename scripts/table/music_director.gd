class_name MusicDirector
extends Node
## Der Musik-Takt: EIN Thema in vier Schichten (Pad, Bass, Keys, Drums), die je
## Spielphase ein- und ausblenden - und zwar auf der nächsten TAKTGRENZE, nie
## mitten im Takt; ein Einsatz zwischen zwei Schlägen liest als Fehler.
## Platzhalter-Loops werden beim Start synthetisiert; liegt unter MUSIC_DIR eine
## Datei gleichen Namens (.ogg/.wav), ersetzt sie die Schicht.
##
## Echte Stems müssen GLEICH LANG sein: jede Schicht läuft als eigener Player
## (nur so ist ihr Pegel je Bild blendbar), und gleich lange Schleifen sind das,
## was sie über Stunden synchron hält.

const MUSIC_DIR := "res://assets/music/"
const MIX_RATE := 22050

const BPM := 120.0
const BEATS_PER_BAR := 4
const LOOP_BARS := 4
## Taktlänge in Sekunden - jede Blende wartet auf sie und dauert sie.
const BAR_TIME := BEATS_PER_BAR * 60.0 / BPM
const LOOP_TIME := BAR_TIME * LOOP_BARS
## Sechzehntel: das Raster, in dem die Platzhalter-Figuren notiert sind.
const STEP_TIME := BAR_TIME / 16.0
const STEPS := LOOP_BARS * 16

enum Mood { TITLE, HUB, ROLL, SCORE, PAYOUT, SHOP, OVER }

const PAD := &"pad"
const BASS := &"bass"
const KEYS := &"keys"
const DRUMS := &"drums"
const LAYERS: Array[StringName] = [PAD, BASS, KEYS, DRUMS]

## Grundpegel je Schicht; die Mischung unten skaliert nur noch linear darauf.
const LAYER_DB := {PAD: -15.0, BASS: -10.0, KEYS: -12.0, DRUMS: -9.0}
const SILENT_DB := -60.0
## Spitzen-Deckel der Platzhalter: überschreitet eine Schicht ihn, wird sie
## heruntergezogen statt abgeschnitten - ein Clamp knickte die Transiente ab.
const PEAK_CEILING := 0.9

## Die Phasen-Tabelle - die ganze Regie steht hier und nirgends sonst.
const MIX := {
	Mood.TITLE:  {PAD: 1.0, BASS: 0.0, KEYS: 0.45, DRUMS: 0.0},
	Mood.HUB:    {PAD: 0.7, BASS: 1.0, KEYS: 0.9,  DRUMS: 0.0},
	Mood.ROLL:   {PAD: 0.6, BASS: 1.0, KEYS: 0.9,  DRUMS: 1.0},
	Mood.SCORE:  {PAD: 0.6, BASS: 1.0, KEYS: 1.0,  DRUMS: 1.0},
	Mood.PAYOUT: {PAD: 0.8, BASS: 1.0, KEYS: 1.0,  DRUMS: 0.8},
	Mood.SHOP:   {PAD: 1.0, BASS: 0.8, KEYS: 0.7,  DRUMS: 0.0},
	Mood.OVER:   {PAD: 0.5, BASS: 0.0, KEYS: 0.0,  DRUMS: 0.0},
}

## Ganze Songs: liegt hier mindestens einer, spielt die Liste statt der Schichten.
const TRACK_DIR := "res://assets/music/tracks/"
const TRACK_DB := -12.0
const TRACK_FADE := 1.2
## Pegel des Songs je Phase - er läuft durch, nur Titel und Ende nehmen ihn zurück.
const TRACK_MIX := {
	Mood.TITLE: 0.7, Mood.HUB: 1.0, Mood.ROLL: 1.0, Mood.SCORE: 1.0,
	Mood.PAYOUT: 1.0, Mood.SHOP: 0.9, Mood.OVER: 0.4,
}

## Abgeschaltete Songs (die Lichter der Jukebox); die übrigen laufen der Reihe nach im Kreis.
var disabled: Array[int] = []
## Die Spielreihenfolge der Jukebox: order[p] ist der Song auf Platz p (Tauschen am Cover-Schirm).
var order: Array[int] = []

var _players := {}  # StringName -> AudioStreamPlayer
var _tracks: Array[AudioStream] = []
var _track_index := 0
var _track_player: AudioStreamPlayer
var _track_fade: Tween
## Ein Plattenwechsler spielt mit: ein neuer Song wartet auf die Nadel.
var deferred := false
var _cued := false
var _fades := {}    # StringName -> Tween
var _mood: Mood = Mood.TITLE

func _ready() -> void:
	var bus := GameSettings.BUS_MUSIC if AudioServer.get_bus_index(GameSettings.BUS_MUSIC) != -1 else &"Master"
	_tracks = _load_tracks()
	order = identity_order(_tracks.size())
	if not _tracks.is_empty():
		_track_player = AudioStreamPlayer.new()
		_track_player.name = "Track"
		_track_player.bus = bus
		_track_player.volume_db = track_db_for(_mood)
		_track_player.finished.connect(_play_next_track)
		add_child(_track_player)
		play_track(0)
		return
	var streams := {
		PAD: _load_or(PAD, _synth_pad),
		BASS: _load_or(BASS, _synth_bass),
		KEYS: _load_or(KEYS, _synth_keys),
		DRUMS: _load_or(DRUMS, _synth_drums),
	}
	for layer: StringName in LAYERS:
		var player := AudioStreamPlayer.new()
		player.name = String(layer).capitalize()
		player.stream = streams[layer]
		player.bus = bus
		player.volume_db = db_for(_mood, layer)
		add_child(player)
		_players[layer] = player
	# Alle im SELBEN Bild starten: derselbe Mix-Block, also derselbe Nullpunkt.
	for layer: StringName in LAYERS:
		_players[layer].play()

## Der Pegel einer Schicht in dieser Phase, linear 0..1.
static func gain_for(mood: Mood, layer: StringName) -> float:
	var row: Dictionary = MIX.get(mood, {})
	return float(row.get(layer, 0.0))

static func db_for(mood: Mood, layer: StringName) -> float:
	var gain := gain_for(mood, layer)
	if gain <= 0.001:
		return SILENT_DB
	return float(LAYER_DB[layer]) + linear_to_db(gain)

static func track_db_for(mood: Mood) -> float:
	return TRACK_DB + linear_to_db(maxf(float(TRACK_MIX.get(mood, 1.0)), 0.001))

func track_count() -> int:
	return _tracks.size()

func track_index() -> int:
	return _track_index

## Legt Song i auf (umlaufend). Mit Plattenwechsler (`deferred`) schweigt die Musik, bis die
## Nadel auf der neuen Platte liegt (`start_cued`).
func play_track(index: int) -> void:
	if _tracks.is_empty():
		return
	var next := posmod(index, _tracks.size())
	# Derselbe Song wieder: die Platte liegt schon, keine Nadel senkt sich, also gleich von vorn.
	var same := next == _track_index and _track_player.stream == _tracks[next] and not _cued
	_track_index = next
	_track_player.stream = _tracks[_track_index]
	if deferred and not same:
		_track_player.stop()
		_cued = true
		return
	_cued = false
	_track_player.play()

## Die Nadel liegt auf Song i: er klingt, sofern er der aufgelegte ist.
func start_cued(index: int) -> void:
	if not _cued or index != _track_index or _track_player == null:
		return
	_cued = false
	_track_player.play()

func _play_next_track() -> void:
	play_track(next_track(_track_index, _tracks.size(), disabled, order))

## Der nächste eingeschaltete Song nach current, in der Reihenfolge seq (leer = 0..count-1)
## von links nach rechts im Kreis; sind alle anderen aus, bleibt es bei current.
static func next_track(current: int, count: int, off: Array[int], seq: Array[int] = []) -> int:
	if count <= 0:
		return 0
	var line := seq if seq.size() == count else identity_order(count)
	var at := maxi(line.find(current), 0)
	for step in range(1, count + 1):
		var i := line[posmod(at + step, count)]
		if not off.has(i):
			return i
	return current

static func identity_order(count: int) -> Array[int]:
	var out: Array[int] = []
	for i in count:
		out.append(i)
	return out

## Tauscht die Plätze der Songs a und b in der Spielreihenfolge.
func swap_order(a: int, b: int) -> void:
	var pa := order.find(a)
	var pb := order.find(b)
	if pa < 0 or pb < 0 or pa == pb:
		return
	order[pa] = b
	order[pb] = a

## Die Spielreihenfolge als Dateinamen (so übersteht sie neue Songs im Ordner).
func order_files() -> PackedStringArray:
	var files := track_files()
	var out := PackedStringArray()
	for i in order:
		if i < files.size():
			out.append(files[i])
	return out

## Gespeicherte Reihenfolge zuerst, neue Songs hinten an.
func set_order_files(files: PackedStringArray) -> void:
	var all := track_files()
	var next: Array[int] = []
	for file_name in files:
		var i := all.find(file_name)
		if i >= 0 and i < _tracks.size() and not next.has(i):
			next.append(i)
	for i in _tracks.size():
		if not next.has(i):
			next.append(i)
	order = next

func is_enabled(index: int) -> bool:
	return not disabled.has(index)

## Schaltet Song i an oder aus. Der letzte eingeschaltete bleibt an; wird der laufende
## ausgeschaltet, kommt sofort der nächste.
func toggle_enabled(index: int) -> void:
	if index < 0 or index >= _tracks.size():
		return
	if disabled.has(index):
		disabled.erase(index)
		return
	if disabled.size() + 1 >= _tracks.size():
		return
	disabled.append(index)
	if index == _track_index:
		play_track(next_track(index, _tracks.size(), disabled, order))

## Spielt Song i sofort, sofern er eingeschaltet ist.
func jump_to(index: int) -> void:
	if index >= 0 and index < _tracks.size() and is_enabled(index):
		play_track(index)

## Die abgeschalteten Songs als Dateinamen (so übersteht die Wahl neue Songs im Ordner).
func disabled_files() -> PackedStringArray:
	var files := track_files()
	var out := PackedStringArray()
	for i in disabled:
		if i < files.size():
			out.append(files[i])
	return out

func set_disabled_files(files: PackedStringArray) -> void:
	var all := track_files()
	disabled.clear()
	for file_name in files:
		var i := all.find(file_name)
		if i >= 0 and i < _tracks.size() and not disabled.has(i) and disabled.size() + 1 < _tracks.size():
			disabled.append(i)
	if disabled.has(_track_index):
		play_track(next_track(_track_index, _tracks.size(), disabled, order))

func _fade_track(mood: Mood, time: float) -> void:
	if _track_fade != null and _track_fade.is_valid():
		_track_fade.kill()
	if time <= 0.0:
		_track_player.volume_db = track_db_for(mood)
		return
	_track_fade = create_tween()
	_track_fade.tween_property(_track_player, "volume_db", track_db_for(mood), time)

## Jede Audiodatei im Song-Ordner, nach Namen sortiert; MP3 ist hier erlaubt,
## ein ganzer Song läuft aus und der nächste beginnt.
static func _load_tracks() -> Array[AudioStream]:
	var found: Array[AudioStream] = []
	for file_name in track_files():
		var stream: AudioStream = load(TRACK_DIR + file_name)
		if stream != null:
			found.append(stream)
	return found

static func track_files() -> Array[String]:
	var out: Array[String] = []
	var names := Array(ResourceLoader.list_directory(TRACK_DIR))
	names.sort()
	for file_name: String in names:
		if file_name.get_extension().to_lower() in ["mp3", "ogg", "wav"]:
			out.append(file_name)
	return out

## Der Titel aus dem Dateinamen: „01_neon_lounge.mp3“ → „Neon Lounge“.
static func title_of(file_name: String) -> String:
	var words := Array(file_name.get_basename().split("_"))
	if not words.is_empty() and String(words[0]).is_valid_int():
		words.pop_front()
	return " ".join(words.map(func(w: String) -> String: return w.capitalize()))

func track_names() -> Array[String]:
	var out: Array[String] = []
	for file_name in track_files():
		out.append(title_of(file_name))
	return out.slice(0, _tracks.size())

## Wie weit der laufende Song ist (0..1); 0, solange keiner klingt.
func track_progress() -> float:
	if _track_player == null or not _track_player.playing or _track_player.stream == null:
		return 0.0
	var length := _track_player.stream.get_length()
	return clampf(_track_player.get_playback_position() / length, 0.0, 1.0) if length > 0.0 else 0.0

## Baß, Mitten und Höhen der klingenden Musik (0..1), jedes Band an seiner eigenen Spitze gemessen:
## so bewegen leise und laute Songs das Licht gleich stark.
const BANDS: Array[Vector2] = [Vector2(35, 140), Vector2(300, 2000), Vector2(4000, 12000)]
const BAND_FLOOR := 0.0004
const BAND_PEAK_FALL := 0.12
const BAND_ATTACK := 24.0
const BAND_RELEASE := 5.0
var _band_peak := Vector3.ONE * BAND_FLOOR
var _band_level := Vector3.ZERO
var _analyzer: AudioEffectSpectrumAnalyzerInstance

func music_levels(delta: float) -> Vector3:
	if _analyzer == null:
		var bus := AudioServer.get_bus_index(GameSettings.BUS_MUSIC)
		for i in (AudioServer.get_bus_effect_count(bus) if bus >= 0 else 0):
			if AudioServer.get_bus_effect(bus, i) is AudioEffectSpectrumAnalyzer:
				_analyzer = AudioServer.get_bus_effect_instance(bus, i) as AudioEffectSpectrumAnalyzerInstance
	if _analyzer == null:
		return Vector3.ZERO
	for i in BANDS.size():
		var loud := _analyzer.get_magnitude_for_frequency_range(BANDS[i].x, BANDS[i].y).length()
		_band_peak[i] = maxf(maxf(loud, BAND_FLOOR), _band_peak[i] * exp(-BAND_PEAK_FALL * delta))
		var goal := loud / _band_peak[i]
		var rate := BAND_ATTACK if goal > _band_level[i] else BAND_RELEASE
		_band_level[i] = lerpf(_band_level[i], goal, 1.0 - exp(-rate * delta))
	return _band_level

func is_playing_track() -> bool:
	return _track_player != null and _track_player.playing

## Die Phase wechselt: jede Schicht blendet über EINEN Takt - beginnend an der
## nächsten Taktgrenze. Idempotent, darf also je Bild gefragt werden.
func set_mood(mood: Mood) -> void:
	if mood == _mood:
		return
	if _track_player != null:
		_mood = mood
		_fade_track(mood, TRACK_FADE)
		return
	if _players.is_empty():
		return
	_mood = mood
	var delay := _time_to_next_bar()
	for layer: StringName in LAYERS:
		_kill_fade(layer)
		var tween := create_tween()
		tween.tween_property(_players[layer], "volume_db", db_for(mood, layer),
			BAR_TIME).set_delay(delay)
		_fades[layer] = tween

## Harter Weg (Laufwechsel): kein Warten, keine Blende.
func apply_hard(mood: Mood) -> void:
	_mood = mood
	if _track_player != null:
		_fade_track(mood, 0.0)
	for layer: StringName in LAYERS:
		_kill_fade(layer)
		if _players.has(layer):
			_players[layer].volume_db = db_for(mood, layer)

func mood() -> Mood:
	return _mood

## Wie lange bis zum nächsten Taktbeginn. Die Schleife ist ein ganzzahliges
## Vielfaches des Takts, also genügt die Position in ihr.
func _time_to_next_bar() -> float:
	var clock: AudioStreamPlayer = _players.get(LAYERS[0])
	if clock == null or not clock.playing:
		return 0.0
	var rest := BAR_TIME - fmod(clock.get_playback_position(), BAR_TIME)
	return 0.0 if rest >= BAR_TIME - 0.02 else rest

func _kill_fade(layer: StringName) -> void:
	var tween: Tween = _fades.get(layer)
	if tween != null and tween.is_valid():
		tween.kill()
	_fades.erase(layer)

## Eine echte Datei gewinnt immer; sie muß nur schleifen können.
func _load_or(file_name: StringName, synth: Callable) -> AudioStream:
	for ext in ["ogg", "wav"]:
		var path := "%s%s.%s" % [MUSIC_DIR, file_name, ext]
		if not ResourceLoader.exists(path):
			continue
		var stream: AudioStream = load(path)
		if stream == null:
			continue
		if stream is AudioStreamOggVorbis:
			stream.loop = true
		elif stream is AudioStreamWAV and stream.loop_mode == AudioStreamWAV.LOOP_DISABLED:
			stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
			stream.loop_end = stream.data.size() / (4 if stream.stereo else 2)
		return stream
	return synth.call()

#region Platzhalter-Synthese
# G-Moll-Pentatonik bei 120 BPM - dieselbe Tonart, in der ScoreAudio seine
# Punkt-Ticks spielt (dessen LADDER sitzt auf G), damit das Zählen in der
# Musik liegt statt daneben.

const ROOT_HZ := 98.0  # G2
## Gm7 als Pad-Lage und als Keys-Akkord (Halbtöne über dem Grundton).
const CHORD := [0, 3, 7, 10]

## Figuren je zwei Takte, als [Sechzehntel, Halbton, Länge]; A trägt die
## Takte 1-2, B die Wendung in 3-4.
const BASS_A := [[0, 0, 3], [3, 0, 1], [6, 3, 2], [10, 0, 2], [14, -2, 2],
	[16, 0, 3], [19, 0, 1], [22, 5, 2], [26, 3, 2], [30, 7, 1]]
const BASS_B := [[0, 0, 3], [3, 0, 1], [6, 3, 2], [10, 0, 2], [14, -2, 2],
	[16, 5, 3], [19, 5, 1], [22, 3, 2], [26, 0, 2], [30, 10, 2]]
## Akkord-Stiche auf den Gegenschlag, als [Sechzehntel, Halbton].
const KEYS_A := [[6, 0], [14, 0], [22, 0], [30, 0]]
const KEYS_B := [[6, 0], [14, 0], [20, 5], [30, 3]]
const KICK_STEPS := [0, 6, 10, 16, 22, 26]
const SNARE_STEPS := [4, 12, 20, 28]
## Geisternoten zwischen den Achteln - sie machen den Groove.
const GHOST_STEPS := [7, 15, 23, 31]

func _frame_count() -> int:
	return int(LOOP_TIME * MIX_RATE)

func _synth_pad() -> AudioStreamWAV:
	var n := _frame_count()
	var out := PackedFloat32Array()
	out.resize(n)
	# Jede Teilfrequenz traegt eine GANZE Zahl Schwingungen in die Schleife,
	# sonst knackt der Rundumschluss.
	var voices := PackedFloat32Array()
	for semi: int in CHORD:
		var hz := _quantize(ROOT_HZ * pow(2.0, semi / 12.0))
		voices.append(hz)
		voices.append(_quantize(hz + 0.25))
	var swell := TAU / LOOP_TIME
	for i in n:
		var t := float(i) / MIX_RATE
		var sum := 0.0
		for hz: float in voices:
			sum += sin(TAU * hz * t)
		var env := 0.55 + 0.45 * sin(swell * t)
		out[i] = sum / voices.size() * env * 0.8
	return _wav(out)

func _synth_bass() -> AudioStreamWAV:
	var out := _empty()
	for pass_index in 2:
		var figure: Array = BASS_A if pass_index == 0 else BASS_B
		for note: Array in figure:
			var step: int = pass_index * 32 + int(note[0])
			var hz := ROOT_HZ * pow(2.0, int(note[1]) / 12.0)
			_stamp(out, step, _bass_voice(hz, int(note[2]) * STEP_TIME))
	return _wav(out)

func _synth_keys() -> AudioStreamWAV:
	var out := _empty()
	for pass_index in 2:
		var figure: Array = KEYS_A if pass_index == 0 else KEYS_B
		for stab: Array in figure:
			var step: int = pass_index * 32 + int(stab[0])
			_stamp(out, step, _keys_voice(int(stab[1])))
	return _wav(out)

func _synth_drums() -> AudioStreamWAV:
	var out := _empty()
	var kick := _kick_voice()
	var snare := _snare_voice()
	var hat := _hat_voice(1.0)
	var hat_soft := _hat_voice(0.35)
	for pass_index in 2:
		var base: int = pass_index * 32
		for step: int in KICK_STEPS:
			_stamp(out, base + step, kick)
		for step: int in SNARE_STEPS:
			_stamp(out, base + step, snare)
		for step: int in GHOST_STEPS:
			_stamp(out, base + step, hat_soft)
	for step in range(0, STEPS, 2):
		_stamp(out, step, hat if step % 8 == 0 else hat_soft)
	return _wav(out)

## Bass: Sägezahn-Andeutung aus drei Teiltönen, kurzer Anschlag.
func _bass_voice(hz: float, length: float) -> PackedFloat32Array:
	var n := int((length + 0.12) * MIX_RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in n:
		var t := float(i) / MIX_RATE
		var env := clampf(t / 0.005, 0.0, 1.0) * exp(-t / (length * 0.6 + 0.05))
		out[i] = (sin(TAU * hz * t) + 0.5 * sin(TAU * hz * 2.0 * t)
			+ 0.22 * sin(TAU * hz * 3.0 * t)) * env * 0.5
	return out

## Keys: vierstimmiger Stich eine Oktave über dem Bass, kurz und perkussiv.
func _keys_voice(transpose: int) -> PackedFloat32Array:
	var n := int(0.34 * MIX_RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var hz := PackedFloat32Array()
	for semi: int in CHORD:
		hz.append(ROOT_HZ * 4.0 * pow(2.0, (semi + transpose) / 12.0))
	for i in n:
		var t := float(i) / MIX_RATE
		var env := clampf(t / 0.004, 0.0, 1.0) * exp(-t / 0.085)
		var sum := 0.0
		for f: float in hz:
			sum += sin(TAU * f * t)
		out[i] = sum / hz.size() * env * 0.75
	return out

func _kick_voice() -> PackedFloat32Array:
	var n := int(0.3 * MIX_RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var phase := 0.0
	for i in n:
		var t := float(i) / MIX_RATE
		var hz := 45.0 + 70.0 * exp(-t / 0.035)
		phase += TAU * hz / MIX_RATE
		var click := randf_range(-1.0, 1.0) * exp(-t / 0.003) * 0.25
		out[i] = (sin(phase) * exp(-t / 0.085) + click) * 0.8
	return out

func _snare_voice() -> PackedFloat32Array:
	var n := int(0.18 * MIX_RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	for i in n:
		var t := float(i) / MIX_RATE
		var noise := randf_range(-1.0, 1.0) * exp(-t / 0.05)
		var body := sin(TAU * 185.0 * t) * exp(-t / 0.032)
		out[i] = (noise * 0.7 + body * 0.45) * 0.5
	return out

## Hi-Hat: Rauschen, per Differenz hochpassgefiltert - das hebt die Energie
## nach oben, ohne eine echte Filterbank.
func _hat_voice(gain: float) -> PackedFloat32Array:
	var n := int(0.06 * MIX_RATE)
	var out := PackedFloat32Array()
	out.resize(n)
	var prev := 0.0
	for i in n:
		var t := float(i) / MIX_RATE
		var noise := randf_range(-1.0, 1.0)
		var high := noise - prev
		prev = noise
		out[i] = high * 0.5 * exp(-t / 0.011) * 0.4 * gain
	return out

func _empty() -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(_frame_count())
	return out

## Mischt eine Stimme auf das Sechzehntel - was hinten übersteht, läuft vorn
## wieder ein. Nur so schließt die Schleife ohne Knacken.
func _stamp(buffer: PackedFloat32Array, step: int, voice: PackedFloat32Array) -> void:
	var n := buffer.size()
	var start := int(step * STEP_TIME * MIX_RATE)
	for i in voice.size():
		var at := (start + i) % n
		buffer[at] = buffer[at] + voice[i]

## Auf ein Vielfaches der Schleifenfrequenz runden (ganze Schwingungen).
func _quantize(hz: float) -> float:
	return roundf(hz * LOOP_TIME) / LOOP_TIME

func _wav(samples: PackedFloat32Array) -> AudioStreamWAV:
	var n := samples.size()
	var peak := 0.0
	for i in n:
		peak = maxf(peak, absf(samples[i]))
	var gain := 1.0 if peak <= PEAK_CEILING else PEAK_CEILING / peak
	var data := PackedByteArray()
	data.resize(n * 2)
	for i in n:
		data.encode_s16(i * 2, int(clampf(samples[i] * gain, -1.0, 1.0) * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = MIX_RATE
	wav.stereo = false
	wav.data = data
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_begin = 0
	wav.loop_end = n
	return wav

#endregion
