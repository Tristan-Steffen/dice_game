class_name QuarterWheelView
extends HubPainter
## Das RAD der Hub-Seite: vier VIERTEL im Uhrzeigersinn, je drei Etappen am Rand, innen Level gegen Pflicht, in der Scheibe
## der LAUF. Das laufende Viertel steht oben. Ein Klick darauf öffnet das Rad: es wächst und sinkt, bis nur sein oberer
## Bogen zu sehen ist; dann ist jede Hand ein STRAHL auf dem Rand (die Krone), und die Tafel darüber zeigt EINE Etappe.
## Ziehen dreht zu anderen Vierteln, zwischen dem vierten und dem ersten steht die Naht. Kennt nur StageText-Karten.

## Lage oder Auswahl haben sich geändert.
signal moved

## Zeichenmaße bei dieser Breite.
const WIDE := 1050.0
const MID := WIDE * 0.5
const TURN := PI * 0.5
## Zu und offen: Mitte (y), Rand außen und innen, Ring außen und innen, Scheibe.
const SHUT: Array[float] = [606.0, 486.0, 342.0, 328.0, 238.0, 222.0]
const WIDE_OPEN: Array[float] = [1260.0, 600.0, 422.0, 405.0, 294.0, 274.0]
enum { HUB_Y, RIM_OUT, RIM_IN, RING_OUT, RING_IN, DISC }

## Luft an den Enden eines Viertels (Bogenmaß) und zwischen zwei Etappen.
const EDGE := 0.02
const SECTOR := (TURN - EDGE * 2.0) / float(Stage.STAGES_PER_GOAL)
const GAP := 3.0
## So viele Level füllen das Feld einer Etappe.
const SECTOR_FULL := 10.0
## So weit neben dem Rand greift das Rad noch.
const RIM_OUT_ROOM := 20.0
const RAY_FROM := 18.0
const RAY_HIGH := 112.0

const PANEL := Rect2(44.0, 118.0, 962.0, 362.0)
const COLUMNS := Rect2(290.0, 136.0, 694.0, 284.0)
const COLUMN_GAP := 14.0
const MARK_Y := 446.0
## Der Kopf jeder Säule hält Platz für ihre Punkte.
const VALUE_HIGH := 44.0
const MINI := Rect2(395.0, 608.0, 260.0, 112.0)

const CORNER_FONT := 78.0
const RUN_FONT := 58.0
const WORD_FONT := 32.0
const CORNER_SHUT := 176.0
const CORNER_OPEN := 562.0
const TAB_Y := 760.0
const TAB := Vector2(72.0, 130.0)

## Die Linie einer Säulenreihe liegt nie tiefer als bei diesem Teil der Höhe; was darüber hinausschießt, stößt oben an.
const NEED_LEAST := 0.4
const NEED_MOST := 0.8

const DRAG_PX := 6.0
## Ab diesem Teil eines Viertels rastet das Loslassen beim nächsten ein.
const SNAP := 0.28
const GLIDE := 0.45
## So lange dreht der Wechsel des Viertels.
const QUARTER_TURN := 1.5

const DONE_FILL := Color("#2b8da6")
const NOW_FILL := Color("#a58812")
const DONE_SIDE := Color("#33566b")
const NOW_SIDE := Color("#6e6330")
const SEAM := Color("#d8a24a")
const HOT := Color("#121029")
const GROUND := Color("#16153a")

var _stages: Array[Dictionary] = []
var _quarters: Array = []
var _run: Dictionary = {}
var _goal: Dictionary = {}
var _progress: Dictionary = {}
var _now := 0
var _stage_now := 0

## Wohin das Rad will und wo es ist: Viertel oben (ab 0), Öffnung (0 bis 1).
var _goal_turn := 0
var _turn := 0.0
var _goal_open := false
var _open := 0.0
var _picked := 0
var _hot := false
var _turn_tween: Tween
var _open_tween: Tween
var _changing := false

var _pressed := false
var _dragging := false
var _press_at := Vector2.ZERO
var _press_px := Vector2.ZERO
var _press_turn := 0.0
var _press_from := 0
var _round := false
var _swept := 0.0
var _last_angle := 0.0

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true
	resized.connect(queue_redraw)

# --- Stand ---

