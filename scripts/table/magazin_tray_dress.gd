class_name MagazinTrayDress
## Die Magazin-Trays im Stil der LACK-WALZE (Spieler-Wahl 2026-12-04, docs/plan_magazin_lack.md):
## Lamellen, Fassung und Leiste in Klavierlack, je Platz die Seite seiner Sorte aus
## DrumFaceDress, auf der Leiste rechts das Gerät-Detail der Sorte. Reine Bauregeln:
## ShelfStackView ruft sie, Maße kommen in Welt. Emission bleibt unter der Bloom-Schwelle.

const ZAHL := 0
const MATERIAL := 1
const RUNE := 2
const SONDER := 3

## Die Fassung auf dem Filz: so hoch, so weit greift sie über die Lochkante (sie deckt
## die Schnittkante wie ein Kragen) und so tief reicht ihre Lippe darunter.
const FRAME_H := 0.028
const OVERHANG := 0.05
const LIP_DROP := 0.05
## Die Stahl-Fase an der Lochkante: so breit, so dick.
const BEVEL := 0.09
const BEVEL_H := 0.006
## Die LEISTE im unteren Band: Anteil der Bandhöhe, Abstand zur Lochkante, Höhe; oben ihre
## Lichtlinie in der Sortenfarbe.
const BAR_SHARE := 0.7
const BAR_INSET := 0.13
const BAR_H := 0.036
const BAR_LINE := 0.05
const BAR_LINE_H := 0.004
const BAR_ENERGY := 0.5
const BAR_HIGHLIGHT_ENERGY := 1.1
const BAR_FONT := 64
const BAR_TEXT_SHARE := 0.62
const BAR_TEXT_LIFT := 0.003
const BAR_TEXT_DROP := 0.05
## Das Gerät-Detail rechts auf der Leiste (Entwurf B): Abstand seiner Ränder vom rechten Ende.
const GEAR_FAR := 3.6
const GEAR_NEAR := 0.4
## Die Rollschiene: Rinne und Schieber, Anteile der Schienenbreite.
const RAIL_GROOVE_SHARE := 0.42
const RAIL_THUMB_SHARE := 0.66
## Der Schieber ist ein Knopf: nie kürzer als das (Welt), mit Griffrillen.
const RAIL_THUMB_MIN := 0.34
const RAIL_THUMB_ENERGY := 0.95
const RAIL_THUMB_DIM := 0.32
## Die LICHTKANTE je Platz: belegt in der Kartenfarbe wie auf der Walze, leer schwach.
const STRIP_ON := DrumView.EDGE_ON
const STRIP_EMPTY := 0.2
## Die Gravur liegt im Tray leiser als auf der Walze - viele leere Mulden nebeneinander.
const ETCH_GAIN := 0.6

## Rinne und Achsen im Inneren; Wand und Lichtlinie der Grube.
const INSIDE_ALBEDO := Color(0.03, 0.03, 0.036)
const INSIDE_GLOW := Color(0.05, 0.05, 0.06)
const WALL_ALBEDO := Color(0.022, 0.022, 0.028)
const GLOW_SHARE := 0.55

const STEEL := Color(0.62, 0.65, 0.68)
const GOLD := Color(0.86, 0.66, 0.28)
const BASALT := Color(0.035, 0.036, 0.04)
const GLYPH_ENERGY := 0.6
## Der Kristall der Material-Leiste: Fase, Grat und seine Gitterpunkte (Anteile der Halbmaße).
const CRYSTAL_CHAMFER := 0.08
const CRYSTAL_CREST := Color(0.92, 0.82, 0.9)
const CRYSTAL_DOTS := [Vector2(-0.4, -0.7), Vector2(0.3, -0.45), Vector2(-0.1, -0.2),
	Vector2(0.45, 0.05), Vector2(-0.35, 0.3), Vector2(0.15, 0.55), Vector2(-0.2, 0.8)]

static var _materials := {}

