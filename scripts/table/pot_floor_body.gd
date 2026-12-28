class_name PotFloorBody
extends Node3D
## Die GRUBE unter dem GLASBODEN: das Glas trägt das Bild der Anzeige (sunk_floor_skin) und liegt bündig im
## Graphit-Rahmen des Schachts. Darunter liegt eine gestufte Platine mit EINEM Boden, auf dem die Beute liegt
## (PotLootBody), in seiner Mitte der Abfluß, in der oberen Wand der Einlauf. Lokal: Ursprung = Mitte der Glasfläche,
## +X Bild-oben, +Z Bild-rechts.

## Der Boden als Anteil der Mulde (x, z) und seine Tiefe unter dem Glas.
const FLOOR_SHARE := Vector2(0.945, 0.965)
const FLOOR_Y := -3.4
## Der Kontaktkamm an seinem Rand (Anteil).
const COMB_WIDE := Vector2(0.06, 0.028)
## Der Rahmen liegt eine Haaresbreite UNTER dem Glas: der ganze Schacht ist Bildschirm, Kraftfeld und Rand sind bündig.
const RAIL_LIFT := -0.02 - DicePit.FLOOR_DROP
const RIM := DicePit.FLOOR_DROP + RAIL_LIFT
const RIM_STEPS := 96

const VEIL_IDLE := 0.0
const VEIL_DICE := 0.15
const DIM_RATE := 4.0
## So lange fährt das Glas auf und zu.
const GLASS_TIME := 0.5
## FUMBLE: so lange glüht der Boden vom Abfluß her rot.
const ALARM_TIME := 1.6

const FRAME_COLOR := Color(0.075, 0.08, 0.095)
## Die Platine: Lagen, Kern, Kupfer, Gold, Kamm, Boden; MINT ist ihr Licht.
const BOARD_COLOR := Color(0.025, 0.17, 0.115)
const CORE_COLOR := Color(0.1, 0.13, 0.095)
const COPPER_COLOR := Color(0.62, 0.34, 0.16)
const GOLD_COLOR := Color(0.9, 0.66, 0.26)
const COMB_COLOR := Color(0.02, 0.1, 0.075)
const GROUND_COLOR := Color(0.03, 0.22, 0.15)
const MINT := Color(0.3, 1.0, 0.72)
const PATTERN_PLAIN := 0
const PATTERN_TRACES := 1
const PATTERN_COMB := 2
## Das Kraftfeld über der Mulde: dasselbe Glas wie der Schirm der Wett-Gruben.
const FIELD_COLOR := LiftShaftView.GLOW_COLOR
const FIELD_ALPHA := LiftShaftView.COVER_ALPHA
## Das Feld liegt über dem Rahmen und unter dem Glas: es deckt den ganzen Schacht.
const FIELD_DROP := 0.004
## Der EINLAUF in der oberen Wand, so tief unter dem Glas; drei Formen zur Wahl.
const INLET_Y := -0.78
const INLET_HALF_Z := 1.7
const INLET_HIGH := 0.46
## SCHLITZ: flacher Spalt mit Stahllippen; DÜSE: ein kurzes Rohr; NAHT: eine Lichtlinie.
const INLET_SLOT := 0
const INLET_NOZZLE := 1
const INLET_SEAM := 2
const INLET_NAMES: Array[String] = ["schlitz", "duese", "naht"]
const NOZZLE_RADIUS := 0.5
const NOZZLE_REACH := 0.9
const SEAM_HALF_Z := 2.4
const RING_COLOR := Color(0.8, 0.6, 0.24)
const ALARM := Color(1.0, 0.25, 0.3)
## Schatten der Würfel im Schacht: höchstens so viele, halbe Breite, Stärke, Höhe, ab der keiner mehr fällt.
const SHADOWS := 6
const SHADOW_RADIUS := 1.35
const SHADOW_DARK := 0.6
const SHADOW_HIGH := 9.0

