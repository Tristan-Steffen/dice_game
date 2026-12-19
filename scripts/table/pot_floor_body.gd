class_name PotFloorBody
extends Node3D
## Der TOPF unter dem GLASBODEN der Wurfgrube (docs/plan_topf_buendel.md): das Glas trägt das Bild
## der Anzeige (sunk_floor_skin) und liegt bündig im Graphit-Rahmen des Schachts. Darunter ist die
## Grube ein ovaler Filzschacht: steile Wände, unten ein großer flacher BODEN, der sinkt, wenn der
## Haufen zu hoch wird. Die Kristalle aller Stufen sind echte Körper (Jolt): sie rollen aus dem Einlauf,
## fallen und bleiben liegen, wo die Physik sie läßt. Lokal: Ursprung = Mitte der Glasfläche,
## +X Bild-oben, +Z Bild-rechts. layout ist die gerechnete Lage für den harten Weg und für Tests.

## Die Kristalle sind über der Grube zu einem Punkt verschmolzen (merge_world): jetzt übernimmt das Licht.
signal merged

const TIER_PLAIN := Pot.TIER_PLAIN
const TIER_RARE := Pot.TIER_RARE
const TIER_JACKPOT := Pot.TIER_JACKPOT
## Stufen der Kristalle in Lege-Folge.
const TIERS: Array[String] = [TIER_PLAIN, TIER_RARE, TIER_JACKPOT]
## Seltene Kristalle sind etwas größer.
const TIER_SCALE := {TIER_PLAIN: 1.0, TIER_RARE: 1.2, TIER_JACKPOT: 1.4}
## Abstand je Stufe in der Lege-Folge: Seltene verteilen sich über den Haufen statt am Grund zu liegen.
const TIER_SPREAD := {TIER_PLAIN: 1.0, TIER_RARE: 5.0, TIER_JACKPOT: 20.0}

## Sichtbare Kristalle je Stufe: bis FULL_FROM einer je Kristall, darüber wächst der Haufen mit der Wurzel.
const FULL_FROM := 20
const KIND_CAP := 70
const CAP := KIND_CAP * 3

## Der Haufen: EIN Hügel um den tiefsten Punkt der Schale.
const PILE_CENTER := Vector2.ZERO
const PILE_HALF := Vector2(3.8, 8.2)
## Jeder Kristall nimmt von TRIES festen Plätzen den tiefsten: so füllt der Haufen die Schale von
## unten und steigt mit ihr nach außen.
const TRIES := 48
const GOLDEN := 2.39996323
const CELL := 0.3
const GEM_LENGTH := 1.7
const GEM_RADIUS := 0.46
## Die oberste Lage bleibt GAP unter dem Glas.
const GAP := 0.3
## Der Rahmen liegt eine Haaresbreite UNTER dem Glas: der ganze Schacht ist Bildschirm, Kraftfeld und Rand sind bündig.
const RAIL_LIFT := -0.02 - DicePit.FLOOR_DROP
const RIM := DicePit.FLOOR_DROP + RAIL_LIFT
## Der Boden liegt leer BOWL_DEPTH unter dem Glas.
const BOWL_DEPTH := 9.8
## Profil 1 - (1 - r^P)^(1/P): steile Wand, runde Kehle; innerhalb FLAT_RHO liegt der flache Boden.
const FLAT_RHO := 0.62
const BOWL_POWER := 2.6
## Steht der Haufen höher als PILE_ROOM, sinkt der Boden um den Überstand, höchstens SINK_MAX.
const PILE_ROOM := 1.0
const SINK_MAX := 6.0
const SINK_RATE := 1.5
const LAYER_HIGH := 0.75
const GEM_AREA := 1.6
## Der Abfluss in der Bodenmitte, durch den ein Fumble die Kristalle nimmt.
const DRAIN_RHO := 0.07
const RIM_STEPS := 96
const BOWL_RINGS := 30
## Übervoll ab so vielen sichtbaren Kristallen (dimmt stärker).
const OVERFULL := 160

const VEIL_IDLE := 0.0
const VEIL_DICE := 0.15
const VEIL_FULL := 0.25
const DIM_RATE := 4.0

const PENDING_HOLD := 3.0
const LEAVE_HOLD := 3.0
const POP_TIME := 0.25
const FALL_TIME := 0.95
const PIECE_STAGGER := 0.03
const DROP_STAGGER := 0.45
const GRAVITY := 38.0
## Die Körper der Kristalle: eigene Ebene, damit sie weder Würfel noch Zeiger treffen.
const PHYS_LAYER := 1 << 12
const SPAWN_SPEED := 6.0
const LIVE_STAGGER := 0.07
const LANES := 5
## Nach so langer Zeit gilt ein Fall als gelandet bzw. ein unruhiger Haufen als still.
const FALL_MAX := 5.0
const SETTLE_MAX := 6.0

## VERSCHMELZEN: Glas auf, die Kristalle steigen gestaffelt aus der Schale und ziehen über der Mitte
## zu EINEM Punkt zusammen.
const MERGE_GLASS := 0.5
const MERGE_LIFT := Vector2(0.2, 0.9)
const MERGE_STAGGER := 0.35
const MERGE_GATHER := Vector2(0.9, 1.7)
const MERGE_CLOSE := Vector2(1.8, 2.2)
const MERGE_END := 2.3
## So hoch über dem Glas steigen sie, dort ziehen sie zusammen.
const LIFT_TOP := 1.2
const MERGE_POINT := Vector3(0.0, 3.2, 0.0)

## FUMBLE: die verlorenen Kristalle rutschen zum Abfluss im Boden und fallen hindurch.
const DRAIN_TIME := 0.6
const SHATTER_STAGGER := 0.25
const SHATTER_END := 1.3

const PULSE_TIME := 0.9

const FELT_COLOR := Color(0.06, 0.46, 0.22)
## Der Filz ist in FLUTES Riefen geteilt, die zum tiefsten Punkt laufen: sie tragen die Tiefe.
const FLUTES := 24.0
const FLUTE_DARK := 0.72
const FRAME_COLOR := Color(0.075, 0.08, 0.095)
const INLAY_COLOR := Color(0.85, 0.62, 0.2)
## Das Kraftfeld über der Mulde: dasselbe Glas wie der Schirm der Wett-Gruben.
const FIELD_COLOR := LiftShaftView.GLOW_COLOR
const FIELD_ALPHA := LiftShaftView.COVER_ALPHA
## Das Feld liegt über dem Rahmen und unter dem Glas: es deckt den ganzen Schacht.
const FIELD_DROP := 0.004
## Der EINLAUF in der oberen Wand, so tief unter dem Glas; drei Formen zur Wahl.
const INLET_Y := -2.6
const INLET_HALF_Z := 1.7
const INLET_HIGH := 0.6
## SCHLITZ: flacher Spalt mit Stahllippen; DÜSE: ein kurzes Rohr; NAHT: eine Lichtlinie, aus der sie entstehen.
const INLET_SLOT := 0
const INLET_NOZZLE := 1
const INLET_SEAM := 2
const INLET_NAMES: Array[String] = ["schlitz", "duese", "naht"]
const NOZZLE_RADIUS := 0.5
const NOZZLE_REACH := 0.9
const SEAM_HALF_Z := 2.4
const MATERIALIZE_TIME := 0.3
const RING_COLOR := Color(0.8, 0.6, 0.24)
## Der Faktor ist weiß wie im Hub.
const PULSE_COLOR := Color(1.0, 1.0, 1.0)
const ALARM := Color(1.0, 0.25, 0.3)

