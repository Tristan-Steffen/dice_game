class_name DieBloom
extends Node3D
## Der Würfel BLÜHT AUF (Plan docs/plan_wuerfel_abwicklung.md): ein echter Würfel, dessen
## sechs Seiten an Scharnieren hängen. Offen liegt er erst als Kreuz flach, dann gleiten die
## Platten in die SPALTE des Bretts (Plan docs/plan_block_brett.md): Reihe r = Seite
## DieNet.LINE[r], die Essenz als Kugel darüber. Die Pose ist eine REINE Funktion zweier
## Anteile (set_open, set_line). Lokal: x = rechts, z = unten, y = oben; der Ursprung liegt
## unter der Mitte des Kreuzes bzw. der Spalte auf der Standfläche.

## Platte unter jeder Seite (Würfel-Einheiten, Kante 2): die Fuge ist der Spalt dazwischen.
const PLATE := 1.9
const THICK := 0.14
const RIM := 0.07
const RIM_ENERGY := 1.1
const LATCH_ENERGY := 1.9
const KNUCKLE_RADIUS := 0.07
const KNUCKLE_LENGTH := 0.42
## Die Kugel der Essenz (Würfel-Einheiten) und ihr Sitz über dem Bett.
const ORB_RADIUS := 0.42
const ORB_SEAT := 0.38
const ORB_HOP := 0.4
const ORB_ENERGY := 2.6
## So lange läuft eine neue Essenz durch die sechs Kantenrahmen, von Reihe 0 nach unten.
const POUR_TIME := 0.7
const POUR_DRY := 0.25
## Der Schlag der Präge-Zeremonie: so tief (Welt) und so lang.
const STRIKE_DEPTH := 0.16
const STRIKE_TIME := 0.2
const PLATE_COLOR := Color(0.02, 0.02, 0.03)
const KNUCKLE_COLOR := Color(0.62, 0.64, 0.68)
const CAGE_COLOR := Color(0.78, 0.62, 0.32)
const OPEN_TIME := 0.6
## Vom Kreuz in die Spalte.
const LINE_TIME := 0.35
## Die Spalte in Zellen: Fassung darüber, sechs Seiten, Schild darunter.
const LINE_SOCKET_CELLS := 1.0
## Teilung der Spalte in Würfelkanten: 2,3 Welt wie eine Spalte des Lagers (Brett = sechs Lager-Spalten).
const LINE_PITCH := 2.3 / 1.92

var die: Node3D
var faces: DieFaceDisplay
var def: DieDefinition
var die_scale := DiceTrayView.DIE_SCALE

var _pivot: Node3D
var _orb: MeshInstance3D
var _orb_material: StandardMaterial3D
## Je Seite: ihr Scharnier (die Mitte hat keins), dessen Achse, das Quad samt Ruhelage.
var _hinges := {}
var _axes := {}
var _quads := {}
var _quad_home := {}
var _turns := {}
var _plates := {}
var _rims := {}
var _rim_override := {}
var _lift := {}
var _strike := {}
var _strike_tweens := {}
var _pour := 1.0
var _pour_tween: Tween
var _plate_parts: Array[Node3D] = []
var _knuckles: Array[Node3D] = []
var _share := 0.0
var _line := 0.0
var _target := 0.0
var _tween: Tween
var _hover_y := DiceTrayView.FLOAT_HEIGHT
var _rest_y := 0.0
var _bed_y := 0.0
var _lean_from := Basis()
var _lean := 1.0

## Würfel-lokal -> Bloom: Seite 0 nach oben, Würfel-oben (+Y) nach Netz-oben (-z).
static func open_basis() -> Basis:
	return Basis(Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0))

