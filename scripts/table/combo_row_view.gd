class_name ComboRowView
extends Node3D
## Eine EBENE der Kombinations-Pyramide: nebeneinander die PLATTEN, je Kombination eine, mit Name, Würfelbild, eigenen
## Punkten und eigenem Mult, rechts daran ihr EINER Steckplatz (Platz = Stelle von links). Das Licht schreibt allein
## ComboFallsView (set_light), die Zahlen kommen aus ComboCellView.
## Lokal: x = Bild-rechts, z = Bild-unten, Ursprung = Mitte der Ebene auf dem Tisch.

## Grundriß der Pyramide (Welt): je Ebene die Breite einer Platte und ihre Teilung, alle gleich tief.
const WIDE: Array[float] = [7.64, 7.64, 7.64, 7.64, 6.3]
const STEP: Array[float] = [0.0, 8.1, 8.9, 8.1, 6.66]
const DEEP := 3.14
## So hoch fällt das Licht von Ebene zu Ebene.
const FALL := 1.42
const SOCKET_WIDE := 2.24
const SIZE := Vector2(26.28, 5.0 * DEEP + 4.0 * FALL)
## Fast so hoch wie ein Modul: von der Grube aus schräg gesehen verdeckt es sonst den Namen daneben.
const TOP := 1.15
const SOCKET_TOP := 0.42
const CORNER := 0.24
const RIM := 0.12

const TEXT_PAD := 0.3
const NAME_EM := 0.92
const VALUE_EM := 0.98
const NAME_Z := -0.86
const PICTURE_Z := 0.02
const VALUE_Z := 0.9
const VALUE_GAP := 0.42
const TILE := 0.42
const TILE_GAP := 0.07
const GROUP_GAP := 0.2
const FONT_SIZE := 96
## Kurze Namen für die Platten; den vollen nennt die Auskunft.
const SHORT_NAMES := {
	DiceScoring.FOUR_KIND_AND_PAIR: "Vierer + Paar",
	DiceScoring.DOUBLE_THREE_KIND: "2 × Dreier",
	DiceScoring.THREE_PAIRS: "Drei Paare",
}

const NAME_COLOR := Color("#ff79c6")
const NAME_LIT := Color.WHITE
const POINTS_COLOR := Color("#00ffff")
const MULT_COLOR := Color("#ffd319")
const HIGHLIGHT_COLOR := Color(1.0, 0.81, 0.07)
const TEXT_OUTLINE := Color(0.0, 0.004, 0.012)

## Ab LIT ist eine Platte getroffen, bei 1 ist sie die Quelle, darüber blitzt sie.
const LIT := 0.6
const BODY_REST := Color(0.035, 0.042, 0.085)
const BODY_LIT := Color(0.27, 0.19, 0.012)
const BODY_SOURCE := Color(0.46, 0.33, 0.015)
const RIM_REST := Color(0.16, 0.34, 0.46)
const RIM_LIT := Color(1.15, 0.93, 0.08)
const RIM_SOURCE := Color(1.5, 1.3, 0.5)
const SOCKET_REST := Color(0.02, 0.025, 0.05)
const TILES: Array[Color] = [Color(0.80, 0.84, 0.93), Color(0.45, 0.55, 0.80), Color(0.30, 0.36, 0.50)]
const TILES_LIT: Array[Color] = [Color(1.1, 0.9, 0.1), Color(1.0, 0.55, 0.08), Color(0.9, 0.35, 0.08)]
## So weit tritt zurück, was das stehende Licht nicht trifft.
const SHADE := 0.4
const SPOTLIGHT_SPEED := 2.4
const SPOTLIGHT_BASE := 0.1
const SPOTLIGHT_SWING := 0.32

## Pick-Körper: je Platte einer (slot -1) und je Platz einer - EIN Treffer-Pfad für alles.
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

## Die ANSAGE: ein Schild auf der Oberkante der Platte, vor dem Lichtfall.
const CALL_DEEP := 1.1
const CALL_EM := 0.72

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

## Was die liegende Grube für eine Kombination bedeutet; die Platte zeigt es nicht, ihr Licht sagt es.
enum Option { OFF, POSSIBLE, BEST }

