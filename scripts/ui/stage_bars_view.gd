class_name StageBarsView
extends Control
## Die DREI BALKEN der Etappe über der Grube, ein Fenster über drei gleich hohen Rahmen; der mittlere ist
## so breit wie der Hub und trägt an den Flanken BASIS und MULT (PitScoreView des TableScreen).
## Sammelphase: je Balken drei Abschnitte mit Lohn. Kampf: je gerufenem Boss EIN ungeteilter roter Balken.
## Malt nur GameRun.stage_state() und die Vorschau (preview_assign) je Balken.

signal bar_chosen(index: int)

## Grundriß in Welt-Einheiten.
const FRAME_HIGH := 6.03
const SIDE_WIDE := 21.33
const FRAME_GAP := 1.07
## Luft zwischen den Rahmen und dem Loch der Grube.
const PIT_AIR := 2.4
const BAR_WIDE := 18.67
const COUNTER_INSET := 2.35

## Zeichenmaße in Pixeln eines Rahmens der Höhe DRAW_HIGH.
const DRAW_HIGH := 226.0
const TITLE_Y := 46.0
const TITLE_FONT := 38
const TITLE_ROOM := 330.0
const NUMBER_FONT := 42
const BAR_Y := 60.0
const BAR_HIGH := 66.0
const SEGMENT_GAP := 10.0
const FILL_INSET := 7.0
const LABEL_Y := 162.0
const LABEL_FONT := 32
const RULE_Y := 170.0
const RULE_FONT := 34
const FOOT_Y := 208.0
const FOOT_FONT := 32
const OUTLINE := 8
const HATCH_STEP := 24.0
const HATCH_SLANT := 18.0

const INK := Color(0.96, 0.97, 1.0)
const MUTED := Color(0.62, 0.66, 0.78)
const CYAN := Color("#8be9fd")
const GOLD := Color("#ffd319")
const RED := Color("#ff5555")
const GREEN := Color("#50fa7b")
const DARK := Color(0.35, 0.36, 0.42)
const SEGMENT_FILLS: Array[Color] = [Color("#2bb8d6"), Color("#4f7dff"), Color("#ffb020")]
const GROUND := Color("#1a1836")
const GROUND_FIGHT := Color("#33101d")
const GROUND_OFF := Color("#101018")
const WELL := Color(0.02, 0.02, 0.05)
const GHOST := Color(1.0, 0.95, 0.6, 0.38)
const GHOST_LINE := Color(1.0, 0.92, 0.45, 0.85)
const LOSS_GHOST := Color(1.0, 0.35, 0.3, 0.3)
const LOSS_LINE := Color(1.0, 0.4, 0.35, 0.9)

const FILL_TIME := 0.7
const FLASH_TIME := 0.6

const MODE_BAR := "bar"
const MODE_FIGHT := "fight"
const MODE_OFF := "off"

## Rahmen in Koordinaten des Elternteils.
var frames: Array[Rect2] = []
var _state: Dictionary = {}
var _previews: Array[Dictionary] = [{}, {}, {}]
var _hovered := -1
var _offered := false
## Gemalter Punktestand je Balken; das Ziel steht im Zustand.
var _drawn: Array[float] = [0.0, 0.0, 0.0]
var _flash: Array[float] = [0.0, 0.0, 0.0]
var _fill_tween: Tween
var _flash_tween: Tween

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

## Rein: Rahmen und Zähler-Mitten aus dem Loch der Grube, der Breite des Hubs und dem Maßstab.
static func layout(pit: Rect2, hub_width: float, ppw: float) -> Dictionary:
	var high := FRAME_HIGH * ppw
	var top := pit.position.y - PIT_AIR * ppw - high
	var cx := pit.get_center().x
	var mid := Rect2(cx - hub_width * 0.5, top, hub_width, high)
	var side := Vector2(SIDE_WIDE * ppw, high)
	var gap := FRAME_GAP * ppw
	var row := Vector2(0.0, high * 0.55)
	return {"frames": [Rect2(Vector2(mid.position.x - gap - side.x, top), side), mid, Rect2(Vector2(mid.end.x + gap, top), side)],
		"base": mid.position + row + Vector2(COUNTER_INSET * ppw, 0.0),
		"mult": Vector2(mid.end.x, top) + row - Vector2(COUNTER_INSET * ppw, 0.0)}

func place(rects: Array) -> void:
	frames.assign(rects)
	var all := frames[0].merge(frames[2])
	position = all.position
	size = all.size
	queue_redraw()

