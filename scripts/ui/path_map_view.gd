class_name PathMapView
extends Control
## Die LEITERBAHN als Hub-Seite: Start unten, Boss oben, fünf Reihen zu drei Knoten. Liest nur
## GameRun.path_view_state() und circuit_board_state(); gebucht wird in scene_root. Nach der
## Boss-Runde dieselbe Seite als LÖTEN: eine Akt-Schaltung wird dauerhaft.
## Den Malus nennen nur die KARTEN der laufenden Runde; FELDER voraus zeigen ihren Bonus und
## bloß die STÄRKE des Malus, Vergangenes und Unerreichbares ist nur ein ZEICHEN.

signal node_selected(lane: int)
signal node_signed(lane: int)
signal solder_chosen(row: int)

const MODE_NONE := ""
const MODE_PATH := "path"
const MODE_SOLDER := "solder"

const TITLE := "LEITERBAHN · Akt %d"
const SOLDER_TITLE := "LÖTEN · Akt %d"
const SOLDER_SUBTITLE := "Eine Schaltung dieses Akts wird dauerhaft, die übrigen verfallen."
const ROW_TEXT := "RUNDE %d"
const BLIND_TEXT := "Blind %s"
## Solange nichts gewählt ist und die Mali den Blind verschieden heben.
const BLIND_FROM_TEXT := "Blind ab %s"
const BOSS_TEXT := "BOSS-RUNDE"
const BOSS_LINE := "Seele · eine Schaltung wird dauerhaft"
const START_TEXT := "START"
const SIGN_TEXT := "Unterschreiben"
const SOLDER_TEXT := "Festlöten"
const PICK_HINT := "Wähle eine Karte. Rote Balken zeigen, wie hart ein Malus wird."
const SOLDER_HINT := "Wähle die Schaltung, die du behältst."
const NO_MALUS := "Keiner"
## Was man voraus vom Malus weiß: seine Stärke, nie seinen Text.
const LEVEL_NAMES := ["Keiner", "Leicht", "Mittel", "Schwer"]
const LEVELS := 3
const STATION_KEPT := " · steht schon"
const BONUS_TITLE := "Bonus"
const STATION_TITLE := "Station"
const MALUS_TITLE := "Malus"
## Wie lange etwas wirkt - ohne das liest sich ein Malus wie für immer.
const BONUS_SPAN := "Runde %d bis Boss"
const BONUS_SPAN_IDLE := "bis zum Boss"
const STATION_SPAN := "bis du tauschst"
const SOLDER_SPAN := "dauerhaft"
const MALUS_SPAN := "nur Runde %d"
const MALUS_SPAN_IDLE := "nur seine Runde"
const MALUS_ONCE := "einmalig, sofort"
const BONUS_IDLE := "Was du mit dem Knoten bekommst"
const MALUS_IDLE := "Was du dafür in Kauf nimmst"
const MALUS_HIDDEN := "Was genau, siehst du in Runde %d"
const COST_TEXT := "Kosten: %s"
const AVERAGE_TEXT := " · dein Schnitt %s"
const TAKEN_TEXT := "genommen"
const HERE_TEXT := "hier"

const SIGNAL := Color(0.45, 1.0, 0.95)
const TRACE := Color(0.2, 0.55, 0.42)
const DECK := Color(0.03, 0.07, 0.06, 0.92)
const NODE_BG := Color(0.02, 0.04, 0.04, 0.96)

## Maße in u = Breite / 100.
const HEAD_UNITS := 8.5
const FOOT_UNITS := 21.0
const MARGIN_UNITS := 2.0
const LABEL_UNITS := 12.0
const CARD_WIDTH_SHARE := 0.92
const CARD_HEIGHT_SHARE := 0.74
const ICON_UNITS := 8.0
const ICON_HEIGHT_SHARE := 0.66
const FIELD_WIDTH_SHARE := 0.88
const FIELD_UNITS := 7.2
const FIELD_HEIGHT_SHARE := 0.6
const FIELD_PAD := 0.9
const FIELD_ICON_UNITS := 4.2
## Der Stärke-Messer am rechten Rand eines Felds: drei Balken übereinander.
const METER_UNITS := 1.5
const METER_GAP := 0.5
## Die laufende Reihe ist so viel höher als die übrigen.
const CURRENT_ROW_WEIGHT := 1.5
const BOSS_UNITS := 8.0
const START_UNITS := 3.0
const PORT_SHARE := 0.22
const TRACK_LOW := 0.35
const TRACK_HIGH := 0.65
const CHAMFER_UNITS := 1.4
const TRACE_UNITS := 0.42
const TAKEN_TRACE_UNITS := 0.7
## Breite der Unterschrift-Taste, unten rechts im Info-Feld.
const SIGN_WIDTH_UNITS := 30.0
const SIGN_UNITS := 5.0
## Schriftgrade (u).
const TITLE_FONT := 3.2
const SUB_FONT := 2.0
const ROW_FONT := 2.2
const BLIND_FONT := 2.0
## Ein Grad für alle Namen, wie beim Malus.
const NODE_FONT := 2.6
## Kleinste Grade: an der Hub-Station ~9 Bildschirm-px.
const NODE_FONT_MIN := 1.7
const FIELD_FONT := 2.1
## Ein Grad für alle Mali; zu lang bricht zweizeilig um und schrumpft erst dann.
const MALUS_FONT := 2.1
const MALUS_FONT_MIN := 1.65
## Zeilenhöhe je Grad und nutzbarer Anteil zweier Zeilen (Umbruch an Wortgrenzen).
const LINE_HEIGHT := 1.4
const LINE_FILL := 1.8
const NODE_ICON_SHARE := 0.55
## Zeichen im Kreis bzw. im Quadrat einer Station.
const GLYPH_SHARE := 0.62
const ALPHA_AHEAD := 0.75
## Voraus, aber nicht auf dem Weg der gewählten Karte.
const ALPHA_ASIDE := 0.3
const ALPHA_LOCKED := 0.18
const BADGE_FONT := 2.0
const LANE_FONT := 2.4
const STATION_FONT := 3.2
const INFO_HEAD_FONT := 2.0
const INFO_FONT := 2.2
const INFO_FONT_MIN := 1.8
const VALUE_FONT := 4.2
const VALUE_FONT_MIN := 2.8
const INFO_GAP := 1.0
const INFO_HEAD_UNITS := 2.8
const INFO_CALC_UNITS := 3.5
const VALUE_SHARE := 0.48
const BUTTON_FONT := 2.2

var mode := MODE_NONE
var state: Dictionary = {}
var board: Dictionary = {}
var selected_lane := -1
var selected_row := -1
var hovered := Vector2i(-1, -1)
var hovered_row := -1
var _candidates: Array[int] = []
var _akt := 1
var _content: Control
var _info: Control
var _button: Button
var _blind_label: Label
var _holders: Dictionary = {}
var _built_size := Vector2.ZERO
var _fonts_used: Array[float] = []

func _init() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true

func _ready() -> void:
	resized.connect(_on_resized)

