class_name BossDieView
extends Control
## Die BOSS-PRÄMIE des Blocks als Netz auf der Hub-Startseite: alle sechs Seiten als Zellen,
## darunter Stempel-Stand, Augensumme und die Seele. Reine Anzeige aus
## GameRun.boss_die_state(); eine überfahrene Zelle nennt ihre Seite.

const TITLE := "Boss-Prämie"
const SUBTITLE := "Gehört dir nach der Boss-Runde"
const SUM_TEXT := "Summe %d"
const PROGRESS_TEXT := "%d von %d Stempeln · Summe %d"
const NO_SOUL := "Seele: wählst du in der Boss-Runde"
const TITLE_UNITS := 2.4
const LINE_UNITS := 2.0
const HINT_UNITS := 1.8
## Saum einer schon gestempelten Seite.
const STAMPED_RIM := Color("#ffd319")
const PAD_UNITS := 1.2
## Dauer des Aufblitzens einer frisch belegten Seite (s).
const FLASH_TIME := 0.9

var unit_px := 8.0
var state: Dictionary = {}
var _net: Control
var _cells: Dictionary = {}
var _cell := 0.0
var _origin := Vector2.ZERO
var _flash: Dictionary = {}
var _hover := -1
var _title: Label
var _sub: Label
var _sum: Label
var _soul: Label
var _hint: Label

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_PASS
	_title = _line("Title", TITLE_UNITS, CasinoStyle.DEAL_TEXT)
	_title.text = TITLE
	_sub = _line("Subtitle", HINT_UNITS, CasinoStyle.DEAL_MUTED)
	_sub.text = SUBTITLE
	_sum = _line("Sum", LINE_UNITS, CasinoStyle.DEAL_TEXT)
	_soul = _line("Soul", LINE_UNITS, CasinoStyle.DEAL_MUTED)
	_hint = _line("Hint", HINT_UNITS, CasinoStyle.DEAL_MUTED)
	resized.connect(_rebuild)
	mouse_exited.connect(func() -> void: _set_hover(-1))

func _line(node_name: String, units: float, color: Color) -> Label:
	var label := CasinoStyle.label("", units * unit_px, color, HORIZONTAL_ALIGNMENT_CENTER, 2)
	label.name = node_name
	label.clip_text = true
	add_child(label)
	return label

## Der EINE Schreiber; nur ein Wechsel baut neu.
func set_state(view_state: Dictionary) -> void:
	if view_state == state:
		return
	state = view_state.duplicate(true)
	_rebuild()

## Läßt die Zelle einer frisch belegten Seite aufblitzen.
func flash_face(face: int) -> void:
	if face < 0:
		return
	_flash[face] = 1.0

func flash_faces(faces: Array) -> void:
	for face in faces:
		flash_face(int(face))

func flashing(face: int) -> bool:
	return float(_flash.get(face, 0.0)) > 0.0

func faces() -> Array:
	return state.get("faces", [])

func sum_text() -> String:
	return SUM_TEXT % int(state.get("sum", 0))

## "2 von 5 Stempeln · Summe 17".
func progress_text() -> String:
	return PROGRESS_TEXT % [int(state.get("stamps", 0)), int(state.get("stamp_slots", GameRun.GOAL_BLOCK - 1)),
		int(state.get("sum", 0))]

## Ob eine Seite schon einen Stempel trägt (mehr als die nackte 1).
func stamped(face: int) -> bool:
	if face < 0 or face >= faces().size():
		return false
	var entry: Dictionary = faces()[face]
	return int(entry.get("value", 1)) != 1 or String(entry.get("material", "")) != "" \
		or String(entry.get("rune", "")) != "" or bool(entry.get("doped", false))

func soul_text() -> String:
	var essence := Essence.by_id(String(state.get("soul", "")))
	return "Seele: %s" % essence.display_name if essence != null else NO_SOUL

## Der Würfel als Definition aus einer Seiten-Liste ({value, material, doped, rune}).
static func def_from(list: Array, soul: String) -> DieDefinition:
	var def := DieDefinition.new()
	for f in mini(list.size(), 6):
		var face: Dictionary = list[f]
		def.faces[f] = int(face.get("value", 1))
		def.set_face_material(f, String(face.get("material", "")))
		if bool(face.get("doped", false)):
			def.dope(f)
		var rune := String(face.get("rune", ""))
		if rune != "":
			def.set_rune(f, rune)
	def.essence_id = soul
	return def

func boss_def() -> DieDefinition:
	return def_from(faces(), String(state.get("soul", "")))

## Rechteck einer Zelle (lokal).
func cell_rect(face: int) -> Rect2:
	return Rect2(_origin + DieNetView.cell_position(face, _cell), Vector2.ONE * _cell)

