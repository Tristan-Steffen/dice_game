class_name ComboRowView
extends Node3D
## Eine REIHE der Kombinationen als Gerät: links die Anzeige mit drei Zeilen (Name, Punkte, Mult),
## daneben die Steckplätze, in jeder Reihe ab derselben Kante. Je ZEILE liegen Gold der liegenden Kombination, Rampenlicht, AUS, Ansage und
## Klick, je PLATZ Zeiger, Einbau-Ruf und Blitz. Die Zahlen kommen allein aus ComboCellView.
## Lokal: x = Bild-rechts, z = Bild-unten, Ursprung = Mitte der Reihe auf dem Tisch.

const LINES := ComboRows.KEYS_PER_ROW
## Teilung der Plätze (Welt); die Anzeige endet dort, wo die Plätze beginnen.
const PITCH := 2.3
const RACK_PAD := 0.08
const END_PAD := 0.12
## Fuge zwischen zwei Reihen.
const ROW_GAP := 0.42
## Deckelhöhe der Anzeige und des flachen Trägers unter den Plätzen.
const TOP := 1.28
const RACK_TOP := 0.42
## So weit stehen die Kontakte links über das Gehäuse hinaus.
const PIN_OUT := 0.31

const LINE_MARGIN := 0.42
const EM_SHARE := 0.86
const TEXT_LEFT := 0.45
const TEXT_RIGHT := 0.4
## Spalten von rechts in Schriftgrößen: so breit ist die des Mults, so breit die der Punkte.
const MULT_COLUMN := 2.0
const POINTS_COLUMN := 2.4
const TEXT_GAP := 0.3
## Rechts in der Anzeige, vor den Plätzen: der Name der Reihe, darunter der Zuschlag des gewählten Moduls.
const TIER_ROOM := 2.05
const TIER_EM := 1.0
const TIER_WORD_EM := 0.56
const TIER_WORD_Z := -0.68
const TIER_COLOR := Color(0.9, 0.93, 1.0)

const NAME_COLOR := Color("#ff79c6")
const NAME_LIT := Color.WHITE
const POINTS_COLOR := Color("#00ffff")
const MULT_COLOR := Color("#ffd319")
const OFF_COLOR := Color(0.36, 0.36, 0.44)
const FONT_SIZE := 96

const BAND_COLOR := Color("#3f9bb5")
const BAND_ENERGY := 0.7
const HIGHLIGHT_COLOR := Color(1.0, 0.81, 0.07)
const HIGHLIGHT_BAND_ENERGY := 1.2
## Der Zeilengrund bleibt Textgrund: ein dunkles Gold.
const HIGHLIGHT_GROUND := 0.34
const THROTTLE_COLOR := Color("#ff5555")
const THROTTLE_GROUND := 0.1
const SPOTLIGHT_SPEED := 2.4
const SPOTLIGHT_BASE := 0.1
const SPOTLIGHT_SWING := 0.32

const EPOXY_ALBEDO := Color(0.28, 0.26, 0.35)
const EPOXY_ROUGHNESS := 0.72
const EPOXY_EMISSION := 0.11
const PIN_ALBEDO := Color(0.86, 0.88, 0.94)
const SCREEN_GLASS := Color(0.04, 0.045, 0.075)

## Pick-Körper: je Zeile einer (slot -1) und je Platz einer - EIN Treffer-Pfad für alles.
const PICK_LAYER := 128
const RIM_WIDTH := 0.07
const HOVER_COLOR := Color(1.0, 0.81, 0.07)
const HOVER_ENERGY := 1.6
## Der EINBAU: freie Plätze atmen kühl weiß, tauschbare belegte schwächer; Grün gehört dem Zwilling.
const BECKON_COLOR := Color(0.72, 0.86, 1.0)
const BECKON_BASE := 0.7
const BECKON_SWING := 0.6
const BECKON_SPEED := 4.0
const SWAP_SHARE := 0.45
## Der ZWILLING des gehaltenen Moduls: ein breiter grüner Rand, unter dem Zeiger heller.
const TWIN_COLOR := Color(0.16, 1.0, 0.3)
const TWIN_WIDTH := 0.13
const TWIN_ENERGY := 1.25
const TWIN_SWING := 0.3
const TWIN_HOVER_ENERGY := 2.2
const PLUG_RISE := 0.4   # Steckhub, in Modul-Kanten
const PLUG_TIME := 0.22

## Die ANSAGE: ein Leuchtrahmen um die Zeile, links daran ein Schild auf dem freien Brett (oben das
## Wort, darunter der Faktor). Stehen zwei in einer Reihe, schrumpfen sie auf die Zeilenhöhe.
const CALL_RIM := 0.07
const CALL_PLATE := Vector2(2.3, 1.5)
const CALL_WORD_EM := 0.5
const CALL_FACTOR_EM := 0.76
const CALL_PAD := 0.14

## Der ZUWACHS eines feuernden Moduls: die Zahl steht erst über seinem Fenster, dann steigt sie und vergeht.
const GAIN_EM := 1.05
const GAIN_WIDTH := 2.5
const GAIN_LIFT := 0.35
const GAIN_LANE := 0.95
const GAIN_RISE := 0.7
const GAIN_TIME := 0.7
const GAIN_OUTLINE := 26
const GAIN_GROUND := 0.88
const GAIN_GROUND_WIDTH := 1.9

