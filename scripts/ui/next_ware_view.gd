class_name NextWareView
extends Control
## Das Band unter dem Zielbalken: links die gezahlten Überladungen als Punkte, rechts „noch N“.
## Wie viele Gems eine Hand bringt, steht hier nicht.
## Grundriß: so breit wie der Zielbalken, so hoch wie Balken + BAND; place() setzt ihn.

const SS := TableScreen.SUPERSAMPLE
const BAND := 9.0 * SS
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

## state: {missing_points, bars_paid}.
func show_state(state: Dictionary) -> void:
	if state == _state:
		return
	_state = state.duplicate()
	queue_redraw()

static func note_text(state: Dictionary) -> String:
	var missing := float(state.get("missing_points", 0.0))
	if missing <= 0.0:
		return ""
	if missing >= ScoreBreakdown.POINTS_SCIENTIFIC_FROM:
		return "noch %s" % ScoreBreakdown.format_points(missing)
	return "noch %s" % PotReadoutView.group_digits(int(ceilf(missing)))

func _draw() -> void:
	if _state.is_empty():
		return
	var font := get_theme_default_font()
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
