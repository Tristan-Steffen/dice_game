class_name LegStripView
extends Control
## Die ETAPPE der Hub-Startseite: ihre normalen Runden (vier, dazu jede aufgeschobene) und
## der Boss als Spalten, je Spalte ein Punkte-Balken gegen die Blind-Linie. Geschaffte zeigen
## ihren Abstand zum Blind, die laufende ihren Stand, kommende nur die Linie. Reine Anzeige.

const BOSS_NAME := "Boss"
const WAIT_TEXT := "wartet"
const STOP_DONE := "done"
const STOP_NOW := "now"
const STOP_AHEAD := "ahead"
## Das Boss-Angebot liegt in der Grube.
const STOP_WAIT := "wait"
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
## Punkte der laufenden Runde.
var progress := 0.0

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

## Die Spalten der laufenden Etappe als {round, blind, score, state, boss}.
static func leg_stops(run: GameRun) -> Array:
	var leg := run.leg_state()
	var decided := not bool(leg["boss_pending"]) and not bool(leg["boss_round"])
	var first := run.round_number - run.leg_round + (1 if decided else 0)
	var normal := GameRun.LEG_ROUNDS + run.postponed
	var stops := []
	for k in normal:
		var r := first + k
		var stop := {"round": r, "boss": false, "blind": run.roadmap_goal(r), "score": -1.0}
		if r < run.round_number:
			stop["state"] = STOP_DONE
			if r - 1 < run.round_scores.size():
				stop["score"] = run.round_scores[r - 1]
		elif r == run.round_number and decided:
			stop["state"] = STOP_NOW
		else:
			stop["state"] = STOP_AHEAD
		stops.append(stop)
	var boss := {"round": first + normal, "boss": true, "score": -1.0}
	if bool(leg["boss_round"]):
		boss["state"] = STOP_NOW
		boss["blind"] = run.effective_goal()
	elif bool(leg["boss_pending"]):
		boss["state"] = STOP_WAIT
		boss["blind"] = int((leg["offer"] as Dictionary).get("goal", 0))
	else:
		boss["state"] = STOP_AHEAD
		boss["blind"] = GameRun.floor_to_blind(float(run.projected_blind(first + normal - 1))
			* GameRun.BOSS_GOAL_FACTOR)
	stops.append(boss)
	return stops

func set_state(view_state: Dictionary) -> void:
	if view_state == state:
		return
	var before := {}
	for stop: Dictionary in stops():
		before[int(stop.get("round", 0))] = String(stop.get("state", ""))
	state = view_state.duplicate(true)
	for stop: Dictionary in stops():
		var r := int(stop.get("round", 0))
		if String(stop.get("state", "")) == STOP_DONE and before.get(r, "") == STOP_NOW:
			_ignite[r] = 1.0
	queue_redraw()

func set_progress(points: float) -> void:
	if points == progress:
		return
	progress = points
	queue_redraw()

func stops() -> Array:
	return state.get("stops", [])

## Ob die Spalte dieser Runde gerade zündet.
func igniting(round_number: int) -> bool:
	return float(_ignite.get(round_number, 0.0)) > 0.0

## Die Spalten (lokal), von links nach rechts.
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
	var score := float(stop.get("score", -1.0))
	var blind := int(stop.get("blind", 0))
	if score < 0.0 or blind <= 0:
		return ""
	if is_inf(score):
		return "+inf %"
	var percent := roundi(clampf((score / float(blind) - 1.0) * 100.0, -100.0, 1.0e15))
	return ("+%d %%" if percent >= 0 else "−%d %%") % absi(percent)

## Anteil des Balkens an seiner Bahn (Blind = LINE_SHARE).
static func bar_share(points: float, blind: int) -> float:
	if points <= 0.0 or blind <= 0:
		return 0.0
	return minf(points / float(blind), BAR_CAP) * LINE_SHARE

## Die zwei Texte einer Spalte: Name und Blind (Runden zählen in der Etappe).
static func stop_lines(stop: Dictionary, index: int) -> Array[String]:
	var head := BOSS_NAME if bool(stop.get("boss", false)) else "R%d" % (index + 1)
	return [head, BigNumber.short(int(stop.get("blind", 0)))]

