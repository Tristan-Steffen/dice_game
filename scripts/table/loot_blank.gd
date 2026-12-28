class_name LootBlank
## Der ROHLING eines Stücks Beute: Größe und Form seiner Art, matt und neutral, ohne Zeichen, Wert oder Seltenheit.
## Ursprung mittig auf der Standfläche, Achsen wie PotLootBody.make_piece (x = lange Kante).

const GRAPHITE := Color(0.66, 0.69, 0.75)
const DARK := Color(0.34, 0.355, 0.4)
const STEEL := Color(0.86, 0.89, 0.95)
const PALE := Color(0.95, 0.97, 1.0)
## So viele Chips hat der Stapel, so viele Elkos das Bündel.
const CHIPS := 5
const CHIP_JITTER := 0.07
const CHIP_SPOTS := 8

static var _shapes := {}
static var _plain: ShaderMaterial

static func make(kind: String) -> Node3D:
	var node := MeshInstance3D.new()
	node.name = "Rohling"
	node.mesh = shape(kind)
	node.material_override = _plain_skin()
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node

## Läßt einen Rohling in color glühen (energy 0 = neutral, über 1 blüht er).
static func tint(node: Node3D, color: Color, energy: float) -> void:
	var mesh := node as MeshInstance3D
	if mesh == null or (energy <= 0.0 and mesh.material_override == _plain_skin()):
		return
	if mesh.material_override == _plain_skin():
		mesh.material_override = _plain_skin().duplicate()
	var skin := mesh.material_override as ShaderMaterial
	skin.set_shader_parameter("tint", color)
	skin.set_shader_parameter("energy", maxf(energy, 0.0))

## Die Hülle eines Rohlings (x, Höhe, z).
static func size_of(kind: String) -> Vector3:
	return shape(kind).get_aabb().size

static func _plain_skin() -> ShaderMaterial:
	if _plain == null:
		_plain = ShaderMaterial.new()
		_plain.shader = preload("res://assets/shaders/loot_blank.gdshader")
	return _plain

## EIN Netz je Art, von allen geteilt.
static func shape(kind: String) -> ArrayMesh:
	if not _shapes.has(kind):
		var tool := Forge.new()
		match kind:
			PotPrize.ITEM_STAMP:
				_stick(tool)
			PotPrize.ITEM_SOUL:
				_vial(tool)
			PotPrize.ITEM_PART:
				_module(tool)
			PotPrize.ITEM_MONEY:
				_chips(tool)
			PotPrize.ITEM_ENERGY:
				_cells(tool)
			_:
				tool.box(Vector3(2.4, 0.3, 2.4), Vector3(0.0, 0.15, 0.0), GRAPHITE)
		_shapes[kind] = tool.commit()
	return _shapes[kind]

## Platine mit Kontakten am Stecker (−X).
static func _board(tool: Forge) -> void:
	var half := StampStick.LENGTH * 0.5
	tool.box(Vector3(StampStick.LENGTH, StampStick.BOARD, StampStick.WIDTH), Vector3(0.0, StampStick.BOARD * 0.5, 0.0), DARK)
	for i in 7:
		tool.box(Vector3(StampStick.PLUG - 0.06, 0.02, 0.13), Vector3(-half + StampStick.PLUG * 0.5, StampStick.BOARD + 0.01,
			(float(i) - 3.0) * 0.22), PALE)