## Was die liegende Grube für eine Kombination bedeutet. Die Anzeige zeigt es nicht; die gewählte
## leuchtet über ihre Hervorhebung.
enum Option { OFF, POSSIBLE, BEST }

var row := 0
var _length := 0.0
var _tier_word: Label3D
var _tier_bonus: Label3D
var _depth := 0.0
var _keys: Array[String] = []
## Je Zeile {name, points, mult, state, ground, glow, spot, throttled, option, score, values, call…}.
var _lines: Array[Dictionary] = []
## Je Platz {part, body, stand_in, away, twin, blank, holder, rim, rim_node, pick, flash, gains}.
var _sockets: Array[Dictionary] = []
var _signature := ""
var _part_context: Dictionary = {}
var _band: StandardMaterial3D
var _spot_phase := 0.0
var _hover_slot := -1
var _lifted_slot := -1
var _beckon_free := false
var _beckon_occupied := false
var _beckon_phase := 0.0

static var _shared := {}

# --- Maße (auch für TableScreen, das hier Zellen und Adern anlegt) ---------------------------------

## z der Zeile line in einer Reihe der Tiefe depth.
static func line_z(line: int, depth: float) -> float:
	return (float(line) - float(LINES - 1) * 0.5) * line_pitch(depth) - 0.02

static func line_pitch(depth: float) -> float:
	return (depth - LINE_MARGIN) / float(LINES)

## x der Naht zwischen Anzeige und Plätzen in einer Reihe der Länge length.
static func seam_of(length: float) -> float:
	return length * 0.5 - END_PAD - PITCH * float(ComboRows.SLOTS_PER_ROW)

func setup(p_row: int, length: float, depth: float) -> void:
	row = p_row
	_length = length
	_depth = depth
	_keys = ComboRows.keys_of(row)
	_build_case()
	for line in _keys.size():
		_build_line(line)
	_build_tier()
	for slot in ComboRows.slots_of(row):
		_build_slot(slot)
	_apply_lines()
	_apply_slots()
	_sync_process()

func seam_x() -> float:
	return seam_of(_length)

func slot_center(slot: int) -> Vector3:
	return Vector3(seam_x() + RACK_PAD + PITCH * (float(slot) + 0.5), 0.0, 0.0)

# --- Gehäuse ------------------------------------------------------------------------------------

func _build_case() -> void:
	var seam := seam_x()
	var left := -_length * 0.5
	var end := _length * 0.5
	var mid := (seam + left) * 0.5
	_put("Anzeige", ComboPartBody.slab_mesh(Vector3(seam - left, TOP, _depth), 0.22, 0.1), Vector3(mid, 0, 0), _epoxy())
	_put("Traeger", ComboPartBody.slab_mesh(Vector3(end - seam + 0.3, RACK_TOP, _depth), 0.18, 0.06),
		Vector3((end + seam - 0.3) * 0.5, 0, 0), _epoxy())
	_put("Glas", _box(Vector3(seam - left - 0.4, 0.03, _depth - 0.36)), Vector3(mid, TOP + 0.02, 0), _glass())
	_band = StandardMaterial3D.new()
	_band.emission_enabled = true
	_put("Lichtleiste", _box(Vector3(_length - 0.5, 0.12, 0.1)), Vector3(0, 0.3, _depth * 0.5 + 0.03), _band)
	for line in LINES:
		_put("Kontakt%d" % line, _box(Vector3(0.34, 0.14, 0.26)),
			Vector3(left - PIN_OUT + 0.17, 0.45, line_z(line, _depth)), _metal())

func _put(part_name: String, mesh: Mesh, at: Vector3, material: Material, host: Node3D = self) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = part_name
	node.mesh = mesh
	node.position = at
	node.material_override = material
	host.add_child(node)
	return node

static func _box(size: Vector3) -> BoxMesh:
	var mesh := BoxMesh.new()
	mesh.size = size
	return mesh

static func _epoxy() -> StandardMaterial3D:
	if not _shared.has("epoxy"):
		var material := StandardMaterial3D.new()
		material.albedo_color = EPOXY_ALBEDO
		material.roughness = EPOXY_ROUGHNESS
		material.roughness_texture = _grain()
		material.uv1_triplanar = true
		material.uv1_scale = Vector3.ONE / 0.55
		material.emission_enabled = true
		material.emission = EPOXY_ALBEDO
		material.emission_energy_multiplier = EPOXY_EMISSION
		_shared["epoxy"] = material
	return _shared["epoxy"]

static func _grain() -> NoiseTexture2D:
	var noise := FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = 0.055
	var texture := NoiseTexture2D.new()
	texture.noise = noise
	texture.width = 256
	texture.height = 256
	texture.seamless = true
	return texture

static func _metal() -> StandardMaterial3D:
	if not _shared.has("metal"):
		var material := StandardMaterial3D.new()
		material.albedo_color = PIN_ALBEDO
		material.metallic = 0.45
		material.roughness = 0.4
		material.emission_enabled = true
		material.emission = PIN_ALBEDO
		material.emission_energy_multiplier = 0.22
		_shared["metal"] = material
	return _shared["metal"]

static func _glass() -> StandardMaterial3D:
	if not _shared.has("glass"):
		var material := StandardMaterial3D.new()
		material.albedo_color = SCREEN_GLASS
		material.roughness = 0.15
		material.metallic_specular = 0.0
		material.emission_enabled = true
		material.emission = BAND_COLOR
		material.emission_energy_multiplier = 0.08
		_shared["glass"] = material
	return _shared["glass"]