## Filz mit festem Schlüssellicht; nach unten dunkler, an flachen Blickwinkeln ein Flor-Schimmer.
const FELT_SHADER := """
shader_type spatial;
render_mode unshaded, cull_disabled;
uniform vec4 tint : source_color = vec4(1.0);
uniform float rim_y = 0.85;
uniform float depth = 7.0;
uniform vec2 half_size = vec2(6.0, 12.0);
uniform float flutes = 48.0;
uniform float flute_dark = 0.5;
varying float height;
varying vec3 at;
void vertex() {
	height = VERTEX.y;
	at = VERTEX;
}
void fragment() {
	vec3 n = normalize(NORMAL);
	vec3 key = normalize((VIEW_MATRIX * vec4(0.5, 0.75, -0.35, 0.0)).xyz);
	float lit = pow(clamp(dot(n, key), 0.0, 1.0), 1.5);
	float deep = clamp((rim_y - height) / depth, 0.0, 1.0);
	float nap = pow(1.0 - clamp(abs(n.z), 0.0, 1.0), 3.0);
	float grain = fract(sin(dot(floor(at.xz * 42.0), vec2(12.9898, 78.233))) * 43758.5453);
	float turn = atan(at.z / half_size.y, at.x / half_size.x) / 6.2831853;
	float flute = smoothstep(0.42, 0.58, abs(fract(turn * flutes) - 0.5) * 2.0);
	vec3 c = tint.rgb * mix(flute_dark, 1.0, flute) * (0.45 + 0.95 * lit) * mix(1.0, 0.3, deep) * (0.94 + 0.12 * grain);
	ALBEDO = c + tint.rgb * nap * 0.3;
}
"""

const GEM_SHADER := """
shader_type spatial;
render_mode unshaded, cull_back;
uniform vec4 tint : source_color = vec4(1.0);
uniform float glow = 0.0;
void fragment() {
	vec3 n = normalize(NORMAL);
	vec3 key = normalize((VIEW_MATRIX * vec4(0.35, 1.0, 0.45, 0.0)).xyz);
	float facet = clamp(dot(n, key), 0.0, 1.0);
	float rim = pow(1.0 - clamp(n.z, 0.0, 1.0), 2.0);
	float spark = pow(facet, 28.0);
	vec3 c = tint.rgb * (0.28 + 0.6 * facet) + tint.rgb * rim * 0.55 + vec3(spark * 0.55);
	ALBEDO = c * (1.0 + glow);
}
"""

## Echte Physik für alles, was liegt oder fällt; aus (Tests) fährt jeder Kristall an seinen Platz der Lage.
var physical := true
var inlet_style := INLET_SLOT
var _inlet: Node3D
var half := Vector2(7.6, 14.28)
var _floor: Node3D
var _floor_body: AnimatableBody3D
var _depth := BOWL_DEPTH
var _depth_to := BOWL_DEPTH
var _awake_for := 0.0
var _frame := Rect2()
var _field: MeshInstance3D
var _glass: MeshInstance3D
var _glass_skin: ShaderMaterial
var _state: Dictionary = {}
var _layout: Dictionary = {}
## key -> {kind, to (Deck-lokal), from, mode, t0, dur, since, reborn}
var _visuals: Dictionary = {}
var _clock := 0.0
var _multis: Dictionary = {}
var _gem_materials: Dictionary = {}
var _ring_material: StandardMaterial3D
var _dim := 0.0
var _dim_to := 0.0
var _cover := 0.0
var _cover_to := 0.0
var _last_drop := -100.0
var _merge := {}
## Offenes Glas, durch das die nicht gewählten Haufen fallen ({t0, dur}).
var _opening := {}
var _shatter := {}
var _pulse := -100.0
var _glints: Dictionary = {}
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
	_multis.clear()
	_gem_materials.clear()
	_visuals.clear()
	_glass = MeshInstance3D.new()
	_glass.name = "PitFloor"
	var plane := PlaneMesh.new()
	plane.size = frame.size if frame.has_area() else Vector2(half.x, half.y) * 2.0 + Vector2.ONE * 0.2
	_glass.mesh = plane
	_glass.material_override = skin
	_glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_glass)
	_build_bowl()
	_build_floor()
	if physical:
		_build_colliders()
	for tier in TIERS:
		_multis[tier] = _make_gems(tier)
	_state = normalize({})
	_layout = layout(_state, half)
	_depth = BOWL_DEPTH
	_depth_to = BOWL_DEPTH
	_write_floor()
	_write_glass()
	_write_all()

func _ready() -> void:
	if _glass == null:
		setup(half)

func _build_bowl() -> void:
	var felt := ShaderMaterial.new()
	felt.shader = _felt_shader()
	felt.set_shader_parameter("tint", FELT_COLOR)
	felt.set_shader_parameter("rim_y", RIM)
	felt.set_shader_parameter("depth", RIM + BOWL_DEPTH)
	felt.set_shader_parameter("half_size", half)
	felt.set_shader_parameter("flutes", FLUTES)
	felt.set_shader_parameter("flute_dark", FLUTE_DARK)
	var bowl := MeshInstance3D.new()
	bowl.name = "Schale"
	bowl.mesh = bowl_mesh(half)
	bowl.material_override = felt
	bowl.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(bowl)
	if _frame.has_area():
		var rail := MeshInstance3D.new()
		rail.name = "Rahmen"
		rail.mesh = rail_mesh(half, _frame)
		var graphite := StationParts.lit(FRAME_COLOR)
		graphite.cull_mode = BaseMaterial3D.CULL_DISABLED
		rail.material_override = graphite
		rail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(rail)
	_ring_material = StationParts.lit(RING_COLOR * 0.75)
	_trim("Messinglippe", rim_points(half), [Vector2(-0.14, RIM + 0.004), Vector2(-0.11, RIM + 0.012),
		Vector2(0.05, RIM + 0.012), Vector2(0.1, RIM - 0.05)])
	_flat("Glaskante", trim_mesh(rim_points(half * glass_share()), [Vector2(-0.06, RIM + 0.014), Vector2(0.05, RIM + 0.014)]),
		StationParts.lit(FIELD_COLOR * 0.9))
	_build_field()
	_build_inlet()

## Der Boden: eine eigene Filzscheibe mit dem Abfluss in der Mitte; sie sinkt im Schacht.
func _build_floor() -> void:
	_floor = Node3D.new()
	_floor.name = "Boden"
	add_child(_floor)
	var felt := ShaderMaterial.new()
	felt.shader = _felt_shader()
	felt.set_shader_parameter("tint", FELT_COLOR)
	felt.set_shader_parameter("rim_y", 0.5)
	felt.set_shader_parameter("depth", 1.0)
	felt.set_shader_parameter("half_size", half)
	felt.set_shader_parameter("flute_dark", 1.0)
	var points := rim_points(half * (FLAT_RHO + 0.01))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in points.size():
		for p: Vector2 in [Vector2.ZERO, points[i], points[(i + 1) % points.size()]]:
			st.set_normal(Vector3.UP)
			st.add_vertex(Vector3(p.x, 0.0, p.y))
	_flat("Filz", st.commit(), felt, _floor)
	_flat("Abfluss", contour_mesh(half, 0.002, DRAIN_RHO - 0.008, 0.02), StationParts.lit(Color(0.012, 0.013, 0.016)), _floor)
	_flat("Goldring", contour_mesh(half, DRAIN_RHO - 0.01, DRAIN_RHO + 0.004, 0.035), StationParts.lit(INLAY_COLOR), _floor)

