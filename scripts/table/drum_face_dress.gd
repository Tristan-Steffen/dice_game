class_name DrumFaceDress
extends RefCounted
## Runen-Zeichen als flaches Netz, in Seiten-Koordinaten (u = Welt Z, v = Welt X).

## Ein Futhark-Zeichen als flaches Netz um den Ursprung (Zeichen-oben = Bild-oben).
static func glyph_mesh(glyph: String, size: float, wide: float, y: float) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_normal(Vector3.UP)
	_glyph(tool, glyph, Vector2.ZERO, size, wide, 0.0, y)
	return tool.commit()

## Ein Zeichen aus Rune.glyph_lines (Einheitsquadrat, y nach unten), um angle gedreht.
static func _glyph(tool: SurfaceTool, glyph: String, at: Vector2, size: float, wide: float,
		angle: float, y: float) -> void:
	for line in Rune.glyph_lines(glyph):
		for n in line.size() - 1:
			var a := (Vector2(line[n].x - 0.5, 0.5 - line[n].y) * size).rotated(angle)
			var b := (Vector2(line[n + 1].x - 0.5, 0.5 - line[n + 1].y) * size).rotated(angle)
			_segment(tool, at + a, at + b, wide, y)

static func _at(u: float, v: float, y: float) -> Vector3:
	return Vector3(v, y, u)

## Ein Dreieck nach oben (beidseitig - es ist unbeleuchtet).
static func _tri(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	for v: Vector3 in [a, b, c, a, c, b]:
		tool.add_vertex(v)

static func _segment(tool: SurfaceTool, a: Vector2, b: Vector2, wide: float, y: float) -> void:
	if a.is_equal_approx(b):
		return
	var d := (b - a).normalized()
	var n := Vector2(-d.y, d.x) * wide * 0.5
	var e := d * wide * 0.5
	var p := [a - e + n, b + e + n, b + e - n, a - e - n]
	_tri(tool, _at(p[0].x, p[0].y, y), _at(p[1].x, p[1].y, y), _at(p[2].x, p[2].y, y))
	_tri(tool, _at(p[0].x, p[0].y, y), _at(p[2].x, p[2].y, y), _at(p[3].x, p[3].y, y))
