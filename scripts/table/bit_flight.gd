class_name BitFlight
extends Node3D
## Was der Turm abwirft, auf dem Weg zum Hub: Bits als kleine Lichtwürfel, Beute als Lichtzeichen, im Bogen über den Sims,
## gestaffelt. Gebucht ist vorher; der Flug schuldet nichts, settle_hard() räumt ihn still. Punkte in Welt.

## index zählt je Start, in der Folge seiner Punkte.
signal landed(index: int)
signal icon_landed(index: int)

const BIT_COLOR := Color(0.55, 0.95, 1.0)
const BIT_SIDE := 0.5
const ICON_SIDE := 1.1
const FLIGHT_TIME := 0.6
const STAGGER := 0.05
## Die Staffelung eines Starts dauert höchstens so lange.
const STAGGER_MAX := 0.6
const ICON_STAGGER := 0.12
const ARC := 3.4
const SPIN := 3.0
## Liegende Quads: u = Bild-rechts (+Z), v = Bild-unten (−X).
const TURN := Basis(Vector3(0, 0, 1), Vector3(0, 1, 0), Vector3(-1, 0, 0))

## Faktor auf alle Zeiten (kleiner = schneller), gilt ab dem nächsten Start.
var pace := 1.0
## {icon, index, from, to, t0, time, color, custom}
var _flights: Array[Dictionary] = []
var _clock := 0.0
var _bits: MultiMesh
var _icons: MultiMesh

func _init() -> void:
	set_process(false)

## Schickt Lichtwürfel los; liefert, wann der letzte ankommt.
func launch(from: PackedVector3Array, to: PackedVector3Array, color := BIT_COLOR) -> float:
	return _start(from, to, STAGGER, false, func(_i: int) -> Array: return [color, Color()])

## items: {kind, tier} je Zeichen.
func launch_icons(items: Array, from: PackedVector3Array, to: PackedVector3Array) -> float:
	return _start(from, to, ICON_STAGGER, true, func(i: int) -> Array:
		return [LootGlyph.tint_of(int(items[i]["tier"])), LootGlyph.custom_of(String(items[i]["kind"]), 1.25)], items.size())

func _start(from: PackedVector3Array, to: PackedVector3Array, step: float, icon: bool, look: Callable, most := 1 << 20) -> float:
	var count := mini(mini(from.size(), to.size()), most)
	if count == 0:
		return 0.0
	step = minf(step, STAGGER_MAX / float(count)) * pace
	for i in count:
		var seen: Array = look.call(i)
		_flights.append({"icon": icon, "index": i, "from": from[i], "to": to[i], "t0": _clock + step * float(i),
			"time": maxf(FLIGHT_TIME * pace, 0.001), "color": seen[0], "custom": seen[1]})
	set_process(true)
	_write()
	return step * float(count - 1) + FLIGHT_TIME * pace

func animating() -> bool:
	return not _flights.is_empty()

func in_flight(icons := false) -> int:
	return _flights.filter(func(f: Dictionary) -> bool: return f["icon"] == icons).size()

## Der harte Weg: alles ist da, niemand meldet sich mehr.
func settle_hard() -> void:
	_flights.clear()
	set_process(false)
	_write()

func _process(delta: float) -> void:
	tick(delta)

func tick(delta: float) -> void:
	_clock += delta
	var down := _flights.filter(func(f: Dictionary) -> bool: return _clock >= float(f["t0"]) + float(f["time"]))
	if not down.is_empty():
		_flights = _flights.filter(func(f: Dictionary) -> bool: return _clock < float(f["t0"]) + float(f["time"]))
	_write()
	if _flights.is_empty():
		set_process(false)
	for f: Dictionary in down:
		if f["icon"]:
			icon_landed.emit(int(f["index"]))
		else:
			landed.emit(int(f["index"]))

## Der Ort eines Flugs nach Anteil u der Strecke.
static func path(from: Vector3, to: Vector3, u: float) -> Vector3:
	return from.lerp(to, smoothstep(0.0, 1.0, u)) + Vector3.UP * sin(u * PI) * ARC

func _write() -> void:
	if _bits == null:
		if _flights.is_empty():
			return
		_bits = _field("Bits", BoxMesh.new(), _bit_skin())
		var quad := PlaneMesh.new()
		quad.size = Vector2.ONE * ICON_SIDE
		_icons = _field("Zeichen", quad, LootGlyph.skin())
	var n := {false: 0, true: 0}
	_room(_bits, in_flight())
	_room(_icons, in_flight(true))
	for f in _flights:
		var u := (_clock - float(f["t0"])) / float(f["time"])
		if u < 0.0:
			continue  # was noch nicht flog, zeigt der Turm
		var icon: bool = f["icon"]
		var at := to_local(path(f["from"], f["to"], u)) if is_inside_tree() else path(f["from"], f["to"], u)
		var mm := _icons if icon else _bits
		var turn := Basis(Vector3.RIGHT, sin(u * PI) * 0.35) * TURN if icon else Basis(Vector3.UP, u * SPIN).scaled(Vector3.ONE * BIT_SIDE)
		mm.set_instance_transform(n[icon], Transform3D(turn, at))
		mm.set_instance_color(n[icon], f["color"])
		mm.set_instance_custom_data(n[icon], f["custom"])
		n[icon] += 1
	_bits.visible_instance_count = n[false]
	_icons.visible_instance_count = n[true]

func _room(mm: MultiMesh, count: int) -> void:
	if mm.instance_count < count:
		mm.instance_count = count

func _field(part: String, mesh: Mesh, material: Material) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = mesh
	var node := MultiMeshInstance3D.new()
	node.name = part
	node.multimesh = mm
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.custom_aabb = AABB(Vector3.ONE * -200.0, Vector3.ONE * 400.0)
	add_child(node)
	return mm

static func _bit_skin() -> StandardMaterial3D:
	var skin := StationParts.lit(Color.WHITE)
	skin.vertex_color_use_as_albedo = true
	skin.vertex_color_is_srgb = true
	return skin