## Wände als Dreiecksnetz, der Boden als Platte, die mit dem Filz sinkt.
func _build_colliders() -> void:
	var grip := PhysicsMaterial.new()
	grip.friction = 0.6
	grip.bounce = 0.15
	var walls := StaticBody3D.new()
	walls.name = "Wand"
	walls.collision_layer = PHYS_LAYER
	walls.collision_mask = 0
	walls.physics_material_override = grip
	var hull := ConcavePolygonShape3D.new()
	hull.backface_collision = true
	hull.set_faces(bowl_mesh(half).get_faces())
	var hull_node := CollisionShape3D.new()
	hull_node.shape = hull
	walls.add_child(hull_node)
	add_child(walls)
	_floor_body = AnimatableBody3D.new()
	_floor_body.name = "Bodenplatte"
	_floor_body.sync_to_physics = false
	_floor_body.collision_layer = PHYS_LAYER
	_floor_body.collision_mask = 0
	_floor_body.physics_material_override = grip
	var slab := BoxShape3D.new()
	slab.size = Vector3(half.x * 2.0, 2.0, half.y * 2.0)
	var slab_node := CollisionShape3D.new()
	slab_node.shape = slab
	slab_node.position = Vector3(0.0, -1.0, 0.0)
	_floor_body.add_child(slab_node)
	add_child(_floor_body)

func _write_floor() -> void:
	if _floor != null:
		_floor.position = Vector3(0.0, -_depth, 0.0)
	if _floor_body != null:
		_floor_body.position = Vector3(0.0, -_depth, 0.0)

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
	var points := rim_points(half * glass_share())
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
	return Vector3(half.x * rho_at(INLET_Y), INLET_Y, 0.0)

## Wo ein Kristall seiner Bahn lane erscheint und wohin er losrollt (Körper-lokal): [Lage, Richtung].
func inlet_launch(lane: int, seed: int) -> Array:
	var wall := inlet_point()
	match inlet_style:
		INLET_NOZZLE:
			var at := wall + Vector3(-NOZZLE_REACH - 0.8, 0.0, _rand(seed, 3) * 0.3)
			return [at, Vector3(-1.0, -0.15, _rand(seed, 5) * 0.25).normalized()]
		INLET_SEAM:
			var span := (float(lane) / float(LANES - 1) - 0.5) * 2.0 * (SEAM_HALF_Z - 0.6)
			return [wall + Vector3(-0.8, 0.0, span), Vector3(-0.6, -0.4, _rand(seed, 5) * 0.2).normalized()]
	var lane_z := (float(lane) / float(LANES - 1) - 0.5) * 2.0 * (INLET_HALF_Z - 0.6)
	return [wall + Vector3(-0.9, 0.0, lane_z), Vector3(-1.0, 0.0, _rand(seed, 5) * 0.3).normalized()]

func _trim(part: String, points: PackedVector2Array, profile: Array) -> void:
	var node := MeshInstance3D.new()
	node.name = part
	node.mesh = trim_mesh(points, profile)
	node.material_override = _ring_material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)

func _make_gems(kind: String) -> MultiMeshInstance3D:
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = gem_mesh()
	multi.instance_count = 0
	var node := MultiMeshInstance3D.new()
	node.name = "Kristalle_" + kind
	node.multimesh = multi
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material := gem_material(kind)
	node.material_override = material
	_gem_materials[kind] = material
	add_child(node)
	return node

static var _gem_shader_res: Shader
static var _felt_shader_res: Shader
static var _gem: ArrayMesh
static var _gem_shapes: Dictionary = {}
static var _gem_grip: PhysicsMaterial

## Die Hülle eines Kristalls seiner Stufe; die Größe steckt in den Punkten, nie im Körper.
static func gem_shape(tier: String) -> ConvexPolygonShape3D:
	if _gem_shapes.has(tier):
		return _gem_shapes[tier]
	var size := float(TIER_SCALE.get(tier, 1.0))
	var points := PackedVector3Array([Vector3(-GEM_LENGTH * 0.5, 0, 0) * size, Vector3(GEM_LENGTH * 0.5, 0, 0) * size])
	for i in 6:
		var a := TAU * (float(i) + 0.5) / 6.0
		for side: float in [-1.0, 1.0]:
			points.append(Vector3(side * GEM_LENGTH * 0.12, cos(a) * GEM_RADIUS, sin(a) * GEM_RADIUS) * size)
	var shape := ConvexPolygonShape3D.new()
	shape.points = points
	_gem_shapes[tier] = shape
	return shape

static func _gem_shader() -> Shader:
	if _gem_shader_res == null:
		_gem_shader_res = Shader.new()
		_gem_shader_res.code = GEM_SHADER
	return _gem_shader_res

## Wie weit außen die Schale die Höhe y hat (über dem Glas positiv).
static func rho_at(y: float) -> float:
	var lo := 0.0
	var hi := 1.0
	for i in 32:
		var mid := (lo + hi) * 0.5
		if height_at(mid) < y:
			lo = mid
		else:
			hi = mid
	return lo

## Ein Band längs einer Höhenlinie: von rho a bis b; lift hebt es vom Filz, y > 0 legt es flach auf diese Höhe.
static func contour_mesh(half_size: Vector2, a: float, b: float, y := 0.0, lift := 0.0) -> ArrayMesh:
	var inner := rim_points(half_size * a)
	var outer := rim_points(half_size * b)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := inner.size()
	for i in n:
		var j := (i + 1) % n
		for p: Array in [[inner[i], a], [outer[i], b], [outer[j], b], [inner[i], a], [outer[j], b], [inner[j], a]]:
			var at: Vector2 = p[0]
			st.set_normal(Vector3.UP)
			st.add_vertex(Vector3(at.x, y if y > 0.0 else floor_y(at, half_size) + lift, at.y))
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

static func _felt_shader() -> Shader:
	if _felt_shader_res == null:
		_felt_shader_res = Shader.new()
		_felt_shader_res.code = FELT_SHADER
	return _felt_shader_res

## Das Material eines Kristalls seiner Stufe (auch für die Proben an der Zählleiste).
static func gem_material(tier: String) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = _gem_shader()
	material.set_shader_parameter("tint", gem_tint(tier))
	return material

# --- Die Schale (rein) -----------------------------------------------------------------------------

## Wie weit außen ein Punkt liegt: 0 im tiefsten Punkt, 1 auf dem Rand. Jede Höhenlinie ist das Oval der Mulde.
static func rho_of(at: Vector2, half_size: Vector2) -> float:
	var p := at.abs() / half_size
	return pow(pow(p.x, DicePit.OPEN_POWER) + pow(p.y, DicePit.OPEN_POWER), 1.0 / DicePit.OPEN_POWER)

## Höhe der Grube beim Anteil rho: innen der flache Boden (depth tief), außen die steile Wand.
static func height_at(rho: float, depth := BOWL_DEPTH) -> float:
	if rho >= 1.0:
		return RIM
	if rho <= FLAT_RHO:
		return -depth
	var r := (rho - FLAT_RHO) / (1.0 - FLAT_RHO)
	return RIM - (RIM + BOWL_DEPTH) * pow(1.0 - pow(r, BOWL_POWER), 1.0 / BOWL_POWER)

## Höhe des Filzes über dem Glas (unter dem Glas negativ); außerhalb des Rands die Randhöhe.
static func floor_y(at: Vector2, half_size: Vector2, depth := BOWL_DEPTH) -> float:
	return height_at(rho_of(at, half_size), depth)

## So tief liegt der Boden unter so vielen sichtbaren Kristallen.
static func depth_for(shown: int, half_size: Vector2) -> float:
	var area := 3.53 * half_size.x * half_size.y * FLAT_RHO * FLAT_RHO
	var high := float(shown) * GEM_AREA / maxf(area, 0.01) * LAYER_HIGH
	return BOWL_DEPTH + clampf(high - PILE_ROOM, 0.0, SINK_MAX)