static func _vent() -> StandardMaterial3D:
	if not _shared.has("vent"):
		var material := StandardMaterial3D.new()
		material.albedo_color = Color(0.012, 0.014, 0.024)
		material.roughness = 0.9
		_shared["vent"] = material
	return _shared["vent"]

func _build_tier() -> void:
	var mid := seam_x() - TEXT_RIGHT * 0.5 - TIER_ROOM * 0.5
	_tier_word = _label(self, "ReihenWort")
	_tier_word.text = ComboRows.title_of(row).to_upper()
	_tier_word.modulate = TIER_COLOR
	_tier_word.pixel_size = TIER_WORD_EM / float(FONT_SIZE)
	_tier_bonus = _label(self, "ReihenZuschlag")
	_tier_bonus.pixel_size = TIER_EM / float(FONT_SIZE)
	_tier_bonus.position = Vector3(mid, TOP + 0.06, 0.28)
	_tier_word.position = Vector3(mid, TOP + 0.06, 0.0)
	var seam := StandardMaterial3D.new()
	seam.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	seam.albedo_color = BAND_COLOR * 0.5
	_put("ReihenNaht", _box(Vector3(0.04, 0.02, _depth - 0.8)), Vector3(mid - TIER_ROOM * 0.5, TOP + 0.045, 0.0), seam)

## Der Zuschlag, den das gewählte Modul in dieser Reihe bekäme (null oder ohne Zuschlag = nur der Name).
func show_bonus(part: ComboPart) -> void:
	var on := part != null and ComboPart.ROW_BONUS.has(part.id)
	_tier_bonus.text = "+" + ComboPart.number(part.bonus_at(ComboRows.tier_of(row))) if on else ""
	_tier_bonus.modulate = part.tint() if on else TIER_COLOR
	_tier_word.position.z = TIER_WORD_Z if on else 0.0

func bonus_text() -> String:
	return _tier_bonus.text

# --- Die ZEILEN ---------------------------------------------------------------------------------

func _build_line(line: int) -> void:
	var left := -_length * 0.5
	var seam := seam_x()
	var z := line_z(line, _depth)
	var ground := StandardMaterial3D.new()
	ground.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var plate := _put("Grund%d" % line, _box(Vector3(seam - left - 0.5, 0.02, line_pitch(_depth) * 0.96)),
		Vector3((seam + left) * 0.5, TOP + 0.035, z), ground)
	var entry := {"ground": ground, "plate": plate, "glow": 0.0, "spot": false, "throttled": false,
		"option": Option.OFF, "score": 0.0, "points_value": "0", "mult_value": "×1", "call": ""}
	for part_name in ["name", "points", "mult", "state"]:
		entry[part_name] = _label(self, "%s%d" % [String(part_name).capitalize(), line])
	(entry["state"] as Label3D).modulate = THROTTLE_COLOR
	_lines.append(entry)
	_layout_line(line)
	# Die äußeren Zeilen nehmen den Rand der Anzeige mit.
	var reach := _depth / float(LINES)
	_pick({"combo_row": row, "socket_slot": -1, "combo_key": _keys[line]},
		Vector3(seam - left, TOP, reach), Vector3((seam + left) * 0.5, TOP * 0.5, (float(line) - 1.0) * reach), self)

func _label(host: Node3D, label_name: String) -> Label3D:
	var label := Label3D.new()
	label.name = label_name
	label.font_size = FONT_SIZE
	label.outline_size = 8
	label.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	label.rotation.x = -PI * 0.5
	host.add_child(label)
	return label

func line_of(key: String) -> int:
	return _keys.find(key)

## Übernimmt Name und Wertung der 2D-Zelle - die bleibt die einzige Quelle.
func sync_cell(key: String, cell: ComboCellView) -> void:
	var line := line_of(key)
	if line < 0:
		return
	var entry := _lines[line]
	var title: Label3D = entry["name"]
	if title.text == cell.combo_name and entry["points_value"] == cell.points_text() and entry["mult_value"] == cell.mult_text():
		return
	title.text = cell.combo_name
	entry["points_value"] = cell.points_text()
	entry["mult_value"] = cell.mult_text()
	_layout_line(line)

## Feste Spalten: rechtsbündig Mult und Punkte (gedrosselt AUS), links der Name. Was nicht paßt, schrumpft.
func _layout_line(line: int) -> void:
	var entry := _lines[line]
	var em := line_pitch(_depth) * EM_SHARE
	var z := line_z(line, _depth)
	var left := -_length * 0.5 + TEXT_LEFT
	var right := seam_x() - TEXT_RIGHT - TIER_ROOM
	var off: bool = entry["throttled"]
	(entry["points"] as Label3D).text = "" if off else String(entry["points_value"])
	(entry["mult"] as Label3D).text = "" if off else String(entry["mult_value"])
	(entry["state"] as Label3D).text = "AUS" if off else ""
	_seat_text(entry["mult"], em, right, 1.0, z, em * (MULT_COLUMN - 0.15))
	var points_w := _seat_text(entry["points"], em, right - em * MULT_COLUMN, 1.0, z, em * POINTS_COLUMN)
	var state_w := _seat_text(entry["state"], em, right, 1.0, z, em * POINTS_COLUMN)
	var room := right - left - TEXT_GAP - (state_w if off else em * MULT_COLUMN + points_w)
	_seat_text(entry["name"], em, left, -1.0, z, room)

