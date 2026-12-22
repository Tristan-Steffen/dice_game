class_name ShopPlaceBody
extends Node3D
## Eine WANNE des Regals als festes GERÄT (Charm- und Paket-Platz der Theke): vorn das
## SCHILD (Bahn oder Name links, Preis bzw. Zustand rechts), dahinter der Lack-Kragen um
## die Mulde, hinten der TORKASTEN, aus dem ein ROLLTOR fährt: BÜNDIG auf dem Kragen flach
## nach vorn bis an die Muldenkante. Die Ware steht darunter versenkt im SCHACHT (well_depth).
## Gewechselt wird unter dem geschlossenen Tor (restock); im Tisch öffnet sich nichts.
## Lokal: x = Bild-oben, z = Bild-rechts, y = Höhe über dem Tisch.

const SHUT_TIME := 0.34
const HOLD_TIME := 0.12          # zu, bevor es wieder aufgeht
const SOLD_DELAY := 0.45         # erst fliegt das Gekaufte, dann schließt das Tor
const COLLAR := 0.1              # Kragen über dem Tisch
const BOX_DEPTH := 0.2           # Torkasten hinter der Mulde
const TOP_AIR := 0.08            # Tor über der höchsten Ware
const WELL_WALL := 0.03
const WELL_FLOOR := Color(0.03, 0.032, 0.045)
## Luft über dem Nennmaß der höchsten Ware.
const WARE_PROUD := 0.14
const SIGN_HEIGHT := 0.16
const SLAT_PITCH := 0.3
const SLAT_THICK := 0.05
const RAIL := 0.08               # Führungsrahmen
const DARK := Color(0.012, 0.012, 0.018)
const SCREEN := Color(0.035, 0.04, 0.075)
const LAMP_OK := Color("#5dff9a")
const AMBER := Color("#ff9d3c")
const GREY := Color("#8a90a8")
const CYAN := Color("#7fd8ff")
const PALE := Color("#c9d2ec")
const LOCK_GROW := 0.85
const BUSY_TEXT := "NACHSCHUB"
const SOLD_TEXT := "VERKAUFT"
const CLOSED_TEXT := "ZU"

var plate := Vector2.ONE         # Bild-oben × Bild-rechts in Welt, Schild eingeschlossen
## Solange ein Wechsel läuft, hält das Gerät sein Tor selbst; der Abgleich schreibt nur
## den Inhalt des Schilds.
var held := false
var _face: Node3D
var _slats: MultiMeshInstance3D
var _grip: MeshInstance3D
var _light_strip: MeshInstance3D
var _info: Dictionary = {}
var _busy := false
var _shut := 0.0
var _shut_target := 0.0
var _tween: Tween
var _pending := Callable()       # der Wechsel unter dem Tor, noch nicht gelaufen
var _reopen := true
var _bay_front := 0.0            # x der Muldenvorderkante
var _box_x := 0.0                # x der Torkasten-Front
var _slat_width := 1.0
var _top := 1.0                  # Höhe des Tors
var _well := 0.0                 # Schacht unter dem Platz
var _run := 1.0                  # Weg vom Kasten bis zur Muldenkante
var _sign_x := 0.0               # Mitte des Schilds (Bild-oben)
var _sign_depth := 1.0
var _width := 1.0

