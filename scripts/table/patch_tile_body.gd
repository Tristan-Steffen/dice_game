class_name PatchTileBody
extends Node3D
## Die PATCH-KACHEL: schwarzes Sechseck mit hellem Zeichen, farbigem Rand und 1–5 Punkten. Überall
## derselbe Körper (an der Wabe, im Patch-Feld des Ladens, als Angebot in der Grube) und EIN Netz.
## Ursprung: Mitte auf dem Boden; Spitzen zeigen nach Bild-links/-rechts (±Z).

const SHADER := preload("res://assets/shaders/expansion_body.gdshader")
## Die EINE Größe der Kachel: jedes Maß unten ist ein Vielfaches davon.
const SIZE := 1.8
const INRADIUS := 0.8 * SIZE
const HEIGHT := 0.36 * SIZE
const FOOT := 0.12 * SIZE
const CHAMFER := 0.08 * SIZE
const FIELD := 0.64 * SIZE
## Zeichen im Einheitsquadrat (x Bild-rechts, y Bild-oben) auf diese Halbbreite gestreckt.
const SIGN_HALF := 0.38 * SIZE
const SIGN_LIFT := 0.06 * SIZE
const STROKE := 0.028 * SIZE
const DOT_RADIUS := 0.045 * SIZE
const DOT_STEP := 0.15 * SIZE
const DOT_AT := -0.47 * SIZE
const INK := Color(0.86, 0.89, 0.95)
const FIRMWARE_INK := Color(1.0, 0.86, 0.55)
const FLASH_GLOW := 2.6
const BREAK_TIME := 0.55

const BLACK := Color(0.022, 0.024, 0.03)
const DIM := Color(0.075, 0.08, 0.095)
const GOLD := Color(0.5, 0.36, 0.13)
const CODE_SATIN := 0.25
const CODE_DIM := 0.27
const CODE_GOLD := 0.67
const CODE_SELF := 0.95

var spec: Dictionary = {}
var broken := false
var _mesh: MeshInstance3D
var _material: ShaderMaterial
var _shards: Array[MeshInstance3D] = []
var _tween: Tween

## Umkreis: so weit reicht die Kachel von ihrer Mitte.
static func outer_radius() -> float:
	return INRADIUS / cos(PI / 6.0)

## spec: {lines: Array[PackedVector2Array] im Einheitsquadrat (y nach unten), color: Rand und Punkte, rarity: 0..4,
## firmware: bool}. Gebaut wird nur, wenn sich etwas ändert.
func setup(p_spec: Dictionary) -> void:
	if _mesh != null and _same(p_spec):
		return
	spec = p_spec.duplicate()
	settle_hard()
	broken = false
	if _mesh == null:
		_material = ShaderMaterial.new()
		_material.shader = SHADER
		_mesh = MeshInstance3D.new()
		_mesh.name = "Kachel"
		_mesh.material_override = _material
		_mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(_mesh)
	_mesh.mesh = build_mesh(spec)
	_mesh.visible = true
	_material.set_shader_parameter("glow", 1.0)
	_material.set_shader_parameter("fade", 1.0)

func _same(other: Dictionary) -> bool:
	return var_to_str(other) == var_to_str(spec)

func is_firmware() -> bool:
	return bool(spec.get("firmware", false))

func rarity() -> int:
	return int(spec.get("rarity", 0))

func draw_calls() -> int:
	return (1 if _mesh != null and _mesh.visible else 0) + _shards.size()

## Ruhe-Leuchten des Zeichens (1 = normal).
func set_glow(level: float) -> void:
	if _material != null:
		_material.set_shader_parameter("glow", level)

## Zeichen, Rand und Punkte blitzen auf; Rückgabe = Dauer.
func flash() -> float:
	if _material == null or broken:
		return 0.0
	_kill()
	_material.set_shader_parameter("glow", FLASH_GLOW)
	_tween = create_tween()
	_tween.tween_method(set_glow, FLASH_GLOW, 1.0, 0.5).set_ease(Tween.EASE_OUT)
	return 0.5