## Der EINE Schreiber: der Endstand steht sofort, die Füllung läuft ihm nach.
func seat(state: Dictionary, hard := false) -> void:
	var was := _state
	_state = state.duplicate(true)
	var bars := bar_count()
	var fresh: bool = bars == 0 or _bars_of(was) == 0 or was.get("number", 0) != _state.get("number", 0) \
		or bool(was.get("endless", false)) != bool(_state.get("endless", false))
	var from := _drawn.duplicate()
	var moves := false
	for i in _drawn.size():
		var goal := target_points(_state, i)
		# Mit dem Ruf beginnt der Boss-Balken leer.
		if mode_of(was, i) != mode_of(_state, i):
			from[i] = 0.0
		moves = moves or not is_equal_approx(from[i], goal)
		if not fresh and _full_count(_state, i) > _full_count(was, i):
			_flash[i] = 1.0
	if hard or fresh or not is_inside_tree():
		settle_hard()
		return
	if moves:
		_kill(_fill_tween)
		_drawn.assign(from)
		_fill_tween = create_tween()
		_fill_tween.tween_method(func(t: float) -> void:
			for i in _drawn.size():
				_drawn[i] = lerpf(from[i], target_points(_state, i), t)
			queue_redraw(), 0.0, 1.0, FILL_TIME).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	if _flash.max() > 0.0:
		_kill(_flash_tween)
		var lit := _flash.duplicate()
		_flash_tween = create_tween()
		_flash_tween.tween_method(func(t: float) -> void:
			for i in _flash.size():
				_flash[i] = lit[i] * (1.0 - t)
			queue_redraw(), 0.0, 1.0, FLASH_TIME).set_delay(FILL_TIME * 0.6)
	queue_redraw()

func settle_hard() -> void:
	_kill(_fill_tween)
	_kill(_flash_tween)
	for i in _drawn.size():
		_drawn[i] = target_points(_state, i)
		_flash[i] = 0.0
	queue_redraw()

func filling() -> bool:
	return _fill_tween != null and _fill_tween.is_valid() and _fill_tween.is_running()

func _kill(tween: Tween) -> void:
	if tween != null and tween.is_valid():
		tween.kill()

## Bietet die liegenden Punkte an: je Balken das Ergebnis von preview_assign ({} = nicht wählbar).
## Leer = nichts zu verteilen.
func offer(previews: Array) -> void:
	var next: Array[Dictionary] = [{}, {}, {}]
	for i in mini(previews.size(), next.size()):
		next[i] = previews[i]
	_offered = next.any(func(p: Dictionary) -> bool: return not p.is_empty())
	_previews = next
	if not _offered:
		_hovered = -1
	queue_redraw()

func offers() -> bool:
	return _offered

func preview_of(i: int) -> Dictionary:
	return _previews[i] if i >= 0 and i < _previews.size() else {}

## Der wählbare Balken unter dem Display-Pixel, -1 = keiner.
func hit_at(pixel: Vector2) -> int:
	var i := frame_at(pixel)
	return i if i >= 0 and not _previews[i].is_empty() else -1

func frame_at(pixel: Vector2) -> int:
	if visible:
		for i in frames.size():
			if frames[i].has_point(pixel):
				return i
	return -1

## Was unter dem Display-Pixel steht: Vector2i(Balken, Abschnitt), Abschnitt Stage.SECTIONS = der Boss;
## (-1, -1) = nichts.
func part_at(pixel: Vector2) -> Vector2i:
	var i := frame_at(pixel)
	var mode := mode_of(_state, i) if i >= 0 else MODE_OFF
	if mode == MODE_OFF:
		return Vector2i(-1, -1)
	var frame := frames[i]
	var u := frame.size.y / DRAW_HIGH
	if mode == MODE_FIGHT or pixel.y > frame.position.y + (LABEL_Y + 10.0) * u:
		return Vector2i(i, Stage.SECTIONS)
	var wide := BAR_WIDE / FRAME_HIGH * frame.size.y
	var x := (pixel.x - frame.get_center().x) / wide + 0.5
	if x < 0.0 or x >= 1.0 or pixel.y < frame.position.y + BAR_Y * u:
		return Vector2i(-1, -1)
	return Vector2i(i, int(x * Stage.SECTIONS))

func set_hovered(i: int) -> void:
	var next := i if i >= 0 and i < _previews.size() and not _previews[i].is_empty() else -1
	if next == _hovered:
		return
	_hovered = next
	queue_redraw()

func hovered() -> int:
	return _hovered

## Ein Klick auf einen wählbaren Balken meldet ihn; true = verbraucht.
func click_at(pixel: Vector2) -> bool:
	var i := hit_at(pixel)
	if i < 0:
		return false
	bar_chosen.emit(i)
	return true

# --- Zustand (rein) ---------------------------------------------------------------

func bar_count() -> int:
	return _bars_of(_state)

static func _bars_of(state: Dictionary) -> int:
	return (state.get("bars", []) as Array).size()

