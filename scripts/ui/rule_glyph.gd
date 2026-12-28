class_name RuleGlyph
extends RefCounted
## Das gezeichnete Bild einer Regel-Gruppe (BarRule.GROUP_…), EINE Quelle für Balken und Hub.

const TINT := Color("#ffb38a")
const BROKEN := Color("#ff5555")

## Malt in das Quadrat at + edge auf canvas (nur in dessen _draw).
static func draw(canvas: CanvasItem, group: String, at: Vector2, edge: float, color: Color) -> void:
	var line := maxf(1.0, edge * 0.11)
	match group:
		BarRule.GROUP_PIPS:
			_box(canvas, Rect2(at, Vector2.ONE * edge), color, line, edge * 0.25)
			for spot: Vector2 in [Vector2(0.3, 0.3), Vector2(0.7, 0.7), Vector2(0.5, 0.5)]:
				canvas.draw_circle(at + spot * edge, edge * 0.085, color)
		BarRule.GROUP_DICE:
			for spot: Vector2 in [Vector2(0.0, 0.52), Vector2(0.52, 0.52), Vector2(0.26, 0.02)]:
				_box(canvas, Rect2(at + spot * edge, Vector2.ONE * edge * 0.46), color, line, edge * 0.15)
		BarRule.GROUP_COMBO:
			for k in 2:
				_box(canvas, Rect2(at + Vector2(0.52 * k, 0.27) * edge, Vector2.ONE * edge * 0.46), color, line, edge * 0.15, true)
			canvas.draw_line(at + Vector2(0.0, 1.0) * edge, at + Vector2(1.0, 0.0) * edge, Color(0.02, 0.02, 0.05), edge * 0.34)
			canvas.draw_line(at + Vector2(0.03, 0.97) * edge, at + Vector2(0.97, 0.03) * edge, color, edge * 0.15)
		BarRule.GROUP_REROLL:
			var mid := at + Vector2.ONE * edge * 0.5
			canvas.draw_arc(mid, edge * 0.38, -0.3, TAU * 0.72, 24, color, edge * 0.15, true)
			var tip := mid + Vector2.from_angle(-0.3) * edge * 0.38
			canvas.draw_colored_polygon(PackedVector2Array([tip + Vector2(-0.2, -0.04) * edge,
				tip + Vector2(0.17, -0.08) * edge, tip + Vector2(0.02, 0.22) * edge]), color)
		BarRule.GROUP_BLOCK:
			_box(canvas, Rect2(at + Vector2(0.0, 0.18) * edge, Vector2(edge, edge * 0.64)), color, line, edge * 0.18)
			for k in 2:
				canvas.draw_circle(at + Vector2(0.32 + 0.36 * k, 0.5) * edge, edge * 0.11, color)

static func _box(canvas: CanvasItem, rect: Rect2, color: Color, line: float, radius: float, filled := false) -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = color if filled else Color(0, 0, 0, 0)
	box.border_color = color
	box.set_border_width_all(maxi(1, roundi(line)))
	box.set_corner_radius_all(roundi(radius))
	canvas.draw_style_box(box, rect)
