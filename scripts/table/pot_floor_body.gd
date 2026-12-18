class_name PotFloorBody
extends Node3D
## Der TOPF unter dem GLASBODEN der Wurfgrube (docs/plan_topf_kristalle.md): das Glas trägt das Bild
## der Anzeige (sunk_floor_skin), darunter ein Hohlraum mit Stahlplatte und EIN Haufen, in dem sich
## die Kristalle aller Sorten mischen; ganze Stations-Münzen liegen obenauf. Lokal: Ursprung = Mitte
## der Glasfläche, +X Bild-oben, +Z Bild-rechts. Der Haufen ist eine reine Funktion des Zustands
## (layout), nur sein Weg dorthin ist Zeremonie.

## Die Stücke stehen über dem Glas: jetzt starten Lichter und Körper (item_world).
signal released

const KIND_MONEY := "money"
const KIND_ENERGY := "energy"
const KIND_COIN := "coin"
const KIND_GOODS := "goods"
## Sorten der Kristalle in Lege-Folge; die Münze ist ein ganzes Stück und liegt obenauf.
const CRYSTAL_KINDS: Array[String] = [KIND_MONEY, KIND_ENERGY, KIND_GOODS]
const KINDS: Array[String] = [KIND_MONEY, KIND_ENERGY, KIND_GOODS, KIND_COIN]

## Sichtbare Kristalle je Sorte: bis FULL_FROM einer je Kristall, darüber wächst der Haufen mit der Wurzel.
const FULL_FROM := 20
const KIND_CAP := 70
const COIN_CAP := 12
const CAP := KIND_CAP * 3 + COIN_CAP
const PIECE_CAP := 5
const COIN_SCALE := 1.0

## Der Haufen: EIN Hügel um die Bodenmitte, der den größten Teil des Glases füllen kann.
const PILE_CENTER := Vector2(-0.4, 0.0)
const PILE_HALF := Vector2(6.0, 11.5)
## Platz i liegt auf dem Anteil (i / SPIRAL)^SPREAD_POW des Halbmessers: innen dichter als außen,
## so wächst der Hügel mit der Zahl nach außen UND nach oben; ab SPIRAL beginnt eine Lage obenauf.
const SPIRAL := 110
const SPREAD_POW := 0.56
const GOLDEN := 2.39996323
const CELL := 0.3
const GEM_LENGTH := 1.7
const GEM_RADIUS := 0.46
## Platte: die oberste Lage bleibt GAP unter dem Glas, nie flacher als MIN_DEPTH.
const GAP := 0.3
const MIN_DEPTH := 1.1
const CHAMBER := 12.0
const PLATE := 0.3
const RING_PITCH := 1.3
## Übervoll ab so vielen sichtbaren Kristallen (dimmt stärker).
const OVERFULL := 160

const VEIL_IDLE := 0.0
const VEIL_DICE := 0.4
const VEIL_FULL := 0.5
const DIM_RATE := 4.0
const DECK_RATE := 5.0

const PENDING_HOLD := 3.0
const LEAVE_HOLD := 3.0
const POP_TIME := 0.25
const FALL_TIME := 0.5
const PIECE_STAGGER := 0.03
const DROP_STAGGER := 0.45
const PANE_OPEN := 0.14
const PANE_SIZE := Vector2(2.6, 3.4)
const GRAVITY := 38.0
const FALL_FROM := 1.6

## NEHMEN: Glas auf, Platte hoch, die Kristalle laufen je Sorte zusammen und werden zu Stücken.
const TAKE_GLASS := 0.5
const TAKE_LIFT := Vector2(0.25, 0.95)
const TAKE_MERGE := Vector2(0.95, 1.3)
const TAKE_RELEASE := 1.45
const TAKE_SINK := Vector2(1.7, 2.2)
const TAKE_END := 2.4
const LIFT_DECK := 0.15

## FUMBLE: die Kristalle reißen auf und zerspringen in Splitter.
const CRACK_TIME := 0.14
const SHATTER_STAGGER := 0.25
const SHARD_TIME := 0.75
const SHARDS := 5
const SHATTER_END := 1.3