## plate_size: x = Tiefe (Bild-oben, Schild + Wanne), y = Breite (Bild-rechts); pad = die
## Mulde relativ zur Platzmitte (position.x = Bild-oben, position.y = Bild-rechts);
## sign_depth = das Schild vorn; gate_top = Höhe der Ware (< 0: das höchste Paket).
func setup(plate_size: Vector2, pad: Rect2, sign_depth := 1.0, gate_top := -1.0) -> void:
	for child in get_children():
		child.queue_free()
	plate = plate_size
	_sign_depth = sign_depth
	var steel := StationParts.steel()
	var lacquer := DrumView.lacquer()
	var x0 := -plate.x * 0.5
	var x1 := plate.x * 0.5
	var tub0 := x0 + sign_depth
	_width = plate.y
	var inner := pad.size + Vector2(0.04, 0.04)
	var center := pad.get_center()
	_bay_front = center.x - inner.x * 0.5
	_box_x = minf(center.x + inner.x * 0.5 + 0.02, x1 - BOX_DEPTH)
	_well = well_for(gate_top)
	_top = COLLAR + SLAT_THICK * 0.5 + 0.005
	_run = _box_x - _bay_front
	_sign_x = x0 + sign_depth * 0.5
	# Kragen um die Mulde, vorn bis zum Schild, hinten bis zum Torkasten.
	var frame: Array[Transform3D] = []
	var px1 := center.x + inner.x * 0.5
	var pz0 := center.y - inner.y * 0.5
	var pz1 := center.y + inner.y * 0.5
	var y := COLLAR * 0.5
	frame.append(StationParts.cube(Vector3(_bay_front - tub0, COLLAR, _width), Vector3((tub0 + _bay_front) * 0.5, y, 0.0)))
	frame.append(StationParts.cube(Vector3(_box_x - px1, COLLAR, _width), Vector3((px1 + _box_x) * 0.5, y, 0.0)))
	frame.append(StationParts.cube(Vector3(inner.x, COLLAR, pz0 + _width * 0.5), Vector3(center.x, y, (-_width * 0.5 + pz0) * 0.5)))
	frame.append(StationParts.cube(Vector3(inner.x, COLLAR, _width * 0.5 - pz1), Vector3(center.x, y, (pz1 + _width * 0.5) * 0.5)))
	StationParts.swarm(self, "Kragen", frame, lacquer)
	StationParts.swarm(self, "Messing", StationParts.frame_boxes(center, inner + Vector2(0.08, 0.08),
		inner, COLLAR + 0.008, 0.016), _brass())
	# Der Schacht unter dem Tor: vier Wände und ein dunkler Boden.
	var walls: Array[Transform3D] = []
	var deep := _well + 0.002
	for side in [-1.0, 1.0]:
		walls.append(StationParts.cube(Vector3(WELL_WALL, deep, inner.y + WELL_WALL * 2.0),
			Vector3(center.x + side * (inner.x + WELL_WALL) * 0.5, -0.002 - deep * 0.5, center.y)))
		walls.append(StationParts.cube(Vector3(inner.x, deep, WELL_WALL),
			Vector3(center.x, -0.002 - deep * 0.5, center.y + side * (inner.y + WELL_WALL) * 0.5)))
	StationParts.swarm(self, "Schachtwand", walls, lacquer)
	StationParts.box(self, "Schachtboden", Vector3(inner.x + WELL_WALL * 2.0, 0.02, inner.y + WELL_WALL * 2.0),
		Vector3(center.x, -_well - 0.014, center.y), StationParts.lit(WELL_FLOOR))
	# Der Torkasten: ein Satin-Kasten hinter der Mulde, vorn der Schlitz.
	var box_h := _top + 0.12
	StationParts.box(self, "Torkasten", Vector3(x1 - _box_x, box_h, _width - 0.1),
		Vector3((_box_x + x1) * 0.5, box_h * 0.5, 0.0), lacquer)
	StationParts.box(self, "Kastenkante", Vector3(0.04, 0.04, _width - 0.2),
		Vector3(_box_x, box_h - 0.02, 0.0), _brass())
	_slat_width = inner.y + 0.3
	StationParts.box(self, "Schlitz", Vector3(0.02, 0.1, _slat_width + 0.1),
		Vector3(_box_x - 0.004, _top, 0.0), StationParts.lit(DARK))
	# Der Führungsrahmen: je Seite eine flache Schiene auf dem Kragen.
	var rails: Array[Transform3D] = []
	for side in [-1.0, 1.0]:
		var z: float = center.y + side * (_slat_width * 0.5 + RAIL * 0.5)
		rails.append(StationParts.cube(Vector3(_run + RAIL, RAIL, RAIL),
			Vector3((_bay_front + _box_x) * 0.5 - RAIL * 0.5, COLLAR + RAIL * 0.5, z)))
	StationParts.swarm(self, "Torschiene", rails, steel)
	# Das Schild vorn: Stahl-Nase, dunkle Platte, Lichtkante an der Vorderkante.
	StationParts.box(self, "Schildnase", Vector3(sign_depth, SIGN_HEIGHT, _width - 0.1),
		Vector3(_sign_x, SIGN_HEIGHT * 0.5, 0.0), steel)
	StationParts.box(self, "Schild", Vector3(sign_depth - 0.16, 0.01, _width - 0.26),
		Vector3(_sign_x, SIGN_HEIGHT + 0.005, 0.0), StationParts.lit(SCREEN))
	_light_strip = StationParts.box(self, "Lichtkante", Vector3(0.02, 0.05, _width - 0.6),
		Vector3(x0 - 0.005, SIGN_HEIGHT * 0.5, 0.0), StationParts.lit(DARK))
	# Das Rolltor: Lamellen aus dem Kasten, dazu der Griff an der Vorderkante.
	var count := int(ceil(_run / SLAT_PITCH)) + 1
	var empty: Array[Transform3D] = []
	for i in count:
		empty.append(Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))
	_slats = StationParts.swarm(self, "Rolltor", empty, _slat_material())
	_grip = StationParts.box(self, "Torgriff", Vector3(0.06, 0.06, _slat_width - 0.8),
		Vector3.ZERO, StationParts.lit(DARK))
	_face = Node3D.new()
	_face.name = "Schildbild"
	add_child(_face)
	var shown := _info
	_info = {}
	show_sign(shown)
	_apply_shut(_shut)