var row := 0
var _keys: Array[String] = []
## Je Platte {name, points, mult, body, rim, socket_rim, tiles, light, shade, flash, spot, option, score, call…}.
var _plates: Array[Dictionary] = []
## Je Platz {part, body, stand_in, away, twin, blank, holder, rim, rim_node, pick, flash, gains}.
var _sockets: Array[Dictionary] = []
var _signature := ""
var _part_context: Dictionary = {}
var _slot_context: Array = []
var _spot_phase := 0.0
var _hover_slot := -1
var _lifted_slot := -1
var _beckon_free := false
var _beckon_occupied := false
var _beckon_phase := 0.0

static var _shared := {}

# --- Maße (auch für TableScreen und ComboFallsView) ------------------------------------------------

## Die ganze Platte samt Steckplatz; x ab der Mitte der Pyramide, y ab ihrer Oberkante (Welt).
static func plate_rect(p_row: int, slot: int) -> Rect2:
	var wide := WIDE[p_row]
	var mid := (float(slot) - float(ComboRows.slots_of(p_row) - 1) * 0.5) * STEP[p_row]
	return Rect2(mid - wide * 0.5, float(p_row) * (DEEP + FALL), wide, DEEP)

## Der beschriftete Teil der Platte, links vom Steckplatz.
static func text_rect(p_row: int, slot: int) -> Rect2:
	return plate_rect(p_row, slot).grow_individual(0.0, 0.0, -SOCKET_WIDE, 0.0)

## Die Mitte einer Ebene unter der Oberkante der Pyramide.
static func row_mid(p_row: int) -> float:
	return float(p_row) * (DEEP + FALL) + DEEP * 0.5

func setup(p_row: int) -> void:
	row = p_row
	_keys = ComboRows.keys_of(row)
	for slot in _keys.size():
		_build_plate(slot)
		_build_slot(slot)
	_apply_plates()
	_apply_slots()
	_sync_process()

func slot_center(slot: int) -> Vector3:
	return Vector3(plate_rect(row, slot).end.x - SOCKET_WIDE * 0.5, 0.0, 0.0)

func plate_center(slot: int) -> Vector3:
	return Vector3(text_rect(row, slot).get_center().x, 0.0, 0.0)

# --- Die PLATTEN --------------------------------------------------------------------------------

func _put(part_name: String, mesh: Mesh, at: Vector3, material: Material, host: Node3D = self) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = part_name
	node.mesh = mesh
	node.position = at
	node.material_override = material
	host.add_child(node)
	return node

static func _flat() -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	return material

static func _frame_mesh(size: Vector2) -> Mesh:
	var key := "rahmen%s" % size
	if not _shared.has(key):
		_shared[key] = ChipFrameView.ring_mesh(size * 0.5 - Vector2.ONE * 0.03, CORNER,
			[Vector2(0.0, 0.0), Vector2(0.0, 0.03), Vector2(RIM, 0.03), Vector2(RIM, 0.0)])
	return _shared[key]

func _build_plate(slot: int) -> void:
	var text_wide := text_rect(row, slot).size.x
	var at := plate_center(slot)
	var entry := {"body": _flat(), "rim": _flat(), "socket_body": _flat(), "light": 0.0, "shade": 0.0, "flash": 0.0,
		"flash_tween": null, "spot": false, "option": Option.OFF, "score": 0.0, "points_value": "", "mult_value": "", "call": ""}
	_put("Platte%d" % slot, ComboPartBody.slab_mesh(Vector3(text_wide, TOP, DEEP), CORNER, 0.06), at, entry["body"])
	_put("Rahmen%d" % slot, _frame_mesh(Vector2(text_wide, DEEP)), at + Vector3.UP * TOP, entry["rim"])
	_put("Fassung%d" % slot, ComboPartBody.slab_mesh(Vector3(SOCKET_WIDE, SOCKET_TOP, DEEP), CORNER, 0.05), slot_center(slot), entry["socket_body"])
	_put("Fassungsrahmen%d" % slot, _frame_mesh(Vector2(SOCKET_WIDE, DEEP)), slot_center(slot) + Vector3.UP * SOCKET_TOP, entry["rim"])
	for part_name in ["name", "points", "mult"]:
		entry[part_name] = _label(self, "%s%d" % [String(part_name).capitalize(), slot])
	entry["tiles"] = _build_picture(slot)
	_plates.append(entry)
	_pick({"combo_row": row, "socket_slot": -1, "combo_key": _keys[slot]}, Vector3(text_wide, TOP, DEEP), at + Vector3.UP * TOP * 0.5, self)