const PULSE_TIME := 0.9

const PLATE_COLOR := Color(0.15, 0.18, 0.26)
const WALL_COLOR := Color(0.1, 0.11, 0.14)
const SEAM_COLOR := Color(0.85, 0.64, 0.26)
## Die Mulden der Haufen sind nur ein Hauch: sie ordnen, sie rahmen nicht.
const SEAM_REST := 0.32
const RING_COLOR := Color(0.95, 0.78, 0.2)
## Der Faktor ist weiß wie im Hub.
const PULSE_COLOR := Color(1.0, 1.0, 1.0)
const ALARM := Color(1.0, 0.25, 0.3)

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
var _glass: MeshInstance3D
var _glass_skin: ShaderMaterial
var _state: Dictionary = {}
var _layout: Dictionary = {}
## key -> {kind, to (Deck-lokal), from, mode, t0, dur, since, reborn}
var _visuals: Dictionary = {}
var _shards: Array[Dictionary] = []
var _clock := 0.0
var _deck_y := -MIN_DEPTH
var _deck_to := -MIN_DEPTH
var _multis: Dictionary = {}
var _piece_multis: Dictionary = {}
var _gem_materials: Dictionary = {}
var _ring_material: StandardMaterial3D
var _seam_material: StandardMaterial3D
var _dim := 0.0
var _dim_to := 0.0
var _cover := 0.0
var _cover_to := 0.0
var _last_drop := -100.0
var _pane := {}
var _take := {}
var _shatter := {}
var _pulse := -100.0
var _glints: Dictionary = {}
var _busy := false
var _hold_deck := 0.0

# --- Aufbau --------------------------------------------------------------------------------

## half_size = halbe Fläche der Grube (x Bild-oben, z Bild-rechts); skin = sunk_floor_skin().
func setup(half_size: Vector2, skin: ShaderMaterial = null) -> void:
	half = half_size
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
	_build_chamber()
	_build_platform()
	for kind in KINDS:
		_multis[kind] = _make_coins() if kind == KIND_COIN else _make_gems(kind)
		_piece_multis[kind] = _make_pieces(kind)
	_deck_y = -MIN_DEPTH
	_deck_to = _deck_y
	_state = normalize({})
	_layout = layout(_state, half)
	_write_glass()
	_write_all()

func _ready() -> void:
	if _glass == null:
		setup(half)

func _build_chamber() -> void:
	var wall := StationParts.steel(WALL_COLOR, 0.5)
	var inner := half + Vector2.ONE * 0.02
	for side: float in [-1.0, 1.0]:
		StationParts.box(self, "Kammerwand", Vector3(0.1, CHAMBER, inner.y * 2.0),
			Vector3(side * (inner.x + 0.05), -CHAMBER * 0.5, 0.0), wall)
		StationParts.box(self, "Kammerwand", Vector3(inner.x * 2.0, CHAMBER, 0.1),
			Vector3(0.0, -CHAMBER * 0.5, side * (inner.y + 0.05)), wall)
	StationParts.box(self, "Kammerboden", Vector3(inner.x * 2.0, 0.1, inner.y * 2.0),
		Vector3(0.0, -CHAMBER, 0.0), StationParts.lit(Color(0.006, 0.006, 0.009)))
	_ring_material = StationParts.lit(RING_COLOR * 0.75)
	var rings: Array[Transform3D] = []
	var y := -0.55
	while y > -CHAMBER + 0.5:
		rings.append_array(StationParts.frame_boxes(Vector2.ZERO, (inner - Vector2.ONE * 0.03) * 2.0,
			(inner - Vector2.ONE * 0.09) * 2.0, y, 0.07))
		y -= RING_PITCH
	StationParts.swarm(self, "Ringe", rings, _ring_material)

var _plate: Node3D