## Setzt eine Zeile an ihre Kante (side 1 = endet dort, -1 = beginnt dort); liefert ihre Breite.
func _seat_text(label: Label3D, em: float, edge: float, side: float, z: float, room: float) -> float:
	var width := 0.0
	if label.text != "":
		width = _text_width(label.text, em)
	var shrink := minf(1.0, room / width) if width > 0.0 else 1.0
	label.pixel_size = em * shrink / float(FONT_SIZE)
	label.position = Vector3(edge - side * width * shrink * 0.5, TOP + 0.06, z)
	return width * shrink

func _entry(key: String) -> Dictionary:
	var line := line_of(key)
	return _lines[line] if line >= 0 else {}

## Hervorhebung einer Kombination (scene_root tweent den Wert); über 1 blitzt sie.
func set_glow(key: String, value: float) -> void:
	var entry := _entry(key)
	if entry.is_empty():
		return
	entry["glow"] = value
	_apply_lines()

func glow(key: String) -> float:
	return float(_entry(key).get("glow", 0.0))

## Drossel: diese Kombination wertet die Runde nicht. Die Module der Reihe wirken weiter,
## solange noch eine Zeile lebt.
func set_throttled(key: String, on: bool) -> void:
	var entry := _entry(key)
	if entry.is_empty() or entry["throttled"] == on:
		return
	entry["throttled"] = on
	_layout_line(line_of(key))
	_apply_lines()
	_dim_slots()

func throttled(key: String) -> bool:
	return bool(_entry(key).get("throttled", false))

func _all_throttled() -> bool:
	return _lines.all(func(entry: Dictionary) -> bool: return entry["throttled"])

## Zustand der liegenden Grube für eine Kombination (still in der Anzeige).
func set_option(key: String, state: Option, score := 0.0) -> void:
	var entry := _entry(key)
	if not entry.is_empty():
		entry["option"] = state
		entry["score"] = score

func option(key: String) -> Option:
	return _entry(key).get("option", Option.OFF)

func option_score(key: String) -> float:
	return float(_entry(key).get("score", 0.0))

## Rampenlicht: die Zeile atmet golden.
func set_spotlight(key: String, on: bool) -> void:
	var entry := _entry(key)
	if entry.is_empty() or entry["spot"] == on:
		return
	entry["spot"] = on
	if on:
		_spot_phase = 0.0
	_sync_process()
	_apply_lines()

func spotlit(key: String) -> bool:
	return bool(_entry(key).get("spot", false))

## Licht angekommen: kurzes Aufglühen, dann zurück in die Ruhe der Zeile.
func play_arrival_flash(key: String) -> void:
	var rest := clampf(glow(key), 0.0, 1.0)
	create_tween().tween_method(func(value: float) -> void: set_glow(key, value), 1.8, rest, 1.2)

func _apply_lines() -> void:
	var lit := 0.0
	for entry in _lines:
		var glow_value: float = entry["glow"]
		var color := HIGHLIGHT_COLOR
		var share := HIGHLIGHT_GROUND * glow_value
		if entry["spot"]:
			share = maxf(share, SPOTLIGHT_BASE + SPOTLIGHT_SWING * (0.5 + 0.5 * sin(_spot_phase)))
		if entry["throttled"]:
			color = THROTTLE_COLOR
			share = THROTTLE_GROUND
		(entry["plate"] as Node3D).visible = share > 0.004
		(entry["ground"] as StandardMaterial3D).albedo_color = Color(color.r * share, color.g * share, color.b * share)
		var rest := MULT_COLOR if entry["spot"] else NAME_COLOR
		(entry["name"] as Label3D).modulate = OFF_COLOR if entry["throttled"] \
			else rest.lerp(NAME_LIT, clampf(glow_value, 0.0, 1.0))
		(entry["points"] as Label3D).modulate = POINTS_COLOR
		(entry["mult"] as Label3D).modulate = MULT_COLOR
		if not entry["throttled"]:
			lit = maxf(lit, glow_value)
	var band := THROTTLE_COLOR if _all_throttled() else BAND_COLOR.lerp(HIGHLIGHT_COLOR, clampf(lit, 0.0, 1.0))
	_band.albedo_color = band
	_band.emission = band
	_band.emission_energy_multiplier = lerpf(BAND_ENERGY, HIGHLIGHT_BAND_ENERGY, lit)

func band_color() -> Color:
	return _band.emission

func _process(delta: float) -> void:
	if _lines.any(func(entry: Dictionary) -> bool: return entry["spot"]):
		_spot_phase += delta * SPOTLIGHT_SPEED
		_apply_lines()
	if _slots_breathe():
		_beckon_phase += delta * BECKON_SPEED
		_apply_slots()

func _slots_breathe() -> bool:
	return _beckon_free or _beckon_occupied \
		or _sockets.any(func(entry: Dictionary) -> bool: return entry["twin"])

func _sync_process() -> void:
	set_process(_slots_breathe()
		or _lines.any(func(entry: Dictionary) -> bool: return entry["spot"]))

# --- Die ANSAGE -------------------------------------------------------------------------------

