class_name JewelParts
extends RefCounted
## Bausteine der Theke im JUWELIER-Stil: Lack, Messing, Samt und die Formen mit gekappten Ecken.
## Alle Häute tragen denselben Shader, der auch die Schubfächer abschneidet.

const SKIN_SHADER := preload("res://assets/shaders/secret_shop_skin.gdshader")
const METAL := 0
const LACQUER := 1
const VELVET := 2
const WALL := 3
const LIT := 4

const BRASS := Color(0.80, 0.60, 0.30)
const INK := Color(0.93, 0.90, 0.84)
const ENGRAVED := Color(0.86, 0.66, 0.36)
const LAMP := Color(1.0, 0.76, 0.44)
const SHEEN := Color(1.0, 0.86, 0.66)
const PLUM := Color(0.75, 0.45, 1.0)
const CORNER := 0.34
## Unter dieser Sättigung ist eine Seltenheit farblos: gewöhnliche Ware bekommt warmes Licht.
const PLAIN_SATURATION := 0.25
const PLAIN_GEM := Color(0.80, 0.82, 0.86)
const LAMP_SHARE := 0.85

static var _shared := {}

## Farben hier sind linear gemeint; der Shader liest sRGB.
static func skin(finish: int, base: Color, light := SHEEN, power := 0.0, center := Vector2.ZERO,
		half_size := Vector2(17.0, 15.0)) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = SKIN_SHADER
	material.set_shader_parameter("finish", finish)
	material.set_shader_parameter("base", base.linear_to_srgb())
	material.set_shader_parameter("light", light.linear_to_srgb())
	material.set_shader_parameter("power", power)
	material.set_shader_parameter("center", center)
	material.set_shader_parameter("half_size", half_size)
	return material

## Der Lack von Regal und Wannen: EIN Material, damit der Glanz nirgends an einer Fuge bricht.
static func lacquer() -> ShaderMaterial:
	if not _shared.has("lacquer"):
		_shared["lacquer"] = skin(LACQUER, Color(0.020, 0.019, 0.026), SHEEN, 0.085)
	return _shared["lacquer"]

static func brass() -> ShaderMaterial:
	if not _shared.has("brass"):
		_shared["brass"] = skin(METAL, BRASS)
	return _shared["brass"]

## Der Glanz mißt an der Mitte der Theke.
static func set_center(world: Vector3) -> void:
	for material: ShaderMaterial in [lacquer(), brass()]:
		material.set_shader_parameter("center", Vector2(world.x, world.z))

static func is_plain(rarity: Color) -> bool:
	return rarity.s < PLAIN_SATURATION

## Das Licht einer Wanne: warm bei gewöhnlicher Ware, sonst in der Farbe der Seltenheit.
static func lamp_for(rarity: Color) -> Color:
	return LAMP if is_plain(rarity) else LAMP.lerp(rarity, LAMP_SHARE)

static func gem_for(rarity: Color) -> Color:
	return PLAIN_GEM if is_plain(rarity) else rarity

## Rechteck mit gekappten Ecken um die Null (x = Bild-oben, y = Bild-rechts).
static func outline(size: Vector2, corner: float) -> PackedVector2Array:
	var h := size * 0.5
	var c := clampf(corner, 0.001, minf(h.x, h.y) - 0.001)
	return PackedVector2Array([Vector2(h.x, h.y - c), Vector2(h.x - c, h.y), Vector2(-h.x + c, h.y),
		Vector2(-h.x, h.y - c), Vector2(-h.x, -h.y + c), Vector2(-h.x + c, -h.y),
		Vector2(h.x - c, -h.y), Vector2(h.x, -h.y + c)])

## Platte mit gekappten Ecken und Fase, Mitte at (Bild-oben, Bild-rechts).
static func slab(host: Node3D, part: String, at: Vector2, size: Vector2, corner: float, y0: float, y1: float,
		material: Material, bevel := 0.0) -> MeshInstance3D:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var low := outline(size, corner)
	var high := outline(size - Vector2.ONE * bevel * 2.0, corner - bevel * 0.5)
	for i in low.size():
		var j := (i + 1) % low.size()
		var a := low[i] + at
		var b := low[j] + at
		var ta := high[i] + at
		var tb := high[j] + at
		var side := _outward(a, b, at)
		_quad(verts, normals, _up(a, y0), _up(b, y0), _up(b, y1 - bevel), _up(a, y1 - bevel), side)
		if bevel > 0.0:
			_quad(verts, normals, _up(a, y1 - bevel), _up(b, y1 - bevel), _up(tb, y1), _up(ta, y1),
				(side + Vector3.UP).normalized())
		verts.append_array(PackedVector3Array([_up(at, y1), _up(ta, y1), _up(tb, y1)]))
		normals.append_array(PackedVector3Array([Vector3.UP, Vector3.UP, Vector3.UP]))
	return _mesh(host, part, verts, normals, material)

## Ring zwischen zwei Umrissen samt Außen- und Innenwand; das Innere darf versetzt sitzen.
static func hoop(host: Node3D, part: String, at: Vector2, outer: Vector2, outer_corner: float, inner_at: Vector2,
		inner: Vector2, inner_corner: float, y0: float, y1: float, material: Material) -> MeshInstance3D:
	var verts := PackedVector3Array()
	var normals := PackedVector3Array()
	var out := outline(outer, outer_corner)
	var hole := outline(inner, inner_corner)
	for i in out.size():
		var j := (i + 1) % out.size()
		var a := out[i] + at
		var b := out[j] + at
		var ha := hole[i] + inner_at
		var hb := hole[j] + inner_at
		_quad(verts, normals, _up(a, y1), _up(b, y1), _up(hb, y1), _up(ha, y1), Vector3.UP)
		_quad(verts, normals, _up(a, y0), _up(b, y0), _up(b, y1), _up(a, y1), _outward(a, b, at))
		_quad(verts, normals, _up(ha, y0), _up(hb, y0), _up(hb, y1), _up(ha, y1), -_outward(ha, hb, inner_at))
	return _mesh(host, part, verts, normals, material)

## Der Stein der Seltenheit: eine kleine Raute auf dem Schild.
static func gem(host: Node3D, part: String, at: Vector3, radius: float, material: Material) -> MeshInstance3D:
	var node := StationParts.cyl(host, part, radius, 0.1, at, material, 4)
	(node.mesh as CylinderMesh).top_radius = radius * 0.62
	return node

static func _up(p: Vector2, y: float) -> Vector3:
	return Vector3(p.x, y, p.y)

static func _outward(a: Vector2, b: Vector2, mid: Vector2) -> Vector3:
	var out := (b - a).orthogonal().normalized()
	if out.dot((a + b) * 0.5 - mid) < 0.0:
		out = -out
	return Vector3(out.x, 0.0, out.y)

static func _quad(verts: PackedVector3Array, normals: PackedVector3Array, a: Vector3, b: Vector3, c: Vector3,
		d: Vector3, normal: Vector3) -> void:
	for p: Vector3 in [a, b, c, a, c, d]:
		verts.append(p)
		normals.append(normal)

static func _mesh(host: Node3D, part: String, verts: PackedVector3Array, normals: PackedVector3Array,
		material: Material) -> MeshInstance3D:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_NORMAL] = normals
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var node := MeshInstance3D.new()
	node.name = part
	node.mesh = mesh
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	host.add_child(node)
	return node
