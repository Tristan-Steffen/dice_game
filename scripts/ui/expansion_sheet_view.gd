class_name ExpansionSheetView
extends Control
## Das DATENBLATT einer Expansion auf dem Grubenboden, unter der Würfelreihe: links Name, Plätze, Regel und
## der lebende Zustand, rechts die fünf Steckplätze in Platzfolge. Steht nur, solange der Zeiger über dem
## Feld liegt; malt und meldet, die Daten (RigTable.sheet) und das Rechteck reicht scene_root.

const LEFT_SHARE := 0.48
const LEFT_SHARE_MAX := 0.6
const LEFT_SHARE_STEP := 0.03
const BG := Color(0.03, 0.035, 0.065, 0.97)
const EDGE := Color(0.55, 0.6, 0.72, 0.45)
const LINE := Color(0.62, 0.68, 0.82, 0.7)
const SUB := Color(0.66, 0.7, 0.8)
const MUTED := Color(0.42, 0.45, 0.52)
const LIVE_BG := Color(0.08, 0.09, 0.15, 0.95)
const FOCUS := CasinoStyle.GOLD
## Anteile der Blatthöhe; aus der Grubenkamera ist das Blatt etwa 260 px hoch (die Würfel liegen oben).
const PAD_SHARE := 0.035
const HEAD_SHARE := 0.08
const TITLE_SHARE := 0.15
const SUB_SHARE := 0.078
const RULE_SHARE := 0.096
const LIVE_SHARE := 0.078
const LIVE_JOIN := "  ·  "
## Höchstes Höhen-Gewicht einer Zeile, deren Wirkung auf der kleinsten Stufe nicht in die gleiche Höhe paßt.
const LONG_ROW_WEIGHT := 2.2
const SHORT_ROW_WEIGHT := 0.7
## Eine Platz-Zeile trägt Name und Wirkung in höchstens zwei Zeilen: Schrift als Anteil der Zeilenhöhe.
const ROW_FONT_SHARE := 0.46
## Kleinste Stufe der Schriftleiter (Anteil der Grundgröße).
const FIT_FLOOR := 0.75
const FIT_STEP := 0.05
## Die farbige Überlagerung (RichTextLabel) setzt die Zeilen etwas weiter als das Maß-Label.
const WRAP_SAFETY := 1.12
## Die Regel darf tiefer steigen: sie muß ganz stehen, der Zustand darunter läßt ihr wenig Höhe.
const RULE_FLOOR := 0.62

var data: Dictionary = {}
var _key := ""
var _rule: Label
var _rows: Array[Label] = []
## Textzeilen des lebenden Zustands samt Umbruch (eine lange Ansage darf zwei Zeilen nehmen).
var _live_rows := 0
var _row_weights: Array = []
## Grundschrift der Platz-Zeilen, gleich für alle: eine höhere Zeile faßt mehr Zeilen, nicht größere Schrift.
var _row_px := 0.0
## Höhe einer gleich geteilten Zeile: Maß für Sechseck und Schrift, auch in höheren Zeilen.
var _row_unit := 0.0
var _left_share := LEFT_SHARE

func _init() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE

## Das Rechteck auf dem Grubenboden (Display-Pixel): ab der Unterkante der Würfelreihe bis zum gedeckten Rand.
static func floor_rect(pit: Rect2, dice_low_y: float, inset: float, cover: float) -> Rect2:
	var top := clampf(dice_low_y, pit.position.y + inset, pit.end.y)
	var bottom := maxf(top, pit.end.y - cover)
	return Rect2(pit.position.x + inset, top, pit.size.x - inset * 2.0, bottom - top)