## Die Kachel zerbricht in sechs Keile, die auseinanderfliegen und vergehen. Rückgabe = Dauer.
func break_apart() -> float:
	if broken or _mesh == null:
		return 0.0
	_kill()
	broken = true
	_mesh.visible = false
	_material.set_shader_parameter("glow", 1.0)
	_tween = create_tween().set_parallel(true)
	for k in 6:
		var shard := MeshInstance3D.new()
		shard.name = "Splitter%d" % k
		shard.mesh = _shard_mesh(k)
		shard.material_override = _material
		shard.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(shard)
		_shards.append(shard)
		var a := deg_to_rad(30.0 + 60.0 * k)
		var out := Vector3(sin(a), 0.0, cos(a))
		var spin := Vector3(out.z, 0.0, -out.x) * (2.2 + 0.4 * (k % 3))
		_tween.tween_property(shard, "position", (out * 0.9 + Vector3(0, 0.55, 0)) * SIZE, BREAK_TIME * 0.45) \
			.set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
		_tween.tween_property(shard, "position:y", -0.6 * SIZE, BREAK_TIME * 0.55).set_delay(BREAK_TIME * 0.45) \
			.set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		_tween.tween_property(shard, "rotation", spin, BREAK_TIME)
		_tween.tween_property(shard, "scale", Vector3.ONE * 0.35, BREAK_TIME).set_ease(Tween.EASE_IN)
	_material.set_shader_parameter("fade", 1.0)
	_tween.tween_method(func(v: float) -> void: _material.set_shader_parameter("fade", v), 1.0, 0.0, BREAK_TIME) \
		.set_ease(Tween.EASE_IN)
	return BREAK_TIME

## Harter Weg: jede Fahrt am Ende. Eine zerbrochene Kachel bleibt unsichtbar.
func settle_hard() -> void:
	_kill()
	for shard in _shards:
		shard.queue_free()
	_shards.clear()
	if _material != null:
		_material.set_shader_parameter("glow", 1.0)
		_material.set_shader_parameter("fade", 0.0 if broken else 1.0)
	if _mesh != null:
		_mesh.visible = not broken

func _kill() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = null

# --- Netze -------------------------------------------------------------------------------------

static func build_mesh(p_spec: Dictionary) -> ArrayMesh:
	var b := Build.new()
	var firmware := bool(p_spec.get("firmware", false))
	var tint: Color = p_spec.get("color", Color.WHITE)
	var body_color := GOLD if firmware else DIM
	var body_code := CODE_GOLD if firmware else CODE_DIM
	b.prism(INRADIUS, INRADIUS, 0.0, FOOT, BLACK, CODE_SATIN, false)
	# Unterseite: beim Andocken steht die Kachel hochkant.
	for k in 6:
		b.tri(Vector3.ZERO, Build.hex_corner(INRADIUS, k), Build.hex_corner(INRADIUS, k + 1), Vector3.DOWN, BLACK, CODE_SATIN)
	b.prism(INRADIUS, INRADIUS, FOOT, HEIGHT - CHAMFER, body_color, body_code, false)
	b.prism(INRADIUS, INRADIUS - CHAMFER, HEIGHT - CHAMFER, HEIGHT, body_color, body_code, true)
	b.prism(FIELD, FIELD, HEIGHT, HEIGHT + 0.008, BLACK, CODE_SATIN, true)
	var top := HEIGHT + 0.014
	if firmware:
		b.hex_ring(FIELD - 0.06 * SIZE, FIELD - 0.035 * SIZE, top, tint, CODE_SELF)
		b.hex_ring(FIELD - 0.015 * SIZE, FIELD + 0.035 * SIZE, top, tint, CODE_SELF)
	else:
		b.hex_ring(FIELD - 0.005 * SIZE, FIELD + 0.045 * SIZE, top, tint, CODE_SELF)
	var lines: Array = p_spec.get("lines", [])
	if lines.is_empty():
		lines = [PackedVector2Array([Vector2(0.5, 0.2), Vector2(0.5, 0.8)]),
			PackedVector2Array([Vector2(0.2, 0.5), Vector2(0.8, 0.5)])]
	var ink := FIRMWARE_INK if firmware else INK
	for line in lines:
		var pts: Array[Vector3] = []
		for p in (line as PackedVector2Array):
			pts.append(Vector3(SIGN_LIFT + (0.5 - p.y) * 2.0 * SIGN_HALF, top + 0.004, (p.x - 0.5) * 2.0 * SIGN_HALF))
		b.stroke(pts, STROKE, ink, CODE_SELF)
	if firmware:
		var at := Vector3(DOT_AT, top + 0.004, 0.0)
		b.disc(at, 0.075 * SIZE, 4, tint, CODE_SELF)
	else:
		var n := clampi(int(p_spec.get("rarity", 0)) + 1, 1, 5)
		for k in n:
			b.disc(Vector3(DOT_AT, top + 0.004, (k - (n - 1) * 0.5) * DOT_STEP), DOT_RADIUS, 10, tint, CODE_SELF)
	return b.commit()

