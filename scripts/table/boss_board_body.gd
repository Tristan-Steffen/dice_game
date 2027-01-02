class_name BossBoardBody
extends Node3D
## Die BOSS-KETTE und das REGISTER auf der Hub-Seite: je Lampe des nächsten Bosses ein Glas, die des Hubs brennen golden vom
## oberen Ende her, am laufenden Boss wächst die Zahl der Hände cyan vom unteren. Darunter eine flache Wanne mit per_lamp
## Plätzen: volle 16 Bits leeren sie und zünden die nächste Lampe. Wo beides sitzt, sagt HubView.board_place.

## Lampe i ist eben angegangen.
signal lamp_lit(i: int)

const GOLD := Color(1.0, 0.74, 0.22)
const CYAN := Color(0.25, 0.9, 1.0)
const BIT := Color(0.5, 0.9, 1.0)
const LAMP_Y := 0.07
const BED_HIGH := 0.1
const RIM := 0.2
const RIM_HIGH := 0.12
const FLOOR := -0.3
## So tief fährt alles, wenn etwas anderes auf der Seite liegt.
const SINK := 0.9
const SINK_TIME := 0.25
## Zwischen zwei Bits, die liegen bleiben; viele auf einmal teilen sich BURST.
const BIT_TIME := 0.04
const BURST := 0.5
## So lange steht das volle Register, ehe es sich leert.
const FULL_TIME := 0.16
const FLASH_TIME := 0.5
## Der Blitz einer neuen Lampe und eines gelandeten Bits.
const FLASH_GAIN := 1.3
## Flach auf dem Tisch, Bild-oben = lokales −Z der Ebene.
const TURN := Basis(Vector3(0, 0, 1), Vector3(0, 1, 0), Vector3(-1, 0, 0))

var _place: Dictionary = {}
var _state: Dictionary = {}
var _stage: Node3D
var _lamps: MultiMesh
var _lamp_halos: MultiMesh
var _bits: MultiMesh
var _bit_halos: MultiMesh
var _lamp_at: Array[Vector3] = []
var _lamp_side := 1.0
var _bit_at: Array[Vector3] = []
var _bit_side := 1.0
var _hole := Rect2()

## Gezeigte Bits des Laufs und die, die noch fliegen.
var _seen := 0
var _held := 0
var _wait := 0.0
## Das Register steht voll, die Lampe dazu brennt noch nicht.
var _brim := false
var _up := 0.0
var _lamp_flash: Dictionary = {}
var _bit_flash: Dictionary = {}
var _dirty := true
## Zustand je Lampe und die Zahl der Bits, wie zuletzt geschrieben: 0 aus, 1 golden, 2 cyan.
var lamp_states := PackedByteArray()
var bits_lying := 0

## place aus HubView.board_place(); baut nur bei neuem Grundriß.
func setup(place: Dictionary, to_world: Callable) -> void:
	if place == _place:
		return
	_place = place.duplicate()
	if _stage != null:
		_stage.free()
	_stage = Node3D.new()
	_stage.name = "Buehne"
	add_child(_stage)
	_build_chain(StationParts.world_rect(place["lamps"], to_world), int(place["length"]), int(place["per"]))
	var outer := StationParts.world_rect(place["register"], to_world)
	_build_register(outer)
	var rim := RIM * (place["register"] as Rect2).size.x / outer.size.y
	_hole = (place["register"] as Rect2).grow(-rim)
	_dirty = true
	_pose()
	_write()

func is_built_for(place: Dictionary) -> bool:
	return place == _place

func _build_chain(w: Rect2, length: int, per: int) -> void:
	var lines := ceili(float(length) / float(per))
	var step := Vector2(w.size.x / lines, w.size.y / per)
	_lamp_side = minf(step.x, step.y) * 0.95
	_lamp_at.clear()
	var beds: Array[Transform3D] = []
	for l in lines:
		var x := w.end.x - step.x * (l + 0.5)
		var count := mini(per, length - l * per)
		beds.append(StationParts.cube(Vector3(_lamp_side + 0.16, BED_HIGH, step.y * count + 0.3),
			Vector3(x, 0.0, w.position.y + step.y * count * 0.5)))
		for c in count:
			_lamp_at.append(Vector3(x, LAMP_Y, w.position.y + step.y * (c + 0.5)))
	StationParts.swarm(_stage, "Bett", beds, StationParts.steel(Color(0.16, 0.17, 0.22), 0.3))
	lamp_states.resize(length)
	_lamps = _field("Lampen", length, _plane(), _shader("bit_lamp"))
	_lamp_halos = _field("LampenSchein", length, _plane(), _shader("bit_halo", 1))

