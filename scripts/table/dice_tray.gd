class_name DicePit
extends Node3D
## Baut die Würfelgrube prozedural: unsichtbarer Kollisionsboden und ein
## ovaler Rand aus kurzen Wandsegmenten; über
## jedem Segment ein durchscheinendes ENERGIEFELD - die Kollisionswand IST
## das Feld. In Ruhe fast unsichtbar, blitzt beim Würfel-Aufprall auf.
## PitClickZone (Kamera-Zoom, Layer 8) bleibt ein Szenenknoten in dice_tray.tscn.

## Weltposition der Grubenmitte (y ohne Bedeutung) - auch Wurfziel.
const PIT_CENTER := Vector3(0.0, 0.0, 0.0)

## Der Grubenboden liegt eine halbe Würfelkante UNTER der Tischfläche (Sockel).
const FLOOR_DROP := 0.85
const FLOOR_TOP := -FLOOR_DROP
const FLOOR_SIZE := Vector3(17, 2, 31)
const FLOOR_Y := -1.0 - FLOOR_DROP

## PIT_HALF_X = halbe Höhe auf dem Bildschirm (Welt-X), PIT_HALF_Z = halbe
## Breite (Welt-Z, deutlich breiter als hoch).
const PIT_HALF_X := 7.6
const PIT_HALF_Z := 14.28
## Im Schacht liegt ringsum gleich breit ein Graphit-Rahmen auf Tischhöhe; oben trägt er die Zählplatte, unten die Tasten.
const RAIL := 1.7
## Die MULDE im Rahmen ist ein Oval (Superellipse mit OPEN_POWER) um PIT_CENTER.
const OPEN_HALF_X := PIT_HALF_X - RAIL
const OPEN_HALF_Z := PIT_HALF_Z - RAIL
const OPEN_POWER := 3.0
## So breit liegt die Filzkehle über dem Glas (x Bild-oben/-unten, y Bild-links/-rechts).
const COVE := Vector2(0.17, 0.36)
## Die SPIELFLÄCHE: das Glas innerhalb der Kehle; auf ihrem Oval stehen die Wände.
const PLAY_HALF_X := OPEN_HALF_X - COVE.x
const PLAY_HALF_Z := OPEN_HALF_Z - COVE.y
const WALL_STEPS := 40
const WALL_HEIGHT := 16.0 + FLOOR_DROP  # Oberkante 16 - unter den Wurf-Startpositionen (Y ~17.1)
const WALL_THICKNESS := 1.0
const WALL_CENTER_Y := 8.0 - FLOOR_DROP * 0.5  # Unterkante bündig mit der Bodenoberseite
const WALL_OVERLAP := 0.05  # keine Lücken zwischen Segmenten

const BOUNCE := 0.25
const FRICTION := 0.4

## Sichtbares Feld: dünnes Paneel je Wandsegment. So hoch wie die Wand, aber
## der Shader blendet oberhalb FIELD_VISIBLE_HEIGHT aus - das Feld wirkt
## niedrig, die Wand fängt trotzdem jeden hohen Abpraller.
const FIELD_THICKNESS := 0.12
const FIELD_VISIBLE_HEIGHT := WALL_HEIGHT / 3.0
const FIELD_SHADER := preload("res://assets/shaders/force_field.gdshader")
const FIELD_FLASH_DECAY := 0.5

## Der LOCKRUF: Atemtempo des Schilds im Grubenboden (rad/s).
const BECKON_RATE := 2.4

## Je Segment ein EIGENES Material, damit nur das getroffene aufblitzt.
var field_materials: Array[ShaderMaterial] = []
var _field_tweens: Array[Tween] = []