## Reine Lage in fenster-lokalen Pixeln: {head, line_y, left, live, right, rows: Array[Rect2] je Platz}.
## weights: Höhe je Platz-Zeile relativ (leer = gleich); eine lange Wirkung bekommt mehr.
static func layout(area: Vector2, headline := false, live_lines := 0, weights: Array = [],
		left_share := LEFT_SHARE) -> Dictionary:
	var pad := area.y * PAD_SHARE
	var top := pad * 0.5
	var head := Rect2()
	if headline:
		head = Rect2(pad, pad * 0.5, area.x - pad * 2.0, area.y * HEAD_SHARE)
		top = head.end.y + pad * 0.5
	var left_w := area.x * left_share
	var left := Rect2(pad, top + pad * 0.5, left_w - pad * 1.5, area.y - top - pad * 1.5)
	var live_h := 0.0
	if live_lines > 0:
		live_h = area.y * LIVE_SHARE * 1.35 * float(live_lines) + pad * 0.6
	var live := Rect2(left.position.x, left.end.y - live_h, left.size.x, live_h)
	var right := Rect2(left_w + pad * 0.5, top + pad * 0.5, area.x - left_w - pad * 1.5, area.y - top - pad * 1.5)
	var total := 0.0
	for i in ExpansionBody.SLOTS:
		total += float(weights[i]) if i < weights.size() else 1.0
	var rows: Array[Rect2] = []
	var y := right.position.y
	for i in ExpansionBody.SLOTS:
		var rh := right.size.y * (float(weights[i]) if i < weights.size() else 1.0) / total
		rows.append(Rect2(right.position.x, y, right.size.x, rh))
		y += rh
	return {"head": head, "line_y": top, "left": left, "live": live, "right": right, "rows": rows}

func current_layout() -> Dictionary:
	return layout(size, String(data.get("headline", "")) != "", _live_rows, _row_weights, _left_share)

## Feld der Regel: zwischen der Namenszeile und dem Zustand.
func _rule_rect(lay: Dictionary) -> Rect2:
	var h := size.y
	var left: Rect2 = lay["left"]
	var live: Rect2 = lay["live"]
	var top := left.position.y + h * TITLE_SHARE * 1.3 + h * PAD_SHARE * 0.4
	var bottom := (live.position.y - h * PAD_SHARE * 0.4) if live.size.y > 0.0 else left.end.y
	return Rect2(left.position.x, top, left.size.x, maxf(0.0, bottom - top))

## Textbreite im Rahmen des Zustands (dieselbe für Maß und Bau).
func _live_width() -> float:
	var pad := size.y * PAD_SHARE
	return size.x * _left_share - pad * 1.5 - pad * 0.3 * 4.0

## Der Zustand fließt als EIN Absatz (Einträge mit „·“ getrennt), höchstens drei Zeilen.
func _live_lines(text: String) -> int:
	return clampi(WorkshopView.text_block_lines(get_theme_font("font", "Label"), text, _live_width(),
		int(size.y * LIVE_SHARE)), 1, 3)

func _live_plain() -> String:
	var parts: Array[String] = []
	for entry: Dictionary in data.get("live", []):
		parts.append(String(entry.get("text", "")))
	return LIVE_JOIN.join(parts)

## Mitte und Umkreis des Sechsecks einer Zeile, auf Höhe ihrer ersten Textzeile.
## unit: Höhe einer gleich geteilten Zeile; das Sechseck steht auf Höhe der ersten Textzeile.
static func row_hex(rect: Rect2, unit := 0.0) -> Dictionary:
	var u := unit if unit > 0.0 else rect.size.y
	var r := u * 0.2
	return {"center": Vector2(rect.position.x + r * 1.1, rect.position.y + u * 0.27), "radius": r}

## Der EINE Schreiber: baut nur bei neuem Inhalt oder neuer Größe; leer = fort.
func show_sheet(p_data: Dictionary) -> void:
	if p_data.is_empty():
		hide_sheet()
		return
	var key := var_to_str(p_data) + str(size)
	visible = true
	if key == _key:
		return
	_key = key
	data = p_data.duplicate(true)
	_row_weights = []
	_row_px = 0.0
	# Die Regel muß ganz stehen: reicht die linke Spalte nicht, wird sie breiter.
	_left_share = LEFT_SHARE
	while true:
		_live_rows = 0
		if not (data.get("live", []) as Array).is_empty():
			_live_rows = _live_lines(_live_plain())
		var box := _rule_rect(current_layout())
		var need := ShopController.wrapped_height(get_theme_font("font", "Label"), String(data.get("rule", "")), box.size.x,
			int(size.y * RULE_SHARE * RULE_FLOOR), 0)
		if need * WRAP_SAFETY <= box.size.y or _left_share >= LEFT_SHARE_MAX:
			break
		_left_share += LEFT_SHARE_STEP
	var even: Rect2 = layout(size, String(data.get("headline", "")) != "", _live_rows, [], _left_share)["rows"][0]
	_row_unit = even.size.y
	var text_w := even.end.x - _row_text_x(even, _row_unit)
	var column := even.size.y * ExpansionBody.SLOTS
	var font := get_theme_font("font", "Label")
	# EINE Schrift für alle Zeilen: sie steigt, bis die gebrauchten Höhen zusammen in die Spalte passen.
	var scale := 1.0
	while true:
		var px := int(_row_unit * ROW_FONT_SHARE * scale)
		_row_weights = []
		var sum := 0.0
		for row: Dictionary in data.get("rows", []):
			var need := ShopController.wrapped_height(font, _row_plain(row), text_w, px, 0) * WRAP_SAFETY
			need = clampf(need, _row_unit * SHORT_ROW_WEIGHT, _row_unit * LONG_ROW_WEIGHT)
			_row_weights.append(need / _row_unit)
			sum += need
		_row_px = px
		if sum <= column or scale <= FIT_FLOOR:
			break
		scale -= FIT_STEP
	_build()

