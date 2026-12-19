class_name PitKeyBody
extends Node3D
## Eine TASTE der Grube auf dem Rahmen: langes Sechseck, dunkle Kappe, Leuchtsaum in der Farbe der Aktion.
## Lokal: Ursprung = Mitte auf dem Rahmen, +X Bild-oben, +Z Bild-rechts.

## Halbe Maße der Kappe (x Bild-oben, z Bild-rechts) und Länge ihrer Spitzen.
const HALF := Vector2(1.2, 2.6)
const TIP := 0.7
const BASE_HIGH := 0.1
const CAP_HIGH := 0.34
const SEAM_GROW := 0.14
const PRESS_DROP := 0.14
const PRESS_TIME := 0.16
const LINE_HEIGHT := 0.72
const SUB_HEIGHT := 0.62
const CAP_COLOR := Color(0.035, 0.037, 0.045)
const OFF_COLOR := Color(0.1, 0.1, 0.11)
const SPLIT := " · "

var _cap: Node3D
var _seam: StandardMaterial3D
var _line: Label3D
var _sub: Label3D
var _shown := {}
var _press := 0.0

static func outline(grow := 0.0) -> PackedVector2Array:
	var h := HALF + Vector2.ONE * grow
	var flat := h.y - TIP
	return PackedVector2Array([Vector2(h.x, -flat), Vector2(h.x, flat), Vector2(0.0, h.y),
		Vector2(-h.x, flat), Vector2(-h.x, -flat), Vector2(0.0, -h.y)])

## Prisma über einem Umriß (x, z) von y0 bis y1.
static func prism(points: PackedVector2Array, y0: float, y1: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := points.size()
	for i in n:
		var a := points[i]
		var b := points[(i + 1) % n]
		var out := Vector3(a.x + b.x, 0.0, a.y + b.y).normalized()
		for v: Vector3 in [Vector3(a.x, y0, a.y), Vector3(b.x, y0, b.y), Vector3(b.x, y1, b.y),
				Vector3(a.x, y0, a.y), Vector3(b.x, y1, b.y), Vector3(a.x, y1, a.y)]:
			st.set_normal(out)
			st.add_vertex(v)
		for v: Vector3 in [Vector3(0.0, y1, 0.0), Vector3(a.x, y1, a.y), Vector3(b.x, y1, b.y)]:
			st.set_normal(Vector3.UP)
			st.add_vertex(v)
	return st.commit()

## Aufschrift einer Taste: {line, sub} aus dem Text des Knopfs („Nehmen · 180“).
static func words(text: String) -> Dictionary:
	var parts := text.split(SPLIT, true, 1)
	return {"line": parts[0].to_upper(), "sub": parts[1] if parts.size() > 1 else ""}

func setup() -> void:
	for child in get_children():
		child.free()
	_shown = {}
	_part(self, "Sockel", outline(SEAM_GROW + 0.12), 0.0, BASE_HIGH, StationParts.steel(ChipFrameView.STEEL, 0.4))
	_cap = Node3D.new()
	_cap.name = "Kappe"
	add_child(_cap)
	_seam = StationParts.lit(OFF_COLOR)
	_part(_cap, "Saum", outline(SEAM_GROW), BASE_HIGH, BASE_HIGH + CAP_HIGH * 0.7, _seam)
	_part(_cap, "Deckel", outline(), BASE_HIGH, BASE_HIGH + CAP_HIGH, StationParts.lit(CAP_COLOR))
	var top := BASE_HIGH + CAP_HIGH + 0.012
	_line = StationParts.label(_cap, "Wort", "", Vector3(0.0, top, 0.0), LINE_HEIGHT, OFF_COLOR)
	_sub = StationParts.label(_cap, "Zusatz", "", Vector3(-0.42, top, 0.0), SUB_HEIGHT, OFF_COLOR)
	seat({}, true)

func _part(host: Node3D, part: String, points: PackedVector2Array, y0: float, y1: float, material: Material) -> void:
	var node := MeshInstance3D.new()
	node.name = part
	node.mesh = prism(points, y0, y1)
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	host.add_child(node)

## state = {shown, enabled, text, color, hover}; schreibt nur den Wechsel.
func seat(state: Dictionary, hard := false) -> void:
	var want := {"shown": bool(state.get("shown", false)), "enabled": bool(state.get("enabled", false)),
		"text": String(state.get("text", "")), "color": state.get("color", OFF_COLOR), "hover": bool(state.get("hover", false))}
	if hard:
		_press = 0.0
		_cap.position.y = 0.0
	if want == _shown and not hard:
		return
	_shown = want
	var live: bool = want["shown"] and want["enabled"]
	var color: Color = want["color"]
	var glow := color * (1.0 if want["hover"] else 0.8) if live else (color * 0.28 if want["shown"] else OFF_COLOR)
	glow.a = 1.0
	_seam.albedo_color = glow
	var said := words(want["text"]) if want["shown"] else {"line": "", "sub": ""}
	var two: bool = said["sub"] != ""
	_line.text = said["line"]
	_sub.text = said["sub"]
	_line.position.x = 0.36 if two else 0.0
	var ink := (color.lightened(0.25) if live else Color(0.4, 0.4, 0.42))
	_line.modulate = ink
	_sub.modulate = ink

func line_text() -> String:
	return _line.text

func sub_text() -> String:
	return _sub.text

func live() -> bool:
	return bool(_shown.get("shown", false)) and bool(_shown.get("enabled", false))

## Liegt der Weltpunkt über der Taste?
func hit(world: Vector3) -> bool:
	var at := to_local(world)
	return absf(at.x) <= HALF.x and absf(at.z) <= HALF.y

func top_y() -> float:
	return global_position.y + BASE_HIGH + CAP_HIGH

func press() -> void:
	_press = PRESS_TIME

func tick(delta: float) -> void:
	if _press <= 0.0:
		return
	_press = maxf(_press - delta, 0.0)
	_cap.position.y = -PRESS_DROP * sin(PI * _press / PRESS_TIME)

func settle_hard() -> void:
	seat(_shown, true)