## Schlägt die Leiterbahn auf (GameRun.path_view_state, circuit_board_state).
func open(view_state: Dictionary, board_state: Dictionary = {}) -> void:
	var same := mode == MODE_PATH and int(state.get("round", -1)) == int(view_state.get("round", -2))
	mode = MODE_PATH
	state = view_state.duplicate(true)
	board = board_state.duplicate(true)
	_akt = int(view_state.get("akt", 1))
	if not same or not _reachable(state, selected_lane):
		selected_lane = -1
	hovered = Vector2i(-1, -1)
	_rebuild()

## Schlägt das LÖTEN auf: candidates = Reihen des Akts, die gelötet werden dürfen.
func open_solder(board_state: Dictionary, candidates: Array, akt: int) -> void:
	if mode != MODE_SOLDER:
		selected_row = -1
	mode = MODE_SOLDER
	board = board_state.duplicate(true)
	_candidates.assign(candidates)
	_akt = akt
	if not _candidates.has(selected_row):
		selected_row = -1
	hovered_row = -1
	_rebuild()

func close() -> void:
	mode = MODE_NONE
	selected_lane = -1
	selected_row = -1
	hovered = Vector2i(-1, -1)
	hovered_row = -1

func is_solder() -> bool:
	return mode == MODE_SOLDER

func _on_resized() -> void:
	if mode != MODE_NONE and size != _built_size:
		_rebuild()

# --- Reine Rechnung ---------------------------------------------------------------

static func unit_of(area: Vector2) -> float:
	return area.x / 100.0

## Die Felder der Seite (lokale Pixel): head, map, labels, lanes, boss, start, info, sign.
static func layout(area: Vector2) -> Dictionary:
	var u := unit_of(area)
	var m := u * MARGIN_UNITS
	var head := Rect2(m, m * 0.5, area.x - m * 2.0, u * HEAD_UNITS)
	var foot_h := u * FOOT_UNITS
	var foot := Rect2(m, area.y - foot_h - m * 0.5, area.x - m * 2.0, foot_h)
	var map := Rect2(m, head.end.y, area.x - m * 2.0, maxf(foot.position.y - head.end.y - m * 0.5, 1.0))
	var labels := Rect2(map.position, Vector2(u * LABEL_UNITS, map.size.y))
	var lanes := Rect2(Vector2(labels.end.x, map.position.y), Vector2(map.end.x - labels.end.x, map.size.y))
	var boss := Rect2(lanes.position.x + lanes.size.x * 0.12, map.position.y,
		lanes.size.x * 0.76, u * BOSS_UNITS)
	var start := Rect2(lanes.position.x + lanes.size.x * 0.12, map.end.y - u * START_UNITS,
		lanes.size.x * 0.76, u * START_UNITS)
	var inset := u * 1.2
	var sign := Rect2(foot.end - Vector2(u * SIGN_WIDTH_UNITS, u * SIGN_UNITS) - Vector2.ONE * inset,
		Vector2(u * SIGN_WIDTH_UNITS, u * SIGN_UNITS))
	return {"head": head, "map": map, "labels": labels, "lanes": lanes, "boss": boss,
		"start": start, "info": foot, "sign": sign}

## Band einer Reihe als (Mitte, Höhe): zwischen Boss und Start, Reihe 0 unten; die laufende
## Reihe (current, -1 = keine) ist höher.
static func row_band(area: Vector2, row: int, current := -1) -> Vector2:
	var l := layout(area)
	var bottom: float = (l["start"] as Rect2).position.y
	var span := bottom - (l["boss"] as Rect2).end.y
	var has_current := current >= 0 and current < GameRun.PATH_ROWS
	var base := span / (float(GameRun.PATH_ROWS) + (CURRENT_ROW_WEIGHT - 1.0 if has_current else 0.0))
	var below := base * float(row)
	if has_current and current < row:
		below += base * (CURRENT_ROW_WEIGHT - 1.0)
	var height := base * (CURRENT_ROW_WEIGHT if has_current and row == current else 1.0)
	return Vector2(bottom - below - height * 0.5, height)

static func lane_center_x(area: Vector2, lane: int) -> float:
	var lanes: Rect2 = layout(area)["lanes"]
	var pitch := lanes.size.x / float(GameRun.PATH_LANES)
	return lanes.position.x + pitch * (float(lane) + 0.5)

## Karte der laufenden Runde: Zeichen, Name, Malus.
static func card_rect(area: Vector2, row: int, lane: int) -> Rect2:
	var lanes: Rect2 = layout(area)["lanes"]
	var band := row_band(area, row, row)
	var s := Vector2(lanes.size.x / float(GameRun.PATH_LANES) * CARD_WIDTH_SHARE, band.y * CARD_HEIGHT_SHARE)
	return Rect2(Vector2(lane_center_x(area, lane), band.x) - s * 0.5, s)

## Jeder andere Knoten: nur sein Zeichen.
static func icon_rect(area: Vector2, row: int, lane: int, current := -1) -> Rect2:
	var band := row_band(area, row, current)
	var low := band.y / (CURRENT_ROW_WEIGHT if row == current else 1.0)
	var side := minf(unit_of(area) * ICON_UNITS, low * ICON_HEIGHT_SHARE)
	return Rect2(Vector2(lane_center_x(area, lane), band.x) - Vector2.ONE * side * 0.5, Vector2.ONE * side)

## Knoten voraus: Zeichen, Bonus und Stärke des Malus.
static func field_rect(area: Vector2, row: int, lane: int, current := -1) -> Rect2:
	var lanes: Rect2 = layout(area)["lanes"]
	var band := row_band(area, row, current)
	var low := band.y / (CURRENT_ROW_WEIGHT if row == current else 1.0)
	var s := Vector2(lanes.size.x / float(GameRun.PATH_LANES) * FIELD_WIDTH_SHARE,
		minf(unit_of(area) * FIELD_UNITS, low * FIELD_HEIGHT_SHARE))
	return Rect2(Vector2(lane_center_x(area, lane), band.x) - s * 0.5, s)

func current_row() -> int:
	return int(state.get("row", -1))

## Text trägt nur, was jetzt zur Wahl steht (oder gerade genommen wurde).
func is_card(row: int, lane: int) -> bool:
	return row == current_row() \
		and String(node(row, lane).get("state", "")) in [GameRun.PATH_REACHABLE, GameRun.PATH_TAKEN]

func is_field(row: int, lane: int) -> bool:
	return String(node(row, lane).get("state", "")) == GameRun.PATH_AHEAD

func node_rect(row: int, lane: int) -> Rect2:
	if is_card(row, lane):
		return card_rect(size, row, lane)
	return (field_rect if is_field(row, lane) else icon_rect).call(size, row, lane, current_row())

## Stärke des Malus 0..3 (GameRun.malus_level_of).
func malus_level(row: int, lane: int) -> int:
	return clampi(int(node(row, lane).get("malus_level", 0)), 0, LEVELS)

## Den Text eines Malus kennt man erst, wenn seine Runde zur Wahl steht.
func malus_known(row: int) -> bool:
	return row <= current_row()

