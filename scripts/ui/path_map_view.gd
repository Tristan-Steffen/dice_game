class_name PathMapView
extends Control
## Die LEITERBAHN als Hub-Seite: Start unten, Boss oben, fünf Reihen zu drei Knoten. Liest nur
## GameRun.path_view_state() und circuit_board_state(); gebucht wird in scene_root. Nach der
## Boss-Runde dieselbe Seite als LÖTEN: eine Akt-Schaltung wird dauerhaft.

signal node_selected(lane: int)
signal node_signed(lane: int)
signal solder_chosen(row: int)

const MODE_NONE := ""
const MODE_PATH := "path"
const MODE_SOLDER := "solder"

const TITLE := "LEITERBAHN · Akt %d"
const SUBTITLE := "Unten startest du, oben wartet der Boss."
const SOLDER_TITLE := "LÖTEN · Akt %d"
const SOLDER_SUBTITLE := "Eine Schaltung dieses Akts wird dauerhaft, die übrigen verfallen."
const ROW_TEXT := "RUNDE %d"
const BLIND_TEXT := "Blind %s"
const BOSS_TEXT := "BOSS-RUNDE"
const BOSS_LINE := "Seele · eine Schaltung wird dauerhaft"
const START_TEXT := "START"
const SIGN_TEXT := "Unterschreiben"
const SOLDER_TEXT := "Festlöten"
const PICK_HINT := "Wähle einen leuchtenden Knoten der nächsten Runde."
const SOLDER_HINT := "Wähle die Schaltung, die du behältst."
const NO_MALUS := "Kein Malus"
const AKT_STRIP := "DIESER AKT"
const PERMANENT_STRIP := "DAUERHAFT"
const AFTER_TEXT := "Blind danach"
const TAKEN_TEXT := "genommen"
const HERE_TEXT := "hier"

const SIGNAL := Color(0.45, 1.0, 0.95)
const TRACE := Color(0.2, 0.55, 0.42)
const DECK := Color(0.03, 0.07, 0.06, 0.92)
const NODE_BG := Color(0.02, 0.04, 0.04, 0.96)

## Maße in u = Breite / 100.
const HEAD_UNITS := 7.0
const FOOT_UNITS := 24.0
const MARGIN_UNITS := 2.0
const LABEL_UNITS := 10.0
const NODE_WIDTH_SHARE := 0.86
const NODE_HEIGHT_SHARE := 0.72
const BOSS_UNITS := 8.0
const START_UNITS := 3.0
const PORT_SHARE := 0.22
const TRACK_LOW := 0.35
const TRACK_HIGH := 0.65
const CHAMFER_UNITS := 1.4
const TRACE_UNITS := 0.42
const TAKEN_TRACE_UNITS := 0.7
const INFO_SHARE := 0.56
const SIGN_UNITS := 5.0
const SLOT_UNITS := 5.6
## Schriftgrade (u).
const TITLE_FONT := 3.2
const SUB_FONT := 2.0
const ROW_FONT := 2.2
const BLIND_FONT := 2.0
## Ein Grad für alle Namen, wie beim Malus.
const NODE_FONT := 2.3
## Kleinste Grade: an der Hub-Station ~9 Bildschirm-px.
const NODE_FONT_MIN := 1.7
## Ein Grad für alle Mali; zu lang bricht zweizeilig um und schrumpft erst dann.
const MALUS_FONT := 1.9
const MALUS_FONT_MIN := 1.65
## Zeilenhöhe je Grad und nutzbarer Anteil zweier Zeilen (Umbruch an Wortgrenzen).
const LINE_HEIGHT := 1.25
const LINE_FILL := 1.8
const NODE_ICON_SHARE := 0.55
const BADGE_FONT := 2.0
const INFO_HEAD_FONT := 1.8
const INFO_NAME_FONT := 2.8
const INFO_FONT := 2.1
const STRIP_FONT := 2.0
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

## Die Felder der Seite (lokale Pixel): head, map, labels, lanes, boss, start, foot, info,
## strips, sign.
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
	var info := Rect2(foot.position, Vector2(foot.size.x * INFO_SHARE - m * 0.5, foot.size.y))
	var strips := Rect2(Vector2(info.end.x + m, foot.position.y),
		Vector2(foot.end.x - info.end.x - m, foot.size.y - u * SIGN_UNITS - m * 0.5))
	var sign := Rect2(Vector2(strips.position.x, foot.end.y - u * SIGN_UNITS),
		Vector2(strips.size.x, u * SIGN_UNITS))
	return {"head": head, "map": map, "labels": labels, "lanes": lanes, "boss": boss,
		"start": start, "foot": foot, "info": info, "strips": strips, "sign": sign}

