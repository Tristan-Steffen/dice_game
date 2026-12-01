class_name HeatGaugeView
extends Control
## Die HITZE als runde Anzeige (wie ein Waldbrand-Warnschild): fünf Felder in der
## Farbleiter, dahinter gestrichelt Weißglut, ein Zeiger auf der Stufe von jetzt.
## Darunter der Stufenname und je mögliche Überladungs-Stufe ein Punkt. Reine Anzeige
## aus GameRun.block_strip_state().

const START_DEG := 225.0
const END_DEG := -45.0
## Anteil des Bogens für Weißglut, Fuge zwischen den Feldern, Innenradius.
const WHITE_SHARE := 0.1
const GAP_DEG := 1.6
const INNER_SHARE := 0.64
const ARC_STEPS := 8
## Feder des Zeigers (schwingt leicht über).
const SPRING := 70.0
const DAMPING := 8.0
const PIPS_TITLE := "Überladung"
const MAX_PIPS := 11
## Höhe des Textblocks unter der Anzeige (u).
const TEXT_UNITS := 13.0

## Die Einheit des Hubs (HubView reicht sie herein).
var unit_px := 8.0
var state: Dictionary = {}
var _needle := float(GameRun.HEAT_MIN)
var _speed := 0.0
var _time := 0.0
var _seated := false

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func set_state(view_state: Dictionary) -> void:
	if view_state == state:
		return
	state = view_state.duplicate(true)
	if not _seated:
		_seated = true
		_needle = float(heat())
	queue_redraw()

func heat() -> int:
	return int(state.get("heat", GameRun.HEAT_MIN))

## Punkte unter der Anzeige: so viele Überladungs-Stufen gibt die Runde her.
func pip_count() -> int:
	return clampi(int(state.get("overcharge_cap", heat())), 0, MAX_PIPS)

func pips_lit() -> int:
	return clampi(int(state.get("overcharge_cleared", 0)), 0, pip_count())

## Wo der Zeiger gerade steht (Stufen-Position, läuft der Hitze nach).
func needle_level() -> float:
	return _needle

func radius() -> float:
	return maxf(minf(size.x * 0.46, (size.y - unit_px * TEXT_UNITS) / 1.75), 4.0)

func center() -> Vector2:
	# Anzeige samt Textblock steht etwas über der Mitte ihres Feldes.
	var spare := maxf(size.y - radius() * 1.75 - unit_px * TEXT_UNITS, 0.0)
	return Vector2(size.x * 0.5, radius() + unit_px * 0.5 + spare * 0.4)

static func level_span() -> float:
	return (START_DEG - END_DEG) * (1.0 - WHITE_SHARE) / float(GameRun.HEAT_MAX)

## Winkel (Grad) der Stufen-Position: 1.0 = Mitte des ersten Feldes.
static func level_angle(level: float) -> float:
	return START_DEG - (level - 0.5) * level_span()

## Anfangs- und Endwinkel eines Feldes; HEAT_WHITE ist der Rest des Bogens.
static func wedge_bounds(level: int) -> Vector2:
	var from := START_DEG - float(level - 1) * level_span()
	if level >= GameRun.HEAT_WHITE:
		return Vector2(from - GAP_DEG * 0.5, END_DEG)
	return Vector2(from - GAP_DEG * 0.5, from - level_span() + GAP_DEG * 0.5)

func point_at(degrees: float, distance: float) -> Vector2:
	var a := deg_to_rad(degrees)
	return center() + Vector2(cos(a), -sin(a)) * distance

## Umriß eines Feldes: außen hin, innen zurück.
func wedge_points(level: int) -> PackedVector2Array:
	var bounds := wedge_bounds(level)
	var outer := radius()
	var inner := outer * INNER_SHARE
	var points := PackedVector2Array()
	for i in ARC_STEPS + 1:
		points.append(point_at(lerpf(bounds.x, bounds.y, float(i) / float(ARC_STEPS)), outer))
	for i in ARC_STEPS + 1:
		points.append(point_at(lerpf(bounds.y, bounds.x, float(i) / float(ARC_STEPS)), inner))
	return points

