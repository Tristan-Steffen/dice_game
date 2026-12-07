class_name DealDeskView
extends Control
## Die Hub-Seite BOSS-WÜRFEL der Deal-Wahl: groß das Netz, daneben der Stempel der GEWÄHLTEN
## Karte, die Pfeile, „Wählen“ und darunter die AUSKUNFT (FaceCardView) der Zelle unter dem Zeiger. Probieren bucht nichts - Wahl, Lage und Drehung sind
## Fenster-Zustand; die Seite MELDET deal_signed, scene_root bucht über GameRun.take_route.

signal deal_signed(index: int, face: int, cell: int, turns: int)

const TITLE := "Boss-Würfel"
const ROTATE_LEFT_TEXT := "◀"
const ROTATE_RIGHT_TEXT := "▶"
const SIGN_TEXT := "Unterschreiben"
const PICK_HINT := "Wähle einen Deal in der Grube."
const BOSS_HINT := "Die Boss-Kondition gibt dem Würfel seine Seele."
const SOUL_TEXT := "Seele: %s"
## Höhe der Auskunft und Kante des Stempel-Felds (Seiten-Einheiten).
const INFO_UNITS := 16.0
const STAMP_BOX_UNITS := 18.5
## Die Hinweis-Zeile zwischen Stempel-Feld und Auskunft.
const HINT_UNITS := 3.0
const NO_NUMBER := "–"
## Höhe des Netzes in Seiten-Einheiten - sie bestimmt, wie nah die Kamera kommt.
const NET_HEIGHT_UNITS := 32.0
const GHOST_RIM := Color("#ffcc00")
const HOVER_RIM := Color("#fff2b3")
const FIZZLE_TINT := Color(0.45, 0.47, 0.52, 1.0)
const BLANK_FILL := Color(0.9, 0.92, 0.96)
const FLASH_TIME := 0.9

var run: GameRun
var _offers: Dictionary = {}
var _key := ""
var _selected := -1
## Je Karte die angeheftete Lage {face, cell, turns} und die Drehung des Geistes.
var _pins: Dictionary = {}
var _turns: Dictionary = {}
var _die: Dictionary = {}
var _sealed := false
var _hover_face := -1
var _ghost: Dictionary = {}
var _flash: Dictionary = {}
var _u := 10.0
var _cell := 0.0
var _net_origin := Vector2.ZERO
var _stamp_box := Rect2()
var _focus := Rect2()
var _net_key := ""
var _net: Control
var _stamp: Control
var _cells: Dictionary = {}
var _title: Label
var _summary: Label
var _stamp_cell := 0.0
var _hint: Label
var _info: FaceCardView
var _info_hint: Label
var _info_box := Rect2()
## Stempel-Zelle unter dem Zeiger: am Stempel der Seite (Index) bzw. auf einer Karte der Grube.
var _hover_stamp := -1
var _card_cell: Dictionary = {}
## Dreht im Uhrzeigersinn (▶); rotate_back_button dagegen (◀).
var rotate_button: Button
var rotate_back_button: Button
var sign_button: Button

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	clip_contents = true
	_title = _make_label("Title", CasinoStyle.GOLD)
	_summary = _make_label("Summary", CasinoStyle.DEAL_TEXT)
	_summary.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_hint = _make_label("Hint", CasinoStyle.DEAL_MUTED)
	_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info_hint = _make_label("InfoHint", CasinoStyle.DEAL_MUTED)
	_info_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info_hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_info = FaceCardView.new()
	_info.name = "Info"
	add_child(_info)
	rotate_back_button = _make_button("RotateBackButton", ROTATE_LEFT_TEXT, func() -> void: rotate(-1))
	rotate_button = _make_button("RotateButton", ROTATE_RIGHT_TEXT, func() -> void: rotate(1))
	sign_button = _make_button("SignButton", SIGN_TEXT, func() -> void: sign_deal())
	resized.connect(_relayout)
	mouse_exited.connect(func() -> void: hover_at(Vector2(-1e6, -1e6)))

func _make_label(node_name: String, color: Color) -> Label:
	var label := CasinoStyle.label("", 16.0, color, HORIZONTAL_ALIGNMENT_CENTER, 2)
	label.name = node_name
	label.clip_text = true
	add_child(label)
	return label