## Die Sortenfarbe eines Trays.
static func tint(column: int) -> Color:
	return PackDrawerView.COLORS.get(Pack.SHELF_ORDER[clampi(column, 0, 3)], PackDrawerView.GOLD)

## Der KLAVIERLACK der Walze - Lamellen, Schienenbett, Fassung und Leiste teilen ihn.
static func lacquer() -> ShaderMaterial:
	if not _materials.has("lacquer"):
		var material := ShaderMaterial.new()
		material.shader = DrumView.LACQUER_SHADER
		_materials["lacquer"] = material
	return _materials["lacquer"]

## Die Stahl-Linie des Scharniers an der Oberkante jeder Lamelle.
static func hinge_material() -> StandardMaterial3D:
	return _flat("hinge", STEEL, 0.45, 0.85, 0.25)

## Das Licht der Lichtkante eines Platzes - je Platz ein eigenes, unbeleuchtet.
static func strip_material() -> StandardMaterial3D:
	return StationParts.lit(Color.BLACK)

## Der EINE Schreiber ihres Lichts: belegt die Kartenfarbe, leer schwach die Sortenfarbe.
static func write_strip(material: StandardMaterial3D, card: Color, filled: bool,
		column: int) -> void:
	var color := card if filled else tint(column)
	var energy := STRIP_ON if filled else STRIP_EMPTY
	material.albedo_color = Color(color.r * energy, color.g * energy, color.b * energy, 1.0)

## Der Stahl der Führungsschienen des Schiebers.
static func rail_steel() -> StandardMaterial3D:
	return _flat("rail_steel", STEEL, 0.14, 0.85, 0.25)

## Die Griffrillen des Schiebers.
static func grip_material() -> StandardMaterial3D:
	return _flat("rail_grip", Color(0.03, 0.03, 0.035), 0.2, 0.2, 0.7)

## Die Wand und die Lichtlinie der Grube (PackPitView): dunkel, die Linie in der Sorte.
static func wall_color(_column: int) -> Color:
	return WALL_ALBEDO

static func glow_color(column: int) -> Color:
	return tint(column) * GLOW_SHARE

static func _flat(kind: String, color: Color, energy: float, metallic := 0.3,
		roughness := 0.5) -> StandardMaterial3D:
	if not _materials.has(kind):
		_materials[kind] = TableProps.metal(color, color, energy, metallic, roughness)
	return _materials[kind]

## Die Rinne der Rollschiene.
static func groove_material(_column := 0) -> StandardMaterial3D:
	return _flat("groove", INSIDE_ALBEDO * 0.35, 0.3, 0.0, 0.9)

## Der SCHIEBER der Rollschiene: Sortenfarbe; ein eigenes Material je Tray (er dimmt).
static func thumb_material(column: int) -> StandardMaterial3D:
	var color := tint(column)
	return TableProps.metal(color * 0.4, color, RAIL_THUMB_ENERGY, 0.0, 0.5)

# --- Die FASSUNG ----------------------------------------------------------------

## Baut die Fassung eines Trays unter host (Mitte = Lochmitte auf dem Glas, +X Bild-oben,
## +Z Bild-rechts): hole = Lochmaß (x längs, y quer), margins = (Seite, oben, unten).
## Gibt die Leiste zurück: {"bar", "label", "material" (ihre Lichtlinie)}.
static func build_frame(host: Node3D, column: int, hole: Vector2, margins: Vector3) -> Dictionary:
	var c := clampi(column, 0, 3)
	var inner := Rect2(-hole * 0.5 + Vector2.ONE * OVERHANG, hole - Vector2.ONE * OVERHANG * 2.0)
	var outer := Rect2(Vector2(-hole.x * 0.5 - margins.z, -hole.y * 0.5 - margins.x),
		Vector2(hole.x + margins.y + margins.z, hole.y + margins.x * 2.0))
	_ring(host, inner, outer, 0.0, lacquer())
	_build_bevel(host, inner)
	var parts := _build_bar(host, c, hole, margins)
	_build_gear(host, c, parts["bar"] as MeshInstance3D)
	return parts

