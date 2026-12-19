class_name PotFloorBody
extends Node3D
## Der TOPF unter dem GLASBODEN der Wurfgrube (docs/plan_topf_kristalle.md): das Glas trägt das Bild
## der Anzeige (sunk_floor_skin). Im Schacht liegt ein Graphit-Rahmen mit Gold-Einlage auf Tischhöhe; darin ist die
## Grube EINE runde Filzmulde: sie fällt vom Rahmen als Kehle durchs Glas bis zu ihrem tiefsten
## Punkt, nirgends eben; dort liegt EIN Haufen, in dem sich die Kristalle aller Sorten mischen. Lokal: Ursprung = Mitte
## der Glasfläche, +X Bild-oben, +Z Bild-rechts. Der Haufen ist eine reine Funktion des Zustands
## (layout), nur sein Weg dorthin ist Zeremonie.

## Die Stücke stehen über dem Glas: jetzt starten Lichter und Körper (item_world).
signal released

const KIND_MONEY := "money"
const KIND_ENERGY := "energy"
const KIND_GOODS := "goods"
## Sorten der Kristalle in Lege-Folge.
const CRYSTAL_KINDS: Array[String] = [KIND_MONEY, KIND_ENERGY, KIND_GOODS]
const KINDS: Array[String] = CRYSTAL_KINDS

## Sichtbare Kristalle je Sorte: bis FULL_FROM einer je Kristall, darüber wächst der Haufen mit der Wurzel.
const FULL_FROM := 20
const KIND_CAP := 70
const CAP := KIND_CAP * 3
const PIECE_CAP := 5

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
## Der Rahmen liegt RAIL_LIFT über der Tischfläche, knapp unter dem Deckel der Fassung.
const RAIL_LIFT := 0.2
## Die Schale: Rand auf dem Rahmen (RIM über dem Glas), tiefster Punkt BOWL_DEPTH unter dem Glas.
const RIM := DicePit.FLOOR_DROP + RAIL_LIFT
const BOWL_DEPTH := 14.0
## Profil 1 - (1 - rho^P)^(1/P): senkrecht am Rand, waagrecht nur im tiefsten Punkt.
const BOWL_POWER := 1.25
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

## NEHMEN: Glas auf, die umgewandelten Kristalle steigen aus der Schale, laufen je Sorte zusammen
## und werden zu Stücken.
const TAKE_GLASS := 0.5
const TAKE_LIFT := Vector2(0.25, 0.95)
const TAKE_MERGE := Vector2(0.95, 1.3)
const TAKE_RELEASE := 1.45
const TAKE_SINK := Vector2(1.7, 2.2)
const TAKE_END := 2.4
## So hoch über dem Glas laufen sie zusammen.
const LIFT_TOP := 0.9

## FUMBLE: die Kristalle reißen auf und zerspringen in Splitter.
const CRACK_TIME := 0.14
const SHATTER_STAGGER := 0.25
const SHARD_TIME := 0.75
const SHARDS := 5
const SHATTER_END := 1.3

const PULSE_TIME := 0.9

const FELT_COLOR := Color(0.06, 0.46, 0.22)
## Der Filz ist in FLUTES Riefen geteilt, die zum tiefsten Punkt laufen: sie tragen die Tiefe.
const FLUTES := 48.0
const FLUTE_DARK := 0.5
const FRAME_COLOR := Color(0.075, 0.08, 0.095)
const INLAY_COLOR := Color(0.85, 0.62, 0.2)
## Das Kraftfeld über der Mulde: dasselbe Glas wie der Schirm der Wett-Gruben.
const FIELD_COLOR := LiftShaftView.GLOW_COLOR
const FIELD_ALPHA := LiftShaftView.COVER_ALPHA
const FIELD_DROP := 0.03
## Der EINLAUF: ein Schlitz in der oberen Wand, so tief unter dem Glas, so breit.
const INLET_Y := -2.6
const INLET_HALF_Z := 2.9
const INLET_HIGH := 1.0
## Der Goldring kurz über dem tiefsten Punkt.
const BOTTOM_RING_Y := -12.6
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

