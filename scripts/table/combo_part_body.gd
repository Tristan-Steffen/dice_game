class_name ComboPartBody
extends Node3D
## Ein MODUL als Körper, überall derselbe: ein stehendes Chip-Gehäuse mit Beinchen, oben ein dunkles
## Plättchen in der Form der Stufe (Quadrat, Achteck, Kreis; Schwarzmarkt-Module ohne Stufe ein Dreieck),
## umlaufen von einer Leuchtröhre in der Farbe dessen, was es zahlt, darin sein Zeichen als Röhre, darunter
## sein Wert und die Lampe der Seltenheit. Ohne Teil ist er der LEERE PLATZ. Den ZUSTAND setzt allein
## set_state. Ursprung = Mitte des Grundrisses auf dem Tisch; lokal +Z = Bild-rechts, +X = Bild-oben.

const GLOW_SHADER := preload("res://assets/shaders/module_light.gdshader")
## Hüllmaß: Bild-rechts, Bild-oben, hoch (samt Terrassen und Zeichen).
const HULL := Vector3(2.0, 2.9, 1.66)
## Deckelhöhe des Blocks.
const TOP := 1.3
## Deckelhöhe des leeren Platzes.
const BLANK_TOP := 0.5
## Die lange Kante - das Maß für Hub und Schweben.
const SIDE := HULL.y

## Das Gehäuse zwischen den Beinchen, die Beinchen je Seite.
const CASE_WIDTH := 1.76
const CORNER := 0.1
const CHAMFER := 0.09
const LEGS := 6
const LEG_WIDTH := 0.22
const LEG_PITCH := 0.45
const LEG_TOP := 0.86
## Der Deckel (x Bild-rechts, y Bild-unten): Kante und Mitte der Stufenform, Lampen, Fenster, Seltenheit.
const SHAPE_EDGE := 1.52
const SHAPE_Y := -0.5
const PLATE_H := 0.12
const TUBE_INSET := 0.06
const TUBE_WIDTH := 0.08
const TUBE_H := 0.06
const SYMBOL_LIFT := 0.05
const SYMBOL_SHARE := 0.33
const SYMBOL_WIDTH := 0.09
const SYMBOL_GLOW_WIDTH := 0.19
## Im Dreieck ist weniger Platz: sein Zeichen füllt den Inkreis.
const SYMBOL_TRIANGLE := 0.7
const PIP_Y := 0.41
const WINDOW := Vector2(1.6, 0.62)
const WINDOW_Y := 0.81
const VALUE_EM := 0.7
const VALUE_WIDTH := 1.44
const LED := Vector2(1.0, 0.09)
const LED_Y := 1.28
const FONT_SIZE := 96

## Zählwerk: so viele Rollen; Schwingkreis und Reihenklemme: so viele Lampen.
const DIGITS := 3
const PIPS := 5

## Eingemaltes Licht des Blocks: der Tisch ist zu dunkel, um ihn zu tragen.
const LID_COLOR := Color(0.115, 0.12, 0.15)
const EDGE_COLOR := Color(0.2, 0.21, 0.26)
const SIDE_COLOR := Color(0.085, 0.088, 0.115)
const FOOT_COLOR := Color(0.03, 0.032, 0.05)
const LEG_COLOR := Color(0.47, 0.49, 0.56)
const LEG_FOOT_COLOR := Color(0.2, 0.21, 0.26)
const PLATE_COLOR := Color(0.03, 0.032, 0.052)
const PLATE_EDGE_COLOR := Color(0.44, 0.46, 0.55)
const WINDOW_COLOR := Color(0.012, 0.014, 0.026)
const CONTACT_COLOR := Color(0.42, 0.32, 0.12)
const FLAME_COLOR := Color(1.0, 0.72, 0.35)
const DIM_COLOR := Color(0.3, 0.32, 0.4)

const LIGHT_ENERGY := 0.98
## So weiß ist der Kern der Röhren.
const TUBE_CORE := 0.1
## In der Reihe ruht ein Modul fast voll; feuernd blitzt es.
const REST_SHARE := 0.9
const DIM_ENERGY := 0.3
## Der Schein auf dem Plättchen gegen die Röhre.
const LOWER_SHARE := 0.34
## Ein Zustands-Teil, das nicht brennt, glimmt - so liest die Form auch leer.
const UNLIT_ENERGY := 0.16
## Das Zeichen der Energie steht gezeichnet hinter der Zahl: als Schrift käme ein buntes Emoji.
const BOLT := "⚡"
const BOLT_WIDTH := 0.34
const FLASH_ENERGY := 1.6
const FLASH_POP := 0.1
const FLASH_TIME := 0.45
## VERSCHMELZEN: die alte Form zieht sich zusammen, die neue wächst daraus; der Wert springt auf.
const CONTRACT_TIME := 0.14
const RISE_TIME := 0.26
const CONTRACT_TO := 0.3
const VALUE_POP := 0.7