## Die Leiterbahn vom Knoten a hinauf zum Knoten b (side = Bahnwechsel -1/0/1): gerade nach oben,
## schräg über zwei Spuren mit 45°-Fasen - nach rechts die untere Spur, nach links die obere.
static func trace_points(a: Rect2, b: Rect2, side: int, chamfer: float) -> PackedVector2Array:
	var start := Vector2(a.get_center().x + side * a.size.x * PORT_SHARE, a.position.y)
	var finish := Vector2(b.get_center().x - side * b.size.x * PORT_SHARE, b.end.y)
	var points := PackedVector2Array([start])
	if side != 0:
		var gap := start.y - finish.y
		var track := start.y - gap * (TRACK_LOW if side > 0 else TRACK_HIGH)
		var c := minf(chamfer, gap * 0.3)
		points.append(Vector2(start.x, track + c))
		points.append(Vector2(start.x + side * c, track))
		points.append(Vector2(finish.x - side * c, track))
		points.append(Vector2(finish.x, track - c))
	points.append(finish)
	return points

func link_points(row: int, from: int, to: int) -> PackedVector2Array:
	return trace_points(node_rect(row, from), node_rect(row + 1, to), signi(to - from), u_px(CHAMFER_UNITS))

## Knoten unter dem Punkt (lokal) als (Reihe, Bahn); (-1, -1) = keiner.
func node_at(point: Vector2) -> Vector2i:
	if mode == MODE_PATH:
		for row in GameRun.PATH_ROWS:
			for lane in GameRun.PATH_LANES:
				if node_rect(row, lane).has_point(point):
					return Vector2i(row, lane)
	return Vector2i(-1, -1)

## Karte einer Akt-Schaltung im LÖTEN (Reihe 0 unten wie auf der Bahn).
static func solder_rect(area: Vector2, row: int) -> Rect2:
	var lanes: Rect2 = layout(area)["lanes"]
	var w := lanes.size.x * 0.7
	var band := row_band(area, row)
	var h := band.y * CARD_HEIGHT_SHARE
	return Rect2(Vector2(lanes.get_center().x - w * 0.5, band.x - h * 0.5), Vector2(w, h))

func solder_at(point: Vector2) -> int:
	if mode != MODE_SOLDER:
		return -1
	for row in GameRun.PATH_ROWS:
		if solder_rect(size, row).has_point(point):
			return row
	return -1

static func _reachable(view_state: Dictionary, lane: int) -> bool:
	if lane < 0 or not bool(view_state.get("pending", false)):
		return false
	var rows: Array = view_state.get("rows", [])
	var row := int(view_state.get("row", -1))
	if row < 0 or row >= rows.size() or lane >= (rows[row] as Array).size():
		return false
	return String(rows[row][lane].get("state", "")) == GameRun.PATH_REACHABLE

func node(row: int, lane: int) -> Dictionary:
	var rows: Array = state.get("rows", [])
	if row < 0 or row >= rows.size() or lane < 0 or lane >= (rows[row] as Array).size():
		return {}
	return rows[row][lane]

func _taken_lane(row: int) -> int:
	for lane in GameRun.PATH_LANES:
		if String(node(row, lane).get("state", "")) == GameRun.PATH_TAKEN:
			return lane
	return -1

## Die Karte, deren Weg voraus leuchtet: die überfahrene, sonst die gewählte (-1 = keine).
func focus_lane() -> int:
	if hovered.x >= 0 and hovered.x == current_row() and _reachable(state, hovered.y):
		return hovered.y
	return selected_lane if _reachable(state, selected_lane) else -1

## Alle Knoten, die ab der fokussierten Karte noch erreichbar sind, sie eingeschlossen.
func route() -> Dictionary:
	var out := {}
	var lane := focus_lane()
	if lane < 0:
		return out
	var frontier: Array[int] = [lane]
	for row in range(current_row(), GameRun.PATH_ROWS):
		var next: Array[int] = []
		for each in frontier:
			out[Vector2i(row, each)] = true
			for to: int in node(row, each).get("links", []):
				if not next.has(to):
					next.append(to)
		frontier = next
	return out

func node_alpha(row: int, lane: int, on_route: Dictionary) -> float:
	var at := Vector2i(row, lane)
	var s := String(node(row, lane).get("state", ""))
	if s == GameRun.PATH_TAKEN or s == GameRun.PATH_REACHABLE or hovered == at or on_route.has(at):
		return 1.0
	if s == GameRun.PATH_AHEAD:
		return ALPHA_AHEAD if on_route.is_empty() else ALPHA_ASIDE
	return ALPHA_LOCKED

## Farbe und Breite einer Leiterbahn nach den Zuständen ihrer Enden.
func trace_style(row: int, from: int, to: int, on_route: Dictionary) -> Dictionary:
	var u := unit_of(size)
	var a := String(node(row, from).get("state", ""))
	var b := String(node(row + 1, to).get("state", ""))
	if a == GameRun.PATH_TAKEN and b == GameRun.PATH_TAKEN:
		return {"color": SIGNAL, "width": u * TAKEN_TRACE_UNITS}
	if a == GameRun.PATH_TAKEN and b == GameRun.PATH_REACHABLE:
		return {"color": _entry_color(to), "width": u * TAKEN_TRACE_UNITS}
	if on_route.has(Vector2i(row, from)):
		return {"color": Color(CasinoStyle.GOLD, 0.6), "width": u * TRACE_UNITS}
	if a != GameRun.PATH_LOCKED and b != GameRun.PATH_LOCKED:
		return {"color": Color(TRACE, 0.6 if on_route.is_empty() else 0.35), "width": u * TRACE_UNITS}
	return {"color": Color(TRACE, 0.18), "width": u * TRACE_UNITS}

## Der Zug in eine wählbare Karte: voll golden, gedämpft, sobald eine andere im Fokus steht.
func _entry_color(lane: int) -> Color:
	var focus := focus_lane()
	return CasinoStyle.GOLD if focus < 0 or focus == lane else Color(CasinoStyle.GOLD, 0.35)

## Der Blind der laufenden Runde: der fokussierten Karte, sonst der kleinste der Wahl.
func blind_text() -> String:
	var focus := focus_lane()
	if focus >= 0:
		return BLIND_TEXT % BigNumber.short(int(node(current_row(), focus).get("blind_after", 0)))
	var blinds: Array[int] = []
	for lane in GameRun.PATH_LANES:
		if is_card(current_row(), lane):
			blinds.append(int(node(current_row(), lane).get("blind_after", 0)))
	if blinds.is_empty():
		return ""
	return (BLIND_TEXT if blinds.min() == blinds.max() else BLIND_FROM_TEXT) % BigNumber.short(blinds.min())

# --- Bedienung --------------------------------------------------------------------

## Wählt einen erreichbaren Knoten der laufenden Runde (-1 = keiner); meldet node_selected.
func select(lane: int) -> bool:
	if mode != MODE_PATH or not _reachable(state, lane):
		return false
	selected_lane = lane
	_refresh_info()
	_refresh_focus()
	node_selected.emit(lane)
	return true

func can_sign() -> bool:
	return mode == MODE_PATH and _reachable(state, selected_lane)