func _build_register(outer: Rect2) -> void:
	var well := outer.grow(-RIM)
	StationParts.swarm(_stage, "Rahmen", StationParts.frame_boxes(outer.get_center(), outer.size, well.size, RIM_HIGH * 0.5 - 0.02, RIM_HIGH),
		StationParts.steel(Color(0.30, 0.33, 0.40), 0.4))
	# Die Wände stehen eine Haaresbreite außerhalb des Lochs.
	StationParts.swarm(_stage, "Wand", StationParts.frame_boxes(outer.get_center(), well.size + Vector2.ONE * 0.2, well.size + Vector2.ONE * 0.02, FLOOR * 0.5 - 0.03, -FLOOR),
		StationParts.lit(Color(0.035, 0.06, 0.095)))
	StationParts.box(_stage, "Boden", Vector3(well.size.x + 0.1, 0.02, well.size.y + 0.1), Vector3(well.get_center().x, FLOOR, well.get_center().y),
		StationParts.lit(Color(0.006, 0.014, 0.028)))
	var per := _per()
	var cell := well.size.y / per
	_bit_side = minf(cell, well.size.x) * 0.6
	_bit_at.clear()
	var bars: Array[Transform3D] = []
	for k in per:
		_bit_at.append(Vector3(well.get_center().x, FLOOR + 0.01 + _bit_side * 0.3, well.end.y - cell * (k + 0.5)))
		if k > 0:
			bars.append(StationParts.cube(Vector3(well.size.x, 0.03, 0.035), Vector3(well.get_center().x, FLOOR + 0.02, well.end.y - cell * k)))
	StationParts.swarm(_stage, "Stege", bars, StationParts.lit(Color(0.05, 0.10, 0.15)))
	var skin := StationParts.lit(Color.WHITE)
	skin.vertex_color_use_as_albedo = true
	_bits = _field("Bits", per, BoxMesh.new(), skin)
	_bit_halos = _field("BitSchein", per, _plane(), _shader("bit_halo", 1))

func _per() -> int:
	return int(_state.get("per_lamp", GameRun.BITS_PER_LAMP))

static func _plane() -> Mesh:
	var mesh := PlaneMesh.new()
	mesh.size = Vector2.ONE
	return mesh

static func _shader(name_: String, priority := 0) -> ShaderMaterial:
	var out := ShaderMaterial.new()
	out.shader = load("res://assets/shaders/%s.gdshader" % name_)
	out.render_priority = priority
	return out

func _field(part: String, count: int, mesh: Mesh, skin: Material) -> MultiMesh:
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_colors = true
	multi.use_custom_data = true
	multi.mesh = mesh
	multi.instance_count = count
	var node := MultiMeshInstance3D.new()
	node.name = part
	node.multimesh = multi
	node.material_override = skin
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_stage.add_child(node)
	return multi

## Der EINE Schreiber, je Bild: {bits, lamps, register, per_lamp, boss_length, chain, open} wie HubView.board_state(). Neue Bits
## fallen einzeln hinein, sobald sie nicht mehr gehalten sind; weniger Bits heißt ein neuer Lauf und steht sofort.
func seat(state: Dictionary, hard := false) -> void:
	var fresh := _state.is_empty() or int(state.get("bits", 0)) < int(_state.get("bits", 0))
	if state != _state:
		_state = state.duplicate(true)
		_dirty = true
	if hard or fresh:
		settle_hard()

## Hält so viele gebuchte Bits zurück: sie fliegen noch.
func hold(bits: int) -> void:
	_held += maxi(0, bits)

## So viele davon sind gelandet.
func arrive(n: int) -> void:
	_held = maxi(0, _held - n)

## Weltpunkt des Platzes i im Register, 0 ganz rechts.
func bit_target(i: int) -> Vector3:
	return to_global(_bit_at[posmod(i, _bit_at.size())]) if not _bit_at.is_empty() else global_position

## Der Platz, auf den das nächste noch fliegende Bit fällt; extra zählt weiter.
func next_bit(extra := 0) -> int:
	return posmod(_seen + extra, _per())

## Was die Körper zeigen: {lamps, register}; ein volles Register steht kurz, ehe seine Lampe brennt.
func shown() -> Dictionary:
	var per := _per()
	return {"lamps": _seen / per - int(_brim), "register": per if _brim else _seen % per}