func setup(shown: DieDefinition, scale_factor := DiceTrayView.DIE_SCALE) -> void:
	die_scale = scale_factor
	_pivot = Node3D.new()
	_pivot.name = "Pivot"
	add_child(_pivot)
	die = DieBuilder.build()
	die.scale = Vector3.ONE * die_scale
	_pivot.add_child(die)
	var body: RigidBody3D = die.get_node("RigidBody3D")
	body.freeze = true
	body.collision_layer = 0
	body.collision_mask = 0
	faces = die.get_node("RigidBody3D/Faces") as DieFaceDisplay
	faces.set_pool_enabled(false)
	faces.effects_muted = true
	_rig()
	_build_orb()
	apply_definition(shown)
	_measure_turns()
	set_open(0.0)

## Stellt Würfel, Kugel und Lichtkanten auf def (auch eine Vorschau-Kopie).
func apply_definition(shown: DieDefinition) -> void:
	def = shown
	if def == null:
		return
	faces.apply_definition(def)
	faces.set_tint(DiceController.KIND_TINTS.get(def.style_id, Color.WHITE))
	var soul := Essence.is_valid_id(def.essence_id)
	_orb_material.emission = DieFaceDisplay.intense(faces.edge_base)
	_orb.set_meta("soul", soul)
	for face in _rims:
		_write_rim(face)
	set_open(_share)

## Schwebehöhe der Würfelmitte (geschlossen) und Oberkante des Betts (offen), lokal.
func configure(hover: float, bed: float) -> void:
	_hover_y = hover
	_bed_y = bed
	_rest_y = bed - (DieBuilder.HALF_EXTENT - THICK) * die_scale
	set_open(_share)

## Die Lage, aus der der Würfel kommt (Welt-Basis eines Vorrats-Würfels); set_lean(0) zeigt
## ihn so, 1 in der Lage des Kreuzes.
func lean_from(global_from: Basis) -> void:
	var own := global_basis.orthonormalized() if is_inside_tree() else Basis()
	_lean_from = (own.inverse() * global_from.orthonormalized()).orthonormalized()

func set_lean(share: float) -> void:
	_lean = clampf(share, 0.0, 1.0)
	set_open(_share)

## Die Mitte des Würfels lokal (geschlossen: auf der Schwebehöhe).
func center_offset() -> Vector3:
	return _pivot.position

func share() -> float:
	return _share

## Wie weit die Platten vom Kreuz in die Spalte geglitten sind.
func line_share() -> float:
	return _line

## Ganz offen heißt: in der Spalte.
func is_open() -> bool:
	return _share >= 1.0 and _line >= 1.0

## So lange dauert das Zuklappen vom jetzigen Stand aus.
func close_time(time := OPEN_TIME) -> float:
	return _share * time + _line * LINE_TIME

func is_closed() -> bool:
	return _share <= 0.0

## Bewegt er sich gerade aufs Kreuz zu?
func opening() -> bool:
	return _target >= 1.0 and _tween != null and _tween.is_valid() and _tween.is_running()

func open(time := OPEN_TIME) -> void:
	_run_to(1.0, time)

func close(time := OPEN_TIME) -> void:
	_run_to(0.0, time)

## Hart: offen (in der Spalte) oder zu, ohne Fahrt.
func settle(to_open: bool) -> void:
	_kill_tween()
	if _pour_tween != null and _pour_tween.is_valid():
		_pour_tween.kill()
	_pour = 1.0
	_target = 1.0 if to_open else 0.0
	set_open(_target)
	set_line(_target)

## Auf: erst das Kreuz, dann in die Spalte. Zu: erst ins Kreuz, dann zuklappen.
func _run_to(target: float, time: float) -> void:
	if is_equal_approx(_target, target) and _tween != null and _tween.is_valid() and _tween.is_running():
		return
	_kill_tween()
	_target = target
	var cross_span := absf(target - _share)
	var line_span := absf(target - _line)
	if (cross_span <= 0.0 and line_span <= 0.0) or time <= 0.0 or not is_inside_tree():
		set_open(target)
		set_line(target)
		return
	_tween = create_tween()
	if target >= 1.0:
		if cross_span > 0.0:
			_tween.tween_method(set_open, _share, 1.0, time * cross_span)
		_tween.tween_method(set_line, _line, 1.0, LINE_TIME * maxf(line_span, 0.001))
	else:
		if line_span > 0.0:
			_tween.tween_method(set_line, _line, 0.0, LINE_TIME * line_span)
		_tween.tween_method(set_open, _share, 0.0, time * maxf(cross_span, 0.001))