func hide_sheet() -> void:
	visible = false

func shown() -> bool:
	return visible

## Solange das Blatt steht, schweigen Knöpfe, Regel, Hand und Lockruf der Grube.
func hides_pit_captions() -> bool:
	return visible

func focus() -> int:
	return int(data.get("focus", -1))

## Rechteck einer Zeile bzw. der linken Spalte (−1) in Display-Pixeln.
func focus_rect_px(slot: int) -> Rect2:
	var lay := current_layout()
	var r: Rect2 = lay["left"] if slot < 0 else lay["rows"][clampi(slot, 0, ExpansionBody.SLOTS - 1)]
	return Rect2(position + r.position, r.size)

## Klartext einer Platz-Zeile (Name, Zahl, Wirkung).
func row_text(i: int) -> String:
	return _rows[i].text if i >= 0 and i < _rows.size() else ""

func row_label(i: int) -> Label:
	return _rows[i] if i >= 0 and i < _rows.size() else null

func rule_label() -> Label:
	return _rule

func _build() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	_rows.clear()
	var lay := current_layout()
	var h := size.y
	var headline := String(data.get("headline", ""))
	if headline != "":
		var hint := String(data.get("hint", ""))
		var head := _label("Headline", headline + ("  ·  " + hint if hint != "" else ""), h * HEAD_SHARE * 0.7, FOCUS,
			HORIZONTAL_ALIGNMENT_CENTER)
		head.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_place(head, lay["head"])
		_fit_line(head, (lay["head"] as Rect2).size.x, h * HEAD_SHARE * 0.7)
	var left: Rect2 = lay["left"]
	# Name und Plätze teilen sich EINE Zeile: die Höhe gehört der Regel.
	var title_h := h * TITLE_SHARE * 1.3
	var sub := _label("Sub", String(data.get("sub", "")), h * SUB_SHARE, SUB, HORIZONTAL_ALIGNMENT_RIGHT)
	sub.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	var sub_w := minf(left.size.x * 0.55, sub.get_theme_font("font").get_string_size(sub.text, HORIZONTAL_ALIGNMENT_LEFT,
		-1, int(h * SUB_SHARE)).x + 2.0)
	_place(sub, Rect2(left.end.x - sub_w, left.position.y, sub_w, title_h * 0.92))
	_fit_line(sub, sub_w, h * SUB_SHARE)
	var title := _label("Title", String(data.get("title", "")), h * TITLE_SHARE, CasinoStyle.CREAM)
	var title_w := left.size.x - sub_w - h * PAD_SHARE
	_place(title, Rect2(left.position, Vector2(title_w, title_h)))
	_fit_line(title, title_w, h * TITLE_SHARE)
	var live: Rect2 = lay["live"]
	var rule_rect := _rule_rect(lay)
	_rule = _label("Rule", String(data.get("rule", "")), h * RULE_SHARE, CasinoStyle.CREAM)
	_rule.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_place(_rule, rule_rect)
	_fit(_rule, rule_rect.size, h * RULE_SHARE, RULE_FLOOR)
	EffectText.colorize(_rule)
	var lines: Array = data.get("live", [])
	if not lines.is_empty() and live.size.y > 0.0:
		var pad := h * PAD_SHARE * 0.3
		var box := Rect2(live.position + Vector2(pad * 2.0, pad), Vector2(_live_width(), live.size.y - pad * 2.0))
		var plain := _live_plain()
		var l := _label("Live", plain, h * LIVE_SHARE, Color.WHITE)
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_place(l, box)
		_fit(l, box.size, h * LIVE_SHARE)
		var parts: Array[String] = []
		for entry: Dictionary in lines:
			var tint: Color = entry.get("color", CasinoStyle.CREAM)
			parts.append("[color=#%s]%s[/color]" % [tint.to_html(false), String(entry.get("text", "")).replace("[", "[lb]")])
		var join := "[color=#%s]%s[/color]" % [MUTED.to_html(false), LIVE_JOIN]
		_overlay(l, join.join(parts), CasinoStyle.CREAM)
	var rows: Array = data.get("rows", [])
	for i in rows.size():
		_build_row(i, rows[i], lay["rows"][i])
	if bool(data.get("empty", false)):
		var note := _label("Closed", "Fünf Plätze für Patches,\nsobald die Expansion steckt.", h * RULE_SHARE, MUTED,
			HORIZONTAL_ALIGNMENT_CENTER)
		note.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_place(note, lay["right"])
	queue_redraw()