func _make_button(node_name: String, text: String, action: Callable) -> Button:
	var button := Button.new()
	button.name = node_name
	button.text = text
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.pressed.connect(action)
	add_child(button)
	return button

## Wie jede Hub-Seite: gerufen nach dem Anhängen.
func layout() -> void:
	_relayout()

## Schlägt die Seite für den Lauf auf: Auslage und Würfel liest sie aus GameRun (nur lesend).
func open(game_run: GameRun) -> void:
	run = game_run
	if run == null:
		return
	set_offers(run.route_view_state())
	set_die(run.boss_die_state())

## Eine NEUE Auslage räumt Wahl, Lagen und Drehungen; dieselbe läßt alles stehen.
func set_offers(view_state: Dictionary) -> void:
	var key := offers_key(view_state)
	if key != _key:
		_key = key
		_selected = -1
		_pins.clear()
		_turns.clear()
		_sealed = false
	_offers = view_state.duplicate(true)
	_refresh()

func set_die(view_state: Dictionary) -> void:
	_die = view_state.duplicate(true)
	_net_key = ""
	_refresh()

## Harter Weg (Laufwechsel): alles fort.
func reset() -> void:
	run = null
	_offers = {}
	_key = ""
	_selected = -1
	_pins.clear()
	_turns.clear()
	_die = {}
	_sealed = false
	_ghost = {}
	_flash.clear()
	_hover_face = -1
	_hover_stamp = -1
	_card_cell = {}
	_net_key = ""
	_relayout()

## Nach der Unterschrift: die Seite zeigt nur noch den gebuchten Würfel, sie nimmt nichts mehr an.
func seal() -> void:
	_sealed = true
	_hover_face = -1
	_refresh()

func sealed() -> bool:
	return _sealed

## Schlüssel einer Auslage: Runde und je Karte Stufe, Stempel, Seele, Klauseln.
static func offers_key(view_state: Dictionary) -> String:
	var parts: Array[String] = [str(view_state.get("round", 0))]
	for card: Dictionary in view_state.get("cards", []):
		parts.append("%d|%s|%s|%s" % [int(card.get("tier", 0)),
			var_to_str((card.get("stamp", {}) as Dictionary).get("cells", [])),
			str((card.get("soul", {}) as Dictionary).get("id", "")), str(card.get("malus", []))])
	return ";".join(parts)

func boss_round() -> bool:
	return bool(_offers.get("boss", false))

func cards() -> Array:
	return _offers.get("cards", [])

func selected() -> int:
	return _selected

func selected_card() -> Dictionary:
	var list := cards()
	return list[_selected] if _selected >= 0 and _selected < list.size() else {}

func current_stamp() -> Dictionary:
	return selected_card().get("stamp", {})

## Wählt eine Karte (-1 = keine). Lage und Drehung der Karte bleiben gemerkt.
func select(index: int) -> void:
	if _sealed:
		return
	_selected = index if index >= 0 and index < cards().size() else -1
	_refresh()

func pin_of(index: int) -> Dictionary:
	return _pins.get(index, {})

func turns_of(index: int) -> int:
	return int(_turns.get(index, 0))

func turns() -> int:
	return turns_of(_selected)

func ghost() -> Dictionary:
	return _ghost

func cell_size() -> float:
	return _cell

func stamp_cell_size() -> float:
	return _stamp_cell

func hint_text() -> String:
	return _hint.text

## Rechteck einer Netz-Zelle (lokal).
func cell_rect(face: int) -> Rect2:
	return Rect2(_net_origin + DieNetView.cell_position(face, _cell), Vector2.ONE * _cell)

func net_rect() -> Rect2:
	return Rect2(_net_origin, DieNetView.net_size(_cell))

func stamp_rect() -> Rect2:
	return _stamp_box

## Was die Kamera der Deal-Wahl sehen muß (lokal): Titel, Netz, Stempel, Knöpfe, Hinweis.
func focus_rect() -> Rect2:
	return _focus

## Unterschreiben ist scharf: eine Karte gewählt und ihr Stempel angeheftet (Boss: gewählt).
func can_sign() -> bool:
	if _sealed or selected_card().is_empty():
		return false
	return boss_round() or current_stamp().is_empty() or _pins.has(_selected)