## Seite unter einem lokalen Punkt (-1 = keine).
func face_at(local: Vector2) -> int:
	if _cell <= 0.0:
		return -1
	var face := DieNetView.face_at(local - _origin, _cell)
	return face if face >= 0 else -1

## Was eine Zelle sagt: Augen samt Material und Runen.
func hint_for(face: int) -> String:
	if face < 0 or face >= faces().size():
		return ""
	var def := boss_def()
	var text := "Seite %d: %s Augen" % [face + 1, FaceValue.main_text(def.faces[face])]
	var detail := DieNetView.hint_for(def, face)
	return text + (" · " + detail if detail != "" else "")

func hint_text() -> String:
	return _hint.text

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		_set_hover(face_at((event as InputEventMouseMotion).position))

func _set_hover(face: int) -> void:
	if face == _hover:
		return
	_hover = face
	_hint.text = hint_for(face)
	queue_redraw()

func _rebuild() -> void:
	if _net != null:
		remove_child(_net)
		_net.queue_free()
		_net = null
	_cells.clear()
	var u := unit_px
	var pad := u * PAD_UNITS
	var title_h := u * TITLE_UNITS * 1.5
	var line_h := u * LINE_UNITS * 1.5
	var hint_h := u * HINT_UNITS * 1.5
	_place(_title, Rect2(0.0, 0.0, size.x, title_h), TITLE_UNITS)
	_place(_sub, Rect2(0.0, title_h, size.x, hint_h), HINT_UNITS)
	var net_box := Rect2(pad, title_h + hint_h + pad * 0.5, maxf(size.x - pad * 2.0, 1.0),
		maxf(size.y - title_h - line_h * 2.0 - hint_h * 2.0 - pad * 1.5, 1.0))
	_cell = DieNetView.cell_for(net_box.size)
	var span := DieNetView.net_size(_cell)
	_origin = net_box.position + (net_box.size - span) * 0.5
	var below := net_box.end.y
	_place(_sum, Rect2(0.0, below, size.x, line_h), LINE_UNITS)
	_place(_soul, Rect2(0.0, below + line_h, size.x, line_h), LINE_UNITS)
	_place(_hint, Rect2(0.0, below + line_h * 2.0, size.x, hint_h), HINT_UNITS)
	_sum.text = progress_text()
	_soul.text = soul_text()
	var essence := Essence.by_id(String(state.get("soul", "")))
	_soul.modulate = Essence.glow_for(essence.id).clamp() if essence != null else CasinoStyle.DEAL_MUTED
	_hint.text = hint_for(_hover)
	if faces().is_empty() or _cell <= 1.0:
		queue_redraw()
		return
	var def := boss_def()
	_net = Control.new()
	_net.name = "Net"
	_net.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_net.position = _origin
	_net.size = span
	add_child(_net)
	for f in GameRun.BOSS_DIE_FACES:
		var cell := DieNetView._face_cell(def, f, DieNetView.cell_position(f, _cell), _cell)
		cell.name = "Face_%d" % f
		_net.add_child(cell)
		_cells[f] = cell
	_net.add_child(DieNetView.edge_chip(def, _cell))
	for mark in DieNetView.rune_glyphs(def, _cell) + DieNetView.level_badges(def, _cell):
		_net.add_child(mark)
	queue_redraw()

func _place(label: Label, rect: Rect2, units: float) -> void:
	label.position = rect.position
	label.size = rect.size
	label.add_theme_font_size_override("font_size", maxi(8, int(units * unit_px)))

## Die Zelle einer Seite.
func cell_node(face: int) -> Control:
	return _cells.get(face)

func _process(delta: float) -> void:
	if _flash.is_empty():
		return
	var step := minf(delta, 0.05)
	for f in _flash.keys():
		_flash[f] = float(_flash[f]) - step / FLASH_TIME
		var rest := maxf(float(_flash[f]), 0.0)
		var cell: Control = _cells.get(f)
		if cell != null:
			cell.modulate = Color(1.0 + rest, 1.0 + rest, 1.0 + rest * 0.4)
		if rest <= 0.0:
			_flash.erase(f)

func _draw() -> void:
	if _cell <= 1.0:
		return
	var line := maxf(1.5, unit_px * 0.25)
	for f in faces().size():
		if stamped(f):
			draw_rect(cell_rect(f).grow(line * 0.5), Color(STAMPED_RIM, 0.75), false, line)
	if _hover < 0:
		return
	draw_rect(cell_rect(_hover).grow(line), CasinoStyle.DEAL_TEXT, false, line)