# --- Das Schild ---------------------------------------------------------------------

## Der Inhalt des Schilds ({word, line, price, price_color, affordable, sold, closed, state, tint,
## word_tint, word_share, locked}). locked = goldenes Schloß vor dem Wort. line = zweite Zeile unter dem Wort; state ersetzt jeden Zustandstext. Gebaut wird nur,
## was sich ändert.
func show_sign(info: Dictionary) -> void:
	if info == _info or _face == null:
		return
	var was_sold := bool(_info.get("sold", false))
	_info = info.duplicate()
	_write_face()
	var sold := bool(info.get("sold", false))
	if held or riding():
		return
	if sold and not was_sold and is_inside_tree():
		shut_to(wanted_shut(), SHUT_TIME, SOLD_DELAY)
	else:
		shut_to(wanted_shut(), SHUT_TIME)

## Das Tor, das das Schild verlangt: zu, wenn leer, verkauft oder der Laden zu hat.
func wanted_shut() -> float:
	if _info.is_empty() or bool(_info.get("sold", false)) or bool(_info.get("closed", false)):
		return 1.0
	return 0.0

## Was rechts auf dem Schild steht: Zustand oder Preis.
func state_text() -> String:
	if _busy:
		return BUSY_TEXT
	if _info.is_empty():
		return ""
	if _info.has("state"):
		return String(_info["state"])
	if bool(_info.get("closed", false)):
		return CLOSED_TEXT
	if bool(_info.get("sold", false)):
		return SOLD_TEXT
	return String(_info.get("price", ""))

