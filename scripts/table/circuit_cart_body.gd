class_name CircuitCartBody
extends Node3D
## Die KARTUSCHE einer Schaltung (Fassung „A · Glas“, tools/blender_schaltfeld_variants.py
## cart_glas): Lackkörper, Stahl-Deckelrahmen, dunkler Zeichengrund mit Lichtsaum, das Zeichen
## aus CircuitIconView gebacken unter Glas, vorn ein Frontlicht - in der Farbe der Schaltung.
## Dauerhaft: Messingklammern über beide Flanken und vier Lötpunkte. EINE Größe überall.
## Ursprung = Mitte des Grundrisses auf dem Sockelbett; x Bild-oben, z Bild-rechts.

## Grundriß (Bild-oben × Bild-rechts) und Höhe.
const DEPTH := 2.2
const WIDTH := 3.2
const HEIGHT := 0.72
const BODY_HEIGHT := 0.62
const LID := Vector2(1.76, 2.76)
const GLYPH_SIDE := 1.3
const GLYPH_PX := 128
## Licht bleibt unter der Bloom-Schwelle.
const LIGHT_GAIN := 0.9
const DARK := Color(0.025, 0.028, 0.036)
const GLASS := Color(0.8, 0.88, 1.0, 0.1)
const BRASS := Color(0.8, 0.62, 0.3)
const SOLDER := Color(0.72, 0.56, 0.22)
const SOLDER_FLASH := Color(1.0, 0.92, 0.6)
const FLASH_TIME := 0.45
## Offene Klammer: so weit gehoben und nach außen geschwenkt.
const CLAMP_LIFT := 0.45
const CLAMP_OUT := 0.25

static var _meshes: Dictionary = {}
static var _materials: Dictionary = {}
static var _glyph_ovens: Dictionary = {}
static var _holder: Node = null

var _key := ""
var _circuit_id := ""
var _permanent := false
var _tint := Color.WHITE
var _clamps: Array[Node3D] = []
var _solder_material: StandardMaterial3D
var _clamp_share := 1.0
var _flash_tween: Tween

## view = GameRun.circuit_view(id); permanent = mit Klammern und Lötpunkten. Nur ein Wechsel baut.
func setup(view: Dictionary, permanent: bool) -> void:
	var circuit_id := String(view.get("id", ""))
	var key := "%s|%s" % [circuit_id, str(permanent)]
	if key == _key:
		return
	_key = key
	_circuit_id = circuit_id
	_permanent = permanent
	for child in get_children():
		child.free()
	_clamps.clear()
	_tint = tint_of(String(view.get("kind", "")))
	var lit := _lit(light_of(_tint))
	_box("Koerper", Vector3(DEPTH, BODY_HEIGHT, WIDTH), Vector3(0.0, BODY_HEIGHT * 0.5, 0.0),
		MagazinTrayDress.lacquer())
	var steel := _steel()
	for item in _frame(Vector2(2.0, 3.0), LID, BODY_HEIGHT + 0.025, 0.05):
		_box("Deckelrahmen", item[0], item[1], steel)
	_box("Zeichengrund", Vector3(LID.x, 0.01, LID.y), Vector3(0.0, BODY_HEIGHT + 0.005, 0.0),
		_lit(DARK))
	for item in _frame(LID - Vector2.ONE * 0.02, LID - Vector2.ONE * 0.14, BODY_HEIGHT + 0.016,
			0.012):
		_box("Lichtsaum", item[0], item[1], lit)
	_build_glyph(String(view.get("glyph", "")))
	_box("Glasdeckel", Vector3(LID.x, 0.04, LID.y), Vector3(0.0, BODY_HEIGHT + 0.05, 0.0), _glass())
	_box("Frontlicht", Vector3(0.02, 0.08, WIDTH - 1.0),
		Vector3(-DEPTH * 0.5 - 0.011, 0.2, 0.0), lit)
	if permanent:
		_build_clamps()
	set_clamp(_clamp_share)

func circuit_id() -> String:
	return _circuit_id

func permanent() -> bool:
	return _permanent