var half := Vector2(7.6, 14.28)
var _frame := Rect2()
var _field: MeshInstance3D
var _glass: MeshInstance3D
var _glass_skin: ShaderMaterial
var _state: Dictionary = {}
var _layout: Dictionary = {}
## key -> {kind, to (Deck-lokal), from, mode, t0, dur, since, reborn}
var _visuals: Dictionary = {}
var _shards: Array[Dictionary] = []
var _clock := 0.0
var _multis: Dictionary = {}
var _piece_multis: Dictionary = {}
var _gem_materials: Dictionary = {}
var _ring_material: StandardMaterial3D
var _dim := 0.0
var _dim_to := 0.0
var _cover := 0.0
var _cover_to := 0.0
var _last_drop := -100.0
var _take := {}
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
	_piece_multis.clear()
	_gem_materials.clear()
	_visuals.clear()
	_shards.clear()
	_glass = MeshInstance3D.new()
	_glass.name = "PitFloor"
	var plane := PlaneMesh.new()
	plane.size = Vector2(half.x, half.y) * 2.0 + Vector2.ONE * 0.2
	_glass.mesh = plane
	_glass.material_override = skin
	_glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_glass)
	_build_bowl()
	for kind in KINDS:
		_multis[kind] = _make_gems(kind)
		_piece_multis[kind] = _make_pieces(kind)
	_state = normalize({})
	_layout = layout(_state, half)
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
		_flat("Einlage", contour_mesh(half, 1.075, 1.09, RIM + 0.006), StationParts.lit(INLAY_COLOR))
	_ring_material = StationParts.lit(RING_COLOR * 0.75)
	_trim("Messinglippe", rim_points(half), [Vector2(-0.14, RIM + 0.005), Vector2(-0.11, RIM + 0.06),
		Vector2(0.05, RIM + 0.06), Vector2(0.1, RIM - 0.05)])
	_flat("Glaskante", trim_mesh(rim_points(half * glass_share()), [Vector2(-0.06, 0.02), Vector2(0.05, 0.02)]),
		StationParts.lit(FIELD_COLOR * 0.9))
	var low := rho_at(BOTTOM_RING_Y)
	_flat("Goldring", contour_mesh(half, low - 0.012, low + 0.012, 0.0, 0.03), StationParts.lit(INLAY_COLOR))
	_build_field()
	_build_inlet()

