class_name BlockPickerBody
extends Node3D
## Der BLOCK-WÄHLER rechts neben der Grube: je Block eine Taste mit Nummer und Lampen für die Einsätze, die ihr Block
## noch hat; in der Zugabe steht statt der Lampen ihr Wort. Gewählt ist gold, leer dunkel; liegt eine Hand oder steht
## eine Regel zur Wahl, sind sie gesperrt.
## Lokal: Ursprung = Mitte der Säule, +X Bild-oben, +Z Bild-rechts.

const COUNT := GameRun.BLOCK_COUNT
const LAMPS := GameRun.USES_PER_BLOCK
const GAP := 0.27
const CORNER := 0.27
const RIM := 0.11
const RIM_CHOSEN := 0.2
const BASE_HIGH := 0.08
const CAP_HIGH := 0.3
const PRESS_DROP := 0.12
const PRESS_TIME := 0.16
## Plätze auf der Taste, in Welt vom linken Rand.
const DIGIT_AT := 1.28
## Ziffernhöhe als Anteil der Tastenhöhe.
const DIGIT_SHARE := 0.65
const LAMP_MID := 4.05
const LAMP_PITCH := 1.17
const LAMP_RADIUS := 0.35
const LAMP_BEZEL := 0.45
const ENCORE_WORD := "ZUGABE"
const ENCORE_HIGH := 0.72

const CAP := Color(0.03, 0.035, 0.06)
const BEZEL := Color(0.22, 0.22, 0.26)
const EDGE := Color("#3f6fd8")
const EDGE_LOCKED := Color(0.13, 0.2, 0.36)
const EDGE_EMPTY := Color(0.2, 0.2, 0.24)
const CHOSEN := StageBarsView.GOLD
const DIGIT := StageBarsView.INK
const DIGIT_LOCKED := Color(0.5, 0.52, 0.58)
const DIGIT_EMPTY := Color(0.3, 0.3, 0.34)
const LAMP_ON := StageBarsView.CYAN
const LAMP_LOCKED := Color(0.27, 0.46, 0.5)
const LAMP_OFF := Color(0.05, 0.05, 0.07)

var half := Vector2.ZERO
var _keys: Array[Dictionary] = []
var _shown: Array[Dictionary] = []

## Rein: der Stand der Tasten aus GameRun.stage_state(): [{number, left, chosen, live, tone, encore}].
## live = ein Klick wählt sie; tone = "chosen", "ready", "locked" oder "empty".
static func model(state: Dictionary) -> Array[Dictionary]:
	var uses: Array = state.get("uses_left", [])
	var running := String(state.get("phase", "")) == "running"
	var locked := not running or bool(state.get("hand_open", false))
	var fresh := String(state.get("phase", "")) == "shop"  # vor der Etappe ist jeder Block voll
	var out: Array[Dictionary] = []
	for i in COUNT:
		var left := LAMPS if fresh else clampi(int(uses[i]) if i < uses.size() else 0, 0, LAMPS)
		if (state.get("retired", []) as Array).has(i):
			left = 0
		var chosen := running and int(state.get("chosen_block", -1)) == i and (left > 0 or locked)
		var tone := "chosen" if chosen else ("empty" if left <= 0 else ("locked" if locked else "ready"))
		out.append({"number": i + 1, "left": left, "chosen": chosen, "live": left > 0 and not locked, "tone": tone,
			"encore": left > 0 and String(state.get("encore", "")) == GameRun.ENCORE_OPEN})
	return out