## Zustände gerufener Bosse.
const CALLED: Array[String] = [Stage.BOSS_STANDING, Stage.BOSS_BEATEN, Stage.BOSS_ESCAPED]

static func mode_of(state: Dictionary, i: int) -> String:
	if i >= _bars_of(state):
		return MODE_OFF
	var boss: String = state["bars"][i]["boss"]["state"]
	match String(state.get("phase", "")):
		"bars":
			return MODE_BAR
		"fight", "won":
			return MODE_FIGHT if boss in CALLED else MODE_OFF
		"lost":
			return MODE_FIGHT if boss in CALLED else MODE_BAR
	return MODE_OFF

static func target_points(state: Dictionary, i: int) -> float:
	match mode_of(state, i):
		MODE_BAR:
			return float(state["bars"][i]["points"])
		MODE_FIGHT:
			return float(state["bars"][i]["boss"]["points"])
	return 0.0

static func _full_count(state: Dictionary, i: int) -> int:
	match mode_of(state, i):
		MODE_BAR:
			return int(state["bars"][i]["sections_filled"])
		MODE_FIGHT:
			return 1 if state["bars"][i]["boss"]["state"] == Stage.BOSS_BEATEN else 0
	return 0

## Was Balken i zeigt: {mode, title, number, points, goal, beaten, escaped, gain (Vorschau), loses, labels:
## [{text, tint, paid, reached}], lines: [[Text, Farbe]]}.
static func bar_model(state: Dictionary, i: int, preview := {}) -> Dictionary:
	var mode := mode_of(state, i)
	var out := {"mode": mode, "title": StageText.bar_title(i).to_upper(), "number": "", "points": 0.0, "goal": 1.0,
		"beaten": false, "escaped": false, "gain": 0.0, "loses": false, "labels": [], "lines": []}
	if mode == MODE_OFF:
		if String(state.get("phase", "")) in ["fight", "won"]:
			out["lines"] = [["", MUTED], ["kein Boss gerufen", MUTED]]
		return out
	var bar: Dictionary = state["bars"][i]
	var boss: Dictionary = bar["boss"]
	var source := boss if mode == MODE_FIGHT else bar
	out["points"] = float(source["points"])
	out["goal"] = maxf(float(source["goal"]), 1.0)
	out["number"] = "%s / %s" % [StageText.points(out["points"]), StageText.points(out["goal"])]
	if not preview.is_empty():
		out["gain"] = float(preview["receipt"]["added"])
		out["loses"] = StageText.loses(preview)
	if mode == MODE_FIGHT:
		out["title"] = StageText.boss_name(state, i).to_upper()
		out["beaten"] = boss["state"] == Stage.BOSS_BEATEN
		if out["beaten"]:
			out["number"] = StageText.BEATEN_WORD
			out["points"] = out["goal"]
		out["escaped"] = boss["state"] == Stage.BOSS_ESCAPED
		if out["escaped"]:
			out["number"] = StageText.ESCAPED_WORD
		var foot := StageText.fight_foot(state, i, preview)
		out["lines"] = [[foot[0], MUTED if out["beaten"] or out["escaped"] else INK], [foot[1], StageText.tone_color(foot[2])]]
		return out
	var filled := int(bar["sections_filled"])
	var fresh: Array = preview["receipt"]["sections"] if not preview.is_empty() else []
	for k in Stage.SECTIONS:
		var reward: Dictionary = bar["rewards"][k]
		out["labels"].append({"text": StageText.section_label(bar, k), "paid": k < filled, "reached": k in fresh,
			"tint": StageText.reward_tint(reward, INK)})
	var foot := StageText.bar_foot(state, i, preview)
	var tint := StageText.tone_color(foot[1])
	if preview.is_empty() and foot[1] == StageText.TONE_CALM:
		tint = RED.lightened(0.25)
	out["lines"] = [[foot[0], tint]]
	return out

func model(i: int) -> Dictionary:
	return bar_model(_state, i, _previews[i])

# --- Bild -------------------------------------------------------------------------

func _draw() -> void:
	for i in frames.size():
		_draw_bar(i, Rect2(frames[i].position - position, frames[i].size))