## Wort und Faktor („ANSAGE ×3“) an der Zeile; "" nimmt beides ab.
func set_call(key: String, text: String, color: Color) -> void:
	var entry := _entry(key)
	if entry.is_empty() or (entry["call"] == text and (text == "" or entry["call_color"] == color)):
		return
	entry["call"] = text
	entry["call_color"] = color
	if text == "":
		if entry.has("call_root"):
			(entry["call_root"] as Node3D).visible = false
		_seat_calls()
		return
	if not entry.has("call_root"):
		_build_call(line_of(key), entry)
	(entry["call_root"] as Node3D).visible = true
	(entry["call_rim"] as StandardMaterial3D).albedo_color = color
	var rows := call_lines(text)
	var room := CALL_PLATE.x - CALL_PAD * 2.0
	for i in 2:
		var label: Label3D = entry["call_labels"][i]
		label.text = rows[i]
		label.modulate = color
		var em := CALL_FACTOR_EM if i == 1 and rows[1].begins_with("×") else CALL_WORD_EM
		label.pixel_size = em * minf(1.0, room / maxf(_text_width(label.text, em), 0.01)) / float(FONT_SIZE)
	_seat_calls()

static func _text_width(text: String, em: float) -> float:
	return ThemeDB.fallback_font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x * em / float(FONT_SIZE)

## „ANSAGE ×3“ steht in zwei Zeilen; zwei Ansagen auf einer Kombination je eine.
static func call_lines(text: String) -> PackedStringArray:
	var parts := text.split(" · ")
	if parts.size() > 1:
		return PackedStringArray([parts[0], parts[1]])
	var cut := text.rfind(" ")
	return PackedStringArray([text.substr(0, cut), text.substr(cut + 1)]) if cut > 0 else PackedStringArray([text, ""])

func _seat_calls() -> void:
	var standing := _lines.filter(func(entry: Dictionary) -> bool: return entry["call"] != "")
	var share := 1.0 if standing.size() < 2 else line_pitch(_depth) * 0.96 / CALL_PLATE.y
	for entry in standing:
		(entry["call_plate"] as Node3D).scale = Vector3(share, 1.0, share)

func call_text(key: String) -> String:
	return String(_entry(key).get("call", ""))

func _build_call(line: int, entry: Dictionary) -> void:
	var root := Node3D.new()
	root.name = "Ansage%d" % line
	add_child(root)
	entry["call_root"] = root
	var rim := StandardMaterial3D.new()
	rim.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rim.cull_mode = BaseMaterial3D.CULL_DISABLED
	entry["call_rim"] = rim
	var left := -_length * 0.5
	var seam := seam_x()
	var z := line_z(line, _depth)
	var profile := [Vector2(0.0, 0.0), Vector2(0.0, 0.08), Vector2(CALL_RIM, 0.08), Vector2(CALL_RIM, 0.0)]
	_put("Rahmen", ChipFrameView.ring_mesh(Vector2(seam - left - 0.3, line_pitch(_depth)) * 0.5, 0.12, profile),
		Vector3((seam + left) * 0.5, TOP + 0.035, z), rim, root)
	# Das Schild hängt mit seiner rechten Kante am Rahmen: von dort schrumpft es.
	var plate := Node3D.new()
	plate.name = "Anhang"
	plate.position = Vector3(left + 0.15, 0.0, z)
	root.add_child(plate)
	entry["call_plate"] = plate
	var at := Vector3(-CALL_PLATE.x * 0.5, 0.0, 0.0)
	_put("Schild", ComboPartBody.slab_mesh(Vector3(CALL_PLATE.x, TOP, CALL_PLATE.y), 0.12, 0.03), at, _vent(), plate)
	_put("Saum", ChipFrameView.ring_mesh(CALL_PLATE * 0.5, 0.12, profile), at + Vector3.UP * TOP, rim, plate)
	var labels: Array[Label3D] = []
	for i in 2:
		var label := _label(plate, ["Wort", "Faktor"][i])
		label.outline_size = 12
		label.position = at + Vector3(0.0, TOP + 0.1, [-0.36, 0.3][i])
		labels.append(label)
	entry["call_labels"] = labels

# --- Die PLÄTZE -------------------------------------------------------------------------------

func _build_slot(slot: int) -> void:
	var holder := Node3D.new()
	holder.name = "Platz%d" % slot
	holder.position = slot_center(slot)
	# Der Körper mißt in Bild-oben / Bild-rechts der Welt: eine Vierteldrehung gegen die Reihe.
	holder.rotation.y = PI * 0.5
	add_child(holder)
	var blank := ComboPartBody.new()
	blank.name = "LeererPlatz"
	holder.add_child(blank)
	blank.setup(null)
	var rim := StandardMaterial3D.new()
	rim.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	rim.cull_mode = BaseMaterial3D.CULL_DISABLED
	var hull := ComboPartBody.HULL
	var ring := _put("Rand", _rim_mesh(RIM_WIDTH), Vector3.ZERO, rim, holder)
	var pick := _pick({"combo_row": row, "socket_slot": slot, "combo_key": ""},
		Vector3(hull.y, hull.z, hull.x), Vector3.ZERO, holder)
	_sockets.append({"part": null, "body": null, "stand_in": null, "away": false, "twin": false,
		"blank": blank, "holder": holder, "rim": rim, "rim_node": ring, "rim_color": Color.BLACK,
		"pick": pick, "flash": 0.0, "gains": {}, "plug": null})
	_show_slot(slot)

static func _rim_mesh(width: float) -> Mesh:
	var key := "rand%s" % width
	if not _shared.has(key):
		var half := Vector2(ComboPartBody.HULL.y, ComboPartBody.HULL.x) * 0.5 + Vector2.ONE * (width + 0.02)
		_shared[key] = ChipFrameView.ring_mesh(half, 0.2, [Vector2(0.0, 0.0), Vector2(0.0, 0.06),
			Vector2(width, 0.06), Vector2(width, 0.0)])
	return _shared[key]

