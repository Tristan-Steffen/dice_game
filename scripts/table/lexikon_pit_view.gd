class_name LexikonPitView
extends Node3D
## Das LEXIKON als versenktes Band im freien Band der Wanne (docs/plan_lexikon_grube.md): alles, was es
## im Spiel gibt, als Körper auf einem gemalten Boden (LexikonBandView), links die Leiste. Der Spieler
## zieht das Band; Verweise und Kapitel lassen es springen. Ebene (x, z): x = Bild-oben, z = Bild-rechts.

## Ein Griff hat etwas bewirkt (Name in der SfxBank).
signal sound(sfx: StringName)

## Grundriß des Ganzen (Bild-breit, Bild-hoch) samt Rahmen, die Leiste links darin.
const SIZE := Vector2(24.6, 33.0)
const RAIL_WIDTH := 4.5
const RIM := 0.35
const RIM_HEIGHT := 0.22
const DEPTH := 2.7
## Luft zwischen Spieler-Kante des freien Bands und der Grube.
const FOOT_AIR := 0.6
const RAIL_HEIGHT := 0.2
## So weit läuft das Band an beiden Enden unter dem Tisch weiter; die Kante darüber ist LIP hoch.
const RUNOUT := 3.6
const LIP := 0.24
## Der Schatten der Kante auf dem Band davor.
const EDGE_SHADE := 1.5

const DRAG_PX := 6.0
const FRICTION := 3.4
const REST_SPEED := 2.5
const MAX_SPEED := 160.0
const SNAP_TIME := 0.22
const STEP_TIME := 0.16
const JUMP_TIME := 0.6
## So weit rastet das Band höchstens nach.
const SNAP_REACH := 4.5
const TOP_AIR := 0.25
const HOVER_LIFT := 0.35
const BODY_CACHE := 40
const HISTORY_MAX := 50
const PAINT_FRAMES := 2
## Schneller gleitet das Band ohne neue Körper: das erste Bild einer Diskette kostet spürbar Zeit.
const BUILD_SPEED := 40.0

const GOLD := Color(0.86, 0.64, 0.24)
const WALL := Color(0.075, 0.08, 0.135)
const LIGHT := Color(0.08, 0.6, 0.8)
const DARK := Color(0.004, 0.005, 0.01)

enum Zone { NONE, BAND, RAIL }

var band: LexikonBandView
var rail: LexikonRailView
var rows: Array[Dictionary] = []
var open_id := ""

var _belt: Node3D
var _band_port: SubViewport
var _rail_port: SubViewport
var _band_paint := 0
var _rail_paint := 0
var _offset := 0.0
var _speed := 0.0
var _tween: Tween
var _wanted: Array[Dictionary] = []
var _wanted_rows := Vector2i(-1, -1)
var _bodies := {}  # Schlüssel -> {node, rest}
var _used: Array[String] = []  # zuletzt gebraucht hinten
var _hover_key := ""
var _back: Array[Dictionary] = []
var _forward: Array[Dictionary] = []
var _hover_rail := LexikonRailView.NOTHING
var _press := Zone.NONE
var _press_px := Vector2.ZERO
var _press_v := 0.0
var _press_hit := {}
var _dragging := false

# --- Grundriß -----------------------------------------------------------------------

## Der Grundriß des Ganzen (Welt x, z): mittig im freien Band, an seinem Spieler-Ende.
static func frame_rect() -> Rect2:
	var free := TableBodyView.free_band()
	return Rect2(free.position.x + FOOT_AIR, free.get_center().y - SIZE.x * 0.5, SIZE.y, SIZE.x)

## Das Loch in Platte und Anzeige.
static func pit_rect() -> Rect2:
	var frame := frame_rect()
	return Rect2(frame.position.x + RIM, frame.end.y - RIM - LexikonBand.WIDTH,
		frame.size.x - RIM * 2.0, LexikonBand.WIDTH)

static func rail_rect() -> Rect2:
	var frame := frame_rect()
	return Rect2(frame.position.x, frame.position.y, frame.size.x, RAIL_WIDTH)

func window_height() -> float:
	return pit_rect().size.x

