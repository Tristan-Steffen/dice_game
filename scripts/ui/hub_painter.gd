class_name HubPainter
extends Control
## Die Zeichenhilfen der Hub-Seite.

const RIM := Color(0.3, 0.32, 0.5)
const PAGE := Color(0.04, 0.035, 0.09)
## Die Schriftfarben des Tisch-Displays, auch für Körper und StageText.
const INK := Color(0.96, 0.97, 1.0)
const MUTED := Color(0.62, 0.66, 0.78)
const CYAN := Color("#8be9fd")
const GOLD := Color("#ffd319")
const RED := Color("#ff5555")
const GREEN := Color("#50fa7b")
## Das Gold der Boss-Lampen.
const AMBER := Color(1.0, 0.74, 0.22)

const FONT := preload("res://assets/fonts/BarlowCondensed-Bold.ttf")

func _box(rect: Rect2, fill: Color, rim: Color, width: float, radius: float) -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = rim
	box.set_border_width_all(maxi(1, roundi(width)))
	box.set_corner_radius_all(int(radius))
	draw_style_box(box, rect)

## align 0 links, 1 mittig, 2 rechts; paßt sich in room ein. Liefert die Breite.
func _text(at: Vector2, text: String, px: float, color: Color, align := 0, room := 0.0) -> float:
	if text == "":
		return 0.0
	var grade := maxi(6, int(px))
	var wide := FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, grade).x
	while room > 0.0 and wide > room and grade > 6:
		grade -= 1
		wide = FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, grade).x
	var from := at - Vector2([0.0, wide * 0.5, wide][align], 0.0)
	draw_string(FONT, from, text, HORIZONTAL_ALIGNMENT_LEFT, -1, grade, color)
	return wide