## Name (in der Farbe seiner Seltenheit, gestapelt mit ×n, Firmware benannt) und Wirkung fließen in EINEM
## Absatz: das Label ist Maß und Klartext, die Überlagerung trägt die Farben.
func _build_row(i: int, row: Dictionary, rect: Rect2) -> void:
	var x := _row_text_x(rect, _row_unit)
	var area := Rect2(x, rect.position.y, rect.end.x - x, rect.size.y)
	var empty := bool(row.get("empty", false))
	var color: Color = MUTED if empty else row.get("color", CasinoStyle.CREAM)
	var head := _row_head(row)
	var effect := String(row.get("effect", ""))
	var plain := _row_plain(row)
	var px := _row_px if _row_px > 0.0 else rect.size.y * ROW_FONT_SHARE
	var label := _label("Row%d" % i, plain, px, Color.WHITE)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_place(label, area)
	_fit(label, area.size, px)
	_overlay(label, "[color=#%s]%s[/color]%s" % [color.to_html(false), head.replace("[", "[lb]"),
		("   " + EffectText.bbcode(effect)) if effect != "" else ""], CasinoStyle.CARD_TEXT)
	_rows.append(label)

## Linke Kante des Zeilentexts rechts vom Sechseck.
static func _row_text_x(rect: Rect2, unit := 0.0) -> float:
	var hx := row_hex(rect, unit)
	return (hx["center"] as Vector2).x + float(hx["radius"]) * 1.6

static func _row_head(row: Dictionary) -> String:
	var head := String(row.get("name", ""))
	if int(row.get("count", 0)) > 1:
		head += " ×%d" % int(row.get("count", 0))
	if bool(row.get("firmware", false)):
		head += " · " + String(row.get("tag", ""))
	return head

static func _row_plain(row: Dictionary) -> String:
	var effect := String(row.get("effect", ""))
	return _row_head(row) + ("   " + effect if effect != "" else "")

## Die bunte Überlagerung über einem unsichtbaren Maß-Label (gleiche Schrift, gleicher Umbruch).
func _overlay(label: Label, bbcode: String, ink: Color) -> void:
	label.self_modulate.a = 0.0
	var rich := RichTextLabel.new()
	rich.name = "Colored"
	rich.bbcode_enabled = true
	rich.scroll_active = false
	rich.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rich.autowrap_mode = label.autowrap_mode
	rich.vertical_alignment = label.vertical_alignment
	rich.add_theme_font_override("normal_font", label.get_theme_font("font"))
	rich.add_theme_font_size_override("normal_font_size", label.get_theme_font_size("font_size"))
	rich.add_theme_color_override("default_color", ink)
	rich.add_theme_color_override("font_outline_color", CasinoStyle.SHADOW)
	rich.add_theme_constant_override("outline_size", 2)
	rich.text = bbcode
	label.add_child(rich)
	rich.position = Vector2.ZERO
	rich.size = label.size

