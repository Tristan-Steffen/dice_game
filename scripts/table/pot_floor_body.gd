class_name PotFloorBody
extends Node3D
## Der SCHACHT der Grube unter seinem GLAS: das Glas trägt das Bild der Anzeige (sunk_floor_skin) und liegt bündig im
## Graphit-Rahmen; darunter ein eckiger, ruhiger Schacht, in dem der Turm steht (TowerBody). Lokal: Ursprung = Mitte
## der Glasfläche über der Öffnung, +X Bild-oben, +Z Bild-rechts.

## Der Boden des Schachts unter dem Glas.
const FLOOR_Y := -2.9
## Der Rahmen liegt eine Haaresbreite UNTER dem Glas: der ganze Schacht ist Bildschirm, Kraftfeld und Rand sind bündig.
const RAIL_LIFT := -0.02 - DicePit.FLOOR_DROP
const RIM := DicePit.FLOOR_DROP + RAIL_LIFT
const LIP := 0.07

const VEIL_IDLE := 0.0
## Voll abgedunkelt: darüber wird gezählt.
const VEIL_BUSY := 0.35
const DIM_RATE := 4.0
## So lange fährt das Glas auf und zu.
const GLASS_TIME := 0.5
## FUMBLE: so lange glüht der Rand rot.
const ALARM_TIME := 1.6

const FRAME_COLOR := Color(0.075, 0.08, 0.095)
const WALL_COLOR := Color(0.1, 0.12, 0.16)
const LINE_COLOR := Color(0.25, 0.9, 1.0)
const LIP_COLOR := Color(0.6, 0.45, 0.18)
const ALARM := Color(1.0, 0.25, 0.3)
## Das Kraftfeld über der Öffnung: dasselbe Glas wie der Schirm der Wett-Gruben.
const FIELD_COLOR := LiftShaftView.GLOW_COLOR
const FIELD_ALPHA := LiftShaftView.COVER_ALPHA
## Das Feld liegt über dem Rahmen und unter dem Glas: es deckt den ganzen Schacht.
const FIELD_DROP := 0.004
## Schatten der Würfel auf dem Turm: höchstens so viele, Kantenlänge, Höhe unter dem Glas, Höhe, ab der keiner mehr fällt.
const SHADOWS := 6
const SHADOW_SIDE := 3.4
const SHADOW_Y := -0.45
const SHADOW_HIGH := 9.0
const SHADOW_SHIFT := Vector2(-0.3, 0.1)