## Teilung der Reihen: zwischen Boss-Unterkante und Start-Oberkante, Reihe 0 unten.
static func _row_pitch(area: Vector2) -> float:
	var l := layout(area)
	var top: float = (l["boss"] as Rect2).end.y
	var bottom: float = (l["start"] as Rect2).position.y
	return (bottom - top) / float(GameRun.PATH_ROWS)

static func row_center_y(area: Vector2, row: int) -> float:
	var l := layout(area)
	var bottom: float = (l["start"] as Rect2).position.y
	return bottom - _row_pitch(area) * (float(row) + 0.5)

static func lane_center_x(area: Vector2, lane: int) -> float:
	var lanes: Rect2 = layout(area)["lanes"]
	var pitch := lanes.size.x / float(GameRun.PATH_LANES)
	return lanes.position.x + pitch * (float(lane) + 0.5)

static func node_size(area: Vector2) -> Vector2:
	var lanes: Rect2 = layout(area)["lanes"]
	return Vector2(lanes.size.x / float(GameRun.PATH_LANES) * NODE_WIDTH_SHARE,
		_row_pitch(area) * NODE_HEIGHT_SHARE)

static func node_rect(area: Vector2, row: int, lane: int) -> Rect2:
	var s := node_size(area)
	return Rect2(Vector2(lane_center_x(area, lane), row_center_y(area, row)) - s * 0.5, s)

## Die Leiterbahn von Knoten (row, from) zu (row + 1, to): gerade nach oben, schräg über
## zwei Spuren mit 45°-Fasen - nach rechts die untere Spur, nach links die obere.
static func trace_points(area: Vector2, row: int, from: int, to: int) -> PackedVector2Array:
	var a := node_rect(area, row, from)
	var b := node_rect(area, row + 1, to)
	var side := signi(to - from)
	var port := a.size.x * PORT_SHARE
	var start := Vector2(a.get_center().x + side * port, a.position.y)
	var finish := Vector2(b.get_center().x - side * port, b.end.y)
	var points := PackedVector2Array([start])
	if side != 0:
		var gap := start.y - finish.y
		var track := start.y - gap * (TRACK_LOW if side > 0 else TRACK_HIGH)
		var c := minf(unit_of(area) * CHAMFER_UNITS, gap * 0.3)
		points.append(Vector2(start.x, track + c))
		points.append(Vector2(start.x + side * c, track))
		points.append(Vector2(finish.x - side * c, track))
		points.append(Vector2(finish.x, track - c))
	points.append(finish)
	return points

## Knoten unter dem Punkt (lokal) als (Reihe, Bahn); (-1, -1) = keiner.
static func node_at_point(area: Vector2, point: Vector2) -> Vector2i:
	for row in GameRun.PATH_ROWS:
		for lane in GameRun.PATH_LANES:
			if node_rect(area, row, lane).has_point(point):
				return Vector2i(row, lane)
	return Vector2i(-1, -1)

func node_at(point: Vector2) -> Vector2i:
	if mode != MODE_PATH:
		return Vector2i(-1, -1)
	return node_at_point(size, point)

## Karte einer Akt-Schaltung im LÖTEN (Reihe 0 unten wie auf der Bahn).
static func solder_rect(area: Vector2, row: int) -> Rect2:
	var lanes: Rect2 = layout(area)["lanes"]
	var w := lanes.size.x * 0.7
	var h := _row_pitch(area) * NODE_HEIGHT_SHARE
	return Rect2(Vector2(lanes.get_center().x - w * 0.5, row_center_y(area, row) - h * 0.5), Vector2(w, h))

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