## Schreibt den Stand; steigt das Viertel um eins, dreht das Rad einmal dorthin, jeder andere Sprung steht sofort.
func show_state(state: Dictionary, preview := {}) -> void:
	var known := not _stages.is_empty()
	var was := _now
	var stage_was := _stage_now
	_stages = StageText.stages_of(state, preview)
	if _stages.is_empty():
		queue_redraw()
		return
	var shown: Dictionary = preview.get("state", state)
	_quarters = StageText.quarters(shown)
	_run = StageText.run_card(state, preview)
	_goal = StageText.goal_card(state, preview)
	_progress = StageText.progress(state, preview)
	_now = StageText.quarter_of(state) - 1
	_stage_now = _current_stage()
	if not known or (_now != was and _now != was + 1):
		settle_hard()
	elif _now == was + 1:
		_change()
	elif _stage_now != stage_was and _goal_turn == _now:
		_picked = _stage_now
	_touch()

func _current_stage() -> int:
	for stage in _stages:
		if stage["quarter"] == _now and stage["state"] in [StageText.STAGE_NOW, StageText.STAGE_NEXT]:
			return (int(stage["number"]) - 1) % Stage.STAGES_PER_GOAL
	return Stage.STAGES_PER_GOAL - 1

func _change() -> void:
	settle_hard()
	if not is_inside_tree():
		return
	_changing = true
	_turn = float(_now - 1)
	_turn_tween = create_tween()
	_turn_tween.tween_method(_set_turn, _turn, float(_now), QUARTER_TURN).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	_turn_tween.tween_callback(func() -> void: _changing = false)

## Dreht gerade das Viertel weiter? Der Stand ist schon der neue; was der Spieler dreht, zählt nicht.
func turning() -> bool:
	return _changing

## Zu, das laufende Viertel oben, ohne Fahrt.
func settle_hard() -> void:
	release_hard()
	_changing = false
	for tween: Tween in [_turn_tween, _open_tween]:
		if tween != null:
			tween.kill()
	_goal_turn = _now
	_turn = float(_now)
	_goal_open = false
	_open = 0.0
	_picked = _stage_now
	_touch()

## Zu und zurück zum laufenden Viertel, als Fahrt.
func send_home() -> void:
	if _pressed:
		release_hard()
	if not _changing:
		turn_to(_now)
		set_open(false)

func is_open() -> bool:
	return _goal_open

## Wie weit offen es gerade ist (0 bis 1).
func openness() -> float:
	return _open

## Das Viertel, das oben steht oder dorthin fährt (ab 0).
func shown_quarter() -> int:
	return _goal_turn

## Die Etappe auf der Tafel, {} = keine.
func shown_stage() -> Dictionary:
	var i := _viewed() * Stage.STAGES_PER_GOAL + _picked
	return _stages[i] if i < _stages.size() else {}

func set_open(open: bool) -> void:
	if open == _goal_open:
		return
	_goal_open = open
	if _open_tween != null:
		_open_tween.kill()
	if not is_inside_tree():
		_set_open(float(open))
		return
	_open_tween = create_tween()
	_open_tween.tween_method(_set_open, _open, float(open), GLIDE).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

func turn_to(quarter: int) -> void:
	var goal := clampi(quarter, 0, Stage.QUARTERS - 1)
	if goal == _goal_turn and is_equal_approx(_turn, float(goal)):
		return
	if goal == _goal_turn and _turn_tween != null and _turn_tween.is_running():
		return
	if goal != _goal_turn or _viewed() != goal:
		_picked = _best_stage(goal)
	_goal_turn = goal
	if _turn_tween != null:
		_turn_tween.kill()
	if not is_inside_tree():
		_set_turn(float(goal))
		return
	_turn_tween = create_tween()
	_turn_tween.tween_method(_set_turn, _turn, float(goal), GLIDE).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)

func _set_turn(value: float) -> void:
	_turn = value
	_touch()

func _set_open(value: float) -> void:
	_open = value
	_touch()

func _touch() -> void:
	queue_redraw()
	moved.emit()

func _viewed() -> int:
	return clampi(roundi(_turn), 0, Stage.QUARTERS - 1)

## Was die Tafel zuerst zeigt: im laufenden Viertel dessen Etappe, in vergangenen die beste, in kommenden die Ziel-Etappe.
func _best_stage(quarter: int) -> int:
	if quarter == _now:
		return _stage_now
	if quarter > _now:
		return Stage.STAGES_PER_GOAL - 1
	var best := 0
	for i in Stage.STAGES_PER_GOAL:
		var first := quarter * Stage.STAGES_PER_GOAL
		if int(_stages[first + i]["levels"]) > int(_stages[first + best]["levels"]):
			best = i
	return best