func sign_node() -> bool:
	if not can_sign():
		return false
	node_signed.emit(selected_lane)
	return true

func solder_select(row: int) -> bool:
	if mode != MODE_SOLDER or not _candidates.has(row):
		return false
	selected_row = row
	_refresh_info()
	queue_redraw()
	return true

func can_solder() -> bool:
	return mode == MODE_SOLDER and _candidates.has(selected_row)

func solder() -> bool:
	if not can_solder():
		return false
	solder_chosen.emit(selected_row)
	return true

## Zeiger über der Seite (lokal): der überfahrene Knoten spricht im Info-Feld.
func hover_at(point: Vector2) -> void:
	if mode == MODE_PATH:
		var at := node_at(point)
		if at != hovered:
			hovered = at
			_refresh_info()
			_refresh_focus()
	elif mode == MODE_SOLDER:
		var row := solder_at(point)
		if row != hovered_row:
			hovered_row = row
			_refresh_info()
			queue_redraw()

func click_at(point: Vector2) -> void:
	if mode == MODE_PATH:
		var at := node_at(point)
		if at.x == int(state.get("row", -1)):
			select(at.y)
	elif mode == MODE_SOLDER:
		solder_select(solder_at(point))

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		hover_at((event as InputEventMouseMotion).position)
	elif event is InputEventMouseButton:
		var press := event as InputEventMouseButton
		if press.pressed and press.button_index == MOUSE_BUTTON_LEFT:
			click_at(press.position)
			accept_event()

func _notification(what: int) -> void:
	if what == NOTIFICATION_MOUSE_EXIT:
		hover_at(Vector2(-1, -1))

# --- Aufbau -----------------------------------------------------------------------

func _font() -> Font:
	var f := get_theme_font("font", "Label")
	return f if f != null else ThemeDB.fallback_font

## Größter Grad zwischen biggest und smallest (u), bei dem text in width paßt.
func _fit(text: String, width: float, biggest: float, smallest: float) -> float:
	var u := unit_of(size)
	var f := _font()
	var units := biggest
	while units > smallest and f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1,
			int(u * units)).x > width:
		units -= 0.1
	return maxf(units, smallest)

func _add_label(host: Control, text: String, rect: Rect2, units: float, color: Color,
		align := HORIZONTAL_ALIGNMENT_LEFT, node_name := "") -> Label:
	var u := unit_of(size)
	var label := CasinoStyle.label(text, u * units, color, align, 2)
	if node_name != "":
		label.name = node_name
	label.position = rect.position
	label.size = rect.size
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.clip_text = true
	host.add_child(label)
	_fonts_used.append(u * units)
	return label

## Kleinster gesetzter Schriftgrad (Display-px) - für die Lesbarkeits-Messung.
func min_font_px() -> float:
	var smallest := INF
	for px in _fonts_used:
		smallest = minf(smallest, px)
	return smallest

func _rebuild() -> void:
	_built_size = size
	_fonts_used.clear()
	if _content != null:
		remove_child(_content)
		_content.queue_free()
	_content = Control.new()
	_content.name = "Content"
	_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_content.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_content)
	_info = null
	_button = null
	_blind_label = null
	_holders.clear()
	if size.x < 40.0 or size.y < 40.0:
		return
	var l := layout(size)
	var u := unit_of(size)
	var head: Rect2 = l["head"]
	var solder_mode := mode == MODE_SOLDER
	_add_label(_content, (SOLDER_TITLE if solder_mode else TITLE) % _akt,
		Rect2(head.position, Vector2(head.size.x, head.size.y * 0.58)), TITLE_FONT,
		CasinoStyle.GOLD if solder_mode else CasinoStyle.DEAL_TEXT, HORIZONTAL_ALIGNMENT_LEFT, "Title")
	if solder_mode:
		_add_label(_content, SOLDER_SUBTITLE,
			Rect2(head.position + Vector2(0.0, head.size.y * 0.58), Vector2(head.size.x, head.size.y * 0.42)),
			SUB_FONT, CasinoStyle.DEAL_MUTED)
		_build_solder_cards()
	else:
		_build_map()
	var info := Control.new()
	info.name = "Info"
	info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_content.add_child(info)
	_info = info
	var sign_rect: Rect2 = l["sign"]
	_button = HubView.make_steel_button(_content, "Sign", SOLDER_TEXT if solder_mode else SIGN_TEXT, "",
		u, CasinoStyle.GOLD, BUTTON_FONT, true)
	_button.position = sign_rect.position
	_button.size = sign_rect.size
	_button.pressed.connect(func() -> void:
		if mode == MODE_SOLDER:
			solder()
		else:
			sign_node())
	_fonts_used.append(u * BUTTON_FONT)
	_refresh_info()
	_refresh_focus()

func _build_map() -> void:
	var l := layout(size)
	var labels: Rect2 = l["labels"]
	var lanes: Rect2 = l["lanes"]
	var head: Rect2 = l["head"]
	# Die Stufe steht einmal über ihrer Bahn, nicht an jedem Knoten.
	for lane in GameRun.PATH_LANES:
		var tier := int(GameRun.OFFER_TIERS[lane])
		var lane_w := lanes.size.x / float(GameRun.PATH_LANES)
		_add_label(_content, lane_title(lane), Rect2(lane_center_x(size, lane) - lane_w * 0.5,
			head.position.y + head.size.y * 0.5, lane_w, head.size.y * 0.4), LANE_FONT,
			CasinoStyle.contract_tier_color(tier), HORIZONTAL_ALIGNMENT_CENTER, "Lane_%d" % lane)
	var rows: Array = state.get("rows", [])
	for row in mini(rows.size(), GameRun.PATH_ROWS):
		var y := row_band(size, row, current_row()).x
		var h := u_px(ROW_FONT * 1.5)
		var current := row == current_row()
		_add_label(_content, ROW_TEXT % (row + 1), Rect2(labels.position.x, y - (h if current else h * 0.5),
			labels.size.x, h), ROW_FONT, CasinoStyle.GOLD if current else CasinoStyle.DEAL_MUTED,
			HORIZONTAL_ALIGNMENT_LEFT, "Row_%d" % row)
		if current:
			_blind_label = _add_label(_content, blind_text(), Rect2(labels.position.x, y, labels.size.x, h),
				_fit(blind_text(), labels.size.x - u_px(0.5), BLIND_FONT, NODE_FONT_MIN), CasinoStyle.DEAL_TEXT, HORIZONTAL_ALIGNMENT_LEFT, "Blind")
		for each in GameRun.PATH_LANES:
			_build_node(row, each)
	var boss: Rect2 = l["boss"]
	_add_label(_content, BOSS_TEXT, Rect2(boss.position + Vector2(u_px(1.2), 0.0),
		Vector2(boss.size.x - u_px(2.4), boss.size.y * 0.55)), NODE_FONT, CasinoStyle.BOSS_COLOR,
		HORIZONTAL_ALIGNMENT_CENTER, "Boss")
	_add_label(_content, BOSS_LINE, Rect2(boss.position + Vector2(u_px(1.2), boss.size.y * 0.5),
		Vector2(boss.size.x - u_px(2.4), boss.size.y * 0.42)), MALUS_FONT, CasinoStyle.DEAL_MUTED,
		HORIZONTAL_ALIGNMENT_CENTER)
	var start: Rect2 = l["start"]
	_add_label(_content, START_TEXT, start, BADGE_FONT, CasinoStyle.DEAL_MUTED, HORIZONTAL_ALIGNMENT_CENTER)