## Farbe und Breite einer Leiterbahn nach den Zuständen ihrer Enden.
func trace_style(row: int, from: int, to: int) -> Dictionary:
	var u := unit_of(size)
	var a := String(node(row, from).get("state", ""))
	var b := String(node(row + 1, to).get("state", ""))
	if a == GameRun.PATH_TAKEN and b == GameRun.PATH_TAKEN:
		return {"color": SIGNAL, "width": u * TAKEN_TRACE_UNITS}
	if a == GameRun.PATH_TAKEN and b == GameRun.PATH_REACHABLE:
		return {"color": CasinoStyle.GOLD, "width": u * TAKEN_TRACE_UNITS}
	if a != GameRun.PATH_LOCKED and b != GameRun.PATH_LOCKED:
		return {"color": Color(TRACE, 0.75), "width": u * TRACE_UNITS}
	return {"color": Color(TRACE, 0.22), "width": u * TRACE_UNITS}

# --- Bedienung --------------------------------------------------------------------

## Wählt einen erreichbaren Knoten der laufenden Runde (-1 = keiner); meldet node_selected.
func select(lane: int) -> bool:
	if mode != MODE_PATH or not _reachable(state, lane):
		return false
	selected_lane = lane
	_refresh_info()
	queue_redraw()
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
			queue_redraw()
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
	if size.x < 40.0 or size.y < 40.0:
		return
	var l := layout(size)
	var u := unit_of(size)
	var head: Rect2 = l["head"]
	var solder_mode := mode == MODE_SOLDER
	_add_label(_content, (SOLDER_TITLE if solder_mode else TITLE) % _akt,
		Rect2(head.position, Vector2(head.size.x, head.size.y * 0.58)), TITLE_FONT,
		CasinoStyle.GOLD if solder_mode else CasinoStyle.DEAL_TEXT, HORIZONTAL_ALIGNMENT_LEFT, "Title")
	_add_label(_content, SOLDER_SUBTITLE if solder_mode else SUBTITLE,
		Rect2(head.position + Vector2(0.0, head.size.y * 0.58), Vector2(head.size.x, head.size.y * 0.42)),
		SUB_FONT, CasinoStyle.DEAL_MUTED)
	if solder_mode:
		_build_solder_cards()
	else:
		_build_map()
	_build_strips(l["strips"])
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
	queue_redraw()

func _build_map() -> void:
	var l := layout(size)
	var labels: Rect2 = l["labels"]
	var current := int(state.get("row", -1))
	var rows: Array = state.get("rows", [])
	for row in mini(rows.size(), GameRun.PATH_ROWS):
		var y := row_center_y(size, row)
		var h := node_size(size).y
		var color := CasinoStyle.GOLD if row == current and bool(state.get("pending", false)) \
			else CasinoStyle.DEAL_TEXT
		_add_label(_content, ROW_TEXT % (row + 1), Rect2(labels.position.x, y - h * 0.5, labels.size.x, h * 0.5),
			ROW_FONT, color, HORIZONTAL_ALIGNMENT_LEFT, "Row_%d" % row)
		var lane := _taken_lane(row)
		var played: Array = state.get("played", [])
		var blind := int(played[row]) if row < played.size() and int(played[row]) >= 0 \
			else int(node(row, lane if lane >= 0 else 1).get("blind_after", 0))
		_add_label(_content, BLIND_TEXT % BigNumber.short(blind), Rect2(labels.position.x, y, labels.size.x, h * 0.5),
			BLIND_FONT, CasinoStyle.DEAL_MUTED)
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

func u_px(units: float) -> float:
	return unit_of(size) * units

func _text_width(text: String, units: float) -> float:
	return _font().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, int(unit_of(size) * units)).x