## Der Anteil des Rands, auf dem der Filz das Glas schneidet: außerhalb liegt die Kehle über dem Glas.
static func glass_share() -> float:
	return rho_at(0.0)

## Der Rand als Punktkette (x Bild-oben, y Bild-rechts): das Oval der Mulde.
static func rim_points(half_size: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	for k in RIM_STEPS:
		var a := TAU * float(k) / float(RIM_STEPS)
		var dir := Vector2(cos(a), sin(a))
		out.append(dir / rho_of(dir, half_size))
	return out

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

## Die Wand als EIN Netz: unten ein Schacht, in dem der Boden sinkt, darüber Ringe bis zum Rand.
static func bowl_mesh(half_size: Vector2) -> ArrayMesh:
	var rim := rim_points(half_size)
	var n := rim.size()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p in rim:
		var at := p * FLAT_RHO
		st.set_normal(Vector3(-at.x, 0.0, -at.y).normalized())
		st.add_vertex(Vector3(at.x, -BOWL_DEPTH - SINK_MAX, at.y))
	for i in BOWL_RINGS + 1:
		var s := FLAT_RHO + (1.0 - FLAT_RHO) * (1.0 - pow(1.0 - float(i) / float(BOWL_RINGS), 1.8))
		for p in rim:
			_bowl_vertex(st, p * s, half_size)
	for i in BOWL_RINGS + 1:
		var a := i * n
		var b := a + n
		for k in n:
			var j := (k + 1) % n
			for index: int in [a + k, b + k, b + j, a + k, b + j, a + j]:
				st.add_index(index)
	return st.commit()

static func _bowl_vertex(st: SurfaceTool, at: Vector2, half_size: Vector2) -> void:
	var e := 0.02
	var dx := (floor_y(at + Vector2(e, 0), half_size) - floor_y(at - Vector2(e, 0), half_size)) / (2.0 * e)
	var dz := (floor_y(at + Vector2(0, e), half_size) - floor_y(at - Vector2(0, e), half_size)) / (2.0 * e)
	st.set_normal(Vector3(-dx, 1.0, -dz).normalized())
	st.add_vertex(Vector3(at.x, floor_y(at, half_size), at.y))

## Ein geschliffener Kristall: sechseckige Doppelpyramide mit Gürtel, längs +X, flache Facetten.
static func gem_mesh() -> ArrayMesh:
	if _gem != null:
		return _gem
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var sides := 6
	var tip_a := Vector3(-GEM_LENGTH * 0.5, 0.0, 0.0)
	var tip_b := Vector3(GEM_LENGTH * 0.5, 0.0, 0.0)
	var ring_a: Array[Vector3] = []
	var ring_b: Array[Vector3] = []
	for i in sides:
		var a := TAU * (float(i) + 0.5) / float(sides)
		var yz := Vector2(cos(a), sin(a)) * GEM_RADIUS
		ring_a.append(Vector3(-GEM_LENGTH * 0.12, yz.x, yz.y))
		ring_b.append(Vector3(GEM_LENGTH * 0.12, yz.x, yz.y))
	for i in sides:
		var k := (i + 1) % sides
		_tri(st, tip_a, ring_a[k], ring_a[i])
		_tri(st, ring_a[i], ring_a[k], ring_b[k])
		_tri(st, ring_a[i], ring_b[k], ring_b[i])
		_tri(st, tip_b, ring_b[i], ring_b[k])
	_gem = st.commit()
	return _gem

static func _tri(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3) -> void:
	var n := (b - a).cross(c - a).normalized()
	if n.dot((a + b + c) / 3.0) < 0.0:
		n = -n
		var t := b
		b = c
		c = t
	st.set_normal(n)
	st.add_vertex(a)
	st.set_normal(n)
	st.add_vertex(c)
	st.set_normal(n)
	st.add_vertex(b)

## Die Farbe der Stufe, gedämpft unter die Bloom-Schwelle; nur Pulse gehen darüber.
static func gem_tint(tier: String) -> Color:
	var c := PotReadoutView.tint(tier)
	var top := maxf(c.r, maxf(c.g, c.b))
	if top > 1.0:
		c = Color(c.r / top, c.g / top, c.b / top)
	return Color(c.r * 0.92, c.g * 0.92, c.b * 0.92, 1.0)

# --- Zustand und Lage (rein) ---------------------------------------------------------------------

## Unbekannte Namen zählen als einfach.
static func tier_of(name: String) -> String:
	var t := PotReadoutView.tier_of(name)
	return t if TIERS.has(t) else TIER_PLAIN

## state wie GameRun.pot_state() (crystals: Stufe -> Zahl) oder die Zahlen direkt.
static func normalize(state: Dictionary) -> Dictionary:
	var source: Dictionary = state.get("crystals", state)
	var out := {}
	for tier in TIERS:
		out[tier] = 0
	for key: Variant in source:
		if not (key is String or key is StringName):
			continue
		var v: Variant = source[key]
		if v is int or v is float:
			var tier := tier_of(String(key))
			out[tier] = int(out[tier]) + maxi(int(v), 0)
	return out

## Wie viele Kristalle einer Stufe zu sehen sind.
static func shown_for(count: int) -> int:
	if count <= FULL_FROM:
		return maxi(count, 0)
	return mini(KIND_CAP, FULL_FROM + int(sqrt(float(count - FULL_FROM)) * 3.0))

## Halbe Ausdehnung des Haufens in dieser Grube.
static func pile_half(half_size: Vector2) -> Vector2:
	return Vector2(minf(PILE_HALF.x, half_size.x * 0.5), minf(PILE_HALF.y, half_size.y * 0.5))

## Platz i: fest gewürfelt, gleich dicht über den Haufen verteilt; hängt nur an i.
static func pile_spot(i: int, half_size: Vector2) -> Vector2:
	var u := sqrt(_rand(i, 8) + 0.5)
	var a := float(i) * GOLDEN + _rand(i, 9) * 0.5
	var ext := pile_half(half_size)
	return PILE_CENTER + Vector2(cos(a) * ext.x, sin(a) * ext.y) * minf(u, 1.0)

## Die ganze Lage: {pieces: key -> {kind (Stufe), xf (Körper-lokal)}, top, shown, total, overfull}. Die
## Kristalle liegen auf dem Filz der Schale und aufeinander; top ist die Höhe des Gipfels (negativ).
## Kristall j einer Stufe liegt in der Lege-Folge bei (j + ½) × TIER_SPREAD: die Stufen mischen sich,
## und Neues im üblichen Verhältnis legt sich auf.
static func layout(state: Dictionary, half_size: Vector2) -> Dictionary:
	var cols := int(ceil(half_size.x * 2.0 / CELL))
	var rows := int(ceil(half_size.y * 2.0 / CELL))
	var all_shown := 0
	for tier in TIERS:
		all_shown += shown_for(int(state.get(tier, 0)))
	var depth := depth_for(all_shown, half_size)
	var heights := PackedFloat32Array()
	heights.resize(cols * rows)
	for i in cols:
		for k in rows:
			heights[i * rows + k] = floor_y(Vector2((float(i) + 0.5) * CELL - half_size.x,
				(float(k) + 0.5) * CELL - half_size.y), half_size, depth)
	var pieces := {}
	var top := -depth
	var shown := 0
	var total := 0
	var order: Array = []
	for ti in TIERS.size():
		var tier := TIERS[ti]
		var count := int(state.get(tier, 0))
		total += count
		for j in shown_for(count):
			order.append([(float(j) + 0.5) * float(TIER_SPREAD[tier]), ti, j])
	order.sort_custom(func(a: Array, b: Array) -> bool:
		return float(a[0]) < float(b[0]) if not is_equal_approx(float(a[0]), float(b[0])) else int(a[1]) < int(b[1]))
	for entry: Array in order:
		var tier := TIERS[int(entry[1])]
		var j := int(entry[2])
		var size := float(TIER_SCALE[tier])
		var radius := GEM_RADIUS * size
		var g := shown
		var yaw := _rand(g, 1) * TAU
		var axis := Vector2(cos(yaw), -sin(yaw)) * size
		var at := Vector2.ZERO
		var base := INF
		for c in TRIES:
			var spot := pile_spot(g * TRIES + c, half_size)
			var h := -INF
			for along: float in [-0.3, 0.0, 0.3]:
				h = maxf(h, _peak(heights, cols, rows, half_size, spot + axis * along, radius * 0.8))
			if h < base:
				base = h
				at = spot
		var ground := floor_y(at, half_size, depth)
		# Oben liegende Kristalle stehen schräger: der Haufen bekommt eine Krone.
		var tilt := (0.12 + (0.45 if base > ground + 0.25 else 0.0)) * (_rand(g, 2) + 0.5)
		var roll := _rand(g, 3) * PI
		var basis := (Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, tilt) * Basis(Vector3.RIGHT, roll)).scaled(Vector3.ONE * size)
		var lift := (GEM_RADIUS * 0.85 + sin(tilt) * GEM_LENGTH * 0.25) * size
		for along: float in [-0.3, 0.0, 0.3]:
			_stamp(heights, cols, rows, half_size, at + axis * along, radius, base + lift * 1.4)
		top = maxf(top, base + lift * 2.0)
		pieces["%s:%d" % [tier, j]] = {"kind": tier, "xf": Transform3D(basis, Vector3(at.x, base + lift, at.y))}
		shown += 1
	return {"pieces": pieces, "top": top, "shown": shown, "total": total, "depth": depth,
		"overfull": shown >= OVERFULL}