static var _meshes := {}
static var _hull_material: StandardMaterial3D

var part: ComboPart
## Was der Deckel zeigt: das Teil selbst oder, gehalten, sein Stand vor der Buchung.
var _shown: ComboPart
var _shape: Array[MeshInstance3D] = []
var _shape_tween: Tween
var _dimmed := false
var _resting := false
var _flash := 0.0
var _flash_tween: Tween
var _state: Dictionary = {}
var _model: Node3D
var _light: ShaderMaterial
var _light_energy := 0.0
var _lower: Array[ShaderMaterial] = []
var _rarity: ShaderMaterial
var _pips: Array[ShaderMaterial] = []
var _pip_lit: Array[bool] = []
var _values: Array[Label3D] = []
var _value_tints: Array[Color] = []
var _bolt: MeshInstance3D
var _digits: Array[Label3D] = []
var _flame: MeshInstance3D
var _copy_material: ShaderMaterial
var _copy_id := ""

func setup(p_part: ComboPart) -> void:
	part = p_part
	_shown = p_part
	if _model != null:
		remove_child(_model)
		_model.queue_free()
	_light = null
	_rarity = null
	_flame = null
	_bolt = null
	_copy_material = null
	_copy_id = ""
	for list: Array in [_lower, _pips, _pip_lit, _values, _value_tints, _digits, _shape]:
		list.clear()
	_model = Node3D.new()
	_model.name = "Model"
	# Im Modell gilt x = Bild-rechts, z = Bild-unten.
	_model.rotation.y = -PI * 0.5
	add_child(_model)
	if part == null:
		_build_blank()
		return
	_put("Korpus", case_mesh(), Vector3.ZERO, hull_material())
	_build_shape()
	_build_lid()
	_apply()

## Höhe des Körpers über seinem Fuß.
func height() -> float:
	return HULL.z

# --- Aufbau ------------------------------------------------------------------------------------

func _build_blank() -> void:
	_put("Gehaeuse", slab_mesh(Vector3(HULL.x, BLANK_TOP, HULL.y), CORNER, 0.05), Vector3.ZERO, blank_material())
	_put("Kontakte", contacts_mesh(), Vector3(0.0, BLANK_TOP, 0.0), _flat(CONTACT_COLOR))

## Die Form nennt die Stufe. Röhre und Zeichen teilen EIN Licht, der Schein darunter hat sein eigenes.
func _build_shape() -> void:
	var form := part.level if part.has_levels() else 0
	var y := TOP + PLATE_H
	_shape.append(_put("Plaettchen", plate_mesh(form), Vector3(0.0, TOP, SHAPE_Y), hull_material()))
	_light = _glow()
	_light.set_shader_parameter("core", TUBE_CORE)
	_light.set_shader_parameter("motion", 1.0 if part.level >= ComboPart.MAX_LEVEL else 0.0)
	_shape.append(_put("Stufe", tube_mesh(form), Vector3(0.0, y, SHAPE_Y), _light))
	var inner := TUBE_INSET + TUBE_WIDTH
	var field := _glow()
	field.set_shader_parameter("halo", 1.0)
	_shape.append(_put("Abbild" if part.id == ComboPart.COUPLING else "Schein",
		prism_mesh("schein%d" % form, form_outline(form, inner), 0.01), Vector3(0.0, y, SHAPE_Y), field))
	if part.id == ComboPart.COUPLING:
		_copy_material = field
	else:
		_lower.append(field)
	if part.id == ComboPart.AFTERBURNER:
		var fire := _glow()
		fire.set_shader_parameter("tint", FLAME_COLOR)
		fire.set_shader_parameter("motion", 1.0)
		fire.set_shader_parameter("halo", 1.0)
		_flame = _put("Flamme", prism_mesh("flamme", form_outline(form, inner), 0.02), Vector3(0.0, y, SHAPE_Y), fire)
	var at := Vector3(0.0, y + 0.03, SHAPE_Y + (0.0 if part.has_levels() else SHAPE_EDGE * 0.125))
	if part.id != ComboPart.COUPLING:
		var glow := _glow()
		_lower.append(glow)
		_shape.append(_put("Zeichenschein", symbol_mesh(part.id, SYMBOL_GLOW_WIDTH), at, glow))
	_shape.append(_put("Zeichen", symbol_mesh(part.id), at + Vector3.UP * SYMBOL_LIFT, _light))