static func lane_title(lane: int) -> String:
	return DealClause.tier_label(GameRun.OFFER_TIERS[lane] as DealClause.Tier).trim_suffix("vertrag")

## Was an der Wahl hängt, ohne Neubau: Helligkeit der Knoten, Blind der Runde, Züge.
func _refresh_focus() -> void:
	if mode == MODE_PATH:
		var on_route := route()
		for at: Vector2i in _holders:
			(_holders[at] as Control).modulate.a = node_alpha(at.x, at.y, on_route)
		if _blind_label != null:
			_blind_label.text = blind_text()
	queue_redraw()

## Die zwei Hälften des Info-Felds über der Tasten-Zeile: links Bonus, rechts Malus.
static func info_halves(area: Vector2) -> Array[Rect2]:
	var u := unit_of(area)
	var l := layout(area)
	var foot: Rect2 = l["info"]
	var gap := u * INFO_GAP
	var bottom := (l["sign"] as Rect2).position.y - gap * 0.8
	var s := Vector2((foot.size.x - gap * 3.0) * 0.5, bottom - foot.position.y - gap)
	var at := foot.position + Vector2.ONE * gap
	return [Rect2(at, s), Rect2(at + Vector2(s.x + gap, 0.0), s)]

func u_px(units: float) -> float:
	return unit_of(size) * units

func _text_width(text: String, units: float) -> float:
	return _font().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, int(unit_of(size) * units)).x

## Schrift eines Knotens: ein Grad für alle, zu lange Texte brechen zweizeilig um (ein
## zweizeiliger Malus verkleinert das Zeichen); nichts unter NODE_FONT_MIN bzw. MALUS_FONT_MIN.
func node_text_plan(card: Vector2, title: String, malus_text: String) -> Dictionary:
	var pad := u_px(1.2)
	var malus_w := card.x - pad * 2.0
	var malus_units := MALUS_FONT
	var malus_lines := 1
	if _text_width(malus_text, malus_units) > malus_w:
		malus_lines = 2
		malus_units = _fit(malus_text, malus_w * LINE_FILL, MALUS_FONT, MALUS_FONT_MIN)
	var malus_h := u_px(malus_units) * (LINE_HEIGHT if malus_lines == 1 else LINE_HEIGHT * 2.0)
	var top_h := card.y - pad * 1.5 - malus_h
	var side := minf(minf(top_h, card.y * NODE_ICON_SHARE), card.x * 0.22)
	var text_w := card.x - pad * 3.0 - side
	var name_units := minf(NODE_FONT, top_h / (LINE_HEIGHT * unit_of(size)))
	var name_lines := 1
	if _text_width(title, name_units) > text_w and not title.contains(" "):
		# Ein einzelnes Wort bricht nicht um, es schrumpft.
		name_units = _fit(title, text_w, name_units, NODE_FONT_MIN)
	elif _text_width(title, name_units) > text_w:
		name_lines = 2
		name_units = _fit(title, text_w * LINE_FILL, minf(NODE_FONT, top_h / (LINE_HEIGHT * 2.0 * unit_of(size))),
			NODE_FONT_MIN)
	var fits := _text_width(title, name_units) <= text_w * (1.0 if name_lines == 1 else LINE_FILL) + 0.5 \
		and _text_width(malus_text, malus_units) <= malus_w * (1.0 if malus_lines == 1 else LINE_FILL) + 0.5
	return {"pad": pad, "side": side, "top_h": top_h, "text_w": text_w, "malus_w": malus_w, "malus_h": malus_h,
		"name_units": name_units, "name_lines": name_lines, "malus_units": malus_units,
		"malus_lines": malus_lines, "fits": fits}

func _build_node(row: int, lane: int) -> void:
	var data := node(row, lane)
	if data.is_empty():
		return
	var rect := node_rect(row, lane)
	var holder := Control.new()
	holder.name = "Node_%d_%d" % [row, lane]
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.position = rect.position
	holder.size = rect.size
	_content.add_child(holder)
	_holders[Vector2i(row, lane)] = holder
	var circuit: Dictionary = data.get("circuit", {})
	var station: Dictionary = data.get("station", {})
	if is_field(row, lane):
		_build_field(holder, circuit, station, malus_level(row, lane))
		return
	if not is_card(row, lane):
		_add_sign(holder, circuit, station, Rect2(rect.size * (1.0 - GLYPH_SHARE) * 0.5, rect.size * GLYPH_SHARE))
		return
	var title := String(circuit.get("short", circuit.get("name", "")))
	if not station.is_empty():
		title = String(station.get("name", ""))
	var malus: Array = data.get("malus", [])
	var malus_text := String((malus[0] as Dictionary).get("text", "")) if not malus.is_empty() else NO_MALUS
	var plan := node_text_plan(rect.size, title, malus_text)
	var pad: float = plan["pad"]
	var side: float = plan["side"]
	var top_h: float = plan["top_h"]
	var icon_at := Vector2(pad, pad * 0.5 + (top_h - side) * 0.5)
	var name_color := CircuitIconView.kind_color(String(circuit.get("kind", "")))
	if not station.is_empty():
		name_color = station.get("tint", Color.WHITE)
	_add_sign(holder, circuit, station, Rect2(icon_at, Vector2.ONE * side))
	var text_x := pad * 2.0 + side
	var name_label := _add_label(holder, title, Rect2(text_x, pad * 0.5, plan["text_w"], top_h), plan["name_units"],
		name_color, HORIZONTAL_ALIGNMENT_LEFT, "Name")
	_wrap(name_label, int(plan["name_lines"]))
	var malus_label := _add_label(holder, malus_text, Rect2(pad, pad * 0.5 + top_h, plan["malus_w"],
		plan["malus_h"]), plan["malus_units"],
		CasinoStyle.DEAL_MALUS if not malus.is_empty() else CasinoStyle.DEAL_MUTED,
		HORIZONTAL_ALIGNMENT_LEFT, "Malus")
	_wrap(malus_label, int(plan["malus_lines"]))

## Schrift eines Felds: höchstens zwei Zeilen zwischen Zeichen und Messer.
func field_text_plan(field: Vector2, title: String) -> Dictionary:
	var left := u_px(FIELD_PAD * 2.0 + FIELD_ICON_UNITS)
	var width := field.x - left - u_px(FIELD_PAD * 2.0 + METER_UNITS)
	var lines := 1
	var units := FIELD_FONT
	if _text_width(title, units) > width:
		if title.contains(" "):
			lines = 2
			units = _fit(title, width * LINE_FILL, FIELD_FONT, NODE_FONT_MIN)
		else:
			units = _fit(title, width, FIELD_FONT, NODE_FONT_MIN)
	var fits := _text_width(title, units) <= width * (1.0 if lines == 1 else LINE_FILL) + 0.5 \
		and u_px(units) * LINE_HEIGHT * lines <= field.y
	return {"left": left, "width": width, "lines": lines, "units": units, "fits": fits}