## Das Würfelbild: je Würfel ein Plättchen, gleiche Augen in einer Farbe; eine Straße steigt an.
func _build_picture(slot: int) -> Array:
	var dice: Array = DiceScoring.EXAMPLE_DICE[_keys[slot]]
	var climbs: bool = dice[0] != dice[1] and dice[1] != dice[2]
	var groups: Array[int] = []
	var wide := 0.0
	for i in dice.size():
		var fresh: bool = i == 0 or (not climbs and dice[i] != dice[i - 1])
		groups.append(0 if i == 0 else groups[i - 1] + int(fresh))
		wide += TILE + (0.0 if i == 0 else (GROUP_GAP if fresh else TILE_GAP))
	var x := plate_center(slot).x - wide * 0.5
	var out := []
	for i in dice.size():
		if i > 0:
			x += GROUP_GAP if groups[i] != groups[i - 1] else TILE_GAP
		var tall := TILE * lerpf(0.4, 1.25, float(i) / float(dice.size() - 1)) if climbs else TILE
		var tint := _flat()
		_put("Bild%d_%d" % [slot, i], ComboPartBody.slab_mesh(Vector3(TILE, 0.04, tall), 0.05, 0.01),
			Vector3(x + TILE * 0.5, TOP, PICTURE_Z + (TILE - tall) * 0.5), tint)
		out.append([tint, groups[i]])
		x += TILE
	return out

func _label(host: Node3D, label_name: String) -> Label3D:
	var label := Label3D.new()
	label.name = label_name
	label.font_size = FONT_SIZE
	label.outline_size = 14
	label.outline_modulate = TEXT_OUTLINE
	label.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	label.rotation.x = -PI * 0.5
	host.add_child(label)
	return label

static func _text_width(text: String, em: float) -> float:
	return ThemeDB.fallback_font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x * em / float(FONT_SIZE)

func plate_of(key: String) -> int:
	return _keys.find(key)

static func plate_name(key: String) -> String:
	return String(SHORT_NAMES.get(key, DiceScoring.label_for(key)))

## Übernimmt die eigene Wertung der 2D-Zelle - die bleibt die einzige Quelle.
func sync_cell(key: String, cell: ComboCellView) -> void:
	var slot := plate_of(key)
	if slot < 0:
		return
	var entry := _plates[slot]
	if entry["points_value"] == cell.points_text() and entry["mult_value"] == cell.mult_text():
		return
	entry["points_value"] = cell.points_text()
	entry["mult_value"] = cell.mult_text()
	_layout_plate(slot)

## Name und Zahlen mittig; was nicht paßt, schrumpft.
func _layout_plate(slot: int) -> void:
	var entry := _plates[slot]
	var rect := text_rect(row, slot)
	var mid := rect.get_center().x
	var room := rect.size.x - TEXT_PAD * 2.0
	(entry["name"] as Label3D).text = plate_name(_keys[slot])
	_seat_text(entry["name"], NAME_EM * minf(1.0, room / _text_width(entry["name"].text, NAME_EM)), mid, NAME_Z)
	(entry["points"] as Label3D).text = entry["points_value"]
	(entry["mult"] as Label3D).text = entry["mult_value"]
	var points_w := _text_width(entry["points_value"], VALUE_EM)
	var mult_w := _text_width(entry["mult_value"], VALUE_EM)
	var whole := points_w + VALUE_GAP + mult_w
	var share := minf(1.0, room / whole)
	_seat_text(entry["points"], VALUE_EM * share, mid + (points_w - whole) * 0.5 * share, VALUE_Z)
	_seat_text(entry["mult"], VALUE_EM * share, mid + (whole - mult_w) * 0.5 * share, VALUE_Z)

func _seat_text(label: Label3D, em: float, x: float, z: float) -> void:
	label.pixel_size = em / float(FONT_SIZE)
	label.position = Vector3(x, TOP + 0.06, z)

func _entry(key: String) -> Dictionary:
	var slot := plate_of(key)
	return _plates[slot] if slot >= 0 else {}

