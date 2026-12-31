class_name LevelShaftBody
extends Node3D
## Der LEVEL-SCHACHT in der Mitte des Rads (QuarterWheelView): je Level ein Block. Er steigt im Fach des laufenden Viertels,
## am Ende des Viertels ziehen alle in den Schacht unter der Anzeige; je LevelStack.STOREY ein Stockwerk, ein volles preßt
## sich und sinkt. Mit dem Sieg schließt ein Messingring. Ein DECKEL verschließt ihn, solange dort etwas anderes steht.
## Lokal: Ursprung = Mitte des Rads auf der Tischfläche, +X Bild-oben, +Z Bild-rechts; Winkel laufen von oben nach rechts.
## Maße in Entwurfs-Einheiten, UNIT davon ist eine Einheit der Hub-Seite.

const UNIT := 0.02714282
const HOLE := 6.75
const LID_TIME := QuarterWheelView.LID_TIME
const DIP_TIME := 0.16
const SEAL_TIME := QuarterWheelView.SEAL_TIME

const FLOOR_Y := -0.62
const BLOCK := Vector3(0.45, 0.25, 0.56)
const BLOCK_BEVEL := 0.085
## Die Ringe eines Stockwerks, frei und gepreßt.
const RING_AT: Array[float] = [6.10, 5.06]
const RING_PRESSED: Array[float] = [5.10, 4.17]
const PRESSED := 0.825
const SHAFT_DEEP := 34.0
## So tief dürfen die Stockwerke reichen, und so weit sinkt eines höchstens.
const DEEP_ROOM := 19.0
const DROP_MAX := 3.2
const STOREYS_SHOWN := 22
const RINGS_BUILT := 24
## Der Schacht lehnt sich zur Kamera des Hubs, sonst sähe man nur die nahe Wand.
const LEAN := -0.2224
const TRAY_Y := 0.27
const LAYER := 0.52
## So hoch heben Kragen und Anzeige; mit dem Deckel sinken sie darunter.
const HEAD_SINK := 0.4

const LOOSE_COLOR := Color(1.0, 0.80, 0.10)
const TEN_COLOR := Color(1.0, 0.93, 0.66)
const FIFTY_COLOR := Color(1.0, 0.58, 0.20)
## Im Schacht wechselt die Farbe von Viertel zu Viertel.
const KEPT_COLORS: Array[Color] = [Color(0.30, 0.86, 1.0), Color(0.22, 0.50, 1.0)]
const MARK_COLOR := Color("#3a2500")
const NUMBER_COLOR := Color("#f4f6ff")
const WORD_COLOR := Color("#9a9cc8")
const WON_COLOR := Color("#ffb84d")
const NUMBER_WIDE := 3.45
const MARKS_BUILT := 24
const STONES_BUILT := 1700
const WORD := "Schacht"
const WON_WORD := "GEWONNEN"

var _banked: Array[int] = []
var _levels := 0
var _need := Stage.LEVELS_PER_GOAL
var _goal := 0
var _won := false
var _known := false
var _lid_goal := 1.0
var _dip_goal := 1.0
var _lid := 1.0
var _dip := 1.0
var _turn := 0.0

var _clock := 0.0
## Das Fach und wie lange es noch wächst.
var _pieces: Array[Dictionary] = []
var _grow_end := 0.0
## Der Umzug (LevelStack.move) samt base, {} = keiner.
var _move: Dictionary = {}
var _seal := 0.0
var _dirty := true
var _stones_shown := 0
var _number := 0

var _places: Array[Vector2] = []
var _well: Node3D
var _head: Node3D
var _stones: MultiMeshInstance3D
var _storeys: Array[MeshInstance3D] = []
var _marks: Array[Label3D] = []
var _lid_plate: MeshInstance3D
var _number_label: Label3D
var _word_label: Label3D
var _foot_label: Label3D
var _wall_skin: ShaderMaterial
var _collar_skin: ShaderMaterial
var _cap_skin: ShaderMaterial
var _lid_skin: ShaderMaterial