static func _stick(tool: Forge) -> void:
	_board(tool)
	var half := StampStick.LENGTH * 0.5
	var from := -half + StampStick.DECK_FROM
	var high := StampStick.THICK - StampStick.BOARD - 0.03
	tool.box(Vector3(half - from, high, StampStick.WIDTH), Vector3((from + half) * 0.5, StampStick.BOARD + high * 0.5, 0.0), GRAPHITE)
	# Schirm und Lampenleiste sind leer.
	var mid := half - StampStick.SCREEN_AT
	var top := StampStick.BOARD + high
	tool.box(Vector3(StampStick.SCREEN_LEN, 0.015, StampStick.SCREEN_W), Vector3(mid, top + 0.0075, 0.0), DARK)
	for side: float in [-1.0, 1.0]:
		tool.box(Vector3(half - from, 0.03, 0.07), Vector3((from + half) * 0.5, top + 0.015, side * (StampStick.WIDTH * 0.5 - 0.035)), STEEL)
		tool.box(Vector3(0.07, 0.03, StampStick.WIDTH - 0.14), Vector3((from + 0.035) if side < 0.0 else (half - 0.035), top + 0.015, 0.0), STEEL)

static func _vial(tool: Forge) -> void:
	_board(tool)
	var half := StampStick.LENGTH * 0.5
	var from := -half + StampStick.TUBE_FROM
	var long := half - from
	var high := StampStick.VIAL_TOP - StampStick.BOARD
	for i in 3:
		var tube := CapsuleMesh.new()
		tube.radius = StampStick.TUBE_HALF.x
		tube.height = long
		tube.radial_segments = 16
		tube.rings = 4
		var flat := Basis.from_scale(Vector3(1.0, high * 0.5 / StampStick.TUBE_HALF.x, 1.0)) * Basis(Vector3.BACK, PI * 0.5)
		tool.add(tube, Transform3D(flat, Vector3((from + half) * 0.5, StampStick.BOARD + high * 0.5, (float(i) - 1.0) * StampStick.TUBE_PITCH)), PALE)
	for x: float in [from + 0.1, half - 0.18]:
		tool.box(Vector3(StampStick.COLLAR_LEN, high, StampStick.WIDTH), Vector3(x, StampStick.BOARD + high * 0.5, 0.0), GRAPHITE)

static func _module(tool: Forge) -> void:
	# Das Gehäuse steht im Netz quer (x = Bild-rechts).
	tool.add(ComboPartBody.case_mesh(), Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3.ZERO), GRAPHITE)
	for side: float in [-1.0, 1.0]:
		for i in ComboPartBody.LEGS:
			var x := (float(i) - float(ComboPartBody.LEGS - 1) * 0.5) * ComboPartBody.LEG_PITCH
			tool.box(Vector3(ComboPartBody.LEG_WIDTH + 0.01, ComboPartBody.LEG_TOP + 0.01, 0.11),
				Vector3(x, (ComboPartBody.LEG_TOP + 0.01) * 0.5, side * (ComboPartBody.HULL.x * 0.5 - 0.055)), PALE)
	var plate := ComboPartBody.SHAPE_EDGE
	tool.box(Vector3(plate, ComboPartBody.PLATE_H, plate), Vector3(-ComboPartBody.SHAPE_Y, ComboPartBody.TOP + ComboPartBody.PLATE_H * 0.5, 0.0), STEEL)
	tool.box(Vector3(plate - 0.2, 0.02, plate - 0.2), Vector3(-ComboPartBody.SHAPE_Y, ComboPartBody.TOP + ComboPartBody.PLATE_H + 0.01, 0.0), DARK)
	tool.box(Vector3(ComboPartBody.WINDOW.y, 0.03, ComboPartBody.WINDOW.x), Vector3(-ComboPartBody.WINDOW_Y, ComboPartBody.TOP + 0.015, 0.0), DARK)

