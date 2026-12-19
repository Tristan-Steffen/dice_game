class_name NextWareView
extends Control
## Die NÄCHSTE ÜBERLADUNG des Topfs am Zielbalken: rechts im Balken das gemischte Kristall-Zeichen und
## die Spanne der Kristalle, darunter links die gezahlten Überladungen als Punkte, rechts „noch N“.
## Grundriß: so breit wie der Zielbalken, so hoch wie Balken + BAND; place() setzt ihn.

const SS := TableScreen.SUPERSAMPLE
const BAND := 9.0 * SS
const WARE_FONT := 14 * SS
const NOTE_FONT := 7 * SS
const DOT := 2.2 * SS
const DOT_PITCH := 7.0 * SS
const MAX_DOTS := 6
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

## state: {missing_points, range (Vector2i), bars_paid}.
func show_state(state: Dictionary) -> void:
	if state == _state:
		return
	_state = state.duplicate()
	queue_redraw()

## Was rechts im Balken steht: die Spanne der Kristalle; die Sorten mischen sich, das Zeichen ist gemischt.
static func ware_text(state: Dictionary) -> String:
	return PotReadoutView.range_text(PotReadoutView.range_of({"next_range": state.get("range", Vector2i.ZERO)}))

static func note_text(state: Dictionary) -> String:
	var missing := int(state.get("missing_points", 0))
	return "noch %s" % PotReadoutView.group_digits(missing) if missing > 0 else ""

func _draw() -> void:
	if _state.is_empty():
		return
	var font := get_theme_default_font()
	var text := ware_text(_state)
	var text_w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, WARE_FONT).x
	var right := size.x - 6.0 * SS
	var base := _bar_height * 0.5 + WARE_FONT * 0.36
	var tint := PotReadoutView.FACTOR_TEXT
	draw_string_outline(font, Vector2(right - text_w, base), text, HORIZONTAL_ALIGNMENT_LEFT, -1, WARE_FONT, 3 * SS, CasinoStyle.SHADOW)
	draw_string(font, Vector2(right - text_w, base), text, HORIZONTAL_ALIGNMENT_LEFT, -1, WARE_FONT, tint)
	var s := WARE_FONT * 0.8
	PotReadoutView.draw_icon(self, PotReadoutView.KIND_MIXED,
		Rect2(Vector2(right - text_w - s - 2.0 * SS, _bar_height * 0.5 - s * 0.5), Vector2(s, s)), tint)
	var paid := int(_state.get("bars_paid", 0))
	var y := _bar_height + BAND * 0.62
	# Gezahlte Balken als Punkte, der nächste als Ring; über MAX_DOTS als Zahl.
	if paid > MAX_DOTS:
		draw_circle(Vector2(8.0 * SS, y), DOT, INK)
		draw_string(font, Vector2(8.0 * SS + DOT_PITCH * 0.7, y + NOTE_FONT * 0.36), "×%d" % paid,
			HORIZONTAL_ALIGNMENT_LEFT, -1, NOTE_FONT, INK)
	else:
		for i in paid + 1:
			var c := Vector2(8.0 * SS + DOT_PITCH * float(i), y)
			if i < paid:
				draw_circle(c, DOT, INK)
			else:
				draw_arc(c, DOT, 0.0, TAU, 16, MUTED, 0.6 * SS, true)
	var note := note_text(_state)
	if note != "":
		var w := font.get_string_size(note, HORIZONTAL_ALIGNMENT_LEFT, -1, NOTE_FONT).x
		draw_string(font, Vector2(size.x - 6.0 * SS - w, y + NOTE_FONT * 0.36), note, HORIZONTAL_ALIGNMENT_LEFT, -1, NOTE_FONT, MUTED)