func _ready() -> void:
	_build_tub()
	_belt = Node3D.new()
	_belt.name = "Koerper"
	add_child(_belt)
	band = LexikonBandView.new()
	band.lead = RUNOUT
	_band_port = _screen("Bandboden", pit_rect().grow_individual(RUNOUT, 0.0, RUNOUT, 0.0), -DEPTH + 0.02, band)
	rail = LexikonRailView.new()
	_rail_port = _screen("Leiste", rail_rect(), RAIL_HEIGHT + 0.02, rail)
	refresh()

func _build_tub() -> void:
	var pit := pit_rect()
	var mid := pit.get_center()
	var wall := _lit(WALL)
	var gold := _metal(GOLD)
	var run := pit.size.x + RUNOUT * 2.0
	for s: float in [-1.0, 1.0]:
		_box("WandZ", Vector3(run, DEPTH, 0.1), Vector3(mid.x, -DEPTH * 0.5, mid.y + s * (pit.size.y * 0.5 + 0.05)), wall)
		_box("LichtZ", Vector3(run, 0.05, 0.05), Vector3(mid.x, -0.35, mid.y + s * (pit.size.y * 0.5 - 0.03)), _lit(LIGHT))
		_box("RahmenZ", Vector3(pit.size.x + RIM * 2.0, RIM_HEIGHT, RIM),
			Vector3(mid.x, RIM_HEIGHT * 0.5, mid.y + s * (pit.size.y + RIM) * 0.5), gold)
		# Die Enden sind offen: das Band taucht unter die Tischkante ins Dunkle.
		_box("RahmenX", Vector3(RIM, RIM_HEIGHT + LIP, pit.size.y),
			Vector3(mid.x + s * (pit.size.x + RIM) * 0.5, (RIM_HEIGHT - LIP) * 0.5, mid.y), gold)
		_box("Ende", Vector3(0.1, DEPTH, pit.size.y), Vector3(mid.x + s * run * 0.5, -DEPTH * 0.5, mid.y), _lit(DARK))
		var edge := mid.x + s * pit.size.x * 0.5
		var gape := DEPTH - LIP
		_shade("Schleier", Vector2(pit.size.y, gape), Vector3(edge + s * 0.02, -LIP - gape * 0.5, mid.y),
			Basis(Vector3.BACK, Vector3.UP, Vector3.LEFT), PackedFloat32Array([1.0, 0.82, 0.4, 0.0]))
		_shade("Kantenschatten", Vector2(pit.size.y, EDGE_SHADE), Vector3(edge - s * EDGE_SHADE * 0.5, -DEPTH + 0.03, mid.y),
			Basis(Vector3.BACK, Vector3.RIGHT * s, Vector3.UP * s), PackedFloat32Array([0.75, 0.4, 0.12, 0.0]))
	var side := rail_rect()
	_box("Leistenbett", Vector3(side.size.x, RAIL_HEIGHT, side.size.y),
		Vector3(side.get_center().x, RAIL_HEIGHT * 0.5, side.get_center().y), _lit(LexikonRailView.INK))

func _box(part: String, box_size: Vector3, pos: Vector3, material: Material) -> void:
	var mesh := BoxMesh.new()
	mesh.size = box_size
	var node := MeshInstance3D.new()
	node.name = part
	node.mesh = mesh
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	node.position = pos

## Ein Verlauf ins Dunkle: alphas von oben (lokal +Y) nach unten, gleich verteilt.
func _shade(part: String, quad_size: Vector2, pos: Vector3, turn: Basis, alphas: PackedFloat32Array) -> void:
	var ramp := Gradient.new()
	ramp.offsets = PackedFloat32Array(range(alphas.size()).map(func(i: int) -> float: return i / float(alphas.size() - 1)))
	ramp.colors = PackedColorArray(Array(alphas).map(func(a: float) -> Color: return Color(DARK, a)))
	var look := GradientTexture2D.new()
	look.gradient = ramp
	look.width = 4
	look.height = 128
	look.fill_to = Vector2(0.0, 1.0)
	var mesh := QuadMesh.new()
	mesh.size = quad_size
	var node := MeshInstance3D.new()
	node.name = part
	node.mesh = mesh
	var m := _lit(Color.WHITE)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_texture = look
	m.render_priority = 8  # über Glas und Schrift der Körper dahinter
	node.material_override = m
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	node.transform = Transform3D(turn, pos)