func needle_tip() -> Vector2:
	return point_at(level_angle(_needle), radius() * 0.9)

func _process(delta: float) -> void:
	var step := minf(delta, 0.05)
	_time += step
	var target := float(heat())
	_speed += ((target - _needle) * SPRING - _speed * DAMPING) * step
	_needle += _speed * step
	if is_visible_in_tree():
		queue_redraw()

func _draw() -> void:
	if size.x < 20.0 or size.y < 20.0:
		return
	var now := heat()
	for level in range(GameRun.HEAT_MIN, GameRun.HEAT_MAX + 1):
		var tint := HeatStyle.color(level)
		if level == now:
			# Das Feld der Stufe atmet, je heißer desto schneller.
			tint = tint.lightened(0.22 * (0.5 + 0.5 * sin(_time * (1.4 + 0.7 * float(now)))))
		else:
			tint = tint.darkened(0.4)
		_fill_wedge(wedge_points(level), tint)
	var white := wedge_points(GameRun.HEAT_WHITE)
	var white_tint := Color(HeatStyle.color(GameRun.HEAT_WHITE), 0.7)
	for i in white.size():
		draw_dashed_line(white[i], white[(i + 1) % white.size()], white_tint,
			maxf(1.5, unit_px * 0.18), unit_px * 0.6)
	var hub := center()
	draw_line(hub, needle_tip(), HeatStyle.TEXT_COLOR, maxf(2.0, unit_px * 0.55), true)
	draw_circle(hub, unit_px * 1.1, HeatStyle.TEXT_COLOR)
	var top := hub.y + radius() * 0.74
	_draw_text(Rect2(0.0, top, size.x, unit_px * 5.0), HeatStyle.level_name(now), unit_px * 4.2,
		HeatStyle.color(now))
	_draw_text(Rect2(0.0, top + unit_px * 5.2, size.x, unit_px * 2.6), PIPS_TITLE, unit_px * 2.0,
		HeatStyle.MUTED_COLOR)
	_draw_pips(top + unit_px * 9.6)

func _fill_wedge(points: PackedVector2Array, tint: Color) -> void:
	var half := points.size() / 2
	for i in half - 1:
		draw_colored_polygon(PackedVector2Array([points[i], points[i + 1],
			points[points.size() - 2 - i], points[points.size() - 1 - i]]), tint)

## Mitten der Punkte (lokal), eine Reihe mittig unter dem Namen.
func pip_centers(y: float) -> Array[Vector2]:
	var count := pip_count()
	var pitch := minf(unit_px * 3.2, size.x / float(maxi(1, count)))
	var first := size.x * 0.5 - pitch * float(count - 1) * 0.5
	var centers: Array[Vector2] = []
	for i in count:
		centers.append(Vector2(first + pitch * float(i), y))
	return centers

func _draw_pips(y: float) -> void:
	var tint := HeatStyle.color(heat())
	var r := unit_px * 1.0
	var centers := pip_centers(y)
	for i in centers.size():
		if i < pips_lit():
			draw_circle(centers[i], r, tint)
		else:
			draw_arc(centers[i], r, 0.0, TAU, 20, Color(tint, 0.75), maxf(1.5, unit_px * 0.25), true)

func _draw_text(rect: Rect2, text: String, max_size: float, color: Color) -> void:
	var font := get_theme_default_font()
	if font == null or text == "":
		return
	var font_size := maxi(6, int(max_size))
	while font_size > 6 and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > rect.size.x:
		font_size -= 1
	var y := rect.position.y + (rect.size.y - font.get_height(font_size)) * 0.5 + font.get_ascent(font_size)
	draw_string(font, Vector2(rect.position.x, y), text, HORIZONTAL_ALIGNMENT_CENTER, rect.size.x,
		font_size, color)