## Die STAHL-FASE rings um die Lochkante, flach auf dem Lack.
static func _build_bevel(host: Node3D, inner: Rect2) -> void:
	var steel := _flat("bevel", STEEL, 0.3, 0.85, 0.25)
	var y := FRAME_H + BEVEL_H * 0.5
	var size := inner.size + Vector2.ONE * BEVEL * 2.0
	for side in 2:
		var dir := float(side) * 2.0 - 1.0
		TableProps.box(host, "FaseX%d" % side, Vector3(BEVEL, BEVEL_H, size.y),
			Vector3(dir * (inner.size.x + BEVEL) * 0.5, y, inner.get_center().y), steel)
		TableProps.box(host, "FaseZ%d" % side, Vector3(inner.size.x, BEVEL_H, BEVEL),
			Vector3(inner.get_center().x, y, dir * (inner.size.y + BEVEL) * 0.5), steel)

## Der RING um das Loch: vier Streifen, auf Wunsch mit runden Außenecken; die Lippe
## greift unter das Glas und deckt die Schnittkante.
static func _ring(host: Node3D, inner: Rect2, outer: Rect2, rounding: float,
		material: Material) -> void:
	var y := (FRAME_H - LIP_DROP) * 0.5
	var high := FRAME_H + LIP_DROP
	var r := clampf(rounding, 0.0, minf(outer.end.x - inner.end.x, inner.position.y - outer.position.y))
	# Oben und unten über die volle Breite (ohne die runden Ecken), links und rechts dazwischen.
	TableProps.box(host, "FassungOben", Vector3(outer.end.x - inner.end.x, high,
		outer.size.y - r * 2.0), Vector3((inner.end.x + outer.end.x) * 0.5, y,
		outer.get_center().y), material)
	var low_r := clampf(rounding, 0.0, inner.position.x - outer.position.x)
	TableProps.box(host, "FassungUnten", Vector3(inner.position.x - outer.position.x, high,
		outer.size.y - low_r * 2.0), Vector3((outer.position.x + inner.position.x) * 0.5, y,
		outer.get_center().y), material)
	for side in 2:
		var dir := float(side) * 2.0 - 1.0
		var width := inner.position.y - outer.position.y
		TableProps.box(host, "FassungSeite%d" % side, Vector3(inner.size.x, high, width),
			Vector3(inner.get_center().x, y, dir * (outer.size.y * 0.5 - width * 0.5)), material)
		# Die Ecken: ein Füllstück bis zur Rundung, darauf ein Zylinder - er steht eine Spur
		# tiefer, sonst stritten zwei gleich hohe Deckflächen im Tiefenpuffer.
		for end in 2:
			var radius := r if end == 1 else low_r
			if radius <= 0.001:
				continue
			var x_edge := outer.end.x if end == 1 else outer.position.x
			var x_inner := inner.end.x if end == 1 else inner.position.x
			var sx := 1.0 if end == 1 else -1.0
			var z_edge := dir * outer.size.y * 0.5
			var fill := absf(x_edge - x_inner) - radius
			if fill > 0.001:
				TableProps.box(host, "Eckfuell%d%d" % [side, end], Vector3(fill, high, radius),
					Vector3(x_inner + sx * fill * 0.5, y, z_edge - dir * radius * 0.5), material)
			var corner := MeshInstance3D.new()
			corner.name = "Ecke%d%d" % [side, end]
			var cyl := CylinderMesh.new()
			cyl.top_radius = radius
			cyl.bottom_radius = radius
			cyl.height = high - 0.002
			cyl.radial_segments = 20
			corner.mesh = cyl
			corner.material_override = material
			corner.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			corner.position = Vector3(x_edge - sx * radius, y - 0.001, z_edge - dir * radius)
			host.add_child(corner)

