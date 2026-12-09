class_name AuslageBody
extends Node3D
## Die versenkten WÜRFEL-SITZE der Auslage (docs/plan_oeffnung_im_hub.md): je Sitz ein Loch in
## der Anzeige, darunter Epoxid-Wände bis auf das Bett, oben ein Messingrand und vier Eck-LEDs
## in der Zustandsfarbe. Alles Übrige malt die PackChoiceView als Schirm. Gebaut aus den
## gemeldeten Display-Rechtecken (setup), geschrieben von seat - nur der Wechsel.

## Höhen (Welt).
const SEAT_BED := 0.055
## Der Würfel SITZT VERSENKT: so tief liegt der Boden seiner Mulde unter dem Tisch - seine
## Oberseite ragt dann gut ein Fünftel Kante heraus und deckt kein Netz.
const SEAT_SINK := DieBuilder.HALF_EXTENT * 2.0 * DiceTrayView.DIE_SCALE * 0.82
const SEAT_LIP := 0.03
const SEAT_RIM := 0.1
const LED := 0.09

const EPOXY := Color(0.05, 0.054, 0.064)
const BED_DARK := Color(0.018, 0.02, 0.024)
## Die Lichtfarbe eines Sitzes je Zustand (unter der Bloom-Schwelle).
const EDGE_IDLE := Color(0.08, 0.1, 0.12)
const EDGE_HOVER := Color(0.55, 0.93, 0.93)
const EDGE_PICKED := Color(0.9, 0.74, 0.1)
const EDGE_ASSIGNED := Color(0.25, 0.8, 0.55)
const EDGE_SPENT := Color(0.04, 0.045, 0.05)

var _to_world: Callable
var _k := 1.0
var _layout_key: Array = []
var _state_key: Array = []
var _writes := 0
var _shell: Node3D
var _leds: Array[StandardMaterial3D] = []
var _boxes: Array = []
var _host: Node3D

## Baut die Sitze aus den Teilen der PackChoiceView (Display-Pixel, parts_px; Würfel und
## Block) - nur ein Wechsel baut neu. Karten bauen nichts.
func setup(parts: Dictionary, to_world: Callable) -> void:
	var key := [parts]
	if key == _layout_key and _shell != null and is_instance_valid(_shell):
		return
	_layout_key = [parts.duplicate(true)]
	_state_key = []
	_to_world = to_world
	_k = absf(_w(Vector2(100, 0)).z - _w(Vector2.ZERO).z) / 100.0
	if _shell != null and is_instance_valid(_shell):
		remove_child(_shell)
		_shell.queue_free()
	_shell = Node3D.new()
	_shell.name = "Sitze"
	add_child(_shell)
	_leds.clear()
	_boxes.clear()
	var mode := String(parts.get("mode", ""))
	if mode != PackChoiceView.MODE_DICE and mode != PackChoiceView.MODE_BLOCK:
		return
	var i := 0
	while parts.has("seat%d" % i):
		var host := Node3D.new()
		host.name = "Sitz%d" % i
		_shell.add_child(host)
		_host = host
		_build_die_seat(parts["seat%d" % i])
		i += 1
	_host = _shell

## Der EINE Schreiber des Zustands (PackChoiceView.body_state): die Eck-LEDs je Sitz.
func seat(state: Dictionary, _hard := false) -> void:
	var key := [state.get("bays", [])]
	if key == _state_key or _shell == null:
		return
	_state_key = [(state.get("bays", []) as Array).duplicate(true)]
	_writes += 1
	var bays: Array = state.get("bays", [])
	for i in _leds.size():
		var bay: Dictionary = bays[i] if i < bays.size() else {}
		_leds[i].albedo_color = edge_color(String(bay.get("state", "idle")),
			bay.get("tint", Color(0, 0, 0, 0)))

## Die Lichtfarbe eines Zustands (Karten tragen im Ruhezustand ihre Sorte, gedämpft).
static func edge_color(state: String, tint: Color) -> Color:
	var sort := tint.a > 0.0
	match state:
		"hover":
			return _cap(tint) if sort else EDGE_HOVER
		"picked":
			return EDGE_PICKED
		"assigned":
			return EDGE_ASSIGNED
		"spent", "empty":
			return EDGE_SPENT
	return _cap(tint).darkened(0.55) if sort else EDGE_IDLE