static func _cell_range(c: float, r: float, size: float, count: int) -> Vector2i:
	return Vector2i(clampi(int(floor((c - r + size) / CELL)), 0, count - 1),
		clampi(int(floor((c + r + size) / CELL)), 0, count - 1))

static func _peak(heights: PackedFloat32Array, cols: int, rows: int, half_size: Vector2, at: Vector2, r: float) -> float:
	var xs := _cell_range(at.x, r, half_size.x, cols)
	var zs := _cell_range(at.y, r, half_size.y, rows)
	var best := -INF
	for i in range(xs.x, xs.y + 1):
		for k in range(zs.x, zs.y + 1):
			var p := Vector2((float(i) + 0.5) * CELL - half_size.x, (float(k) + 0.5) * CELL - half_size.y)
			if p.distance_squared_to(at) <= r * r:
				best = maxf(best, heights[i * rows + k])
	return best if best > -INF else -BOWL_DEPTH

static func _stamp(heights: PackedFloat32Array, cols: int, rows: int, half_size: Vector2, at: Vector2, r: float, h: float) -> void:
	var xs := _cell_range(at.x, r, half_size.x, cols)
	var zs := _cell_range(at.y, r, half_size.y, rows)
	for i in range(xs.x, xs.y + 1):
		for k in range(zs.x, zs.y + 1):
			var p := Vector2((float(i) + 0.5) * CELL - half_size.x, (float(k) + 0.5) * CELL - half_size.y)
			if p.distance_squared_to(at) <= r * r:
				heights[i * rows + k] = maxf(heights[i * rows + k], h)

## Fester Pseudo-Zufall (-0.5..0.5) aus Index und Kanal.
static func _rand(a: int, b: int) -> float:
	return fposmod(sin(float(a) * 12.9898 + float(b) * 78.233) * 43758.5453, 1.0) - 0.5

## Ein Topf mit etwa n Kristallen über alle Stufen, gemischt wie die Einzahlung (Proben, Tests).
static func sample_state(n: int) -> Dictionary:
	if n <= 0:
		return {}
	var jackpot := maxi(1, int(n * 0.03))
	var rare := maxi(1, int(n * 0.12))
	return {"crystals": {TIER_PLAIN: maxi(0, n - rare - jackpot), TIER_RARE: rare, TIER_JACKPOT: jackpot}}

# --- Schreiber ---------------------------------------------------------------------------------

## Der EINE Schreiber: setzt die neue Lage. Weich: Neues wartet auf drop (sonst taucht es auf),
## Fortes wartet auf drain/merge (sonst vergeht es), Gebliebenes bleibt liegen.
func seat(state: Dictionary, hard := false) -> void:
	var next := normalize(state)
	if not hard and not _state.is_empty() and next == _state:
		return
	_state = next
	_layout = layout(_state, half)
	_depth_to = float(_layout["depth"])
	if hard:
		settle_hard()
		return
	var pieces: Dictionary = _layout["pieces"]
	for key: String in _visuals.keys():
		var v: Dictionary = _visuals[key]
		if v["mode"] in ["fall", "lift", "drain"]:
			continue
		if not pieces.has(key):
			v["mode"] = "hold"
			v["since"] = _clock
	for key: String in pieces:
		var p: Dictionary = pieces[key]
		if _visuals.has(key) and _visuals[key]["mode"] not in ["lift", "drain", "hold"]:
			_visuals[key]["to"] = p["xf"]
			continue
		if _visuals.has(key):
			_disembody(_visuals[key])
		_visuals[key] = {"kind": p["kind"], "to": p["xf"], "from": Transform3D(),
			"mode": "pending", "t0": _clock, "dur": 0.0, "since": _clock}
	_busy = true
	_write_all()

## Der harte Weg: alles steht im Endzustand, keine Fahrt schuldet etwas.
func settle_hard() -> void:
	var pieces: Dictionary = _layout.get("pieces", {})
	for key: String in _visuals:
		_disembody(_visuals[key])
	_visuals.clear()
	_depth_to = float(_layout.get("depth", BOWL_DEPTH))
	_depth = _depth_to
	_write_floor()
	for key: String in pieces:
		var p: Dictionary = pieces[key]
		_visuals[key] = {"kind": p["kind"], "to": p["xf"], "from": Transform3D(),
			"mode": "rest", "t0": 0.0, "dur": 0.0, "since": 0.0}
		# Hart gelegte Kristalle schlafen an ihrem Platz, bis etwas sie weckt.
		if _live():
			_embody(key, p["xf"]).sleeping = true
	_awake_for = 0.0
	_merge = {}
	_opening = {}
	_shatter = {}
	_pulse = -100.0
	_glints.clear()
	_dim = _dim_to
	_cover = _cover_to
	_busy = false
	_write_all()
	_write_glass()

## EINZAHLEN je Beleg (GameRun: {added}): die wartenden Kristalle rollen aus dem Einlauf und
## fallen in die Schale. Mehrere Rufe staffeln sich. Rückgabe = Dauer bis zum letzten Aufschlag.
func drop(receipt: Dictionary = {}) -> float:
	var start := maxf(_clock, _last_drop + DROP_STAGGER)
	_last_drop = start
	var claimed := _claim("") if not receipt.has("added") else _claim_counts(receipt)
	var mouth := inlet_point()
	var end := start
	var gap := LIVE_STAGGER if _live() else PIECE_STAGGER
	for i in claimed.size():
		var v: Dictionary = _visuals[claimed[i]]
		var seed := hash(claimed[i])
		var to: Transform3D = v["to"]
		var jitter := Vector3(-0.5, _rand(seed, 3) * INLET_HIGH * 0.2, _rand(seed, 4) * INLET_HALF_Z * 0.8)
		var spin := Basis(Vector3(_rand(seed, 5), 0.4, _rand(seed, 6)).normalized(), _rand(seed, 7) * 3.0)
		v["from"] = Transform3D(spin * to.basis, mouth + jitter)
		v["mode"] = "fall"
		v["t0"] = start + gap * float(i)
		v["dur"] = FALL_TIME
		v["lane"] = i
		end = maxf(end, float(v["t0"]) + FALL_TIME)
	_last_drop = maxf(_last_drop, end - FALL_TIME - DROP_STAGGER + gap)
	var added: Dictionary = receipt.get("added", {})
	for key: Variant in added:
		if int(added[key]) > 0:
			_glints[tier_of(String(key))] = end - FALL_TIME * 0.3
	_busy = true
	return end - _clock