## at = Mitte des Rads auf dem Tisch, unit = Welt je Einheit der Hub-Seite, display = TableScreen.display_skin().
func setup(at: Vector3, unit: float, display: ShaderMaterial = null) -> void:
	position = at
	scale = Vector3.ONE * unit / UNIT
	if _well == null:
		_build()
	if display != null:
		for key: String in ["screen_texture", "display_map", "emission_energy"]:
			_lid_skin.set_shader_parameter(key, display.get_shader_parameter(key))
	_dirty = true

# --- Schreiber -------------------------------------------------------------------------------------

## state: {banked: Array[int] (Level je geschlossenem Viertel), levels, need, goal (Laufziel), won, turn (Viertel oben, ab 0),
## lid (Deckel zu), dip (das Fach taucht unter)}. Mehr Level steigen auf, ein neu geschlossenes Viertel zieht um, jeder andere Sprung steht sofort.
func seat(state: Dictionary, hard := false) -> void:
	var banked: Array[int] = []
	banked.assign(state.get("banked", []))
	var levels := int(state.get("levels", 0))
	var need := int(state.get("need", _need))
	if not is_equal_approx(_turn, float(state.get("turn", 0.0))):
		_turn = float(state.get("turn", 0.0))
		_dirty = true
	_lid_goal = float(bool(state.get("lid", false)))
	_dip_goal = maxf(_lid_goal, float(bool(state.get("dip", false))))
	if int(state.get("goal", _goal)) != _goal:
		_goal = int(state["goal"])
		_dirty = true
	var won := bool(state.get("won", false))
	if not _known or banked != _banked or levels != _levels or need != _need or won != _won:
		_take(banked, levels, need, won)
	if hard:
		settle_hard()

func _take(banked: Array[int], levels: int, need: int, won: bool) -> void:
	var closed := _known and banked.size() == _banked.size() + 1 and banked.slice(0, _banked.size()) == _banked
	var grows := _known and banked == _banked and need == _need and won == _won and levels > _levels
	var was := _levels
	var needed := _need
	_banked = banked
	_levels = levels
	_need = need
	_won = won
	_dirty = true
	if closed:
		_move = LevelStack.move(_base() - banked.back(), banked.back(), needed)
		_move["base"] = _base() - int(banked.back())
		_clock = 0.0
		_seal = 0.0
		_pieces = LevelStack.rest(int(banked.back()), needed)
		if (_move["stones"] as Array).is_empty():
			_end_move()
	elif grows and _move.is_empty():
		_clock = 0.0
		_pieces = LevelStack.grow(was, levels, need)
		_grow_end = LevelStack.grow_time(_pieces)
	elif not grows:
		_known = true
		_rest()
	_known = true

func _base() -> int:
	return _banked.reduce(func(sum: int, levels: int) -> int: return sum + levels, 0)

## Alles liegt, wo es hingehört.
func _rest() -> void:
	_move = {}
	_grow_end = 0.0
	_pieces = LevelStack.rest(_levels, _need)
	_seal = float(_won)
	_dirty = true

func _end_move() -> void:
	_move = {}
	_grow_end = 0.0
	_pieces = LevelStack.rest(_levels, _need)
	_dirty = true

## Der harte Weg: jeder Block am Ziel, Deckel und Ring auch.
func settle_hard() -> void:
	_rest()
	_lid = _lid_goal
	_dip = _dip_goal
	_write()

## Schneidet die Anzeige gerade ein Loch? Erst der ganz geschlossene Deckel schließt es.
func hole_open() -> bool:
	return _lid < 1.0

func animating() -> bool:
	return not _move.is_empty() or _clock < _grow_end or _seal < float(_won) or not is_equal_approx(_lid, _lid_goal) or not is_equal_approx(_dip, _dip_goal)

func moving() -> bool:
	return not _move.is_empty()

## So viele Level liegen im Schacht.
func number_shown() -> int:
	return _number

func stones_shown() -> int:
	return _stones_shown