## Das Licht der Pyramide auf einer Platte (ComboFallsView): value 0 bis 1, shade = wie weit sie zurücktritt.
func set_light(key: String, value: float, shade := 0.0) -> void:
	var entry := _entry(key)
	if entry.is_empty() or (entry["light"] == value and entry["shade"] == shade):
		return
	entry["light"] = value
	entry["shade"] = shade
	var body := slot_body(plate_of(key))
	if body != null:
		_light_module(plate_of(key), body)
	_apply_plates()

func light(key: String) -> float:
	return float(_entry(key).get("light", 0.0))

func shade(key: String) -> float:
	return float(_entry(key).get("shade", 0.0))

## Ein getroffenes Modul leuchtet voll, eines außerhalb des Lichts ist stumpf.
func _light_module(slot: int, body: ComboPartBody) -> void:
	body.set_resting(float(_plates[slot]["light"]) < LIT * 0.7)
	body.set_dimmed(float(_plates[slot]["shade"]) > 0.5)

## Zustand der liegenden Grube für eine Kombination.
func set_option(key: String, state: Option, score := 0.0) -> void:
	var entry := _entry(key)
	if not entry.is_empty():
		entry["option"] = state
		entry["score"] = score

func option(key: String) -> Option:
	return _entry(key).get("option", Option.OFF)

func option_score(key: String) -> float:
	return float(_entry(key).get("score", 0.0))

## Rampenlicht: die Platte atmet golden.
func set_spotlight(key: String, on: bool) -> void:
	var entry := _entry(key)
	if entry.is_empty() or entry["spot"] == on:
		return
	entry["spot"] = on
	if on:
		_spot_phase = 0.0
	_sync_process()
	_apply_plates()

func spotlit(key: String) -> bool:
	return bool(_entry(key).get("spot", false))

## Ein kurzes Aufglühen über dem Licht, das gerade steht.
func flash_plate(key: String, strength := 1.0, time := 0.5) -> void:
	var entry := _entry(key)
	if entry.is_empty():
		return
	if entry["flash_tween"] != null and (entry["flash_tween"] as Tween).is_valid():
		(entry["flash_tween"] as Tween).kill()
	_set_flash(entry, strength)
	entry["flash_tween"] = create_tween()
	(entry["flash_tween"] as Tween).tween_method(func(value: float) -> void: _set_flash(entry, value), strength, 0.0, time)

func _set_flash(entry: Dictionary, value: float) -> void:
	entry["flash"] = value
	_apply_plates()

func plate_flash(key: String) -> float:
	return float(_entry(key).get("flash", 0.0))

## Licht von außen angekommen.
func play_arrival_flash(key: String) -> void:
	flash_plate(key, 1.4, 1.2)

func _apply_plates() -> void:
	for entry in _plates:
		var value := float(entry["light"]) + float(entry["flash"])
		if entry["spot"]:
			value = maxf(value, SPOTLIGHT_BASE + SPOTLIGHT_SWING * (0.5 + 0.5 * sin(_spot_phase)))
		var hit := clampf(value / LIT, 0.0, 1.0)
		var source := clampf((value - LIT) / (1.0 - LIT), 0.0, 1.0)
		var boost := (1.0 + 0.5 * maxf(0.0, value - 1.0)) * (1.0 - SHADE * float(entry["shade"]) * (1.0 - hit))
		(entry["body"] as StandardMaterial3D).albedo_color = _times(BODY_REST.lerp(BODY_LIT, hit).lerp(BODY_SOURCE, source), boost)
		(entry["rim"] as StandardMaterial3D).albedo_color = _times(RIM_REST.lerp(RIM_LIT, hit).lerp(RIM_SOURCE, source), boost)
		(entry["socket_body"] as StandardMaterial3D).albedo_color = _times(SOCKET_REST.lerp(BODY_LIT, hit), boost)
		var calm := minf(boost, 1.0)
		var rest := MULT_COLOR if entry["spot"] else NAME_COLOR
		(entry["name"] as Label3D).modulate = _times(rest.lerp(NAME_LIT, hit), calm)
		(entry["points"] as Label3D).modulate = _times(POINTS_COLOR, calm)
		(entry["mult"] as Label3D).modulate = _times(MULT_COLOR, calm)
		for tile: Array in entry["tiles"]:
			(tile[0] as StandardMaterial3D).albedo_color = _times(TILES[tile[1]].lerp(TILES_LIT[tile[1]], hit), calm)