static func _lit(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = color
	return m

static func _metal(color: Color) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = TableBodyView.SHADER
	m.set_shader_parameter("tint", color)
	m.set_shader_parameter("gloss", 0.8)
	m.set_shader_parameter("mesh_normals", true)
	return m

## Ein gemalter Schirm flach auf rect: u = Bild-rechts, v = Bild-unten.
func _screen(part: String, rect: Rect2, y: float, content: Control) -> SubViewport:
	var port := SubViewport.new()
	port.name = part + "Bild"
	port.disable_3d = true
	port.size = Vector2i((Vector2(rect.size.y, rect.size.x) * LexikonBand.PX).round())
	port.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add_child(port)
	content.size = Vector2(port.size)
	port.add_child(content)
	var plane := PlaneMesh.new()
	plane.size = Vector2(rect.size.y, rect.size.x)
	var node := MeshInstance3D.new()
	node.name = part
	node.mesh = plane
	node.basis = Basis(Vector3.UP, -PI * 0.5)
	node.position = Vector3(rect.get_center().x, y, rect.get_center().y)
	var look := _lit(Color.WHITE)
	look.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	look.albedo_texture = port.get_texture()
	node.material_override = look
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return port

# --- Stand --------------------------------------------------------------------------

func offset() -> float:
	return _offset

func max_offset() -> float:
	return maxf(LexikonBand.length(rows) - window_height(), 0.0)

func moving() -> bool:
	return _dragging or absf(_speed) > 0.0 or (_tween != null and _tween.is_running())

## Der EINE Schreiber: state = {offset, open}; weich fährt das Band dorthin.
func seat(state: Dictionary, hard: bool) -> void:
	_stop()
	_open(String(state.get("open", open_id)))
	var goal := clampf(float(state.get("offset", _offset)), 0.0, max_offset())
	if hard or not is_inside_tree():
		_set_offset(goal)
		return
	# Weite Sprünge setzen eine Grubenlänge vor dem Ziel neu an.
	var way := goal - _offset
	if absf(way) > window_height():
		_set_offset(goal - signf(way) * window_height())
	_glide(goal, JUMP_TIME)

## Der harte Weg: kein Schwung, keine Fahrt, kein Griff.
func settle_hard() -> void:
	_stop()
	release_hard()
	_set_offset(clampf(_offset, 0.0, max_offset()))
	band.settle_hard()
	_paint_band()

func _stop() -> void:
	_speed = 0.0
	if _tween != null:
		_tween.kill()
		_tween = null

func _glide(goal: float, time: float) -> void:
	_stop()
	_tween = create_tween()
	_tween.tween_method(_set_offset, _offset, clampf(goal, 0.0, max_offset()), time) \
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

func _set_offset(v: float) -> void:
	_offset = v
	_belt.position.x = v
	band.set_view(v)
	_paint_band()
	_choose_bodies()
	_write_rail()

## Baut die Ordnung neu (neuer Katalog oder anderes Fach), der Stand bleibt.
func refresh() -> void:
	rows = LexikonBand.rows(open_id)
	_wanted_rows = Vector2i(-1, -1)
	band.set_rows(rows)
	var tiers: Array[int] = []
	for row in rows:
		if row["kind"] == LexikonBand.KIND_GROUP and row.has("rarity"):
			tiers.append(int(row["rarity"]))
	rail.set_chapters(LexikonBand.chapters(rows), tiers)
	_set_offset(clampf(_offset, 0.0, max_offset()))

func _open(id: String) -> void:
	if id == open_id:
		return
	open_id = id
	refresh()

func set_owned(ids: Dictionary) -> void:
	if ids == band.owned:
		return
	band.set_owned(ids)
	_paint_band()

func _paint_band() -> void:
	_band_paint = PAINT_FRAMES
	_band_port.render_target_update_mode = SubViewport.UPDATE_ALWAYS

func _write_rail() -> void:
	if rail.set_state({"offset": _offset, "window": window_height(), "back": not _back.is_empty(),
			"forward": not _forward.is_empty(), "hover": _hover_rail}):
		_rail_paint = PAINT_FRAMES
		_rail_port.render_target_update_mode = SubViewport.UPDATE_ALWAYS

func _process(delta: float) -> void:
	if not _dragging and absf(_speed) > 0.0:
		_coast(delta)
	if band.flashing():
		band.advance(delta)
		_paint_band()
	_build_next_body()
	_band_paint = _count_down(_band_port, _band_paint)
	_rail_paint = _count_down(_rail_port, _rail_paint)

static func _count_down(port: SubViewport, frames: int) -> int:
	if frames == 0:
		port.render_target_update_mode = SubViewport.UPDATE_DISABLED
	return maxi(frames - 1, -1)

func _coast(delta: float) -> void:
	_speed *= exp(-FRICTION * delta)
	var v := _offset + _speed * delta
	if v <= 0.0 or v >= max_offset():
		_speed = 0.0
		_set_offset(clampf(v, 0.0, max_offset()))
	elif absf(_speed) < REST_SPEED:
		_speed = 0.0
		_glide(snap_goal(v), SNAP_TIME)
	else:
		_set_offset(v)

## Die nächste Zeilen-Oberkante, wenn sie nah genug liegt.
func snap_goal(v: float) -> float:
	var index := LexikonBand.index_at(rows, v + TOP_AIR)
	var best := v
	var reach := SNAP_REACH
	for i in [index, index + 1]:
		if i < rows.size():
			var edge := float(rows[i]["v"]) - TOP_AIR
			if absf(edge - v) < reach:
				reach = absf(edge - v)
				best = edge
	return clampf(best, 0.0, max_offset())

# --- Körper -------------------------------------------------------------------------

## Was im Fenster und unter seinen Kanten liegt, je eine Zeile davor und danach.
func _choose_bodies() -> void:
	if rows.is_empty():
		return
	var span := Vector2i(maxi(LexikonBand.index_at(rows, _offset - RUNOUT) - 1, 0),
		mini(LexikonBand.index_at(rows, _offset + window_height() + RUNOUT) + 1, rows.size() - 1))
	if span == _wanted_rows:
		return
	_wanted_rows = span
	_wanted.clear()
	var keys := {}
	for i in range(span.x, span.y + 1):
		for spec in LexikonBand.bodies(rows[i]):
			_wanted.append(spec)
			keys[spec["key"]] = true
	for key: String in _bodies:
		(_bodies[key]["node"] as Node3D).visible = keys.has(key)
	for spec in _wanted:
		if _bodies.has(spec["key"]):
			_seat_body(spec)

func wanted_bodies() -> Array[Dictionary]:
	return _wanted

func body_of(key: String) -> Node3D:
	return _bodies[key]["node"] if _bodies.has(key) else null

func body_count() -> int:
	return _bodies.size()

## Höchstens EIN neuer Körper je Bild, damit das Ziehen nicht stockt; der nächste zum Fenster zuerst.
func _build_next_body() -> void:
	if absf(_speed) > BUILD_SPEED:
		return
	var next := {}
	var nearest := INF
	var mid := _offset + window_height() * 0.5
	for spec in _wanted:
		if not _bodies.has(spec["key"]) and absf(float(spec["v"]) - mid) < nearest:
			nearest = absf(float(spec["v"]) - mid)
			next = spec
	if next.is_empty():
		return
	var node := _make_body(next)
	_bodies[next["key"]] = {"node": node, "rest": Vector3.ZERO}
	_seat_body(next)
	_drop_old_bodies()

func _seat_body(spec: Dictionary) -> void:
	var entry: Dictionary = _bodies[spec["key"]]
	var node: Node3D = entry["node"]
	var pit := pit_rect()
	var lift := DieBuilder.HALF_EXTENT * DiceTrayView.DIE_SCALE \
		if spec["type"] in [LexikonBand.BODY_DIE, LexikonBand.BODY_MATERIAL] else 0.0
	entry["rest"] = Vector3(pit.end.x - float(spec["v"]), -DEPTH + 0.06 + lift, pit.position.y + float(spec["u"]))
	node.position = entry["rest"] + Vector3.UP * (HOVER_LIFT if spec["key"] == _hover_key else 0.0)
	_used.erase(spec["key"])
	_used.append(spec["key"])

func _drop_old_bodies() -> void:
	var at := 0
	while _bodies.size() > BODY_CACHE and at < _used.size():
		var key := _used[at]
		if (_bodies[key]["node"] as Node3D).visible:
			at += 1
			continue
		(_bodies[key]["node"] as Node3D).queue_free()
		_bodies.erase(key)
		_used.remove_at(at)

func _make_body(spec: Dictionary) -> Node3D:
	var id := String(spec["id"]).get_slice(":", 1)
	match String(spec["type"]):
		LexikonBand.BODY_DISK:
			var disk := CharmDiskView.new(_charm(id))
			_belt.add_child(disk)
			return disk
		LexikonBand.BODY_DIE:
			var def := DieDefinition.standard()
			def.essence_id = id
			return _die(def)
		LexikonBand.BODY_MATERIAL:
			var def := DieDefinition.standard()
			for face in def.faces.size():
				def.set_face_material(face, id, spec["level"])
			return _die(def)
		LexikonBand.BODY_STICK:
			return StampStick.bedded(Lexikon.stamp_pack(spec["id"]), _belt, true)
		LexikonBand.BODY_PART:
			var pin := ComboPartBody.new()
			_belt.add_child(pin)
			pin.setup(ComboPart.make(id))
			return pin
		LexikonBand.BODY_PACK:
			var hull := CardPackView.new()
			_belt.add_child(hull)
			if id == "module":
				hull.setup_module_bag(ModulePack.GRADE_COMMON)
			else:
				hull.setup_pack(id, CardPack.rarities_of(id)[0])
			hull.rotation.y = -PI / 2.0
			hull.set_body_scale(CardPackView.BODY_SCALE)
			return hull
	var chip := ChipStackView.make_chip(spec["level"], true)
	_belt.add_child(chip)
	return chip

func _die(def: DieDefinition) -> Node3D:
	var die := FloatingDie.build_ghost(def)
	_belt.add_child(die)
	(die.get_node("RigidBody3D/Faces") as DieFaceDisplay).set_pool_enabled(false)
	return die

static var _charms := {}

static func _charm(id: String) -> Charm:
	if _charms.is_empty():
		for charm in Charm.all():
			_charms[charm.id] = charm
	return _charms.get(id)

func _lift(key: String) -> void:
	if key == _hover_key:
		return
	for pair: Array in [[_hover_key, 0.0], [key, HOVER_LIFT]]:
		if _bodies.has(pair[0]):
			var entry: Dictionary = _bodies[pair[0]]
			(entry["node"] as Node3D).position = (entry["rest"] as Vector3) + Vector3.UP * float(pair[1])
	_hover_key = key

# --- Zeiger -------------------------------------------------------------------------

## Der Strahl auf der Ebene y (lokal), als Punkt in Einheiten ab der Bild-oben-links-Ecke von rect.
func _on_plane(origin: Vector3, dir: Vector3, y: float, rect: Rect2) -> Vector2:
	var from := to_local(origin)
	var way := global_transform.basis.inverse() * dir
	if way.y > -0.0001:
		return Vector2(-1000.0, -1000.0)
	var hit := from + way * ((y - from.y) / way.y)
	return Vector2(hit.z - rect.position.y, rect.end.x - hit.x)

func zone_at(origin: Vector3, dir: Vector3) -> Zone:
	var pit := pit_rect()
	if Rect2(Vector2.ZERO, Vector2(pit.size.y, pit.size.x)).has_point(_on_plane(origin, dir, 0.0, pit)):
		return Zone.BAND
	var side := rail_rect()
	if Rect2(Vector2.ZERO, Vector2(side.size.y, side.size.x)).has_point(_on_plane(origin, dir, RAIL_HEIGHT, side)):
		return Zone.RAIL
	return Zone.NONE

func band_point(origin: Vector3, dir: Vector3) -> Vector2:
	return _on_plane(origin, dir, -DEPTH, pit_rect())

func rail_point(origin: Vector3, dir: Vector3) -> Vector2:
	return _on_plane(origin, dir, RAIL_HEIGHT, rail_rect())

## Der Zeiger ohne Druck: Wort hellt auf, Körper hebt sich. live = false räumt auf.
func hover(origin: Vector3, dir: Vector3, live: bool) -> void:
	var zone := zone_at(origin, dir) if live and not _dragging and not moving() else Zone.NONE
	var at := band_point(origin, dir) if zone == Zone.BAND else Vector2(-1.0, -1.0)
	if band.set_hover(at):
		_paint_band()
	_lift(_body_at(at) if zone == Zone.BAND else "")
	_hover_rail = rail.hit_at(rail_point(origin, dir)) if zone == Zone.RAIL else LexikonRailView.NOTHING
	_write_rail()

func _body_at(at: Vector2) -> String:
	var v := at.y + _offset
	for spec in _wanted:
		var half := Vector2(3.1, 3.3) if spec["type"] == LexikonBand.BODY_DISK else Vector2(1.7, 1.7)
		if absf(float(spec["u"]) - at.x) < half.x and absf(float(spec["v"]) - v) < half.y:
			return spec["key"]
	return ""

func pressing() -> bool:
	return _press != Zone.NONE

## Druck auf Band oder Leiste; false = daneben.
func press(origin: Vector3, dir: Vector3, screen_px: Vector2) -> bool:
	var zone := zone_at(origin, dir)
	if zone == Zone.NONE:
		return false
	_stop()
	_press = zone
	_press_px = screen_px
	_dragging = false
	if zone == Zone.BAND:
		var at := band_point(origin, dir)
		_press_v = at.y + _offset
		_press_hit = band.pick(at)
	else:
		_press_hit = rail.hit_at(rail_point(origin, dir))
	return true

func drag(origin: Vector3, dir: Vector3, screen_px: Vector2, delta: float) -> void:
	if _press == Zone.NONE:
		return
	if not _dragging and screen_px.distance_to(_press_px) <= DRAG_PX:
		return
	if not _dragging:
		_dragging = true
		band.set_hover(Vector2(-1.0, -1.0))
		_lift("")
		if _press == Zone.BAND:
			_press_v = band_point(origin, dir).y + _offset  # sonst ruckt es um die Schwelle
	var goal := _offset
	if _press == Zone.BAND:
		goal = _press_v - band_point(origin, dir).y
	elif String(_press_hit["kind"]) == LexikonRailView.HIT_CHAPTER:
		goal = rail.belt_v(rail_point(origin, dir).y) - window_height() * 0.5
	goal = clampf(goal, 0.0, max_offset())
	if _press == Zone.BAND and delta > 0.0:
		_speed = lerpf(_speed, clampf((goal - _offset) / delta, -MAX_SPEED, MAX_SPEED), 1.0 - exp(-18.0 * delta))
	if not is_equal_approx(goal, _offset):
		_set_offset(goal)

func release(screen_px: Vector2) -> void:
	if _press == Zone.NONE:
		return
	var zone := _press
	var hit := _press_hit
	var clicked := not _dragging and screen_px.distance_to(_press_px) <= DRAG_PX
	_press = Zone.NONE
	_dragging = false
	if clicked:
		_click(zone, hit)
	elif zone == Zone.BAND and absf(_speed) < REST_SPEED:
		_glide(snap_goal(_offset), SNAP_TIME)

## Loslassen ohne Folge (die Kamera fährt weg, der Lauf wechselt).
func release_hard() -> void:
	_press = Zone.NONE
	_dragging = false
	_speed = 0.0
	band.set_hover(Vector2(-1.0, -1.0))
	_lift("")

func _click(zone: Zone, hit: Dictionary) -> void:
	match String(hit["kind"]):
		"link":
			go_to(hit["id"])
		"disk":
			toggle(hit["id"])
		LexikonRailView.HIT_BACK:
			step_back()
		LexikonRailView.HIT_FORWARD:
			step_forward()
		LexikonRailView.HIT_CHAPTER:
			go_to_chapter(hit["chapter"], hit["rarity"])
		_:
			if zone == Zone.BAND:
				_glide(snap_goal(_offset), SNAP_TIME)

## Eine Rad-Kerbe: eine Zeile weiter.
func scroll(steps: int) -> void:
	if rows.is_empty() or pressing():
		return
	var goal := _offset
	if steps > 0:
		goal = float(rows[mini(LexikonBand.index_at(rows, _offset + TOP_AIR + 0.05) + 1, rows.size() - 1)]["v"]) - TOP_AIR
	else:
		goal = float(rows[LexikonBand.index_at(rows, maxf(_offset + TOP_AIR - 0.05, 0.0))]["v"]) - TOP_AIR
	_glide(goal, STEP_TIME)

# --- Sprünge und Verlauf --------------------------------------------------------------

## Klick auf eine Diskette: ihr Fach auf oder zu; die Reihe bleibt unter dem Zeiger stehen.
func toggle(charm_id: String) -> void:
	var before := LexikonBand.index_of(rows, charm_id)
	if before < 0:
		return
	var seen := float(rows[before]["v"]) - _offset
	_stop()
	_open("" if charm_id == open_id else charm_id)
	_set_offset(clampf(float(rows[LexikonBand.index_of(rows, charm_id)]["v"]) - seen, 0.0, max_offset()))
	sound.emit(&"card_lift" if open_id != "" else &"card_drop")
	var foot := _drawer_foot()
	if foot > _offset + window_height():
		_glide(foot - window_height() + TOP_AIR, SNAP_TIME)

func _drawer_foot() -> float:
	for row in rows:
		if row["kind"] == LexikonBand.KIND_DRAWER:
			return float(row["v"]) + float(row["h"])
	return 0.0

## Springt zu einem Eintrag ("" = an den Anfang); remember = der alte Stand kommt in den Verlauf.
func go_to(id: String, hard := false, remember := true) -> bool:
	var entry := Lexikon.entry(id)
	if id != "" and entry.is_empty():
		return false
	var target: String = entry.get("id", "")
	if remember:
		_remember()
	var wants_open := target if String(entry.get("category", "")) == Lexikon.CAT_CHARMS else open_id
	_open(wants_open)
	var index := LexikonBand.index_of(rows, target) if target != "" else 0
	if index < 0:
		return false
	var row := rows[index]
	# Etwas Luft darüber, damit der Zusammenhang sichtbar bleibt.
	var air := minf(3.0, maxf((window_height() - float(row["h"])) * 0.25, 0.0)) if target != "" else 0.0
	seat({"offset": float(row["v"]) - air}, hard)
	if target != "":
		band.flash(index)
	sound.emit(&"shop_flip")
	return true

func go_to_chapter(chapter: String, rarity := -1) -> void:
	_remember()
	seat({"offset": LexikonBand.chapter_start(rows, chapter, rarity)}, false)
	sound.emit(&"shop_flip")

func _here() -> Dictionary:
	return {"offset": _offset, "open": open_id}

func _remember() -> void:
	_back.append(_here())
	if _back.size() > HISTORY_MAX:
		_back.pop_front()
	_forward.clear()

func can_back() -> bool:
	return not _back.is_empty()

func can_forward() -> bool:
	return not _forward.is_empty()

func step_back() -> void:
	if _back.is_empty():
		return
	_forward.append(_here())
	seat(_back.pop_back(), false)
	sound.emit(&"ui_click")

func step_forward() -> void:
	if _forward.is_empty():
		return
	_back.append(_here())
	seat(_forward.pop_back(), false)
	sound.emit(&"ui_click")

## Neuer Lauf: Anfang des Bands, leerer Verlauf.
func reset() -> void:
	_back.clear()
	_forward.clear()
	release_hard()
	seat({"offset": 0.0, "open": ""}, true)
	settle_hard()