## Die Zelle des Stempels, die unter dem Zeiger liegt: die der Mitte nächste.
func grip_cell() -> int:
	var entries: Array = current_stamp().get("cells", [])
	if entries.is_empty():
		return 0
	var low := Vector2(1e9, 1e9)
	var high := Vector2(-1e9, -1e9)
	for entry: Dictionary in entries:
		var at := Vector2(entry["at"] as Vector2i)
		low = low.min(at)
		high = high.max(at)
	var mid := (low + high) * 0.5
	var best := 0
	for i in entries.size():
		if Vector2(entries[i]["at"] as Vector2i).distance_to(mid) \
				< Vector2(entries[best]["at"] as Vector2i).distance_to(mid) - 0.001:
			best = i
	return best

## Dreht die Lage der gewählten Karte eine Vierteldrehung (step 1 = im Uhrzeigersinn,
## -1 = dagegen) - eine angeheftete an Ort.
func rotate(step := 1) -> void:
	if _sealed or _selected < 0 or current_stamp().is_empty():
		return
	var next := posmod(turns() + step, 4)
	_turns[_selected] = next
	if _pins.has(_selected):
		var pin: Dictionary = _pins[_selected]
		pin["turns"] = next
	_refresh()

## Der Zeiger über der Seite (lokal): über einer Netz-Zelle zeigt er den Geist.
func hover_at(local: Vector2) -> void:
	var face := DieNetView.face_at(local - _net_origin, _cell) if _cell > 0.0 else -1
	face = face if face >= 0 and not _sealed else -1
	var cell := _stamp_cell_at(local)
	if face == _hover_face and cell == _hover_stamp:
		return
	var net_changed := face != _hover_face
	_hover_face = face
	_hover_stamp = cell
	if net_changed:
		_refresh()
	else:
		_update_info()

## Zelle des Stempels der Seite unter einem lokalen Punkt (-1 = keine).
func _stamp_cell_at(local: Vector2) -> int:
	if _stamp == null or _sealed:
		return -1
	var cells: Array = current_stamp().get("cells", [])
	for i in cells.size():
		var tile := _stamp.find_child("Cell_%d" % i, false, false) as Control
		if tile != null and Rect2(_stamp.position + tile.position, tile.size).has_point(local):
			return i
	return -1

## Eine Stempel-Zelle auf einer Karte der Grube unter dem Zeiger ({} = keine); scene_root meldet sie.
func set_card_cell(entry: Dictionary) -> void:
	if entry == _card_cell:
		return
	_card_cell = entry.duplicate(true)
	_update_info()

func info_card() -> FaceCardView:
	return _info

func info_rect() -> Rect2:
	return _info_box

## Die Seite, die eine einzelne Stempel-Zelle allein ergäbe (null = keine Auskunft-Karte).
static func cell_def(entry: Dictionary) -> DieDefinition:
	var def := DieDefinition.new()
	match String(entry.get("kind", "")):
		StampNet.KIND_VALUE:
			def.faces[0] = int(entry.get("value", 0))
		StampNet.KIND_MATERIAL:
			def.set_face_material(0, String(entry.get("material", "")))
		StampNet.KIND_RUNE:
			def.set_rune(0, String(entry.get("rune", "")))
		_:
			return null
	return def

## Der Satz einer Sonder-Zelle ohne eigene Würfelseite (Faktor, Pfeil, Veredelung).
static func cell_hint(entry: Dictionary) -> String:
	match String(entry.get("kind", "")):
		StampNet.KIND_FACTOR:
			return "×%d: vervielfacht die Augen dieser Seite" % int(entry.get("factor", 1))
		StampNet.KIND_POINTER:
			return "Pfeil: hebt die Nachbarseite in Pfeilrichtung auf die Augen dieser Seite"
	return String(entry.get("name", ""))

static func cell_number_text(entry: Dictionary) -> String:
	if String(entry.get("kind", "")) == StampNet.KIND_VALUE:
		return "+%d" % int(entry.get("value", 0))
	return NO_NUMBER

