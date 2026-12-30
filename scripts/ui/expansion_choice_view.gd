class_name ExpansionChoiceView
extends Control
## Die WAHL nach der Etappe auf dem Grubenboden: oben die Kopfzeile mit EINSTECKEN, je Angebot eine Karte.
## Expansion: Name, links der Platz der Maschine (nur der Sockel), rechts groß die Regel. Patch und Firmware:
## Name, Zeile, darunter der Platz der Kachel, dann der Text. Den Körper stellt scene_root an body_center_px;
## malt und meldet nur, gebucht wird in scene_root.

signal selected(index: int)
signal confirmed(index: int)

const CONFIRM_TEXT := "EINSTECKEN"
const KICKER_EXPANSION := "ETAPPE %d GEWONNEN · WÄHLE EINE EXPANSION"
const KICKER_FIRMWARE := "ETAPPE %d GEWONNEN · WÄHLE EINE FIRMWARE"
const KICKER_PATCH := "ETAPPE %d GEWONNEN · WÄHLE EINEN PATCH"
const CARD_BG := Color(0.035, 0.04, 0.075, 0.9)
const EDGE := Color(0.55, 0.6, 0.72, 0.5)
const HOVER_EDGE := Color(0.85, 0.9, 1.0, 0.85)
const SELECT_EDGE := CasinoStyle.GOLD
const WARN := CasinoStyle.CARD_MALUS
const SUB := Color(0.72, 0.76, 0.86)

## Maße in u (u = min(Breite / 100, Höhe / UNIT_ROWS)); liegen Würfel, ist die Karte flacher.
const UNIT_ROWS := 36.0
const KICKER_UNITS := 2.4
const NAME_UNITS := 3.8
const SUB_UNITS := 2.3
const TEXT_UNITS := 3.0
## Die Regel einer Expansion füllt die Karte neben der Maschine.
const WIDE_TEXT_UNITS := 4.6
const WIDE_NAME_UNITS := 4.4
const BUTTON_UNITS := 2.8
const PAD_UNITS := 1.2
const GAP_UNITS := 1.6
const BUTTON_H_UNITS := 5.2
## Kleinste Stufe der Schriftleiter (Anteil der Grundgröße).
const FIT_FLOOR := 0.6
const WIDE_FIT_FLOOR := 0.52

## entries: [{title, sub, text, warn}]; body_px = Höhe (Bild-oben) des Körpers in Display-Pixeln.
## side: der Körper steht links neben dem Text (Expansion), sonst darüber.
var entries: Array = []
var body_px := 0.0
var firmware := false
var stage := 1
var hovered := -1
var picked := -1
var side := false

var _cards: Array[Panel] = []
var _confirm: Button

func _init() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func open(p_entries: Array, p_body_px: float, p_firmware: bool, p_stage: int) -> void:
	entries = p_entries.duplicate(true)
	body_px = p_body_px
	firmware = p_firmware
	side = not p_firmware
	stage = p_stage
	hovered = -1
	picked = -1
	_build()
	visible = true

func close() -> void:
	visible = false

func unit() -> float:
	return maxf(minf(size.x / 100.0, size.y / UNIT_ROWS), 1.0)

## Reine Lage: {kicker, columns, names, bodies, texts, button} in fenster-lokalen Pixeln.
static func layout(area: Vector2, count: int, body: float, beside := false) -> Dictionary:
	var u := maxf(minf(area.x / 100.0, area.y / UNIT_ROWS), 1.0)
	var pad := u * PAD_UNITS
	var gap := u * GAP_UNITS
	# EINSTECKEN teilt die Kopfzeile mit dem Kicker: unten braucht die Regel jede Zeile.
	var button_h := u * BUTTON_H_UNITS
	var button := Rect2(area.x - pad - u * 28.0, pad, u * 28.0, button_h)
	var kicker := Rect2(pad, pad, button.position.x - pad * 2.0, button_h)
	var top := kicker.end.y + pad
	var bottom := area.y - pad
	var n := maxi(count, 1)
	var col_w := (area.x - pad * 2.0 - gap * float(n - 1)) / float(n)
	var name_h := u * WIDE_NAME_UNITS * 1.3 if beside else u * (NAME_UNITS + SUB_UNITS) * 1.25
	var columns: Array[Rect2] = []
	var names: Array[Rect2] = []
	var bodies: Array[Rect2] = []
	var texts: Array[Rect2] = []
	for i in n:
		var x := pad + float(i) * (col_w + gap)
		var col := Rect2(x, top, col_w, bottom - top)
		columns.append(col)
		names.append(Rect2(x + pad, top + pad * 0.5, col_w - pad * 2.0, name_h))
		if beside:
			# Der Sockel ist breiter als hoch (Ecken quer): sein Platz ist so breit wie die Ecken.
			var y0 := names[i].end.y + pad * 0.5
			var body_w := body * 2.0 / sqrt(3.0)
			var body_side := Rect2(x + pad * 1.5, y0 + maxf(0.0, (col.end.y - pad - y0 - body) * 0.5), body_w, body)
			bodies.append(body_side)
			var tx := body_side.end.x + pad * 1.5
			texts.append(Rect2(tx, y0, maxf(0.0, col.end.x - pad - tx), maxf(0.0, col.end.y - pad - y0)))
			continue
		# Der Körper hält seine volle Höhe frei; seitlich darf die Wabe über den Rand der Spalte ragen.
		var body_rect := Rect2(x + pad, names[i].end.y + pad * 0.2, col_w - pad * 2.0, body)
		bodies.append(body_rect)
		texts.append(Rect2(x + pad, body_rect.end.y + pad * 0.5, col_w - pad * 2.0, maxf(0.0, col.end.y - body_rect.end.y - pad * 1.2)))
	return {"kicker": kicker, "columns": columns, "names": names, "bodies": bodies, "texts": texts, "button": button}