## Farbe einer Spalte: die laufende hell, kommende gedämpft, der Boss rot.
func stop_color(stop: Dictionary) -> Color:
	if bool(stop.get("boss", false)):
		return CasinoStyle.BOSS_COLOR
	return CasinoStyle.CARD_MUTED if String(stop.get("state", "")) == STOP_AHEAD else CasinoStyle.CARD_TEXT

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
		_draw_stop(rects[i], list[i], i)

func _draw_stop(rect: Rect2, stop: Dictionary, index: int) -> void:
	var u := unit_px
	var tint := stop_color(stop)
	var mode := String(stop.get("state", ""))
	var boss := bool(stop.get("boss", false))
	var now := mode == STOP_NOW
	var wait := mode == STOP_WAIT
	var ahead := mode == STOP_AHEAD
	var blind := int(stop.get("blind", 0))
	var flash := float(_ignite.get(int(stop.get("round", 0)), 0.0))
	var radius := int(u * RADIUS_UNITS)
	var line := maxf(1.5, u * 0.25)
	var box := StyleBoxFlat.new()
	box.bg_color = Color(tint, 0.14 + 0.3 * flash) if now or wait or flash > 0.0 \
		else Color(1.0, 1.0, 1.0, 0.035)
	box.set_corner_radius_all(radius)
	if now or wait:
		box.border_color = Color(tint, 0.7 + 0.2 * sin(_time * 3.0))
		box.set_border_width_all(maxi(1, int(line)))
	draw_style_box(box, rect)
	var pad := u * 0.6
	var head_h := u * HEAD_UNITS * 1.5
	var margin_h := u * MARGIN_UNITS * 1.4
	var foot_h := u * FOOT_UNITS * 1.5
	var text_tint := tint if boss else (CasinoStyle.CARD_MUTED if ahead else CasinoStyle.CARD_TEXT)
	var lines := stop_lines(stop, index)
	_draw_text(Rect2(rect.position.x + pad, rect.position.y, rect.size.x - pad * 2.0, head_h), lines[0],
		u * HEAD_UNITS, text_tint, HORIZONTAL_ALIGNMENT_CENTER)
	var points := progress if now else float(stop.get("score", -1.0))
	var margin := WAIT_TEXT if wait else (margin_text(stop) if not now \
		else (BigNumber.short(points) if points > 0.0 else ""))
	var good := points >= blind
	var margin_tint := tint if wait else (CasinoStyle.CARD_TEXT if now \
		else (CasinoStyle.CARD_BONUS if good else CasinoStyle.CARD_MALUS))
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
		var fill_tint := CasinoStyle.CARD_TEXT if good or now else CasinoStyle.CARD_MALUS
		if now and good:
			fill_tint = CasinoStyle.MONEY.clamp()
		fill.bg_color = Color(fill_tint, 0.9 if not now or good else 0.6)
		fill.set_corner_radius_all(radius)
		var h := maxf(lane.size.y * share, float(radius) * 2.0)
		draw_style_box(fill, Rect2(lane.position.x, lane.end.y - h, lane.size.x, h))
	# Die Blind-Linie: kommend gestrichelt, der Boss rot.
	var y := lane.end.y - lane.size.y * LINE_SHARE
	var from := rect.position.x + rect.size.x * 0.1
	var to := rect.end.x - rect.size.x * 0.1
	var line_tint := CasinoStyle.BOSS_COLOR if boss else Color(CasinoStyle.CARD_TEXT, 0.4 if ahead else 0.9)
	if ahead:
		draw_dashed_line(Vector2(from, y), Vector2(to, y), line_tint, line, u * 0.8)
	else:
		draw_line(Vector2(from, y), Vector2(to, y), line_tint, line)
	_draw_text(Rect2(rect.position.x + pad, rect.end.y - foot_h, rect.size.x - pad * 2.0, foot_h),
		lines[1], u * FOOT_UNITS, text_tint, HORIZONTAL_ALIGNMENT_CENTER)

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