## Der EINE Schreiber der Auskunft: Netz-Seite vor Stempel-Zelle der Seite vor Karten-Zelle.
func _update_info() -> void:
	_info_hint.text = ""
	if _sealed:
		_info.show_face(null, -1)
		return
	var face := _hover_face
	# Ohne Zeiger auf dem Netz spricht die angeheftete Seite.
	if face < 0 and bool(_ghost.get("valid", false)):
		face = int(_pins.get(_selected, {}).get("face", -1))
	if face >= 0 and not _die.is_empty():
		var shown: Array = _die.get("faces", [])
		if bool(_ghost.get("valid", false)):
			shown = _ghost.get("after", shown)
		_info.show_face(BossDieView.def_from(shown, _shown_soul()), face)
		return
	var entry: Dictionary = {}
	var cells: Array = current_stamp().get("cells", [])
	if _hover_stamp >= 0 and _hover_stamp < cells.size():
		entry = cells[_hover_stamp]
	elif not _card_cell.is_empty():
		entry = _card_cell
	elif not cells.is_empty():
		entry = cells[clampi(grip_cell(), 0, cells.size() - 1)]
	var def := cell_def(entry) if not entry.is_empty() else null
	if def == null:
		# Leer steht die Karte trotzdem: drei leere Fächer (eine Veredelung nennt ihren Namen).
		var blank := DieDefinition.new()
		_info.show_face(blank, 0, NO_NUMBER)
		if not entry.is_empty():
			_info.show_face(null, -1)
			_info_hint.text = cell_hint(entry)
		return
	_info.show_face(def, 0, cell_number_text(entry))

## Ein Klick: auf den Stempel dreht, aufs Netz heftet die Lage an.
func click_at(local: Vector2) -> bool:
	if _sealed or _selected < 0:
		return false
	if current_stamp().is_empty():
		return false
	if _stamp_box.has_point(local):
		rotate()
		return true
	hover_at(local)
	if _hover_face < 0:
		return false
	_pins[_selected] = {"face": _hover_face, "cell": grip_cell(), "turns": turns()}
	_refresh()
	return true

## Meldet die Unterschrift; gebucht wird in scene_root.
func sign_deal() -> bool:
	if not can_sign():
		return false
	var pin: Dictionary = _pins.get(_selected, {})
	deal_signed.emit(_selected, int(pin.get("face", -1)), int(pin.get("cell", 0)),
		int(pin.get("turns", 0)))
	return true

## Läßt die Zellen frisch gestempelter Seiten aufblitzen.
func flash_faces(faces: Array) -> void:
	for face in faces:
		if int(face) >= 0:
			_flash[int(face)] = 1.0

func flashing(face: int) -> bool:
	return float(_flash.get(face, 0.0)) > 0.0

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		hover_at((event as InputEventMouseMotion).position)
	elif event is InputEventMouseButton:
		var button := event as InputEventMouseButton
		if button.pressed and button.button_index == MOUSE_BUTTON_LEFT:
			if click_at(button.position):
				accept_event()
		elif button.pressed and button.button_index == MOUSE_BUTTON_RIGHT:
			rotate()
			accept_event()

func _process(delta: float) -> void:
	if _flash.is_empty():
		return
	var step := minf(delta, 0.05)
	for f in _flash.keys():
		_flash[f] = float(_flash[f]) - step / FLASH_TIME
		var rest := maxf(float(_flash[f]), 0.0)
		var cell: Control = _cells.get(f)
		if cell != null and is_instance_valid(cell):
			cell.modulate = Color(1.0 + rest, 1.0 + rest, 1.0 + rest * 0.4)
		if rest <= 0.0:
			_flash.erase(f)

## Die Lage, die der Geist zeigt: unter dem Zeiger, sonst die angeheftete.
func _shown_lay() -> Dictionary:
	if _sealed or _selected < 0 or current_stamp().is_empty():
		return {}
	if _hover_face >= 0:
		return {"face": _hover_face, "cell": grip_cell(), "turns": turns(), "hover": true}
	return _pins.get(_selected, {})

func _refresh() -> void:
	var lay := _shown_lay()
	_ghost = {}
	if not lay.is_empty() and run != null:
		_ghost = run.stamp_preview(_selected, int(lay["face"]), int(lay["cell"]), int(lay["turns"]))
		_ghost["hover"] = bool(lay.get("hover", false))
	_relayout()