static func _cap(color: Color) -> Color:
	var top := maxf(color.r, maxf(color.g, color.b))
	return Color(color, 1.0) * (0.9 / top) if top > 0.9 else Color(color, 1.0)

func writes() -> int:
	return _writes

## Der harte Weg: nichts fährt - der Zustand wird beim nächsten seat neu geschrieben.
func settle_hard() -> void:
	_state_key = []

## Die Lichtfarbe eines Sitzes (prüfbar).
func edge_of(index: int) -> Color:
	return _leds[index].albedo_color if index >= 0 and index < _leds.size() else Color.BLACK

func bay_count() -> int:
	return _leds.size()

## Alle Quader des Körpers mit ihrem lokalen Hüllkasten: [Teil, AABB].
func boxes() -> Array:
	return _boxes.duplicate()

## Die höchste Oberkante (Welt).
func top_height() -> float:
	var top := 0.0
	for entry: Array in _boxes:
		top = maxf(top, (entry[1] as AABB).end.y)
	return top

# --- Bau --------------------------------------------------------------------------

func _build_die_seat(seat: Rect2) -> void:
	var rim := SEAT_RIM / _k
	var floor_y := -SEAT_SINK
	_solid("Bett", seat.grow(-rim), SEAT_BED, floor_y, _ink(BED_DARK))
	_ring_boxes("Wand", seat, seat.grow(-rim), floor_y, SEAT_SINK - 0.004, _ink(EPOXY))
	_ring_boxes("Messingrand", seat.grow(rim * 0.6), seat, 0.0, SEAT_LIP, _ink(PoolFeederSled.GOLD))
	var led := StationParts.lit(EDGE_IDLE)
	_leds.append(led)
	_ring_boxes("Bettkante", seat.grow(-rim), seat.grow(-rim * 1.5), floor_y + SEAT_BED, 0.006, led)
	var corners: Array[Transform3D] = []
	var outer := seat.grow(rim * 0.3)
	for at: Vector2 in [outer.position, Vector2(outer.end.x, outer.position.y),
			Vector2(outer.position.x, outer.end.y), outer.end]:
		corners.append(_cube(Rect2(at - Vector2.ONE * LED / _k * 0.5, Vector2.ONE * LED / _k),
			0.012, SEAT_LIP))
	_swarm("EckLEDs", corners, led)

# --- Helfer -----------------------------------------------------------------------

func _w(p: Vector2) -> Vector3:
	var at: Vector3 = _to_world.call(p)
	return Vector3(at.x, 0.0, at.z)

func _cube(rect: Rect2, height: float, base: float) -> Transform3D:
	return StationParts.cube(Vector3(rect.size.y * _k, height, rect.size.x * _k),
		_w(rect.get_center()) + Vector3.UP * (base + height * 0.5))

func _swarm(part: String, boxes: Array[Transform3D], material: Material) -> void:
	if boxes.is_empty():
		return
	StationParts.swarm(_host, part, boxes, material)
	for box in boxes:
		_note(part, box)

func _solid(part: String, rect: Rect2, height: float, base: float, material: Material) -> void:
	var t := _cube(rect, height, base)
	StationParts.box(_host, part, t.basis.get_scale(), t.origin, material)
	_note(part, t)

func _note(part: String, box: Transform3D) -> void:
	var scale := box.basis.get_scale()
	_boxes.append([_host.name + "/" + part, AABB(box.origin - scale * 0.5, scale)])

## Die vier Stege zwischen outer und inner (Display-Pixel), height hoch auf base.
func _ring_boxes(part: String, outer: Rect2, inner: Rect2, base: float, height: float,
		material: Material) -> void:
	var bars: Array[Transform3D] = []
	for piece in DieViewDress.cut_plate(outer, [inner] as Array[Rect2]):
		bars.append(_cube(piece, height, base))
	_swarm(part, bars, material)

static var _inks := {}

static func _ink(color: Color) -> StandardMaterial3D:
	var key := color.to_html(false)
	if not _inks.has(key):
		_inks[key] = StationParts.lit(color)
	return _inks[key]