func _process(delta: float) -> void:
	if not _dirty and not animating():
		return
	_dirty = false
	_clock += delta
	_lid = move_toward(_lid, _lid_goal, delta / LID_TIME)
	_dip = move_toward(_dip, _dip_goal, delta / DIP_TIME)
	if not _move.is_empty() and _clock >= float(_move["end"]):
		_end_move()
	elif _move.is_empty() and _won:
		_seal = move_toward(_seal, 1.0, delta / SEAL_TIME)
	_write()

# --- Lage ------------------------------------------------------------------------------------------

static func around(angle: float, radius: float, y: float) -> Vector3:
	return Vector3(cos(angle) * radius, y, sin(angle) * radius)

## Platz und Winkel eines Sitzes im Fach des oben stehenden Viertels.
static func seat_pose(seat: Vector3i) -> Array:
	var angle := QuarterWheelView.seat_angle(seat.x, seat.y)
	return [around(angle, QuarterWheelView.TRAY_ROWS[seat.x] * UNIT, TRAY_Y + float(seat.z) * LAYER), angle]

static func _ease_back(share: float) -> float:
	var x := clampf(share, 0.0, 1.0) - 1.0
	return 1.0 + 2.4 * x * x * x + 1.4 * x * x

static func _share(now: float, from: float, to: float) -> float:
	return clampf((now - from) / maxf(to - from, 0.00001), 0.0, 1.0)

static func _soft(now: float, from: float, to: float) -> float:
	return smoothstep(0.0, 1.0, _share(now, from, to))

## Zu welchem Viertel ein Level des Schachts gehört, sagt seine Farbe.
func _kept_color(mark: int) -> Color:
	var sum := 0
	for i in _banked.size():
		sum += _banked[i]
		if mark <= sum:
			return KEPT_COLORS[i % KEPT_COLORS.size()]
	return KEPT_COLORS[0]

func _write() -> void:
	if _well == null:
		return
	visible = _lid < 1.0
	if not visible:
		_stones_shown = 0
		_number = _base()
		return
	var head := smoothstep(0.0, 0.7, _lid)
	_head.position.y = -HEAD_SINK * head
	_lid_plate.visible = _lid > 0.0
	_lid_skin.set_shader_parameter("shut", _lid)
	_stones_shown = 0
	var marks: Array[Array] = []
	_write_shaft()
	_write_tray(marks)
	_stones.multimesh.visible_instance_count = _stones_shown
	for i in _marks.size():
		_marks[i].visible = i < marks.size()
		if i < marks.size():
			_marks[i].position = marks[i][0]
			_marks[i].text = marks[i][1]

func _put(at: Vector3, angle: float, color: Color, glow := 0.0, dark := 0.0, size := Vector3.ONE) -> void:
	if _stones_shown >= STONES_BUILT:
		return
	var c := cos(angle)
	var s := sin(angle)
	_stones.multimesh.set_instance_transform(_stones_shown, Transform3D(Basis(Vector3(c, 0.0, s) * size.x, Vector3(0.0, size.y, 0.0), Vector3(-s, 0.0, c) * size.z), at))
	_stones.multimesh.set_instance_color(_stones_shown, color)
	_stones.multimesh.set_instance_custom_data(_stones_shown, Color(glow, dark, 0.0, 0.0))
	_stones_shown += 1