func _relayout() -> void:
	_u = maxf(size.x, 1.0) / 100.0
	var u := _u
	# FLACH gebaut: Netz links, alles andere rechts daneben - so bleibt der Kamera-Rahmen
	# der Deal-Wahl niedrig und die Karten in der Grube groß.
	var edge := u * 4.0
	var top := u * 8.0
	var gap := DieNetView.GAP_FACTOR
	_cell = maxf(1.0, u * NET_HEIGHT_UNITS / (3.0 + 2.0 * gap))
	var net_span := DieNetView.net_size(_cell)
	_net_origin = Vector2(edge, top)
	var column_x := edge + net_span.x + u * 3.0
	var column_w := maxf(size.x - edge - column_x, 1.0)
	_place(_title, Rect2(edge, u * 1.5, net_span.x, u * 5.5), u * 3.8)
	_title.text = TITLE.to_upper()
	# Spalte rechts: oben links das Stempel-Feld, daneben Pfeile über „Wählen“ und der
	# Hinweis; darunter über die ganze Spalte die Auskunft, unten bündig mit dem Netz.
	var net_bottom := _net_origin.y + net_span.y
	var info_h := u * INFO_UNITS
	var box_top := u * 2.0
	var seam := u * 1.5
	_info_box = Rect2(column_x, net_bottom - info_h, column_w, info_h)
	var box_side := maxf(1.0, minf(u * STAMP_BOX_UNITS,
		minf(column_w * 0.5, _info_box.position.y - u * HINT_UNITS - seam - box_top)))
	# Die Zelle mißt an der längsten Kante DIESES Stempels (gleich in jeder Drehung),
	# höchstens so groß wie eine Netz-Zelle.
	var longest := 1
	for entry: Dictionary in current_stamp().get("cells", []):
		var at: Vector2i = entry["at"]
		longest = maxi(longest, maxi(at.x, at.y) + 1)
	_stamp_cell = minf(_cell, box_side / (float(longest) + float(longest - 1) * gap))
	_stamp_box = Rect2(column_x, box_top, box_side, box_side)
	# Boss-Runde: statt des Stempels steht dort die Seele.
	_place(_summary, _stamp_box, u * 3.2)
	_summary.text = _summary_line()
	var side_x := _stamp_box.end.x + seam
	var side_w := maxf(1.0, column_x + column_w - side_x)
	# Pfeile und „Wählen“ sind zusammen so hoch wie das Stempel-Feld.
	var button_h := maxf(1.0, (box_side - seam) * 0.5)
	var rotate_w := (side_w - seam) * 0.5
	_dress_arrow(rotate_back_button, Rect2(side_x, box_top, rotate_w, button_h), u)
	_dress_arrow(rotate_button, Rect2(side_x + rotate_w + seam, box_top, rotate_w, button_h), u)
	var sign_top := box_top + button_h + seam
	_dress_button(sign_button, Rect2(side_x, sign_top, side_w, button_h), CasinoStyle.GOLD, u)
	rotate_button.visible = not _sealed and not current_stamp().is_empty()
	rotate_back_button.visible = rotate_button.visible
	sign_button.visible = not _sealed
	sign_button.disabled = not can_sign()
	_hint.autowrap_mode = TextServer.AUTOWRAP_OFF
	_place(_hint, Rect2(column_x, _stamp_box.end.y + u * 0.4, column_w, u * HINT_UNITS), u * 2.0)
	_info.position = _info_box.position
	_info.size = _info_box.size
	_place(_info_hint, _info_box, u * 2.3)
	_focus = Rect2(0.0, 0.0, size.x, net_bottom + u * 2.0)
	_build_stamp()
	_rebuild_net()
	_update_info()

func _dress_button(button: Button, rect: Rect2, accent: Color, u: float) -> void:
	button.position = rect.position
	button.size = rect.size
	button.custom_minimum_size = rect.size
	button.clip_text = true
	button.add_theme_font_size_override("font_size", maxi(8, int(u * 3.2)))
	CasinoStyle.style_primary_button(button, accent, u)
	# Ruhig statt glühend: ohne Lichthof bleibt das Wort lesbar.
	for state in ["normal", "hover", "pressed", "focus", "disabled"]:
		var box := button.get_theme_stylebox(state) as StyleBoxFlat
		if box != null:
			box.shadow_size = 0