func _pick(meta: Dictionary, size: Vector3, at: Vector3, host: Node3D) -> CollisionShape3D:
	var body := StaticBody3D.new()
	body.name = "Griff"
	body.collision_layer = PICK_LAYER
	body.collision_mask = 0
	for key: String in meta:
		body.set_meta(key, meta[key])
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	shape.position = at
	body.add_child(shape)
	host.add_child(body)
	return shape

## Wer getroffen ist: {row, slot, key} - eine Zeile hat slot -1 und ihre Kombination, ein Platz keine ({} = nichts).
static func pick_of(collider: Object) -> Dictionary:
	if collider == null or not collider.has_meta("combo_row"):
		return {}
	return {"row": int(collider.get_meta("combo_row")), "slot": int(collider.get_meta("socket_slot")),
		"key": String(collider.get_meta("combo_key"))}

## Der EINE Schreiber der Belegung: je Platz ComboPart oder null. Gleiche
## Belegung baut nichts neu; ein Verschmelzen bringt ein neues Exemplar und damit einen neuen Körper.
func set_sockets(parts: Array) -> void:
	var signature := ""
	for slot in _sockets.size():
		var part: ComboPart = parts[slot] if slot < parts.size() else null
		signature += "%d;" % (part.get_instance_id() if part != null else 0)
	if signature == _signature:
		return
	_signature = signature
	for slot in _sockets.size():
		_seat_part(slot, parts[slot] if slot < parts.size() else null)
	_apply_slots()
	_apply_part_states()

func _seat_part(slot: int, part: ComboPart) -> void:
	var entry := _sockets[slot]
	var old: ComboPartBody = entry["body"]
	if old != null and old.part != part:
		old.get_parent().remove_child(old)
		old.queue_free()
		entry["body"] = null
	if part != null and entry["body"] == null:
		entry["body"] = _spawn_module(slot, part)
	entry["part"] = part
	_show_slot(slot)

func _spawn_module(slot: int, part: ComboPart) -> ComboPartBody:
	var body := ComboPartBody.new()
	body.name = "Modul"
	(_sockets[slot]["holder"] as Node3D).add_child(body)
	body.setup(part)
	body.show_tier(ComboRows.tier_of(row))
	body.set_resting(true)
	body.set_dimmed(_all_throttled())
	return body

## Was der Lauf den Modulen dieser Reihe meldet: {first_hand, copy} (scene_root).
func set_part_context(context: Dictionary) -> void:
	_part_context = context
	_apply_part_states()

func _apply_part_states() -> void:
	var parts: Array = []
	for entry in _sockets:
		parts.append(entry["part"])
	var state := _part_context.duplicate()
	state["row_parts"] = ComboPartEffects.part_count(parts)
	state["tier"] = ComboRows.tier_of(row)
	for entry in _sockets:
		if entry["body"] != null:
			(entry["body"] as ComboPartBody).set_state(state)

func _has_slot(slot: int) -> bool:
	return slot >= 0 and slot < _sockets.size()

func socket_count() -> int:
	return _sockets.size()

func socket_part(slot: int) -> ComboPart:
	return _sockets[slot]["part"] if _has_slot(slot) else null

## Weltpunkt eines Platzes auf dem Tisch (Ziel von Hand, Licht und Hinweis).
func slot_world(slot: int) -> Vector3:
	return to_global(slot_center(slot)) if _has_slot(slot) else global_position

## Das Modul eines Platzes (null = leer).
func slot_body(slot: int) -> ComboPartBody:
	return _sockets[slot]["body"] if _has_slot(slot) else null

func _dim_slots() -> void:
	for entry in _sockets:
		if entry["body"] != null:
			(entry["body"] as ComboPartBody).set_dimmed(_all_throttled())

## Was auf einem Platz steht: das Modul (beim Verschmelzen noch das alte), sonst - auch gehoben oder
## noch unterwegs - der leere Platz. Rand und Griff folgen seiner Höhe.
func _show_slot(slot: int) -> void:
	var entry := _sockets[slot]
	var stands: bool = slot != _lifted_slot and not entry["away"]
	var filled: bool = entry["stand_in"] != null or (entry["body"] != null and stands)
	if entry["body"] != null:
		(entry["body"] as Node3D).visible = stands and entry["stand_in"] == null
	(entry["blank"] as Node3D).visible = not filled
	(entry["rim_node"] as Node3D).position.y = (ComboPartBody.TOP - 0.1) if filled else ComboPartBody.BLANK_TOP
	var shape: CollisionShape3D = entry["pick"]
	var high := ComboPartBody.TOP if filled else ComboPartBody.BLANK_TOP
	(shape.shape as BoxShape3D).size.y = high
	shape.position.y = high * 0.5

## Der Zeiger liegt auf diesem Platz (-1 = keinem).
func set_socket_hover(slot: int) -> void:
	if slot == _hover_slot:
		return
	_hover_slot = slot
	_apply_slots()

## Der EINBAU ruft: freie Plätze atmen, tauschbare belegte schwächer mit.
func set_socket_beckon(free_on: bool, occupied_on: bool) -> void:
	if free_on == _beckon_free and occupied_on == _beckon_occupied:
		return
	_beckon_free = free_on
	_beckon_occupied = occupied_on
	_sync_process()
	_apply_slots()

func socket_beckons(slot: int) -> bool:
	if not _has_slot(slot):
		return false
	return _beckon_free if _sockets[slot]["part"] == null else _beckon_occupied

