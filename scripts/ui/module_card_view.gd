class_name ModuleCardView
extends Control
## Die EINE Auskunft über ein Modul, für alle gleich: Name, Auslöser, groß die Wirkung, höchstens eine Notiz, darunter
## die Felder STUFE und REIHE. Die leuchtenden Felder ergeben zusammen die große Zahl. Hochkant stehen die Felder
## unter dem Text, im breiten Feld daneben. Reine Anzeige; show_card ist der einzige Schreiber.

const BG := Color(0.035, 0.04, 0.075, 0.95)
const INK := Color(0.82, 0.86, 0.95)
const HEAD := Color(0.62, 0.68, 0.82)
## Entwurfsmaße: Breite 100; hochkant so hoch, breit eine von zwei Teilungen.
const TALL := Vector2(100.0, 105.0)
const WIDE := Vector2(200.0, 62.0)
const FLAT := Vector2(230.0, 36.0)
const PAD := 5.0
const TITLE_EM := 10.0
const TRIGGER_EM := 7.8
const EFFECT_EM := 14.0
const NOTE_EM := 7.8
const HEAD_EM := 6.8
const CELL_EM := 9.5
const NUMBER_EM := 6.2
const CELL_H := 17.5
## Höhe eines Feldes samt seiner Überschrift.
const STRIP_H := 27.0
const SINGLE_W := 26.0
const MARKS_W := 15.0

var title_label: Label
var trigger_label: Label
var effect_label: Label
var note_label: Label
## Die Marken seines Wegs, rechts neben dem Auslöser.
var marks_label: Label
var _data := {}
var _key: Array = []
## {title, texts, heads, lit, color, from, rect} je Feld, rect im Entwurfsmaß.
var _strips: Array[Dictionary] = []

## Was die Karte zeigt: das Modul, tier Reihen über der untersten. Eine eigene note verdrängt die des Moduls (auch die des Meisterschritts), eine rote
## färbt auch den Rahmen; merged_from > 0 heißt: aus zweien dieser Stufe verschmolzen.
static func data_of(part: ComboPart, tier := 0, note := "", tone := INK, merged_from := 0) -> Dictionary:
	var own := PathText.part_note(part.id) if PathText.part_note(part.id) != "" else part.note()
	return {"part": part, "tier": tier, "note": note if note != "" else own, "tone": tone,
		"marks": PathText.own_marks(ItemPath.part(part.id)),
		"accent": CasinoStyle.GREEN if merged_from > 0 else part.tint(), "from": merged_from,
		"frame": tone if tone == CasinoStyle.RED else (CasinoStyle.GREEN if merged_from > 0 else part.tint())}

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	title_label = _label("Name", Color.WHITE)
	trigger_label = _label("Ausloeser", INK)
	effect_label = _label("Wirkung", Color.WHITE)
	note_label = _label("Notiz", INK)
	marks_label = _label("Marken", _bright(PrestigeView.PRESTIGE_COLOR))
	marks_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	resized.connect(_lay_out)

func _label(label_name: String, color: Color) -> Label:
	var label := CasinoStyle.label("", 12.0, Color.WHITE)
	label.name = label_name
	label.add_theme_color_override("font_color", color)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(label)
	EffectText.colorize(label)
	return label

## with_title = false: den Namen trägt die Umgebung (INFO-DISPLAY der Theke). Schreibt nur den Wechsel.
func show_card(data: Dictionary, with_title := true) -> void:
	visible = true
	var part: ComboPart = data["part"]
	var key := [part.id, part.level, data, with_title]
	if key == _key:
		return
	_key = key.duplicate(true)
	_data = data
	var tier := int(data["tier"])
	title_label.visible = with_title
	title_label.text = title_of(part)
	title_label.add_theme_color_override("font_color", _bright(part.rarity_color()))
	trigger_label.text = part.trigger()
	effect_label.text = part.effect_at(part.level, tier)
	effect_label.add_theme_color_override("font_color", _bright(part.tint()))
	note_label.text = String(data["note"])
	note_label.add_theme_color_override("font_color", data["tone"])
	marks_label.text = String(data["marks"])
	_lay_out()

func hide_card() -> void:
	visible = false
	_key = []

## Anders als auf dem Tisch nennt die Karte auch Stufe I.
static func title_of(part: ComboPart) -> String:
	return "%s %s" % [part.base_name, ComboPart.NUMERALS[part.level]] if part.has_levels() else part.base_name

## Die Felder eines Moduls: {title, texts, heads, lit, from, color}.
static func strips_of(data: Dictionary) -> Array[Dictionary]:
	var part: ComboPart = data["part"]
	var out: Array[Dictionary] = []
	if not ComboPart.VALUES.has(part.id):
		return out
	var table: Array = ComboPart.VALUES[part.id]
	if part.has_levels():
		out.append({"title": "STUFE", "texts": table.map(ComboPart.number), "heads": ComboPart.NUMERALS.slice(1),
			"lit": part.level - 1, "from": int(data["from"]) - 1, "color": data["accent"]})
	else:
		out.append({"title": "GRUNDWERT", "texts": [ComboPart.number(table[0])], "heads": [], "lit": 0, "from": -1,
			"color": part.tint()})
	out.append({"title": "REIHE", "texts": range(ComboRows.ROWS).map(func(t: int) -> String: return "+" + ComboPart.number(part.bonus_at(t))),
		"heads": range(1, ComboRows.ROWS + 1).map(func(n: int) -> String: return str(n)),
		"lit": int(data["tier"]), "from": -1, "color": part.tint()})
	return out

## Sind die Lexikon-Wörter Verweise? Die große Wirkung bleibt in ihrer Farbe.
func set_links(on: bool) -> void:
	for label in _link_labels():
		EffectText.set_links(label, on)

