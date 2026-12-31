class_name HubPainter
extends Control
## Die Zeichenhilfen der Hub-Seite. fade blendet alles, was durch sie gemalt wird.

const RIM := Color(0.3, 0.32, 0.5)
const PAGE := Color(0.04, 0.035, 0.09)

var fade := 1.0

func _tint(color: Color) -> Color:
	return Color(color, color.a * fade)

func _box(rect: Rect2, fill: Color, rim: Color, width: float, radius: float) -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = _tint(fill)
	box.border_color = _tint(rim)
	box.set_border_width_all(maxi(1, roundi(width)))
	box.set_corner_radius_all(int(radius))
	draw_style_box(box, rect)

## align 0 links, 1 mittig, 2 rechts; paßt sich in room ein. halo > 0 legt einen dunklen Saum darunter. Liefert die Breite.
func _text(at: Vector2, text: String, px: float, color: Color, align := 0, room := 0.0, halo := 0.0) -> float:
	if text == "" or fade <= 0.0:
		return 0.0
	var font := get_theme_default_font()
	var grade := maxi(6, int(px))
	var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, grade).x
	while room > 0.0 and wide > room and grade > 6:
		grade -= 1
		wide = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, grade).x
	var from := at - Vector2([0.0, wide * 0.5, wide][align], 0.0)
	if halo > 0.0:
		draw_string_outline(font, from, text, HORIZONTAL_ALIGNMENT_LEFT, -1, grade, int(halo), _tint(PAGE))
	draw_string(font, from, text, HORIZONTAL_ALIGNMENT_LEFT, -1, grade, _tint(color))
	return wide

func _cross(at: Vector2, arm: float, width: float) -> void:
	draw_line(at - Vector2(arm, arm), at + Vector2(arm, arm), _tint(StageBarsView.RED), width, true)
	draw_line(at + Vector2(-arm, arm), at + Vector2(arm, -arm), _tint(StageBarsView.RED), width, true)

## Eine geschlossene Linie aus Strichen.
func _dashed(points: PackedVector2Array, color: Color, width: float, dash: float) -> void:
	var on := true
	var left := dash
	for i in points.size():
		var from := points[i]
		var to := points[(i + 1) % points.size()]
		while from.distance_to(to) > left:
			var stop := from.move_toward(to, left)
			if on:
				draw_line(from, stop, _tint(color), width, true)
			from = stop
			on = not on
			left = dash if on else dash * 0.7
		if on:
			draw_line(from, to, _tint(color), width, true)
		left -= from.distance_to(to)