## Umstecken: das gezogene Teil ist in der Hand, sein Platz zeigt leer (-1 = keins).
func set_socket_lifted(slot: int) -> void:
	if slot == _lifted_slot:
		return
	_lifted_slot = slot
	for i in _sockets.size():
		_show_slot(i)
	_apply_slots()

func socket_lifted() -> int:
	return _lifted_slot

## Die ZWILLINGE des gehaltenen Moduls in dieser Reihe ([] = keine).
func set_socket_twins(slots: Array) -> void:
	var changed := false
	for slot in _sockets.size():
		var on := slots.has(slot)
		changed = changed or _sockets[slot]["twin"] != on
		_sockets[slot]["twin"] = on
	if changed:
		_sync_process()
		_apply_slots()

func socket_twin(slot: int) -> bool:
	return bool(_sockets[slot]["twin"]) if _has_slot(slot) else false

# --- Die ZEREMONIE eines Einbaus: die Belegung steht schon, gezeigt wird der Weg dorthin ---------

## Der Körper ist noch unterwegs: bis zur Ankunft zeigt sein Platz leer.
func set_slot_away(slot: int, on: bool) -> void:
	if _has_slot(slot):
		_sockets[slot]["away"] = on
		_show_slot(slot)
		_apply_slots()

func slot_away(slot: int) -> bool:
	return bool(_sockets[slot]["away"]) if _has_slot(slot) else false

## Verschmelzen: der alte Zwilling bleibt stehen, bis das andere Modul ankommt.
func hold_twin(slot: int, old: ComboPart) -> void:
	if not _has_slot(slot) or old == null:
		return
	_drop_stand_in(slot)
	_sockets[slot]["stand_in"] = _spawn_module(slot, old)
	_show_slot(slot)

func holds_twin(slot: int) -> bool:
	return _has_slot(slot) and _sockets[slot]["stand_in"] != null

func contract_twin(slot: int) -> void:
	if holds_twin(slot):
		(_sockets[slot]["stand_in"] as ComboPartBody).play_contract()
		_flash_rim(slot, 1.0)

## Der alte Zwilling weicht dem neuen Modul, dessen Stufe herauswächst.
func rise_twin(slot: int) -> void:
	_drop_stand_in(slot)
	_show_slot(slot)
	if slot_body(slot) != null:
		slot_body(slot).play_rise()
		_flash_rim(slot, 1.6)

func _drop_stand_in(slot: int) -> void:
	var old: ComboPartBody = _sockets[slot]["stand_in"]
	if old != null:
		old.get_parent().remove_child(old)
		old.queue_free()
	_sockets[slot]["stand_in"] = null

## Der harte Weg: jedes Modul steht fertig auf seinem Platz, keine Zahl schwebt.
func settle_hard() -> void:
	for slot in _sockets.size():
		var entry := _sockets[slot]
		_drop_stand_in(slot)
		entry["away"] = false
		if entry["plug"] != null and (entry["plug"] as Tween).is_valid():
			(entry["plug"] as Tween).kill()
		var body := slot_body(slot)
		if body != null:
			body.position = Vector3.ZERO
			body.settle_hard()
			body.release_state()
		for lane in entry["gains"]:
			_drop_gain(slot, lane)
		_show_slot(slot)
	_apply_slots()

## Der Einbau: das Teil steckt schon (Endzustand), sein Körper fährt nur von oben auf den Platz.
func play_plug(slot: int) -> void:
	var body := slot_body(slot)
	if body == null:
		return
	body.flash(1.0)
	body.position = Vector3.UP * ComboPartBody.SIDE * PLUG_RISE
	var tween := body.create_tween()
	tween.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(body, "position", Vector3.ZERO, PLUG_TIME)
	_sockets[slot]["plug"] = tween

## Ein Teil feuert in der Wertung: Modul und Rand blitzen; strength > 1 ist der Krit-Schlag.
func flash_socket(slot: int, strength := 1.0) -> void:
	if not _has_slot(slot):
		return
	var body := slot_body(slot)
	if body != null:
		body.flash(strength)
	_flash_rim(slot, strength)

func _flash_rim(slot: int, strength: float) -> void:
	create_tween().tween_method(func(value: float) -> void:
		_sockets[slot]["flash"] = value
		_apply_slots(),
		strength, 0.0, ComboPartBody.FLASH_TIME * maxf(strength, 1.0))

func socket_flash(slot: int) -> float:
	return float(_sockets[slot]["flash"]) if _has_slot(slot) else 0.0

## Der Zuwachs eines Moduls als Zahl an seinem Platz; eine neue löst die alte ab. lane 1 steht darüber.
func show_gain(slot: int, text: String, color: Color, lane := 0) -> void:
	if not _has_slot(slot):
		return
	_drop_gain(slot, lane)
	var at := slot_center(slot) + Vector3(0.0, ComboPartBody.HULL.z + GAIN_LIFT,
		ComboPartBody.WINDOW_Y - GAIN_LANE * float(lane))
	_sockets[slot]["gains"][lane] = _float_gain(text, color, at, GAIN_WIDTH)