func _flat(part: String, mesh: Mesh, material: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = part
	node.mesh = mesh
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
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
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in points.size():
		var b := points[(i + 1) % points.size()]
		for p: Vector2 in [Vector2.ZERO, points[i], b]:
			st.set_normal(Vector3.UP)
			st.add_vertex(Vector3(p.x, -FIELD_DROP, p.y))
	_field = _flat("Kraftfeld", st.commit(), glass)

## Der Einlauf in der oberen Wand: Messingkasten, dunkler Mund, Lichtleiste, Rampe.
func _build_inlet() -> void:
	var wall := inlet_point().x
	var brass := StationParts.steel(RING_COLOR, 0.3)
	var wide := INLET_HALF_Z * 2.0
	StationParts.box(self, "Einlauf", Vector3(1.5, INLET_HIGH + 0.4, wide + 0.5), Vector3(wall + 0.45, INLET_Y, 0.0), brass)
	StationParts.box(self, "Mund", Vector3(0.06, INLET_HIGH, wide), Vector3(wall - 0.31, INLET_Y, 0.0), StationParts.lit(Color(0.01, 0.01, 0.012)))
	StationParts.box(self, "Lichtleiste", Vector3(0.05, 0.09, wide - 0.3), Vector3(wall - 0.35, INLET_Y + INLET_HIGH * 0.5 - 0.1, 0.0), StationParts.lit(INLAY_COLOR))
	StationParts.box(self, "Rampe", Vector3(1.0, 0.1, wide + 0.5), Vector3(wall - 0.75, INLET_Y - INLET_HIGH * 0.5 - 0.12, 0.0), brass)

## Der Mund des Einlaufs (Körper-lokal): Mitte des Schlitzes an der oberen Wand.
func inlet_point() -> Vector3:
	return Vector3(half.x * rho_at(INLET_Y), INLET_Y, 0.0)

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

## Die Stücke, zu denen Kristalle beim NEHMEN werden: Chip, Elko, Riegel.
func _make_pieces(kind: String) -> MultiMeshInstance3D:
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	var node := MultiMeshInstance3D.new()
	node.name = "Stuecke_" + kind
	match kind:
		KIND_MONEY:
			ChipStackView._ensure_resources()
			multi.mesh = ChipStackView._chip_mesh
			node.material_override = ChipStackView._materials.get(5, ChipStackView._materials[1])
		KIND_ENERGY:
			multi.mesh = elko_mesh()
		_:
			var box := BoxMesh.new()
			box.size = Vector3(StampStick.LENGTH * 0.6, StampStick.THICK, StampStick.WIDTH)
			multi.mesh = box
			node.material_override = StationParts.lit(gem_tint(kind))
	multi.instance_count = PIECE_CAP
	multi.visible_instance_count = 0
	node.multimesh = multi
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node

static var _gem_shader_res: Shader
static var _felt_shader_res: Shader
static var _gem: ArrayMesh
static var _elko: ArrayMesh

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
		if RIM - (RIM + BOWL_DEPTH) * pow(1.0 - pow(mid, BOWL_POWER), 1.0 / BOWL_POWER) < y:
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

## Das Material eines Kristalls seiner Sorte (auch für die Proben an der Zählleiste).
static func gem_material(kind: String) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = _gem_shader()
	material.set_shader_parameter("tint", gem_tint(kind))
	return material

# --- Die Schale (rein) -----------------------------------------------------------------------------

## Wie weit außen ein Punkt liegt: 0 im tiefsten Punkt, 1 auf dem Rand. Jede Höhenlinie ist das Oval der Mulde.
static func rho_of(at: Vector2, half_size: Vector2) -> float:
	var p := at.abs() / half_size
	return pow(pow(p.x, DicePit.OPEN_POWER) + pow(p.y, DicePit.OPEN_POWER), 1.0 / DicePit.OPEN_POWER)

## Höhe des Filzes über dem Glas (unter dem Glas negativ); außerhalb des Rands die Tischhöhe.
static func floor_y(at: Vector2, half_size: Vector2) -> float:
	var rho := rho_of(at, half_size)
	if rho >= 1.0:
		return RIM
	return RIM - (RIM + BOWL_DEPTH) * pow(1.0 - pow(rho, BOWL_POWER), 1.0 / BOWL_POWER)

## Der Anteil des Rands, auf dem der Filz das Glas schneidet: außerhalb liegt die Kehle über dem Glas.
static func glass_share() -> float:
	return pow(1.0 - pow(RIM / (RIM + BOWL_DEPTH), BOWL_POWER), 1.0 / BOWL_POWER)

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

## Die Schale als EIN Netz: Ringe verkleinerter Ränder bis zum tiefsten Punkt.
static func bowl_mesh(half_size: Vector2) -> ArrayMesh:
	var rim := rim_points(half_size)
	var n := rim.size()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_bowl_vertex(st, Vector2.ZERO, half_size)
	for i in range(1, BOWL_RINGS + 1):
		var s := 1.0 - pow(1.0 - float(i) / float(BOWL_RINGS), 1.8)
		for p in rim:
			_bowl_vertex(st, p * s, half_size)
	for k in n:
		for index: int in [0, 1 + k, 1 + (k + 1) % n]:
			st.add_index(index)
	for i in range(1, BOWL_RINGS):
		var a := 1 + (i - 1) * n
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

## Die Farbe der Sorte, gedämpft unter die Bloom-Schwelle; nur Pulse gehen darüber.
static func gem_tint(kind: String) -> Color:
	var c := PotReadoutView.tint(kind)
	var top := maxf(c.r, maxf(c.g, c.b))
	if top > 1.0:
		c = Color(c.r / top, c.g / top, c.b / top)
	return Color(c.r * 0.92, c.g * 0.92, c.b * 0.92, 1.0)

## Ein liegender Elko (Maße von ElkoBody) in Energie-Violett, als EIN Netz; Achse längs +Z.
static func elko_mesh() -> ArrayMesh:
	if _elko != null:
		return _elko
	var lit := StationParts.lit(Color(0.62, 0.42, 0.98))
	var crimp := StationParts.steel(Color(0.16, 0.17, 0.22), 0.3)
	var legs := StationParts.steel(Color(0.5, 0.53, 0.6), 0.2)
	var along := Basis(Vector3.RIGHT, PI * 0.5)
	var r := ElkoBody.CRIMP_DIAMETER * 0.5
	var parts: Array = [
		[_cyl(ElkoBody.CAN_DIAMETER * 0.5, ElkoBody.CAN_LENGTH, 12), Transform3D(along, Vector3(0, r, 0)), lit],
		[_cyl(r, ElkoBody.CRIMP_HEIGHT, 12),
			Transform3D(along, Vector3(0, r, ElkoBody.CAN_LENGTH * 0.5 - ElkoBody.CRIMP_HEIGHT * 0.5 + ElkoBody.CRIMP_PROUD)), crimp]]
	for side: float in [-1.0, 1.0]:
		parts.append([_cyl(ElkoBody.LEG_RADIUS, ElkoBody.LEG_REACH, 6),
			Transform3D(along, Vector3(side * ElkoBody.LEG_SPREAD * 0.5, r - 0.05, ElkoBody.CAN_LENGTH * 0.5 + ElkoBody.LEG_REACH * 0.5)), legs])
	_elko = merged(parts)
	return _elko

## Teile [Mesh, Transform3D, Material] zu EINEM Netz, je Material eine Fläche.
static func merged(parts: Array) -> ArrayMesh:
	var by_material: Dictionary = {}
	var order: Array = []
	for part: Array in parts:
		var material: Material = part[2]
		if not by_material.has(material):
			by_material[material] = SurfaceTool.new()
			(by_material[material] as SurfaceTool).begin(Mesh.PRIMITIVE_TRIANGLES)
			order.append(material)
		var source: Mesh = part[0]
		for s in source.get_surface_count():
			(by_material[material] as SurfaceTool).append_from(source, s, part[1])
	var mesh := ArrayMesh.new()
	for material: Material in order:
		var tool: SurfaceTool = by_material[material]
		tool.commit(mesh)
		mesh.surface_set_material(mesh.get_surface_count() - 1, material)
	return mesh

static func _cyl(radius: float, height: float, segments: int) -> CylinderMesh:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = segments
	mesh.rings = 0
	return mesh

# --- Zustand und Lage (rein) ---------------------------------------------------------------------

static func kind_of(ware: String) -> String:
	match ware.to_lower():
		"energy", "energie":
			return KIND_ENERGY
		"goods", "ware", "stamp", "stamps", "part", "parts", "packs":
			return KIND_GOODS
	return KIND_MONEY

## state wie GameRun.pot_state() (crystals: Sorte -> Zahl) oder die Zahlen direkt.
static func normalize(state: Dictionary) -> Dictionary:
	var source: Dictionary = state.get("crystals", state)
	var out := {}
	for kind in KINDS:
		out[kind] = 0
	for key: Variant in source:
		if not (key is String or key is StringName):
			continue
		var v: Variant = source[key]
		if v is int or v is float:
			var kind := kind_of(String(key))
			out[kind] = int(out[kind]) + maxi(int(v), 0)
	return out

## Wie viele Kristalle einer Sorte zu sehen sind.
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

## Die ganze Lage: {pieces: key -> {kind, xf (Körper-lokal)}, top, shown, total, overfull}. Die
## Kristalle liegen auf dem Filz der Schale und aufeinander; top ist die Höhe des Gipfels (negativ).
## Reihum je Sorte Kristall j auf den nächsten Spiralplatz: die Sorten mischen sich lückenlos, und
## Neues der größten Sorte legt sich auf.
static func layout(state: Dictionary, half_size: Vector2) -> Dictionary:
	var cols := int(ceil(half_size.x * 2.0 / CELL))
	var rows := int(ceil(half_size.y * 2.0 / CELL))
	var heights := PackedFloat32Array()
	heights.resize(cols * rows)
	for i in cols:
		for k in rows:
			heights[i * rows + k] = floor_y(Vector2((float(i) + 0.5) * CELL - half_size.x,
				(float(k) + 0.5) * CELL - half_size.y), half_size)
	var pieces := {}
	var top := -BOWL_DEPTH
	var shown := 0
	var total := 0
	var counts := {}
	var most := 0
	for kind in CRYSTAL_KINDS:
		var count := int(state.get(kind, 0))
		total += count
		counts[kind] = shown_for(count)
		most = maxi(most, int(counts[kind]))
	for j in most:
		for kind in CRYSTAL_KINDS:
			if j >= int(counts[kind]):
				continue
			var g := shown
			var yaw := _rand(g, 1) * TAU
			var axis := Vector2(cos(yaw), -sin(yaw))
			var at := Vector2.ZERO
			var base := INF
			for c in TRIES:
				var spot := pile_spot(g * TRIES + c, half_size)
				var h := -INF
				for along: float in [-0.3, 0.0, 0.3]:
					h = maxf(h, _peak(heights, cols, rows, half_size, spot + axis * along, GEM_RADIUS * 0.8))
				if h < base:
					base = h
					at = spot
			var ground := floor_y(at, half_size)
			# Oben liegende Kristalle stehen schräger: der Haufen bekommt eine Krone.
			var tilt := (0.12 + (0.45 if base > ground + 0.25 else 0.0)) * (_rand(g, 2) + 0.5)
			var roll := _rand(g, 3) * PI
			var basis := Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, tilt) * Basis(Vector3.RIGHT, roll)
			var lift := GEM_RADIUS * 0.85 + sin(tilt) * GEM_LENGTH * 0.25
			for along: float in [-0.3, 0.0, 0.3]:
				_stamp(heights, cols, rows, half_size, at + axis * along, GEM_RADIUS, base + lift * 1.4)
			top = maxf(top, base + lift * 2.0)
			pieces["%s:%d" % [kind, j]] = {"kind": kind, "xf": Transform3D(basis, Vector3(at.x, base + lift, at.y))}
			shown += 1
	return {"pieces": pieces, "top": top, "shown": shown, "total": total,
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
	return best if best > -INF else floor_y(at, half_size)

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

## Ein Topf mit etwa n Kristallen über alle Sorten, gemischt wie die Einzahlung (Proben, Tests).
static func sample_state(n: int) -> Dictionary:
	if n <= 0:
		return {}
	return {"crystals": {KIND_MONEY: int(n * 0.5), KIND_ENERGY: int(n * 0.28), KIND_GOODS: int(n * 0.22)}}

# --- Schreiber ---------------------------------------------------------------------------------

## Der EINE Schreiber: setzt die neue Lage. Weich: Neues wartet auf drop (sonst taucht es auf),
## Fortes wartet auf shatter/take (sonst vergeht es), Gebliebenes bleibt liegen.
func seat(state: Dictionary, hard := false) -> void:
	var next := normalize(state)
	if not hard and not _state.is_empty() and next == _state:
		return
	_state = next
	_layout = layout(_state, half)
	if hard:
		settle_hard()
		return
	var pieces: Dictionary = _layout["pieces"]
	for key: String in _visuals.keys():
		var v: Dictionary = _visuals[key]
		if v["mode"] in ["fall", "lift", "shatter"]:
			continue
		if not pieces.has(key):
			v["mode"] = "hold"
			v["since"] = _clock
	for key: String in pieces:
		var p: Dictionary = pieces[key]
		if _visuals.has(key) and _visuals[key]["mode"] not in ["lift", "shatter", "hold"]:
			_visuals[key]["to"] = p["xf"]
			continue
		_visuals[key] = {"kind": p["kind"], "to": p["xf"], "from": Transform3D(),
			"mode": "pending", "t0": _clock, "dur": 0.0, "since": _clock}
	_busy = true
	_write_all()

## Der harte Weg: alles steht im Endzustand, keine Fahrt schuldet etwas.
func settle_hard() -> void:
	var pieces: Dictionary = _layout.get("pieces", {})
	_visuals.clear()
	_shards.clear()
	for key: String in pieces:
		var p: Dictionary = pieces[key]
		_visuals[key] = {"kind": p["kind"], "to": p["xf"], "from": Transform3D(),
			"mode": "rest", "t0": 0.0, "dur": 0.0, "since": 0.0}
	_take = {}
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
	var kind := kind_of(String(receipt.get("ware", ""))) if receipt.has("ware") else ""
	var claimed := _claim(kind) if not receipt.has("added") else _claim_counts(receipt)
	var mouth := inlet_point()
	var end := start
	for i in claimed.size():
		var v: Dictionary = _visuals[claimed[i]]
		var seed := hash(claimed[i])
		var to: Transform3D = v["to"]
		var jitter := Vector3(-0.5, _rand(seed, 3) * INLET_HIGH * 0.2, _rand(seed, 4) * INLET_HALF_Z * 0.8)
		var spin := Basis(Vector3(_rand(seed, 5), 0.4, _rand(seed, 6)).normalized(), _rand(seed, 7) * 3.0)
		v["from"] = Transform3D(spin * to.basis, mouth + jitter)
		v["mode"] = "fall"
		v["t0"] = start + PIECE_STAGGER * float(i)
		v["dur"] = FALL_TIME
		end = maxf(end, float(v["t0"]) + FALL_TIME)
	var added: Dictionary = receipt.get("added", {})
	for key: Variant in added:
		if int(added[key]) > 0:
			_glints[kind_of(String(key))] = end - FALL_TIME * 0.3
	if kind != "":
		_glints[kind] = end - FALL_TIME * 0.3
	_busy = true
	return end - _clock

## Die wartenden Stücke eines gemischten Belegs: je Sorte so viele, wie er brachte (die ältesten zuerst).
func _claim_counts(receipt: Dictionary) -> Array[String]:
	var wanted := {}
	var added: Dictionary = receipt.get("added", {})
	for key: Variant in added:
		wanted[kind_of(String(key))] = int(added[key])
	var out: Array[String] = []
	for kind: String in wanted:
		var keys := _claim(kind)
		out.append_array(keys.slice(0, maxi(int(wanted[kind]), 0)))
	return out

## Welche wartenden Kristalle dieser Beleg bringt (ohne Sorte: alle).
func _claim(kind: String) -> Array[String]:
	var out: Array[String] = []
	for key: String in _visuals:
		var v: Dictionary = _visuals[key]
		if v["mode"] == "pending" and (kind == "" or v["kind"] == kind):
			out.append(key)
	out.sort_custom(func(a: String, b: String) -> bool: return int(a.get_slice(":", 1)) < int(b.get_slice(":", 1)))
	return out

## FUMBLE: die verlorenen Kristalle zerspringen (lost = Sorte -> Zahl, nur für Sorten ohne
## sichtbaren Wechsel, z. B. am Deckel). Rückgabe = Dauer.
func shatter(lost: Dictionary = {}) -> float:
	var t0 := _clock
	var leavers := _leavers(lost, true)
	leavers.sort()
	for i in leavers.size():
		var v: Dictionary = _visuals[leavers[i]]
		v["from"] = _eval(v)
		v["mode"] = "shatter"
		v["t0"] = t0 + SHATTER_STAGGER * float(i) / maxf(1.0, float(leavers.size()))
		v["dur"] = CRACK_TIME
	_shatter = {"t0": t0}
	_busy = true
	return SHATTER_END

## NEHMEN: das Glas fährt auf, die umgewandelten Kristalle steigen aus der Schale, laufen je Sorte
## zusammen und werden zu Stücken (pieces = Sorte -> Zahl); am Signal released starten die Lichter,
## der Rest bleibt liegen. Rückgabe = Dauer.
func take(pieces: Dictionary = {}) -> float:
	var t0 := _clock
	var converted := {}
	for key: Variant in pieces:
		var kind := kind_of(String(key))
		converted[kind] = int(converted.get(kind, 0)) + int(pieces[key])
	var leavers := _leavers(converted, false)
	var points := {}
	for key in leavers:
		var v: Dictionary = _visuals[key]
		v["mode"] = "lift"
		v["t0"] = t0
		var kind: String = v["kind"]
		var at := (v["to"] as Transform3D).origin
		var acc: Array = points.get(kind, [Vector3.ZERO, 0])
		points[kind] = [acc[0] + at, int(acc[1]) + 1]
	var centers := {}
	for kind: String in points:
		var acc: Array = points[kind]
		var c: Vector3 = acc[0] / float(acc[1])
		centers[kind] = Vector3(c.x, LIFT_TOP, c.z)
	_take = {"t0": t0, "released": false, "centers": centers, "pieces": converted}
	_busy = true
	return TAKE_END

## Der Faktor steigt: Haufen und Messing pulsen einmal weiß.
func pulse() -> float:
	_pulse = _clock
	_busy = true
	return PULSE_TIME

## Die Kristalle, die gehen: was seat schon als fort gemeldet hat; fehlt eine Sorte dort, die
## obersten ihres Haufens im gewünschten Anteil (sie kehren danach zurück).
func _leavers(wanted: Dictionary, share_of_shown: bool) -> Array[String]:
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
		var n := mini(keys.size(), maxi(1, int(round(float(keys.size()) * float(wanted[kind]) / float(total))))) \
			if share_of_shown else mini(keys.size(), maxi(1, mini(int(wanted[kind]), 3)))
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

## Wo Licht oder Körper einer Sorte starten (Welt): beim Nehmen die gehobenen Stücke, sonst der Haufen.
func item_world(kind: String) -> Vector3:
	kind = kind_of(kind)
	var centers: Dictionary = _take.get("centers", {})
	if centers.has(kind):
		return to_global((centers[kind] as Vector3) + Vector3(0.0, 0.3, 0.0))
	var c := PILE_CENTER
	return to_global(Vector3(c.x, 0.3, c.y))

# --- Abfragen (Tests) ---------------------------------------------------------------------------

func state() -> Dictionary:
	return _state.duplicate()

func shown_count(kind := "") -> int:
	var n := 0
	for key: String in _visuals:
		var v: Dictionary = _visuals[key]
		if v["mode"] not in ["shatter", "lift", "hold", "pending"] and (kind == "" or v["kind"] == kind):
			n += 1
	return n

## Wie viele Splitter gerade fliegen.
func shard_count() -> int:
	return _shards.size()

## Wie viele Stücke einer Sorte gerade über dem Glas stehen.
func piece_count(kind: String) -> int:
	return int((_piece_multis[kind_of(kind)] as MultiMeshInstance3D).multimesh.visible_instance_count)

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

func glow_of(kind: String) -> float:
	var material: ShaderMaterial = _gem_materials.get(kind_of(kind))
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
	if not _take.is_empty():
		still = _tick_take() and still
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
	for key: String in _visuals.keys():
		var v: Dictionary = _visuals[key]
		match v["mode"]:
			"pending":
				still = false
				if _clock - float(v["since"]) > PENDING_HOLD:
					v["mode"] = "pop"
					v["t0"] = _clock
			"hold":
				still = false
				if _clock - float(v["since"]) > LEAVE_HOLD:
					_visuals.erase(key)
			"pop", "fall":
				still = false
				if _clock >= float(v["t0"]) + maxf(float(v["dur"]), POP_TIME if v["mode"] == "pop" else 0.0):
					v["mode"] = "rest"
			"shatter":
				still = false
				if _clock >= float(v["t0"]) + CRACK_TIME:
					_spawn_shards(v)
					_end_leaver(key)
			"lift":
				still = false
				if _take.is_empty() or _clock >= float(_take["t0"]) + TAKE_RELEASE:
					_end_leaver(key)
	var alive: Array[Dictionary] = []
	for shard in _shards:
		if _clock - float(shard["t0"]) < SHARD_TIME:
			alive.append(shard)
	_shards = alive
	if not _shards.is_empty():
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
		v["mode"] = "pop"
		v["t0"] = _clock + 0.35
		v["dur"] = 0.0
	else:
		_visuals.erase(key)

func _spawn_shards(v: Dictionary) -> void:
	var at := (v["to"] as Transform3D).origin
	var seed := hash(at)
	for i in SHARDS:
		var a := TAU * (float(i) + _rand(seed, i) * 0.6) / float(SHARDS)
		var out := Vector3(cos(a) * 0.45, 0.0, sin(a) * 1.0) * (3.0 + _rand(seed, i + 9) * 2.0)
		_shards.append({"kind": v["kind"], "at": at, "vel": out + Vector3(0.0, 4.0 + _rand(seed, i + 3) * 2.0, 0.0),
			"axis": Vector3(_rand(seed, i + 5), 1.0, _rand(seed, i + 7)).normalized(), "t0": _clock})

func _tick_take() -> bool:
	var t := _clock - float(_take["t0"])
	if t >= TAKE_RELEASE and not bool(_take["released"]):
		_take["released"] = true
		released.emit()
	if t >= TAKE_END:
		_take = {}
		return true
	return false

static func _ease(u: float) -> float:
	u = clampf(u, 0.0, 1.0)
	return u * u * (3.0 - 2.0 * u)

## Wo ein Kristall JETZT steht (Körper-lokal); verborgen = winzig.
func _eval(v: Dictionary) -> Transform3D:
	var to: Transform3D = v["to"]
	var t := _clock - float(v["t0"])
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
			if t < 0.0:
				return _hidden(to)
			var from: Transform3D = v["from"]
			var u := clampf(t / float(v["dur"]), 0.0, 1.0)
			var at := from.origin.lerp(to.origin, u)
			at.y = lerpf(from.origin.y, to.origin.y, u * u)
			var basis := from.basis.orthonormalized().slerp(to.basis.orthonormalized(), u)
			return Transform3D(basis.scaled_local(Vector3.ONE * lerpf(0.6, 1.0, clampf(u * 3.0, 0.0, 1.0))), at)
		"shatter":
			if t < 0.0:
				return to
			var s := lerpf(1.0, 1.3, _ease(t / CRACK_TIME))
			return Transform3D(to.basis.scaled_local(Vector3.ONE * s), to.origin)
		"lift":
			var tt := _clock - float(_take.get("t0", _clock))
			var centers: Dictionary = _take.get("centers", {})
			var c: Vector3 = centers.get(v["kind"], (v["to"] as Transform3D).origin)
			var u := _ease(inverse_lerp(TAKE_MERGE.x, TAKE_MERGE.y, tt))
			var at := to.origin.lerp(c, u)
			at.y = lerpf(to.origin.y, c.y, _ease(inverse_lerp(TAKE_LIFT.x, TAKE_LIFT.y, tt)))
			return Transform3D(to.basis.scaled_local(Vector3.ONE * maxf(1.0 - u * 0.9, 0.001)), at)
	return to

static func _hidden(xf: Transform3D) -> Transform3D:
	return Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), xf.origin)

