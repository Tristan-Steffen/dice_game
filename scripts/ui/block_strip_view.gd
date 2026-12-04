class_name BlockStripView
extends Control
## Die RUNDEN-LEITER der Hub-Startseite: die sechs Runden des Blocks als Spalten, je
## Spalte ein Punkte-Balken gegen die Blind-Linie - geschaffte in der Farbe ihrer
## Deal-Stufe samt Abstand zum Blind, die laufende mit ihrem Stand, kommende nur mit
## Linie, die sechste die Boss-Runde. Reine Anzeige aus GameRun.block_strip_state().

const BOSS_NAME := "Boss-Runde"
const BOSS_SHORT := "Boss"
const COLUMN_GAP_UNITS := 0.9
const RADIUS_UNITS := 0.7
const HEAD_UNITS := 2.0
const MARGIN_UNITS := 1.9
const FOOT_UNITS := 2.1
## Die Blind-Linie liegt auf diesem Anteil der Balkenhöhe; mehr als BAR_CAP Blinds zeigt kein Balken.
const LINE_SHARE := 0.62
const BAR_CAP := 1.0 / LINE_SHARE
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

## Punkte der laufenden Runde.
var progress := 0

func set_progress(points: int) -> void:
	if points == progress:
		return
	progress = points
	queue_redraw()

## Stand der laufenden Runde: "n / Blind", sobald Punkte stehen.
func now_text(stop: Dictionary) -> String:
	var blind := BigNumber.short(int(stop.get("blind", 0)))
	return blind if progress <= 0 else "%s / %s" % [BigNumber.short(progress), blind]

func stops() -> Array:
	return state.get("stops", [])

## Ob die Spalte dieser Runde gerade zündet.
func igniting(round_number: int) -> bool:
	return float(_ignite.get(round_number, 0.0)) > 0.0

## Die sechs Spalten (lokal), von links nach rechts.
func stop_rects() -> Array[Rect2]:
	var gap := unit_px * COLUMN_GAP_UNITS
	var count := maxi(1, stops().size())
	var w := maxf((size.x - gap * float(count - 1)) / float(count), 1.0)
	var rects: Array[Rect2] = []
	for i in count:
		rects.append(Rect2(float(i) * (w + gap), 0.0, w, size.y))
	return rects

## Abstand einer geschafften Runde zum Blind ("+39 %"), leer ohne Punkte.
static func margin_text(stop: Dictionary) -> String:
	var score := int(stop.get("score", -1))
	var blind := int(stop.get("blind", 0))
	if score < 0 or blind <= 0:
		return ""
	var percent := roundi((float(score) / float(blind) - 1.0) * 100.0)
	return ("+%d %%" if percent >= 0 else "−%d %%") % absi(percent)

## Anteil des Balkens an seiner Bahn (Blind = LINE_SHARE).
static func bar_share(points: int, blind: int) -> float:
	if points <= 0 or blind <= 0:
		return 0.0
	return minf(float(points) / float(blind), BAR_CAP) * LINE_SHARE

## Die zwei Texte einer Spalte: Name und Blind.
static func stop_lines(stop: Dictionary) -> Array[String]:
	var head := BOSS_NAME if bool(stop.get("boss", false)) else "Runde %d" % int(stop.get("round", 0))
	return [head, BigNumber.short(int(stop.get("blind", 0)))]

