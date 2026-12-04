class_name DrumFaceDress
extends RefCounted
## Die SEITE einer Walzen-Scheibe sagt ihre SORTE (Spieler-Wahl „F“ 2026-12-04 aus
## tools/blender_drum_keyed_variants.py): eine GEKEYTE Mulde im Umriß ihres Datenträgers samt
## Einlage in getöntem Metall, eine leise GRAVUR im Muldengrund, das Sortenwort und eine
## LICHTKANTE mit eigenem Rhythmus. Gebaut in Seiten-Koordinaten (u längs der Achse = Welt Z,
## v quer = Welt X, Bild-oben +); je Material EIN Netz je Seite.

## Die Mulde sitzt so weit innerhalb der Karte, ihre Einlage ist so breit (Entwurfs-Maß).
const POCKET_INSET := 0.14
const RING := 0.06
## Entwurfs-Kante: an ihr messen alle Gravur-Maße (k = Kante / BLEND_SIDE).
const BLEND_SIDE := 3.46 * 1.12
const POCKET := Color(0.006, 0.007, 0.01)
const ETCH := 0.35
const WORDS := ["ZAHL", "MATERIAL", "RUNEN", "SONDER"]
const ARC_STEPS := 6

static var _materials := {}

## Der Umriß der Mulde je Sorte (rank), um g gewachsen: Punkte (u, v) gegen den Uhrzeigersinn.
static func outline(rank: int, hx: float, hy: float, k: float, g := 0.0) -> PackedVector2Array:
	var x := hx + g
	var y := hy + g
	var pts := PackedVector2Array()
	match rank:
		0:
			# Zahl: die gekappte Ecke der Lochkarte oben links.
			var c := 0.5 * k
			pts.append_array([Vector2(-x + c, y), Vector2(x, y), Vector2(x, -y), Vector2(-x, -y),
				Vector2(-x, y - c)])
		1:
			var c := 0.32 * k
			pts.append_array([Vector2(-x + c, y), Vector2(x - c, y), Vector2(x, y - c),
				Vector2(x, -y + c), Vector2(x - c, -y), Vector2(-x + c, -y), Vector2(-x, -y + c),
				Vector2(-x, y - c)])
		2:
			var r := 0.55 * k
			pts.append_array(_arc(Vector2(x - r, y - r), r, 0.0, PI * 0.5))
			pts.append_array(_arc(Vector2(-x + r, y - r), r, PI * 0.5, PI))
			pts.append_array(_arc(Vector2(-x + r, -y + r), r, PI, PI * 1.5))
			pts.append_array(_arc(Vector2(x - r, -y + r), r, PI * 1.5, TAU))
		_:
			# Sonder: eckig, an der rechten Stirn der Kontakt-Schlüssel (Zunge mit Kerbe).
			var t := 0.1 * k
			var a := 0.9 * k + g
			var b := 0.18 * k - g
			pts.append_array([Vector2(-x, y), Vector2(x, y), Vector2(x, a), Vector2(x + t, a),
				Vector2(x + t, b), Vector2(x, b), Vector2(x, -b), Vector2(x + t, -b),
				Vector2(x + t, -a), Vector2(x, -a), Vector2(x, -y), Vector2(-x, -y)])
	return pts