func _veil() -> float:
	var full := VEIL_FULL if bool(_layout.get("overfull", false)) else VEIL_DICE
	return lerpf(lerpf(VEIL_IDLE, full, _dim), 1.0, _cover)

## Offene Scheibe (Körper-lokal x0, z0, x1, z1): nur beim Nehmen.
func _gap_rect() -> Vector4:
	if not _take.is_empty():
		var t := _clock - float(_take["t0"])
		var w := half.y * _ease(t / TAKE_GLASS) * (1.0 - _ease(inverse_lerp(TAKE_SINK.y - 0.25, TAKE_END, t)))
		if w > 0.01:
			return Vector4(-half.x - 0.2, -w, half.x + 0.2, w)
		return Vector4()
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
	for kind in CRYSTAL_KINDS:
		var glint := 0.0
		if _glints.has(kind):
			var t := _clock - float(_glints[kind])
			glint = sin(PI * clampf(t / PULSE_TIME, 0.0, 1.0)) if t >= 0.0 else 0.0
		(_gem_materials[kind] as ShaderMaterial).set_shader_parameter("glow", pulse_now * 1.2 + glint * 0.8)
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

## Schwärme aus _visuals, Splittern und der laufenden Umwandlung.
func _write_all() -> void:
	var per_kind := {}
	for kind in KINDS:
		per_kind[kind] = [] as Array[Transform3D]
	for key: String in _visuals:
		var v: Dictionary = _visuals[key]
		(per_kind[v["kind"]] as Array[Transform3D]).append(_eval(v))
	for shard in _shards:
		var t := _clock - float(shard["t0"])
		var at: Vector3 = shard["at"] + (shard["vel"] as Vector3) * t + Vector3(0.0, -0.5 * GRAVITY * 0.5 * t * t, 0.0)
		var s := 0.38 * (1.0 - _ease(t / SHARD_TIME))
		var basis := Basis(shard["axis"], t * 9.0).scaled(Vector3.ONE * maxf(s, 0.001))
		(per_kind[shard["kind"]] as Array[Transform3D]).append(Transform3D(basis, at))
	for kind in KINDS:
		var multi: MultiMesh = (_multis[kind] as MultiMeshInstance3D).multimesh
		var list: Array[Transform3D] = per_kind[kind]
		if multi.instance_count < list.size():
			multi.instance_count = list.size() + 16
		for i in list.size():
			multi.set_instance_transform(i, list[i])
		multi.visible_instance_count = list.size()
	_write_take_pieces()