## Schrift eines Knotens: ein Grad für alle, zu lange Texte brechen zweizeilig um (ein
## zweizeiliger Malus verkleinert das Zeichen); nichts unter NODE_FONT_MIN bzw. MALUS_FONT_MIN.
func node_text_plan(node_size: Vector2, title: String, malus_text: String) -> Dictionary:
	var pad := u_px(0.8)
	var malus_w := node_size.x - pad * 2.0
	var malus_units := MALUS_FONT
	var malus_lines := 1
	if _text_width(malus_text, malus_units) > malus_w:
		malus_lines = 2
		malus_units = _fit(malus_text, malus_w * LINE_FILL, MALUS_FONT, MALUS_FONT_MIN)
	var malus_h := u_px(malus_units) * (LINE_HEIGHT if malus_lines == 1 else LINE_HEIGHT * 2.0)
	var top_h := node_size.y - pad * 1.5 - malus_h
	var side := minf(minf(top_h, node_size.y * NODE_ICON_SHARE), node_size.x * 0.22)
	var text_w := node_size.x - pad * 3.0 - side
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
	var rect := node_rect(size, row, lane)
	var holder := Control.new()
	holder.name = "Node_%d_%d" % [row, lane]
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.position = rect.position
	holder.size = rect.size
	holder.modulate.a = node_alpha(String(data.get("state", "")))
	_content.add_child(holder)
	var circuit: Dictionary = data.get("circuit", {})
	var title := String(circuit.get("short", circuit.get("name", "")))
	var malus: Array = data.get("malus", [])
	var malus_text := String((malus[0] as Dictionary).get("text", "")) if not malus.is_empty() else NO_MALUS
	var plan := node_text_plan(rect.size, title, malus_text)
	var pad: float = plan["pad"]
	var side: float = plan["side"]
	var top_h: float = plan["top_h"]
	var icon := CircuitIconView.for_view(circuit)
	icon.name = "Icon"
	icon.position = Vector2(pad, pad * 0.5 + (top_h - side) * 0.5)
	icon.size = Vector2.ONE * side
	holder.add_child(icon)
	var text_x := pad * 2.0 + side
	var name_label := _add_label(holder, title, Rect2(text_x, pad * 0.5, plan["text_w"], top_h), plan["name_units"],
		CircuitIconView.kind_color(String(circuit.get("kind", ""))), HORIZONTAL_ALIGNMENT_LEFT, "Name")
	_wrap(name_label, int(plan["name_lines"]))
	var malus_label := _add_label(holder, malus_text, Rect2(pad, pad * 0.5 + top_h, plan["malus_w"],
		plan["malus_h"]), plan["malus_units"],
		CasinoStyle.DEAL_MALUS if not malus.is_empty() else CasinoStyle.DEAL_MUTED,
		HORIZONTAL_ALIGNMENT_LEFT, "Malus")
	_wrap(malus_label, int(plan["malus_lines"]))

func _wrap(label: Label, lines: int) -> void:
	if lines < 2:
		return
	label.clip_text = false
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.max_lines_visible = lines

static func node_alpha(node_state: String) -> float:
	match node_state:
		GameRun.PATH_TAKEN, GameRun.PATH_REACHABLE:
			return 1.0
		GameRun.PATH_AHEAD:
			return 0.78
	return 0.28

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

## Die Leisten „DIESER AKT“ und „DAUERHAFT“: je Platz das Zeichen der Schaltung.
func _build_strips(rect: Rect2) -> void:
	var caption_h := u_px(STRIP_FONT * 1.5)
	var slot := minf(u_px(SLOT_UNITS), (rect.size.y - caption_h * 2.0) * 0.5)
	var gap := u_px(0.8)
	var y := rect.position.y
	for spec: Array in [[AKT_STRIP, board.get("akt", []), "Akt"], [PERMANENT_STRIP, board.get("permanent", []), "Perm"]]:
		_add_label(_content, String(spec[0]), Rect2(rect.position.x, y, rect.size.x, caption_h), STRIP_FONT,
			CasinoStyle.DEAL_MUTED)
		y += caption_h
		var views: Array = spec[1]
		for i in views.size():
			var view: Dictionary = views[i]
			var box := Rect2(rect.position.x + float(i) * (slot + gap), y, slot, slot)
			var icon := CircuitIconView.for_view(view)
			icon.name = "%s_%d" % [spec[2], i]
			icon.position = box.position + Vector2.ONE * slot * 0.14
			icon.size = Vector2.ONE * slot * 0.72
			_content.add_child(icon)
		y += slot + gap