func _build_lid() -> void:
	_rarity = _glow()
	_put("Seltenheit", _box(Vector3(LED.x, 0.05, LED.y)), Vector3(0.0, TOP + 0.02, LED_Y), _rarity)
	if part.id == ComboPart.RESONATOR or part.id == ComboPart.SERIES_TERMINAL:
		for i in PIPS:
			var material := _glow()
			_put("Lampe%d" % i, _box(Vector3(0.2, 0.05, 0.09)),
				Vector3((float(i) - float(PIPS - 1) * 0.5) * 0.31, TOP + 0.02, PIP_Y), material)
			_pips.append(material)
			_pip_lit.append(false)
	if part.id == ComboPart.COUNTER:
		for i in DIGITS:
			var x := (float(i) - float(DIGITS - 1) * 0.5) * 0.54
			_put("Rolle%d" % i, _box(Vector3(0.49, 0.03, WINDOW.y)), Vector3(x, TOP + 0.01, WINDOW_Y), _flat(WINDOW_COLOR))
			_digits.append(_label(Vector3(x, TOP + 0.05, WINDOW_Y)))
		return
	for text in value_texts(part):
		_values.append(_label(Vector3(0.0, TOP + 0.05, WINDOW_Y)))
		_value_tints.append(text[1])
		if String(text[0]).ends_with(BOLT):
			_bolt = _put("Blitz", _bolt_mesh(), Vector3(0.0, TOP + 0.05, WINDOW_Y), _glow())