func _write_shaft() -> void:
	var base := int(_move["base"]) if not _move.is_empty() else _base()
	var sinks: Array = _move.get("sinks", [])
	var first := LevelStack.storeys_full(base)
	var sunk := float(first)
	var glow := 0.0
	var pressing := {}
	for i in sinks.size():
		var from: float = sinks[i][0]
		var to: float = sinks[i][1]
		var calm := to - from > 0.3
		sunk += _ease_back(_share(_clock, from, to)) if calm else _soft(_clock, from, to)
		pressing[first + i] = _soft(_clock, from - (0.2 if calm else 0.05), from + 0.02)
		if not calm:
			glow = maxf(glow, 0.45 * _soft(_clock, sinks[0][0] - 0.1, sinks[0][0] + 0.2) * (1.0 - _share(_clock, sinks.back()[1], sinks.back()[1] + 0.6)))
		elif _clock > from - 0.12:
			glow = maxf(glow, 1.0 - _share(_clock, from - 0.05, from + 0.55))
	var deep := LevelStack.depths(sunk, DEEP_ROOM, DROP_MAX)
	var top := deep.size() - 1
	var pressed := func(j: int) -> float: return 1.0 if float(j) < sunk - 0.6 else float(pressing.get(j, 0.0))
	for i in _storeys.size():
		var j := top - i
		_storeys[i].visible = j >= 0
		if j < 0:
			continue
		var skin := _storeys[i].material_override as ShaderMaterial
		var tight: float = pressed.call(j)
		_storeys[i].position.y = FLOOR_Y - deep[j]
		_storeys[i].scale = Vector3(lerpf(1.0, PRESSED, tight), 1.0, lerpf(1.0, PRESSED, tight))
		skin.set_shader_parameter("dark", 1.0 - exp(-deep[j] * 0.075))
		skin.set_shader_parameter("brass", LevelStack.packed(j, sunk))
		skin.set_shader_parameter("glow", glow * exp(-deep[j] * 0.3))
		skin.set_shader_parameter("open", 1.0 if j < top or is_equal_approx(sunk, float(top)) else smoothstep(0.0, 0.8, sunk - float(top - 1)))
		skin.set_shader_parameter("full", float(float(j) < sunk - 0.01 or tight > 0.5))
	for mark in range(maxi(0, top - STOREYS_SHOWN) * LevelStack.STOREY + 1, base + 1):
		_put_kept(mark, deep, pressed, glow, 0.0, 0.0)
	_number = base
	var last := -INF
	for stone: Dictionary in _move.get("stones", []):
		var land := float(stone["land"])
		if _clock >= land:
			_number += 1
			last = land
			if (int(stone["mark"]) - 1) / LevelStack.STOREY >= top - STOREYS_SHOWN:
				_put_kept(stone["mark"], deep, pressed, glow, exp((land - _clock) * 7.0), 0.25 * exp((land - _clock) * 18.0))
			continue
		var flight: Dictionary = _move["flights"][stone["flight"]]
		if int(flight["piece"]["value"]) > 1 and _clock > maxf(float(flight["arrive"]), land - 0.22):
			# Ein Zehner oder Fünfziger zerfällt über dem Schacht in seine Level.
			var way := _soft(_clock, maxf(float(flight["arrive"]), land - 0.22), land)
			var place := _places[(int(stone["mark"]) - 1) % LevelStack.STOREY]
			_put(_hover_of(flight).lerp(_landing_of(place), way), place.x, _kept_color(stone["mark"]), 1.0 - way, 0.0, Vector3.ONE * lerpf(0.4, 1.0, way))
	_wall_skin.set_shader_parameter("glow", glow)
	_wall_skin.set_shader_parameter("drop", deep[0])
	_collar_skin.set_shader_parameter("glow", glow)
	for skin: ShaderMaterial in [_collar_skin, _cap_skin]:
		skin.set_shader_parameter("seal", smoothstep(0.0, 1.0, _seal))
	_write_number(1.0 + 0.08 * exp((last - _clock) * 9.0))

func _put_kept(mark: int, deep: PackedFloat32Array, pressed: Callable, glow: float, heat: float, squash: float) -> void:
	var j := (mark - 1) / LevelStack.STOREY
	if j >= deep.size():
		return
	var place := _places[(mark - 1) % LevelStack.STOREY]
	var tight: float = pressed.call(j)
	var y := FLOOR_Y - deep[j] + BLOCK.y
	var at := around(place.x, lerpf(RING_AT[int(place.y)], RING_PRESSED[int(place.y)], tight), y)
	at.x += LEAN * y
	_put(at, place.x, _kept_color(mark), maxf(heat, tight * glow * 0.7 * float(deep[j] < 3.0)), 0.9 * (1.0 - exp(-deep[j] * 0.115)), Vector3(1.0, 1.0 - squash, 1.0))