static func _times(color: Color, share: float) -> Color:
	return Color(color.r * share, color.g * share, color.b * share)

func _process(delta: float) -> void:
	if _spot_on():
		_spot_phase += delta * SPOTLIGHT_SPEED
		_apply_plates()
	if _slots_breathe():
		_beckon_phase += delta * BECKON_SPEED
		_apply_slots()

func _spot_on() -> bool:
	return _plates.any(func(entry: Dictionary) -> bool: return entry["spot"])

func _slots_breathe() -> bool:
	return _beckon_free or _beckon_occupied \
		or _sockets.any(func(entry: Dictionary) -> bool: return entry["twin"])

func _sync_process() -> void:
	set_process(_slots_breathe() or _spot_on())

# --- Die ANSAGE -------------------------------------------------------------------------------

## Wort und Faktor („ANSAGE ×3“) an der Platte; "" nimmt das Schild ab.
func set_call(key: String, text: String, color: Color) -> void:
	var entry := _entry(key)
	if entry.is_empty() or (entry["call"] == text and (text == "" or entry["call_color"] == color)):
		return
	entry["call"] = text
	entry["call_color"] = color
	if text != "" and not entry.has("call_root"):
		_build_call(plate_of(key), entry)
	if not entry.has("call_root"):
		return
	(entry["call_root"] as Node3D).visible = text != ""
	if text == "":
		return
	(entry["call_rim"] as StandardMaterial3D).albedo_color = color
	var label: Label3D = entry["call_label"]
	label.text = text
	label.modulate = color
	label.pixel_size = CALL_EM * minf(1.0, (text_rect(row, plate_of(key)).size.x - TEXT_PAD * 2.0) / _text_width(text, CALL_EM)) / float(FONT_SIZE)

func call_text(key: String) -> String:
	return String(_entry(key).get("call", ""))

func _build_call(slot: int, entry: Dictionary) -> void:
	var root := Node3D.new()
	root.name = "Ansage%d" % slot
	root.position = plate_center(slot) + Vector3(0.0, 0.0, -(DEEP + CALL_DEEP) * 0.5)
	add_child(root)
	entry["call_root"] = root
	entry["call_rim"] = _flat()
	var size := Vector2(text_rect(row, slot).size.x, CALL_DEEP)
	var ground := _flat()
	ground.albedo_color = Color(0.012, 0.014, 0.024)
	_put("Schild", ComboPartBody.slab_mesh(Vector3(size.x, TOP, size.y), 0.12, 0.03), Vector3.ZERO, ground, root)
	_put("Saum", _frame_mesh(size), Vector3.UP * TOP, entry["call_rim"], root)
	var label := _label(root, "Wort")
	label.position.y = TOP + 0.08
	entry["call_label"] = label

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
	var pick := _pick({"combo_row": row, "socket_slot": slot, "combo_key": _keys[slot]},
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

## Wer getroffen ist: {row, slot, key}; slot -1 heißt die Platte selbst ({} = nichts).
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
	_light_module(slot, body)
	return body

## Was der Lauf den Modulen dieser Ebene meldet: {first_hand} und je Platz {row_parts, copy} (scene_root).
func set_part_context(context: Dictionary, by_slot: Array = []) -> void:
	_part_context = context
	_slot_context = by_slot
	_apply_part_states()

func _apply_part_states() -> void:
	for slot in _sockets.size():
		var body := slot_body(slot)
		if body == null:
			continue
		var state := _part_context.duplicate()
		if slot < _slot_context.size():
			state.merge(_slot_context[slot], true)
		state["tier"] = ComboRows.tier_of(row)
		body.set_state(state)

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

## Die ZWILLINGE des gehaltenen Moduls in dieser Ebene ([] = keine).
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

## Die Zahlen einer Platte springen auf: die Kombination zählt.
func pop_values(key: String) -> void:
	var entry := _entry(key)
	if entry.is_empty():
		return
	for part_name: String in ["points", "mult"]:
		var label: Label3D = entry[part_name]
		label.create_tween().tween_property(label, "scale", Vector3.ONE, 0.45).from(Vector3.ONE * 1.3) \
			.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

## Dauerhaftes Wachstum einer Platte: die Zahl steigt aus der alten.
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
