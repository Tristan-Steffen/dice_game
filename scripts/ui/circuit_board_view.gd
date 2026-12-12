class_name CircuitBoardView
extends Control
## Das SCHALTFELD (Plan docs/plan_leiterbahn.md, Abschnitt 5): links fünf Sockel DIESER AKT
## (R1 unten bis R5 oben), rechts vier Sockel DAUERHAFT (B1-B4, je Boss einer), unten rechts
## Auskunft und Kontaktleiste. Gemalt wird nichts: das Fenster ist die EINE Quelle des
## Grundrisses (PARTS) und der Auskunft; den Körper (CircuitBoardBody) stellt scene_root.

## Der Grundriß in Stations-Einheiten (= Welt bei unit() = Pixel je Welt).
const UNITS := Vector2(10.8, 15.2)
const AKT_SLOTS := 5
const PERMANENT_SLOTS := 4
## Kartusche im Grundriß (Bild-rechts × Bild-oben) - EINE Größe überall.
const CART := Vector2(3.2, 2.2)
const SOCKET := Vector2(3.6, 2.6)
const HEAD := 1.0
const FOOT := 0.35
const COL_AKT := -2.05
const COL_PERM := 3.4
const AKT_HEAD := "DIESER AKT"
const PERM_HEAD := "DAUERHAFT"
const IDLE_TITLE := "SCHALTFELD"
const IDLE_TEXT := "Schaltungen der Leiterbahn"

## Die Teile als (Mitte x, Mitte y, Breite, Höhe) in Stations-Einheiten, y Bild-OBEN.
static var PARTS := _parts()

static func pitch() -> float:
	return (UNITS.y - HEAD - FOOT) / float(AKT_SLOTS)

static func row_y(i: int) -> float:
	return -UNITS.y * 0.5 + FOOT + (float(i) + 0.5) * pitch()

static func socket_key(row: int, permanent: bool) -> String:
	return ("socket_b%d" if permanent else "socket_r%d") % row

static func _parts() -> Dictionary:
	var out := {
		"plate": Rect2(0.0, 0.0, UNITS.x, UNITS.y),
		"head_akt": Rect2(-2.7, UNITS.y * 0.5 - HEAD * 0.55, 4.2, 0.46),
		"head_perm": Rect2(2.7, UNITS.y * 0.5 - HEAD * 0.55, 4.2, 0.46),
		"head_light": Rect2(0.0, UNITS.y * 0.5 - HEAD, UNITS.x - 0.9, 0.05),
		"divider": Rect2(0.1, -HEAD * 0.5 + FOOT * 0.5, 0.06, UNITS.y - HEAD - FOOT - 0.5),
	}
	for i in AKT_SLOTS:
		var y := row_y(i)
		out["socket_r%d" % i] = Rect2(COL_AKT, y, SOCKET.x, SOCKET.y)
		out["light_r%d" % i] = Rect2(COL_AKT - CART.x * 0.5 - 0.4, y, 0.1, CART.y - 0.3)
		out["number_r%d" % i] = Rect2(COL_AKT - CART.x * 0.5 - 0.95, y, 0.8, 0.5)
	for i in PERMANENT_SLOTS:
		var y := row_y(i + 1)
		out["socket_b%d" % i] = Rect2(COL_PERM, y, SOCKET.x, SOCKET.y)
		out["light_b%d" % i] = Rect2(COL_PERM - CART.x * 0.5 - 0.4, y, 0.1, CART.y - 0.3)
		out["number_b%d" % i] = Rect2(COL_PERM - CART.x * 0.5 - 0.95, y, 0.8, 0.5)
	# Unten rechts: die Auskunft über der Kontaktleiste, an der die Hub-Ader mündet.
	var y0 := row_y(0)
	out["info"] = Rect2(COL_PERM - 0.2, y0 + 0.35, 4.0, 1.5)
	out["contacts"] = Rect2(COL_PERM - 0.2, y0 - 0.75, 3.8, 0.55)
	return out

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

## Pixel je Stations-Einheit (die knappere Achse gewinnt).
func unit() -> float:
	return unit_of(size)

static func unit_of(area: Vector2) -> float:
	return minf(area.x / UNITS.x, area.y / UNITS.y)

## Ein Teil in eigenen Pixeln.
func part_rect(key: String) -> Rect2:
	return layout_rect(size, key)

static func layout_rect(area: Vector2, key: String) -> Rect2:
	if not PARTS.has(key):
		return Rect2()
	var part: Rect2 = PARTS[key]
	var k := unit_of(area)
	var mid := area * 0.5 + Vector2(part.position.x, -part.position.y) * k
	return Rect2(mid - part.size * k * 0.5, part.size * k)

## Ein Teil in Display-Pixeln (das Fenster steht im Display).
func part_px(key: String) -> Rect2:
	var rect := part_rect(key)
	rect.position += position
	return rect

## Der Sockel unter einem eigenen Pixel: {row, permanent} oder {} - die Kartusche liegt darin.
func socket_at(pixel: Vector2) -> Dictionary:
	return socket_in(size, pixel)

static func socket_in(area: Vector2, pixel: Vector2) -> Dictionary:
	for i in AKT_SLOTS:
		if layout_rect(area, socket_key(i, false)).has_point(pixel):
			return {"row": i, "permanent": false}
	for i in PERMANENT_SLOTS:
		if layout_rect(area, socket_key(i, true)).has_point(pixel):
			return {"row": i, "permanent": true}
	return {}

## Die Schaltung im Sockel hit eines Zustands (GameRun.circuit_board_state()): {name, text,
## kind, permanent, row}; {} = leer oder kein Sockel.
static func socket_info(state: Dictionary, hit: Dictionary) -> Dictionary:
	if hit.is_empty():
		return {}
	var permanent := bool(hit.get("permanent", false))
	var slots: Array = state.get("permanent" if permanent else "akt", [])
	var row := int(hit.get("row", -1))
	if row < 0 or row >= slots.size():
		return {}
	var view: Dictionary = slots[row]
	if view.is_empty():
		return {}
	return {"name": String(view.get("name", "")), "text": String(view.get("text", "")),
		"kind": String(view.get("kind", "")), "glyph": String(view.get("glyph", "")),
		"permanent": permanent, "row": row}

## Die Nummer eines Sockels: R1-R5 bzw. B1-B4.
static func socket_number(row: int, permanent: bool) -> String:
	return ("B%d" if permanent else "R%d") % (row + 1)
