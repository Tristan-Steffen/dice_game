class_name PotBlobBody
extends Node3D
## Das LICHT des Topfs nach dem Boss-Sieg (docs/plan_topf_beute.md): die verschmolzenen Gems als
## EINE weich pulsende Kugel über der Grube, weiß mit Funken in den Farben der Gems im Haufen. Sie
## wirft ihre Gewinne einzeln aus und schrumpft dabei auf den Restwert (eject) oder zerfällt an
## einem Punkt (burst). seat schreibt das Ziel, die Fahrt folgt; settle_hard springt ans Ende.

const MODE_OFF := "off"
const MODE_GLOW := "glow"
const MODE_EJECT := "eject"
const MODE_BURST := "burst"

## Radius nach Wert: wächst mit der Wurzel, gedeckelt.
const RADIUS_MIN := 0.7
const RADIUS_GAIN := 0.09
const RADIUS_MAX := 1.8
const HALO := 1.9
const LIGHT_RADIUS := 0.45
const APPEAR_TIME := 0.35
const PULSE_RATE := 2.6
const PULSE_DEPTH := 0.07
const EJECT_TIME := 0.55
const EJECT_HUMP := 1.2
const BURST_TIME := 0.55
const MAX_SPARKS := 24
const SPARK_COLORS: Array[int] = [Pot.COLOR_WHITE, Pot.COLOR_SAPPHIRE, Pot.COLOR_GOLD, Pot.COLOR_PINK, Pot.COLOR_PRISM]
const SPARK_WEIGHT := {Pot.COLOR_SAPPHIRE: 1.0, Pot.COLOR_GOLD: 1.0, Pot.COLOR_PINK: 1.5, Pot.COLOR_PRISM: 4.0}
const SPARK_SIZE := 0.2
## Kern und Hof: der Kern blüht, der Hof bleibt ein Schimmer.
const CORE_ENERGY := 1.15
const HALO_ENERGY := 0.3

const WHITE := Color(1.0, 1.0, 1.0)

const CORE_SHADER := """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_back, shadows_disabled;
uniform vec4 tint : source_color = vec4(1.0);
uniform float energy = 1.0;
uniform float edge = 1.5;
void fragment() {
	float facing = clamp(dot(normalize(NORMAL), vec3(0.0, 0.0, 1.0)), 0.0, 1.0);
	float core = pow(facing, edge);
	ALBEDO = tint.rgb * energy * (0.2 + core);
	ALPHA = clamp(core * 1.2, 0.0, 1.0) * tint.a;
}
"""

static var _core_shader_res: Shader

var _state: Dictionary = {"mode": MODE_OFF}
var _clock := 0.0
## Beginn der laufenden Fahrt; die Fahrt endet nach der Dauer ihrer Art.
var _since := 0.0
var _from_mode := MODE_OFF
var _core: MeshInstance3D
var _halo: MeshInstance3D
var _core_material: ShaderMaterial
var _halo_material: ShaderMaterial
## Stufe -> Schwarm ihrer Funken.
var _sparks: Dictionary = {}
var _lights: Array[MeshInstance3D] = []
var _light_material: ShaderMaterial
var _spark_counts: Dictionary = {}

func _ready() -> void:
	if _core == null:
		setup()

func setup() -> void:
	for child in get_children():
		child.free()
	_lights.clear()
	_core_material = _material(WHITE, CORE_ENERGY, 1.4)
	_halo_material = _material(Color(0.9, 0.92, 1.0, 0.8), HALO_ENERGY, 3.2)
	_light_material = _material(WHITE, 1.6, 1.4)
	_core = _sphere("Kern", 1.0, _core_material)
	_halo = _sphere("Hof", 1.0, _halo_material)
	_sparks.clear()
	var dot := SphereMesh.new()
	dot.radius = SPARK_SIZE
	dot.height = SPARK_SIZE * 2.0
	dot.radial_segments = 8
	dot.rings = 4
	for color in SPARK_COLORS:
		var multi := MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.mesh = dot
		multi.instance_count = MAX_SPARKS
		multi.visible_instance_count = 0
		var node := MultiMeshInstance3D.new()
		node.name = "Funken_%d" % color
		node.multimesh = multi
		node.material_override = StationParts.lit(spark_tint(color))
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# Die Funken kreisen weit um den Kern: feste Hülle, sonst verwirft sie das Culling.
		node.custom_aabb = AABB(-Vector3.ONE * 12.0, Vector3.ONE * 24.0)
		add_child(node)
		_sparks[color] = node
	_write()

static func _core_shader() -> Shader:
	if _core_shader_res == null:
		_core_shader_res = Shader.new()
		_core_shader_res.code = CORE_SHADER
	return _core_shader_res