## Ein Pfeil-Knopf: dunkler Grund, goldener Saum und Pfeil.
func _dress_arrow(button: Button, rect: Rect2, u: float) -> void:
	button.position = rect.position
	button.size = rect.size
	button.custom_minimum_size = rect.size
	button.clip_text = true
	CasinoStyle.style_button(button, Color(0.1, 0.11, 0.2), CasinoStyle.GOLD, maxi(8, int(u * 3.4)))
	button.add_theme_color_override("font_color", CasinoStyle.GOLD)
	button.add_theme_color_override("font_hover_color", CasinoStyle.CREAM)

func _place(label: Label, rect: Rect2, font: float) -> void:
	label.position = rect.position
	label.size = rect.size
	label.add_theme_font_size_override("font_size", maxi(8, int(font)))

func _summary_line() -> String:
	var card := selected_card()
	var soul: Dictionary = card.get("soul", {})
	if not soul.is_empty():
		return SOUL_TEXT % String(soul.get("name", ""))
	return ""

## Der Stempel der gewählten Karte in seiner Drehung, mittig im Stempel-Feld.
func _build_stamp() -> void:
	if _stamp != null:
		remove_child(_stamp)
		_stamp.queue_free()
		_stamp = null
	var stamp := current_stamp()
	if _sealed or stamp.is_empty() or _cell <= 1.0:
		return
	_stamp = stamp_grid(stamp, _stamp_cell, turns(), grip_cell())
	_stamp.name = "Stamp"
	_stamp.position = _stamp_box.position + (_stamp_box.size - _stamp.size) * 0.5
	add_child(_stamp)

func _rebuild_net() -> void:
	var soul := _shown_soul()
	var key := "%s|%s|%s|%s" % [str(_ghost), str(_die), soul, str(_cell)]
	if key == _net_key:
		_update_hint()
		return
	_net_key = key
	if _net != null:
		remove_child(_net)
		_net.queue_free()
		_net = null
	_cells.clear()
	_update_hint()
	if _die.is_empty() or _cell <= 1.0:
		return
	var before: Array = _die.get("faces", [])
	var shown := before
	var hit: Array = []
	var fizzled := {}
	if bool(_ghost.get("valid", false)):
		shown = _ghost.get("after", before)
		hit = _ghost.get("faces", [])
		for entry: Dictionary in _ghost.get("fizzled", []):
			fizzled[int(entry["face"])] = String(entry["reason"])
	var def := BossDieView.def_from(shown, soul)
	_net = Control.new()
	_net.name = "Net"
	_net.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_net.position = _net_origin
	_net.size = DieNetView.net_size(_cell)
	add_child(_net)
	move_child(_net, 0)
	var rim := HOVER_RIM if bool(_ghost.get("hover", false)) else GHOST_RIM
	for f in GameRun.BOSS_DIE_FACES:
		var pos := DieNetView.cell_position(f, _cell)
		if hit.has(f):
			_net.add_child(_rim(pos, _cell, FIZZLE_TINT if fizzled.has(f) else rim))
		var cell := DieNetView._face_cell(def, f, pos, _cell)
		cell.name = "Face_%d" % f
		if fizzled.has(f):
			cell.modulate = FIZZLE_TINT
		elif hit.has(f) and f < before.size() \
				and int((before[f] as Dictionary).get("value", 0)) != def.faces[f]:
			var digit := cell.get_child(0) as Label
			digit.add_theme_color_override("font_color", DieFaceDisplay.PREVIEW_NUMBER_COLOR)
			digit.add_theme_color_override("font_outline_color", Color(0.02, 0.12, 0.05))
			digit.add_theme_constant_override("outline_size", maxi(2, int(_cell * 0.14)))
		_net.add_child(cell)
		_cells[f] = cell
	_net.add_child(DieNetView.edge_chip(def, _cell))
	for mark in DieNetView.rune_glyphs(def, _cell) + DieNetView.level_badges(def, _cell):
		_net.add_child(mark)