func _build_platform() -> void:
	var plate := StationParts.steel(PLATE_COLOR, 0.45)
	_seam_material = StationParts.lit(SEAM_COLOR * SEAM_REST)
	var dark := StationParts.lit(Color(0.03, 0.035, 0.05))
	_plate = Node3D.new()
	_plate.name = "Platte"
	add_child(_plate)
	StationParts.box(_plate, "Platte", Vector3(half.x * 2.0, PLATE, half.y * 2.0 - 0.08), Vector3(0.0, -PLATE * 0.5, 0.0), plate)
	var ext := pile_half(half) * 2.0
	StationParts.swarm(_plate, "Mulde", StationParts.frame_boxes(PILE_CENTER, ext + Vector2.ONE * 0.9,
		ext + Vector2.ONE * 0.76, 0.006, 0.012), _seam_material)
	var grooves: Array[Transform3D] = []
	for gx: float in [-half.x * 0.62, half.x * 0.62]:
		grooves.append(StationParts.cube(Vector3(0.06, 0.012, half.y * 2.0 - 2.0), Vector3(gx, 0.004, 0.0)))
	StationParts.swarm(_plate, "Rillen", grooves, dark)

func _make_gems(kind: String) -> MultiMeshInstance3D:
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = gem_mesh()
	multi.instance_count = 0
	var node := MultiMeshInstance3D.new()
	node.name = "Kristalle_" + kind
	node.multimesh = multi
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material := ShaderMaterial.new()
	material.shader = _gem_shader()
	material.set_shader_parameter("tint", gem_tint(kind))
	node.material_override = material
	_gem_materials[kind] = material
	add_child(node)
	return node

## Die Münzen im Haufen: dasselbe Netz wie die Stations-Münze, kleiner.
func _make_coins() -> MultiMeshInstance3D:
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = StationCoinBody.coin_mesh()
	multi.instance_count = 0
	var node := MultiMeshInstance3D.new()
	node.name = "Muenzen"
	node.multimesh = multi
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node

## Die Stücke, zu denen Kristalle beim NEHMEN werden: Chip, Elko, Münze, Riegel.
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
		KIND_COIN:
			multi.mesh = StationCoinBody.coin_mesh()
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
static var _gem: ArrayMesh
static var _elko: ArrayMesh

static func _gem_shader() -> Shader:
	if _gem_shader_res == null:
		_gem_shader_res = Shader.new()
		_gem_shader_res.code = GEM_SHADER
	return _gem_shader_res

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
		[StationCoinBody._cyl(ElkoBody.CAN_DIAMETER * 0.5, ElkoBody.CAN_LENGTH, 12), Transform3D(along, Vector3(0, r, 0)), lit],
		[StationCoinBody._cyl(r, ElkoBody.CRIMP_HEIGHT, 12),
			Transform3D(along, Vector3(0, r, ElkoBody.CAN_LENGTH * 0.5 - ElkoBody.CRIMP_HEIGHT * 0.5 + ElkoBody.CRIMP_PROUD)), crimp]]
	for side: float in [-1.0, 1.0]:
		parts.append([StationCoinBody._cyl(ElkoBody.LEG_RADIUS, ElkoBody.LEG_REACH, 6),
			Transform3D(along, Vector3(side * ElkoBody.LEG_SPREAD * 0.5, r - 0.05, ElkoBody.CAN_LENGTH * 0.5 + ElkoBody.LEG_REACH * 0.5)), legs])
	_elko = StationCoinBody.merged(parts)
	return _elko

# --- Zustand und Lage (rein) ---------------------------------------------------------------------

static func kind_of(ware: String) -> String:
	match ware.to_lower():
		"energy", "energie":
			return KIND_ENERGY
		"coin", "coins", "muenze", "münze":
			return KIND_COIN
		"goods", "ware", "stamp", "stamps", "part", "parts", "packs":
			return KIND_GOODS
	return KIND_MONEY

## state wie GameRun.pot_state() (crystals: Sorte -> Zahl, coins) oder die Zahlen direkt.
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
	if state.has("crystals"):
		out[KIND_COIN] = int(out[KIND_COIN]) + maxi(int(state.get("coins", 0)), 0)
	return out

## Wie viele Kristalle einer Sorte zu sehen sind.
static func shown_for(count: int) -> int:
	if count <= FULL_FROM:
		return maxi(count, 0)
	return mini(KIND_CAP, FULL_FROM + int(sqrt(float(count - FULL_FROM)) * 3.0))