func _ready() -> void:
	var material := PhysicsMaterial.new()
	material.bounce = BOUNCE
	material.friction = FRICTION

	var field_bottom := FLOOR_Y + FLOOR_SIZE.y / 2.0

	_add_box("Floor", Vector3(PIT_CENTER.x, FLOOR_Y, PIT_CENTER.z), Basis.IDENTITY, FLOOR_SIZE, material, "pit_floor")

	# Je zwei aufeinanderfolgende Perimeter-Punkte spannen ein Wandsegment +
	# Feld-Paneel auf (gerade Kanten = lange Boxen, Ecken = kurze).
	var points := _wall_points()
	var field_points := points
	field_materials.resize(points.size())
	_field_tweens.resize(points.size())
	for i in points.size():
		var point: Vector3 = points[i]
		var next_point: Vector3 = points[(i + 1) % points.size()]
		var mid := (point + next_point) * 0.5
		var x_axis := (next_point - point).normalized()  # tangential = Wandlänge
		var y_axis := Vector3.UP
		var z_axis := x_axis.cross(y_axis).normalized()  # radial = Wanddicke
		var segment_length := point.distance_to(next_point) + WALL_OVERLAP
		var segment_basis := Basis(x_axis, y_axis, z_axis)
		_add_box("Wall%d" % i, mid, segment_basis, Vector3(segment_length, WALL_HEIGHT, WALL_THICKNESS), material, "pit_wall")

		var field_material := ShaderMaterial.new()
		field_material.shader = FIELD_SHADER
		field_material.set_shader_parameter("bottom_y", field_bottom)
		field_material.set_shader_parameter("top_y", field_bottom + FIELD_VISIBLE_HEIGHT)
		field_materials[i] = field_material

		var a: Vector3 = field_points[i]
		var b: Vector3 = field_points[(i + 1) % field_points.size()]
		if a.distance_to(b) < 0.01:
			continue
		var fx := (b - a).normalized()
		var field_basis := Basis(fx, Vector3.UP, fx.cross(Vector3.UP).normalized())
		var panel_mesh := BoxMesh.new()
		panel_mesh.size = Vector3(a.distance_to(b) + FIELD_THICKNESS, WALL_HEIGHT, FIELD_THICKNESS)
		panel_mesh.material = field_material
		var panel := MeshInstance3D.new()
		panel.name = "Field%d" % i
		panel.mesh = panel_mesh
		panel.transform = Transform3D(field_basis, (a + b) * 0.5)
		add_child(panel)

## Halbe Breite (Welt-Z) der Spielfläche auf der Höhe x (Welt-X ab PIT_CENTER); 0 außerhalb.
static func play_half_width(x: float) -> float:
	var u := absf(x) / PLAY_HALF_X
	if u >= 1.0:
		return 0.0
	return PLAY_HALF_Z * pow(1.0 - pow(u, OPEN_POWER), 1.0 / OPEN_POWER)

## Punktkette entlang des Ovals der Spielfläche auf Wandhöhe.
func _wall_points() -> Array:
	var pts: Array = []
	for k in WALL_STEPS:
		var a := TAU * float(k) / float(WALL_STEPS)
		var dir := Vector2(cos(a), sin(a))
		var r := pow(pow(absf(dir.x) / PLAY_HALF_X, OPEN_POWER) + pow(absf(dir.y) / PLAY_HALF_Z, OPEN_POWER),
			-1.0 / OPEN_POWER)
		pts.append(Vector3(PIT_CENTER.x + dir.x * r, WALL_CENTER_Y, PIT_CENTER.z + dir.y * r))
	return pts

## Blitzt das Feldsegment der getroffenen Wand ("Wall<i>") auf.
func flash_wall(wall_body: Node, strength: float) -> void:
	var suffix := String(wall_body.name).trim_prefix("Wall")
	if suffix.is_valid_int():
		flash_segment(int(suffix), strength)

## Setzt impact auf strength und klingt über FIELD_FLASH_DECAY auf 0 ab;
## ein laufendes Abklingen wird ersetzt (erneuter Treffer wird sofort hell).
func flash_segment(index: int, strength: float) -> void:
	if index < 0 or index >= field_materials.size():
		return
	if _field_tweens[index] != null and _field_tweens[index].is_valid():
		_field_tweens[index].kill()
	var material := field_materials[index]
	var peak := clampf(strength, 0.0, 1.0)
	material.set_shader_parameter("impact", peak)
	var tween := create_tween()
	tween.tween_method(func(v: float) -> void: material.set_shader_parameter("impact", v),
		peak, 0.0, FIELD_FLASH_DECAY)
	_field_tweens[index] = tween

## group unterscheidet Boden- und Wandkontakte für den Würfel-Sound.
func _add_box(node_name: String, box_position: Vector3, box_basis: Basis, size: Vector3, material: PhysicsMaterial, group: String) -> void:
	var body := StaticBody3D.new()
	body.name = node_name
	body.collision_mask = 0
	body.add_to_group(group)
	body.physics_material_override = material
	body.transform = Transform3D(box_basis, box_position)
	add_child(body)

	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collision.shape = shape
	body.add_child(collision)