# --- Zeiger (alles in Einheiten der Seite, WIDE breit) ---

func pressing() -> bool:
	return _pressed

## Druck auf das Rad oder, offen, auf die Fläche darüber; false = daneben.
func press(at: Vector2, screen_px: Vector2) -> bool:
	if _stages.is_empty() or _changing:
		return false
	var spot := hit(at)
	var reach := RIM_OUT_ROOM + (RAY_HIGH if _goal_open else 0.0)
	var on_wheel: bool = spot["radius"] < _span(RIM_OUT) + reach
	if not on_wheel and not (_goal_open and at.y > PANEL.position.y):
		return false
	_pressed = true
	_dragging = false
	_press_at = at
	_press_px = screen_px
	_press_turn = _turn
	_press_from = _goal_turn
	# Nahe der Mitte und über dem Rad zählt der Weg quer, sonst der Winkel.
	_round = on_wheel and spot["radius"] > 90.0
	_swept = 0.0
	_last_angle = spot["angle"]
	return true

func drag(at: Vector2, screen_px: Vector2) -> void:
	if not _pressed or (not _dragging and screen_px.distance_to(_press_px) <= DRAG_PX):
		return
	if not _dragging:
		_dragging = true
		if _turn_tween != null:
			_turn_tween.kill()
		_press_turn = _turn
	if _round:
		var angle: float = hit(at)["angle"]
		_swept += wrapf(angle - _last_angle, -PI, PI)
		_last_angle = angle
	else:
		_swept = (at.x - _press_at.x) / PANEL.size.x * TURN
	var turn := _press_turn - _swept / TURN
	var last := float(Stage.QUARTERS - 1)
	if turn < 0.0:
		turn = -0.12 * (1.0 - exp(turn * 3.0))  # an der Naht gibt es nur ein Stück nach
	elif turn > last:
		turn = last + 0.12 * (1.0 - exp((last - turn) * 3.0))
	var was := _viewed()
	_turn = turn
	if _viewed() != was:
		_picked = _best_stage(_viewed())
	_touch()

## Loslassen: rastet ein oder zählt als Klick. true = es hat sich etwas geändert.
func release() -> bool:
	if not _pressed:
		return false
	_pressed = false
	if not _dragging:
		return _tap(_press_at)
	_dragging = false
	var way := _turn - float(_press_from)
	var steps := 0 if absf(way) < SNAP else int(signf(way)) * ceili(absf(way) - SNAP)
	var goal := clampi(_press_from + steps, 0, Stage.QUARTERS - 1)
	turn_to(goal)
	return goal != _press_from

## Loslassen ohne Folge.
func release_hard() -> void:
	_pressed = false
	_dragging = false

func hover(at: Vector2, live: bool) -> void:
	var spot := hit(at) if live and not _dragging else {}
	var hot: bool = not spot.is_empty() and spot["radius"] < _span(RIM_OUT) and spot["quarter"] == _viewed()
	if hot != _hot:
		_hot = hot
		queue_redraw()

func _tap(at: Vector2) -> bool:
	var spot := hit(at)
	var viewed := _viewed()
	var radius: float = spot["radius"]
	var beside: bool = spot["quarter"] != viewed and radius > _span(RING_IN)
	if _goal_open:
		if tab_rect().has_point(at):
			turn_to(_now)
			return true
		if radius > _span(RIM_OUT) + RIM_OUT_ROOM + RAY_HIGH:
			return false
	elif radius > _span(RIM_OUT) + RIM_OUT_ROOM:
		return false
	if beside:
		turn_to(spot["quarter"])
		return true
	if radius > _span(RIM_IN):
		_picked = spot["stage"]
	set_open(not _goal_open or radius > _span(RIM_IN))
	_touch()
	return true

## Was unter einem Punkt liegt: {radius, angle, quarter (ab 0), stage (0 bis 2)}.
func hit(at: Vector2) -> Dictionary:
	var off := at - Vector2(MID, _span(HUB_Y))
	var share := fposmod(_turn + (off.angle() + TURN) / TURN + 0.5, float(Stage.QUARTERS))
	return {"radius": off.length(), "angle": off.angle(), "quarter": int(share),
		"stage": clampi(int((share - floorf(share)) * float(Stage.STAGES_PER_GOAL)), 0, Stage.STAGES_PER_GOAL - 1)}

## Die goldene Lasche zurück zum laufenden Viertel, leer = es steht oben oder das Rad ist zu.
func tab_rect() -> Rect2:
	if not _goal_open or _viewed() == _now:
		return Rect2()
	return Rect2(Vector2(WIDE - TAB.x if _now > _viewed() else 0.0, TAB_Y), TAB)