## Farbe einer Spalte: unterschrieben in der Farbe ihrer Deal-Stufe, die laufende ohne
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
	var u := unit_px
	var tint := stop_color(stop)
	var mode := String(stop.get("state", ""))
	var boss := bool(stop.get("boss", false))
	var now := mode == GameRun.STOP_NOW
	var ahead := mode == GameRun.STOP_AHEAD
	var blind := int(stop.get("blind", 0))
	var flash := float(_ignite.get(int(stop.get("round", 0)), 0.0))
	var radius := int(u * RADIUS_UNITS)
	var line := maxf(1.5, u * 0.25)
	var box := StyleBoxFlat.new()
	var signed := int(stop.get("tier", -1)) >= 0
	box.bg_color = Color(tint, 0.14 + 0.3 * flash) if now or flash > 0.0 or (signed and not ahead) 		else Color(1.0, 1.0, 1.0, 0.035)
	box.set_corner_radius_all(radius)
	if now:
		box.border_color = Color(CasinoStyle.DEAL_TEXT, 0.7 + 0.2 * sin(_time * 3.0))
		box.set_border_width_all(maxi(1, int(line)))
	draw_style_box(box, rect)
	var pad := u * 0.6
	var head_h := u * HEAD_UNITS * 1.5
	var margin_h := u * MARGIN_UNITS * 1.4
	var foot_h := u * FOOT_UNITS * 1.5
	var text_tint := CasinoStyle.DEAL_MUTED if ahead and not boss else (tint if boss else CasinoStyle.DEAL_TEXT)
	var head := BOSS_SHORT if boss else stop_lines(stop)[0]
	# Der Name trägt die Farbe der Deal-Stufe, der Balken sagt nur geschafft oder nicht.
	_draw_text(Rect2(rect.position.x + pad, rect.position.y, rect.size.x - pad * 2.0, head_h), head,
		u * HEAD_UNITS, tint if signed else text_tint, HORIZONTAL_ALIGNMENT_CENTER)
	var points := progress if now else int(stop.get("score", -1))
	var margin := margin_text(stop) if not now else (BigNumber.short(points) if points > 0 else "")
	var good := points >= blind
	var margin_tint := CasinoStyle.DEAL_TEXT if now else (CasinoStyle.DEAL_BONUS if good else CasinoStyle.DEAL_MALUS)
	_draw_text(Rect2(rect.position.x + pad, rect.position.y + head_h, rect.size.x - pad * 2.0, margin_h), margin,
		u * MARGIN_UNITS, margin_tint, HORIZONTAL_ALIGNMENT_CENTER)
	var lane := Rect2(rect.position.x + rect.size.x * 0.24, rect.position.y + head_h + margin_h,
		rect.size.x * 0.52, maxf(rect.size.y - head_h - margin_h - foot_h, 1.0))
	var track := StyleBoxFlat.new()
	track.bg_color = Color(0.0, 0.0, 0.0, 0.28)
	track.set_corner_radius_all(radius)
	draw_style_box(track, lane)
	var share := bar_share(points, blind)
	if share > 0.0:
		var fill := StyleBoxFlat.new()
		var fill_tint := CasinoStyle.DEAL_TEXT if good or now else CasinoStyle.DEAL_MALUS
		if now and good:
			fill_tint = CasinoStyle.MONEY.clamp()
		fill.bg_color = Color(fill_tint, 0.9 if not now or good else 0.6)
		fill.set_corner_radius_all(radius)
		var h := maxf(lane.size.y * share, float(radius) * 2.0)
		draw_style_box(fill, Rect2(lane.position.x, lane.end.y - h, lane.size.x, h))
	# Die Blind-Linie: kommend gestrichelt, die Boss-Runde rot.
	var y := lane.end.y - lane.size.y * LINE_SHARE
	var from := rect.position.x + rect.size.x * 0.1
	var to := rect.end.x - rect.size.x * 0.1
	var line_tint := CasinoStyle.BOSS_COLOR if boss else Color(CasinoStyle.DEAL_TEXT, 0.4 if ahead else 0.9)
	if ahead:
		draw_dashed_line(Vector2(from, y), Vector2(to, y), line_tint, line, u * 0.8)
	else:
		draw_line(Vector2(from, y), Vector2(to, y), line_tint, line)
	_draw_text(Rect2(rect.position.x + pad, rect.end.y - foot_h, rect.size.x - pad * 2.0, foot_h),
		stop_lines(stop)[1], u * FOOT_UNITS, CasinoStyle.BOSS_COLOR if boss else text_tint, HORIZONTAL_ALIGNMENT_CENTER)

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