const FLOOR_SHADER := """
shader_type spatial;
render_mode unshaded;
uniform vec2 half_size = vec2(9.0, 12.0);
varying vec2 at;
void vertex() { at = VERTEX.xz; }
void fragment() {
	vec2 d = half_size - abs(at);
	float e = clamp(min(d.x, d.y) / 5.0, 0.0, 1.0);
	vec3 c = mix(vec3(0.006, 0.012, 0.024), vec3(0.014, 0.042, 0.054), e);
	float l = abs(fract(at.y / 2.4) - 0.5);
	float w = fwidth(at.y / 2.4);
	c += vec3(0.012, 0.075, 0.085) * (1.0 - smoothstep(0.01, 0.01 + w, l));
	ALBEDO = c;
}
"""
const SHADOW_SHADER := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never;
varying float dark;
void vertex() { dark = INSTANCE_CUSTOM.x; }
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float r = length(max(abs(p) - 0.35, 0.0)) / 0.65;
	ALBEDO = vec3(0.0);
	ALPHA = dark * (1.0 - smoothstep(0.1, 1.0, r));
}
"""
const SHADOW_DARK := 0.6

var half := Vector2(DicePit.OPEN_HALF_X, DicePit.OPEN_HALF_Z)
var _frame := Rect2()
var _field: MeshInstance3D
var _glass: MeshInstance3D
var _glass_skin: ShaderMaterial
var _shade: MultiMesh
## Würfelschatten (x, z, Stärke), zur Kontrolle: ein MultiMesh liest sich kopflos nicht zurück.
var _shadows := PackedVector3Array()
var _clock := 0.0
var _lip_material: StandardMaterial3D
var _dim := 0.0
var _dim_to := 0.0
var _cover := 0.0
var _cover_to := 0.0
## Offenes Glas, durch das die Beute beim Nehmen steigt ({t0, dur}).
var _opening := {}
var _alarm_t0 := -100.0
var _busy := false

# --- Aufbau --------------------------------------------------------------------------------

## half_size = halbe Öffnung (x Bild-oben, z Bild-rechts); skin = sunk_floor_skin(); frame = der
## ganze Schacht (lokal, x und z): zwischen ihm und der Öffnung liegt der Graphit-Rahmen.
func setup(half_size: Vector2, skin: ShaderMaterial = null, frame := Rect2()) -> void:
	half = half_size
	_frame = frame if frame.has_area() else Rect2(-half, half * 2.0)
	_glass_skin = skin
	for child in get_children():
		child.free()
	var mid := _frame.get_center()
	_glass = _plane("PitFloor", _frame.size, Vector3(mid.x, 0.0, mid.y), skin)
	_plane("Boden", half * 2.0, Vector3(0.0, FLOOR_Y, 0.0), _floor_skin())
	_build_shaft()
	_build_rim()
	_field = _plane("Kraftfeld", _frame.size, Vector3(mid.x, -FIELD_DROP, mid.y), _field_skin())
	_build_shade()
	settle_hard()

func _ready() -> void:
	if _glass == null:
		setup(half)

func _plane(part: String, plane_size: Vector2, at: Vector3, material: Material) -> MeshInstance3D:
	var mesh := PlaneMesh.new()
	mesh.size = plane_size
	var node := MeshInstance3D.new()
	node.name = part
	node.mesh = mesh
	node.material_override = material
	node.position = at
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node

func _floor_skin() -> ShaderMaterial:
	var skin := ShaderMaterial.new()
	skin.shader = _shader("floor", FLOOR_SHADER)
	skin.set_shader_parameter("half_size", half)
	return skin

## Die vier Wände; oben und an den Seiten läuft je eine Lichtlinie.
func _build_shaft() -> void:
	var opening := Rect2(-half, half * 2.0)
	var walls: Array[Transform3D] = []
	for r in StationParts.around(opening.grow(0.1), opening):
		walls.append(StationParts.slab(r, FLOOR_Y, RIM - 0.06))
	StationParts.swarm(self, "Wand", walls, StationParts.steel(WALL_COLOR, 0.3))
	var lines: Array[Transform3D] = [StationParts.cube(Vector3(0.05, 0.05, half.y * 2.0 - 0.2), Vector3(half.x - 0.04, -0.5, 0.0))]
	for side: float in [-1.0, 1.0]:
		lines.append(StationParts.cube(Vector3(half.x * 2.0 - 0.2, 0.05, 0.05), Vector3(0.0, -0.5, side * (half.y - 0.04))))
	StationParts.swarm(self, "Lichtlinie", lines, StationParts.lit(LINE_COLOR * 0.45))

## Graphit-Rahmen, schmale Messinglippe und die Glaskante der Öffnung.
func _build_rim() -> void:
	var opening := Rect2(-half, half * 2.0)
	var rail: Array[Transform3D] = []
	for r in StationParts.around(_frame.grow(0.05), opening):
		rail.append(StationParts.slab(r, RIM - 0.1, RIM))
	if not rail.is_empty():
		StationParts.swarm(self, "Rahmen", rail, StationParts.lit(FRAME_COLOR))
	_lip_material = StationParts.lit(LIP_COLOR)
	StationParts.swarm(self, "Messinglippe",
		StationParts.frame_boxes(Vector2.ZERO, half * 2.0 + Vector2.ONE * LIP * 2.0, half * 2.0, RIM + 0.004, 0.012), _lip_material)

## Das Kraftfeld: eine fast klare, leuchtende Scheibe knapp unter dem Glas, das die Anzeige trägt.
func _field_skin() -> StandardMaterial3D:
	var glass := StandardMaterial3D.new()
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.albedo_color = Color(FIELD_COLOR.r * 0.5, FIELD_COLOR.g * 0.5, FIELD_COLOR.b * 0.5, FIELD_ALPHA)
	glass.roughness = 0.25
	glass.emission_enabled = true
	glass.emission = FIELD_COLOR
	glass.emission_energy_multiplier = LiftShaftView.COVER_EMISSION_ENERGY
	glass.render_priority = -2
	return glass

func _build_shade() -> void:
	_shade = MultiMesh.new()
	_shade.transform_format = MultiMesh.TRANSFORM_3D
	_shade.use_custom_data = true
	var mesh := PlaneMesh.new()
	mesh.size = Vector2.ONE * SHADOW_SIDE
	_shade.mesh = mesh
	_shade.instance_count = SHADOWS
	_shade.visible_instance_count = 0
	var skin := ShaderMaterial.new()
	skin.shader = _shader("shadow", SHADOW_SHADER)
	skin.render_priority = -3  # über den Lampen des Turms, unter Feld und Glas
	var node := MultiMeshInstance3D.new()
	node.name = "Schatten"
	node.multimesh = _shade
	node.material_override = skin
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	_shadows = PackedVector3Array()

static var _shaders := {}

static func _shader(part: String, code: String) -> Shader:
	if not _shaders.has(part):
		var shader := Shader.new()
		shader.code = code
		_shaders[part] = shader
	return _shaders[part]

# --- Schreiber ---------------------------------------------------------------------------------

## Die Würfel über dem Glas (Welt) werfen weiche Schatten in den Schacht; je höher, desto blasser. Je Bild gerufen.
func set_dice(at: Array[Vector3]) -> void:
	var next := PackedVector3Array()
	for i in mini(at.size(), SHADOWS):
		var p := to_local(at[i])
		var dark := SHADOW_DARK * clampf(1.0 - p.y / SHADOW_HIGH, 0.0, 1.0)
		if dark > 0.0 and absf(p.x) < half.x + 1.0 and absf(p.z) < half.y + 1.0:
			next.append(Vector3(p.x, p.z, dark))
	if next == _shadows:
		return
	_shadows = next
	_shade.visible_instance_count = next.size()
	for i in next.size():
		_shade.set_instance_transform(i, Transform3D(Basis.IDENTITY,
			Vector3(next[i].x + SHADOW_SHIFT.x, SHADOW_Y, next[i].y + SHADOW_SHIFT.y)))
		_shade.set_instance_custom_data(i, Color(next[i].z, 0.0, 0.0, 0.0))

func dice_shadows() -> int:
	return _shadows.size()

## FUMBLE: der Rand der Öffnung glüht rot. Rückgabe = Dauer.
func alarm() -> float:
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
	return lerpf(lerpf(VEIL_IDLE, VEIL_BUSY, _dim), 1.0, _cover)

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

## Offene Scheibe (Körper-lokal x0, z0, x1, z1); leer = geschlossen.
func _gap_rect() -> Vector4:
	if _opening.is_empty():
		return Vector4()
	var t := _clock - float(_opening["t0"])
	var end := float(_opening["dur"])
	var w := half.y * _ease(t / GLASS_TIME) * (1.0 - _ease(inverse_lerp(end - GLASS_TIME, end, t)))
	return Vector4(-half.x, -w, half.x, w) if w > 0.01 else Vector4()

func _alarm() -> float:
	var t := _clock - _alarm_t0
	if t >= ALARM_TIME:
		return 0.0
	return _ease(t / 0.12) * (1.0 - _ease(inverse_lerp(ALARM_TIME - 0.4, ALARM_TIME, t)))

func _write_glass() -> void:
	var glow := _alarm()
	_lip_material.albedo_color = LIP_COLOR.lerp(ALARM, glow)
	if _glass_skin == null:
		return
	_glass_skin.set_shader_parameter("veil", veil())
	var g := _gap_rect()
	if g.z > g.x:
		var a := to_global(Vector3(g.x, 0.0, g.y))
		var b := to_global(Vector3(g.z, 0.0, g.w))
		g = Vector4(minf(a.x, b.x), minf(a.z, b.z), maxf(a.x, b.x), maxf(a.z, b.z))
	_glass_skin.set_shader_parameter("gap_rect", g)
	_field.visible = g.z <= g.x  # offen steigt die Beute durch, da steht kein Feld
	var lo := to_global(Vector3(-half.x, 0.0, -half.y))
	var hi := to_global(Vector3(half.x, 0.0, half.y))
	_glass_skin.set_shader_parameter("well_rect", Vector4(lo.x, lo.z, hi.x, hi.z))
	_glass_skin.set_shader_parameter("rim_color", Color(ALARM.r, ALARM.g, ALARM.b, glow * 0.3))
