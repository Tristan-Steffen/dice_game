class_name JukeboxLight
extends Node3D
## Das LICHT der Kathedrale: Rosettenfenster, Lichtschacht auf die laufende Platte, Blasenröhren
## und die gemeinsamen Licht-Werte aller Jukebox-Materialien. Die Musik bewegt es (`set_levels`),
## beim Plattenwechsel tritt es zurück (`set_dimmed`).

const LAMP_SHADER := preload("res://assets/shaders/jukebox_body.gdshader")
const ROSE_SHADER := preload("res://assets/shaders/jukebox_rose.gdshader")
const SHAFT_SHADER := preload("res://assets/shaders/jukebox_shaft.gdshader")
const TUBE_SHADER := preload("res://assets/shaders/jukebox_tube.gdshader")

## Maße aus tools/blender_jukebox_kathedrale3.py (Apsis, Bogen auf dem Zylinder um die Eckmitte).
const APSE := 8.82
const CORNER := Vector3(-17.0, 0.0, -17.0)
const FRONT_R := 17.0
const LEG := 12.2
const RISE := 6.5
const ARCH_POINTS := 17
## Rosette: Höhe der Mitte und Radius auf der gebogenen Wand (die Leisten laufen dahinter durch).
const ROSE_HEIGHT := 14.4
const ROSE_RADIUS := 3.6
const ROSE_LIFT := 0.32
const ROSE_SPIN := 0.05
## Der Schacht endet knapp über der laufenden Platte.
const PLATTER := Vector2(2.35, 6.25)
const SHAFT_LEVEL := 1.15
const TUBE_RADIUS := 0.34
const TUBE_TOP := 11.55
## Beim Wechsel bleibt so viel Bühnenlicht; Annäherung je Sekunde.
const DIM := 0.3
const DIM_RATE := 2.6
const RISE_RATE := 4.5
const STAGE_EPSILON := 0.002

static var _shared := {}
static var _materials: Array[WeakRef] = []

var _rose: ShaderMaterial
var _shaft: MeshInstance3D
var _shaft_material: ShaderMaterial
var _tubes: Array[MeshInstance3D] = []
var _levels := Vector3.ZERO
var _light := 1.0
var _light_goal := 1.0
var _turning := false
var _spin := 0.0
var _written := Vector4(-1, -1, -1, -1)

## Jedes Material der Jukebox liest dieselben Licht-Werte, auch ein später gebautes.
static func share(m: ShaderMaterial) -> ShaderMaterial:
	for key: StringName in _shared:
		m.set_shader_parameter(key, _shared[key])
	_materials.append(weakref(m))
	return m

static func _put(key: StringName, value: Variant) -> void:
	_shared[key] = value
	var alive: Array[WeakRef] = []
	for ref in _materials:
		var m := ref.get_ref() as ShaderMaterial
		if m != null:
			m.set_shader_parameter(key, value)
			alive.append(ref)
	_materials = alive

func _ready() -> void:
	var points := PackedVector3Array()
	for p in arch_points():
		points.append(to_global(p))
	_put(&"ring_at", to_global(JukeboxView.RING_AT))
	_put(&"arch", points)
	_put(&"rose_height", ROSE_HEIGHT)
	_put(&"rose_radius", ROSE_RADIUS)
	_put(&"stage", Vector4(1, 0, 0, 0))
	_put(&"song_tint", JukeboxView.song_color(0))
	_build_rose()
	_build_shaft()
	_build_tubes()
	_write()

static func half_window() -> float:
	return FRONT_R * asin(sqrt(APSE * APSE - 0.25) / FRONT_R)

static func band() -> float:
	return FRONT_R * PI * 0.25 - half_window()

## Punkt der Front: x quer (flach), y Höhe, out vor der Front.
static func front_point(x: float, y: float, out: float) -> Vector3:
	var turn := PI * 0.25 - x / FRONT_R
	return CORNER + Vector3(sin(turn), 0.0, cos(turn)) * (FRONT_R - out) + Vector3.UP * y

## Das Bogenlicht als Linienzug (Licht für die Shader).
static func arch_points() -> PackedVector3Array:
	var out := PackedVector3Array()
	var half := half_window() + band() - 0.5
	var high := RISE + band() - 0.5
	out.append(front_point(half, 6.0, 0.25))
	for i in ARCH_POINTS - 2:
		# Am Scheitel dicht, denn der Spitzbogen steigt dort am schnellsten.
		var t := float(i) / (ARCH_POINTS - 3) * 2.0 - 1.0
		var c := -signf(t) * pow(absf(t), 1.4)
		out.append(front_point(c * half, LEG + high * pow(1.0 - absf(c), 0.62), 0.25))
	out.append(front_point(-half, 6.0, 0.25))
	return out

## Punkt auf der Apsis-Wand: quer in Bogenlänge, Höhe, lift davor.
static func wall_point(across: float, height: float, lift: float) -> Vector3:
	var turn := across / APSE
	return JukeboxView.RING_AT + (-JukeboxView.OUT * cos(turn) + JukeboxView.ROW * sin(turn)) * (APSE - lift) \
		+ Vector3.UP * height

func _build_rose() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := 6
	var steps := 72
	for i in steps:
		for j in rings:
			for c in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j], [i + 1, j + 1], [i, j + 1]]:
				var a: float = TAU * c[0] / steps
				var uv := Vector2(cos(a), sin(a)) * (float(c[1]) / rings)
				st.set_uv(uv)
				st.add_vertex(wall_point(uv.x * ROSE_RADIUS, ROSE_HEIGHT + uv.y * ROSE_RADIUS, ROSE_LIFT))
	_rose = share(_shader(ROSE_SHADER))
	_add("Rosette", st.commit(), _rose)
	var rim := PackedVector3Array()
	for i in steps + 1:
		var a := TAU * i / steps
		rim.append(wall_point(cos(a) * ROSE_RADIUS, ROSE_HEIGHT + sin(a) * ROSE_RADIUS, ROSE_LIFT + 0.03))
	_add("RosettenFassung", tube_mesh(rim, 0.17), JukeboxView.material_for("Tisch_Gold"))

