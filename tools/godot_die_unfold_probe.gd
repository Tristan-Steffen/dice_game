extends SceneTree
## Entwurfs-Probe: ein Würfel blüht zur physischen Die-View auf. Die Seitenwände schwenken an
## den OBEREN Kanten hoch (Außenseiten bleiben oben), die Seele wandert als Kugel durch die
## Ecke in ihre Fassung oben links, das Kreuz senkt sich aufs Kontaktbett. Je Stil eine Tafel.
##   Godot --path . --resolution 1280x720 --position 4000,2400 --quit-after 3000 \
##     --script tools/godot_die_unfold_probe.gd
## Bilder: E:/Generated Images/Fumble/wuerfel_abwicklung_2026-12-09/

const OUT := "E:/Generated Images/Fumble/wuerfel_abwicklung_2026-12-09/"
const TILE := Vector2i(640, 560)
const COLUMNS := 5
const BED := 60.0
const PLATE := 1.9
const THICK := 0.14
const HOVER := 2.5
const REST := 0.1 - (1.0 - THICK)
const SOCKET := Vector3(-2.0, 0.0, -2.35)
const ORDER := ["OBEN", "RECHTS", "LINKS", "VORNE", "HINTEN", "UNTEN"]
const TIMES := [0.0, 0.2, 0.36, 0.5, 0.68, 0.8, 0.92, 1.0, 1.0, 1.0]
const GHOST_FRAME := 8
const SOULLESS_FRAME := 9
const GHOST_AXES := ["OBEN", "VORNE", "LINKS"]
const GHOST_COLOR := Color(0.3, 0.9, 1.0)
const STYLES := [
	{"name": "a_klavierlack", "plate": Color(0.02, 0.02, 0.03), "rough": 0.08, "metal": 0.0,
		"alpha": 1.0, "rim": 1.3, "hinge": Color(0.6, 0.62, 0.66), "deck": Color(0.03, 0.05, 0.045),
		"bed": Color(0.015, 0.015, 0.02), "bed_metal": 0.0, "contact": Color(0.85, 0.65, 0.25),
		"lamp": Color(0, 0, 0, 0)},
	{"name": "b_rauchglas", "plate": Color(0.10, 0.14, 0.18), "rough": 0.05, "metal": 0.0,
		"alpha": 0.5, "rim": 0.9, "hinge": Color(0.85, 0.65, 0.25), "deck": Color(0.02, 0.07, 0.05),
		"bed": Color(0.03, 0.09, 0.07), "bed_metal": 0.0, "contact": Color(0.9, 0.72, 0.3),
		"lamp": Color(0.3, 0.9, 1.0)},
	{"name": "c_stahl", "plate": Color(0.42, 0.44, 0.48), "rough": 0.35, "metal": 0.6,
		"alpha": 1.0, "rim": 0.7, "hinge": Color(0.12, 0.12, 0.14), "deck": Color(0.04, 0.04, 0.05),
		"bed": Color(0.25, 0.26, 0.29), "bed_metal": 0.6, "contact": Color(0.9, 0.55, 0.15),
		"lamp": Color(0.3, 1.0, 0.5)},
]

var game: Node
var view: SubViewport
var stage: Node3D
var die: Node3D
var faces: DieFaceDisplay
var orb: MeshInstance3D
var orb_material: StandardMaterial3D
var socket_label: Label3D
var lamp_material: StandardMaterial3D
var hinges := {}
var hinge_home := {}
var rims := {}
var turns := {}
var plate_parts: Array[Node3D] = []
var style_index := 0
var frame := -1
var wait := 0
var sheet: Image

func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	game = (load("res://scenes/scene_root.tscn") as PackedScene).instantiate()
	root.add_child(game)
	current_scene = game