func _landing_of(place: Vector2) -> Vector3:
	return around(place.x, RING_AT[int(place.y)], FLOOR_Y + BLOCK.y)

func _hover_of(flight: Dictionary) -> Vector3:
	if int(flight["piece"]["value"]) == LevelStack.FIFTY:
		return Vector3(3.6, 1.6, 0.0)
	return around(_places[(int(flight["mark"]) - 1) % LevelStack.STOREY].x + 0.5, 5.4, 1.5)

func _write_number(bump: float) -> void:
	var text := BigNumber.grouped(_number)
	_number_label.text = text
	var wide := _number_label.font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, _number_label.font_size).x * _number_label.pixel_size
	_number_label.scale = Vector3.ONE * minf(1.0, NUMBER_WIDE / maxf(wide, 0.01)) * bump
	var foot := "/%d" % _goal
	var tint := WORD_COLOR
	if _won and _move.is_empty():
		foot = WON_WORD
		tint = WON_COLOR
	elif _number > LevelStack.STOREY:
		foot = "%d×%d" % [LevelStack.storeys_full(_number), LevelStack.STOREY]
	_foot_label.text = foot
	_foot_label.modulate = tint
	_foot_label.scale = Vector3.ONE * (0.72 if foot.length() > 5 else 1.0)

## Das Fach dreht mit dem Rad; taucht es unter, sinkt alles durch die Anzeige.
func _write_tray(marks: Array[Array]) -> void:
	var flights := {}
	for flight: Dictionary in _move.get("flights", []):
		flights[flight["piece"]["seat"]] = flight
	var quarter := _banked.size() - int(not _move.is_empty())
	var turn := (float(quarter) - _turn) * PI * 0.5
	var high := 0
	for piece in _pieces:
		high = maxi(high, (piece["seat"] as Vector3i).z)
	var sink := -smoothstep(0.0, 1.0, _dip) * (0.7 + LAYER * float(high))
	for piece in _pieces:
		var born := float(piece["born"])
		if _move.is_empty() and (_clock < born or _clock > float(piece["dies"])):
			continue
		var value := int(piece["value"])
		var pose := seat_pose(piece["seat"])
		var at: Vector3 = pose[0]
		var angle: float = pose[1]
		var color := LOOSE_COLOR if value == 1 else (TEN_COLOR if value == LevelStack.TEN else FIFTY_COLOR)
		var glow := exp((born - _clock) * 6.0)
		var size := Vector3.ONE if value == 1 else Vector3.ONE * 1.04
		var flight: Dictionary = flights.get(piece["seat"], {})
		if not flight.is_empty() and _clock > float(flight["go"]):
			if _clock >= float(flight["arrive"]):
				continue
			var way := _soft(_clock, flight["go"], flight["arrive"])
			var arc := sin(way * PI)
			var goal := _hover_of(flight)
			if value == 1:
				var place := _places[(int(flight["mark"]) - 1) % LevelStack.STOREY]
				goal = _landing_of(place)
				angle = lerp_angle(angle, place.x, way)
				color = color.lerp(_kept_color(flight["mark"]), smoothstep(0.0, 1.0, way * 1.6 - 0.3))
			at = at.lerp(goal, way)
			at.y += arc * (2.0 if value == 1 else 1.4)
			glow = maxf(glow, arc * 0.35)
		else:
			var dies := float(piece["dies"])
			if _clock > dies - 0.22 and not is_inf(dies):
				var way := _soft(_clock, dies - 0.22, dies)
				var goal := seat_pose(piece["to"])
				at = at.lerp(goal[0], way)
				at.y += sin(way * PI) * 0.7
				angle = lerp_angle(angle, goal[1], way)
				glow = maxf(glow, way)
			elif value > 1:
				size *= 0.5 + 0.5 * _ease_back(_share(_clock, born, born + 0.2))
			else:
				at.y = lerpf(-0.4, at.y, _ease_back(_share(_clock, born, born + 0.22)))
			at = at.rotated(Vector3.UP, -turn)
			angle += turn
			at.y += sink
		if at.y + BLOCK.y * size.y <= 0.0 and _dip > 0.0:
			continue
		_put(at, angle, color, glow, 0.0, size)
		if value > 1 and marks.size() < _marks.size() and not _covered(piece):
			marks.append([at + Vector3(0.0, BLOCK.y * size.y + 0.02, 0.0), str(value)])