func _write_face() -> void:
	for child in _face.get_children():
		_face.remove_child(child)
		child.queue_free()
	var sold := bool(_info.get("sold", false))
	var closed := bool(_info.get("closed", false))
	var lit := not _info.is_empty() and not sold and not closed and not _busy
	var tint: Color = _info.get("tint", Color.WHITE)
	_light_strip.material_override = StationParts.lit(tint * 1.1 if lit else DARK)
	_grip.material_override = StationParts.lit(tint * 0.9 if not _info.is_empty() else DARK)
	_face.position = Vector3(_sign_x, SIGN_HEIGHT + 0.012, 0.0)
	var room := _width - 0.3
	# Ein hohes Schild (Patch-Feld) bläht kurze Zustände nicht auf.
	var height := minf(_sign_depth * 0.5, 0.7)
	var left := -room * 0.5
	var right := room * 0.5
	var word := String(_info.get("word", ""))
	var line := String(_info.get("line", ""))
	var share := float(_info.get("word_share", 0.4))
	var text := state_text()
	var color: Color = _info.get("price_color", LAMP_OK)
	if _busy:
		color = CYAN
	elif _info.has("state"):
		pass
	elif closed:
		color = AMBER
	elif sold:
		color = GREY
	if bool(_info.get("locked", false)) and not sold:
		var tall := _info.has("effect")
		var grow := LOCK_GROW * (0.7 if tall else 1.0)
		var up := _sign_depth * 0.36 if tall else -0.12
		SecretShopBody.padlock(_face, "Schloss", false, Vector3(up, 0.012, left + 0.27 * grow), grow, CasinoStyle.GOLD)
	if word != "" and line != "" and _info.has("effect") and not sold:
		_write_tall_face(word, line, String(_info["effect"]), text, color, tint, lit, room)
		return
	if word != "" and line != "" and not sold:
		# Zwei Zeilen: oben Wort und Preis, darunter die Zeile über die volle Breite in der Farbe der Ware.
		var row := _sign_depth * 0.22
		var size := minf(_sign_depth * 0.44, 0.6)
		var price_wide := 0.0
		if text != "":
			price_wide = _label("Preis", text, right, size * 1.05, color, HORIZONTAL_ALIGNMENT_RIGHT, room * 0.5, row)
		_label("Bahn", word, left, size, PALE if lit else GREY, HORIZONTAL_ALIGNMENT_LEFT,
			room - price_wide - 0.2, row)
		_label("Zeile", line, left, size, tint if lit else GREY, HORIZONTAL_ALIGNMENT_LEFT, room, -row)
		return
	if word != "":
		var ink: Color = _info.get("word_tint", PALE)
		_label("Bahn", word, left + _lock_room(), height * 0.8, ink if lit else GREY,
			HORIZONTAL_ALIGNMENT_LEFT, room * share - _lock_room())
	if text != "" and word == "":
		_label("Preis", text, 0.0, height * 0.8, color, HORIZONTAL_ALIGNMENT_CENTER, room)
	elif text != "":
		_label("Preis", text, right, height, color, HORIZONTAL_ALIGNMENT_RIGHT,
			room * minf(0.4, 0.96 - share))

## So weit rückt das Wort hinter das Schloß.
func _lock_room() -> float:
	return LOCK_GROW * (0.5 if _info.has("effect") else 0.72) if bool(_info.get("locked", false)) else 0.0

## Trägt das Schild das Schloß einer gesperrten Ware?
func lock_shown() -> bool:
	return _face != null and _face.has_node("Schloss")

## Das hohe Schild: oben Wort und Preis, darunter die Zeile in der Farbe der Ware, dann die Wirkung umbrochen.
func _write_tall_face(word: String, line: String, effect: String, text: String, color: Color, tint: Color,
		lit: bool, room: float) -> void:
	var size := minf(_sign_depth * 0.15, 0.62)
	var pad := _sign_depth * 0.07
	var left := -room * 0.5
	var top := _sign_depth * 0.5 - pad - size * 0.5
	var price_wide := 0.0
	if text != "":
		price_wide = _label("Preis", text, room * 0.5, size * 1.05, color, HORIZONTAL_ALIGNMENT_RIGHT, room * 0.45, top)
	_label("Bahn", word, left + _lock_room(), size, PALE if lit else GREY, HORIZONTAL_ALIGNMENT_LEFT,
		room - price_wide - 0.2 - _lock_room(), top)
	var row := top - size * 1.45
	_label("Zeile", line, left, size * 1.1, tint if lit else GREY, HORIZONTAL_ALIGNMENT_LEFT, room, row)
	var body_top := row - size * 0.95
	_wrapped("Wirkung", effect, left, body_top, body_top + _sign_depth * 0.5 - pad, size * 0.95,
		PALE if lit else GREY, room)