## Vom Kreuz (0) in die Spalte (1); nur am ganz offenen Würfel.
func set_line(share_value: float) -> void:
	_line = clampf(share_value, 0.0, 1.0) if _share >= 1.0 else 0.0
	set_open(_share)

func _kill_tween() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = null

## Die ganze Pose als reine Funktion des Anteils: Wände schwenken, Kugel wandert, das
## Kreuz senkt sich aufs Bett, die Ziffern richten sich auf.
func set_open(share_value: float) -> void:
	_share = clampf(share_value, 0.0, 1.0)
	if _share < 1.0:
		_line = 0.0
	if faces == null:
		return
	var opened := _share > 0.01
	var angle := smoothstep(0.05, 0.55, _share) * PI * 0.5
	var lower := smoothstep(0.7, 0.9, _share)
	var out := smoothstep(0.22, 0.6, _share)
	var upright := smoothstep(0.86, 1.0, _share)
	for part_name: String in ["Fill", "Beams", "CornerCaps"]:
		var part := faces.get_node_or_null("Edges/" + part_name) as Node3D
		if part != null:
			part.visible = not opened and (part_name != "CornerCaps" or faces.essence_id != "")
	for part in _plate_parts:
		part.visible = opened
	# In der Spalte hängen die Platten an keiner Kante mehr: die Scharnier-Stifte sind fort.
	for pin in _knuckles:
		pin.visible = opened and _line <= 0.0
	for face: int in _hinges:
		(_hinges[face] as Node3D).basis = Basis(_axes[face], angle)
	for face in 6:
		_apply_quad(face, upright)
	_pivot.position = Vector3(0.0, lerpf(_hover_y, _rest_y, lower), 0.0)
	_pivot.basis = _lean_from.slerp(open_basis(), _lean) if _lean < 1.0 else open_basis()
	var center := _pivot.position
	var seat := socket_offset()
	seat.y = maxf(seat.y, center.y + (DieBuilder.HALF_EXTENT - THICK + ORB_SEAT) * die_scale)
	_orb.position = center.lerp(seat, out) + Vector3.UP * sin(out * PI) * ORB_HOP * die_scale
	# Auf der Bank taucht sie in ihre Ampulle.
	_orb.scale = Vector3.ONE * maxf(1.0 - smoothstep(0.4, 1.0, _line), 0.001)
	_orb.visible = bool(_orb.get_meta("soul", false)) and out > 0.0 and _line < 1.0
	for face in _rims:
		_write_rim(face)

func _apply_quad(face: int, upright := -1.0) -> void:
	var quad: Node3D = _quads.get(face)
	if quad == null:
		return
	if upright < 0.0:
		upright = smoothstep(0.86, 1.0, _share)
	var home: Transform3D = _quad_home[face]
	var turn := float(_turns.get(face, 0.0)) * upright
	var push := (float(_lift.get(face, 0.0)) + float(_strike.get(face, 0.0))) / maxf(die_scale, 0.01)
	quad.transform = Transform3D(home.basis * Basis(Vector3(0, 0, 1), turn),
		home.origin + home.basis.z * push)
	if _line > 0.0:
		# Die Gleitstrecke in Wurzel-Koordinaten, umgerechnet in den Rahmen des Scharniers.
		var slide := (_line_cell(face) - _cross_cell(face)) * _line
		var parent := relative(quad.get_parent() as Node3D)
		quad.position += parent.basis.inverse() * slide

# --- Platten: Geist, Säume, Schlag -------------------------------------------------------

## Hebt eine Platte wie eine Taste (Welt-Einheiten, 0 = auf dem Bett).
func set_plate_lift(face: int, lift: float) -> void:
	if is_equal_approx(float(_lift.get(face, 0.0)), lift):
		return
	_lift[face] = lift
	_apply_quad(face)