func _float_gain(text: String, color: Color, at: Vector3, room: float) -> Label3D:
	var label := _label(self, "Zuwachs")
	var bolt := text.ends_with(ComboPartBody.BOLT)
	label.set_meta(&"text", text)
	text = text.trim_suffix(ComboPartBody.BOLT)
	label.text = text
	label.modulate = color
	label.outline_size = GAIN_OUTLINE
	label.no_depth_test = true
	label.render_priority = 4
	label.outline_render_priority = 3
	var em := GAIN_EM * minf(1.0, room / maxf(_text_width(text, GAIN_EM) + (GAIN_EM * 0.6 if bolt else 0.0), 0.01))
	label.pixel_size = em / float(FONT_SIZE)
	label.position = at
	# Der dunkle Grund: sonst stünde Zahl auf Zahl.
	var width := _text_width(text, em) + (em * 0.6 if bolt else 0.0)
	var ground := _gain_piece(label, QuadMesh.new(), Color(0.0, 0.0, 0.0, GAIN_GROUND), 2)
	(ground.mesh as QuadMesh).size = Vector2(maxf(width + 0.3, minf(room, GAIN_GROUND_WIDTH)), em * 1.05)
	var fading: Array[MeshInstance3D] = [ground]
	if bolt:
		# Als Körper: das Schriftzeichen käme als gelbes Emoji.
		var flash := _gain_piece(label, ComboPartBody._bolt_mesh(), color, 4)
		flash.rotation.x = PI * 0.5
		flash.scale = Vector3.ONE * em / ComboPartBody.VALUE_EM
		flash.position.x = width * 0.5 - em * 0.15
		label.offset.x = -em * 0.3 / label.pixel_size
		fading.append(flash)
	var tween := label.create_tween()
	tween.tween_property(label, "scale", Vector3.ONE, 0.16).from(Vector3.ONE * 0.6) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_interval(GAIN_TIME * 0.35)
	tween.tween_property(label, "position:z", at.z - GAIN_RISE, GAIN_TIME * 0.5) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.parallel().tween_property(label, "modulate:a", 0.0, GAIN_TIME * 0.5)
	tween.parallel().tween_property(label, "outline_modulate:a", 0.0, GAIN_TIME * 0.5)
	for piece in fading:
		tween.parallel().tween_property(piece.material_override, "albedo_color:a", 0.0, GAIN_TIME * 0.5)
	tween.tween_callback(label.queue_free)
	return label

func _gain_piece(label: Label3D, mesh: Mesh, color: Color, priority: int) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	paint.no_depth_test = true
	paint.render_priority = priority
	paint.albedo_color = color
	node.material_override = paint
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	label.add_child(node)
	return node

func _drop_gain(slot: int, lane: int) -> void:
	var old: Variant = _sockets[slot]["gains"].get(lane)
	if is_instance_valid(old):
		(old as Node).queue_free()
	_sockets[slot]["gains"][lane] = null

func gain_text(slot: int, lane := 0) -> String:
	var label: Variant = _sockets[slot]["gains"].get(lane) if _has_slot(slot) else null
	return String((label as Label3D).get_meta(&"text")) if is_instance_valid(label) else ""

## Die Zahlen einer Zeile springen auf: die Kombination zählt.
func pop_values(key: String) -> void:
	var entry := _entry(key)
	if entry.is_empty():
		return
	for part_name: String in ["points", "mult"]:
		var label: Label3D = entry[part_name]
		label.create_tween().tween_property(label, "scale", Vector3.ONE, 0.45).from(Vector3.ONE * 1.3) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

## Dauerhaftes Wachstum einer Zeile: die Zahl steigt aus ihrer Spalte.
func show_line_gain(key: String, text: String, color: Color, is_mult: bool) -> void:
	var entry := _entry(key)
	if entry.is_empty():
		return
	var label: Label3D = entry["mult" if is_mult else "points"]
	_float_gain(text, color, label.position + Vector3.UP * 0.3, 2.4)

## Farbe des Rands (schwarz = er ruht unsichtbar).
func rim_color(slot: int) -> Color:
	if not _has_slot(slot) or not (_sockets[slot]["rim_node"] as Node3D).visible:
		return Color.BLACK
	return _sockets[slot]["rim_color"]

## Der Rand je Platz: Zeiger, Einbau-Ruf, Wertungs-Blitz; in Ruhe ist er fort.
func _apply_slots() -> void:
	var pulse := 0.5 + 0.5 * sin(_beckon_phase)
	for slot in _sockets.size():
		var entry := _sockets[slot]
		var part: ComboPart = entry["part"]
		var color := BECKON_COLOR
		var energy := 0.0
		if socket_beckons(slot):
			energy = (BECKON_BASE + BECKON_SWING * pulse) * (SWAP_SHARE if part != null else 1.0)
		if entry["twin"]:
			color = TWIN_COLOR
			energy = TWIN_HOVER_ENERGY if slot == _hover_slot else TWIN_ENERGY + TWIN_SWING * pulse
		elif slot == _hover_slot:
			color = HOVER_COLOR
			energy = HOVER_ENERGY
		var flash: float = entry["flash"]
		if flash > 0.0:
			var tone := part.tint() if part != null else HOVER_COLOR
			color = color.lerp(tone, minf(flash, 1.0)) if energy > 0.0 else tone
			energy += HOVER_ENERGY * flash
		(entry["rim_node"] as MeshInstance3D).mesh = _rim_mesh(TWIN_WIDTH if entry["twin"] else RIM_WIDTH)
		entry["rim_color"] = color
		(entry["rim_node"] as Node3D).visible = energy > 0.01
		(entry["rim"] as StandardMaterial3D).albedo_color = Color(color.r * energy, color.g * energy, color.b * energy)