func _material(tint: Color, energy: float, edge: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = _core_shader()
	m.set_shader_parameter("tint", tint)
	m.set_shader_parameter("energy", energy)
	m.set_shader_parameter("edge", edge)
	return m

func _sphere(part: String, radius: float, material: Material) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 24
	mesh.rings = 12
	var node := MeshInstance3D.new()
	node.name = part
	node.mesh = mesh
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node

# --- Zustand (rein) --------------------------------------------------------------------------------

## Radius der Kugel für diesen Wert.
static func radius_for(value: int) -> float:
	return clampf(RADIUS_MIN + RADIUS_GAIN * sqrt(float(maxi(value, 0))), RADIUS_MIN, RADIUS_MAX)

## Funken je Farbe (Pot.COLOR_…) aus den Gems (Stückelung → Zahl): weiße fest, die übrigen nach
## Stückzahl mit der Wurzel, seltene Farben schwerer, je Farbe gedeckelt.
static func spark_counts(gems: Dictionary) -> Dictionary:
	var pieces := {}
	for color in SPARK_COLORS:
		pieces[color] = 0
	for d: int in Pot.DENOMS:
		var c := int(Pot.COLOR_OF[d])
		pieces[c] = int(pieces[c]) + int(gems.get(d, 0))
	var out := {}
	for color in SPARK_COLORS:
		var n := int(pieces[color])
		if color == Pot.COLOR_WHITE:
			out[color] = 6 if n > 0 else 0
		else:
			out[color] = mini(ceili(sqrt(float(n)) * float(SPARK_WEIGHT[color])), MAX_SPARKS / 3)
	return out

## Die Farbe eines Funkens: die Farbe des Gems, auf volle Helligkeit gebracht.
static func spark_tint(color: int) -> Color:
	var c := PotReadoutView.color_tint(color)
	var top := maxf(c.r, maxf(c.g, c.b))
	return Color(c.r / top, c.g / top, c.b / top) if top > 0.0 else c

## Wie lange die Fahrt in diese Art dauert.
static func duration_of(mode: String) -> float:
	match mode:
		MODE_GLOW:
			return APPEAR_TIME
		MODE_EJECT:
			return EJECT_TIME
		MODE_BURST:
			return BURST_TIME
	return 0.0

# --- Schreiber -------------------------------------------------------------------------------------

## Der EINE Schreiber. state: {mode, value, gems (Stückelung → Zahl), at: Vector3 (Welt, burst; sonst
## die Mitte)}; eject dazu {full (Wert vor dem ersten Auswurf), from_value, target: Vector3 (Welt), tint,
## serial}: je neuem Auswurf fliegt ein Licht von der Kugel ans Ziel, sie schrumpft von from_value auf value. Gleicher Zustand fährt nichts.
func seat(state: Dictionary, hard := false) -> void:
	var next := state.duplicate(true)
	if not next.has("mode"):
		next["mode"] = MODE_OFF
	if next == _state and not hard:
		return
	var mode_changed := String(next["mode"]) != String(_state.get("mode", MODE_OFF))
	if mode_changed or String(next["mode"]) == MODE_EJECT:
		_from_mode = String(_state.get("mode", MODE_OFF))
		_since = _clock
	_state = next
	_spark_counts = spark_counts(_state.get("gems", {}))
	_build_lights()
	_light_material.set_shader_parameter("tint", _state.get("tint", WHITE))
	if hard:
		settle_hard()
		return
	set_process(true)
	_write()

## Der harte Weg: die Fahrt steht an ihrem Ende.
func settle_hard() -> void:
	_since = _clock - duration_of(mode()) - 1.0
	_write()
	set_process(false)

func _build_lights() -> void:
	var want := 1 if mode() == MODE_EJECT else 0
	while _lights.size() > want:
		_lights.pop_back().free()
	while _lights.size() < want:
		var light := _sphere("Licht%d" % _lights.size(), LIGHT_RADIUS, _light_material)
		_lights.append(light)

# --- Abfragen ------------------------------------------------------------------------------------

func mode() -> String:
	return String(_state.get("mode", MODE_OFF))

## Anteil der laufenden Fahrt (0..1).
func progress() -> float:
	var d := duration_of(mode())
	return 1.0 if d <= 0.0 else clampf((_clock - _since) / d, 0.0, 1.0)

func animating() -> bool:
	return progress() < 1.0

func radius() -> float:
	return radius_for(int(_state.get("value", 0)))

## Größe der Kugel beim Auswurf: vom Radius des vollen Werts mit der Wurzel des Rests geschrumpft
## (radius_for ist früh gedeckelt, sonst sähe man kein Schrumpfen); ausgegeben ist sie fort.
static func eject_size(value: int, full: int) -> float:
	if value <= 0 or full <= 0:
		return 0.0
	return radius_for(full) * sqrt(clampf(float(value) / float(full), 0.0, 1.0))

func core_visible() -> bool:
	return _core.visible and _core.scale.x > 0.01

func core_scale() -> float:
	return _core.scale.x if _core.visible else 0.0

func spark_count(color := -1) -> int:
	var n := 0
	for key: int in _sparks:
		var node: MultiMeshInstance3D = _sparks[key]
		if node.visible and (color < 0 or color == key):
			n += node.multimesh.visible_instance_count
	return n

## Wo das Licht des Auswurfs gerade steht (Welt).
func light_points() -> Array[Vector3]:
	var out: Array[Vector3] = []
	for light in _lights:
		if light.visible:
			out.append(light.global_position)
	return out

# --- Lauf ---------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	tick(delta)

## Ein Zeitschritt (auch für Tests).
func tick(delta: float) -> void:
	_clock += delta
	_write()
	if mode() == MODE_OFF or (mode() == MODE_BURST and not animating()):
		set_process(false)

static func _ease(u: float) -> float:
	u = clampf(u, 0.0, 1.0)
	return u * u * (3.0 - 2.0 * u)

func _write() -> void:
	if _core == null:
		return
	var m := mode()
	var u := progress()
	var r := radius()
	var pulse := 1.0 + PULSE_DEPTH * sin(_clock * PULSE_RATE * TAU * 0.5)
	var size := 0.0
	var fade := 1.0
	match m:
		MODE_GLOW:
			size = r * _ease(u) * pulse
		MODE_EJECT:
			var full := int(_state.get("full", _state.get("from_value", 0)))
			var before := eject_size(int(_state.get("from_value", full)), full)
			size = lerpf(before, eject_size(int(_state.get("value", 0)), full), _ease(u)) * pulse
		MODE_BURST:
			size = r * (1.0 + 0.8 * _ease(u))
			fade = 1.0 - _ease(u)
	visible = m != MODE_OFF
	var center := Vector3.ZERO
	if m == MODE_BURST and _state.has("at"):
		center = to_local(_state["at"])
	for node: MeshInstance3D in [_core, _halo]:
		node.position = center
		node.visible = size > 0.01 and fade > 0.01
	_core.scale = Vector3.ONE * maxf(size, 0.001)
	_halo.scale = Vector3.ONE * maxf(size * HALO, 0.001)
	_core_material.set_shader_parameter("energy", CORE_ENERGY * fade)
	_halo_material.set_shader_parameter("energy", HALO_ENERGY * fade)
	_write_sparks(m, u, size, center, fade)
	_write_lights(m, u)

## Funken kreisen um den Kern; beim Zerfall fliegen sie hinaus.
func _write_sparks(m: String, u: float, size: float, center: Vector3, fade: float) -> void:
	var live := m in [MODE_GLOW, MODE_EJECT, MODE_BURST] and size > 0.01 and fade > 0.01
	var g := 0
	for color: int in _sparks:
		var node: MultiMeshInstance3D = _sparks[color]
		var n := int(_spark_counts.get(color, 0)) if live else 0
		node.visible = n > 0
		for i in n:
			var seed := float(g) * 2.39996323
			g += 1
			var axis := Vector3(sin(seed * 1.7), 1.0, cos(seed * 1.3)).normalized()
			var start := Vector3(cos(seed), 0.0, sin(seed)).cross(axis).normalized()
			if start.length_squared() < 0.01:
				start = Vector3.RIGHT
			var turn := _clock * (1.2 + fmod(seed, 1.0)) + seed
			var reach := size * (1.6 + 0.45 * sin(seed * 3.1))
			if m == MODE_BURST:
				reach *= 1.0 + 2.5 * _ease(u)
			var at := center + start.rotated(axis, turn) * reach
			node.multimesh.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * maxf(fade, 0.05)), at))
		node.multimesh.visible_instance_count = n

## Das Licht eines Auswurfs fliegt im Bogen von der Kugel an sein Ziel und verlöscht dort.
func _write_lights(m: String, u: float) -> void:
	for light in _lights:
		if m != MODE_EJECT or not _state.has("target"):
			light.visible = false
			continue
		var to := to_local(_state["target"] as Vector3)
		var k := _ease(u)
		light.position = Vector3.ZERO.lerp(to, k) + Vector3.UP * EJECT_HUMP * 4.0 * k * (1.0 - k)
		light.scale = Vector3.ONE * maxf(1.0 - _ease(inverse_lerp(0.75, 1.0, u)) * 0.9, 0.001)
		light.visible = u < 1.0