func current_layout() -> Dictionary:
	return layout(size, entries.size(), body_px, side)

## Mitte des Körpers i in Display-Pixeln (dorthin stellt scene_root Wabe bzw. Kachel).
func body_center_px(i: int) -> Vector2:
	var bodies: Array = current_layout()["bodies"]
	if i < 0 or i >= bodies.size():
		return position + size * 0.5
	return position + (bodies[i] as Rect2).get_center()

## Spalte unter einem Display-Pixel oder −1.
func column_at(pixel: Vector2) -> int:
	var local := pixel - position
	var columns: Array = current_layout()["columns"]
	for i in columns.size():
		if (columns[i] as Rect2).has_point(local):
			return i
	return -1

## Hover je Bild aus scene_root (der Zeiger liegt auf dem Tisch).
func hover_at(pixel: Vector2) -> void:
	var i := column_at(pixel) if visible else -1
	if i != hovered:
		hovered = i
		_paint()

func pick(i: int) -> void:
	if i < 0 or i >= entries.size() or i == picked:
		return
	picked = i
	_paint()
	selected.emit(i)

func confirm() -> void:
	if picked >= 0:
		confirmed.emit(picked)

func confirm_enabled() -> bool:
	return picked >= 0

func text_of(i: int) -> String:
	var card := get_node_or_null("Card%d" % i)
	var t := card.find_child("Text", true, false) as Label if card != null else null
	return t.text if t != null else ""

## Kopfzeile nach der Art der Wahl, die die gewonnene Etappe gibt (Kacheln heißen Patch oder Firmware).
func kicker_text() -> String:
	if not firmware:
		return KICKER_EXPANSION % stage
	return (KICKER_PATCH if GameRun.stage_choice_kind(stage) == "patch" else KICKER_FIRMWARE) % stage