static func rounded(size: Vector2, radius: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	var inner := size - Vector2.ONE * radius
	for corner in 4:
		var mid: Vector2 = [Vector2(inner.x, inner.y), Vector2(-inner.x, inner.y), Vector2(-inner.x, -inner.y), Vector2(inner.x, -inner.y)][corner]
		for step in 5:
			points.append(mid + Vector2.from_angle(PI * 0.5 * (corner + step / 4.0)) * radius)
	return points

## size = (Bild-hoch, Bild-breit) der Säule in Welt.
func setup(center: Vector3, size: Vector2) -> void:
	for child in get_children():
		child.free()
	_keys.clear()
	_shown.clear()
	position = center
	half = size * 0.5
	for i in COUNT:
		_keys.append(_build_key(i))
	seat({}, true)

func key_half() -> Vector2:
	return Vector2((half.x * 2.0 - GAP * (COUNT - 1)) / COUNT * 0.5, half.y)

## Mitte der Taste i (lokal), die erste oben.
func key_at(i: int) -> Vector3:
	var h := key_half().x
	return Vector3(half.x - h - i * (h * 2.0 + GAP), 0.0, 0.0)

func _build_key(i: int) -> Dictionary:
	var h := key_half()
	var root := Node3D.new()
	root.name = "Block%d" % (i + 1)
	root.position = key_at(i)
	add_child(root)
	var edge := StationParts.lit(EDGE_EMPTY)
	_plate(root, "Saum", rounded(h, CORNER), 0.0, BASE_HIGH + CAP_HIGH * 0.8, edge)
	var cap := _plate(root, "Kappe", rounded(h - Vector2.ONE * RIM, CORNER * 0.8), BASE_HIGH, BASE_HIGH + CAP_HIGH, StationParts.lit(CAP))
	var top := BASE_HIGH + CAP_HIGH + 0.012
	var digit := StationParts.label(root, "Nummer", str(i + 1), Vector3(0.0, top, DIGIT_AT - h.y), digit_height(), DIGIT)
	digit.font = BetSocketBody.FONT
	var word := StationParts.label(root, "Zugabe", ENCORE_WORD, Vector3(0.0, top, LAMP_MID - h.y), ENCORE_HIGH, DIGIT)
	word.font = BetSocketBody.FONT
	word.visible = false
	var row := Node3D.new()
	row.name = "Lampen"
	root.add_child(row)
	var lamps: Array[StandardMaterial3D] = []
	for u in LAMPS:
		var at := Vector3(0.0, top, LAMP_MID + (u - (LAMPS - 1) * 0.5) * LAMP_PITCH - h.y)
		StationParts.cyl(row, "Ring", LAMP_BEZEL, 0.02, at, StationParts.lit(BEZEL), 28)
		var glass := StationParts.lit(LAMP_OFF)
		StationParts.cyl(row, "Lampe%d" % u, LAMP_RADIUS, 0.04, at + Vector3(0.0, 0.012, 0.0), glass, 28)
		lamps.append(glass)
	return {"root": root, "edge": edge, "cap": cap, "digit": digit, "word": word, "row": row, "lamps": lamps, "press": 0.0}

func _plate(host: Node3D, part: String, points: PackedVector2Array, y0: float, y1: float, material: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = part
	node.mesh = PitKeyBody.prism(points, y0, y1)
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	host.add_child(node)
	return node

## Der EINE Schreiber: state = GameRun.stage_state(), hovered = Taste unter dem Zeiger (hit).
func seat(state: Dictionary, hard := false, hovered := -1) -> void:
	var next := model(state)
	if hard:
		settle_hard()
	for i in _keys.size():
		next[i]["hover"] = hovered == i and next[i]["live"]
		if not hard and i < _shown.size() and _shown[i] == next[i]:
			continue
		_paint(_keys[i], next[i])
	_shown = next

func _paint(key: Dictionary, look: Dictionary) -> void:
	var tone: String = look["tone"]
	var chosen := tone == "chosen"
	var edge: Color = {"chosen": CHOSEN, "ready": EDGE, "locked": EDGE_LOCKED, "empty": EDGE_EMPTY}[tone]
	(key["edge"] as StandardMaterial3D).albedo_color = edge.lightened(0.35) if look["hover"] else edge
	(key["digit"] as Label3D).modulate = {"chosen": CHOSEN, "ready": DIGIT, "locked": DIGIT_LOCKED, "empty": DIGIT_EMPTY}[tone]
	(key["word"] as Label3D).modulate = (key["digit"] as Label3D).modulate
	(key["word"] as Label3D).visible = look["encore"]
	(key["row"] as Node3D).visible = not look["encore"]
	var rim := RIM_CHOSEN if chosen else RIM
	var h := key_half()
	var cap: MeshInstance3D = key["cap"]
	cap.scale = Vector3((h.x - rim) / (h.x - RIM), 1.0, (h.y - rim) / (h.y - RIM))
	var lamps: Array[StandardMaterial3D] = key["lamps"]
	for u in lamps.size():
		var on: Color = CHOSEN if chosen else (LAMP_LOCKED if tone == "locked" else LAMP_ON)
		lamps[u].albedo_color = on if u < int(look["left"]) else LAMP_OFF

func shown() -> Array[Dictionary]:
	return _shown

func digit_height() -> float:
	return key_half().x * 2.0 * DIGIT_SHARE

## Die Taste unter dem Weltpunkt, -1 = keine.
func hit(world: Vector3) -> int:
	var at := to_local(world)
	var h := key_half()
	for i in _keys.size():
		var mid := key_at(i)
		if absf(at.x - mid.x) <= h.x and absf(at.z - mid.z) <= h.y:
			return i
	return -1

## Nimmt die Taste gerade einen Klick?
func live(i: int) -> bool:
	return i >= 0 and i < _shown.size() and bool(_shown[i]["live"])

func top_y() -> float:
	return global_position.y + BASE_HIGH + CAP_HIGH

func press(i: int) -> void:
	if i >= 0 and i < _keys.size():
		_keys[i]["press"] = PRESS_TIME

func _process(delta: float) -> void:
	tick(delta)

func tick(delta: float) -> void:
	for key in _keys:
		if key["press"] <= 0.0:
			continue
		key["press"] = maxf(key["press"] - delta, 0.0)
		(key["root"] as Node3D).position.y = -PRESS_DROP * sin(PI * key["press"] / PRESS_TIME)

func settle_hard() -> void:
	for key in _keys:
		key["press"] = 0.0
		(key["root"] as Node3D).position.y = 0.0