func _build_shaft() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var steps := 48
	var spans := 6
	for i in steps:
		for j in spans:
			for c in [[i, j], [i + 1, j], [i + 1, j + 1], [i, j], [i + 1, j + 1], [i, j + 1]]:
				var u := float(c[0]) / steps
				var v := float(c[1]) / spans
				var a := TAU * u
				var high := wall_point(cos(a) * ROSE_RADIUS * 0.9, ROSE_HEIGHT + sin(a) * ROSE_RADIUS * 0.9, ROSE_LIFT + 0.05)
				var low := JukeboxView.RING_AT + (JukeboxView.ROW * cos(a) - JukeboxView.OUT * sin(a)) * PLATTER.x \
					+ Vector3.UP * PLATTER.y
				st.set_uv(Vector2(u, v))
				st.set_smooth_group(0)
				st.add_vertex(high.lerp(low, v))
	st.generate_normals()
	_shaft_material = _shader(SHAFT_SHADER)
	_shaft = _add("Lichtschacht", st.commit(), _shaft_material)

## Die sechs Röhren stehen auf den Säulenfüßen, drei je Wange.
func _build_tubes() -> void:
	var foot := JukeboxView.PLINTH_TOP + JukeboxView.PLINTH_CAP
	var tall := TUBE_TOP - foot
	var mesh := CylinderMesh.new()
	mesh.top_radius = TUBE_RADIUS
	mesh.bottom_radius = TUBE_RADIUS
	mesh.height = tall
	mesh.radial_segments = 32
	for side: float in [-1.0, 1.0]:
		for j in 3:
			var x := side * (half_window() + 0.9 + (band() - 1.8) * j * 0.5)
			var m := share(_shader(TUBE_SHADER))
			m.set_shader_parameter("radius", TUBE_RADIUS)
			m.set_shader_parameter("height", tall)
			m.set_shader_parameter("seed", float(j) + (3.0 if side > 0.0 else 0.0))
			var tube := _add("Blasenroehre%d" % _tubes.size(), mesh, m)
			tube.position = front_point(x, foot + tall * 0.5, 0.55)
			_tubes.append(tube)

static func _shader(shader: Shader) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = shader
	return m

func _add(part: String, mesh: Mesh, material: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = part
	mi.mesh = mesh
	mi.material_override = material
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi

## Ein runder Stab entlang eines Linienzugs.
static func tube_mesh(points: PackedVector3Array, radius: float, sides := 10) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var loops: Array[PackedVector3Array] = []
	var axis := Vector3.ZERO
	for i in range(1, points.size() - 1):
		axis += (points[i] - points[i - 1]).cross(points[i + 1] - points[i])
	axis = axis.normalized() if axis.length() > 0.0001 else Vector3.UP
	for i in points.size():
		var along := (points[mini(i + 1, points.size() - 1)] - points[maxi(i - 1, 0)]).normalized()
		var side := along.cross(axis).normalized()
		var up := side.cross(along)
		var loop := PackedVector3Array()
		for k in sides:
			var a := TAU * k / sides
			loop.append(side * cos(a) + up * sin(a))
		loops.append(loop)
	for i in points.size() - 1:
		for k in sides:
			var n := (k + 1) % sides
			for c in [[i, k], [i + 1, k], [i + 1, n], [i, k], [i + 1, n], [i, n]]:
				var dir: Vector3 = loops[c[0]][c[1]]
				st.set_normal(dir)
				st.add_vertex(points[c[0]] + dir * radius)
	return st.commit()

## Baß, Mitten, Höhen der Musik (0..1 je Band).
func set_levels(levels: Vector3) -> void:
	_levels = levels.clamp(Vector3.ZERO, Vector3.ONE)

## Der Song auf dem Teller färbt Rosettenherz und Schacht; -1 = kein Schacht.
func set_song(slot: int) -> void:
	_shaft.visible = slot >= 0
	if slot >= 0 and _shared.get(&"song_tint") != JukeboxView.song_color(slot):
		_put(&"song_tint", JukeboxView.song_color(slot))
		_shaft_material.set_shader_parameter("song_tint", JukeboxView.song_color(slot))

## Tritt das Licht für den Plattenwechsel zurück?
func set_dimmed(on: bool) -> void:
	_light_goal = DIM if on else 1.0

func set_turning(on: bool) -> void:
	_turning = on

func stage_light() -> float:
	return _light

func settle() -> void:
	_light = _light_goal
	_write()

func _process(delta: float) -> void:
	var rate := RISE_RATE if _light_goal > _light else DIM_RATE
	_light = lerpf(_light, _light_goal, 1.0 - exp(-rate * delta))
	if absf(_light - _light_goal) < STAGE_EPSILON:
		_light = _light_goal
	if _turning:
		_spin = fmod(_spin + ROSE_SPIN * delta, TAU)
		_rose.set_shader_parameter("spin", _spin)
		_shaft_material.set_shader_parameter("spin", _spin)
	_write()

func _write() -> void:
	var now := Vector4(_light, _levels.x, _levels.y, _levels.z)
	if (now - _written).length() < STAGE_EPSILON:
		return
	_written = now
	_put(&"stage", now)
	var open := clampf((_light - DIM) / (1.0 - DIM), 0.0, 1.0)
	_shaft_material.set_shader_parameter("level", SHAFT_LEVEL * open * (0.8 + 0.5 * _levels.x))