## Färbt die Lichtkante einer Platte (Geist, Heftung); reset_plate stellt sie zurück.
func set_plate_rim(face: int, color: Color, energy: float) -> void:
	var want := [color, energy]
	if _rim_override.get(face) == want:
		return
	_rim_override[face] = want
	_write_rim(face)

func reset_plate(face: int) -> void:
	if not _rim_override.has(face) and is_zero_approx(float(_lift.get(face, 0.0))):
		return
	_rim_override.erase(face)
	_write_rim(face)
	set_plate_lift(face, 0.0)

## So dunkel wird die Einlage einer zurücktretenden Platte, so schwach ihr Saum.
const PLATE_VEIL := 0.6
const RIM_VEIL := 0.7
var _veil: StandardMaterial3D
var _veiled := {}
var _veil_share := 0.0

## Läßt diese Seiten zurücktreten (share 0..1), die Ziffern bleiben hell; leer = keine.
func set_plate_veil(shown_faces: Array, share: float) -> void:
	var want := {}
	if share > 0.0:
		for face: int in shown_faces:
			want[face] = true
	if want == _veiled and is_equal_approx(share, _veil_share):
		return
	if _veil == null:
		_veil = DieFaceDisplay.veil()
	_veil.albedo_color.a = PLATE_VEIL * share
	_veil_share = share
	_veiled = want
	for face: int in _quads:
		var quad := _quads[face] as MeshInstance3D
		if quad != null:
			quad.material_overlay = _veil if want.has(face) else null
		_write_rim(face)

func plate_veiled(face: int) -> bool:
	return _veiled.has(face)

func plate_rim(face: int) -> Color:
	var material: StandardMaterial3D = _rims.get(face)
	return material.emission if material != null else Color.BLACK

## Ein kurzer Schlag nach unten und zurück.
func strike(face: int) -> void:
	var old: Tween = _strike_tweens.get(face)
	if old != null and old.is_valid():
		old.kill()
	if not is_inside_tree():
		return
	var tween := create_tween()
	_strike_tweens[face] = tween
	var write := func(v: float) -> void:
		_strike[face] = v
		_apply_quad(face)
	tween.tween_method(write, 0.0, -STRIKE_DEPTH, STRIKE_TIME * 0.35)
	tween.tween_method(write, -STRIKE_DEPTH, 0.0, STRIKE_TIME * 0.65)

## Eine neue Essenz läuft nach delay Reihe für Reihe durch die Kantenrahmen; Endzustand ist voll.
func pour(delay := 0.0) -> void:
	if _pour_tween != null and _pour_tween.is_valid():
		_pour_tween.kill()
	if not is_inside_tree():
		_set_pour(1.0)
		return
	_set_pour(0.0)
	_pour_tween = create_tween()
	_pour_tween.tween_interval(delay)
	_pour_tween.tween_method(_set_pour, 0.0, 1.0, POUR_TIME)

func pouring() -> bool:
	return _pour < 1.0

func _set_pour(share_value: float) -> void:
	_pour = share_value
	for face in _rims:
		_write_rim(face)

func _write_rim(face: int) -> void:
	var material: StandardMaterial3D = _rims.get(face)
	if material == null:
		return
	var over: Variant = _rim_override.get(face)
	if over != null:
		material.emission = over[0]
		material.emission_energy_multiplier = float(over[1])
		return
	material.emission = DieFaceDisplay.intense(faces.edge_base)
	material.emission_energy_multiplier = (LATCH_ENERGY if _share >= 0.9 else RIM_ENERGY) \
		* (1.0 - RIM_VEIL * _veil_share if _veiled.has(face) else 1.0)
	if _pour < 1.0:
		var wet := clampf(_pour * 6.0 - float(DieNet.LINE.find(face)), 0.0, 1.0)
		material.emission = DieFaceDisplay.EDGE_NEON.lerp(material.emission, wet)
		material.emission_energy_multiplier *= lerpf(POUR_DRY, 1.0, wet)