func tint() -> Color:
	return _tint

## Die Farbe einer Schaltung nach Circuit.kind - dieselbe wie auf Leiterbahn und Hub.
static func tint_of(kind: String) -> Color:
	var color := CircuitIconView.kind_color(kind)
	var peak := maxf(maxf(color.r, maxf(color.g, color.b)), 1.0)
	return Color(color.r / peak, color.g / peak, color.b / peak, 1.0)

## Das Licht einer Farbe unter der Bloom-Schwelle.
static func light_of(color: Color) -> Color:
	return Color(color.r * LIGHT_GAIN, color.g * LIGHT_GAIN, color.b * LIGHT_GAIN, 1.0)

## Die Klammern: 0 = offen (gehoben, nach außen), 1 = geschlossen über den Flanken.
func set_clamp(share: float) -> void:
	_clamp_share = clampf(share, 0.0, 1.0)
	for i in _clamps.size():
		var side := -1.0 if i == 0 else 1.0
		var open := 1.0 - _clamp_share
		_clamps[i].position = Vector3(0.0, CLAMP_LIFT * open, side * CLAMP_OUT * open)

func clamp_share() -> float:
	return _clamp_share

func clamp_count() -> int:
	return _clamps.size()

## Die Lötpunkte blitzen auf und glimmen wieder ein.
func flash_solder() -> void:
	if _solder_material == null:
		return
	if _flash_tween != null and _flash_tween.is_valid():
		_flash_tween.kill()
	_solder_material.albedo_color = SOLDER_FLASH
	if not is_inside_tree():
		_solder_material.albedo_color = SOLDER
		return
	_flash_tween = create_tween()
	_flash_tween.tween_property(_solder_material, "albedo_color", SOLDER, FLASH_TIME) \
		.set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)

func settle_hard() -> void:
	if _flash_tween != null and _flash_tween.is_valid():
		_flash_tween.kill()
	_flash_tween = null
	if _solder_material != null:
		_solder_material.albedo_color = SOLDER

func solder_glow() -> Color:
	return _solder_material.albedo_color if _solder_material != null else Color.BLACK

func _build_clamps() -> void:
	var brass := _brass()
	for side: float in [-1.0, 1.0]:
		var clamp_node := Node3D.new()
		clamp_node.name = "Klammer%d" % (0 if side < 0.0 else 1)
		add_child(clamp_node)
		_clamps.append(clamp_node)
		_box("Flanke", Vector3(DEPTH * 0.62, BODY_HEIGHT - 0.04, 0.16),
			Vector3(0.0, (BODY_HEIGHT - 0.04) * 0.5, side * (WIDTH * 0.5 + 0.08)), brass, clamp_node)
		_box("Kopf", Vector3(DEPTH * 0.62, 0.06, 0.52),
			Vector3(0.0, HEIGHT + 0.03, side * (WIDTH * 0.5 - 0.1)), brass, clamp_node)
	_solder_material = StationParts.lit(SOLDER)
	var mesh := _cyl_mesh(0.15, 0.1)
	var i := 0
	for sx: float in [-1.0, 1.0]:
		for sz: float in [-1.0, 1.0]:
			var dot := MeshInstance3D.new()
			dot.name = "Lot%d" % i
			dot.mesh = mesh
			dot.material_override = _solder_material
			dot.position = Vector3(sx * (DEPTH * 0.5 + 0.12), 0.05, sz * (WIDTH * 0.5 + 0.12))
			dot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(dot)
			i += 1

func _build_glyph(glyph: String) -> void:
	var texture := glyph_texture(glyph, _tint)
	var quad := MeshInstance3D.new()
	quad.name = "Zeichen"
	quad.mesh = _quad_mesh(GLYPH_SIDE)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color(LIGHT_GAIN, LIGHT_GAIN, LIGHT_GAIN, 1.0)
	material.albedo_texture = texture
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR
	material.render_priority = 1
	quad.material_override = material
	quad.transform = Transform3D(StationParts.FLAT, Vector3(0.0, BODY_HEIGHT + 0.022, 0.0))
	quad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(quad)