func _link_labels() -> Array[Label]:
	return [trigger_label, effect_label, note_label] as Array[Label]

func link_at(root: Control, point: Vector2) -> String:
	return EffectText.point_at(root, _link_labels(), point) if is_visible_in_tree() else ""

## Das Entwurfsmaß zu einem Rechteck: hochkant, breit oder ganz flach.
static func design_of(area: Vector2) -> Vector2:
	var aspect := area.x / maxf(area.y, 1.0)
	return TALL if aspect < 1.7 else (WIDE if aspect < 5.0 else FLAT)

func _lay_out() -> void:
	if _data.is_empty() or size.x < 10.0 or size.y < 10.0:
		return
	var design := design_of(size)
	var u := minf(size.x / design.x, size.y / design.y)
	var room := size.x / u
	var tall := design == TALL
	var text_w := room - PAD * 2.0 if tall else room * (0.5 if design == WIDE else 0.42) - PAD * 1.5
	var y := 0.0 if design == FLAT else 3.0
	if title_label.visible:
		_seat(title_label, y, TITLE_EM, text_w, u)
		y += 12.0
	_seat(marks_label, y, TRIGGER_EM, text_w, u)
	var marks_w := MARKS_W if marks_label.text != "" else 0.0
	for entry: Array in [[trigger_label, TRIGGER_EM, 9.0], [effect_label, EFFECT_EM, 15.5], [note_label, NOTE_EM, 9.0]]:
		_seat(entry[0], y, entry[1], text_w - (marks_w if entry[0] == trigger_label else 0.0), u)
		y += float(entry[2])
	_strips = strips_of(_data)
	var top := 48.5 if tall else 3.0
	var left := PAD if tall else text_w + PAD * 2.0
	var width := room - left - PAD
	for i in _strips.size():
		if design == FLAT:
			var single: bool = (_strips[i]["texts"] as Array).size() == 1
			var w := SINGLE_W + 20.0 if single else width / (_strips.size() - i)
			_strips[i]["rect"] = Rect2(left, top, w, STRIP_H)
			left += w
			width -= w
		else:
			_strips[i]["rect"] = Rect2(left, top + i * (STRIP_H + (0.5 if tall else 2.0)), width, STRIP_H)
	_unit = u
	queue_redraw()

var _unit := 1.0

func _seat(label: Label, y: float, em: float, width: float, u: float) -> void:
	label.add_theme_font_size_override("font_size", _fit(label.get_theme_font("font"), label.text, em * u, width * u))
	label.position = Vector2(PAD, y) * u
	label.size = Vector2(width, em * 1.15) * u

static func _fit(font: Font, text: String, px: float, width: float) -> int:
	var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, int(px)).x
	return maxi(8, int(px if wide <= width else px * width / wide))

static func _bright(color: Color) -> Color:
	return Color(minf(color.r, 1.0), minf(color.g, 1.0), minf(color.b, 1.0))

func _draw() -> void:
	if _data.is_empty():
		return
	if title_label.visible:
		_box(Rect2(Vector2.ZERO, size), BG, Color(_data["frame"], 0.8), 0.8)
	for strip in _strips:
		_draw_strip(strip)

func _draw_strip(strip: Dictionary) -> void:
	var u := _unit
	var rect: Rect2 = strip["rect"]
	var texts: Array = strip["texts"]
	var heads: Array = strip["heads"]
	var color: Color = _bright(strip["color"])
	_text(strip["title"], Rect2(rect.position, Vector2(rect.size.x, 8.0)), HEAD_EM, HEAD, false)
	var pitch := SINGLE_W if texts.size() == 1 else rect.size.x / texts.size()
	for i in texts.size():
		var lit := i == int(strip["lit"])
		var cell := Rect2(rect.position + Vector2(pitch * i + 0.7, 9.0), Vector2(pitch - 1.4, CELL_H))
		var edge := color if lit else Color(1.0, 1.0, 1.0, 0.45 if i == int(strip["from"]) else 0.14)
		_box(Rect2(cell.position * u, cell.size * u), Color(color, 0.24) if lit else Color(1.0, 1.0, 1.0, 0.05), edge, 0.9 if lit else 0.5)
		var ink := Color.WHITE if lit else Color(1.0, 1.0, 1.0, 0.62)
		if heads.is_empty():
			_text(texts[i], cell, CELL_EM, ink, true)
			continue
		_text(heads[i], Rect2(cell.position + Vector2(0.0, 0.8), Vector2(cell.size.x, 6.0)), NUMBER_EM, Color(ink, ink.a * 0.85), true)
		_text(texts[i], Rect2(cell.position + Vector2(0.8, 6.8), Vector2(cell.size.x - 1.6, 10.0)), CELL_EM, ink, true)

func _box(rect: Rect2, fill: Color, edge: Color, width: float) -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = edge
	box.set_border_width_all(maxi(1, roundi(width * _unit)))
	box.set_corner_radius_all(int(1.6 * _unit))
	draw_style_box(box, rect)

func _text(text: String, area: Rect2, em: float, color: Color, centered: bool) -> void:
	var font := title_label.get_theme_font("font")
	var px := _fit(font, text, em * _unit, area.size.x * _unit)
	var base := area.get_center().y * _unit + (font.get_ascent(px) - font.get_descent(px)) * 0.5
	draw_string(font, Vector2(area.position.x * _unit, base), text,
		HORIZONTAL_ALIGNMENT_CENTER if centered else HORIZONTAL_ALIGNMENT_LEFT, area.size.x * _unit + 1.0 if centered else -1.0, px, color)