static func _arc(c: Vector2, r: float, a0: float, a1: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i in ARC_STEPS + 1:
		var a := lerpf(a0, a1, float(i) / float(ARC_STEPS))
		pts.append(c + Vector2(cos(a), sin(a)) * r)
	return pts

## Baut Mulde, Einlage, Gravur und Wort auf den Muldengrund (Höhe floor_y) und die
## Lichtkante auf die vordere Rundung; gibt das Material der Lichtkante zurück (der
## Schreiber der Scheibe stellt ihr Licht).
static func build(face: Node3D, rank: int, geo: Dictionary) -> StandardMaterial3D:
	var k: float = geo["k"]
	var hx: float = geo["hx"]
	var hy: float = geo["hy"]
	var y: float = geo["floor_y"]
	var tint := DrumView.rank_tint(rank)
	var batch := {}
	var inner := outline(rank, hx, hy, k)
	_ring(_tool(batch, _inlay(rank)), inner, outline(rank, hx, hy, k, RING * k), y + 0.002)
	_fan(_tool(batch, _flat("pocket", POCKET)), inner, y + 0.003)
	_etch(face, batch, rank, tint, hx, hy, k, y + 0.005)
	_commit(face, batch)
	StationParts.label(face, "Sortenwort", WORDS[rank],
		_at(hx - 0.75 * k, hy - 0.28 * k, y + 0.006), 0.2 * k, _lit(tint, 0.5))
	var strip := StationParts.lit(Color.BLACK)
	_build_strip(face, rank, geo, strip)
	return strip

# --- Die GRAVUR je Sorte ------------------------------------------------------------------------

static func _etch(face: Node3D, batch: Dictionary, rank: int, tint: Color, hx: float, hy: float,
		k: float, y: float) -> void:
	var etch := _tool(batch, _flat("etch%d_%.2f" % [rank, ETCH], _lit(tint, ETCH)))
	match rank:
		0:
			# Lochraster mit Spaltenziffern, die Eckmarke an der gekappten Ecke.
			for c in 14:
				for r in 5:
					if (c * 7 + r * 3) % 5 in [0, 2]:
						_rect(etch, Vector2(-1.95 + c * 0.3, -0.7 + r * 0.3) * k,
							Vector2(0.07, 0.11) * k, y)
			for c in range(0, 14, 2):
				StationParts.label(face, "Ziffer%d" % c, "%d" % (c >> 1),
					_at(-1.95 * k + c * 0.3 * k, -1.1 * k, y + 0.001), 0.16 * k, _lit(tint, 0.22))
			var bright := _tool(batch, _flat("etch0_0.80", _lit(tint, 0.8)))
			_rect(bright, Vector2(-hx + 0.62 * k, hy - 0.2 * k), Vector2(0.3, 0.05) * k, y)
		1:
			# Zwei Spulenringe mit gezahnten Naben, der Bandweg, vier Roségold-Schrauben.
			for x: float in [-1.35, 1.35]:
				var c := Vector2(x, 0.05) * k
				_annulus(etch, c, 0.62 * k, 0.66 * k, y)
				_annulus(etch, c, 0.2 * k, 0.25 * k, y)
				for t in 6:
					var a := float(t) * TAU / 6.0
					_rect(etch, c + Vector2(cos(a), sin(a)) * 0.2 * k, Vector2(0.06, 0.06) * k, y)
			_rect(etch, Vector2(0.0, -0.62) * k, Vector2(2.7, 0.04) * k, y)
			_rect(etch, Vector2(-1.35, -0.6) * k, Vector2(0.04, 0.05) * k, y)
			var rose := _tool(batch, DataCellView.neutral_material("Rose"))
			for sx: float in [-1.0, 1.0]:
				for sy: float in [-1.0, 1.0]:
					_rect(rose, Vector2(sx * (hx - 0.35 * k), sy * (hy - 0.32 * k)),
						Vector2(0.1, 0.1) * k, y)
		2:
			# Ein Kranz aus zwölf Futhark-Zeichen um die umkreiste Mitte.
			var glyphs := Rune.all_glyphs()
			for i in 12:
				var a := float(i) * TAU / 12.0
				var at := Vector2(1.05 * cos(a) * 1.5, 0.05 + 1.05 * sin(a) * 0.95) * k
				_glyph(etch, glyphs[i % glyphs.size()], at, 0.17 * k, 0.035 * k, a - PI * 0.5, y)
			_annulus(etch, Vector2(0.0, 0.05) * k, 0.42 * k, 0.45 * k, y)
			var bright := _tool(batch, _flat("etch2_0.60", _lit(tint, 0.6)))
			_glyph(bright, glyphs[3 % glyphs.size()], Vector2(0.0, 0.05) * k, 0.3 * k, 0.05 * k,
				0.0, y)
		_:
			# Chip-Umriß mit Beinchen, vier Bahnen zu Gold-Pads an der Schlüssel-Kerbe.
			var chip := Vector2(-0.9, 0.05) * k
			var outer := Vector2(1.3, 1.3) * k
			var band := (outer - Vector2(1.18, 1.18) * k) * 0.5
			_rect(etch, chip + Vector2(0.0, (outer.y - band.y) * 0.5), Vector2(outer.x, band.y), y)
			_rect(etch, chip - Vector2(0.0, (outer.y - band.y) * 0.5), Vector2(outer.x, band.y), y)
			_rect(etch, chip + Vector2((outer.x - band.x) * 0.5, 0.0), Vector2(band.x, outer.y), y)
			_rect(etch, chip - Vector2((outer.x - band.x) * 0.5, 0.0), Vector2(band.x, outer.y), y)
			for leg in 7:
				for s: float in [-1.0, 1.0]:
					_rect(etch, chip + Vector2((leg - 3) * 0.17, s * 0.75) * k,
						Vector2(0.06, 0.16) * k, y)
			var gold := _tool(batch, DataCellView.neutral_material("Gold"))
			var ends: Array[float] = [-0.7, -0.35, 0.45, 0.8]
			for n in ends.size():
				var row := 0.05 + (float(n) - 1.5) * 0.3
				var pts := [Vector2(-0.25, row) * k, Vector2(0.6, row) * k,
					Vector2(1.2 * k, ends[n] * k), Vector2(hx - 0.1 * k, ends[n] * k)]
				for p in 3:
					_segment(etch, pts[p], pts[p + 1], 0.04 * k, y)
				_rect(gold, Vector2(hx - 0.12 * k, ends[n] * k), Vector2(0.14, 0.14) * k, y + 0.001)

## Ein Zeichen aus Rune.glyph_lines (Einheitsquadrat, y nach unten), um angle gedreht.
static func _glyph(tool: SurfaceTool, glyph: String, at: Vector2, size: float, wide: float,
		angle: float, y: float) -> void:
	for line in Rune.glyph_lines(glyph):
		for n in line.size() - 1:
			var a := (Vector2(line[n].x - 0.5, 0.5 - line[n].y) * size).rotated(angle)
			var b := (Vector2(line[n + 1].x - 0.5, 0.5 - line[n + 1].y) * size).rotated(angle)
			_segment(tool, at + a, at + b, wide, y)

# --- Die LICHTKANTE mit eigenem Takt ------------------------------------------------------------

## Auf der vorderen oberen Rundung (Bild-unten): je Sorte ihr Takt, EIN Netz.
static func _build_strip(face: Node3D, rank: int, geo: Dictionary, material: Material) -> void:
	var k: float = geo["k"]
	var w: float = geo["strip_len"]
	var top: float = geo["top"]
	var r: float = geo["radius"]
	var dir := Vector2(-1.0, 1.0).normalized()
	var at := Vector2(-(top - r), top - r) + dir * (r + 0.004)
	var normal := Vector3(dir.x, dir.y, 0.0)
	var tangent := Vector3(dir.y, -dir.x, 0.0) * -1.0
	var items: Array = []
	match rank:
		0:
			for i in 16:
				items.append([-w * 0.5 + 0.16 * k + float(i) * (w - 0.32 * k) / 15.0, 0.2 * k, 0.07 * k, 0.0])
		1:
			for s: float in [-1.0, 1.0]:
				items.append([s * (w * 0.25 + 0.12 * k), w * 0.5 - 0.5 * k, 0.07 * k, 0.0])
				items.append([s * 0.18 * k, 0.12 * k, 0.12 * k, 0.0])
		2:
			var seg := (w - 0.6 * k) / 3.0
			for i in 3:
				items.append([-w * 0.5 + seg * 0.5 + float(i) * (seg + 0.3 * k), seg, 0.07 * k, 0.0])
			for i in 2:
				items.append([-w * 0.5 + seg + 0.15 * k + float(i) * (seg + 0.3 * k),
					0.12 * k, 0.12 * k, PI * 0.25])
		_:
			for i in 30:
				items.append([-w * 0.5 + float(i) * w / 29.0, 0.05 * k, 0.11 * k, 0.0])
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var origin := Vector3(at.x, at.y, 0.0)
	for item: Array in items:
		var half := Vector2(float(item[1]), float(item[2])) * 0.5
		var corners: Array[Vector2] = [Vector2(-half.x, -half.y), Vector2(half.x, -half.y),
			Vector2(half.x, half.y), Vector2(-half.x, half.y)]
		var pts: Array[Vector3] = []
		for c in corners:
			var q := c.rotated(float(item[3]))
			pts.append(origin + Vector3.BACK * (float(item[0]) + q.x) + tangent * q.y)
		_quad3(tool, pts, normal)
	var node := MeshInstance3D.new()
	node.name = "Lichtkante"
	node.mesh = tool.commit()
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	face.add_child(node)

# --- Flache Bausteine ---------------------------------------------------------------------------

static func _at(u: float, v: float, y: float) -> Vector3:
	return Vector3(v, y, u)

static func _tool(batch: Dictionary, material: Material) -> SurfaceTool:
	if not batch.has(material):
		var tool := SurfaceTool.new()
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		tool.set_normal(Vector3.UP)
		batch[material] = tool
	return batch[material]

static func _commit(face: Node3D, batch: Dictionary) -> void:
	var i := 0
	for material: Material in batch:
		var node := MeshInstance3D.new()
		node.name = "Seitenbild%d" % i
		node.mesh = (batch[material] as SurfaceTool).commit()
		node.material_override = material
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		face.add_child(node)
		i += 1

## Ein Dreieck nach oben (beidseitig - es ist unbeleuchtet).
static func _tri(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	for v: Vector3 in [a, b, c, a, c, b]:
		tool.add_vertex(v)

static func _quad3(tool: SurfaceTool, pts: Array[Vector3], normal: Vector3) -> void:
	tool.set_normal(normal)
	_tri(tool, pts[0], pts[1], pts[2])
	_tri(tool, pts[0], pts[2], pts[3])

static func _rect(tool: SurfaceTool, center: Vector2, size: Vector2, y: float) -> void:
	var h := size * 0.5
	var a := _at(center.x - h.x, center.y - h.y, y)
	var b := _at(center.x + h.x, center.y - h.y, y)
	var c := _at(center.x + h.x, center.y + h.y, y)
	var d := _at(center.x - h.x, center.y + h.y, y)
	_tri(tool, a, b, c)
	_tri(tool, a, c, d)

static func _segment(tool: SurfaceTool, a: Vector2, b: Vector2, wide: float, y: float) -> void:
	if a.is_equal_approx(b):
		return
	var d := (b - a).normalized()
	var n := Vector2(-d.y, d.x) * wide * 0.5
	var e := d * wide * 0.5
	var p := [a - e + n, b + e + n, b + e - n, a - e - n]
	_tri(tool, _at(p[0].x, p[0].y, y), _at(p[1].x, p[1].y, y), _at(p[2].x, p[2].y, y))
	_tri(tool, _at(p[0].x, p[0].y, y), _at(p[2].x, p[2].y, y), _at(p[3].x, p[3].y, y))

static func _fan(tool: SurfaceTool, pts: PackedVector2Array, y: float) -> void:
	var c := _at(0.0, 0.0, y)
	for i in pts.size():
		var a := pts[i]
		var b := pts[(i + 1) % pts.size()]
		_tri(tool, c, _at(a.x, a.y, y), _at(b.x, b.y, y))

static func _ring(tool: SurfaceTool, inner: PackedVector2Array, outer: PackedVector2Array,
		y: float) -> void:
	for i in inner.size():
		var j := (i + 1) % inner.size()
		var a := _at(inner[i].x, inner[i].y, y)
		var b := _at(inner[j].x, inner[j].y, y)
		var c := _at(outer[j].x, outer[j].y, y)
		var d := _at(outer[i].x, outer[i].y, y)
		_tri(tool, a, b, c)
		_tri(tool, a, c, d)

static func _annulus(tool: SurfaceTool, center: Vector2, r0: float, r1: float, y: float) -> void:
	var steps := 40
	for i in steps:
		var a0 := float(i) / float(steps) * TAU
		var a1 := float(i + 1) / float(steps) * TAU
		var p := [center + Vector2(cos(a0), sin(a0)) * r0, center + Vector2(cos(a1), sin(a1)) * r0,
			center + Vector2(cos(a1), sin(a1)) * r1, center + Vector2(cos(a0), sin(a0)) * r1]
		_tri(tool, _at(p[0].x, p[0].y, y), _at(p[1].x, p[1].y, y), _at(p[2].x, p[2].y, y))
		_tri(tool, _at(p[0].x, p[0].y, y), _at(p[2].x, p[2].y, y), _at(p[3].x, p[3].y, y))

# --- Geteilte Materialien je Sorte --------------------------------------------------------------

static func _flat(key: String, color: Color) -> StandardMaterial3D:
	if not _materials.has(key):
		_materials[key] = StationParts.lit(color)
	return _materials[key]

## Die Einlage: Metall, zur Sortenfarbe getönt.
static func _inlay(rank: int) -> Material:
	var key := "inlay%d" % rank
	if not _materials.has(key):
		var c := DrumView.rank_tint(rank)
		_materials[key] = StationParts.steel(
			Color(0.25 + c.r * 0.6, 0.25 + c.g * 0.6, 0.25 + c.b * 0.6), 0.3)
	return _materials[key]

static func _lit(tint: Color, energy: float) -> Color:
	return Color(tint.r * energy, tint.g * energy, tint.b * energy, 1.0)