func _build() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	_cards.clear()
	var u := unit()
	var lay := current_layout()
	var kicker := _label("Kicker", kicker_text(), u * KICKER_UNITS,
		CasinoStyle.GOLD, HORIZONTAL_ALIGNMENT_LEFT)
	kicker.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_place(kicker, lay["kicker"])
	add_child(kicker)
	var fitted: Array = []
	var scale := 1.0
	for i in entries.size():
		var entry: Dictionary = entries[i]
		var card := Panel.new()
		card.name = "Card%d" % i
		card.mouse_filter = Control.MOUSE_FILTER_STOP
		_place(card, lay["columns"][i])
		card.gui_input.connect(_on_card_input.bind(i))
		add_child(card)
		_cards.append(card)
		var name_rect: Rect2 = lay["names"][i]
		var col: Rect2 = lay["columns"][i]
		var head := VBoxContainer.new()
		head.mouse_filter = Control.MOUSE_FILTER_IGNORE
		head.add_theme_constant_override("separation", 0)
		_place(head, Rect2(name_rect.position - col.position, name_rect.size))
		card.add_child(head)
		head.add_child(_label("Name", String(entry.get("title", "")), u * (WIDE_NAME_UNITS if side else NAME_UNITS),
			CasinoStyle.CREAM, HORIZONTAL_ALIGNMENT_CENTER))
		if String(entry.get("sub", "")) != "":
			head.add_child(_label("Sub", String(entry.get("sub", "")), u * SUB_UNITS, SUB, HORIZONTAL_ALIGNMENT_CENTER))
		var text_rect: Rect2 = lay["texts"][i]
		var column := VBoxContainer.new()
		column.mouse_filter = Control.MOUSE_FILTER_IGNORE
		column.add_theme_constant_override("separation", int(u * 0.6))
		_place(column, Rect2(text_rect.position - col.position, text_rect.size))
		card.add_child(column)
		var text := _label("Text", String(entry.get("text", "")), u * _text_units(), CasinoStyle.CREAM)
		text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		text.custom_minimum_size.x = text_rect.size.x
		column.add_child(text)
		EffectText.colorize(text)
		var warn := String(entry.get("warn", ""))
		var w: Label = null
		if warn != "":
			w = _label("Warn", warn, u * SUB_UNITS, WARN)
			w.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			w.custom_minimum_size.x = text_rect.size.x
			column.add_child(w)
		if side:
			column.alignment = BoxContainer.ALIGNMENT_CENTER
		scale = minf(scale, _fit_scale(text, w, text_rect.size, u))
		fitted.append([text, w])
	# EINE Schrift für alle Karten: die längste Regel bestimmt sie.
	for pair: Array in fitted:
		(pair[0] as Label).add_theme_font_size_override("font_size", int(u * _text_units() * scale))
		if pair[1] != null:
			(pair[1] as Label).add_theme_font_size_override("font_size", int(u * SUB_UNITS * scale))
	_confirm = Button.new()
	_confirm.name = "Confirm"
	_confirm.text = CONFIRM_TEXT
	_confirm.focus_mode = Control.FOCUS_NONE
	_confirm.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	HubView.style_steel_button(_confirm, CasinoStyle.GOLD, u, true)
	_confirm.add_theme_font_size_override("font_size", int(u * BUTTON_UNITS))
	_place(_confirm, lay["button"])
	_confirm.pressed.connect(confirm)
	add_child(_confirm)
	_paint()

func _on_card_input(event: InputEvent, i: int) -> void:
	var button := event as InputEventMouseButton
	if button != null and button.pressed and button.button_index == MOUSE_BUTTON_LEFT:
		if picked == i and button.double_click:
			confirm()
		else:
			pick(i)

func _paint() -> void:
	var u := unit()
	for i in _cards.size():
		var box := StyleBoxFlat.new()
		box.bg_color = CARD_BG
		var edge := EDGE
		var width := maxi(1, int(u * 0.2))
		if i == picked:
			edge = SELECT_EDGE
			width = maxi(2, int(u * 0.45))
		elif i == hovered:
			edge = HOVER_EDGE
		box.border_color = edge
		box.set_border_width_all(width)
		box.set_corner_radius_all(int(u * 1.2))
		if i == picked:
			box.shadow_color = Color(SELECT_EDGE, 0.35)
			box.shadow_size = int(u * 0.8)
		_cards[i].add_theme_stylebox_override("panel", box)
	if _confirm != null:
		_confirm.disabled = picked < 0
		_confirm.modulate.a = 1.0 if picked >= 0 else 0.45

func _text_units() -> float:
	return WIDE_TEXT_UNITS if side else TEXT_UNITS

## Schriftgröße des Texts einer Karte (Display-Pixel).
func text_px(i: int) -> int:
	var card := get_node_or_null("Card%d" % i)
	var t := card.find_child("Text", true, false) as Label if card != null else null
	return t.get_theme_font_size("font_size") if t != null else 0

## Regel und Warnung steigen gemeinsam die Schriftleiter hinab, bis beide in ihr Feld passen.
func _fit_scale(text: Label, warn: Label, area: Vector2, u: float) -> float:
	var scale := 1.0
	var floor_share := WIDE_FIT_FLOOR if side else FIT_FLOOR
	while scale > floor_share:
		var px := int(u * _text_units() * scale)
		var height := ShopController.wrapped_height(text.get_theme_font("font"), text.text, area.x, px, 0)
		if warn != null:
			var wpx := int(u * SUB_UNITS * scale)
			height += u * 0.6 + ShopController.wrapped_height(warn.get_theme_font("font"), warn.text, area.x, wpx, 0)
		if height <= area.y:
			break
		scale -= 0.06
	return scale

func _label(node_name: String, text: String, px: float, color: Color,
		align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var label := CasinoStyle.label(text, px, color, align, 2)
	label.name = node_name
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label

static func _place(node: Control, rect: Rect2) -> void:
	node.position = rect.position
	node.size = rect.size