## Umbrochener Text ab der Oberkante top nach unten; die Schrift steigt herab, bis er in tall paßt.
func _wrapped(part: String, text: String, z: float, top: float, tall: float, height: float, color: Color,
		room: float) -> Label3D:
	var font := DieFaceDisplay.NUMBER_FONT
	var size := height
	for step in 8:
		var wide := room / (size / float(StationParts.FONT_SIZE))
		var need := font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, wide,
			StationParts.FONT_SIZE).y * size / float(StationParts.FONT_SIZE)
		if need <= tall:
			break
		size *= 0.88
	var label := StationParts.label(_face, part, text, Vector3(top, 0.01, z), size, color, HORIZONTAL_ALIGNMENT_LEFT)
	label.font = font
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.width = room / label.pixel_size
	label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	return label

## Eine Zeile flach auf dem Schild, lesbar von vorn; schrumpft, bis sie in room paßt.
## Meldet ihre Breite.
func _label(part: String, text: String, z: float, height: float, color: Color,
		align: HorizontalAlignment, room: float, up := 0.0) -> float:
	var label := StationParts.label(_face, part, text, Vector3(up, 0.01, z), height, color, align)
	label.font = DieFaceDisplay.NUMBER_FONT
	var wide := DieFaceDisplay.NUMBER_FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1,
		StationParts.FONT_SIZE).x * label.pixel_size
	if wide > room and room > 0.0:
		label.pixel_size *= room / wide
		wide = room
	return wide

## Die Zeilen des Schilds (für Tests und Proben).
func sign_lines() -> Array[String]:
	var out: Array[String] = []
	if _face == null:
		return out
	for child in _face.get_children():
		if child is Label3D and not child.is_queued_for_deletion():
			out.append((child as Label3D).text)
	return out

# --- Das Rolltor --------------------------------------------------------------------

## 0 = offen, 1 = zu.
func shut() -> float:
	return _shut

func shut_target() -> float:
	return _shut_target

func busy() -> bool:
	return _busy

func riding() -> bool:
	return _tween != null and _tween.is_valid() and _tween.is_running()

## Die Höhe des Tors über dem Platz.
func gate_height() -> float:
	return _top

## So tief steht die Ware unter dem Platz.
func well_depth() -> float:
	return _well

## Der Schacht für eine Ware der Höhe ware_height (< 0: das höchste Paket): ihre Oberkante
## bleibt TOP_AIR unter dem bündigen Tor.
static func well_for(ware_height := -1.0) -> float:
	return maxf((ware_top() if ware_height < 0.0 else ware_height) + TOP_AIR - COLLAR, 0.0)

## Endzustand zuerst: das Ziel steht, bevor das Tor fährt.
func shut_to(target: float, time: float, delay := 0.0) -> void:
	_shut_target = clampf(target, 0.0, 1.0)
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = null
	if not is_inside_tree() or time <= 0.0 or is_equal_approx(_shut, _shut_target):
		_apply_shut(_shut_target)
		return
	_tween = create_tween()
	if delay > 0.0:
		_tween.tween_interval(delay)
	_tween.tween_method(_apply_shut, _shut, _shut_target, time * absf(_shut_target - _shut)) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)