## Halbe Ausdehnung des Haufens in dieser Grube.
static func pile_half(half_size: Vector2) -> Vector2:
	return Vector2(minf(PILE_HALF.x, half_size.x - 0.8), minf(PILE_HALF.y, half_size.y - 1.2))

## Platz i der Spirale (Lage für Lage); hängt nur an i, darum bleibt Liegendes liegen.
static func pile_spot(i: int, half_size: Vector2) -> Vector2:
	@warning_ignore("integer_division")
	var layer := i / SPIRAL
	var k := i % SPIRAL
	var t := (float(k) + 0.6) / float(SPIRAL)
	var u := pow(t, SPREAD_POW) * maxf(0.35, 1.0 - 0.25 * float(layer)) * (1.0 + _rand(i, 8) * 0.1)
	var a := float(k) * GOLDEN + float(layer) * 1.1 + _rand(i, 9) * 0.5
	var ext := pile_half(half_size)
	return PILE_CENTER + Vector2(cos(a) * ext.x, sin(a) * ext.y) * minf(u, 1.0)

## Platz der Münze c: auf der Kuppe des Hügels, nach außen im Goldenen Winkel.
static func coin_spot(c: int, half_size: Vector2) -> Vector2:
	var ext := pile_half(half_size)
	var u := minf(0.12 + 0.07 * float(c), 0.6)
	var a := float(c) * GOLDEN + 0.7 + _rand(c, 4) * 0.3
	return PILE_CENTER + Vector2(cos(a) * ext.x, sin(a) * ext.y) * u

## Die ganze Lage: {pieces: key -> {kind, xf (Deck-lokal)}, top, shown, total, overfull, depth}.
## Reihum je Sorte Kristall j auf den nächsten Spiralplatz: die Sorten mischen sich lückenlos, und
## Neues der größten Sorte legt sich auf. Die Münzen kommen zuletzt und liegen flach obenauf.
static func layout(state: Dictionary, half_size: Vector2) -> Dictionary:
	var cols := int(ceil(half_size.x * 2.0 / CELL))
	var rows := int(ceil(half_size.y * 2.0 / CELL))
	var heights := PackedFloat32Array()
	heights.resize(cols * rows)
	heights.fill(0.0)
	var pieces := {}
	var top := 0.0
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
			var at := pile_spot(g, half_size)
			var yaw := _rand(g, 1) * TAU
			var axis := Vector2(cos(yaw), -sin(yaw))
			var base := 0.0
			for along: float in [-0.3, 0.0, 0.3]:
				base = maxf(base, _peak(heights, cols, rows, half_size, at + axis * along, GEM_RADIUS * 0.8))
			# Oben liegende Kristalle stehen schräger: der Haufen bekommt eine Krone.
			var tilt := (0.12 + (0.45 if base > 0.05 else 0.0)) * (_rand(g, 2) + 0.5)
			var roll := _rand(g, 3) * PI
			var basis := Basis(Vector3.UP, yaw) * Basis(Vector3.BACK, tilt) * Basis(Vector3.RIGHT, roll)
			var lift := GEM_RADIUS * 0.85 + sin(tilt) * GEM_LENGTH * 0.25
			for along: float in [-0.3, 0.0, 0.3]:
				_stamp(heights, cols, rows, half_size, at + axis * along, GEM_RADIUS, base + lift * 1.4)
			top = maxf(top, base + lift * 2.0)
			pieces["%s:%d" % [kind, j]] = {"kind": kind, "xf": Transform3D(basis, Vector3(at.x, base + lift, at.y))}
			shown += 1
	var coin_n := mini(int(state.get(KIND_COIN, 0)), COIN_CAP)
	var r := StationCoinBody.RADIUS * COIN_SCALE
	for c in coin_n:
		var at := coin_spot(c, half_size)
		var base := _peak(heights, cols, rows, half_size, at, r * 0.7)
		var tilt := 0.18 * (_rand(c, 5) + 0.5) if base > 0.05 else 0.0
		var basis := (Basis(Vector3.UP, _rand(c, 6) * TAU) * Basis(Vector3.RIGHT, tilt)).scaled(Vector3.ONE * COIN_SCALE)
		var y := base + StationCoinBody.THICK * COIN_SCALE * 0.5 + 0.02
		_stamp(heights, cols, rows, half_size, at, r, y + StationCoinBody.THICK * COIN_SCALE * 0.5)
		top = maxf(top, y + StationCoinBody.THICK * COIN_SCALE + sin(tilt) * r)
		pieces["%s:%d" % [KIND_COIN, c]] = {"kind": KIND_COIN, "xf": Transform3D(basis, Vector3(at.x, y, at.y))}
		shown += 1
	return {"pieces": pieces, "top": top, "shown": shown, "total": total, "coins": int(state.get(KIND_COIN, 0)),
		"overfull": shown >= OVERFULL, "depth": maxf(MIN_DEPTH, top + GAP)}