func _build_field(holder: Control, circuit: Dictionary, station: Dictionary, level: int) -> void:
	var title := String(circuit.get("short", circuit.get("name", "")))
	if not station.is_empty():
		title = String(station.get("name", ""))
	var field := holder.size
	var side := u_px(FIELD_ICON_UNITS)
	_add_sign(holder, circuit, station, Rect2(u_px(FIELD_PAD), (field.y - side) * 0.5, side, side))
	var plan := field_text_plan(field, title)
	var label := _add_label(holder, title, Rect2(plan["left"], 0.0, plan["width"], field.y), plan["units"],
		CasinoStyle.DEAL_TEXT, HORIZONTAL_ALIGNMENT_LEFT, "Name")
	_wrap(label, int(plan["lines"]))
	if level > 0:
		_add_meter(holder, Rect2(field.x - u_px(FIELD_PAD + METER_UNITS), u_px(FIELD_PAD), u_px(METER_UNITS),
			field.y - u_px(FIELD_PAD * 2.0)), level)

## Der Stärke-Messer: drei Balken übereinander, von unten gefüllt.
func _add_meter(holder: Control, rect: Rect2, level: int) -> void:
	var meter := Control.new()
	meter.name = "Level"
	meter.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(meter)
	var gap := u_px(METER_GAP)
	var h := (rect.size.y - gap * float(LEVELS - 1)) / float(LEVELS)
	for i in LEVELS:
		var bar := ColorRect.new()
		bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bar.color = CasinoStyle.DEAL_MALUS if i < level else Color(CasinoStyle.DEAL_MUTED, 0.22)
		bar.size = Vector2(rect.size.x, h)
		bar.position = Vector2(rect.position.x, rect.end.y - h * float(i + 1) - gap * float(i))
		meter.add_child(bar)

## Das Zeichen eines Knotens: die Schaltung gezeichnet, die Station als Kürzel.
func _add_sign(holder: Control, circuit: Dictionary, station: Dictionary, rect: Rect2) -> void:
	if not station.is_empty():
		var glyph := String(station.get("glyph", ""))
		_add_label(holder, glyph, rect, _fit(glyph, rect.size.x * 0.95, STATION_FONT, NODE_FONT_MIN),
			station.get("tint", Color.WHITE), HORIZONTAL_ALIGNMENT_CENTER, "Icon")
		return
	var icon := CircuitIconView.for_view(circuit)
	icon.name = "Icon"
	icon.position = rect.position
	icon.size = rect.size
	holder.add_child(icon)

func _wrap(label: Label, lines: int) -> void:
	if lines < 2:
		return
	label.clip_text = false
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.max_lines_visible = lines

func _build_solder_cards() -> void:
	var l := layout(size)
	var labels: Rect2 = l["labels"]
	var akt: Array = board.get("akt", [])
	for row in mini(akt.size(), GameRun.PATH_ROWS):
		var view: Dictionary = akt[row]
		var rect := solder_rect(size, row)
		var h := rect.size.y
		_add_label(_content, ROW_TEXT % (row + 1), Rect2(labels.position.x, rect.position.y, labels.size.x, h),
			ROW_FONT, CasinoStyle.DEAL_TEXT)
		var holder := Control.new()
		holder.name = "Solder_%d" % row
		holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
		holder.position = rect.position
		holder.size = rect.size
		holder.modulate.a = 1.0 if _candidates.has(row) else 0.3
		_content.add_child(holder)
		var pad := u_px(0.8)
		var side := h - pad * 2.0
		var icon := CircuitIconView.for_view(view)
		icon.position = Vector2(pad, pad)
		icon.size = Vector2.ONE * side
		holder.add_child(icon)
		var text_x := pad * 2.0 + side
		var text_w := rect.size.x - text_x - pad
		var title := String(view.get("name", "")) if not view.is_empty() else "–"
		_add_label(holder, title, Rect2(text_x, pad, text_w, side * 0.5),
			_fit(title, text_w, NODE_FONT, NODE_FONT_MIN),
			CircuitIconView.kind_color(String(view.get("kind", ""))), HORIZONTAL_ALIGNMENT_LEFT, "Name")
		var text := String(view.get("text", ""))
		_add_label(holder, text, Rect2(text_x, pad + side * 0.5, text_w, side * 0.5),
			_fit(text, text_w, MALUS_FONT, NODE_FONT_MIN), CasinoStyle.DEAL_TEXT)

## Das Info-Feld als reine Werte: der überfahrene Knoten, sonst der gewählte, sonst die Regel.
## bonus/malus = {title, name, span, value, words, calc, level, icon}, foot = Zeilen {text, color}.
func info_parts() -> Dictionary:
	if mode == MODE_SOLDER:
		return _solder_parts()
	var at := hovered if hovered.x >= 0 else Vector2i(current_row(), selected_lane)
	var data := node(at.x, at.y)
	if data.is_empty():
		return {"bonus": _part(BONUS_TITLE, "", BONUS_SPAN_IDLE, "+", BONUS_IDLE),
			"malus": _part(MALUS_TITLE, "", MALUS_SPAN_IDLE, "−", MALUS_IDLE),
			"foot": [{"text": PICK_HINT, "color": CasinoStyle.DEAL_MUTED}]}
	var tier := int(data.get("tier", 0))
	var foot: Array = [{"text": "%s · %s" % [(ROW_TEXT % (at.x + 1)).capitalize(),
		DealClause.tier_label(tier as DealClause.Tier)], "color": CasinoStyle.contract_tier_color(tier)}]
	# Voraus schweigt der Blind: an ihm ließe sich der Malus ablesen.
	if malus_known(at.x):
		var line := BLIND_TEXT % BigNumber.short(int(data.get("blind_after", 0)))
		if float(data.get("typical", 0.0)) > 0.0:
			line += AVERAGE_TEXT % BigNumber.short(roundi(float(data["typical"])))
		foot.append({"text": line, "color": CasinoStyle.margin_color(String(data.get("margin", "")))})
	return {"bonus": _bonus_part(data, at.x), "malus": _malus_part(data, at), "foot": foot}

static func _part(title: String, part_name: String, span: String, value: String, words: String,
		calc := "", level := 0, icon := {}) -> Dictionary:
	return {"title": title, "name": part_name, "span": span, "value": value, "words": words, "calc": calc,
		"level": level, "icon": icon}