func _draw() -> void:
	if data.is_empty():
		return
	var h := size.y
	var radius := h * 0.035
	var box := StyleBoxFlat.new()
	box.bg_color = BG
	box.border_color = EDGE
	box.set_border_width_all(maxi(1, int(h * 0.005)))
	box.set_corner_radius_all(int(radius))
	draw_style_box(box, Rect2(Vector2.ZERO, size))
	var lay := current_layout()
	var pad := h * PAD_SHARE
	# Die dünne Linie trennt das Blatt von der Würfelreihe darüber.
	draw_line(Vector2(pad, 0.0), Vector2(size.x - pad, 0.0), LINE, maxf(1.0, h * 0.006))
	if String(data.get("headline", "")) != "":
		var y := float(lay["line_y"])
		draw_line(Vector2(pad, y), Vector2(size.x - pad, y), Color(FOCUS, 0.5), maxf(1.0, h * 0.004))
	var right: Rect2 = lay["right"]
	draw_line(Vector2(right.position.x - pad * 0.5, right.position.y), Vector2(right.position.x - pad * 0.5, right.end.y),
		Color(EDGE, 0.35), maxf(1.0, h * 0.004))
	var live: Rect2 = lay["live"]
	if live.size.y > 0.0:
		var frame := StyleBoxFlat.new()
		frame.bg_color = LIVE_BG
		frame.border_color = Color(SUB, 0.45)
		frame.set_border_width_all(maxi(1, int(h * 0.004)))
		frame.set_corner_radius_all(int(radius * 0.6))
		draw_style_box(frame, live)
	var rows: Array = data.get("rows", [])
	for i in rows.size():
		var row: Dictionary = rows[i]
		var hx := row_hex(lay["rows"][i], _row_unit)
		var color: Color = MUTED if bool(row.get("empty", false)) else row.get("color", CasinoStyle.CREAM)
		_hex(hx["center"], hx["radius"], color, not bool(row.get("empty", false)))
	var f := focus()
	if not bool(data.get("empty", false)) and f >= -1 and f < rows.size():
		var fr: Rect2 = (lay["left"] as Rect2).grow(pad * 0.3) if f < 0 else lay["rows"][f]
		var sel := StyleBoxFlat.new()
		sel.bg_color = Color(FOCUS, 0.07)
		sel.border_color = FOCUS
		sel.set_border_width_all(maxi(2, int(h * 0.008)))
		sel.set_corner_radius_all(int(radius * 0.6))
		draw_style_box(sel, fr)

## Sechseck mit Spitzen links und rechts, wie die Kachel auf dem Tisch.
func _hex(c: Vector2, r: float, color: Color, filled: bool) -> void:
	var pts := PackedVector2Array()
	for k in 7:
		var a := deg_to_rad(60.0 * k)
		pts.append(c + Vector2(cos(a), sin(a)) * r)
	if filled:
		draw_colored_polygon(pts.slice(0, 6), Color(color, 0.22))
	draw_polyline(pts, color, maxf(1.0, r * 0.16), true)

## Mehrzeiliger Text steigt die Leiter hinab, bis er ins Feld paßt.
func _fit(label: Label, area: Vector2, base: float, floor_share := FIT_FLOOR) -> void:
	# Ohne feste Breite bricht ein freistehendes Label nicht um.
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.x = area.x
	label.size = area
	var scale := 1.0
	while scale > floor_share:
		if ShopController.wrapped_height(label.get_theme_font("font"), label.text, area.x, int(base * scale), 0) * WRAP_SAFETY <= area.y:
			break
		scale -= FIT_STEP
	label.add_theme_font_size_override("font_size", maxi(8, int(base * maxf(scale, floor_share))))

## Eine Zeile schrumpft, bis sie in ihre Breite paßt; was dann noch übersteht, endet mit Auslassung.
func _fit_line(label: Label, width: float, base: float) -> void:
	var scale := 1.0
	var font := label.get_theme_font("font")
	while scale > FIT_FLOOR and font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, int(base * scale)).x > width:
		scale -= FIT_STEP
	label.add_theme_font_size_override("font_size", maxi(8, int(base * maxf(scale, FIT_FLOOR))))
	label.clip_text = true
	label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	label.size.x = width

func _label(node_name: String, text: String, px: float, color: Color, align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var label := CasinoStyle.label(text, px, color, align, 2)
	label.name = node_name
	# Sonst wäre die Mindestbreite die ganze Textzeile und das Rechteck wüchse mit.
	label.clip_text = true
	add_child(label)
	return label

static func _place(node: Control, rect: Rect2) -> void:
	node.position = rect.position
	node.size = rect.size