static func _cell_range(c: float, r: float, size: float, count: int) -> Vector2i:
	return Vector2i(clampi(int(floor((c - r + size) / CELL)), 0, count - 1),
		clampi(int(floor((c + r + size) / CELL)), 0, count - 1))

static func _peak(heights: PackedFloat32Array, cols: int, rows: int, half_size: Vector2, at: Vector2, r: float) -> float:
	var xs := _cell_range(at.x, r, half_size.x, cols)
	var zs := _cell_range(at.y, r, half_size.y, rows)
	var best := 0.0
	for i in range(xs.x, xs.y + 1):
		for k in range(zs.x, zs.y + 1):
			var p := Vector2((float(i) + 0.5) * CELL - half_size.x, (float(k) + 0.5) * CELL - half_size.y)
			if p.distance_squared_to(at) <= r * r:
				best = maxf(best, heights[i * rows + k])
	return best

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
	return {"crystals": {KIND_MONEY: int(n * 0.5), KIND_ENERGY: int(n * 0.28), KIND_GOODS: int(n * 0.2)},
		"coins": int(n * 0.02)}

# --- Schreiber ---------------------------------------------------------------------------------

## Der EINE Schreiber: setzt die neue Lage. Weich: Neues wartet auf drop (sonst taucht es auf),
## Fortes wartet auf shatter/take (sonst vergeht es), Gebliebenes bleibt liegen.
func seat(state: Dictionary, hard := false) -> void:
	var next := normalize(state)
	if not hard and not _state.is_empty() and next == _state:
		return
	_state = next
	_layout = layout(_state, half)
	if _held().is_empty():
		_hold_deck = 0.0
	_hold_deck = minf(_hold_deck, _deck_to)
	_deck_to = -float(_layout["depth"])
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
	_deck_to = -float(_layout.get("depth", MIN_DEPTH))
	_deck_y = _deck_to
	_pane = {}
	_take = {}
	_shatter = {}
	_pulse = -100.0
	_glints.clear()
	_dim = _dim_to
	_cover = _cover_to
	_busy = false
	_write_all()
	_write_glass()

