class_name BlockStripView
extends Control
## Die RUNDEN-LEITER der Hub-Startseite: die sechs Runden des Blocks untereinander,
## je Zeile Marke, Name und Blind - geschaffte in der Farbe ihrer Deal-Stufe, die laufende
## hervorgehoben, kommende gestrichelt, die sechste die Boss-Runde. Eine eben
## geschaffte Runde ZÜNDET kurz. Reine Anzeige aus GameRun.block_strip_state().

const BOSS_NAME := "Boss-Runde"
const ROW_GAP_UNITS := 0.7
const RADIUS_UNITS := 0.8
const DOT_UNITS := 1.25
const PAD_UNITS := 1.6
## Dauer des Zündens einer geschafften Runde (s).
const IGNITE_TIME := 0.9

## Die Einheit des Hubs (HubView reicht sie herein).
var unit_px := 8.0
var state: Dictionary = {}
## Runde -> Rest des Zündens (1 → 0).
var _ignite: Dictionary = {}
var _time := 0.0

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func set_state(view_state: Dictionary) -> void:
	if view_state == state:
		return
	var before := {}
	for stop: Dictionary in stops():
		before[int(stop.get("round", 0))] = String(stop.get("state", ""))
	state = view_state.duplicate(true)
	for stop: Dictionary in stops():
		var r := int(stop.get("round", 0))
		if String(stop.get("state", "")) == GameRun.STOP_DONE and before.get(r, "") == GameRun.STOP_NOW:
			_ignite[r] = 1.0
	queue_redraw()

## Punkte der laufenden Runde (0 = die Zeile nennt nur den Blind).
var progress := 0

func set_progress(points: int) -> void:
	if points == progress:
		return
	progress = points
	queue_redraw()

## Der Text rechts in der laufenden Zeile: "n / Blind", sobald Punkte stehen.
func now_text(stop: Dictionary) -> String:
	var blind := BigNumber.short(int(stop.get("blind", 0)))
	return blind if progress <= 0 else "%s / %s" % [BigNumber.short(progress), blind]

func stops() -> Array:
	return state.get("stops", [])

## Ob die Zeile dieser Runde gerade zündet.
func igniting(round_number: int) -> bool:
	return float(_ignite.get(round_number, 0.0)) > 0.0

## Die sechs Zeilen (lokal), von oben nach unten.
func stop_rects() -> Array[Rect2]:
	var gap := unit_px * ROW_GAP_UNITS
	var count := maxi(1, stops().size())
	var h := maxf((size.y - gap * float(count - 1)) / float(count), 1.0)
	var rects: Array[Rect2] = []
	for i in count:
		rects.append(Rect2(0.0, float(i) * (h + gap), size.x, h))
	return rects

## Die zwei Texte einer Zeile: Name und Blind.
static func stop_lines(stop: Dictionary) -> Array[String]:
	var head := BOSS_NAME if bool(stop.get("boss", false)) else "Runde %d" % int(stop.get("round", 0))
	return [head, BigNumber.short(int(stop.get("blind", 0)))]

## Farbe einer Zeile: unterschrieben in der Farbe ihrer Deal-Stufe, die laufende ohne
## Deal hell, kommend gedämpft, die kommende Boss-Runde rot.
func stop_color(stop: Dictionary) -> Color:
	var mode := String(stop.get("state", ""))
	if bool(stop.get("boss", false)) and mode == GameRun.STOP_AHEAD:
		return CasinoStyle.BOSS_COLOR
	var tier := int(stop.get("tier", -1))
	if tier >= 0:
		return CasinoStyle.contract_tier_color(tier)
	return CasinoStyle.DEAL_TEXT if mode == GameRun.STOP_NOW else CasinoStyle.DEAL_MUTED

func _process(delta: float) -> void:
	var step := minf(delta, 0.05)
	_time += step
	for r in _ignite.keys():
		_ignite[r] = float(_ignite[r]) - step / IGNITE_TIME
		if float(_ignite[r]) <= 0.0:
			_ignite.erase(r)
	if is_visible_in_tree():
		queue_redraw()