func _bonus_part(data: Dictionary, row: int) -> Dictionary:
	var station: Dictionary = data.get("station", {})
	if not station.is_empty():
		var part_name := String(station.get("name", ""))
		if bool(data.get("current_station", false)):
			part_name += STATION_KEPT
		return _part(STATION_TITLE, part_name, STATION_SPAN, String(station.get("glyph", "")),
			String(station.get("text", "")), COST_TEXT % String(station.get("cost", "")))
	var circuit: Dictionary = data.get("circuit", {})
	var text := PathEffectText.circuit(String(circuit.get("id", "")))
	return _part(BONUS_TITLE, _circuit_name(circuit), BONUS_SPAN % (row + 1), String(text.get("value", "")),
		String(text.get("words", "")), PathEffectText.circuit_calc(data.get("calc", {})), 0, circuit)

## Eine Kombination steht schon in den Worten, ihr Name sagte sie doppelt.
static func _circuit_name(view: Dictionary) -> String:
	return "" if Circuit.is_combo(String(view.get("id", ""))) else String(view.get("name", ""))

func _malus_part(data: Dictionary, at: Vector2i) -> Dictionary:
	var malus: Array = data.get("malus", [])
	if malus.is_empty():
		return _part(MALUS_TITLE, "", MALUS_SPAN % (at.x + 1), NO_MALUS, "")
	if not malus_known(at.x):
		var level := malus_level(at.x, at.y)
		return _part(MALUS_TITLE, "", MALUS_SPAN % (at.x + 1), LEVEL_NAMES[level], MALUS_HIDDEN % (at.x + 1), "", level)
	var id := String((malus[0] as Dictionary).get("id", ""))
	var text := PathEffectText.malus(id)
	var once := DealClause.find(id) != null and DealClause.find(id).scope == DealClause.Scope.INSTANT
	return _part(MALUS_TITLE, String((malus[0] as Dictionary).get("name", "")),
		MALUS_ONCE if once else MALUS_SPAN % (at.x + 1), String(text.get("value", "")),
		String(text.get("words", "")), PathEffectText.malus_calc(data.get("calc", {})))

func _solder_parts() -> Dictionary:
	var row := hovered_row if hovered_row >= 0 else selected_row
	var akt: Array = board.get("akt", [])
	if row < 0 or row >= akt.size() or (akt[row] as Dictionary).is_empty():
		return {"foot": [{"text": SOLDER_HINT, "color": CasinoStyle.DEAL_MUTED}]}
	var view: Dictionary = akt[row]
	var text := PathEffectText.circuit(String(view.get("id", "")))
	return {"bonus": _part(BONUS_TITLE, _circuit_name(view), SOLDER_SPAN, String(text.get("value", "")),
		String(text.get("words", "")), "", 0, view),
		"foot": [{"text": (ROW_TEXT % (row + 1)).capitalize(), "color": CasinoStyle.DEAL_MUTED}]}

func info_text() -> String:
	var out: PackedStringArray = []
	var parts := info_parts()
	for key: String in ["bonus", "malus"]:
		for field: String in ["title", "name", "span", "value", "words", "calc"]:
			var text := String((parts.get(key, {}) as Dictionary).get(field, ""))
			if text != "":
				out.append(text)
	for line: Dictionary in parts["foot"]:
		out.append(String(line["text"]))
	return "\n".join(out)

## Wie eine Hälfte ihren Platz teilt: Wert links so breit wie nötig, daneben die Worte.
func half_plan(half: Vector2, part: Dictionary) -> Dictionary:
	var pad := u_px(INFO_GAP)
	var inner := half.x - pad * 2.0
	var meter := u_px(METER_UNITS * 1.4) + pad if int(part["level"]) > 0 else 0.0
	var value := String(part["value"])
	var value_units := _fit(value, inner * VALUE_SHARE - meter, VALUE_FONT, VALUE_FONT_MIN)
	var value_w := _text_width(value, value_units)
	var top := u_px(INFO_HEAD_UNITS) + pad * 0.5
	var body := half.y - top - (u_px(INFO_CALC_UNITS) if String(part["calc"]) != "" else pad * 0.5)
	var words_x := pad + meter + value_w + u_px(1.6)
	var words_w := half.x - words_x - pad
	var units := INFO_FONT
	while units > INFO_FONT_MIN and _words_height(String(part["words"]), words_w, units) > body:
		units -= 0.1
	var name_w := inner - _text_width(String(part["span"]), INFO_HEAD_FONT) - pad
	var fits := value_w <= inner * VALUE_SHARE - meter + 0.5 and words_w > 0.0 \
		and _words_height(String(part["words"]), words_w, units) <= body \
		and _text_width(String(part["calc"]), INFO_FONT) <= inner
	return {"pad": pad, "meter": meter, "top": top, "body": body, "value_units": value_units, "value_w": value_w,
		"words_x": words_x, "words_w": words_w, "units": units, "name_w": name_w, "fits": fits}

func _words_height(text: String, width: float, units: float) -> float:
	var px := int(unit_of(size) * units)
	return _font().get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, width, px).y

func _build_half(rect: Rect2, part: Dictionary, color: Color, node_name: String) -> void:
	var panel := Panel.new()
	panel.name = node_name
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	panel.position = rect.position
	panel.size = rect.size
	panel.add_theme_stylebox_override("panel", CasinoStyle.flat_box(NODE_BG.lerp(color, 0.07),
		Color(color, 0.45), u_px(0.15), u_px(0.9), 0.0))
	_info.add_child(panel)
	var plan := half_plan(rect.size, part)
	var pad: float = plan["pad"]
	var inner := rect.size.x - pad * 2.0
	var head := Rect2(pad, pad * 0.4, inner, u_px(INFO_HEAD_UNITS))
	var title := String(part["title"])
	if String(part["name"]) != "":
		title += " · " + String(part["name"])
	_add_label(panel, title, Rect2(head.position, Vector2(plan["name_w"], head.size.y)),
		_fit(title, plan["name_w"], INFO_HEAD_FONT, NODE_FONT_MIN), color, HORIZONTAL_ALIGNMENT_LEFT, "Title")
	_add_label(panel, String(part["span"]), head, INFO_HEAD_FONT, CasinoStyle.DEAL_MUTED,
		HORIZONTAL_ALIGNMENT_RIGHT, "Span")
	var top: float = plan["top"]
	var body: float = plan["body"]
	if int(part["level"]) > 0:
		var h := minf(body, u_px(5.4))
		_add_meter(panel, Rect2(pad, top + (body - h) * 0.5, u_px(METER_UNITS * 1.4), h), int(part["level"]))
	var value := _add_label(panel, String(part["value"]), Rect2(pad + float(plan["meter"]), top,
		float(plan["value_w"]) + u_px(0.8), body), plan["value_units"], color, HORIZONTAL_ALIGNMENT_LEFT, "Value")
	value.clip_text = false
	var words := _add_label(panel, String(part["words"]), Rect2(plan["words_x"], top, plan["words_w"], body),
		plan["units"], CasinoStyle.DEAL_TEXT, HORIZONTAL_ALIGNMENT_LEFT, "Words")
	_wrap(words, 4)
	words.size = Vector2(plan["words_w"], body)
	if String(part["calc"]) != "":
		_add_label(panel, String(part["calc"]), Rect2(pad, rect.size.y - u_px(INFO_CALC_UNITS), inner,
			u_px(3.0)), INFO_FONT, CasinoStyle.DEAL_TEXT, HORIZONTAL_ALIGNMENT_LEFT, "Calc")