## Der WECHSEL: Tor zu, darunter on_closed (der Wirt tauscht Ware und Schild), dann
## wieder auf - reopen = false läßt es zu. busy = false: das Schild sagt nicht NACHSCHUB (ein Verkauf
## räumt). Ein Abbruch holt den Wechsel nach.
func restock(delay: float, on_closed: Callable, reopen := true, busy := true) -> void:
	settle_hard()
	held = true
	_reopen = reopen
	_pending = on_closed
	_set_busy(busy)
	_shut_target = 1.0
	if not is_inside_tree():
		settle_hard()
		return
	_tween = create_tween()
	if delay > 0.0:
		_tween.tween_interval(delay)
	if _shut < 1.0:
		_tween.tween_method(_apply_shut, _shut, 1.0, SHUT_TIME * (1.0 - _shut)) \
			.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tween.tween_callback(_run_pending)
	if not reopen:
		_tween.tween_callback(_finish_restock)
		return
	_tween.tween_interval(HOLD_TIME)
	_tween.tween_callback(func() -> void: _set_busy(false))
	_tween.tween_method(func(s: float) -> void: _apply_shut(s * wanted_shut() + (1.0 - s)),
		0.0, 1.0, SHUT_TIME).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tween.tween_callback(_finish_restock)

## Der EINE harte Weg: ein schwebender Wechsel läuft nach, das Tor steht, wo es soll.
func settle_hard() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = null
	if _pending.is_valid():
		_apply_shut(1.0)  # der Wechsel läuft unter dem geschlossenen Tor
	_run_pending()
	var target := _shut_target
	if held:
		target = wanted_shut() if _reopen else 1.0
	_finish_restock()
	_shut_target = target
	_apply_shut(target)

func _run_pending() -> void:
	if _pending.is_valid():
		var call := _pending
		_pending = Callable()
		call.call()

func _finish_restock() -> void:
	held = false
	_reopen = true
	_set_busy(false)
	_shut_target = _shut

func _set_busy(on: bool) -> void:
	if _busy == on:
		return
	_busy = on
	if _face != null:
		_write_face()

func _apply_shut(s: float) -> void:
	_shut = clampf(s, 0.0, 1.0)
	if _slats == null:
		return
	var lead := _shut * _run
	var multi := _slats.multimesh
	for i in multi.instance_count:
		var u := lead - SLAT_PITCH * (float(i) + 0.5)
		multi.set_instance_transform(i, _slat_at(u))
	_grip.visible = _shut > 0.02
	var at := _path_point(lead)
	_grip.position = at + Vector3(0, 0.04, 0)

## Ein Punkt des Torwegs, u = Abstand vom Schlitz.
func _path_point(u: float) -> Vector3:
	return Vector3(_box_x - u, _top, 0.0)

func _slat_at(u: float) -> Transform3D:
	if u < 0.0:
		return Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO)  # noch im Kasten
	return Transform3D(Basis.from_scale(Vector3(SLAT_PITCH - 0.03, SLAT_THICK, _slat_width)),
		_path_point(u))

## Die Oberkante des höchsten liegenden Pakets über dem Tisch.
static func ware_top() -> float:
	var s := CardPackView.BODY_SCALE
	return CardPackView.lying_height(s) + WARE_PROUD

## Lamellen über der Mulde (kopflos liest die MultiMesh nichts zurück).
func slats_shown() -> int:
	if _slats == null:
		return 0
	var n := 0
	for i in _slats.multimesh.instance_count:
		if _shut * _run - SLAT_PITCH * (float(i) + 0.5) >= 0.0:
			n += 1
	return n

static var _materials: Dictionary = {}

static func _brass() -> StandardMaterial3D:
	if not _materials.has("brass"):
		_materials["brass"] = StationParts.lit(Color("#c9a253") * 0.8)
	return _materials["brass"]

static func _slat_material() -> ShaderMaterial:
	if not _materials.has("slat"):
		_materials["slat"] = StationParts.steel(Color(0.5, 0.52, 0.58), 0.6)
	return _materials["slat"]