func _covered(piece: Dictionary) -> bool:
	var over: Vector3i = (piece["seat"] as Vector3i) + Vector3i(0, 0, 1)
	return _pieces.any(func(other: Dictionary) -> bool: return other["seat"] == over)

# --- Bau -------------------------------------------------------------------------------------------

func _build() -> void:
	_places = LevelStack.places()
	_well = Node3D.new()
	_well.name = "Schacht"
	_well.basis = Basis(Vector3.RIGHT, Vector3(LEAN, 1.0, 0.0), Vector3.BACK)
	add_child(_well)
	_head = Node3D.new()
	_head.name = "Kopf"
	add_child(_head)
	_wall_skin = _skin(preload("res://assets/shaders/level_shaft_wall.gdshader"))
	_mesh(lathe([Vector2(HOLE, 0.0), Vector2(HOLE, -1.0), Vector2(5.62, -1.25), Vector2(5.62, -SHAFT_DEEP)]), _wall_skin, _well)
	_mesh(lathe([Vector2(HOLE, 0.1 - SHAFT_DEEP), Vector2(0.01, 0.1 - SHAFT_DEEP)]), _flat(Color("#03030a")), _well)
	_mesh(lathe([Vector2(2.02, -0.55), Vector2(2.02, 1.0 - SHAFT_DEEP)]), _flat(Color("#0c0c22")), _well)
	_collar_skin = _skin(preload("res://assets/shaders/level_collar.gdshader"))
	_mesh(lathe([Vector2(6.72, -0.7), Vector2(6.72, 0.10), Vector2(6.82, 0.20), Vector2(7.16, 0.20), Vector2(7.28, 0.08), Vector2(7.28, 0.0)]), _collar_skin, _head)
	_cap_skin = _skin(preload("res://assets/shaders/level_collar.gdshader"))
	_mesh(lathe([Vector2(1.96, -0.05), Vector2(2.02, 0.02), Vector2(2.12, 0.02), Vector2(2.18, -0.12), Vector2(2.02, -0.7)]), _cap_skin, _head)
	_mesh(lathe([Vector2(1.98, -0.04), Vector2(0.01, -0.04)]), _flat(Color("#0d0c28")), _head)
	_number_label = StationParts.label(_head, "Zahl", "", Vector3(-0.05, 0.03, 0.0), 1.5, NUMBER_COLOR)
	_word_label = StationParts.label(_head, "Wort", WORD, Vector3(0.98, 0.03, 0.0), 0.72, WORD_COLOR)
	_foot_label = StationParts.label(_head, "Fuss", "", Vector3(-1.08, 0.03, 0.0), 0.84, WORD_COLOR)
	for label: Label3D in [_number_label, _word_label, _foot_label]:
		label.font = ThemeDB.fallback_font
	var ring := lathe([Vector2(6.72, 0.0), Vector2(4.40, 0.0), Vector2(4.40, -0.30)])
	for i in RINGS_BUILT:
		_storeys.append(_mesh(ring, _skin(preload("res://assets/shaders/level_storey.gdshader")), _well))
	_lid_skin = _skin(preload("res://assets/shaders/level_lid.gdshader"))
	_lid_plate = _mesh(lathe([Vector2(HOLE + 0.1, -0.02), Vector2(0.001, -0.02)]), _lid_skin, self)
	_lid_plate.name = "Deckel"
	var swarm := MultiMesh.new()
	swarm.transform_format = MultiMesh.TRANSFORM_3D
	swarm.use_colors = true
	swarm.use_custom_data = true
	swarm.mesh = block_mesh(BLOCK, BLOCK_BEVEL)
	swarm.instance_count = STONES_BUILT
	swarm.visible_instance_count = 0
	swarm.custom_aabb = AABB(Vector3(-15.0, -SHAFT_DEEP, -15.0), Vector3(30.0, SHAFT_DEEP + 6.0, 30.0))
	_stones = MultiMeshInstance3D.new()
	_stones.name = "Bloecke"
	_stones.multimesh = swarm
	_stones.material_override = _skin(preload("res://assets/shaders/level_block.gdshader"))
	_stones.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_stones)
	for i in MARKS_BUILT:
		var mark := StationParts.label(self, "Wert%d" % i, "", Vector3.ZERO, 0.66, MARK_COLOR)
		mark.font = ThemeDB.fallback_font
		mark.visible = false
		_marks.append(mark)