## Die beiden Eckzahlen: das gezeigte Viertel und der Lauf.
func corner_rects() -> Array[Rect2]:
	var top := lerpf(CORNER_SHUT, CORNER_OPEN, _open) - 60.0
	return [Rect2(44.0, top, 230.0, 104.0), Rect2(776.0, top, 230.0, 104.0)]

## Die Säule der Tafel unter einem Punkt, -1 = keine.
func hand_at(at: Vector2) -> int:
	if _open < 1.0 or not PANEL.has_point(at) or at.x < COLUMNS.position.x or at.x >= COLUMNS.end.x:
		return -1
	var stage := shown_stage()
	var i := int((at.x - COLUMNS.position.x) / COLUMNS.size.x * float(_columns_of(stage)))
	return i if i < (stage["hands"] as Array).size() else -1

## Steht der Zeiger auf der Scheibe des geschlossenen Rads?
func on_disc(at: Vector2) -> bool:
	return _open <= 0.0 and float(hit(at)["radius"]) < _span(DISC)

static func at_angle(middle: Vector2, radius: float, angle: float) -> Vector2:
	return middle + Vector2.from_angle(angle) * radius

func _span(which: int) -> float:
	return lerpf(SHUT[which], WIDE_OPEN[which], _open)

func _middle() -> Vector2:
	return Vector2(MID, _span(HUB_Y))

## Wo ein Viertel beginnt; das oben stehende reicht von links oben bis rechts oben.
func _start_of(quarter: int) -> float:
	return -TURN * 1.5 + (float(quarter) - _turn) * TURN

# --- Malen ---

func _draw() -> void:
	if size.x < 40.0 or _stages.is_empty():
		return
	_scale(true)
	fade = 1.0
	_ticks()
	for quarter in Stage.QUARTERS:
		_quarter(quarter)
	_seam()
	_disc()
	_corners()
	var opened := clampf((_open - 0.45) / 0.5, 0.0, 1.0)
	if opened > 0.0:
		fade = opened
		for stage in _stages:
			_rays(stage)
		fade = opened * (1.0 - clampf(absf(_turn - float(_viewed())) * 3.4, 0.0, 1.0))
		_panel(shown_stage())
		fade = opened
		_tab()
	fade = 1.0
	_scale(false)

func _scale(on: bool) -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * (size.x / WIDE if on else 1.0))

## Schrift in Einheiten der Seite, scharf in echten Pixeln gesetzt.
func _write(at: Vector2, text: String, font_size: float, color: Color, align := 0, room := 0.0, halo := false) -> void:
	var k := size.x / WIDE
	_scale(false)
	_text(at * k, text, font_size * k, color, align, room * k, 14.0 * k if halo else 0.0)
	_scale(true)

func _low() -> float:
	return size.y / (size.x / WIDE)

## Ein Bogenfeld ohne Rand.
func _band(inner: float, outer: float, from: float, to: float, color: Color) -> void:
	if to - from < 0.002 or outer - inner < 0.5:
		return
	draw_arc(_middle(), (inner + outer) * 0.5, from, to, maxi(3, ceili((to - from) * outer / 12.0)), _tint(color), outer - inner)

