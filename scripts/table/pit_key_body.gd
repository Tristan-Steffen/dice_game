class_name PitKeyBody
extends Node3D
## Eine TASTE der Grube auf dem Rahmen: langes Sechseck, dunkle Kappe, Leuchtsaum in der Farbe der Aktion.
## Lokal: Ursprung = Mitte auf dem Rahmen, +X Bild-oben, +Z Bild-rechts.

## Halbe Maße der Kappe (x Bild-oben, z Bild-rechts) und Länge ihrer Spitzen.
const HALF := Vector2(0.62, 1.95)
const TIP := 0.5
const BASE_HIGH := 0.1
const CAP_HIGH := 0.34
const SEAM_GROW := 0.14
const PRESS_DROP := 0.14
const PRESS_TIME := 0.16
const LINE_HEIGHT := 0.72
## Breite, die das Wort auf der Kappe hat.
const LINE_ROOM := (HALF.y - TIP * 0.45) * 2.0
const CAP_COLOR := Color(0.035, 0.037, 0.045)
const OFF_COLOR := Color(0.1, 0.1, 0.11)

var _cap: Node3D
var _seam: StandardMaterial3D
var _line: Label3D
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

## word = die Aufschrift (NEHMEN, WÜRFELN); seat darf sie wechseln (BOSS RUFEN).
func setup(word := "") -> void:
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
	_write_word(word)
	seat({}, true)

func _part(host: Node3D, part: String, points: PackedVector2Array, y0: float, y1: float, material: Material) -> void:
	var node := MeshInstance3D.new()
	node.name = part
	node.mesh = prism(points, y0, y1)
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	host.add_child(node)

## Ein langes Wort schrumpft in die Kappe.
func _write_word(word: String) -> void:
	if _line.text == word and word != "":
		return
	_line.text = word
	var wide := _line.font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, StationParts.FONT_SIZE).x
	_line.pixel_size = minf(LINE_HEIGHT / StationParts.FONT_SIZE, LINE_ROOM / maxf(wide, 1.0))

func word_width() -> float:
	return _line.font.get_string_size(_line.text, HORIZONTAL_ALIGNMENT_LEFT, -1, StationParts.FONT_SIZE).x * _line.pixel_size

## state = {shown, enabled, color, hover, word (fehlt = bleibt)}; schreibt nur den Wechsel.
func seat(state: Dictionary, hard := false) -> void:
	if state.has("word"):
		_write_word(String(state["word"]))
	var want := {"shown": bool(state.get("shown", false)), "enabled": bool(state.get("enabled", false)),
		"color": state.get("color", OFF_COLOR), "hover": bool(state.get("hover", false))}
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
	_line.modulate = color.lightened(0.25) if live else (Color(0.4, 0.4, 0.42) if want["shown"] else Color(0.2, 0.2, 0.22))

func line_text() -> String:
	return _line.text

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