## Das Info-Feld: der überfahrene Knoten, sonst der gewählte, sonst der Hinweis.
func info_lines() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if mode == MODE_SOLDER:
		var row := hovered_row if hovered_row >= 0 else selected_row
		var akt: Array = board.get("akt", [])
		if row < 0 or row >= akt.size() or (akt[row] as Dictionary).is_empty():
			out.append({"text": SOLDER_HINT, "units": INFO_FONT, "color": CasinoStyle.DEAL_MUTED})
			return out
		var view: Dictionary = akt[row]
		out.append({"text": ROW_TEXT % (row + 1), "units": INFO_HEAD_FONT, "color": CasinoStyle.DEAL_MUTED})
		out.append({"text": String(view.get("name", "")), "units": INFO_NAME_FONT,
			"color": CircuitIconView.kind_color(String(view.get("kind", ""))), "glyph": view})
		out.append({"text": String(view.get("text", "")), "units": INFO_FONT, "color": CasinoStyle.DEAL_TEXT})
		return out
	var at := hovered if hovered.x >= 0 else Vector2i(int(state.get("row", -1)), selected_lane)
	var data := node(at.x, at.y)
	if data.is_empty():
		out.append({"text": PICK_HINT, "units": INFO_FONT, "color": CasinoStyle.DEAL_MUTED})
		return out
	var tier := int(data.get("tier", 0))
	var circuit: Dictionary = data.get("circuit", {})
	out.append({"text": "%s · %s" % [ROW_TEXT % (at.x + 1), DealClause.tier_label(tier as DealClause.Tier)],
		"units": INFO_HEAD_FONT, "color": CasinoStyle.contract_tier_color(tier)})
	out.append({"text": String(circuit.get("name", "")), "units": INFO_NAME_FONT,
		"color": CircuitIconView.kind_color(String(circuit.get("kind", ""))), "glyph": circuit})
	out.append({"text": String(circuit.get("text", "")), "units": INFO_FONT, "color": CasinoStyle.DEAL_TEXT})
	var malus: Array = data.get("malus", [])
	out.append({"text": String((malus[0] as Dictionary).get("text", "")) if not malus.is_empty() else NO_MALUS,
		"units": INFO_FONT, "color": CasinoStyle.DEAL_MALUS if not malus.is_empty() else CasinoStyle.DEAL_MUTED})
	out.append({"text": "%s %s" % [AFTER_TEXT, BigNumber.short(int(data.get("blind_after", 0)))],
		"units": INFO_FONT, "color": CasinoStyle.margin_color(String(data.get("margin", "")))})
	return out

func info_text() -> String:
	var parts: PackedStringArray = []
	for line in info_lines():
		parts.append(String(line["text"]))
	return "\n".join(parts)

func _refresh_info() -> void:
	if _info != null:
		for child in _info.get_children():
			_info.remove_child(child)
			child.queue_free()
		var rect: Rect2 = layout(size)["info"]
		var y := rect.position.y + u_px(1.0)
		var pad := u_px(1.4)
		for line in info_lines():
			var units := float(line["units"])
			var h := u_px(units * 1.45)
			var x := rect.position.x + pad
			if line.has("glyph"):
				var icon := CircuitIconView.for_view(line["glyph"])
				icon.position = Vector2(x, y)
				icon.size = Vector2.ONE * h
				_info.add_child(icon)
				x += h + u_px(0.8)
			var width := rect.end.x - pad - x
			var label := _add_label(_info, String(line["text"]), Rect2(x, y, width, h),
				_fit(String(line["text"]), width, units, units * 0.8), line["color"])
			label.clip_text = true
			y += h + u_px(0.35)
	if _button != null:
		_button.disabled = not (can_solder() if mode == MODE_SOLDER else can_sign())

# --- Zeichnung --------------------------------------------------------------------

func _draw() -> void:
	if mode == MODE_NONE or size.x < 40.0:
		return
	var l := layout(size)
	var u := unit_of(size)
	draw_rect(Rect2(Vector2.ZERO, size), DECK)
	var foot: Rect2 = l["foot"]
	draw_style_box(CasinoStyle.flat_box(Color(0, 0, 0, 0.35), Color(CasinoStyle.DEAL_MUTED, 0.35),
		u * 0.2, u * 1.0, 0.0), l["info"])
	draw_style_box(CasinoStyle.flat_box(Color(0, 0, 0, 0.25), Color(CasinoStyle.DEAL_MUTED, 0.25),
		u * 0.2, u * 1.0, 0.0), (l["strips"] as Rect2).grow(u * 0.6))
	draw_line(Vector2(foot.position.x, foot.position.y - u * 0.8), Vector2(foot.end.x, foot.position.y - u * 0.8),
		Color(TRACE, 0.6), maxf(1.0, u * 0.15))
	if mode == MODE_SOLDER:
		_draw_solder()
	else:
		_draw_map(l)