## EINZAHLEN je Beleg (GameRun: {added, coins}): über dem Haufen öffnet ein Schlitz, die wartenden
## Kristalle und Münzen fallen. Mehrere Rufe staffeln sich. Rückgabe = Dauer bis zum letzten Aufschlag.
func drop(receipt: Dictionary = {}) -> float:
	var start := maxf(_clock, _last_drop + DROP_STAGGER)
	_last_drop = start
	var kind := kind_of(String(receipt.get("ware", ""))) if receipt.has("ware") else ""
	var claimed := _claim(kind) if not receipt.has("added") else _claim_counts(receipt)
	var slot := PILE_CENTER
	var end := start + PANE_OPEN
	for i in claimed.size():
		var v: Dictionary = _visuals[claimed[i]]
		var seed := hash(claimed[i])
		var to: Transform3D = v["to"]
		var jitter := Vector3(_rand(seed, 3) * PANE_SIZE.x * 0.5, FALL_FROM, _rand(seed, 4) * PANE_SIZE.y * 0.5)
		var spin := Basis(Vector3(_rand(seed, 5), 0.4, _rand(seed, 6)).normalized(), _rand(seed, 7) * 3.0)
		var above := Vector2(to.origin.x, to.origin.z).lerp(slot, 0.6)
		v["from"] = Transform3D(spin * to.basis, Vector3(above.x, 0.0, above.y) + jitter)
		v["mode"] = "fall"
		v["t0"] = start + PANE_OPEN * 0.6 + PIECE_STAGGER * float(i)
		v["dur"] = FALL_TIME
		end = maxf(end, float(v["t0"]) + FALL_TIME)
	var added: Dictionary = receipt.get("added", {})
	for key: Variant in added:
		if int(added[key]) > 0:
			_glints[kind_of(String(key))] = end - FALL_TIME * 0.3
	if kind != "":
		_glints[kind] = end - FALL_TIME * 0.3
	_pane = {"from": start, "until": end - FALL_TIME * 0.5, "at": slot}
	_busy = true
	return end - _clock

## Die wartenden Stücke eines gemischten Belegs: je Sorte so viele, wie er brachte (die ältesten zuerst).
func _claim_counts(receipt: Dictionary) -> Array[String]:
	var wanted := {}
	var added: Dictionary = receipt.get("added", {})
	for key: Variant in added:
		wanted[kind_of(String(key))] = int(added[key])
	wanted[KIND_COIN] = int(receipt.get("coins", 0))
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

## NEHMEN: das Glas fährt auf, die Platte hebt die Haufen, die umgewandelten Kristalle laufen je
## Sorte zusammen und werden zu Stücken (pieces = Sorte -> Zahl); am Signal released starten die
## Lichter, der Rest sinkt mit der Platte zurück. Rückgabe = Dauer.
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
		centers[kind] = Vector3(c.x, maxf(c.y, 0.4) + 0.3, c.z)
	_take = {"t0": t0, "deck_from": _deck_y, "released": false, "centers": centers, "pieces": converted}
	_busy = true
	return TAKE_END

## STEHEN LASSEN: der Faktor steigt, die Haufen und Ringe pulsen einmal weiß.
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
		return to_global((centers[kind] as Vector3) + Vector3(0.0, _deck_y + 0.3, 0.0))
	var c := PILE_CENTER
	return to_global(Vector3(c.x, _deck_y + 0.4, c.y))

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
		out[key] = Transform3D(Basis(), Vector3(0, _deck_to, 0)) * (pieces_now[key]["xf"] as Transform3D)
	return out

func deck_y() -> float:
	return _deck_y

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
	else:
		var target := _deck_to if _held().is_empty() else minf(_deck_to, _hold_deck)
		_deck_y = lerpf(_deck_y, target, 1.0 - exp(-delta * DECK_RATE))
		if absf(_deck_y - target) < 0.002:
			_deck_y = target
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
	if not _pane.is_empty():
		if _clock > float(_pane["until"]) + PANE_OPEN:
			_pane = {}
		else:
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
	var at := _on_deck(v["to"]).origin
	var seed := hash(at)
	for i in SHARDS:
		var a := TAU * (float(i) + _rand(seed, i) * 0.6) / float(SHARDS)
		var out := Vector3(cos(a) * 0.45, 0.0, sin(a) * 1.0) * (3.0 + _rand(seed, i + 9) * 2.0)
		_shards.append({"kind": v["kind"], "at": at, "vel": out + Vector3(0.0, 4.0 + _rand(seed, i + 3) * 2.0, 0.0),
			"axis": Vector3(_rand(seed, i + 5), 1.0, _rand(seed, i + 7)).normalized(), "t0": _clock})

func _tick_take() -> bool:
	var t := _clock - float(_take["t0"])
	var lift := _ease(inverse_lerp(TAKE_LIFT.x, TAKE_LIFT.y, t))
	var sink := _ease(inverse_lerp(TAKE_SINK.x, TAKE_SINK.y, t))
	_deck_y = lerpf(lerpf(float(_take["deck_from"]), LIFT_DECK, lift), _deck_to, sink)
	if t >= TAKE_RELEASE and not bool(_take["released"]):
		_take["released"] = true
		released.emit()
	if t >= TAKE_END:
		_take = {}
		_deck_y = _deck_to
		return true
	return false