static func _skin(shader: Shader) -> ShaderMaterial:
	var skin := ShaderMaterial.new()
	skin.shader = shader
	return skin

static func _flat(color: Color) -> StandardMaterial3D:
	var skin := StandardMaterial3D.new()
	skin.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	skin.albedo_color = color
	skin.cull_mode = BaseMaterial3D.CULL_DISABLED
	return skin

static func _mesh(mesh: Mesh, skin: Material, host: Node3D) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = skin
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	host.add_child(node)
	return node

## Ein Drehkörper um die Hochachse aus dem Profil (Radius, Höhe).
static func lathe(profile: Array[Vector2], sides := 128) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in profile.size() - 1:
		var a := profile[k]
		var b := profile[k + 1]
		var way := (b - a).normalized()
		for i in sides:
			var from := TAU * float(i) / float(sides)
			var to := TAU * float(i + 1) / float(sides)
			for corner: Array in [[a, from], [b, from], [b, to], [a, from], [b, to], [a, to]]:
				tool.set_normal(around(corner[1], -way.y, way.x))
				tool.add_vertex(around(corner[1], corner[0].x, corner[0].y))
	return tool.commit()

## Ein Quader mit gebrochenen Kanten.
static func block_mesh(half: Vector3, bevel: float) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var signs: Array[float] = [-1.0, 1.0]
	for axis in 3:
		var u := (axis + 1) % 3
		var w := (axis + 2) % 3
		for side in signs:
			var face: Array[Vector3] = []
			for corner: Array in [[-1.0, -1.0], [1.0, -1.0], [1.0, 1.0], [-1.0, 1.0]]:
				var way := Vector3.ZERO
				way[axis] = side
				way[u] = corner[0]
				way[w] = corner[1]
				face.append(_block_corner(way, axis, half, bevel))
			_plate(tool, face)
			for other in signs:
				var from := Vector3.ZERO
				from[axis] = -1.0
				from[u] = side
				from[w] = other
				var to := from
				to[axis] = 1.0
				_plate(tool, [_block_corner(from, u, half, bevel), _block_corner(to, u, half, bevel),
					_block_corner(to, w, half, bevel), _block_corner(from, w, half, bevel)])
	for x in signs:
		for y in signs:
			for z in signs:
				var way := Vector3(x, y, z)
				_plate(tool, [_block_corner(way, 0, half, bevel), _block_corner(way, 1, half, bevel), _block_corner(way, 2, half, bevel)])
	return tool.commit()

static func _block_corner(way: Vector3, axis: int, half: Vector3, bevel: float) -> Vector3:
	var at := way * (half - Vector3.ONE * bevel)
	at[axis] = way[axis] * half[axis]
	return at

## Godot: im Uhrzeigersinn ist vorn.
static func _plate(tool: SurfaceTool, corners: Array[Vector3]) -> void:
	var out := (corners[1] - corners[0]).cross(corners[2] - corners[0]).normalized()
	if out.dot(corners[0]) > 0.0:
		corners.reverse()
	else:
		out = -out
	for i in range(1, corners.size() - 1):
		for corner: Vector3 in [corners[0], corners[i], corners[i + 1]]:
			tool.set_normal(out)
			tool.add_vertex(corner)