static func band_outline(middle: Vector2, inner: float, outer: float, from: float, to: float, gap: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var steps := maxi(3, ceili((to - from) * outer / 12.0))
	for i in steps + 1:
		out.append(at_angle(middle, outer, lerpf(from + gap / outer, to - gap / outer, float(i) / float(steps))))
	for i in steps + 1:
		out.append(at_angle(middle, inner, lerpf(to - gap / inner, from + gap / inner, float(i) / float(steps))))
	return out

func _frame(inner: float, outer: float, from: float, to: float, color: Color, width: float, dashed := false) -> void:
	var line := band_outline(_middle(), inner, outer, from, to, GAP)
	if dashed:
		_dashed(line, color, width, 12.0)
		return
	line.append(line[0])
	draw_polyline(line, _tint(color), width, true)

func _ticks() -> void:
	var middle := _middle()
	for i in 72:
		var angle := float(i) * TURN / 18.0 - _turn * TURN
		var from := at_angle(middle, _span(RIM_OUT) + 6.0, angle)
		if from.y < _low():
			draw_line(from, at_angle(middle, _span(RIM_OUT) + 13.0, angle), RIM.darkened(0.2), 3.0, true)

static func state_color(state: String) -> Color:
	match state:
		StageText.STAGE_DONE:
			return StageBarsView.CYAN
		StageText.STAGE_NOW, StageText.STAGE_NEXT:
			return StageBarsView.GOLD
	return HubPainter.RIM

func _quarter(quarter: int) -> void:
	var from := _start_of(quarter)
	var middle := _middle()
	# Das offene Rad taucht unter die Seite: was ganz unten liegt, wird nicht gemalt.
	if minf(at_angle(middle, _span(RIM_OUT), from).y, at_angle(middle, _span(RIM_OUT), from + TURN).y) > _low() + 40.0 \
			and absf(float(quarter) - _turn) > 0.5:
		return
	var plate: Dictionary = _quarters[quarter]
	var ground := HOT if _hot and quarter == _viewed() else PAGE
	for i in Stage.STAGES_PER_GOAL:
		_sector(_stages[quarter * Stage.STAGES_PER_GOAL + i], from + EDGE + SECTOR * float(i), ground)
	var a := from + EDGE
	var b := from + TURN - EDGE
	var state: String = plate["state"]
	var tint := state_color(state)
	var inner := _span(RING_IN)
	var outer := _span(RING_OUT)
	_band(inner, outer, a + GAP / outer, b - GAP / outer, ground)
	if state == "done":
		_band(inner, outer, a + GAP / outer, b - GAP / outer, StageBarsView.CYAN)
	elif state == "now":
		_band(inner, outer, a, lerpf(a, b, float(_progress["after"])), Color(StageBarsView.GOLD, 0.35))
		_band(inner, outer, a, lerpf(a, b, float(_progress["now"])), NOW_FILL)
		tint = StageText.tone_color(String(_goal["tone"]))
	_frame(inner, outer, a, b, tint, 2.0 if state == "ahead" else 4.0)
	var at := at_angle(middle, (inner + outer) * 0.5 + 3.0, from + TURN * 0.5)
	if at.y < _low():
		var aside := absf(cos(from + TURN * 0.5))
		var font := lerpf(lerpf(46.0, 35.0, aside), 62.0, _open)
		_write(at + Vector2(0.0, font * 0.36), _quarter_text(quarter), font,
			PAGE if state == "done" else (StageBarsView.INK if state == "now" else StageBarsView.MUTED), 1, 0.0, state == "now")

func _quarter_text(quarter: int) -> String:
	var plate: Dictionary = _quarters[quarter]
	return "+%d" % int(plate["levels"]) if plate["state"] == "done" else "%d/%d" % [int(plate["levels"]), int(plate["target"])]

func _sector(stage: Dictionary, from: float, ground: Color) -> void:
	var state: String = stage["state"]
	var levels := int(stage["levels"])
	var inner := _span(RIM_IN)
	var outer := _span(RIM_OUT)
	var to := from + SECTOR
	var picked: bool = _open > 0.5 and stage["number"] == shown_stage()["number"]
	_band(inner, outer, from + GAP / outer, to - GAP / outer, ground)
	if levels > 0:
		_band(inner, inner + (outer - inner) * minf(1.0, float(levels) / SECTOR_FULL), from + GAP / inner, to - GAP / inner,
			NOW_FILL if state == StageText.STAGE_NOW else DONE_FILL)
	var ahead := state == StageText.STAGE_AHEAD
	_frame(inner, outer, from, to, StageBarsView.MUTED if picked and ahead else state_color(state),
		7.0 if picked else (2.0 if ahead else 4.0), state == StageText.STAGE_NEXT)
	var at := at_angle(_middle(), (inner + outer) * 0.5 + lerpf(8.0, 0.0, _open), from + SECTOR * 0.5)
	if at.y > _low():
		return
	var soft := StageBarsView.GOLD if state == StageText.STAGE_NEXT else StageBarsView.MUTED
	if levels >= 0:
		var font := lerpf(56.0, 82.0, _open)
		_write(at + Vector2(0.0, font * 0.36), "+%d" % levels, font, StageBarsView.INK, 1, 0.0, true)
	elif bool(stage["goal"]):
		_flag(at + Vector2(-lerpf(14.0, 20.0, _open), lerpf(22.0, 32.0, _open)), lerpf(44.0, 64.0, _open), soft)
	else:
		_write(at + Vector2(0.0, 12.0), str(int(stage["number"])), lerpf(34.0, 46.0, _open), soft, 1)

func _flag(foot: Vector2, high: float, color: Color) -> void:
	draw_line(foot, foot - Vector2(0.0, high), _tint(color), high * 0.11, true)
	var top := foot - Vector2(0.0, high)
	draw_colored_polygon(PackedVector2Array([top, top + Vector2(0.72, 0.0) * high, top + Vector2(0.52, 0.27) * high,
		top + Vector2(0.72, 0.54) * high, top + Vector2(0.0, 0.54) * high]), _tint(color))

## Hier beginnt und endet der Lauf.
func _seam() -> void:
	var angle := _start_of(0)
	var from := at_angle(_middle(), _span(RING_IN) - 4.0, angle)
	var to := at_angle(_middle(), _span(RIM_OUT) + 20.0, angle)
	draw_line(from, to, GROUND, 20.0)
	draw_line(from, to, SEAM, 7.0, true)
	draw_circle(to, 11.0, SEAM, true, -1.0, true)

func _disc() -> void:
	var middle := _middle()
	var radius := _span(DISC)
	draw_circle(middle, radius, PAGE, true, -1.0, true)
	draw_arc(middle, radius, 0.0, TAU, 96, RIM, 3.0, true)
	var tone := String(_run["tone"])
	var tint := StageBarsView.CYAN if tone == StageText.TONE_CALM else StageText.tone_color(tone)
	draw_arc(middle, radius - 16.0, 0.0, TAU, 96, RIM.darkened(0.5), 14.0, true)
	for part: Array in [["after", Color(StageBarsView.GOLD, 0.6)], ["now", tint]]:
		if float(_run[part[0]]) > 0.002:
			draw_arc(middle, radius - 16.0, -TURN, -TURN + TAU * float(_run[part[0]]), 96, part[1], 14.0, true)
	fade = clampf(1.0 - _open * 3.0, 0.0, 1.0)
	if fade > 0.0:
		var stage := _stages[_now * Stage.STAGES_PER_GOAL + _stage_now]
		var live: bool = stage["state"] == StageText.STAGE_NOW
		_write(middle - Vector2(0.0, 104.0 if live else 48.0), "Lauf", 36.0, StageBarsView.MUTED, 1)
		_write(middle + Vector2(0.0, -28.0 if live else 46.0), String(_run["text"]), 78.0 if live else 96.0, StageText.tone_color(tone), 1, radius * 1.5)
		if live:
			_columns(MINI, stage, false)
		_chevron(middle - Vector2(0.0, _span(RING_IN) + 6.0), 11.0, true, StageBarsView.INK)
	fade = clampf(_open * 3.0 - 2.0, 0.0, 1.0)
	if fade > 0.0:
		_chevron(middle - Vector2(0.0, radius - 62.0), 22.0, false, StageBarsView.GOLD)
	fade = 1.0

func _chevron(at: Vector2, reach: float, up: bool, color: Color) -> void:
	var way := reach * (-0.5 if up else 0.5)
	draw_polyline(PackedVector2Array([at + Vector2(-reach, -way), at + Vector2(0.0, way), at + Vector2(reach, -way)]), _tint(color), reach * 0.42, true)

## Links das gezeigte Viertel, rechts der Lauf.
func _corners() -> void:
	var y := lerpf(CORNER_SHUT, CORNER_OPEN, _open)
	var viewed := _viewed()
	var tint := StageBarsView.CYAN if viewed < _now else StageBarsView.MUTED
	if _quarters[viewed]["state"] == "now":
		tint = StageText.tone_color(String(_goal["tone"]))
	_write(Vector2(44.0, y), _quarter_text(viewed), CORNER_FONT, tint)
	_write(Vector2(44.0, y + 40.0), "Viertel %d" % (viewed + 1), WORD_FONT, StageBarsView.INK)
	_write(Vector2(1006.0, y), String(_run["text"]), RUN_FONT, StageText.tone_color(String(_run["tone"])), 2, 230.0)
	_write(Vector2(1006.0, y + 40.0), "Lauf", WORD_FONT, StageBarsView.INK, 2)

func _tab() -> void:
	var rect := tab_rect()
	if not rect.has_area():
		return
	_box(rect, StageBarsView.GOLD, StageBarsView.GOLD, 1.0, 14.0)
	_write(Vector2(rect.get_center().x, rect.position.y + 54.0), str(_now + 1), 44.0, PAGE, 1)
	var way := 10.0 if rect.position.x > 0.0 else -10.0
	var at := Vector2(rect.get_center().x, rect.position.y + 96.0)
	draw_polyline(PackedVector2Array([at + Vector2(-way, -18.0), at + Vector2(way, 0.0), at + Vector2(-way, 18.0)]), _tint(PAGE), 8.0, true)

# --- Hände ---

static func _columns_of(stage: Dictionary) -> int:
	var played := (stage["hands"] as Array).size() + (1 if float(stage["ghost"]) >= 0.0 else 0)
	return maxi(StageText.stage_hands(), played + int(stage["left"]))

static func _top_of(stage: Dictionary) -> float:
	var most := float(stage["ghost"])
	for hand: Dictionary in stage["hands"]:
		most = maxf(most, float(hand["points"]))
	return scale_top(most, float(stage["need"]))

## Der Wert am oberen Rand einer Säulenreihe: die Linie bleibt zwischen NEED_LEAST und NEED_MOST der Höhe.
static func scale_top(most: float, need: float) -> float:
	if need <= 0.0 or is_inf(need):
		return maxf(most, 1.0)
	return clampf(most, need / NEED_MOST, need / NEED_LEAST)

static func column_share(value: float, top: float) -> float:
	return 1.0 if is_inf(value) else clampf(value / top, 0.0, 1.0)

static func _hand_color(stage: Dictionary, hand: Dictionary) -> Color:
	var live: bool = stage["state"] == StageText.STAGE_NOW
	if int(hand["bar"]) != Stage.CENTER:
		return NOW_SIDE if live else DONE_SIDE
	return StageBarsView.GOLD if live else StageBarsView.CYAN

## Die Krone: jede Hand ein Strahl über ihrer Etappe.
func _rays(stage: Dictionary) -> void:
	var from := _start_of(stage["quarter"]) + EDGE + SECTOR * float((int(stage["number"]) - 1) % Stage.STAGES_PER_GOAL) + 0.012
	var middle := _middle()
	var foot := _span(RIM_OUT) + RAY_FROM
	if at_angle(middle, foot + RAY_HIGH, from + SECTOR * 0.5).y > _low() + 80.0:
		return
	var count := _columns_of(stage)
	var each := (SECTOR - 0.024) / float(count)
	var hands: Array = stage["hands"]
	var top := _top_of(stage)
	var state: String = stage["state"]
	for i in count:
		var a := from + each * float(i)
		if i >= hands.size():
			if state == StageText.STAGE_AHEAD:
				draw_circle(at_angle(middle, foot + 10.0, a + each * 0.5), 4.0, _tint(RIM), true, -1.0, true)
			elif state == StageText.STAGE_NEXT:
				_frame(foot, foot + RAY_HIGH, a, a + each, StageBarsView.GOLD, 2.0, true)
			elif state == StageText.STAGE_NOW:
				_frame(foot, foot + RAY_HIGH, a, a + each, NOW_FILL.darkened(0.2), 2.0)
			continue
		if bool(hands[i]["fumble"]):
			_cross(at_angle(middle, foot + 18.0, a + each * 0.5), 11.0, 6.0)
			continue
		_band(foot, foot + maxf(8.0, column_share(float(hands[i]["points"]), top) * RAY_HIGH), a + 4.0 / foot, a + each - 4.0 / foot, _hand_color(stage, hands[i]))

func _panel(stage: Dictionary) -> void:
	if fade <= 0.0 or stage.is_empty():
		return
	var state: String = stage["state"]
	var ahead := state == StageText.STAGE_AHEAD
	var tint := StageBarsView.MUTED if ahead else state_color(state)
	var ground: Color = {StageText.STAGE_NOW: Color("#2b2612"), StageText.STAGE_DONE: Color("#0f2a3c")}.get(state, PAGE)
	_box(PANEL, ground, state_color(state), 2.0 if ahead else 4.0, 14.0)
	_write(PANEL.position + Vector2(28.0, 54.0), "Etappe %d" % int(stage["number"]), 36.0, StageBarsView.INK)
	var levels := int(stage["levels"])
	if levels >= 0:
		_write(PANEL.position + Vector2(28.0, 182.0), "+%d" % levels, 120.0, tint, 0, 200.0)
	elif bool(stage["goal"]):
		_flag(PANEL.position + Vector2(36.0, 172.0), 86.0, tint)
	if bool(stage["goal"]) and int(stage["missing"]) > 0:
		_write(PANEL.position + Vector2(28.0, 236.0), "noch %d" % int(stage["missing"]), 40.0, tint, 0, 200.0)
	if levels < 0:
		_write(Vector2(PANEL.position.x + 28.0, PANEL.end.y - 24.0), "Kosten ×%s" % BigNumber.decimal(float(stage["factor"]), 2), 32.0, StageBarsView.MUTED, 0, 210.0)
	_columns(COLUMNS, stage, true)

## Je Hand eine Säule gegen die Linie, die jede bis zum Viertelziel schaffen muß; ein Fumble ist ein rotes Kreuz, leer, was noch
## zu spielen ist, durchscheinend die gezeigte Hand. detailed: dazu Punkte, Level und das Zeichen ihres Balkens.
func _columns(area: Rect2, stage: Dictionary, detailed: bool) -> void:
	var count := _columns_of(stage)
	var each := area.size.x / float(count)
	var gap := COLUMN_GAP if detailed else 6.0
	var head := VALUE_HIGH if detailed else 0.0
	var high := area.size.y - head
	var hands: Array = stage["hands"]
	var ghost := float(stage["ghost"])
	var top := _top_of(stage)
	var state: String = stage["state"]
	var need := float(stage["need"])
	var values: Array[Array] = []
	for i in count:
		var column := Rect2(area.position.x + each * float(i) + gap * 0.5, area.position.y + head, each - gap, high)
		var x := column.get_center().x
		var live := i == hands.size() and ghost >= 0.0
		if i >= hands.size() and not live:
			if state == StageText.STAGE_NEXT:
				_dashed(PackedVector2Array([column.position, column.position + Vector2(column.size.x, 0.0), column.end, column.position + Vector2(0.0, high)]),
					StageBarsView.GOLD, 2.0, 12.0)
			elif state != StageText.STAGE_DONE:
				_box(column, Color(PAGE, 0.4), NOW_FILL.darkened(0.2) if state == StageText.STAGE_NOW and detailed else RIM, 2.0, 6.0)
			continue
		if not live and bool(hands[i]["fumble"]):
			_cross(Vector2(x, column.end.y - column.size.x * 0.5), minf(column.size.x * 0.28, 20.0), 7.0 if detailed else 6.0)
			continue
		var value := ghost if live else float(hands[i]["points"])
		var levels := 0 if live else int(hands[i]["levels"])
		var tall := maxf(column_share(value, top) * high, 50.0 if detailed and levels > 0 else 6.0)
		var bar := Rect2(column.position.x, column.end.y - tall, column.size.x, tall)
		var color := StageBarsView.GOLD if live else _hand_color(stage, hands[i])
		if not detailed and not live:
			color = StageBarsView.CYAN if value >= need else StageBarsView.CYAN.lerp(PAGE, 0.55)
		_box(bar, Color(color, 0.35 if live else 1.0), color, 2.0, 6.0)
		if not detailed:
			continue
		values.append([Vector2(x, bar.position.y - 10.0), BigNumber.short(value)])
		if levels > 0:
			_write(Vector2(x, column.end.y - 14.0), "+%d" % levels, 36.0, PAGE, 1, column.size.x - 6.0)
		if not live:
			_mark(int(hands[i]["bar"]), Vector2(x, MARK_Y), 20.0, color if int(hands[i]["bar"]) == Stage.CENTER else StageBarsView.MUTED)
	if need > 0.0:
		var y := area.end.y - column_share(need, top) * high
		draw_dashed_line(Vector2(area.position.x, y), Vector2(area.end.x, y), _tint(StageBarsView.GOLD), 4.0 if detailed else 3.0, 13.0 if detailed else 9.0)
	for value in values:  # nach der Linie, sonst streicht sie die Zahlen
		_write(value[0], value[1], 30.0, StageBarsView.INK, 1, each - 4.0, true)

## Das Zeichen eines Balkens: Mitte ein Punkt, Menge ein Stapel, Seltenheit eine Raute.
func _mark(bar: int, at: Vector2, reach: float, color: Color) -> void:
	match bar:
		Stage.CENTER:
			draw_circle(at, reach * 0.42, _tint(color), true, -1.0, true)
		Stage.AMOUNT:
			for y: float in [-0.45, 0.08]:
				draw_rect(Rect2(at + Vector2(-0.45, y) * reach, Vector2(0.9, 0.36) * reach), _tint(color))
		Stage.RARITY:
			draw_colored_polygon(PackedVector2Array([at - Vector2(0.0, reach * 0.55), at + Vector2(reach * 0.5, 0.0), at + Vector2(0.0, reach * 0.55),
				at - Vector2(reach * 0.5, 0.0)]), _tint(color))