## Würfelschatten im Schacht (Körper-lokal): je Meter Tiefe versetzt und weicher.
const SHADE_COMMON := """
uniform vec4 dice[6];
float dice_shade(vec3 p) {
	float s = 1.0;
	float below = max(-p.y, 0.0);
	for (int i = 0; i < 6; i++) {
		vec2 c = dice[i].xy + vec2(-0.17, 0.12) * below;
		float r = dice[i].z * (1.0 + below * 0.03);
		s *= 1.0 - dice[i].w * (1.0 - smoothstep(r * 0.55, r * 1.35, length(p.xz - c)));
	}
	return s;
}
"""

## Die Platine: festes Schlüssellicht, Muster nach pattern, nach unten dunkler;
## alarm (0..1) läßt den Boden vom Abfluß her rot glühen.
const BOARD_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled;
uniform vec3 tint : source_color = vec3(0.2);
uniform vec3 accent : source_color = vec3(0.82, 0.62, 0.26);
uniform vec3 light : source_color = vec3(0.3, 1.0, 0.72);
uniform float gloss = 0.3;
uniform float bottom = 0.35;
uniform float depth = 7.2;
uniform int pattern = 0;
uniform float alarm = 0.0;
varying vec3 at;
varying vec3 wn;
float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void vertex() { at = VERTEX; wn = NORMAL; }
void fragment() {
	vec3 n = normalize(wn);
	vec3 v = normalize(CAMERA_POSITION_WORLD - (INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz);
	vec3 c0 = tint;
	vec3 glow = vec3(0.0);
	float shine = gloss;
	if (pattern == 1) {
		float cell = 0.55;
		float id = floor(UV.x / cell);
		float shift = floor(hash(vec2(id, 3.0)) * 3.0) - 1.0;
		float bend = hash(vec2(id, 7.0));
		float x = fract(UV.x / cell) - 0.5 + shift * 0.18 * smoothstep(bend, bend + 0.15, fract(UV.y * 0.35));
		float line = 1.0 - smoothstep(0.04, 0.09, abs(x));
		float on = step(0.55, hash(vec2(id, 1.0)));
		c0 = mix(c0, c0 * 1.8, line * on);
		float run = fract(UV.y * 0.12 + hash(vec2(id, 5.0)) - TIME * 0.12);
		glow += light * line * on * step(0.8, hash(vec2(id, 9.0))) * (0.2 + smoothstep(0.75, 1.0, run));
	} else if (pattern == 2) {
		float metal = 1.0 - smoothstep(0.2, 0.24, abs(fract(UV.x / 0.42) - 0.5));
		c0 = mix(c0, accent * 0.42, metal);
		shine = mix(shine, 0.45, metal);
	}
	vec3 key = normalize(vec3(0.45, 0.85, -0.3));
	float lit = 0.42 + 0.7 * clamp(dot(n, key), 0.0, 1.0);
	vec3 r = reflect(-v, n);
	float env = smoothstep(0.55, 0.98, r.y) * 0.45 + pow(clamp(dot(r, normalize(vec3(0.5, 0.8, -0.5))), 0.0, 1.0), 14.0);
	float deep = clamp(-at.y / depth, 0.0, 1.0);
	float fall = mix(1.0, bottom, pow(deep, 0.8)) * mix(0.55, 1.0, smoothstep(0.0, 0.5, -at.y));
	vec3 c = c0 * lit * fall + (c0 * 0.6 + 0.12) * env * shine * fall;
	float ember = exp(-length(at.xz * vec2(1.0, 0.55)) * 0.42) * smoothstep(-2.6, -3.3, at.y) * 0.9;
	ALBEDO = min(c * dice_shade(at) + glow * (tint * 0.8 + 0.35) + vec3(1.0, 0.25, 0.3) * ember * alarm, vec3(0.96));
}
"""

var inlet_style := INLET_SLOT
var _inlet: Node3D
var half := Vector2(7.6, 14.28)
var _frame := Rect2()
var _field: MeshInstance3D
var _glass: MeshInstance3D
var _glass_skin: ShaderMaterial
var _boards: Array[ShaderMaterial] = []
## Würfelschatten (x, z, Radius, Stärke).
var _shadows := PackedVector4Array()
var _clock := 0.0
var _ring_material: StandardMaterial3D
var _dim := 0.0
var _dim_to := 0.0
var _cover := 0.0
var _cover_to := 0.0
## Offenes Glas, durch das die Beute beim Nehmen steigt ({t0, dur}).
var _opening := {}
var _alarm_t0 := -100.0
var _busy := false

# --- Aufbau --------------------------------------------------------------------------------

## half_size = halbe Mulde (x Bild-oben, z Bild-rechts); skin = sunk_floor_skin(); frame = der
## ganze Schacht (lokal, x und z): zwischen ihm und der Mulde liegt der Graphit-Rahmen.
func setup(half_size: Vector2, skin: ShaderMaterial = null, frame := Rect2()) -> void:
	half = half_size
	_frame = frame
	_glass_skin = skin
	for child in get_children():
		child.free()
	_glass = MeshInstance3D.new()
	_glass.name = "PitFloor"
	var plane := PlaneMesh.new()
	plane.size = frame.size if frame.has_area() else Vector2(half.x, half.y) * 2.0 + Vector2.ONE * 0.2
	_glass.mesh = plane
	_glass.material_override = skin
	_glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_glass)
	_boards.clear()
	_shadows = PackedVector4Array()
	_shadows.resize(SHADOWS)
	_build_shell()
	_write_shadows()
	settle_hard()

func _ready() -> void:
	if _glass == null:
		setup(half)

## Ein Material der Platine.
func _board(tint: Color, pattern := PATTERN_PLAIN, gloss := 0.3, bottom := 0.35) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = _board_shader()
	m.set_shader_parameter("tint", tint)
	m.set_shader_parameter("pattern", pattern)
	m.set_shader_parameter("gloss", gloss)
	m.set_shader_parameter("bottom", bottom)
	m.set_shader_parameter("accent", GOLD_COLOR)
	m.set_shader_parameter("light", MINT)
	_boards.append(m)
	return m

## Die Lagen der Platine, der Boden mit dem Abfluß, der Rahmen und der Einlauf.
func _build_shell() -> void:
	var board := _board(BOARD_COLOR, PATTERN_TRACES, 0.35, 0.65)
	var core := _board(CORE_COLOR, PATTERN_PLAIN, 0.1, 0.6)
	var copper := _board(COPPER_COLOR, PATTERN_PLAIN, 0.6, 0.85)
	var gold := _board(GOLD_COLOR, PATTERN_PLAIN, 0.9, 0.95)
	var step := Vector2(0.972, 0.982)
	var step_y := -1.7
	var o := FLOOR_SHARE
	_turned("Schale", [Vector3(1.0, 1.0, RIM), Vector3(1.0, 1.0, step_y)], core)
	_turned("Lage", [Vector3(1.0, 1.0, step_y), Vector3(step.x, step.y, step_y)], board)
	_turned("Saum", [Vector3(step.x + 0.012, step.y + 0.006, step_y + 0.012), Vector3(step.x, step.y, step_y + 0.012)], gold)
	_turned("Kern", [Vector3(step.x, step.y, step_y), Vector3(step.x, step.y, FLOOR_Y)], core)
	for wall: Array in [[Vector2.ONE, RIM], [step, step_y]]:
		var share: Vector2 = wall[0] - Vector2(0.003, 0.002)
		for drop: float in [0.35, 0.75]:
			_turned("Kupfer", [Vector3(share.x, share.y, float(wall[1]) - drop), Vector3(share.x, share.y, float(wall[1]) - drop - 0.07)], copper)
	_turned("Bodenrand", [Vector3(step.x, step.y, FLOOR_Y), Vector3(o.x, o.y, FLOOR_Y)], gold)
	var a := o - COMB_WIDE
	_turned("Kamm", [Vector3(o.x, o.y, FLOOR_Y), Vector3(a.x, a.y, FLOOR_Y)], _board(COMB_COLOR, PATTERN_COMB, 0.3, 0.95))
	_turned("Boden", [Vector3(a.x, a.y, FLOOR_Y), Vector3(0.001, 0.001, FLOOR_Y)], _board(GROUND_COLOR, PATTERN_TRACES, 0.2, 0.9))
	_build_drain(gold)
	if _frame.has_area():
		var graphite := StationParts.lit(FRAME_COLOR)
		graphite.cull_mode = BaseMaterial3D.CULL_DISABLED
		_flat("Rahmen", rail_mesh(half, _frame), graphite)
	_ring_material = StationParts.lit(RING_COLOR * 0.75)
	_trim("Messinglippe", rim_points(half), [Vector2(-0.14, RIM + 0.004), Vector2(-0.11, RIM + 0.012),
		Vector2(0.05, RIM + 0.012), Vector2(0.1, RIM - 0.05)])
	_flat("Glaskante", trim_mesh(rim_points(half), [Vector2(-0.06, RIM + 0.014), Vector2(0.05, RIM + 0.014)]),
		StationParts.lit(FIELD_COLOR * 0.9))
	_build_field()
	_build_inlet()

func _build_drain(gold: Material) -> void:
	var oval := Transform3D(Basis.from_scale(Vector3(1.0, 0.5, 1.5)), Vector3(0.0, FLOOR_Y + 0.03, 0.0))
	var ring := TorusMesh.new()
	ring.inner_radius = 0.42
	ring.outer_radius = 0.6
	_flat("Abflussring", ring, gold).transform = oval
	var hole := CylinderMesh.new()
	hole.top_radius = 0.44
	hole.bottom_radius = 0.44
	hole.height = 0.02
	_flat("Abfluss", hole, StationParts.lit(Color(0.006, 0.007, 0.009))).transform = oval

func _turned(part: String, rows: Array[Vector3], material: Material) -> void:
	_flat(part, turned_mesh(half, rows), material)

func _write_shadows() -> void:
	for material in _boards:
		material.set_shader_parameter("dice", _shadows)

## Die Würfel über dem Glas (Welt) werfen Schatten in den Schacht; je höher, desto blasser. Je Bild gerufen.
func set_dice(at: Array[Vector3]) -> void:
	var next := PackedVector4Array()
	next.resize(SHADOWS)
	for i in mini(at.size(), SHADOWS):
		var p := to_local(at[i])
		next[i] = Vector4(p.x, p.z, SHADOW_RADIUS, SHADOW_DARK * clampf(1.0 - p.y / SHADOW_HIGH, 0.0, 1.0))
	if next == _shadows:
		return
	_shadows = next
	_write_shadows()

func dice_shadows() -> int:
	var n := 0
	for s in _shadows:
		if s.w > 0.0:
			n += 1
	return n

func _flat(part: String, mesh: Mesh, material: Material, parent: Node = null) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = part
	node.mesh = mesh
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	(parent if parent != null else self).add_child(node)
	return node

## Das Kraftfeld: eine fast klare, leuchtende Scheibe knapp unter dem Glas, das die Anzeige trägt.
func _build_field() -> void:
	var glass := StandardMaterial3D.new()
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.albedo_color = Color(FIELD_COLOR.r * 0.5, FIELD_COLOR.g * 0.5, FIELD_COLOR.b * 0.5, FIELD_ALPHA)
	glass.roughness = 0.25
	glass.emission_enabled = true
	glass.emission = FIELD_COLOR
	glass.emission_energy_multiplier = LiftShaftView.COVER_EMISSION_ENERGY
	glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	glass.render_priority = -2
	var points := rim_points(half)
	if _frame.has_area():
		points = PackedVector2Array([_frame.position, Vector2(_frame.end.x, _frame.position.y), _frame.end,
			Vector2(_frame.position.x, _frame.end.y)])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in points.size():
		var b := points[(i + 1) % points.size()]
		for p: Vector2 in [Vector2.ZERO, points[i], b]:
			st.set_normal(Vector3.UP)
			st.add_vertex(Vector3(p.x, -FIELD_DROP, p.y))
	_field = _flat("Kraftfeld", st.commit(), glass)

## Wechselt die Form des Einlaufs (INLET_…); baut nur ihn neu.
func set_inlet_style(style: int) -> void:
	inlet_style = clampi(style, INLET_SLOT, INLET_SEAM)
	if _inlet != null:
		_inlet.free()
	_build_inlet()

## Der Einlauf in der oberen Wand, in der Form inlet_style.
func _build_inlet() -> void:
	_inlet = Node3D.new()
	_inlet.name = "Einlauf"
	add_child(_inlet)
	var wall := inlet_point().x
	var steel := StationParts.steel(Color(0.42, 0.44, 0.48), 0.3)
	var dark := StationParts.lit(Color(0.01, 0.01, 0.012))
	match inlet_style:
		INLET_SLOT:
			var wide := INLET_HALF_Z * 2.0
			StationParts.box(_inlet, "Mund", Vector3(0.04, INLET_HIGH, wide), Vector3(wall - 0.06, INLET_Y, 0.0), dark)
			for side: float in [-1.0, 1.0]:
				StationParts.box(_inlet, "Lippe", Vector3(0.12, 0.06, wide + 0.24),
					Vector3(wall - 0.08, INLET_Y + side * (INLET_HIGH * 0.5 + 0.03), 0.0), steel)
			StationParts.box(_inlet, "Licht", Vector3(0.03, 0.03, wide - 0.2),
				Vector3(wall - 0.1, INLET_Y + INLET_HIGH * 0.5 - 0.06, 0.0), StationParts.lit(FIELD_COLOR * 0.8))
		INLET_NOZZLE:
			var axis := Basis(Vector3.BACK, PI * 0.5)
			var pipe := CylinderMesh.new()
			pipe.top_radius = NOZZLE_RADIUS
			pipe.bottom_radius = NOZZLE_RADIUS * 1.25
			pipe.height = NOZZLE_REACH + 0.4
			pipe.radial_segments = 28
			var n_pipe := _flat("Rohr", pipe, steel, _inlet)
			n_pipe.transform = Transform3D(axis, Vector3(wall - (NOZZLE_REACH - 0.4) * 0.5, INLET_Y, 0.0))
			var tip := wall - NOZZLE_REACH
			var mouth := CylinderMesh.new()
			mouth.top_radius = NOZZLE_RADIUS * 0.78
			mouth.bottom_radius = NOZZLE_RADIUS * 0.78
			mouth.height = 0.02
			var n_mouth := _flat("Mund", mouth, dark, _inlet)
			n_mouth.transform = Transform3D(axis, Vector3(tip - 0.012, INLET_Y, 0.0))
			var ring := TorusMesh.new()
			ring.inner_radius = NOZZLE_RADIUS * 0.8
			ring.outer_radius = NOZZLE_RADIUS * 0.98
			var n_ring := _flat("Licht", ring, StationParts.lit(FIELD_COLOR * 0.85), _inlet)
			n_ring.transform = Transform3D(axis, Vector3(tip - 0.02, INLET_Y, 0.0))
		INLET_SEAM:
			StationParts.box(_inlet, "Licht", Vector3(0.03, 0.06, SEAM_HALF_Z * 2.0), Vector3(wall - 0.05, INLET_Y, 0.0),
				StationParts.lit(FIELD_COLOR))
			var haze := ShaderMaterial.new()
			haze.shader = _haze_shader()
			haze.set_shader_parameter("tint", FIELD_COLOR)
			var quad := QuadMesh.new()
			quad.size = Vector2(SEAM_HALF_Z * 2.0 + 1.6, 1.4)
			var n_quad := _flat("Schein", quad, haze, _inlet)
			n_quad.transform = Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(wall - 0.07, INLET_Y, 0.0))

static var _haze_res: Shader

## Ein weicher Lichtschein um die Naht: zur Mitte und Linie hin heller, additiv.
static func _haze_shader() -> Shader:
	if _haze_res == null:
		_haze_res = Shader.new()
		_haze_res.code = """
shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;
uniform vec4 tint : source_color = vec4(1.0);
void fragment() {
	float across = 1.0 - abs(UV.y * 2.0 - 1.0);
	float along = 1.0 - pow(abs(UV.x * 2.0 - 1.0), 3.0);
	ALBEDO = tint.rgb * pow(across, 3.0) * along * 0.45;
}
"""
	return _haze_res

## Wo der Einlauf in der oberen Wand sitzt (Körper-lokal).
func inlet_point() -> Vector3:
	return Vector3(half.x, INLET_Y, 0.0)

func _trim(part: String, points: PackedVector2Array, profile: Array) -> void:
	var node := MeshInstance3D.new()
	node.name = part
	node.mesh = trim_mesh(points, profile)
	node.material_override = _ring_material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)

static var _board_shader_res: Shader

static func _board_shader() -> Shader:
	if _board_shader_res == null:
		_board_shader_res = Shader.new()
		_board_shader_res.code = BOARD_SHADER.replace("varying vec3 at;", SHADE_COMMON + "varying vec3 at;")
	return _board_shader_res

## Ein Profil aus Stufen (Anteil x, Anteil z, Höhe), um das Oval der Mulde gedreht; jede Stufe hat harte Kanten.
static func turned_mesh(half_size: Vector2, rows: Array[Vector3]) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rim := rim_points(half_size)
	var n := rim.size()
	var arc := PackedFloat32Array([0.0])
	for i in n:
		arc.append(arc[i] + rim[i].distance_to(rim[(i + 1) % n]))
	# Der Umfang wird auf ganze Musterteile gestreckt, sonst klafft eine Naht.
	var fit := 57.96 / arc[n]
	var v := 0.0
	for k in rows.size() - 1:
		var a := rows[k]
		var b := rows[k + 1]
		var wide := Vector2((a.y - b.y) * 9.0, a.z - b.z).length()
		for i in n:
			var quad: Array = []
			for e: Array in [[i, a, 0.0], [i + 1, a, 0.0], [i + 1, b, wide], [i, b, wide]]:
				var at := int(e[0])
				var p := rim[at % n]
				var row: Vector3 = e[1]
				var ahead := rim[(at + 1) % n] - rim[(at + n - 1) % n]
				var down := Vector3(p.x * (b.x - a.x), b.z - a.z, p.y * (b.y - a.y)).normalized()
				var normal := Vector3(ahead.x, 0.0, ahead.y).normalized().cross(down).normalized()
				if normal.dot(Vector3(-p.x, 6.0, -p.y)) < 0.0:
					normal = -normal
				quad.append([Vector3(p.x * row.x, row.z, p.y * row.y), normal, Vector2(arc[at] * fit, v + float(e[2]))])
			for q: int in [0, 1, 2, 0, 2, 3]:
				st.set_normal(quad[q][1])
				st.set_uv(quad[q][2])
				st.add_vertex(quad[q][0])
		v += wide
	return st.commit()

## Der Rahmen als flacher Ring auf Randhöhe: vom runden Rand der Mulde bis an den eckigen Schacht.
static func rail_mesh(half_size: Vector2, frame: Rect2) -> ArrayMesh:
	var rim := rim_points(half_size)
	var box := frame.grow(0.05)
	var outer := PackedVector2Array()
	for p in rim:
		var t := INF
		if absf(p.x) > 0.0001:
			t = minf(t, ((box.end.x if p.x > 0.0 else box.position.x)) / p.x)
		if absf(p.y) > 0.0001:
			t = minf(t, ((box.end.y if p.y > 0.0 else box.position.y)) / p.y)
		outer.append(p * maxf(t, 1.0))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := rim.size()
	for i in n:
		var j := (i + 1) % n
		var flat: Array[Vector2] = [rim[i], rim[j], outer[j], rim[i], outer[j], outer[i]]
		# Wechselt die Außenkante, füllt ein Dreieck die Ecke des Schachts.
		if not is_equal_approx(outer[i].x, outer[j].x) and not is_equal_approx(outer[i].y, outer[j].y):
			var on_x := outer[i] if is_equal_approx(absf(outer[i].x - box.get_center().x), box.size.x * 0.5) else outer[j]
			var on_z := outer[j] if on_x == outer[i] else outer[i]
			flat.append_array([outer[i], outer[j], Vector2(on_x.x, on_z.y)])
		for p in flat:
			st.set_normal(Vector3.UP)
			st.add_vertex(Vector3(p.x, RIM, p.y))
	return st.commit()

## Ein Saum längs einer Punktkette; profile = (nach innen, Höhe) je Kante.
static func trim_mesh(points: PackedVector2Array, profile: Array) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := points.size()
	var rows: Array = []
	for i in n:
		var along := (points[(i + 1) % n] - points[(i + n - 1) % n]).normalized()
		var out := Vector2(along.y, -along.x)
		if out.dot(points[i]) < 0.0:
			out = -out
		var row: Array[Vector3] = []
		for step: Vector2 in profile:
			var at := points[i] - out * step.x
			row.append(Vector3(at.x, step.y, at.y))
		rows.append(row)
	for i in n:
		var a: Array = rows[i]
		var b: Array = rows[(i + 1) % n]
		for k in profile.size() - 1:
			for v: Vector3 in [a[k], b[k], b[k + 1], a[k], b[k + 1], a[k + 1], a[k], b[k + 1], b[k], a[k], a[k + 1], b[k + 1]]:
				st.set_normal(Vector3.UP)
				st.add_vertex(v)
	return st.commit()

# --- Die Grube (rein) ------------------------------------------------------------------------------

## Wie weit außen ein Punkt liegt: 0 in der Mitte, 1 auf dem Rand (das Oval von half_size).
static func rho_of(at: Vector2, half_size: Vector2) -> float:
	var p := at.abs() / half_size
	return pow(pow(p.x, DicePit.OPEN_POWER) + pow(p.y, DicePit.OPEN_POWER), 1.0 / DicePit.OPEN_POWER)

## Liegt ein Punkt (x, z) auf dem Boden?
static func on_floor(at: Vector2, half_size: Vector2) -> bool:
	return rho_of(at, half_size * FLOOR_SHARE) <= 1.0

## Der Rand als Punktkette (x Bild-oben, y Bild-rechts): das Oval der Mulde.
static func rim_points(half_size: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	for k in RIM_STEPS:
		var a := TAU * float(k) / float(RIM_STEPS)
		var dir := Vector2(cos(a), sin(a))
		out.append(dir / rho_of(dir, half_size))
	return out

# --- Schreiber ---------------------------------------------------------------------------------

## FUMBLE: der Boden glüht vom Abfluß her rot; die Stücke läßt PotLootBody los. Rückgabe = Dauer.
func drain() -> float:
	_alarm_t0 = _clock
	_busy = true
	return ALARM_TIME

## Das Glas fährt für seconds auf (die Beute steigt hindurch).
func open_glass(seconds: float) -> void:
	_opening = {"t0": _clock, "dur": maxf(seconds, GLASS_TIME * 2.0)}
	_busy = true

## Der harte Weg: Glas zu, kein Alarm, Dimmen und Decke am Ziel.
func settle_hard() -> void:
	_opening = {}
	_alarm_t0 = -100.0
	_dim = _dim_to
	_cover = _cover_to
	_busy = false
	_write_glass()

## Gedimmt, solange Würfel liegen (0..1). Weich nachgeführt.
func set_dim(amount: float) -> void:
	_dim_to = clampf(amount, 0.0, 1.0)
	if not is_equal_approx(_dim, _dim_to):
		_busy = true

## Liegt eine Karte oder Wahl auf dem Boden, deckt das Glas ganz (1 = undurchsichtig dunkel).
func set_cover(on: bool) -> void:
	_cover_to = 1.0 if on else 0.0
	if not is_equal_approx(_cover, _cover_to):
		_busy = true

func cover() -> float:
	return _cover

func animating() -> bool:
	return _busy

func veil() -> float:
	return _veil()

func _process(delta: float) -> void:
	if _busy:
		tick(delta)

## Ein Zeitschritt (auch für Tests).
func tick(delta: float) -> void:
	_clock += delta
	_dim = move_toward(_dim, _dim_to, delta * DIM_RATE)
	_cover = move_toward(_cover, _cover_to, delta * DIM_RATE)
	if not _opening.is_empty() and _clock - float(_opening["t0"]) >= float(_opening["dur"]):
		_opening = {}
	_busy = not _opening.is_empty() or _clock - _alarm_t0 < ALARM_TIME \
		or not is_equal_approx(_dim, _dim_to) or not is_equal_approx(_cover, _cover_to)
	_write_glass()

static func _ease(u: float) -> float:
	u = clampf(u, 0.0, 1.0)
	return u * u * (3.0 - 2.0 * u)

func glass_gap() -> Rect2:
	var r := _gap_rect()
	return Rect2(r.x, r.y, r.z - r.x, r.w - r.y)

func _veil() -> float:
	return lerpf(lerpf(VEIL_IDLE, VEIL_DICE, _dim), 1.0, _cover)

## Offene Scheibe (Körper-lokal x0, z0, x1, z1); leer = geschlossen.
func _gap_rect() -> Vector4:
	if _opening.is_empty():
		return Vector4()
	var t := _clock - float(_opening["t0"])
	var end := float(_opening["dur"])
	var w := half.y * _ease(t / GLASS_TIME) * (1.0 - _ease(inverse_lerp(end - GLASS_TIME, end, t)))
	return Vector4(-half.x - 0.2, -w, half.x + 0.2, w) if w > 0.01 else Vector4()

func _alarm() -> float:
	var t := _clock - _alarm_t0
	if t >= ALARM_TIME:
		return 0.0
	return _ease(t / 0.12) * (1.0 - _ease(inverse_lerp(ALARM_TIME - 0.4, ALARM_TIME, t)))

func _write_glass() -> void:
	var alarm := _alarm()
	_ring_material.albedo_color = (RING_COLOR * 0.75).lerp(ALARM, alarm)
	for board in _boards:
		board.set_shader_parameter("alarm", alarm)
	if _glass_skin == null:
		return
	_glass_skin.set_shader_parameter("veil", _veil())
	_glass_skin.set_shader_parameter("oval_power", DicePit.OPEN_POWER)
	var g := _gap_rect()
	if g.z > g.x:
		var a := to_global(Vector3(g.x, 0.0, g.y))
		var b := to_global(Vector3(g.z, 0.0, g.w))
		g = Vector4(minf(a.x, b.x), minf(a.z, b.z), maxf(a.x, b.x), maxf(a.z, b.z))
	_glass_skin.set_shader_parameter("gap_rect", g)
	if _field != null:
		_field.visible = g.z <= g.x  # offen steigt die Beute durch, da steht kein Feld
	var lo := to_global(Vector3(-half.x, 0.0, -half.y))
	var hi := to_global(Vector3(half.x, 0.0, half.y))
	_glass_skin.set_shader_parameter("well_rect", Vector4(lo.x, lo.z, hi.x, hi.z))
	_glass_skin.set_shader_parameter("rim_color", Color(ALARM.r, ALARM.g, ALARM.b, alarm * 0.3))