# --- Geometrie ------------------------------------------------------------------------------

## Die Mitte der Zelle einer Seite, lokal, auf der Plattenoberfläche (Kreuz bzw. Spalte).
func cell_center(face: int) -> Vector3:
	var top := _rest_y + (DieBuilder.HALF_EXTENT + DieBuilder.FACE_MARGIN) * die_scale
	var flat := _cross_cell(face).lerp(_line_cell(face), _line)
	return Vector3(flat.x, top, flat.z)

func edge_length() -> float:
	return DieBuilder.HALF_EXTENT * 2.0 * die_scale

## Die Zelle einer Seite im Kreuz (y = 0).
func _cross_cell(face: int) -> Vector3:
	var at := DieNet.cell_of(face)
	return Vector3(float(at.x - DieNet.CENTER.x), 0.0, float(at.y - DieNet.CENTER.y)) * edge_length()

## Die Zelle einer Seite in der Spalte, die sechs Seiten mittig um den Ursprung (y = 0).
func _line_cell(face: int) -> Vector3:
	var row := DieNet.LINE.find(face)
	return Vector3(0.0, 0.0, (float(row) - (DieNet.LINE.size() - 1) * 0.5) * edge_length() * LINE_PITCH)

## Der Sitz der Kugel: im Kreuz die freie Ecke oben links, in der Spalte über Reihe 0.
func socket_offset() -> Vector3:
	var edge := edge_length()
	var cross := Vector3(float(DieNet.SOUL_CELL.x - DieNet.CENTER.x) * edge, 0.0,
		float(DieNet.SOUL_CELL.y - DieNet.CENTER.y) * edge)
	var line := Vector3(0.0, 0.0, -((DieNet.LINE.size() - 1) * 0.5 + LINE_SOCKET_CELLS) * edge * LINE_PITCH)
	var at := cross.lerp(line, _line)
	return Vector3(at.x, _bed_y + ORB_SEAT * die_scale, at.z)

func orb_position() -> Vector3:
	return _orb.position

func orb_shown() -> bool:
	return _orb.visible

## Die Transformation eines Knotens relativ zu dieser Wurzel (auch außerhalb des Baums).
func relative(node: Node3D) -> Transform3D:
	var out := Transform3D()
	var at: Node = node
	while at != null and at != self:
		out = (at as Node3D).transform * out
		at = at.get_parent()
	return out

## Die Seiten-Quads samt Lage (für Tests: Normale, Ziffern-oben).
func quad_of(face: int) -> Node3D:
	return _quads.get(face)

static func face_axis(face: int) -> String:
	for axis: String in DiceController.AXIS_FACE_INDEX:
		if int(DiceController.AXIS_FACE_INDEX[axis]) == face:
			return axis
	return ""

static func face_normal(face: int) -> Vector3:
	return DiceController.AXIS_DIRECTIONS[face_axis(face)]