func _shard_mesh(k: int) -> ArrayMesh:
	var b := Build.new()
	var firmware := is_firmware()
	var c0 := Build.hex_corner(INRADIUS, k)
	var c1 := Build.hex_corner(INRADIUS, k + 1)
	var shrink := 0.94
	var pts := [Vector3.ZERO, c0 * shrink, c1 * shrink]
	b.wedge(pts, 0.0, HEIGHT, GOLD if firmware else DIM, CODE_GOLD if firmware else CODE_DIM)
	var top: Array = []
	for p in pts:
		top.append((p as Vector3) * (FIELD / INRADIUS) + Vector3(0, HEIGHT + 0.006, 0))
	b.tri(top[0], top[1], top[2], Vector3.UP, BLACK, CODE_SATIN)
	return b.commit()


## Netz-Baukasten: flache Normalen, Vertexfarbe = Grundfarbe, UV.x = Werkstoff (expansion_body.gdshader).
class Build:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var uvs := PackedVector2Array()
	var uv2s := PackedVector2Array()
	var slide := Vector2.ZERO
	var seg := 0

	## Ecke k eines Sechsecks mit Spitzen bei Bild-rechts (+Z); Winkel gegen den Uhrzeigersinn auf dem Bild.
	static func hex_corner(inradius: float, k: int) -> Vector3:
		var a := deg_to_rad(60.0 * k)
		var r := inradius / cos(PI / 6.0)
		return Vector3(sin(a) * r, 0.0, cos(a) * r)

	func tri(a: Vector3, b: Vector3, c: Vector3, outward: Vector3, color: Color, code: float) -> void:
		var n := (b - a).cross(c - a)
		if n.dot(outward) < 0.0:
			var t := b
			b = c
			c = t
			n = -n
		n = n.normalized()
		# Godot: Vorderseite im Uhrzeigersinn.
		for p in [a, c, b]:
			verts.append(p)
			normals.append(n)
			colors.append(color)
			uvs.append(Vector2(code, seg / 32.0))
			uv2s.append(slide)

	func quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, outward: Vector3, color: Color, code: float) -> void:
		tri(a, b, c, outward, color, code)
		tri(a, c, d, outward, color, code)

	## Sechseck-Stumpf von inr0 (unten, y0) nach inr1 (oben, y1); cap = Deckfläche.
	func prism(inr0: float, inr1: float, y0: float, y1: float, color: Color, code: float, cap: bool,
			center := Vector3.ZERO) -> void:
		for k in 6:
			var a0 := center + hex_corner(inr0, k) + Vector3(0, y0, 0)
			var a1 := center + hex_corner(inr0, k + 1) + Vector3(0, y0, 0)
			var b0 := center + hex_corner(inr1, k) + Vector3(0, y1, 0)
			var b1 := center + hex_corner(inr1, k + 1) + Vector3(0, y1, 0)
			var mid := (a0 + a1) * 0.5 - center
			quad(a0, a1, b1, b0, Vector3(mid.x, 0, mid.z), color, code)
			if cap:
				tri(center + Vector3(0, y1, 0), b0, b1, Vector3.UP, color, code)

	func hex_ring(inr0: float, inr1: float, y: float, color: Color, code: float, center := Vector3.ZERO) -> void:
		for k in 6:
			quad(center + hex_corner(inr0, k) + Vector3(0, y, 0), center + hex_corner(inr1, k) + Vector3(0, y, 0),
				center + hex_corner(inr1, k + 1) + Vector3(0, y, 0), center + hex_corner(inr0, k + 1) + Vector3(0, y, 0),
				Vector3.UP, color, code)

	func disc(at: Vector3, radius: float, steps: int, color: Color, code: float) -> void:
		for k in steps:
			var a0 := TAU * k / steps
			var a1 := TAU * (k + 1) / steps
			tri(at, at + Vector3(sin(a0), 0, cos(a0)) * radius, at + Vector3(sin(a1), 0, cos(a1)) * radius,
				Vector3.UP, color, code)

	## Linienzug als flaches Band mit runden Gelenken.
	func stroke(pts: Array[Vector3], half: float, color: Color, code: float) -> void:
		for i in pts.size() - 1:
			var d := pts[i + 1] - pts[i]
			if d.length() < 1e-5:
				continue
			var side := Vector3(d.z, 0, -d.x).normalized() * half
			quad(pts[i] - side, pts[i + 1] - side, pts[i + 1] + side, pts[i] + side, Vector3.UP, color, code)
		for p in pts:
			disc(p, half, 8, color, code)

	## Senkrechtes Prisma über einem Dreieck (Splitter).
	func wedge(pts: Array, y0: float, y1: float, color: Color, code: float) -> void:
		var mid: Vector3 = (pts[0] + pts[1] + pts[2]) / 3.0
		for i in 3:
			var a: Vector3 = pts[i]
			var b: Vector3 = pts[(i + 1) % 3]
			var out := (a + b) * 0.5 - mid
			quad(a + Vector3(0, y0, 0), b + Vector3(0, y0, 0), b + Vector3(0, y1, 0), a + Vector3(0, y1, 0),
				Vector3(out.x, 0, out.z), color, code)

	## Quader (Mitte, Maß).
	func box(at: Vector3, size: Vector3, color: Color, code: float) -> void:
		var h := size * 0.5
		var c := [at + Vector3(-h.x, -h.y, -h.z), at + Vector3(h.x, -h.y, -h.z), at + Vector3(h.x, -h.y, h.z),
			at + Vector3(-h.x, -h.y, h.z)]
		var t := [c[0] + Vector3(0, size.y, 0), c[1] + Vector3(0, size.y, 0), c[2] + Vector3(0, size.y, 0),
			c[3] + Vector3(0, size.y, 0)]
		quad(t[0], t[1], t[2], t[3], Vector3.UP, color, code)
		for i in 4:
			var j := (i + 1) % 4
			var out: Vector3 = (c[i] + c[j]) * 0.5 - at
			quad(c[i], c[j], t[j], t[i], Vector3(out.x, 0, out.z), color, code)

	func commit() -> ArrayMesh:
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = verts
		arrays[Mesh.ARRAY_NORMAL] = normals
		arrays[Mesh.ARRAY_COLOR] = colors
		arrays[Mesh.ARRAY_TEX_UV] = uvs
		arrays[Mesh.ARRAY_TEX_UV2] = uv2s
		var mesh := ArrayMesh.new()
		if not verts.is_empty():
			mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		return mesh