## Die LEISTE im unteren Band: dunkler Lack, oben eine Lichtlinie in der Sortenfarbe, darauf
## Name und Zahl (ShelfStackView schreibt Text und Hervorhebung).
static func _build_bar(host: Node3D, column: int, hole: Vector2, margins: Vector3) -> Dictionary:
	var color := tint(column)
	var high := margins.z * BAR_SHARE
	var wide := hole.y - OVERHANG * 2.0
	var x := -hole.x * 0.5 - BAR_INSET - high * 0.5
	var bar := TableProps.box(host, "Leiste", Vector3(high, BAR_H, wide),
		Vector3(x, BAR_H * 0.5, 0.0), lacquer())
	var material := StandardMaterial3D.new()
	material.albedo_color = color * 0.2
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = BAR_ENERGY
	material.roughness = 0.4
	TableProps.box(host, "Lichtlinie", Vector3(BAR_LINE, BAR_LINE_H, wide - 0.6),
		Vector3(x + high * 0.5 - BAR_LINE * 2.0, BAR_H + BAR_LINE_H * 0.5, 0.0), material)
	var label := Label3D.new()
	label.name = "Aufschrift"
	label.font_size = BAR_FONT
	# Flach auf der Leiste, die Schrift läuft Bild-rechts (Welt +Z).
	label.transform.basis = Basis(Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 1, 0))
	label.pixel_size = high * BAR_TEXT_SHARE / (float(BAR_FONT) * 0.72)
	label.position = Vector3(x - BAR_TEXT_DROP, BAR_H + BAR_TEXT_LIFT, 0.0)
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.outline_size = 14
	label.outline_modulate = Color(0.01, 0.01, 0.015)
	label.modulate = color
	label.shaded = false
	host.add_child(label)
	return {"bar": bar, "label": label, "material": material}

## Das GERÄT-DETAIL der Sorte rechts auf der Leiste, flach (nichts höher als RIM_H): Zahl zehn
## gestanzte Stahl-Löcher, Material ein liegender Kristall, Runen drei Basalt-Steine mit Zeichen,
## Sonder eine goldene Kontaktleiste.
static func _build_gear(host: Node3D, column: int, bar: MeshInstance3D) -> void:
	var x := bar.position.x - BAR_TEXT_DROP
	var right := ((bar.mesh as BoxMesh).size.z) * 0.5
	var left := right - GEAR_FAR
	var y := BAR_H
	match column:
		ZAHL:
			var steel := _flat("gear_steel", STEEL, 0.35, 0.85, 0.3)
			var dark := _flat("gear_hole", Color(0.005, 0.005, 0.008), 0.0, 0.0, 0.9)
			for i in 10:
				var z := left + 0.2 + float(i) * 0.32
				TableProps.box(host, "LeistenLoch%d" % i, Vector3(0.2, 0.004, 0.14),
					Vector3(x, y + 0.002, z), steel)
				TableProps.box(host, "LeistenLochGrund%d" % i, Vector3(0.14, 0.004, 0.08),
					Vector3(x, y + 0.005, z), dark)
		MATERIAL:
			# Ein liegender Kristall: gefaster Glasblock, Facetten-Grat, ein paar Gitterpunkte.
			var center := right - GEAR_NEAR - 1.4
			var size := Vector2(0.4, 2.2)
			var glass := ShaderMaterial.new()
			glass.shader = DataCellView.CRYSTAL_GLASS
			_crystal(host, "LeistenKristall", size, CRYSTAL_CHAMFER, 0.012,
				Vector3(x, y, center), glass)
			var crest := _flat("gear_crest", CRYSTAL_CREST, 0.8, 0.0, 0.1)
			_place_mesh(host, "LeistenFacette", _crystal_ring(size + Vector2(0.03, 0.03),
				size - Vector2(0.03, 0.03), CRYSTAL_CHAMFER + 0.01, CRYSTAL_CHAMFER - 0.01, 0.002),
				Vector3(x, y + 0.011, center), crest)
			var c := tint(MATERIAL)
			var dot := StationParts.lit(Color(c.r * GLYPH_ENERGY, c.g * GLYPH_ENERGY,
				c.b * GLYPH_ENERGY))
			for i in CRYSTAL_DOTS.size():
				var d: Vector2 = CRYSTAL_DOTS[i]
				TableProps.box(host, "LeistenPunkt%d" % i, Vector3(0.035, 0.002, 0.035),
					Vector3(x + d.x * size.x * 0.5, y + 0.006, center + d.y * size.y * 0.5), dot)
		RUNE:
			var stone := TableProps.metal(BASALT, BASALT, 0.3, 0.0, 0.15)
			var glyphs := Rune.all_glyphs()
			var tint_color := tint(RUNE)
			var glow := StationParts.lit(Color(tint_color.r * GLYPH_ENERGY,
				tint_color.g * GLYPH_ENERGY, tint_color.b * GLYPH_ENERGY))
			for i in 3:
				var z := left + 0.2 + float(i) * 0.62
				TableProps.box(host, "LeistenStein%d" % i, Vector3(0.4, 0.008, 0.46),
					Vector3(x, y + 0.004, z), stone)
				var mark := MeshInstance3D.new()
				mark.name = "LeistenZeichen%d" % i
				mark.mesh = DrumFaceDress.glyph_mesh(glyphs[i % glyphs.size()], 0.26, 0.035, 0.0)
				mark.material_override = glow
				mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				mark.position = Vector3(x, y + 0.0095, z)
				host.add_child(mark)
		_:
			var gold := _flat("gear_gold", GOLD, 0.35, 0.9, 0.3)
			for i in 10:
				TableProps.box(host, "LeistenKontakt%d" % i, Vector3(0.36, 0.006, 0.13),
					Vector3(x, y + 0.003, left + 0.2 + float(i) * 0.22), gold)