## Die wartenden Stücke eines gemischten Belegs: je Stufe so viele, wie er brachte (die ältesten zuerst).
func _claim_counts(receipt: Dictionary) -> Array[String]:
	var wanted := {}
	var added: Dictionary = receipt.get("added", {})
	for key: Variant in added:
		var tier := tier_of(String(key))
		wanted[tier] = int(wanted.get(tier, 0)) + int(added[key])
	var out: Array[String] = []
	for kind: String in wanted:
		var keys := _claim(kind)
		out.append_array(keys.slice(0, maxi(int(wanted[kind]), 0)))
	return out

## Welche wartenden Kristalle dieser Beleg bringt (ohne Stufe: alle).
func _claim(kind: String) -> Array[String]:
	var out: Array[String] = []
	for key: String in _visuals:
		var v: Dictionary = _visuals[key]
		if v["mode"] == "pending" and (kind == "" or v["kind"] == kind):
			out.append(key)
	out.sort_custom(func(a: String, b: String) -> bool: return int(a.get_slice(":", 1)) < int(b.get_slice(":", 1)))
	return out

## FUMBLE: die verlorenen Kristalle rutschen in den Abfluss (lost = Stufe -> Zahl, nur für Stufen ohne
## sichtbaren Wechsel, z. B. am Deckel). Rückgabe = Dauer.
func drain(lost: Dictionary = {}) -> float:
	var t0 := _clock
	var lost_tiers := {}
	for key: Variant in lost:
		var tier := tier_of(String(key))
		lost_tiers[tier] = int(lost_tiers.get(tier, 0)) + int(lost[key])
	var leavers := _leavers(lost_tiers)
	leavers.sort()
	for i in leavers.size():
		var v: Dictionary = _visuals[leavers[i]]
		v["from"] = _eval(v)
		_disembody(v)
		v["mode"] = "drain"
		v["t0"] = t0 + SHATTER_STAGGER * float(i) / maxf(1.0, float(leavers.size()))
		v["dur"] = DRAIN_TIME
	_shatter = {"t0": t0}
	_wake()
	_busy = true
	return SHATTER_END

## VERSCHMELZEN nach dem Boss-Sieg: das Glas fährt auf, die Kristalle, die seat schon als fort gemeldet
## hat (sonst alle liegenden), steigen gestaffelt aus der Schale und ziehen über der Mitte zu EINEM
## Punkt (merge_world); dort meldet merged. Rückgabe = Dauer.
func merge() -> float:
	var t0 := _clock
	var leavers := _held()
	if leavers.is_empty():
		for key: String in _visuals:
			if _visuals[key]["mode"] in ["rest", "pop", "fall"]:
				leavers.append(key)
	for key in leavers:
		var v: Dictionary = _visuals[key]
		v["from"] = _eval(v)
		_disembody(v)
		v["mode"] = "lift"
		v["t0"] = t0 + (_rand(hash(key), 11) + 0.5) * MERGE_STAGGER
		v.erase("reborn")
	_merge = {"t0": t0, "done": false}
	_wake()
	_busy = true
	return MERGE_END

## Wo das Licht des Verschmelzens steht (Welt).
func merge_world() -> Vector3:
	return to_global(MERGE_POINT)

## Der Abfluß in der Mitte des Bodens (Welt): dorthin fällt, was durch das Glas geht.
func drain_world() -> Vector3:
	return to_global(Vector3(0.0, -_depth + 0.4, 0.0))

## Das Glas fährt für seconds auf (die nicht gewählten Haufen fallen hindurch).
func open_glass(seconds: float) -> void:
	_opening = {"t0": _clock, "dur": maxf(seconds, MERGE_GLASS * 2.0)}
	_busy = true

func merging() -> bool:
	return not _merge.is_empty()

## Der Faktor steigt: Haufen und Messing pulsen einmal weiß.
func pulse() -> float:
	_pulse = _clock
	_busy = true
	return PULSE_TIME

## Die Kristalle, die gehen: was seat schon als fort gemeldet hat; fehlt eine Stufe dort, die
## obersten ihres Haufens im gewünschten Anteil (sie kehren danach zurück).
func _leavers(wanted: Dictionary) -> Array[String]:
	var out := _held()
	var held_kinds := {}
	for key in out:
		held_kinds[_visuals[key]["kind"]] = true
	for kind: String in wanted:
		if held_kinds.has(kind) or int(wanted[kind]) <= 0:
			continue
		var keys: Array[String] = []
		for key: String in _visuals:
			var v: Dictionary = _visuals[key]
			if v["kind"] == kind and v["mode"] in ["rest", "pop", "fall", "pending"]:
				keys.append(key)
		keys.sort_custom(func(a: String, b: String) -> bool: return int(a.get_slice(":", 1)) > int(b.get_slice(":", 1)))
		var total := maxi(int(_state.get(kind, 0)) + int(wanted[kind]), 1)
		var n := mini(keys.size(), maxi(1, int(round(float(keys.size()) * float(wanted[kind]) / float(total)))))
		for i in n:
			_visuals[keys[i]]["reborn"] = true
			out.append(keys[i])
	return out

func _held() -> Array[String]:
	var out: Array[String] = []
	for key: String in _visuals:
		if _visuals[key]["mode"] == "hold":
			out.append(key)
	return out

## Gedimmt, solange Würfel liegen (0..1); übervoll dunkler. Weich nachgeführt.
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

# --- Abfragen (Tests) ---------------------------------------------------------------------------

func state() -> Dictionary:
	return _state.duplicate()

func shown_count(tier := "") -> int:
	var n := 0
	for key: String in _visuals:
		var v: Dictionary = _visuals[key]
		if v["mode"] not in ["drain", "lift", "hold", "pending"] and (tier == "" or v["kind"] == tier):
			n += 1
	return n

## Wie viele Kristalle gerade zum Licht aufsteigen.
func rising_count() -> int:
	var n := 0
	for key: String in _visuals:
		if String(_visuals[key].get("mode", "")) == "lift":
			n += 1
	return n

## Wie viele Kristalle gerade zum Abfluss rutschen.
func draining_count() -> int:
	var n := 0
	for key: String in _visuals:
		if String(_visuals[key].get("mode", "")) == "drain":
			n += 1
	return n

## key -> Körper-lokale Lage, wie sie gerade steht.
func pieces() -> Dictionary:
	var out := {}
	for key: String in _visuals:
		out[key] = _eval(_visuals[key])
	return out

func target_pieces() -> Dictionary:
	var out := {}
	var pieces_now: Dictionary = _layout.get("pieces", {})
	for key: String in pieces_now:
		out[key] = pieces_now[key]["xf"]
	return out

func animating() -> bool:
	return _busy

func veil() -> float:
	return _veil()

func glow_of(tier: String) -> float:
	var material: ShaderMaterial = _gem_materials.get(tier_of(tier))
	return float(material.get_shader_parameter("glow")) if material != null else 0.0

func glass_gap() -> Rect2:
	var r := _gap_rect()
	return Rect2(r.x, r.y, r.z - r.x, r.w - r.y)

