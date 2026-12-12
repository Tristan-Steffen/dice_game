class_name CircuitIconView
extends Control
## Das Zeichen einer SCHALTUNG, gezeichnet nach Circuit.glyph, getönt nach ihrer Wertungsart.
## Die EINE Quelle für Leiterbahn, Schaltfeld und Hub.

var glyph := ""
var tint := Color.WHITE

func _init(circuit_glyph := "", color := Color.WHITE) -> void:
	glyph = circuit_glyph
	tint = color
	mouse_filter = Control.MOUSE_FILTER_IGNORE

## Farbe einer Schaltung nach Circuit.kind (die Farben der Wertungsarten, neutral hell).
static func kind_color(kind: String) -> Color:
	match kind:
		Circuit.KIND_MONEY, Circuit.KIND_ENERGY, Circuit.KIND_MULT, Circuit.KIND_BASE:
			return FaceCardView.kind_color(kind)
	return CasinoStyle.DEAL_TEXT

## Ein Zeichen für eine Schaltungs-Ansicht ({glyph, kind}); leer = gedämpfter Platzhalter.
static func for_view(view: Dictionary) -> CircuitIconView:
	if view.is_empty():
		return CircuitIconView.new("", CasinoStyle.DEAL_MUTED)
	return CircuitIconView.new(String(view.get("glyph", "")), kind_color(String(view.get("kind", ""))))

func _side() -> float:
	return minf(size.x, size.y)

func _p(x: float, y: float) -> Vector2:
	var s := _side()
	return (size - Vector2.ONE * s) * 0.5 + Vector2(x, y) * s

func _width() -> float:
	return maxf(1.5, _side() * 0.08)

func _line(points: Array) -> void:
	var path := PackedVector2Array()
	for point: Vector2 in points:
		path.append(_p(point.x, point.y))
	draw_polyline(path, tint, _width(), true)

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

func _fill(points: Array) -> void:
	var poly := PackedVector2Array()
	for point: Vector2 in points:
		poly.append(_p(point.x, point.y))
	draw_colored_polygon(poly, tint)

func _bolt(dx := 0.0, k := 1.0) -> void:
	var pts: Array = []
	for point: Vector2 in [Vector2(0.58, 0.1), Vector2(0.24, 0.56), Vector2(0.47, 0.56),
			Vector2(0.4, 0.9), Vector2(0.76, 0.42), Vector2(0.53, 0.42)]:
		pts.append(Vector2(0.5, 0.5) + (point - Vector2(0.5, 0.5)) * k + Vector2(dx, 0.0))
	_fill(pts)

func _draw() -> void:
	match glyph:
		"press":
			_box(0.3, 0.12, 0.4, 0.2, true)
			_line([Vector2(0.5, 0.32), Vector2(0.5, 0.52)])
			_box(0.2, 0.52, 0.6, 0.1, true)
			_line([Vector2(0.62, 0.78), Vector2(0.86, 0.78)])
			_line([Vector2(0.74, 0.66), Vector2(0.74, 0.9)])
			_line([Vector2(0.12, 0.84), Vector2(0.5, 0.84)])
		"ash":
			_box(0.24, 0.16, 0.36, 0.5)
			_line([Vector2(0.3, 0.72), Vector2(0.26, 0.86)])
			_line([Vector2(0.44, 0.72), Vector2(0.46, 0.88)])
			_ring(0.7, 0.66, 0.16)
			_line([Vector2(0.7, 0.58), Vector2(0.7, 0.74)])
		"twice":
			_box(0.14, 0.26, 0.32, 0.32)
			_box(0.34, 0.42, 0.32, 0.32)
			_line([Vector2(0.74, 0.22), Vector2(0.86, 0.34), Vector2(0.74, 0.46)])
		"restock":
			_box(0.18, 0.44, 0.5, 0.38)
			_line([Vector2(0.18, 0.44), Vector2(0.43, 0.28), Vector2(0.68, 0.44)])
			_line([Vector2(0.82, 0.16), Vector2(0.82, 0.5)])
			_line([Vector2(0.65, 0.33), Vector2(0.99, 0.33)])
		"reroll":
			_ring(0.5, 0.5, 0.3, -PI * 0.2, PI * 1.45)
			_fill([Vector2(0.73, 0.26), Vector2(0.86, 0.44), Vector2(0.64, 0.46)])
			_dot(0.5, 0.5, 0.07)
		"overshoot":
			_line([Vector2(0.12, 0.3), Vector2(0.88, 0.3)])
			_bolt(0.0, 0.8)
		"bet":
			_ring(0.5, 0.5, 0.34)
			_ring(0.5, 0.5, 0.14)
			for i in 4:
				var dir := Vector2.from_angle(PI * 0.25 + PI * 0.5 * i)
				_line([Vector2(0.5, 0.5) + dir * 0.22, Vector2(0.5, 0.5) + dir * 0.34])
		"overload":
			_bolt(-0.16, 0.7)
			_bolt(0.16, 0.7)
		"wage":
			_ring(0.5, 0.5, 0.36)
			_line([Vector2(0.61, 0.34), Vector2(0.41, 0.34), Vector2(0.41, 0.5), Vector2(0.59, 0.5),
				Vector2(0.59, 0.66), Vector2(0.39, 0.66)])
			_line([Vector2(0.5, 0.24), Vector2(0.5, 0.76)])
		"interest":
			_ring(0.5, 0.5, 0.36)
			_dot(0.38, 0.36, 0.06)
			_dot(0.62, 0.64, 0.06)
			_line([Vector2(0.66, 0.32), Vector2(0.34, 0.68)])
		"leftover":
			_box(0.16, 0.36, 0.3, 0.3)
			_box(0.54, 0.36, 0.3, 0.3)
			_dot(0.69, 0.51, 0.05)
			_line([Vector2(0.2, 0.82), Vector2(0.8, 0.82)])
		"payout":
			_box(0.18, 0.3, 0.64, 0.4)
			_ring(0.5, 0.5, 0.1)
			_line([Vector2(0.5, 0.12), Vector2(0.5, 0.26)])
			_line([Vector2(0.5, 0.74), Vector2(0.5, 0.88)])
		"fence":
			_line([Vector2(0.2, 0.3), Vector2(0.56, 0.3), Vector2(0.8, 0.54), Vector2(0.56, 0.78),
				Vector2(0.2, 0.78), Vector2(0.2, 0.3)])
			_dot(0.34, 0.44, 0.06)
		"module":
			_box(0.3, 0.3, 0.4, 0.4)
			for at: float in [0.4, 0.6]:
				_line([Vector2(at, 0.14), Vector2(at, 0.3)])
				_line([Vector2(at, 0.7), Vector2(at, 0.86)])
			_line([Vector2(0.34, 0.34), Vector2(0.66, 0.66)])
		"combo":
			_box(0.26, 0.26, 0.48, 0.48)
			for at: float in [0.38, 0.5, 0.62]:
				_line([Vector2(0.12, at), Vector2(0.26, at)])
				_line([Vector2(0.74, at), Vector2(0.88, at)])
			_dot(0.5, 0.5, 0.08)
		"":
			_box(0.24, 0.24, 0.52, 0.52)
		_:
			_box(0.24, 0.24, 0.52, 0.52)
			_dot(0.5, 0.5, 0.08)