## Die geteilte Backung eines Zeichens (null = der Baum nimmt gerade nichts auf).
static func glyph_texture(glyph: String, color: Color) -> Texture2D:
	var key := "%s|%s" % [glyph, color.to_html(false)]
	var known: SubViewport = _glyph_ovens.get(key)
	if known != null and is_instance_valid(known):
		return known.get_texture()
	var host := _shared_holder()
	if host == null:
		return null
	var oven := SubViewport.new()
	oven.name = "CircuitGlyphOven"
	oven.size = Vector2i(GLYPH_PX, GLYPH_PX)
	oven.transparent_bg = true
	oven.use_hdr_2d = false
	oven.disable_3d = true
	oven.render_target_update_mode = SubViewport.UPDATE_ONCE
	var icon := CircuitIconView.new(glyph, color)
	icon.size = Vector2(GLYPH_PX, GLYPH_PX)
	oven.add_child(icon)
	host.add_child(oven)
	_glyph_ovens[key] = oven
	return oven.get_texture()

static func _shared_holder() -> Node:
	if _holder != null and is_instance_valid(_holder):
		return _holder
	var tree := Engine.get_main_loop() as SceneTree
	if tree == null or tree.root == null:
		return null
	var holder := Node.new()
	holder.name = "CircuitGlyphOvens"
	tree.root.add_child(holder)
	if not holder.is_inside_tree():
		holder.free()
		return null
	_holder = holder
	return _holder

## Die vier Stege eines Rahmens als [Größe, Mitte] (x Bild-oben, z Bild-rechts).
static func _frame(outer: Vector2, inner: Vector2, y: float, height: float) -> Array:
	var out: Array = []
	for box: Transform3D in StationParts.frame_boxes(Vector2.ZERO, outer, inner, y, height):
		out.append([box.basis.get_scale(), box.origin])
	return out

func _box(part: String, size: Vector3, at: Vector3, material: Material,
		host: Node3D = null) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = part
	node.mesh = _box_mesh(size)
	node.material_override = material
	node.position = at
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	(host if host != null else self).add_child(node)
	return node

static func _box_mesh(size: Vector3) -> BoxMesh:
	var key := "box:%.4f:%.4f:%.4f" % [size.x, size.y, size.z]
	if not _meshes.has(key):
		var mesh := BoxMesh.new()
		mesh.size = size
		_meshes[key] = mesh
	return _meshes[key]

static func _cyl_mesh(radius: float, height: float) -> CylinderMesh:
	var key := "cyl:%.4f:%.4f" % [radius, height]
	if not _meshes.has(key):
		var mesh := CylinderMesh.new()
		mesh.top_radius = radius
		mesh.bottom_radius = radius
		mesh.height = height
		mesh.radial_segments = 16
		mesh.rings = 1
		_meshes[key] = mesh
	return _meshes[key]

static func _quad_mesh(side: float) -> QuadMesh:
	var key := "quad:%.4f" % side
	if not _meshes.has(key):
		var mesh := QuadMesh.new()
		mesh.size = Vector2(side, side)
		_meshes[key] = mesh
	return _meshes[key]

## Ein Mesh ist geteilt, wenn zwei Kartuschen dieselbe Instanz tragen (Test).
static func shared_mesh_count() -> int:
	return _meshes.size()

static func _lit(color: Color) -> StandardMaterial3D:
	var key := "lit:" + color.to_html(true)
	if not _materials.has(key):
		_materials[key] = StationParts.lit(color)
	return _materials[key]

static func _steel() -> Material:
	if not _materials.has("steel"):
		_materials["steel"] = StationParts.steel()
	return _materials["steel"]

static func _brass() -> Material:
	if not _materials.has("brass"):
		_materials["brass"] = StationParts.steel(BRASS, 0.25, 0.15)
	return _materials["brass"]

static func _glass() -> StandardMaterial3D:
	if not _materials.has("glass"):
		var material := StandardMaterial3D.new()
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.albedo_color = GLASS
		material.render_priority = 2
		_materials["glass"] = material
	return _materials["glass"]
