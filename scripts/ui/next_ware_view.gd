class_name NextWareView
extends Control
## Die NÄCHSTE ÜBERLADUNG des Topfs am Zielbalken: rechts im Balken Zeichen der Sorte und Spanne
## der Kristalle, darunter im Rahmen links fünf Punkte (gezahlte Überladungen), rechts „noch N“.
## Grundriß: so breit wie der Zielbalken, so hoch wie Balken + BAND; place() setzt ihn.

const SS := TableScreen.SUPERSAMPLE
const BAND := 9.0 * SS
const WARE_FONT := 14 * SS
const NOTE_FONT := 7 * SS
const DOT := 2.2 * SS
const DOT_PITCH := 7.0 * SS
const INK := Color(0.96, 0.97, 1.0)
const MUTED := Color(0.62, 0.66, 0.76)

var _state: Dictionary = {}
var _bar_height := 30.0 * SS

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

## bar = Rechteck des Zielbalkens (Display-Pixel des Elternteils).
func place(bar: Rect2) -> void:
	position = bar.position
	size = Vector2(bar.size.x, bar.size.y + BAND)
	_bar_height = bar.size.y
	queue_redraw()

## state: {missing_points, ware ("money"|"energy"|"coin"|"goods"), range (Vector2i), bars_paid, bars_total}.
func show_state(state: Dictionary) -> void:
	if state == _state:
		return
	_state = state.duplicate()
	queue_redraw()

static func ware_kind(ware: String) -> String:
	return PotPanelView.ware_kind(ware)

## Was rechts im Balken steht: die Spanne der Kristalle (die Sorte trägt das Zeichen).
static func ware_text(state: Dictionary) -> String:
	return PotPanelView.range_text(PotPanelView.range_of({"next_range": state.get("range", Vector2i.ZERO)}))

static func note_text(state: Dictionary) -> String:
	var missing := int(state.get("missing_points", 0))
	return "noch %s" % PotPanelView.group_digits(missing) if missing > 0 else ""

func _draw() -> void:
	if _state.is_empty():
		return
	var font := get_theme_default_font()
	var kind := ware_kind(String(_state.get("ware", "money")))
	var text := ware_text(_state)
	var text_w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, WARE_FONT).x
	var right := size.x - 6.0 * SS
	var base := _bar_height * 0.5 + WARE_FONT * 0.36
	var tint := _tint(kind)
	draw_string_outline(font, Vector2(right - text_w, base), text, HORIZONTAL_ALIGNMENT_LEFT, -1, WARE_FONT, 3 * SS, CasinoStyle.SHADOW)
	draw_string(font, Vector2(right - text_w, base), text, HORIZONTAL_ALIGNMENT_LEFT, -1, WARE_FONT, tint)
	var s := WARE_FONT * 0.8
	_icon(kind, Rect2(Vector2(right - text_w - s - 2.0 * SS, _bar_height * 0.5 - s * 0.5), Vector2(s, s)), tint)
	var total := int(_state.get("bars_total", 5))
	var paid := int(_state.get("bars_paid", 0))
	var y := _bar_height + BAND * 0.62
	for i in total:
		var c := Vector2(8.0 * SS + DOT_PITCH * float(i), y)
		if i < paid:
			draw_circle(c, DOT, INK)
		else:
			draw_arc(c, DOT, 0.0, TAU, 16, MUTED, 0.6 * SS, true)
	var note := note_text(_state)
	if note != "":
		var w := font.get_string_size(note, HORIZONTAL_ALIGNMENT_LEFT, -1, NOTE_FONT).x
		draw_string(font, Vector2(size.x - 6.0 * SS - w, y + NOTE_FONT * 0.36), note, HORIZONTAL_ALIGNMENT_LEFT, -1, NOTE_FONT, MUTED)

static func _tint(kind: String) -> Color:
	return PotPanelView.tint(kind)

## Zeichen der Sorte: ein Kristall in ihrer Farbe, Energie mit Blitz, Münze mit Zahnkranz, Ware mit Riegel.
func _icon(kind: String, r: Rect2, tint: Color) -> void:
	var c := r.get_center()
	var w := r.size.x
	match kind:
		"energy":
			draw_colored_polygon(PackedVector2Array([c + Vector2(0.15, -0.5) * w, c + Vector2(-0.3, 0.08) * w,
				c + Vector2(0.02, 0.08) * w, c + Vector2(-0.15, 0.5) * w, c + Vector2(0.3, -0.1) * w,
				c + Vector2(-0.02, -0.1) * w]), tint)
		"coin":
			var points := PackedVector2Array()
			for k in 24:
				var a := TAU * float(k) / 24.0
				points.append(c + Vector2(cos(a), sin(a)) * w * (0.5 if k % 2 == 0 else 0.4))
			draw_colored_polygon(points, tint)
			draw_circle(c, w * 0.22, Color(0.12, 0.06, 0.02))
		"goods":
			draw_rect(Rect2(r.position + r.size * Vector2(0.0, 0.3), r.size * Vector2(1.0, 0.4)), tint, false, maxf(2.0, w * 0.1))
		_:
			draw_colored_polygon(PackedVector2Array([c + Vector2(0.0, -0.48) * w, c + Vector2(0.4, -0.12) * w,
				c + Vector2(0.0, 0.48) * w, c + Vector2(-0.4, -0.12) * w]), tint)