static func _chips(tool: Forge) -> void:
	var disc := CylinderMesh.new()
	disc.top_radius = ChipStackView.CHIP_RADIUS
	disc.bottom_radius = ChipStackView.CHIP_RADIUS
	disc.height = ChipStackView.CHIP_HEIGHT - 0.03
	disc.radial_segments = 40
	disc.rings = 0
	var face := CylinderMesh.new()
	face.top_radius = ChipStackView.CHIP_RADIUS * 0.6
	face.bottom_radius = face.top_radius
	face.height = 0.02
	face.radial_segments = 32
	face.rings = 0
	for i in CHIPS:
		var at := Vector3(sin(float(i) * 2.4) * CHIP_JITTER, ChipStackView.CHIP_HEIGHT * (float(i) + 0.5), cos(float(i) * 1.9) * CHIP_JITTER)
		var turn := Basis(Vector3.UP, float(i) * 0.37)
		tool.add(disc, Transform3D(turn, at), GRAPHITE)
		for k in CHIP_SPOTS:
			var way := turn * Basis(Vector3.UP, TAU * float(k) / float(CHIP_SPOTS))
			tool.box(Vector3(0.2, ChipStackView.CHIP_HEIGHT - 0.012, 0.26), at + way * Vector3(ChipStackView.CHIP_RADIUS - 0.095, 0.0, 0.0), PALE, way)
		tool.add(face, Transform3D(turn, at + Vector3.UP * (ChipStackView.CHIP_HEIGHT * 0.5 - 0.005)), STEEL)

## Drei Elkos nebeneinander, die Dosen längs z.
static func _cells(tool: Forge) -> void:
	for i in 3:
		var x := (float(i) - 1.0) * ElkoBody.ROW_PITCH
		var z := (0.14 if i == 1 else -0.06)
		var lie := Basis(Vector3.RIGHT, PI * 0.5)
		var y := ElkoBody.CRIMP_DIAMETER * 0.5
		tool.add(ElkoBody._cylinder(ElkoBody.CAN_DIAMETER * 0.5, ElkoBody.CAN_LENGTH, 20), Transform3D(lie, Vector3(x, y, z)), STEEL)
		tool.add(ElkoBody._cylinder(ElkoBody.CRIMP_DIAMETER * 0.5, ElkoBody.CRIMP_HEIGHT * 1.6, 20),
			Transform3D(lie, Vector3(x, y, z + ElkoBody.CAN_LENGTH * 0.5 - 0.05)), PALE)
		for side: float in [-1.0, 1.0]:
			tool.box(Vector3(0.05, 0.05, ElkoBody.LEG_REACH), Vector3(x + side * ElkoBody.LEG_SPREAD * 0.5, y,
				z + (ElkoBody.CAN_LENGTH + ElkoBody.LEG_REACH) * 0.5), PALE)

## Sammelt Grundkörper zu EINEM gefärbten Netz, auf der Standfläche zentriert.
class Forge:
	var _points := PackedVector3Array()
	var _normals := PackedVector3Array()
	var _colors := PackedColorArray()

	func box(size: Vector3, at: Vector3, color: Color, turn := Basis()) -> void:
		var mesh := BoxMesh.new()
		mesh.size = size
		add(mesh, Transform3D(turn, at), color)

	func add(mesh: Mesh, xf: Transform3D, color: Color) -> void:
		var arrays := mesh.surface_get_arrays(0)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		var order := PackedInt32Array()
		if arrays[Mesh.ARRAY_INDEX] != null:
			order = arrays[Mesh.ARRAY_INDEX]
		if order.is_empty():
			order.resize(points.size())
			for i in points.size():
				order[i] = i
		var turn := xf.basis.inverse().transposed()
		var tone := color.srgb_to_linear()
		for i in order:
			_points.append(xf * points[i])
			_normals.append((turn * normals[i]).normalized())
			_colors.append(tone)

	func commit() -> ArrayMesh:
		var hull := AABB(_points[0], Vector3.ZERO)
		for p in _points:
			hull = hull.expand(p)
		var home := Vector3(hull.get_center().x, hull.position.y, hull.get_center().z)
		for i in _points.size():
			_points[i] -= home
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = _points
		arrays[Mesh.ARRAY_NORMAL] = _normals
		arrays[Mesh.ARRAY_COLOR] = _colors
		var mesh := ArrayMesh.new()
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		return mesh