func _refresh_info() -> void:
	if _info != null:
		for child in _info.get_children():
			_info.remove_child(child)
			child.queue_free()
		var parts := info_parts()
		var halves := info_halves(size)
		if parts.has("malus"):
			_build_half(halves[0], parts["bonus"], CasinoStyle.DEAL_BONUS, "Bonus")
			_build_half(halves[1], parts["malus"], CasinoStyle.DEAL_MALUS, "Malus")
		elif parts.has("bonus"):
			_build_half(halves[0].merge(halves[1]), parts["bonus"], CasinoStyle.DEAL_BONUS, "Bonus")
		var sign_rect: Rect2 = layout(size)["sign"]
		var foot: Array = parts["foot"]
		var x := halves[0].position.x + u_px(0.4)
		var line_h := sign_rect.size.y / float(maxi(1, foot.size()))
		var width := sign_rect.position.x - x - u_px(1.0)
		for i in foot.size():
			var text := String(foot[i]["text"])
			_add_label(_info, text, Rect2(x, sign_rect.position.y + line_h * float(i), width, line_h),
				_fit(text, width, INFO_FONT, INFO_FONT_MIN), foot[i]["color"], HORIZONTAL_ALIGNMENT_LEFT, "Foot_%d" % i)
	if _button != null:
		_button.disabled = not (can_solder() if mode == MODE_SOLDER else can_sign())

# --- Zeichnung --------------------------------------------------------------------

func _draw() -> void:
	if mode == MODE_NONE or size.x < 40.0:
		return
	var l := layout(size)
	var u := unit_of(size)
	draw_rect(Rect2(Vector2.ZERO, size), DECK)
	var foot: Rect2 = l["info"]
	draw_style_box(CasinoStyle.flat_box(Color(0, 0, 0, 0.35), Color(CasinoStyle.DEAL_MUTED, 0.35),
		u * 0.2, u * 1.0, 0.0), l["info"])
	draw_line(Vector2(foot.position.x, foot.position.y - u * 0.8), Vector2(foot.end.x, foot.position.y - u * 0.8),
		Color(TRACE, 0.6), maxf(1.0, u * 0.15))
	if mode == MODE_SOLDER:
		_draw_solder()
	else:
		_draw_map(l)

func _draw_map(l: Dictionary) -> void:
	var u := unit_of(size)
	var on_route := route()
	var rows: Array = state.get("rows", [])
	if rows.size() < GameRun.PATH_ROWS:
		return
	# Start: ein Bus unter Reihe 0, je Knoten ein Stich.
	var start: Rect2 = l["start"]
	var start_bar := Rect2(start.position.x, start.position.y + start.size.y * 0.1, start.size.x, u * 0.3)
	draw_rect(start_bar, Color(TRACE, 0.75))
	for lane in GameRun.PATH_LANES:
		var r := node_rect(0, lane)
		var s := String(node(0, lane).get("state", ""))
		var color := SIGNAL if s == GameRun.PATH_TAKEN else (_entry_color(lane) if s == GameRun.PATH_REACHABLE
			else Color(TRACE, 0.18))
		draw_line(Vector2(r.get_center().x, start_bar.position.y), Vector2(r.get_center().x, r.end.y), color,
			u * (TAKEN_TRACE_UNITS if s != GameRun.PATH_LOCKED else TRACE_UNITS))
	for row in GameRun.PATH_ROWS - 1:
		for lane in GameRun.PATH_LANES:
			for to: int in node(row, lane).get("links", []):
				var style := trace_style(row, lane, to, on_route)
				draw_polyline(link_points(row, lane, to), style["color"], style["width"], true)
	# Boss: von jedem Knoten der fünften Reihe ein Zug in den Boss.
	var boss: Rect2 = l["boss"]
	for lane in GameRun.PATH_LANES:
		var r := node_rect(GameRun.PATH_ROWS - 1, lane)
		var s := String(node(GameRun.PATH_ROWS - 1, lane).get("state", ""))
		var target := Vector2(boss.position.x + boss.size.x * (0.25 + 0.25 * lane), boss.end.y)
		var mid := (r.position.y + boss.end.y) * 0.5
		var color := Color(TRACE, 0.18)
		if s == GameRun.PATH_TAKEN:
			color = SIGNAL
		elif on_route.has(Vector2i(GameRun.PATH_ROWS - 1, lane)):
			color = Color(CasinoStyle.GOLD, 0.6)
		elif s != GameRun.PATH_LOCKED:
			color = Color(TRACE, 0.6 if on_route.is_empty() else 0.35)
		draw_polyline(PackedVector2Array([Vector2(r.get_center().x, r.position.y), Vector2(r.get_center().x, mid),
			Vector2(target.x, mid), target]), color, u * TRACE_UNITS, true)
	draw_style_box(CasinoStyle.flat_box(Color(0.16, 0.05, 0.05, 0.95), CasinoStyle.BOSS_COLOR, u * 0.35,
		u * 1.2, 0.0), boss)
	for row in GameRun.PATH_ROWS:
		for lane in GameRun.PATH_LANES:
			_draw_node(row, lane, node_alpha(row, lane, on_route))

## Karte und Feld eckig, Zeichen rund, Station quadratisch; der Saum ist neutral, Gold heißt wählbar.
func _draw_node(row: int, lane: int, alpha: float) -> void:
	var u := unit_of(size)
	var data := node(row, lane)
	var rect := node_rect(row, lane)
	var s := String(data.get("state", ""))
	var card := is_card(row, lane)
	var radius := u * 0.9
	if not card and not is_field(row, lane) and (data.get("station", {}) as Dictionary).is_empty():
		radius = rect.size.x * 0.5
	var rim := Color(CasinoStyle.DEAL_MUTED, 0.6 * alpha)
	var width := u * 0.2
	if s == GameRun.PATH_TAKEN:
		rim = SIGNAL
		width = u * 0.35
	elif card:
		rim = CasinoStyle.GOLD if selected_lane == lane else Color(CasinoStyle.GOLD, 0.5)
		width = u * (0.5 if selected_lane == lane else 0.25)
	elif hovered == Vector2i(row, lane):
		rim = CasinoStyle.DEAL_TEXT
	var fill := NODE_BG.lerp(Color.WHITE, 0.1) if hovered == Vector2i(row, lane) else NODE_BG
	draw_style_box(CasinoStyle.flat_box(fill, rim, width, radius, 0.0), rect)

func _draw_solder() -> void:
	var u := unit_of(size)
	for row in GameRun.PATH_ROWS:
		var rect := solder_rect(size, row)
		var candidate := _candidates.has(row)
		var rim := CasinoStyle.GOLD if selected_row == row else Color(TRACE, 0.9 if candidate else 0.3)
		var fill := NODE_BG.lerp(Color(CasinoStyle.GOLD, 1.0), 0.1) if hovered_row == row and candidate else NODE_BG
		draw_style_box(CasinoStyle.flat_box(fill, rim, u * (0.45 if selected_row == row else 0.25), u * 0.9, 0.0),
			rect)