## Das Loch in Display-Pixeln, offen, solange der Körper nicht ganz unter dem Tisch ist.
func hole() -> Rect2:
	return _hole

func hole_open() -> bool:
	return _up > 0.0

func animating() -> bool:
	return _seen < _target() or _brim or not _lamp_flash.is_empty() or not is_equal_approx(_up, float(_wants_up()))

func settle_hard() -> void:
	_held = 0
	_seen = _target()
	_wait = 0.0
	_brim = false
	_lamp_flash.clear()
	_bit_flash.clear()
	_up = float(_wants_up())
	_dirty = true
	_pose()
	_write()

func _target() -> int:
	return maxi(0, int(_state.get("bits", 0)) - _held)

func _wants_up() -> bool:
	return bool(_state.get("open", true)) and not _state.is_empty()

func _process(delta: float) -> void:
	advance(delta)

func advance(delta: float) -> void:
	var up := move_toward(_up, float(_wants_up()), delta / SINK_TIME)
	if up != _up:
		_up = up
		_pose()
	_drop_bits(delta)
	for flash: Dictionary in [_lamp_flash, _bit_flash]:
		for i: int in flash.keys():
			flash[i] -= delta / FLASH_TIME
			if flash[i] <= 0.0:
				flash.erase(i)
			_dirty = true
	if _dirty:
		_write()

func _drop_bits(delta: float) -> void:
	_wait -= delta
	var per := _per()
	while _wait <= 0.0:
		if _brim:
			_brim = false
			_bit_flash.clear()
			var i := _seen / per - 1
			_lamp_flash[i] = 1.0
			_dirty = true
			lamp_lit.emit(i)
		var left := _target() - _seen
		if left <= 0:
			_wait = 0.0
			return
		_bit_flash[_seen % per] = 1.0
		_seen += 1
		_dirty = true
		_brim = _seen % per == 0
		_wait += FULL_TIME * clampf(64.0 / left, 0.25, 1.0) if _brim else minf(BIT_TIME, BURST / left)

func _pose() -> void:
	if _stage == null:
		return
	_stage.position.y = -SINK * (1.0 - _up) * (1.0 - _up)
	_stage.visible = _up > 0.0

func _write() -> void:
	_dirty = false
	if _stage == null or _state.is_empty():
		return
	var now := shown()
	var length := _lamp_at.size()
	var gold := mini(length, int(now["lamps"]))
	var chain: Dictionary = _state.get("chain", {})
	var digits := PackedByteArray()
	if not chain.is_empty() and length > gold:
		digits = BitTower.digits_of(float(chain["value"]), length - gold)
	for i in length:
		var from_end := length - 1 - i
		var kind := 1 if i < gold else (2 if from_end < digits.size() and digits[from_end] == 1 else 0)
		lamp_states[i] = kind
		var light := float(kind > 0) + float(_lamp_flash.get(i, 0.0)) * FLASH_GAIN
		var tint := CYAN if kind == 2 else GOLD
		_put(_lamps, i, Transform3D(TURN * Basis.from_scale(Vector3.ONE * _lamp_side), _lamp_at[i]), tint, light, float(kind > 0))
		_put(_lamp_halos, i, Transform3D(TURN * Basis.from_scale(Vector3.ONE * _lamp_side * 2.3), _lamp_at[i] + Vector3.UP * 0.04), tint, light, 0.0)
	bits_lying = int(now["register"])
	for k in _bit_at.size():
		var lies := k < bits_lying
		var flash := float(_bit_flash.get(k, 0.0)) if lies else 0.0
		var side := _bit_side * (1.0 + 0.25 * flash) if lies else 0.0001
		_put(_bits, k, Transform3D(Basis.from_scale(Vector3(side, side * 0.6, side)), _bit_at[k]), BIT * (1.0 + flash * FLASH_GAIN), 1.0, 0.0)
		_put(_bit_halos, k, Transform3D(TURN * Basis.from_scale(Vector3.ONE * (_bit_side * 3.2 if lies else 0.0001)), _bit_at[k] + Vector3.UP * _bit_side * 0.35),
			CYAN, 1.0 + flash, 0.0)

static func _put(field: MultiMesh, i: int, at: Transform3D, tint: Color, light: float, digit: float) -> void:
	field.set_instance_transform(i, at)
	field.set_instance_color(i, tint)
	field.set_instance_custom_data(i, Color(light, digit, 0.0, 0.0))