# --- Lauf ---------------------------------------------------------------------------------------

func _process(delta: float) -> void:
	if _busy:
		tick(delta)

## Ein Zeitschritt (auch für Tests).
func tick(delta: float) -> void:
	_clock += delta
	_dim = move_toward(_dim, _dim_to, delta * DIM_RATE)
	_cover = move_toward(_cover, _cover_to, delta * DIM_RATE)
	var still := is_equal_approx(_dim, _dim_to) and is_equal_approx(_cover, _cover_to)
	if not _merge.is_empty():
		still = _tick_merge() and still
	if not _opening.is_empty():
		if _clock - float(_opening["t0"]) >= float(_opening["dur"]):
			_opening = {}
		else:
			still = false
	if not _shatter.is_empty():
		if _clock - float(_shatter["t0"]) >= SHATTER_END:
			_shatter = {}
		else:
			still = false
	if _clock - _pulse < PULSE_TIME:
		still = false
	for kind: String in _glints.keys():
		if _clock - float(_glints[kind]) > PULSE_TIME:
			_glints.erase(kind)
		else:
			still = false
	var live := _live()
	if not is_equal_approx(_depth, _depth_to):
		_depth = move_toward(_depth, _depth_to, delta * SINK_RATE)
		_write_floor()
		_wake()
		still = false
	var awake := false
	var falling := false
	for key: String in _visuals.keys():
		var v: Dictionary = _visuals[key]
		if v.has("body"):
			_keep_inside(v)
		match v["mode"]:
			"pending":
				still = false
				if _clock - float(v["since"]) > PENDING_HOLD:
					# Was niemand einzahlt, rollt von selbst aus dem Einlauf.
					v["mode"] = "fall" if live else "pop"
					v["t0"] = _clock
					v["lane"] = absi(hash(key))
			"hold":
				still = false
				if _clock - float(v["since"]) > LEAVE_HOLD:
					_disembody(v)
					_visuals.erase(key)
			"fall" when live:
				still = false
				falling = true
				if not v.has("body"):
					if _clock >= float(v["t0"]):
						_spawn(key)
				elif (v["body"] as RigidBody3D).sleeping or _clock > float(v["t0"]) + FALL_MAX:
					v["mode"] = "rest"
			"rest":
				if v.has("body") and not (v["body"] as RigidBody3D).sleeping:
					awake = true
			"pop", "fall":
				still = false
				if _clock >= float(v["t0"]) + maxf(float(v["dur"]), POP_TIME if v["mode"] == "pop" else 0.0):
					v["mode"] = "rest"
					if live:
						_embody(key, v["to"])
			"drain":
				still = false
				if _clock >= float(v["t0"]) + DRAIN_TIME:
					_end_leaver(key)
			"lift":
				still = false
				if _merge.is_empty() or _clock >= float(_merge["t0"]) + MERGE_GATHER.y:
					_end_leaver(key)
	# Ein Haufen, der nicht zur Ruhe kommt, wird nach SETTLE_MAX schlafen gelegt.
	if awake and not falling:
		_awake_for += delta
		if _awake_for > SETTLE_MAX:
			for key: String in _visuals:
				if _visuals[key].has("body"):
					(_visuals[key]["body"] as RigidBody3D).sleeping = true
			awake = false
	if not awake or falling:
		_awake_for = 0.0 if not awake else _awake_for
	if awake:
		still = false
	_write_all()
	_write_glass()
	if still:
		_busy = false

## Ein gegangener Kristall: fort, oder (Deckel) gleich wieder aufgetaucht.
func _end_leaver(key: String) -> void:
	var v: Dictionary = _visuals[key]
	if bool(v.get("reborn", false)) and (_layout["pieces"] as Dictionary).has(key):
		v.erase("reborn")
		v["mode"] = "fall" if _live() else "pop"
		v["to"] = (_layout["pieces"] as Dictionary)[key]["xf"]
		v["t0"] = _clock + 0.35
		v["dur"] = 0.0
		v["lane"] = absi(hash(key))
	else:
		_visuals.erase(key)

# --- Körper ---------------------------------------------------------------------------------------

func _live() -> bool:
	return physical and is_inside_tree()

func _embody(key: String, xf: Transform3D, velocity := Vector3.ZERO, spin := Vector3.ZERO) -> RigidBody3D:
	var v: Dictionary = _visuals[key]
	_disembody(v)
	if _gem_grip == null:
		_gem_grip = PhysicsMaterial.new()
		_gem_grip.friction = 0.5
		_gem_grip.bounce = 0.25
	var body := RigidBody3D.new()
	body.collision_layer = PHYS_LAYER
	body.collision_mask = PHYS_LAYER
	body.gravity_scale = GRAVITY / maxf(float(ProjectSettings.get_setting("physics/3d/default_gravity", 9.8)), 0.01)
	body.physics_material_override = _gem_grip
	body.continuous_cd = true
	body.linear_damp = 0.05
	body.angular_damp = 0.6
	var hull := CollisionShape3D.new()
	hull.shape = gem_shape(String(v["kind"]))
	body.add_child(hull)
	body.transform = Transform3D(xf.basis.orthonormalized(), xf.origin)
	body.linear_velocity = velocity
	body.angular_velocity = spin
	add_child(body)
	v["body"] = body
	return body

func _disembody(v: Dictionary) -> void:
	if not v.has("body"):
		return
	v["to"] = _body_xf(v)
	(v["body"] as RigidBody3D).queue_free()
	v.erase("body")

func _body_xf(v: Dictionary) -> Transform3D:
	var xf := (v["body"] as RigidBody3D).transform
	var grow := 1.0
	if v.has("born"):
		grow = clampf((_clock - float(v["born"])) / MATERIALIZE_TIME, 0.05, 1.0)
		if grow >= 1.0:
			v.erase("born")
	return Transform3D(xf.basis.scaled_local(Vector3.ONE * float(TIER_SCALE[v["kind"]]) * grow), xf.origin)

## Der Kristall rollt aus dem Einlauf: auf seiner Bahn, längs voran.
func _spawn(key: String) -> void:
	var v: Dictionary = _visuals[key]
	var seed := hash(key)
	var lane := int(v.get("lane", 0)) % LANES
	var launch := inlet_launch(lane, seed)
	var velocity: Vector3 = launch[1] * SPAWN_SPEED * (1.0 + _rand(seed, 4) * 0.4)
	var spin := Vector3(_rand(seed, 6), _rand(seed, 7), _rand(seed, 8)) * 8.0
	# Längs voran aus Schlitz und Düse; die Naht läßt sie quer entstehen.
	var lie := Basis(Vector3.UP, PI * 0.5) if inlet_style == INLET_SEAM else Basis()
	_embody(key, Transform3D(lie * Basis(Vector3.RIGHT, _rand(seed, 9) * TAU), launch[0]), velocity, spin)
	if inlet_style == INLET_SEAM:
		v["born"] = _clock

## Ein Körper, der die Grube verläßt, kehrt an seinen Platz der Lage zurück.
func _keep_inside(v: Dictionary) -> void:
	var body: RigidBody3D = v["body"]
	var at := body.position
	if at.y > -_depth - 3.0 and at.y < RIM and rho_of(Vector2(at.x, at.z), half) < 1.05:
		return
	var to: Transform3D = v["to"]
	body.linear_velocity = Vector3.ZERO
	body.angular_velocity = Vector3.ZERO
	body.transform = Transform3D(to.basis.orthonormalized(), Vector3(to.origin.x, maxf(to.origin.y, -_depth + 1.0), to.origin.z))

func _wake() -> void:
	for key: String in _visuals:
		if _visuals[key].has("body"):
			(_visuals[key]["body"] as RigidBody3D).sleeping = false
	_busy = true