func _put(part_name: String, mesh: Mesh, at: Vector3, material: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = part_name
	node.mesh = mesh
	node.position = at
	node.material_override = material
	_model.add_child(node)
	return node

func _label(at: Vector3) -> Label3D:
	var label := Label3D.new()
	label.name = "Wert"
	label.font_size = FONT_SIZE
	label.pixel_size = VALUE_EM / float(FONT_SIZE)
	label.outline_size = 8
	label.outline_modulate = Color(0.0, 0.0, 0.0, 0.9)
	label.shaded = false
	label.double_sided = false
	label.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	label.position = at
	label.rotation.x = -PI * 0.5
	_model.add_child(label)
	return label

static func _box(size: Vector3) -> Mesh:
	var key := "box%s" % size
	if not _meshes.has(key):
		var mesh := BoxMesh.new()
		mesh.size = size
		_meshes[key] = mesh
	return _meshes[key]

func _glow() -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = GLOW_SHADER
	return material

static var _flats := {}

static func _flat(color: Color) -> StandardMaterial3D:
	if not _flats.has(color):
		var material := StandardMaterial3D.new()
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.albedo_color = color
		_flats[color] = material
	return _flats[color]

static func hull_material() -> StandardMaterial3D:
	if _hull_material == null:
		_hull_material = StandardMaterial3D.new()
		_hull_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_hull_material.vertex_color_use_as_albedo = true
		_hull_material.vertex_color_is_srgb = true
	return _hull_material

static var _blank_material: StandardMaterial3D

static func blank_material() -> StandardMaterial3D:
	if _blank_material == null:
		_blank_material = hull_material().duplicate()
		_blank_material.albedo_color = Color(0.3, 0.3, 0.34)
	return _blank_material

# --- Netze -------------------------------------------------------------------------------------

## Ein Block mit runden Ecken und Fase, der Fuß im Ursprung; die Farben sind eingemaltes Licht.
static func slab_mesh(size: Vector3, radius: float, chamfer: float) -> ArrayMesh:
	var key := "slab%s:%s:%s" % [size, radius, chamfer]
	if _meshes.has(key):
		return _meshes[key]
	var half := Vector2(size.x, size.z) * 0.5
	var points := PackedVector2Array()
	for quarter in 4:
		var corner := Vector2([1, -1, -1, 1][quarter] * (half.x - radius), [1, 1, -1, -1][quarter] * (half.y - radius))
		for i in 6:
			points.append(corner + Vector2.from_angle((float(quarter) + float(i) / 5.0) * PI * 0.5) * radius)
	var inner := PackedVector2Array()
	for p in points:
		inner.append(p * (half - Vector2.ONE * chamfer) / half)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(-1)
	_wall(tool, points, points, 0.0, size.y - chamfer, FOOT_COLOR, SIDE_COLOR)
	_wall(tool, points, inner, size.y - chamfer, size.y, EDGE_COLOR, EDGE_COLOR)
	_cap(tool, inner, size.y, LID_COLOR)
	tool.generate_normals()
	_meshes[key] = tool.commit()
	return _meshes[key]

## Gehäuse samt Beinchen in EINEM Netz: sie treten in halber Höhe aus und knicken zum Tisch.
static func case_mesh() -> ArrayMesh:
	if _meshes.has("case"):
		return _meshes["case"]
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(-1)
	tool.append_from(slab_mesh(Vector3(CASE_WIDTH, TOP, HULL.y), CORNER, CHAMFER), 0, Transform3D.IDENTITY)
	var reach := HULL.x * 0.5
	var root := CASE_WIDTH * 0.5 - 0.02
	for i in LEGS:
		var z := (float(i) - float(LEGS - 1) * 0.5) * LEG_PITCH
		for side: float in [-1.0, 1.0]:
			var foot := _rect(Vector2(side * (root + reach) * 0.5, z), Vector2(reach - root, LEG_WIDTH))
			_wall(tool, foot, foot, 0.0, LEG_TOP, LEG_FOOT_COLOR, LEG_COLOR)
			for k in [0, 1, 2, 0, 2, 3]:
				tool.set_color(LEG_COLOR)
				tool.add_vertex(Vector3(foot[k].x, LEG_TOP, foot[k].y))
	tool.generate_normals()
	_meshes["case"] = tool.commit()
	return _meshes["case"]

## Die Kontakte des leeren Platzes liegen, wo die Beinchen eines Moduls aufsetzen.
static func contacts_mesh() -> ArrayMesh:
	if _meshes.has("contacts"):
		return _meshes["contacts"]
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_normal(Vector3.UP)
	for i in LEGS:
		for side: float in [-1.0, 1.0]:
			var pad := _rect(Vector2(side * 0.74, (float(i) - float(LEGS - 1) * 0.5) * LEG_PITCH), Vector2(0.26, LEG_WIDTH))
			for k in [0, 1, 2, 0, 2, 3]:
				tool.add_vertex(Vector3(pad[k].x, 0.015, pad[k].y))
	_meshes["contacts"] = tool.commit()
	return _meshes["contacts"]

static func _rect(center: Vector2, size: Vector2) -> PackedVector2Array:
	var q := size * 0.5
	return PackedVector2Array([center + q, center + Vector2(-q.x, q.y), center - q, center + Vector2(q.x, -q.y)])

## Umriß der Stufenform (0 = Dreieck), um inset nach innen versetzt; alle Stufen gleich groß.
static func form_outline(form: int, inset := 0.0) -> PackedVector2Array:
	if form == 0:
		var half := SHAPE_EDGE * 0.56
		var base := half * 0.82
		var tip := -half * 1.02
		# Der Inkreis hält den Rand ringsum gleich breit.
		var side := Vector2(half, base - tip).length()
		var radius := half * (base - tip) / (half + side)
		var center := Vector2(0.0, base - radius)
		var out := PackedVector2Array()
		for p: Vector2 in [Vector2(half, base), Vector2(-half, base), Vector2(0.0, tip)]:
			out.append(center + (p - center) * (radius - inset) / radius)
		return rounded(out, maxf(0.2 - inset, 0.05))
	var sides: int = [4, 8, 40][form - 1]
	var reach := (SHAPE_EDGE * (0.48 if form == 1 else 0.5) - inset) / cos(PI / sides)
	var points := PackedVector2Array()
	for k in sides:
		points.append(Vector2.from_angle(TAU * (k + 0.5) / sides) * reach)
	return rounded(points, maxf(0.16 - inset, 0.03)) if form == 1 else points

## Das Plättchen: dunkler Spiegel mit heller, gefaster Kante; das Licht der Fase kommt von Bild-oben-links.
static func plate_mesh(form: int) -> ArrayMesh:
	var key := "plate%d" % form
	if _meshes.has(key):
		return _meshes[key]
	var foot := form_outline(form)
	var top := form_outline(form, 0.045)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(-1)
	_wall(tool, foot, foot, 0.0, PLATE_H - 0.045, SIDE_COLOR, SIDE_COLOR)
	for i in foot.size():
		var j := (i + 1) % foot.size()
		var lit := (foot[i] + foot[j]).normalized().dot(Vector2(-0.45, -0.89))
		var color := PLATE_EDGE_COLOR * (0.62 + 0.5 * lit)
		for v: Array in [[foot[i], 0], [top[j], 1], [top[i], 1], [foot[i], 0], [foot[j], 0], [top[j], 1]]:
			tool.set_color(color)
			tool.add_vertex(Vector3(v[0].x, PLATE_H - 0.045 * float(1 - v[1]), v[0].y))
	_cap(tool, top, PLATE_H, PLATE_COLOR)
	tool.generate_normals()
	_meshes[key] = tool.commit()
	return _meshes[key]

## Die Leuchtröhre längs der Stufenform.
static func tube_mesh(form: int) -> ArrayMesh:
	var key := "tube%d" % form
	if _meshes.has(key):
		return _meshes[key]
	var outer := form_outline(form, TUBE_INSET)
	var inner := form_outline(form, TUBE_INSET + TUBE_WIDTH)
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(-1)
	_wall(tool, outer, outer, 0.0, TUBE_H, Color.WHITE, Color.WHITE)
	_wall(tool, outer, inner, TUBE_H, TUBE_H, Color.WHITE, Color.WHITE)
	_wall(tool, inner, inner, TUBE_H, 0.0, Color.WHITE, Color.WHITE)
	tool.generate_normals()
	_meshes[key] = tool.commit()
	return _meshes[key]

## Eine Platte aus einem konvexen Umriß, der Fuß im Ursprung.
static func prism_mesh(key: String, outline: PackedVector2Array, high: float) -> ArrayMesh:
	if _meshes.has(key):
		return _meshes[key]
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(-1)
	_wall(tool, outline, outline, 0.0, high, Color.WHITE, Color.WHITE)
	_cap(tool, outline, high, Color.WHITE)
	tool.generate_normals()
	_meshes[key] = tool.commit()
	return _meshes[key]

static func _wall(tool: SurfaceTool, low: PackedVector2Array, top: PackedVector2Array, y0: float, y1: float,
		c0: Color, c1: Color) -> void:
	for i in low.size():
		var j := (i + 1) % low.size()
		for v: Array in [[low[i], y0, c0], [top[j], y1, c1], [top[i], y1, c1], [low[i], y0, c0], [low[j], y0, c0], [top[j], y1, c1]]:
			tool.set_color(v[2])
			tool.add_vertex(Vector3(v[0].x, v[1], v[0].y))

static func _cap(tool: SurfaceTool, outline: PackedVector2Array, y: float, color: Color) -> void:
	tool.set_color(color)
	for i in outline.size():
		var a := outline[i]
		var b := outline[(i + 1) % outline.size()]
		for p: Vector2 in [a, b, Vector2.ZERO]:
			tool.add_vertex(Vector3(p.x, y, p.y))

static func rounded(outline: PackedVector2Array, radius: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in outline.size():
		var at := outline[i]
		var a := at + (outline[(i - 1 + outline.size()) % outline.size()] - at).normalized() * radius
		var b := at + (outline[(i + 1) % outline.size()] - at).normalized() * radius
		for k in 5:
			var t := float(k) / 4.0
			out.append(a.lerp(at, t).lerp(at.lerp(b, t), t))
	return out

## Das ZEICHEN eines Moduls als flaches Netz um den Ursprung (y = 0), die Striche mit runden Enden.
static func symbol_mesh(part_id: String, width := SYMBOL_WIDTH) -> Mesh:
	var key := "zeichen_%s_%s" % [part_id, width]
	if _meshes.has(key):
		return _meshes[key]
	var lines := _symbol_lines(part_id)
	if lines.is_empty():
		return null
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_normal(Vector3.UP)
	var secret := not ComboPart.make(part_id).has_levels()
	var half := width * (0.42 if secret else 0.5)
	var reach := SHAPE_EDGE * SYMBOL_SHARE * (SYMBOL_TRIANGLE if secret else 1.0)
	for line: Array in lines:
		for i in line.size():
			var a: Vector2 = line[i] * reach
			for k in 10:
				for p: Vector2 in [a + Vector2.from_angle(TAU * k / 10.0) * half, a + Vector2.from_angle(TAU * (k + 1) / 10.0) * half, a]:
					tool.add_vertex(Vector3(p.x, 0.0, p.y))
			if i + 1 == line.size():
				continue
			var b: Vector2 = line[i + 1] * reach
			var across := (b - a).normalized().orthogonal() * half
			var q := [a + across, b + across, b - across, a - across]
			for k in [0, 1, 2, 0, 2, 3]:
				tool.add_vertex(Vector3(q[k].x, 0.0, q[k].y))
	_meshes[key] = tool.commit()
	return _meshes[key]

static func _bolt_mesh() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_normal(Vector3.UP)
	for p: Vector2 in [Vector2(0.3, -1), Vector2(0.25, 0.14), Vector2(-1, 0.14), Vector2(-0.3, 1), Vector2(-0.25, -0.14), Vector2(1, -0.14)]:
		tool.add_vertex(Vector3(p.x * BOLT_WIDTH * 0.4, 0.0, p.y * VALUE_EM * 0.36))
	return tool.commit()

static func _circle(radius: float, center := Vector2.ZERO) -> Array:
	var out: Array = []
	for i in 33:
		out.append(center + Vector2.from_angle(TAU * float(i) / 32.0) * radius)
	return out

## x = Bild-rechts, y = Bild-unten, je -1 bis 1.
static func _symbol_lines(part_id: String) -> Array:
	var v := func(x: float, y: float) -> Vector2: return Vector2(x, y)
	match part_id:
		ComboPart.SERIES_RESISTOR:
			return [[v.call(-1, 0), v.call(-0.7, -0.6), v.call(-0.25, 0.6), v.call(0.25, -0.6), v.call(0.7, 0.6), v.call(1, 0)]]
		ComboPart.SOLDER_JOINT:
			return [_circle(0.45), [v.call(-1, 0), v.call(-0.45, 0)], [v.call(0.45, 0), v.call(1, 0)]]
		ComboPart.COIN_VALIDATOR:
			return [_circle(0.85), [v.call(0, -0.4), v.call(0, 0.4)]]
		ComboPart.STARTER:
			return [[v.call(-0.5, -0.8), v.call(0.75, 0), v.call(-0.5, 0.8), v.call(-0.5, -0.8)]]
		ComboPart.RELAY:
			return [[v.call(-1, 0.4), v.call(-0.45, 0.4), v.call(0.5, -0.5)], [v.call(0.45, 0.4), v.call(1, 0.4)]]
		ComboPart.OUTPUT_STAGE:
			return [[v.call(0.8, -0.7), v.call(0.8, 0.7)], [v.call(-0.9, 0), v.call(0.4, 0)], [v.call(0, -0.4), v.call(0.4, 0), v.call(0, 0.4)]]
		ComboPart.SERIES_TERMINAL:
			return [[v.call(-0.8, -0.5), v.call(-0.8, 0.5)], [v.call(0, -0.5), v.call(0, 0.5)], [v.call(0.8, -0.5), v.call(0.8, 0.5)], [v.call(-0.8, 0), v.call(0.8, 0)]]
		ComboPart.POWER_PICKUP, ComboPart.HIGH_VOLTAGE_TUBE:
			return [[v.call(0.3, -0.9), v.call(-0.45, 0.1), v.call(0.35, 0.0), v.call(-0.3, 0.9)]]
		ComboPart.COUNTER:
			return [[v.call(-0.75, -0.6), v.call(-0.75, 0.6)], [v.call(-0.25, -0.6), v.call(-0.25, 0.6)], [v.call(0.25, -0.6), v.call(0.25, 0.6)], [v.call(0.75, -0.6), v.call(0.75, 0.6)], [v.call(-1, 0.4), v.call(1, -0.4)]]
		ComboPart.SHUNT:
			return [[v.call(-1, 0.4), v.call(1, 0.4)], [v.call(-0.6, 0.4), v.call(-0.6, -0.5), v.call(0.6, -0.5), v.call(0.6, 0.4)]]
		ComboPart.AMPLIFIER_TUBE:
			return [_circle(0.8), [v.call(-0.4, -0.2), v.call(0.4, -0.2)], [v.call(0, -0.2), v.call(0, -0.8)], [v.call(-0.4, 0.25), v.call(0.4, 0.25)]]
		ComboPart.COUPLING:
			return [_circle(0.5, v.call(-0.32, 0)), _circle(0.5, v.call(0.32, 0))]
		ComboPart.PARALLEL_CIRCUIT:
			return [[v.call(-0.6, -0.45), v.call(0.6, -0.45), v.call(0.6, 0.45), v.call(-0.6, 0.45), v.call(-0.6, -0.45)], [v.call(-1, 0), v.call(-0.6, 0)], [v.call(0.6, 0), v.call(1, 0)]]
		ComboPart.RESONATOR:
			var wave: Array = []
			for i in 13:
				wave.append(Vector2(float(i) / 6.0 - 1.0, -0.6 * sin(TAU * float(i) / 12.0)))
			return [wave]
		ComboPart.AFTERBURNER:
			return [[v.call(0, -0.8), v.call(0.5, 0.1), v.call(0.3, 0.6), v.call(-0.3, 0.6), v.call(-0.5, 0.1), v.call(0, -0.8)]]
	return []

# --- Der Wert ----------------------------------------------------------------------------------

## Der kurze Wert auf dem Deckel als [Text, Farbe], gerechnet aus den Tabellen der Wirkung.
static func value_texts(p_part: ComboPart) -> Array:
	var effects := ComboPartEffects
	var tint := p_part.tint()
	match p_part.id:
		ComboPart.SERIES_RESISTOR:
			return [["+%d" % effects.at_level(effects.SERIES_RESISTOR_POINTS, p_part), tint]]
		ComboPart.SOLDER_JOINT:
			return [["+" + ScoreBreakdown.format_add(effects.at_level(effects.SOLDER_JOINT_MULT, p_part)), tint]]
		ComboPart.STARTER:
			return [["+%d" % effects.at_level(effects.STARTER_MULT, p_part), tint]]
		ComboPart.COIN_VALIDATOR:
			return [["$%d" % effects.at_level(effects.COIN_VALIDATOR_MONEY, p_part), tint]]
		ComboPart.POWER_PICKUP:
			return [["+%d⚡" % effects.at_level(effects.POWER_PICKUP_ENERGY, p_part), tint]]
		ComboPart.RELAY:
			return [["+%d×" % effects.at_level(effects.RELAY_RETRIGGERS, p_part), tint]]
		ComboPart.OUTPUT_STAGE:
			return [["+%d×" % effects.at_level(effects.OUTPUT_STAGE_RETRIGGERS, p_part), tint]]
		ComboPart.SHUNT:
			var extra := int(effects.at_level(effects.SHUNT_RETRIGGERS, p_part))
			return [["+%d×" % extra if extra > 0 else "alle", tint]]
		ComboPart.PARALLEL_CIRCUIT:
			return [["+%d×" % effects.PARALLEL_RETRIGGERS, tint]]
		ComboPart.SERIES_TERMINAL:
			return [["+%d" % effects.at_level(effects.SERIES_TERMINAL_POINTS, p_part), ComboPart.POINTS_TINT],
				["+%d" % effects.at_level(effects.SERIES_TERMINAL_MULT, p_part), ComboPart.MULT_TINT]]
		ComboPart.COUNTER:
			return [["+%d" % effects.combo_values(p_part).y, tint]]
		ComboPart.AMPLIFIER_TUBE:
			return [["×" + ScoreBreakdown.format_add(effects.AMPLIFIER_TUBE_CRIT), tint]]
		ComboPart.HIGH_VOLTAGE_TUBE:
			return [["×" + ScoreBreakdown.format_add(effects.HIGH_VOLTAGE_TUBE_CRIT), tint]]
		ComboPart.RESONATOR:
			return [["×" + ScoreBreakdown.format_add(effects.resonator_crit(p_part)), tint]]
		ComboPart.AFTERBURNER:
			return [["×" + ScoreBreakdown.format_add(effects.AFTERBURNER_CRIT), tint]]
		ComboPart.COUPLING:
			return [["%d×" % effects.weight([p_part, ComboPart.relay()], ComboPart.relay()), tint]]
	return []

## Was gerade im Fenster steht.
func value_text() -> String:
	if not _digits.is_empty():
		return digits_text()
	var out := PackedStringArray()
	for label in _values:
		out.append(label.text)
	return " ".join(out)

# --- Zustand -----------------------------------------------------------------------------------

## Der EINE Schreiber des Zustands: state = {row_parts, first_hand, copy} (ComboRowView reicht
## Reihe und Lauf). Der Stand am Teil selbst (counter) liest _apply.
func set_state(state: Dictionary) -> void:
	_state = state.duplicate()
	_apply()

func state() -> Dictionary:
	return _state

## Das Modul, das die Kopplung verdoppelt (leer = "").
func copy_id() -> String:
	return _copy_id

## Zahl der brennenden Lampen (Schwingkreis: Wachstum, Reihenklemme: Module der Reihe).
func lit_state_parts() -> int:
	return _pip_lit.count(true)

func digits_text() -> String:
	var text := ""
	for label in _digits:
		text += label.text
	return text

## Die Lampe der Seltenheit (schwarz = keine).
func rarity_light() -> Color:
	return _rarity.get_shader_parameter("tint") if _rarity != null else Color.BLACK

func flame_shown() -> bool:
	return _flame != null and _flame.visible

## Bewegt sich das Licht der Stufenform? Nur Stufe III.
func moves() -> bool:
	return _light != null and float(_light.get_shader_parameter("motion")) > 0.0

func light_tint() -> Color:
	return _light.get_shader_parameter("tint") if _light != null else Color.BLACK

## Drossel der ganzen Reihe: das Teil ist still - stumpf statt leuchtend.
func set_dimmed(on: bool) -> void:
	if _dimmed == on:
		return
	_dimmed = on
	_apply()

func dimmed() -> bool:
	return _dimmed

## In der Reihe ruht es (REST_SHARE); in Hand, Grube und Bucht leuchtet es voll.
func set_resting(on: bool) -> void:
	if _resting == on:
		return
	_resting = on
	_apply()

func resting() -> bool:
	return _resting

## Das Licht der Stufenform.
func light_energy() -> float:
	return _light_energy

## Das Teil feuert in der Wertung; strength 1 = ein Schritt, mehr = Krit-Schlag.
func flash(strength := 1.0) -> void:
	if _flash_tween != null and _flash_tween.is_valid():
		_flash_tween.kill()
	_flash_tween = create_tween()
	_flash_tween.tween_method(_set_flash, strength, 0.0, FLASH_TIME * maxf(strength, 1.0))

func flash_level() -> float:
	return _flash

func _set_flash(value: float) -> void:
	_flash = value
	scale = Vector3.ONE * (1.0 + FLASH_POP * value)
	_apply()

## Gebucht wird vor dem Licht: gehalten zeigt der Deckel weiter den Stand von eben.
func hold_state() -> void:
	if part != null and _shown == part:
		_shown = part.instantiate()

## Der gebuchte Stand erscheint; hat er sich geändert, springt der Wert auf.
func release_state() -> void:
	if part == null or _shown == part:
		return
	var grown := _shown.counter != part.counter
	_shown = part
	_apply()
	if grown:
		_shape_run(_set_value_pop, 1.0, 0.0, FLASH_TIME)

func holds_state() -> bool:
	return _shown != part

## Das alte Exemplar eines Verschmelzens: es blitzt, sein Licht zieht sich zusammen.
func play_contract() -> void:
	flash(1.0)
	_shape_run(_set_shape, 1.0, CONTRACT_TO, CONTRACT_TIME)

## Das neue Exemplar: die Stufenform wächst über ihr Maß hinaus und setzt sich, der Wert flammt auf.
func play_rise() -> void:
	flash(1.4)
	_shape_run(func(t: float) -> void:
		_set_shape(lerpf(CONTRACT_TO, 1.0, ease_back(t)))
		_set_value_pop(1.0 - t), 0.0, 1.0, RISE_TIME)

func settle_hard() -> void:
	if _shape_tween != null and _shape_tween.is_valid():
		_shape_tween.kill()
	_set_shape(1.0)
	_set_value_pop(0.0)

func shape_share() -> float:
	return _shape[0].scale.x if not _shape.is_empty() else 1.0

static func ease_back(t: float) -> float:
	var u := t - 1.0
	return 1.0 + 2.7 * u * u * u + 1.7 * u * u

func _shape_run(step: Callable, from: float, to: float, time: float) -> void:
	settle_hard()
	step.call(from)
	_shape_tween = create_tween()
	_shape_tween.tween_method(step, from, to, time)

func _set_shape(share: float) -> void:
	for node in _shape:
		node.scale = Vector3(share, 1.0, share)

func _set_value_pop(share: float) -> void:
	for label: Label3D in _values + _digits:
		label.scale = Vector3.ONE * (1.0 + VALUE_POP * share)

func _apply() -> void:
	if part == null or _light == null:
		return
	var tint := part.tint()
	# Der Anlasser leuchtet nur vor der ersten Hand der Runde, der Nachbrenner nur scharf.
	var spent := part.id == ComboPart.STARTER and not bool(_state.get("first_hand", true))
	var armed := part.id == ComboPart.AFTERBURNER and _shown.counter > 0
	var dark := _dimmed or spent or (part.id == ComboPart.AFTERBURNER and not armed)
	var rest := LIGHT_ENERGY * lerpf(REST_SHARE if _resting else 1.0, 1.0, clampf(_flash, 0.0, 1.0))
	_light_energy = (DIM_ENERGY if dark else rest) + FLASH_ENERGY * _flash
	_shine(_light, DIM_COLOR if _dimmed else tint, _light_energy)
	for material in _lower:
		_shine(material, DIM_COLOR if _dimmed else tint, _light_energy * LOWER_SHARE)
	_shine(_rarity, part.rarity_color(), DIM_ENERGY if _dimmed else LIGHT_ENERGY)
	if _flame != null:
		_flame.visible = armed and not _dimmed
		(_flame.material_override as ShaderMaterial).set_shader_parameter("energy", 1.0 + FLASH_ENERGY * _flash)
	_write_values(dark, spent)
	_write_pips(tint, rest)
	if _copy_material != null:
		var copy: ComboPart = _state.get("copy")
		_copy_id = copy.id if copy != null else ""
		_shine(_copy_material, copy.tint() if copy != null else DIM_COLOR,
			_light_energy if copy != null else DIM_ENERGY)

func _write_values(dark: bool, spent: bool) -> void:
	if not _digits.is_empty():
		var value := ComboPartEffects.combo_values(_shown).y
		var text := str(clampi(value, 0, int(pow(10, DIGITS)) - 1)).pad_zeros(DIGITS)
		for i in DIGITS:
			_digits[i].text = text[i]
			_digits[i].modulate = DIM_COLOR if dark else part.tint()
		return
	var texts := value_texts(_shown)
	var widths: Array[float] = []
	var total := 0.0
	for i in _values.size():
		var text := String(texts[i][0]).trim_suffix(BOLT)
		_values[i].text = text
		_values[i].modulate = DIM_COLOR if _dimmed or spent else _value_tints[i]
		widths.append(ThemeDB.fallback_font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x
			/ float(FONT_SIZE) * VALUE_EM)
		total += widths[i]
	var gap := 0.14 * float(maxi(_values.size() - 1, 0)) + (BOLT_WIDTH if _bolt != null else 0.0)
	var shrink := minf(1.0, (VALUE_WIDTH - gap) / maxf(total, 0.01))
	var x := -(total * shrink + gap) * 0.5
	for i in _values.size():
		_values[i].pixel_size = VALUE_EM * shrink / float(FONT_SIZE)
		_values[i].position.x = x + widths[i] * shrink * 0.5
		x += widths[i] * shrink + 0.14
	if _bolt != null:
		_bolt.position.x = x + BOLT_WIDTH * 0.5 - 0.1
		_shine(_bolt.material_override, DIM_COLOR if _dimmed else part.tint(), LIGHT_ENERGY)

func _write_pips(tint: Color, energy: float) -> void:
	var lit := _shown.counter if part.id == ComboPart.RESONATOR else int(_state.get("row_parts", 0))
	for i in _pips.size():
		_pip_lit[i] = i < lit
		_shine(_pips[i], tint, DIM_ENERGY if _dimmed else ((energy + FLASH_ENERGY * _flash) if i < lit else UNLIT_ENERGY))

func _shine(material: ShaderMaterial, tint: Color, energy: float) -> void:
	material.set_shader_parameter("tint", tint)
	material.set_shader_parameter("energy", energy)