## Die Seele, die das Netz zeigt: die gebuchte, in der Boss-Runde die der gewählten Karte.
func _shown_soul() -> String:
	var soul := String(_die.get("soul", ""))
	if not _sealed:
		var card_soul := String((selected_card().get("soul", {}) as Dictionary).get("id", ""))
		if card_soul != "":
			soul = card_soul
	return soul

func _update_hint() -> void:
	if _sealed:
		_hint.text = ""
		return
	if selected_card().is_empty():
		_hint.text = PICK_HINT
		return
	if current_stamp().is_empty():
		_hint.text = BOSS_HINT
		return
	if bool(_ghost.get("valid", false)):
		var texts: Array[String] = []
		for entry: Dictionary in _ghost.get("fizzled", []):
			texts.append("Seite %d %s" % [int(entry["face"]) + 1,
				String(PressNetView.FIZZLE_TEXT.get(String(entry["reason"]), "verpufft"))])
		if not texts.is_empty():
			_hint.text = " · ".join(texts)
			return
		if _hover_face >= 0:
			var def := BossDieView.def_from(_ghost.get("after", []), _shown_soul())
			var detail := DieNetView.hint_for(def, _hover_face)
			_hint.text = "Seite %d: %s Augen%s" % [_hover_face + 1, FaceValue.main_text(def.faces[_hover_face]),
				(" · " + detail) if detail != "" else ""]
			return
	_hint.text = ""

## Goldener (bzw. grauer) Saum hinter einer getroffenen Zelle.
static func _rim(pos: Vector2, cell: float, color: Color) -> Panel:
	var pad := cell * 0.08 + 2.0
	var frame := Panel.new()
	frame.position = pos - Vector2(pad, pad)
	frame.size = Vector2.ONE * (cell + pad * 2.0)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box := StyleBoxFlat.new()
	box.bg_color = Color(color, 0.25)
	box.border_color = color
	box.set_border_width_all(maxi(2, int(cell * 0.06)))
	box.set_corner_radius_all(int(cell * 0.26))
	frame.add_theme_stylebox_override("panel", box)
	return frame

# --- Bausteine, die auch die Deal-Karte liest ------------------------------------

## Der Stempel als Zell-Gitter (Kantenlänge side, Lücken wie im Würfelnetz) in turns Drehungen;
## die Zelle grip (>= 0) trägt einen goldenen Saum - sie liegt unter dem Zeiger.
static func stamp_grid(stamp_view: Dictionary, side: float, stamp_turns := 0, grip := -1) -> Control:
	var entries: Array = stamp_view.get("cells", [])
	var base: Array[Vector2i] = []
	for entry: Dictionary in entries:
		base.append(entry["at"])
	var offs := BossStamp.rotate_offsets(base, stamp_turns)
	var step := side * (1.0 + DieNetView.GAP_FACTOR)
	var extent := Vector2i.ZERO
	for off in offs:
		extent = Vector2i(maxi(extent.x, off.x), maxi(extent.y, off.y))
	var root := Control.new()
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.size = Vector2(extent.x * step + side, extent.y * step + side)
	root.custom_minimum_size = root.size
	for i in offs.size():
		if i == grip:
			root.add_child(_rim(Vector2(offs[i]) * step, side, GHOST_RIM))
		var entry: Dictionary = entries[i]
		if entry.get("dir", Vector2i.ZERO) != Vector2i.ZERO:
			entry = entry.duplicate()
			entry["dir"] = BossStamp.rotate_dir(entry["dir"], stamp_turns)
		var tile := stamp_cell(entry, side)
		tile.name = "Cell_%d" % i
		tile.position = Vector2(offs[i]) * step
		root.add_child(tile)
	return root

## Kantenlänge, mit der ein Stempel in ein Feld der Breite width und Höhe height paßt.
static func fit_side(stamp_view: Dictionary, width: float, height: float, cap: float) -> float:
	var extent := Vector2i.ZERO
	for entry: Dictionary in stamp_view.get("cells", []):
		var at: Vector2i = entry["at"]
		extent = Vector2i(maxi(extent.x, at.x), maxi(extent.y, at.y))
	var across := float(extent.x + 1) + float(extent.x) * DieNetView.GAP_FACTOR
	var down := float(extent.y + 1) + float(extent.y) * DieNetView.GAP_FACTOR
	return maxf(1.0, minf(cap, minf(width / across, height / down)))