func _solid(color: Color, rough := 0.4, metal := 0.0, alpha := 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(color.r, color.g, color.b, alpha)
	m.roughness = rough
	m.metallic = metal
	if alpha < 1.0:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return m

func _glow(color: Color, energy: float) -> StandardMaterial3D:
	var m := _solid(Color(0.02, 0.02, 0.02))
	m.emission_enabled = true
	m.emission = color
	m.emission_energy_multiplier = energy
	return m

func _box(parent: Node3D, size: Vector3, at: Vector3, material: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	node.mesh = mesh
	node.position = at
	node.material_override = material
	parent.add_child(node)
	return node

func _definition(soul: bool) -> DieDefinition:
	var def := DieDefinition.standard()
	def.faces = [3, 8, 5, 12, 6, 4]
	def.set_face_material(3, "ruby")
	def.set_face_material(0, "gold")
	def.levels[0] = 2
	def.set_face_material(1, "glass")
	def.set_rune(4, Rune.all()[0].id)
	def.essence_id = Essence.NEON if soul else ""
	return def

func _setup_view() -> void:
	view = SubViewport.new()
	view.size = TILE
	view.world_3d = root.world_3d
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	var cam := Camera3D.new()
	cam.fov = 30.0
	view.add_child(cam)
	var target := Vector3(1.0, BED + 0.5, -0.3)
	cam.global_position = target + Vector3(0.0, 13.5, 8.5)
	cam.look_at(target, Vector3.UP)
	cam.current = true

func _build(style: Dictionary) -> void:
	if stage != null:
		stage.free()
	hinges.clear()
	hinge_home.clear()
	rims.clear()
	turns.clear()
	plate_parts.clear()
	stage = Node3D.new()
	game.add_child(stage)
	stage.global_position = Vector3(0, BED, 0)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-62, 28, 0)
	sun.light_energy = 0.9
	stage.add_child(sun)
	_box(stage, Vector3(18, 0.2, 14), Vector3(0, -0.1, 0), _solid(style["deck"], 0.5))
	lamp_material = _glow(Color.WHITE, 0.05)
	var bed := _solid(style["bed"], 0.25, style["bed_metal"])
	var contact := _solid(style["contact"], 0.3, 0.5)
	for spot: Vector3 in [Vector3.ZERO, Vector3(2, 0, 0), Vector3(-2, 0, 0), Vector3(0, 0, 2),
			Vector3(0, 0, -2), Vector3(4, 0, 0)]:
		_box(stage, Vector3(1.96, 0.06, 1.96), spot + Vector3(0, 0.03, 0), bed)
		for sx: float in [-0.5, 0.5]:
			for sz: float in [-0.5, 0.5]:
				_box(stage, Vector3(0.2, 0.04, 0.2), spot + Vector3(sx, 0.08, sz), contact)
		for side: float in [-0.99, 0.99]:
			_box(stage, Vector3(2.0, 0.04, 0.05), spot + Vector3(0, 0.05, side), lamp_material)
			_box(stage, Vector3(0.05, 0.04, 2.0), spot + Vector3(side, 0.05, 0), lamp_material)
	_build_socket(style, bed)
	die = DieBuilder.build()
	stage.add_child(die)
	(die.get_node("RigidBody3D") as RigidBody3D).freeze = true
	faces = die.get_node("RigidBody3D/Faces") as DieFaceDisplay
	faces.apply_definition(_definition(true))
	faces.set_pool_enabled(false)
	_rig(style)
	_build_orb()
	_pose(1.0)
	for axis: String in ORDER:
		var up: Vector3 = (faces.quads[axis] as Node3D).global_basis.y
		turns[axis] = up.signed_angle_to(Vector3(0, 0, -1), Vector3.UP)
	_pose(0.0)

func _build_socket(style: Dictionary, bed: Material) -> void:
	var base := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 0.78
	disc.bottom_radius = 0.78
	disc.height = 0.08
	base.mesh = disc
	base.position = SOCKET + Vector3(0, 0.04, 0)
	base.material_override = bed
	stage.add_child(base)
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = 0.5
	torus.outer_radius = 0.64
	ring.mesh = torus
	ring.position = SOCKET + Vector3(0, 0.12, 0)
	ring.material_override = _solid(style["hinge"], 0.3, 0.5)
	stage.add_child(ring)
	socket_label = Label3D.new()
	socket_label.font = DieFaceDisplay.NUMBER_FONT
	socket_label.font_size = 96
	socket_label.pixel_size = 0.0034
	socket_label.rotation_degrees = Vector3(-90, 0, 0)
	socket_label.position = SOCKET + Vector3(0, 0.02, 0.95)
	stage.add_child(socket_label)

## Hängt jede Seite an ihr Scharnier: die Wände an die oberen Kanten, die Unterseite an RECHTS.
func _rig(style: Dictionary) -> void:
	var plate := _solid(style["plate"], style["rough"], style["metal"], style["alpha"])
	var knuckle := _solid(style["hinge"], 0.3, 0.5)
	for axis: String in ORDER:
		var d: Vector3 = DiceController.AXIS_DIRECTIONS[axis]
		var quad: MeshInstance3D = faces.quads[axis]
		var hinge := Node3D.new()
		var parent: Node3D = faces
		var at := Vector3.UP
		var local := Vector3.UP
		var line := Vector3.ZERO
		if axis == "UNTEN":
			parent = hinges["RECHTS"]
			at = Vector3(1, -1, 0)
			local = Vector3(0, -2, 0)
			line = Vector3(0, 0, 1)
		elif axis != "OBEN":
			at = d + Vector3.UP
			local = at
			line = d.cross(Vector3.UP)
		parent.add_child(hinge)
		hinge.position = local
		faces.remove_child(quad)
		hinge.add_child(quad)
		quad.position -= at
		hinges[axis] = hinge
		hinge_home[axis] = local
		plate_parts.append(_box(quad, Vector3(PLATE, PLATE, THICK),
			Vector3(0, 0, -(DieBuilder.FACE_MARGIN + THICK * 0.5)), plate))
		var rim := _glow(Color.WHITE, 1.0)
		rims[axis] = rim
		var edge := PLATE * 0.5 - 0.04
		for side: float in [-edge, edge]:
			plate_parts.append(_box(quad, Vector3(PLATE, 0.08, 0.05), Vector3(0, side, -0.02), rim))
			plate_parts.append(_box(quad, Vector3(0.08, PLATE - 0.16, 0.05), Vector3(side, 0, -0.02), rim))
		if line == Vector3.ZERO:
			continue
		for along: float in [-0.5, 0.5]:
			var pin := MeshInstance3D.new()
			var mesh := CylinderMesh.new()
			mesh.top_radius = 0.07
			mesh.bottom_radius = 0.07
			mesh.height = 0.42
			pin.mesh = mesh
			pin.basis = Basis(Quaternion(Vector3.UP, line))
			pin.position = line * along
			pin.material_override = knuckle
			hinge.add_child(pin)
			plate_parts.append(pin)
	_write_rims(style)

func _write_rims(style: Dictionary) -> void:
	for axis: String in rims:
		var rim: StandardMaterial3D = rims[axis]
		rim.emission = DieFaceDisplay.intense(faces.edge_base)
		rim.emission_energy_multiplier = style["rim"]

func _build_orb() -> void:
	orb = MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = 0.4
	ball.height = 0.8
	orb.mesh = ball
	orb_material = _glow(DieFaceDisplay.intense(faces.edge_base), 2.6)
	orb.material_override = orb_material
	stage.add_child(orb)
	for tilt: Vector3 in [Vector3(90, 0, 0), Vector3(0, 0, 90)]:
		var cage := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = 0.45
		torus.outer_radius = 0.5
		cage.mesh = torus
		cage.rotation_degrees = tilt
		cage.material_override = _solid(Color(0.6, 0.62, 0.66), 0.3, 0.5)
		orb.add_child(cage)

## Die ganze Fahrt als reine Funktion von t.
func _pose(t: float) -> void:
	var open := t > 0.01
	var angle := smoothstep(0.05, 0.55, t) * PI * 0.5
	var lower := smoothstep(0.7, 0.9, t)
	var out := smoothstep(0.22, 0.6, t)
	var upright := smoothstep(0.86, 1.0, t)
	for name: String in ["Fill", "Beams", "CornerCaps"]:
		var part := faces.get_node_or_null("Edges/" + name) as Node3D
		if part != null:
			part.visible = not open and (name != "CornerCaps" or faces.essence_id != "")
	for part in plate_parts:
		part.visible = open
	for axis: String in ORDER:
		var hinge: Node3D = hinges[axis]
		hinge.position = hinge_home[axis]
		if axis == "UNTEN":
			hinge.basis = Basis(Vector3(0, 0, 1), angle)
		elif axis != "OBEN":
			var d: Vector3 = DiceController.AXIS_DIRECTIONS[axis]
			hinge.basis = Basis(d.cross(Vector3.UP), angle)
		var turn: float = turns.get(axis, 0.0) * upright
		(faces.labels[axis] as Node3D).rotation.z = turn
		for overlays: Dictionary in [faces.rune_overlays, faces.rune_overlays_second,
				faces.rune_overlays_third]:
			if overlays.has(axis):
				(overlays[axis] as Node3D).rotation.z = turn
	die.position = Vector3(0, lerpf(HOVER, REST, lower), 0)
	# Die Kugel reist auf Höhe des Kreuzes und sinkt erst mit ihm.
	var seat := SOCKET + Vector3(0, maxf(0.45, die.position.y + 1.0), 0)
	orb.position = die.position.lerp(seat, out) + Vector3.UP * sin(out * PI) * 0.4
	var latched := t >= 0.9
	lamp_material.emission_energy_multiplier = 2.0 if latched else 0.05

func _dress(style: Dictionary, index: int) -> void:
	var soul := index != SOULLESS_FRAME
	faces.apply_definition(_definition(soul))
	faces.reset_number_tints()
	_write_rims(style)
	orb.visible = soul
	socket_label.text = "%s · %d" % [Essence.symbol_of(Essence.NEON), Essence.number_of(Essence.NEON)] if soul else "leer"
	socket_label.modulate = DieFaceDisplay.intense(faces.edge_base) if soul else Color(0.35, 0.36, 0.4)
	var lamp: Color = style["lamp"]
	lamp_material.emission = DieFaceDisplay.intense(faces.edge_base) if lamp.a == 0.0 else lamp
	_pose(TIMES[index])
	if index != GHOST_FRAME:
		return
	for axis: String in GHOST_AXES:
		(hinges[axis] as Node3D).position.y += 0.22
		var rim: StandardMaterial3D = rims[axis]
		rim.emission = GHOST_COLOR
		rim.emission_energy_multiplier = 3.0
		var face: int = DiceController.AXIS_FACE_INDEX[axis]
		faces.set_face_value_at(face, _definition(true).faces[face] + 2)
		faces.set_face_number_tint(face, DieFaceDisplay.PREVIEW_NUMBER_COLOR)

func _process(_delta: float) -> bool:
	if Time.get_ticks_msec() < 4000:
		return false
	if view == null:
		_setup_view()
		return false
	if frame < 0:
		_build(STYLES[style_index])
		sheet = Image.create(TILE.x * COLUMNS, TILE.y * 2, false, Image.FORMAT_RGBA8)
		frame = 0
		_dress(STYLES[style_index], frame)
		wait = 0
		return false
	wait += 1
	if wait < 12:
		return false
	wait = 0
	var shot := view.get_texture().get_image()
	shot.convert(Image.FORMAT_RGBA8)
	sheet.blit_rect(shot, Rect2i(Vector2i.ZERO, TILE),
		Vector2i((frame % COLUMNS) * TILE.x, (frame / COLUMNS) * TILE.y))
	if frame == 7 or frame == GHOST_FRAME:
		shot.save_png(OUT + "%s_%s.png" % [STYLES[style_index]["name"],
			"fertig" if frame == 7 else "geist"])
	frame += 1
	if frame < TIMES.size():
		_dress(STYLES[style_index], frame)
		return false
	sheet.save_png(OUT + "%s_folge.png" % STYLES[style_index]["name"])
	style_index += 1
	frame = -1
	return style_index >= STYLES.size()