## Wie tief der Boden gerade liegt (Tests).
func floor_depth() -> float:
	return _depth

## Wie viele Kristalle einen Körper haben (Tests).
func body_count() -> int:
	var n := 0
	for key: String in _visuals:
		if _visuals[key].has("body"):
			n += 1
	return n

func _tick_merge() -> bool:
	var t := _clock - float(_merge["t0"])
	if t >= MERGE_GATHER.y and not bool(_merge["done"]):
		_merge["done"] = true
		merged.emit()
	if t >= MERGE_END:
		_merge = {}
		return true
	return false

static func _ease(u: float) -> float:
	u = clampf(u, 0.0, 1.0)
	return u * u * (3.0 - 2.0 * u)

## Wo ein Kristall JETZT steht (Körper-lokal); verborgen = winzig.
func _eval(v: Dictionary) -> Transform3D:
	var to: Transform3D = v["to"]
	var t := _clock - float(v["t0"])
	if v.has("body"):
		return _body_xf(v)
	match v["mode"]:
		"rest", "hold":
			return to
		"pending":
			return _hidden(to)
		"pop":
			if t < 0.0:
				return _hidden(to)
			var s := lerpf(0.2, 1.0, _ease(t / POP_TIME))
			return Transform3D(to.basis.scaled_local(Vector3.ONE * s), to.origin)
		"fall":
			if t < 0.0 or _live():
				return _hidden(to)
			var from: Transform3D = v["from"]
			var u := clampf(t / float(v["dur"]), 0.0, 1.0)
			var at := from.origin.lerp(to.origin, u)
			at.y = lerpf(from.origin.y, to.origin.y, u * u)
			var basis := from.basis.orthonormalized().slerp(to.basis.orthonormalized(), u)
			return Transform3D(basis.scaled_local(Vector3.ONE * lerpf(0.6, 1.0, clampf(u * 3.0, 0.0, 1.0))), at)
		"drain":
			var lying: Transform3D = v.get("from", to)
			if t < 0.0:
				return lying
			var u := clampf(t / DRAIN_TIME, 0.0, 1.0)
			var slide := _ease(minf(u / 0.7, 1.0))
			var sink := _ease(maxf(u - 0.7, 0.0) / 0.3)
			var at := lying.origin.lerp(Vector3(0.0, -_depth + 0.4, 0.0), slide)
			at.y -= 1.6 * sink
			return Transform3D(lying.basis.scaled_local(Vector3.ONE * maxf(1.0 - 0.85 * sink, 0.001)), at)
		"lift":
			# Steigen nach eigener Staffel, Zusammenziehen für alle zugleich (in einer Spirale).
			var from: Transform3D = v.get("from", to)
			var rise := _ease(inverse_lerp(MERGE_LIFT.x, MERGE_LIFT.y, t))
			var gather := _ease(inverse_lerp(MERGE_GATHER.x, MERGE_GATHER.y, _clock - float(_merge.get("t0", _clock))))
			var up := Vector3(from.origin.x, LIFT_TOP, from.origin.z)
			var at := from.origin.lerp(up, rise)
			var swirl := (up - MERGE_POINT).rotated(Vector3.UP, gather * 2.4) * (1.0 - gather)
			at = at.lerp(MERGE_POINT + swirl, gather)
			var spin := Basis(Vector3.UP, rise * 2.0 + gather * 4.0)
			return Transform3D((spin * from.basis).scaled_local(Vector3.ONE * maxf(1.0 - gather * 0.85, 0.001)), at)
	return to

static func _hidden(xf: Transform3D) -> Transform3D:
	return Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), xf.origin)

func _veil() -> float:
	var full := VEIL_FULL if bool(_layout.get("overfull", false)) else VEIL_DICE
	return lerpf(lerpf(VEIL_IDLE, full, _dim), 1.0, _cover)

## Offene Scheibe (Körper-lokal x0, z0, x1, z1): nur beim Verschmelzen.
func _gap_rect() -> Vector4:
	if not _merge.is_empty():
		var t := _clock - float(_merge["t0"])
		var w := half.y * _ease(t / MERGE_GLASS) * (1.0 - _ease(inverse_lerp(MERGE_CLOSE.x, MERGE_CLOSE.y, t)))
		if w > 0.01:
			return Vector4(-half.x - 0.2, -w, half.x + 0.2, w)
		return Vector4()
	if not _opening.is_empty():
		var t := _clock - float(_opening["t0"])
		var end := float(_opening["dur"])
		var w := half.y * _ease(t / MERGE_GLASS) * (1.0 - _ease(inverse_lerp(end - MERGE_GLASS, end, t)))
		if w > 0.01:
			return Vector4(-half.x - 0.2, -w, half.x + 0.2, w)
	return Vector4()

func _alarm() -> float:
	if _shatter.is_empty():
		return 0.0
	var t := _clock - float(_shatter["t0"])
	return _ease(t / 0.12) * (1.0 - _ease(inverse_lerp(SHATTER_END - 0.4, SHATTER_END, t)))

func _pulse_amount() -> float:
	var t := _clock - _pulse
	if t < 0.0 or t >= PULSE_TIME:
		return 0.0
	return sin(PI * t / PULSE_TIME)

func _write_glass() -> void:
	var alarm := _alarm()
	var pulse_now := _pulse_amount()
	_ring_material.albedo_color = (RING_COLOR * 0.75).lerp(PULSE_COLOR, pulse_now * 0.8).lerp(ALARM, alarm)
	for tier in TIERS:
		var glint := 0.0
		if _glints.has(tier):
			var t := _clock - float(_glints[tier])
			glint = sin(PI * clampf(t / PULSE_TIME, 0.0, 1.0)) if t >= 0.0 else 0.0
		(_gem_materials[tier] as ShaderMaterial).set_shader_parameter("glow", pulse_now * 1.2 + glint * 0.8)
	if _glass_skin == null:
		return
	_glass_skin.set_shader_parameter("veil", _veil())
	var g := _gap_rect()
	if g.z > g.x:
		var a := to_global(Vector3(g.x, 0.0, g.y))
		var b := to_global(Vector3(g.z, 0.0, g.w))
		g = Vector4(minf(a.x, b.x), minf(a.z, b.z), maxf(a.x, b.x), maxf(a.z, b.z))
	_glass_skin.set_shader_parameter("gap_rect", g)
	if _field != null:
		_field.visible = g.z <= g.x  # offen steigen die Kristalle durch, da steht kein Feld
	var lo := to_global(Vector3(-half.x, 0.0, -half.y))
	var hi := to_global(Vector3(half.x, 0.0, half.y))
	_glass_skin.set_shader_parameter("well_rect", Vector4(lo.x, lo.z, hi.x, hi.z))
	var rim := ALARM if alarm >= pulse_now else PULSE_COLOR
	_glass_skin.set_shader_parameter("rim_color", Color(rim.r, rim.g, rim.b, maxf(alarm, pulse_now * 0.5) * 0.65))

## Schwärme aus _visuals.
func _write_all() -> void:
	var per_tier := {}
	for tier in TIERS:
		per_tier[tier] = [] as Array[Transform3D]
	for key: String in _visuals:
		var v: Dictionary = _visuals[key]
		(per_tier[v["kind"]] as Array[Transform3D]).append(_eval(v))
	for tier in TIERS:
		var multi: MultiMesh = (_multis[tier] as MultiMeshInstance3D).multimesh
		var list: Array[Transform3D] = per_tier[tier]
		if multi.instance_count < list.size():
			multi.instance_count = list.size() + 16
		for i in list.size():
			multi.set_instance_transform(i, list[i])
		multi.visible_instance_count = list.size()