## Die Stücke der Umwandlung: sie wachsen, wo die Kristalle zusammenliefen, und gehen mit den Lichtern.
func _write_take_pieces() -> void:
	var t := _clock - float(_take.get("t0", 0.0))
	var grow := _ease(inverse_lerp(TAKE_MERGE.x + 0.15, TAKE_MERGE.y, t)) \
		* (1.0 - _ease(inverse_lerp(TAKE_RELEASE, TAKE_RELEASE + 0.25, t)))
	var centers: Dictionary = _take.get("centers", {})
	var converted: Dictionary = _take.get("pieces", {})
	for kind in KINDS:
		var multi: MultiMesh = (_piece_multis[kind] as MultiMeshInstance3D).multimesh
		var n := mini(int(converted.get(kind, 0)), PIECE_CAP) if centers.has(kind) and grow > 0.001 else 0
		var c: Vector3 = centers.get(kind, Vector3.ZERO)
		for i in n:
			var off := (float(i) - float(n - 1) * 0.5) * 0.9
			var basis := Basis(Vector3.UP, 0.3 + float(i) * 0.4).scaled(Vector3.ONE * maxf(grow, 0.001))
			multi.set_instance_transform(i, Transform3D(basis, c + Vector3(0.0, float(i % 2) * 0.12, off)))
		multi.visible_instance_count = n