## Hängt jede Seite an die Kante ihrer Eltern-Seite (Kette aus DieNet); die Mitte bleibt.
func _rig() -> void:
	var parents := DieNet.hinge_parents()
	var plate_mat := StandardMaterial3D.new()
	plate_mat.albedo_color = PLATE_COLOR
	plate_mat.roughness = 0.08
	plate_mat.metallic = 0.0
	var knuckle := StandardMaterial3D.new()
	knuckle.albedo_color = KNUCKLE_COLOR
	knuckle.roughness = 0.3
	knuckle.metallic = 0.6
	var placed := [DieNet.face_at(DieNet.CENTER)]
	while placed.size() < parents.size():
		for face: int in parents:
			var parent := int(parents[face])
			if placed.has(face) or not placed.has(parent):
				continue
			placed.append(face)
			var n := face_normal(face)
			var pn := face_normal(parent)
			var edge := n + pn
			var parent_node: Node3D = faces
			var parent_at := Vector3.ZERO
			if _hinges.has(parent):
				parent_node = _hinges[parent]
				parent_at = pn + face_normal(int(parents[parent]))
			var hinge := Node3D.new()
			hinge.name = "Hinge%d" % face
			parent_node.add_child(hinge)
			hinge.position = edge - parent_at
			_hinges[face] = hinge
			_axes[face] = n.cross(pn)
			var quad: Node3D = faces.quads[face_axis(face)]
			quad.reparent(hinge, false)
			quad.position -= edge
			var line: Vector3 = _axes[face]
			for along: float in [-0.5, 0.5]:
				var pin := MeshInstance3D.new()
				var mesh := CylinderMesh.new()
				mesh.top_radius = KNUCKLE_RADIUS
				mesh.bottom_radius = KNUCKLE_RADIUS
				mesh.height = KNUCKLE_LENGTH
				pin.mesh = mesh
				pin.basis = Basis(Quaternion(Vector3.UP, line))
				pin.position = line * along
				pin.material_override = knuckle
				hinge.add_child(pin)
				_knuckles.append(pin)
	for face in 6:
		var quad: Node3D = faces.quads[face_axis(face)]
		_quads[face] = quad
		_quad_home[face] = quad.transform
		var plate := MeshInstance3D.new()
		plate.name = "Platte"
		var box := BoxMesh.new()
		box.size = Vector3(PLATE, PLATE, THICK)
		plate.mesh = box
		plate.position = Vector3(0, 0, -(DieBuilder.FACE_MARGIN + THICK * 0.5))
		plate.material_override = plate_mat
		quad.add_child(plate)
		_plates[face] = plate
		_plate_parts.append(plate)
		var rim := StandardMaterial3D.new()
		rim.albedo_color = Color(0.02, 0.02, 0.02)
		rim.emission_enabled = true
		_rims[face] = rim
		var edge_at := PLATE * 0.5 - RIM * 0.5
		for side: float in [-edge_at, edge_at]:
			_plate_parts.append(_bar(quad, Vector3(PLATE, RIM, 0.05), Vector3(0, side, -0.02), rim))
			_plate_parts.append(_bar(quad, Vector3(RIM, PLATE - RIM * 2.0, 0.05), Vector3(side, 0, -0.02), rim))

func _bar(parent: Node3D, size: Vector3, at: Vector3, material: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	node.mesh = mesh
	node.position = at
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	return node

func _build_orb() -> void:
	_orb = MeshInstance3D.new()
	_orb.name = "Herz"
	var ball := SphereMesh.new()
	ball.radius = ORB_RADIUS * die_scale
	ball.height = ORB_RADIUS * 2.0 * die_scale
	_orb.mesh = ball
	_orb_material = StandardMaterial3D.new()
	_orb_material.albedo_color = Color(0.02, 0.02, 0.02)
	_orb_material.emission_enabled = true
	_orb_material.emission_energy_multiplier = ORB_ENERGY
	_orb.material_override = _orb_material
	_orb.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_orb)
	var cage := StandardMaterial3D.new()
	cage.albedo_color = CAGE_COLOR
	cage.metallic = 0.7
	cage.roughness = 0.3
	for tilt: Vector3 in [Vector3(90, 0, 0), Vector3(0, 0, 90)]:
		var ring := MeshInstance3D.new()
		var torus := TorusMesh.new()
		torus.inner_radius = (ORB_RADIUS + 0.04) * die_scale
		torus.outer_radius = (ORB_RADIUS + 0.09) * die_scale
		ring.mesh = torus
		ring.rotation_degrees = tilt
		ring.material_override = cage
		_orb.add_child(ring)

## Je Seite die Vierteldrehung um ihre Normale, mit der ihre Ziffer im offenen Kreuz
## Netz-oben (-z) zeigt - wie die Ziffer im 2D-Netz.
func _measure_turns() -> void:
	_turns.clear()
	set_open(1.0)
	for face in 6:
		var up := relative(_quads[face]).basis.y.normalized()
		up.y = 0.0
		_turns[face] = snappedf(up.signed_angle_to(Vector3(0, 0, -1), Vector3.UP), PI * 0.5)
	set_open(0.0)