func _draw_bar(i: int, frame: Rect2) -> void:
	var m := bar_model(_state, i, _previews[i])
	var u := frame.size.y / DRAW_HIGH
	var fight: bool = m["mode"] == MODE_FIGHT
	var off: bool = m["mode"] == MODE_OFF
	var beaten: bool = m["beaten"]
	draw_rect(frame, GROUND_OFF if off else (GROUND_FIGHT if fight else GROUND))
	var main := DARK if off or m["escaped"] else (GREEN if beaten else (RED if fight else CYAN))
	var wide := BAR_WIDE / FRAME_HIGH * frame.size.y
	var x := frame.get_center().x - wide * 0.5
	var y := frame.position.y
	var goal := float(m["goal"])
	var shown := minf(_drawn[i], goal)
	_text(Vector2(x, y + TITLE_Y * u), m["title"], int(TITLE_FONT * u), main, 0, TITLE_ROOM * u)
	_text(Vector2(x + wide, y + TITLE_Y * u), m["number"], int(NUMBER_FONT * u), GREEN if beaten else INK, 2, wide * 0.5)
	var parts := 1 if fight else Stage.SECTIONS
	var gap := SEGMENT_GAP * u
	var part_wide := (wide - gap * (parts - 1)) / parts
	var pick := _hovered == i
	for k in parts:
		var well := Rect2(x + k * (part_wide + gap), y + BAR_Y * u, part_wide, BAR_HIGH * u)
		var edge := main
		if pick:
			edge = RED if m["loses"] else GOLD
		elif _offered and not _previews[i].is_empty():
			edge = GOLD.lerp(main, 0.35)
		_well(well, edge, int((5.0 if pick else 3.0) * u), int(9.0 * u))
		if off:
			continue
		var inner := well.grow(-FILL_INSET * u)
		var lo := goal / parts * k
		var span := goal / parts
		var share := clampf((shown - lo) / span, 0.0, 1.0)
		var tint: Color = (GREEN if beaten else RED) if fight else SEGMENT_FILLS[k]
		if share >= 1.0:
			tint = tint * 1.25
		tint = tint.lerp(Color(2.2, 2.2, 2.0), _flash[i] * 0.7)
		if share > 0.0:
			draw_rect(Rect2(inner.position, Vector2(inner.size.x * share, inner.size.y)), tint)
		var reach := clampf((shown + float(m["gain"]) - lo) / span, 0.0, 1.0)
		if reach > share:
			_ghost(Rect2(inner.position + Vector2(inner.size.x * share, 0.0),
				Vector2(inner.size.x * (reach - share), inner.size.y)), u, m["loses"])
		if not fight:
			var label: Dictionary = m["labels"][k]
			var ink := GREEN if label["paid"] else (GOLD if label["reached"] else label["tint"] as Color)
			var at := Vector2(well.get_center().x, y + LABEL_Y * u)
			_text(at, label["text"], int(LABEL_FONT * u), ink, 1, part_wide - 4.0 * u, label["paid"])
	var lines: Array = m["lines"]
	var mid := frame.get_center().x
	if lines.size() == 1:
		_text(Vector2(mid, y + FOOT_Y * u), lines[0][0], int(FOOT_FONT * u), lines[0][1], 1, wide)
	elif lines.size() == 2:
		_text(Vector2(mid, y + RULE_Y * u), lines[0][0], int(RULE_FONT * u), lines[0][1], 1, wide)
		_text(Vector2(mid, y + (FOOT_Y + 2.0) * u), lines[1][0], int(FOOT_FONT * u), lines[1][1], 1, wide)

func _well(rect: Rect2, edge: Color, width: int, radius: int) -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = WELL
	box.border_color = edge
	box.set_border_width_all(maxi(width, 1))
	box.set_corner_radius_all(radius)
	draw_style_box(box, rect)

func _ghost(rect: Rect2, u: float, loss: bool) -> void:
	draw_rect(rect, LOSS_GHOST if loss else GHOST)
	var x := rect.position.x + 6.0 * u
	while x < rect.end.x - 4.0 * u:
		var top := minf(x + HATCH_SLANT * u, rect.end.x)
		var rise := (top - x) / (HATCH_SLANT * u)
		draw_line(Vector2(x, rect.end.y), Vector2(top, rect.end.y - rect.size.y * rise), LOSS_LINE if loss else GHOST_LINE, 4.0 * u)
		x += HATCH_STEP * u

## align 0 links, 1 mittig, 2 rechts; room > 0 schrumpft die Schrift hinein. check = gemalter Haken davor.
func _text(at: Vector2, text: String, px: int, color: Color, align := 0, room := 0.0, check := false) -> void:
	if text == "":
		return
	var font := get_theme_default_font()
	var mark := 0.9 if check else 0.0
	var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x + mark * px
	while room > 0.0 and wide > room and px > 12:
		px -= 1
		wide = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x + mark * px
	var x := at.x - (wide * 0.5 if align == 1 else (wide if align == 2 else 0.0))
	if check:
		draw_polyline(PackedVector2Array([Vector2(x, at.y - px * 0.34), Vector2(x + px * 0.24, at.y - px * 0.08),
			Vector2(x + px * 0.66, at.y - px * 0.66)]), color, maxf(2.0, px * 0.13), true)
		x += mark * px
	draw_string_outline(font, Vector2(x, at.y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, OUTLINE, Color(0, 0, 0, 0.75))
	draw_string(font, Vector2(x, at.y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, color)
