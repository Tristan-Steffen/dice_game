class_name DealIconView
extends Control
## Das Zeichen einer Deal-Klausel, gezeichnet nach ihrem Thema (DealClause.TAG_*).

var tag := ""
var tint := Color.WHITE

func _init(clause_tag := "", color := Color.WHITE) -> void:
	tag = clause_tag
	tint = color
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _side() -> float:
	return minf(size.x, size.y)

func _p(x: float, y: float) -> Vector2:
	var s := _side()
	return (size - Vector2.ONE * s) * 0.5 + Vector2(x, y) * s

func _line(points: Array) -> void:
	var path := PackedVector2Array()
	for point: Vector2 in points:
		path.append(_p(point.x, point.y))
	draw_polyline(path, tint, _width(), true)

func _width() -> float:
	return maxf(1.5, _side() * 0.08)

func _ring(x: float, y: float, r: float, from := 0.0, to := TAU) -> void:
	draw_arc(_p(x, y), r * _side(), from, to, 32, tint, _width(), true)

func _dot(x: float, y: float, r: float) -> void:
	draw_circle(_p(x, y), r * _side(), tint)

func _box(x: float, y: float, w: float, h: float, filled := false) -> void:
	var rect := Rect2(_p(x, y), Vector2(w, h) * _side())
	if filled:
		draw_rect(rect, tint)
	else:
		draw_rect(rect, tint, false, _width())

func _draw() -> void:
	match tag:
		DealClause.TAG_PAYOUT, DealClause.TAG_MONEY:
			_ring(0.5, 0.5, 0.38)
			_line([Vector2(0.61, 0.34), Vector2(0.41, 0.34), Vector2(0.41, 0.5), Vector2(0.59, 0.5),
				Vector2(0.59, 0.66), Vector2(0.39, 0.66)])
		DealClause.TAG_QUOTA:
			_ring(0.5, 0.5, 0.36)
			_ring(0.5, 0.5, 0.2)
			_dot(0.5, 0.5, 0.07)
		DealClause.TAG_SIDEBET:
			_ring(0.5, 0.5, 0.36)
			_ring(0.5, 0.5, 0.14)
			for i in 4:
				var dir := Vector2.from_angle(PI * 0.25 + PI * 0.5 * i)
				_line([Vector2(0.5, 0.5) + dir * 0.22, Vector2(0.5, 0.5) + dir * 0.36])
		DealClause.TAG_OVERCHARGE:
			_line([Vector2(0.24, 0.5), Vector2(0.5, 0.24), Vector2(0.76, 0.5)])
			_line([Vector2(0.24, 0.78), Vector2(0.5, 0.52), Vector2(0.76, 0.78)])
		DealClause.TAG_LEFTOVER:
			_box(0.2, 0.2, 0.6, 0.6)
			for at: float in [0.35, 0.5, 0.65]:
				_dot(at, at, 0.06)
		DealClause.TAG_SHOP:
			_box(0.2, 0.4, 0.6, 0.42)
			_ring(0.5, 0.4, 0.16, PI, TAU)
		DealClause.TAG_ENERGY:
			var bolt := PackedVector2Array()
			for point: Vector2 in [Vector2(0.58, 0.1), Vector2(0.24, 0.56), Vector2(0.47, 0.56),
					Vector2(0.4, 0.9), Vector2(0.76, 0.42), Vector2(0.53, 0.42)]:
				bolt.append(_p(point.x, point.y))
			draw_colored_polygon(bolt, tint)
		DealClause.TAG_THROTTLE:
			_ring(0.5, 0.64, 0.36, PI, TAU)
			_line([Vector2(0.5, 0.64), Vector2(0.7, 0.38)])
			_line([Vector2(0.14, 0.64), Vector2(0.86, 0.64)])
		DealClause.TAG_LUCK:
			for at: Vector2 in [Vector2(0.36, 0.34), Vector2(0.64, 0.34), Vector2(0.36, 0.6),
					Vector2(0.64, 0.6)]:
				_dot(at.x, at.y, 0.15)
			_line([Vector2(0.5, 0.5), Vector2(0.6, 0.9)])
		DealClause.TAG_WORKSHOP:
			_box(0.3, 0.14, 0.4, 0.24, true)
			_line([Vector2(0.5, 0.38), Vector2(0.5, 0.6)])
			_box(0.22, 0.6, 0.56, 0.1, true)
			_line([Vector2(0.14, 0.86), Vector2(0.86, 0.86)])
		DealClause.TAG_CHARM:
			_box(0.18, 0.18, 0.64, 0.64)
			_box(0.34, 0.18, 0.3, 0.2, true)
			_box(0.3, 0.54, 0.4, 0.28)
		DealClause.TAG_MODULE:
			_box(0.3, 0.3, 0.4, 0.4)
			for at: float in [0.38, 0.5, 0.62]:
				_line([Vector2(at, 0.14), Vector2(at, 0.3)])
				_line([Vector2(at, 0.7), Vector2(at, 0.86)])
				_line([Vector2(0.14, at), Vector2(0.3, at)])
				_line([Vector2(0.7, at), Vector2(0.86, at)])
		_:
			_box(0.26, 0.14, 0.48, 0.72)
			for at: float in [0.34, 0.5, 0.66]:
				_line([Vector2(0.36, at), Vector2(0.64, at)])