func _draw() -> void:
	if size.x < 10.0 or size.y < 10.0:
		return
	var rects := stop_rects()
	var list := stops()
	for i in mini(rects.size(), list.size()):
		_draw_stop(rects[i], list[i])

func _draw_stop(rect: Rect2, stop: Dictionary) -> void:
	var tint := stop_color(stop)
	var mode := String(stop.get("state", ""))
	var boss := bool(stop.get("boss", false))
	var now := mode == GameRun.STOP_NOW
	var flash := float(_ignite.get(int(stop.get("round", 0)), 0.0))
	if now or flash > 0.0:
		var box := StyleBoxFlat.new()
		box.bg_color = Color(tint, 0.16 if now else 0.3 * flash)
		box.border_color = Color(CasinoStyle.DEAL_TEXT, 0.85) if now else Color(tint, flash)
		box.set_border_width_all(maxi(1, int(unit_px * 0.3)))
		box.set_corner_radius_all(int(unit_px * RADIUS_UNITS))
		draw_style_box(box, rect)
		if now and progress > 0:
			var share := clampf(float(progress) / float(maxi(1, int(stop.get("blind", 1)))), 0.0, 1.0)
			var fill := StyleBoxFlat.new()
			fill.bg_color = Color(CasinoStyle.MONEY if share >= 1.0 else tint, 0.3)
			fill.set_corner_radius_all(int(unit_px * RADIUS_UNITS))
			draw_style_box(fill, Rect2(rect.position, Vector2(rect.size.x * share, rect.size.y)))
	var pad := unit_px * PAD_UNITS
	var r := minf(unit_px * DOT_UNITS, rect.size.y * 0.3)
	var dot := Vector2(rect.position.x + pad + r, rect.get_center().y)
	var line := maxf(1.5, unit_px * 0.3)
	if mode == GameRun.STOP_DONE:
		draw_circle(dot, r, tint)
		if flash > 0.0:
			draw_arc(dot, r * (1.0 + 2.2 * (1.0 - flash)), 0.0, TAU, 24, Color(tint, flash), line, true)
	elif now:
		# Die laufende Runde atmet.
		draw_circle(dot, r * 0.55, tint)
		draw_arc(dot, r * (1.15 + 0.15 * sin(_time * 3.0)), 0.0, TAU, 24, CasinoStyle.DEAL_TEXT, line, true)
	else:
		for i in 6:
			draw_arc(dot, r, TAU * float(i) / 6.0, TAU * (float(i) + 0.55) / 6.0, 6, Color(tint, 0.8), line, true)
	var lines := stop_lines(stop)
	var text_x := dot.x + r + pad * 0.8
	var text_w := rect.end.x - pad - text_x
	var grade := rect.size.y * (0.46 if now else 0.36)
	var split := 0.45 if now and progress > 0 else 0.62
	var head_tint := tint if boss else (CasinoStyle.DEAL_TEXT if mode != GameRun.STOP_AHEAD else CasinoStyle.DEAL_MUTED)
	var blind_tint := CasinoStyle.DEAL_TEXT if mode != GameRun.STOP_AHEAD else CasinoStyle.DEAL_MUTED
	_draw_text(Rect2(text_x, rect.position.y, text_w * (split - 0.05), rect.size.y), lines[0], grade, head_tint,
		HORIZONTAL_ALIGNMENT_LEFT)
	_draw_text(Rect2(text_x + text_w * split, rect.position.y, text_w * (1.0 - split), rect.size.y),
		now_text(stop) if now else lines[1], grade, blind_tint, HORIZONTAL_ALIGNMENT_RIGHT)

## Text in rect, so groß wie möglich bis max_size.
func _draw_text(rect: Rect2, text: String, max_size: float, color: Color, align: int) -> void:
	var font := get_theme_default_font()
	if font == null or text == "":
		return
	var font_size := maxi(6, int(max_size))
	while font_size > 6 and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x > rect.size.x:
		font_size -= 1
	var y := rect.position.y + (rect.size.y - font.get_height(font_size)) * 0.5 + font.get_ascent(font_size)
	draw_string(font, Vector2(rect.position.x, y), text, align, rect.size.x, font_size, color)