## Eine Stempel-Zelle: Augen „+3“ in der Würfel-Schrift, Material als echte Seite, Rune mit
## ihrem Zeichen, Veredelung mit der Plakette der Netze.
static func stamp_cell(entry: Dictionary, side: float) -> Control:
	var kind := String(entry.get("kind", StampNet.KIND_VALUE))
	var holder := Panel.new()
	holder.size = Vector2.ONE * side
	holder.custom_minimum_size = holder.size
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fill := BLANK_FILL
	var material := String(entry.get("material", ""))
	if kind == StampNet.KIND_MATERIAL:
		fill = DieMaterial.tint_for(material, 1)
	elif kind == StampNet.KIND_RUNE or kind == StampNet.KIND_DOPE or kind == StampNet.KIND_POINTER:
		fill = Color(0.1, 0.11, 0.2)
	elif kind == StampNet.KIND_FACTOR:
		fill = PackDrawerView.MULTIPLIER_TINT
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = DiceRowView.CHIP_BORDER
	box.set_border_width_all(maxi(1, int(side * 0.04)))
	box.set_corner_radius_all(int(side * 0.18))
	holder.add_theme_stylebox_override("panel", box)
	match kind:
		StampNet.KIND_MATERIAL:
			var texture := FaceCardView.face_texture(material, 1)
			if texture != null:
				var picture := TextureRect.new()
				picture.name = "Material"
				picture.texture = texture
				picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
				picture.size = holder.size
				picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
				holder.add_child(picture)
		StampNet.KIND_RUNE:
			var def := DieDefinition.new()
			def.set_rune(0, String(entry.get("rune", "")))
			var origin := DieNetView.cell_position(0, side)
			for mark: Control in DieNetView.rune_glyphs(def, side):
				mark.position -= origin
				holder.add_child(mark)
		StampNet.KIND_DOPE:
			var badge := DieNetView.LevelBadge.new()
			badge.tint = Color(0.75, 0.85, 1.0)
			badge.size = Vector2.ONE * side * 0.6
			badge.position = Vector2.ONE * side * 0.2
			badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
			holder.add_child(badge)
		StampNet.KIND_POINTER:
			var arrow := StampArrow.new()
			arrow.name = "Arrow"
			arrow.dir = entry.get("dir", Vector2i(1, 0))
			arrow.size = holder.size
			arrow.mouse_filter = Control.MOUSE_FILTER_IGNORE
			holder.add_child(arrow)
		_:
			var digit := Label.new()
			digit.name = "Value"
			digit.text = "+%d" % int(entry.get("value", 0))
			if kind == StampNet.KIND_FACTOR:
				digit.text = "×%d" % int(entry.get("factor", 1))
			digit.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			digit.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			digit.mouse_filter = Control.MOUSE_FILTER_IGNORE
			digit.clip_text = true
			digit.add_theme_font_override("font", DieFaceDisplay.NUMBER_FONT)
			var font_size := DieNetView.face_font_size(side)
			if digit.text.length() > 3:
				font_size = int(font_size * 0.75)
			digit.add_theme_font_size_override("font_size", font_size)
			digit.add_theme_color_override("font_color",
				Color.WHITE if kind == StampNet.KIND_FACTOR else CasinoStyle.INK)
			digit.size = holder.size
			holder.add_child(digit)
	return holder

## Der Pfeil einer Pointer-Zelle: zeigt über die Zellkante auf die Nachbarseite.
class StampArrow extends Control:
	var dir := Vector2i(1, 0)

	func _draw() -> void:
		var center := size * 0.5
		var along := Vector2(dir).normalized()
		var across := Vector2(-along.y, along.x)
		var reach := minf(size.x, size.y) * 0.36
		var tip := center + along * reach
		var tail := center - along * reach * 0.8
		var tint := Color("#ffcc00")
		draw_line(tail, tip - along * reach * 0.3, tint, maxf(1.5, reach * 0.22), true)
		draw_colored_polygon(PackedVector2Array([tip, tip - along * reach * 0.6 + across * reach * 0.45,
			tip - along * reach * 0.6 - across * reach * 0.45]), tint)