## Ein gefaster Block (x quer, z längs) als eigenes Netz, Boden auf at.y.
static func _crystal(host: Node3D, part: String, size: Vector2, chamfer: float, high: float,
		at: Vector3, material: Material) -> MeshInstance3D:
	var outline := _chamfered(size, chamfer)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_normal(Vector3.UP)
	for i in outline.size():
		var a := outline[i]
		var b := outline[(i + 1) % outline.size()]
		for v: Vector3 in [Vector3(0, high, 0), Vector3(a.x, high, a.y), Vector3(b.x, high, b.y)]:
			tool.add_vertex(v)
		tool.set_normal(Vector3(b.y - a.y, 0.0, a.x - b.x).normalized())
		for v: Vector3 in [Vector3(a.x, 0, a.y), Vector3(b.x, high, b.y), Vector3(a.x, high, a.y),
				Vector3(a.x, 0, a.y), Vector3(b.x, 0, b.y), Vector3(b.x, high, b.y)]:
			tool.add_vertex(v)
		tool.set_normal(Vector3.UP)
	return _place_mesh(host, part, tool.commit(), at, material)

static func _place_mesh(host: Node3D, part: String, mesh: Mesh, at: Vector3,
		material: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = part
	node.mesh = mesh
	node.material_override = material
	node.position = at
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	host.add_child(node)
	return node

## Der Grat um die Oberkante: ein flacher Ring zwischen zwei gefasten Umrissen.
static func _crystal_ring(outer: Vector2, inner: Vector2, c_out: float, c_in: float,
		high: float) -> ArrayMesh:
	var a := _chamfered(outer, c_out)
	var b := _chamfered(inner, c_in)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_normal(Vector3.UP)
	for i in a.size():
		var j := (i + 1) % a.size()
		for v: Vector2 in [a[i], a[j], b[j], a[i], b[j], b[i]]:
			tool.add_vertex(Vector3(v.x, high, v.y))
	return tool.commit()

## Acht Punkte (x, z) eines gefasten Rechtecks.
static func _chamfered(size: Vector2, c: float) -> PackedVector2Array:
	var h := size * 0.5
	return PackedVector2Array([Vector2(-h.x + c, -h.y), Vector2(h.x - c, -h.y), Vector2(h.x, -h.y + c),
		Vector2(h.x, h.y - c), Vector2(h.x - c, h.y), Vector2(-h.x + c, h.y), Vector2(-h.x, h.y - c),
		Vector2(-h.x, -h.y + c)])

static func _disc(host: Node3D, disc_name: String, radius: float, high: float,
		material: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = disc_name
	var cyl := CylinderMesh.new()
	cyl.top_radius = radius
	cyl.bottom_radius = radius
	cyl.height = high
	cyl.radial_segments = 20
	node.mesh = cyl
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	host.add_child(node)
	return node

# --- Die ACHSEN des Umlaufs -------------------------------------------------------

## Die blanke Welle: heller als die Führungsschienen, sie liest im dunklen Schacht.
static func axle_steel() -> StandardMaterial3D:
	return _flat("axle_steel", STEEL, 0.55, 0.85, 0.25)

## Kettenräder im Inneren des Geräts, eine Spur heller - in den Schacht fällt kein Licht.
static func axle_material(_column := 0) -> StandardMaterial3D:
	return _flat("axle", INSIDE_ALBEDO * 1.4 + Color(0.04, 0.04, 0.045), 1.0, 0.5, 0.35)

## Eine ACHSE quer über den Tray: die Welle längs Z und Kettenräder an den genannten z, alle
## an EINEM Knoten "Rad", der um Z dreht. Gibt ihn zurück.
static func build_axle(host: Node3D, column: int, length: float, shaft_r: float,
		wheel_r: float, wheel_w: float, wheels: PackedFloat32Array, teeth: int) -> Node3D:
	var turn := Node3D.new()
	turn.name = "Rad"
	host.add_child(turn)
	var shaft := _disc(turn, "Welle", shaft_r, length, axle_steel())
	shaft.rotation.x = PI * 0.5
	var metal := axle_material(column)
	var tooth := Vector3(wheel_r * 0.3, wheel_r * 0.28, wheel_w)
	for i in wheels.size():
		var disc := _disc(turn, "Kettenrad%d" % i, wheel_r * 0.86, wheel_w, metal)
		disc.rotation.x = PI * 0.5
		disc.position.z = wheels[i]
		for k in teeth:
			var a := TAU * float(k) / float(teeth)
			var box := TableProps.box(turn, "Zahn%d_%d" % [i, k], tooth,
				Vector3(cos(a) * wheel_r * 0.88, sin(a) * wheel_r * 0.88, wheels[i]), metal)
			if box != null:
				box.rotation.z = a
	return turn

## Ein dreieckiges Prisma: points in (X, Z), von y0 bis y1.
static func _wedge(host: Node3D, wedge_name: String, points: Array, y0: float, y1: float,
		material: Material) -> MeshInstance3D:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var top: Array[Vector3] = []
	var low: Array[Vector3] = []
	for point: Vector2 in points:
		top.append(Vector3(point.x, y1, point.y))
		low.append(Vector3(point.x, y0, point.y))
	for face: Array in [[top[0], top[1], top[2]], [top[0], top[2], top[1]]]:
		for vertex: Vector3 in face:
			tool.add_vertex(vertex)
	for i in 3:
		var n := (i + 1) % 3
		for vertex: Vector3 in [top[i], low[i], low[n], top[i], low[n], top[n],
				top[i], low[n], low[i], top[i], top[n], low[n]]:
			tool.add_vertex(vertex)
	tool.generate_normals()
	var node := MeshInstance3D.new()
	node.name = wedge_name
	node.mesh = tool.commit()
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	host.add_child(node)
	return node