static func _ease(u: float) -> float:
	u = clampf(u, 0.0, 1.0)
	return u * u * (3.0 - 2.0 * u)

func _on_deck(xf: Transform3D) -> Transform3D:
	return Transform3D(xf.basis, xf.origin + Vector3(0.0, _deck_y, 0.0))

## Wo ein Kristall JETZT steht (Körper-lokal); verborgen = winzig.
func _eval(v: Dictionary) -> Transform3D:
	var to := _on_deck(v["to"])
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
			var at := to.origin.lerp(Vector3(c.x, c.y + _deck_y, c.z), u)
			return Transform3D(to.basis.scaled_local(Vector3.ONE * maxf(1.0 - u * 0.9, 0.001)), at)
	return to

static func _hidden(xf: Transform3D) -> Transform3D:
	return Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), xf.origin)

func _veil() -> float:
	var full := VEIL_FULL if bool(_layout.get("overfull", false)) else VEIL_DICE
	return lerpf(lerpf(VEIL_IDLE, full, _dim), 1.0, _cover)

## Offene Scheibe (Körper-lokal x0, z0, x1, z1): beim Nehmen ganz, beim Einzahlen ein Schlitz über dem Haufen.
func _gap_rect() -> Vector4:
	if not _take.is_empty():
		var t := _clock - float(_take["t0"])
		var w := half.y * _ease(t / TAKE_GLASS) * (1.0 - _ease(inverse_lerp(TAKE_SINK.y - 0.25, TAKE_END, t)))
		if w > 0.01:
			return Vector4(-half.x - 0.2, -w, half.x + 0.2, w)
		return Vector4()
	if not _pane.is_empty():
		var open := _ease(inverse_lerp(float(_pane["from"]), float(_pane["from"]) + PANE_OPEN, _clock)) \
			* (1.0 - _ease(inverse_lerp(float(_pane["until"]), float(_pane["until"]) + PANE_OPEN, _clock)))
		if open > 0.01:
			var c: Vector2 = _pane["at"]
			var h := PANE_SIZE * 0.5 * Vector2(1.0, open)
			return Vector4(c.x - h.x, c.y - h.y, c.x + h.x, c.y + h.y)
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
	_seam_material.albedo_color = (SEAM_COLOR * SEAM_REST).lerp(PULSE_COLOR, pulse_now).lerp(ALARM, alarm)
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
	var lo := to_global(Vector3(-half.x, 0.0, -half.y))
	var hi := to_global(Vector3(half.x, 0.0, half.y))
	_glass_skin.set_shader_parameter("well_rect", Vector4(lo.x, lo.z, hi.x, hi.z))
	var rim := ALARM if alarm >= pulse_now else PULSE_COLOR
	_glass_skin.set_shader_parameter("rim_color", Color(rim.r, rim.g, rim.b, maxf(alarm, pulse_now * 0.5) * 0.65))

## Schwärme und Platte aus _visuals, Splittern und der laufenden Umwandlung.
func _write_all() -> void:
	if _plate != null:
		_plate.position = Vector3(0.0, _deck_y, 0.0)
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
		var c: Vector3 = centers.get(kind, Vector3.ZERO) + Vector3(0.0, _deck_y, 0.0)
		for i in n:
			var off := (float(i) - float(n - 1) * 0.5) * 0.9
			var basis := Basis(Vector3.UP, 0.3 + float(i) * 0.4).scaled(Vector3.ONE * maxf(grow, 0.001))
			if kind == KIND_COIN:
				basis = basis * Basis(Vector3.RIGHT, PI * 0.5).scaled(Vector3.ONE * COIN_SCALE * 1.3)
			multi.set_instance_transform(i, Transform3D(basis, c + Vector3(0.0, float(i % 2) * 0.12, off)))
		multi.visible_instance_count = n
