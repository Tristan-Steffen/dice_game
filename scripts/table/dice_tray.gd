class_name DicePit
extends Node3D
## Baut die Würfelgrube prozedural: unsichtbarer Kollisionsboden und Wände aus kurzen
## Segmenten auf der Innenkante des eckigen Metall-Schachts (set_shaft); über jedem Segment
## ein ENERGIEFELD, unsichtbar, bis ein Würfel es trifft.
## PitClickZone (Kamera-Zoom, Layer 8) bleibt ein Szenenknoten in dice_tray.tscn.

## Weltposition der Grubenmitte (y ohne Bedeutung) - auch Wurfziel.
const PIT_CENTER := Vector3(0.0, 0.0, 0.0)

## Der Grubenboden (das Kraftfeld) liegt knapp unter der Tischfläche, bündig im Rahmen der Grube.
const FLOOR_DROP := 0.2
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
## Das Glas reicht bis an den Rand der Mulde: keine Kehle darüber.
const COVE := Vector2.ZERO
## Die SPIELFLÄCHE: das Oval, auf das Wurf, Wirbel und Reihen zielen.
const PLAY_HALF_X := OPEN_HALF_X - COVE.x
const PLAY_HALF_Z := OPEN_HALF_Z - COVE.y
## Länge eines Wandsegments: nur das getroffene Stück blitzt.
const WALL_SEGMENT := 2.4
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
var _material: PhysicsMaterial
## Gebaute Wand- und Feldknoten; set_shaft ersetzt sie.
var _shaft_nodes: Array[Node] = []

func _ready() -> void:
	_material = PhysicsMaterial.new()
	_material.bounce = BOUNCE
	_material.friction = FRICTION
	set_shaft(PIT_CENTER, Vector2(PIT_HALF_X, PIT_HALF_Z))

## Stellt Boden und Wände auf den Schacht (lokale Mitte, halbe Innenmaße X/Z); idempotent.
## blocks (lokal, nur X/Z zählt) sind Teile auf dem Rahmen, an denen Würfel abprallen statt hineinzurollen.
func set_shaft(center: Vector3, half: Vector2, blocks: Array[AABB] = []) -> void:
	for node in _shaft_nodes:
		if is_instance_valid(node):
			remove_child(node)
			node.queue_free()
	_shaft_nodes.clear()
	for tween in _field_tweens:
		if tween != null and tween.is_valid():
			tween.kill()
	field_materials.clear()
	_field_tweens.clear()

	var floor_size := Vector3(half.x * 2.0 + WALL_THICKNESS * 2.0, FLOOR_SIZE.y, half.y * 2.0 + WALL_THICKNESS * 2.0)
	_shaft_nodes.append(_add_box("Floor", Vector3(center.x, FLOOR_Y, center.z), Basis.IDENTITY,
		floor_size, _material, "pit_floor"))

	for k in blocks.size():
		var block: AABB = blocks[k]
		var mid := block.get_center()
		_shaft_nodes.append(_add_box("Block%d" % k, Vector3(mid.x, WALL_CENTER_Y, mid.z), Basis.IDENTITY,
			Vector3(block.size.x, WALL_HEIGHT, block.size.z), _material, "pit_wall"))

	var field_bottom := FLOOR_Y + FLOOR_SIZE.y / 2.0
	var segments := _wall_segments(center, half)
	for i in segments.size():
		var a: Vector3 = segments[i][0]
		var b: Vector3 = segments[i][1]
		var x_axis := (b - a).normalized()
		var z_axis := x_axis.cross(Vector3.UP).normalized()  # zeigt nach außen
		var segment_basis := Basis(x_axis, Vector3.UP, z_axis)
		var length := a.distance_to(b)
		# Die Innenseite der Box liegt auf der Schachtkante; über die Ecken reicht sie um eine Dicke hinaus.
		_shaft_nodes.append(_add_box("Wall%d" % i, (a + b) * 0.5 + z_axis * WALL_THICKNESS * 0.5,
			segment_basis, Vector3(length + WALL_THICKNESS * 2.0 + WALL_OVERLAP, WALL_HEIGHT, WALL_THICKNESS),
			_material, "pit_wall"))

		var field_material := ShaderMaterial.new()
		field_material.shader = FIELD_SHADER
		field_material.set_shader_parameter("bottom_y", field_bottom)
		field_material.set_shader_parameter("top_y", field_bottom + FIELD_VISIBLE_HEIGHT)
		field_materials.append(field_material)
		_field_tweens.append(null)

		var panel_mesh := BoxMesh.new()
		panel_mesh.size = Vector3(length, WALL_HEIGHT, FIELD_THICKNESS)
		panel_mesh.material = field_material
		var panel := MeshInstance3D.new()
		panel.name = "Field%d" % i
		panel.mesh = panel_mesh
		panel.transform = Transform3D(segment_basis, (a + b) * 0.5 - z_axis * FIELD_THICKNESS * 0.5)
		add_child(panel)
		_shaft_nodes.append(panel)

## Halbe Breite (Welt-Z) der Spielfläche auf der Höhe x (Welt-X ab PIT_CENTER); 0 außerhalb.
static func play_half_width(x: float) -> float:
	var u := absf(x) / PLAY_HALF_X
	if u >= 1.0:
		return 0.0
	return PLAY_HALF_Z * pow(1.0 - pow(u, OPEN_POWER), 1.0 / OPEN_POWER)

## Segmente [a, b] reihum entlang der Rechteck-Innenkante auf Wandhöhe (gegen den Uhrzeigersinn
## von oben, damit die Normale a→b × UP nach außen zeigt).
static func _wall_segments(center: Vector3, half: Vector2) -> Array:
	var c := Vector3(center.x, WALL_CENTER_Y, center.z)
	var corners: Array[Vector3] = [
		c + Vector3(-half.x, 0.0, -half.y), c + Vector3(-half.x, 0.0, half.y),
		c + Vector3(half.x, 0.0, half.y), c + Vector3(half.x, 0.0, -half.y)]
	var segments: Array = []
	for k in 4:
		var from: Vector3 = corners[k]
		var to: Vector3 = corners[(k + 1) % 4]
		var n := maxi(1, ceili(from.distance_to(to) / WALL_SEGMENT))
		for j in n:
			segments.append([from.lerp(to, float(j) / n), from.lerp(to, float(j + 1) / n)])
	return segments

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
func _add_box(node_name: String, box_position: Vector3, box_basis: Basis, size: Vector3, material: PhysicsMaterial, group: String) -> StaticBody3D:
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
	return body