func _draw_map(l: Dictionary) -> void:
	var u := unit_of(size)
	var rows: Array = state.get("rows", [])
	if rows.size() < GameRun.PATH_ROWS:
		return
	# Start: ein Bus unter Reihe 0, je Knoten ein Stich.
	var start: Rect2 = l["start"]
	var start_bar := Rect2(start.position.x, start.position.y + start.size.y * 0.1, start.size.x, u * 0.3)
	draw_rect(start_bar, Color(TRACE, 0.75))
	for lane in GameRun.PATH_LANES:
		var r := node_rect(size, 0, lane)
		var s := String(node(0, lane).get("state", ""))
		var color := SIGNAL if s == GameRun.PATH_TAKEN else (CasinoStyle.GOLD if s == GameRun.PATH_REACHABLE
			else Color(TRACE, 0.22))
		draw_line(Vector2(r.get_center().x, start_bar.position.y), Vector2(r.get_center().x, r.end.y), color,
			u * (TAKEN_TRACE_UNITS if s != GameRun.PATH_LOCKED else TRACE_UNITS))
	for row in GameRun.PATH_ROWS - 1:
		for lane in GameRun.PATH_LANES:
			for to: int in node(row, lane).get("links", []):
				var style := trace_style(row, lane, to)
				draw_polyline(trace_points(size, row, lane, to), style["color"], style["width"], true)
	# Boss: von jedem Knoten der fünften Reihe ein Zug in den Boss.
	var boss: Rect2 = l["boss"]
	for lane in GameRun.PATH_LANES:
		var r := node_rect(size, GameRun.PATH_ROWS - 1, lane)
		var s := String(node(GameRun.PATH_ROWS - 1, lane).get("state", ""))
		var target := Vector2(boss.position.x + boss.size.x * (0.25 + 0.25 * lane), boss.end.y)
		var mid := (r.position.y + boss.end.y) * 0.5
		var color := SIGNAL if s == GameRun.PATH_TAKEN else (Color(TRACE, 0.75) if s != GameRun.PATH_LOCKED
			else Color(TRACE, 0.22))
		draw_polyline(PackedVector2Array([Vector2(r.get_center().x, r.position.y), Vector2(r.get_center().x, mid),
			Vector2(target.x, mid), target]), color, u * TRACE_UNITS, true)
	draw_style_box(CasinoStyle.flat_box(Color(0.16, 0.05, 0.05, 0.95), CasinoStyle.BOSS_COLOR, u * 0.35,
		u * 1.2, 0.0), boss)
	var current := int(state.get("row", -1))
	for row in GameRun.PATH_ROWS:
		for lane in GameRun.PATH_LANES:
			_draw_node(row, lane, row == current)

func _draw_node(row: int, lane: int, current_row: bool) -> void:
	var u := unit_of(size)
	var data := node(row, lane)
	var rect := node_rect(size, row, lane)
	var s := String(data.get("state", ""))
	var tint := CasinoStyle.contract_tier_color(int(data.get("tier", 0)))
	var alpha := node_alpha(s)
	var at := Vector2i(row, lane)
	if s == GameRun.PATH_TAKEN:
		draw_style_box(CasinoStyle.flat_box(Color(0, 0, 0, 0), SIGNAL, u * 0.3, u * 1.3, 0.0), rect.grow(u * 0.55))
	elif s == GameRun.PATH_REACHABLE and current_row:
		var rim := CasinoStyle.GOLD if selected_lane == lane else Color(CasinoStyle.GOLD, 0.55)
		draw_style_box(CasinoStyle.flat_box(Color(0, 0, 0, 0), rim, u * (0.45 if selected_lane == lane else 0.25),
			u * 1.3, 0.0), rect.grow(u * 0.55))
	var fill := NODE_BG
	if hovered == at:
		fill = NODE_BG.lerp(Color(tint, 1.0), 0.12)
	draw_style_box(CasinoStyle.flat_box(Color(fill, fill.a * alpha), Color(tint, alpha), u * 0.25, u * 0.9, 0.0),
		rect)

func _draw_solder() -> void:
	var u := unit_of(size)
	for row in GameRun.PATH_ROWS:
		var rect := solder_rect(size, row)
		var candidate := _candidates.has(row)
		var rim := CasinoStyle.GOLD if selected_row == row else Color(TRACE, 0.9 if candidate else 0.3)
		var fill := NODE_BG.lerp(Color(CasinoStyle.GOLD, 1.0), 0.1) if hovered_row == row and candidate else NODE_BG
		draw_style_box(CasinoStyle.flat_box(fill, rim, u * (0.45 if selected_row == row else 0.25), u * 0.9, 0.0),
			rect)
