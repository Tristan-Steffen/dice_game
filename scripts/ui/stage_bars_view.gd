class_name StageBarsView
extends Control
## Die DREI endlosen BALKEN der Etappe über der Grube, ein Fenster über drei gleich hohen Rahmen; der mittlere ist
## so breit wie der Hub. Die Seiten sind je EIN durchgehender Balken, darunter Regel-Marken und Fußzeile. Die Mitte zeigt
## ihre Abschnitte und darunter die WANNE: dort liegt die Beute als Körper, gemalt wird in ihr nichts. Ist eine neue
## Regel fällig, liegen auf dem Balken zwei Tasten. Malt nur GameRun.stage_state() und die Vorschau (StageText) je Balken.

signal bar_chosen(index: int)
signal rule_chosen(bar: int, option: int)

## Grundriß in Welt-Einheiten.
const FRAME_HIGH := 7.0
const SIDE_WIDE := 21.33
const FRAME_GAP := 1.07
## Luft zwischen den Rahmen und dem Loch der Grube.
const PIT_AIR := 2.4
const BAR_WIDE := 18.67
## Luft neben dem mittleren Balken: er nimmt sonst die ganze Rahmenbreite.
const CENTER_PAD := 0.85

## Zeichenmaße in Pixeln eines Rahmens der Höhe DRAW_HIGH.
const DRAW_HIGH := 262.0
const TITLE_Y := 46.0
const TITLE_FONT := 38
const NUMBER_FONT := 42
const TITLE_AIR := 24.0
const BAR_Y := 62.0
const BAR_HIGH := 72.0
const SEGMENT_GAP := 10.0
const FILL_INSET := 7.0
const LABEL_FONT := 32
const MARK_Y := 146.0
const MARK_HIGH := 54.0
const MARK_FONT := 36
const MARK_GAP := 12.0
const NO_RULE_Y := 184.0
const FOOT_Y := 238.0
const FOOT_FONT := 34
const CENTER_BAR_Y := 60.0
const CENTER_BAR_HIGH := 46.0
## Die Marken der Mitte stehen zwischen Titel und Zahl.
const CENTER_MARK_Y := 12.0
const CENTER_MARK_HIGH := 40.0
const CENTER_MARK_FONT := 32
## Kleiner wird ihr Wort nicht; dann bleibt nur das Zeichen der Gruppe.
const CENTER_MARK_FONT_MIN := 22
## Die Vorschau der liegenden Hand steht quer über den Abschnitten.
const OFFER_FONT := 38
## Die Wanne der Mitte: 3,33 Welt-Einheiten hoch.
const WELL_Y := 119.0
const WELL_HIGH := 125.0
const WELL_RADIUS := 14.0
const WELL_RIM := 4.0
const OPTION_Y := 66.0
const OPTION_HIGH := 128.0
const OUTLINE := 8
const OFFER_GROUND := Color(0.03, 0.03, 0.07, 0.9)
const HATCH_STEP := 24.0
const HATCH_SLANT := 16.0

const INK := Color(0.96, 0.97, 1.0)
const MUTED := Color(0.62, 0.66, 0.78)
const CYAN := Color("#8be9fd")
const GOLD := Color("#ffd319")
const RED := Color("#ff5555")
const GREEN := Color("#50fa7b")
const DARK := Color(0.35, 0.36, 0.42)
const SEGMENT_FILLS: Array[Color] = [Color("#2bb8d6"), Color("#3a9be6"), Color("#4f7dff"), Color("#8f7dff"), Color("#ffb020")]
const GROUND := Color("#1a1836")
const GROUND_OFF := Color("#101018")
const WELL := Color(0.02, 0.02, 0.05)
const GHOST := Color(1.0, 0.95, 0.6, 0.38)
const GHOST_LINE := Color(1.0, 0.92, 0.45, 0.85)
const LOSS_GHOST := Color(1.0, 0.35, 0.3, 0.3)
const LOSS_LINE := Color(1.0, 0.4, 0.35, 0.9)

const FILL_TIME := 0.7
## So lange steht ein voller Balken, bevor er neu beginnt.
const FULL_HOLD := 0.45
const FLASH_TIME := 0.6

const MODE_BAR := "bar"
const MODE_CHOICE := "choice"
const MODE_OFF := "off"

const NOTHING := Vector2i(-1, -1)

## Rahmen in Koordinaten des Elternteils.
var frames: Array[Rect2] = []
var _state: Dictionary = {}
var _previews: Array[Dictionary] = [{}, {}, {}]
var _hovered := -1
var _option := NOTHING
var _offered := false
## Gemalter Punktestand je Balken; das Ziel steht im Zustand.
var _drawn: Array[float] = [0.0, 0.0, 0.0]
## Der Stand, den ein eben voll gewordener Balken noch zeigt, bevor er neu beginnt ({} = den gebuchten).
var _passing: Array[Dictionary] = [{}, {}, {}]
## Ein voller Balken bleibt voll stehen, bis settle_hard: seine Beute ist noch unterwegs.
var hold_full := false
var _flash: Array[float] = [0.0, 0.0, 0.0]
var _fill_tween: Tween
var _flash_tween: Tween

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

## Rein: die drei Rahmen aus dem Loch der Grube, der Breite des Hubs und dem Maßstab.
static func layout(pit: Rect2, hub_width: float, ppw: float) -> Array[Rect2]:
	var high := FRAME_HIGH * ppw
	var top := pit.position.y - PIT_AIR * ppw - high
	var mid := Rect2(pit.get_center().x - hub_width * 0.5, top, hub_width, high)
	var side := Vector2(SIDE_WIDE * ppw, high)
	var gap := FRAME_GAP * ppw
	return [Rect2(Vector2(mid.position.x - gap - side.x, top), side), mid, Rect2(Vector2(mid.end.x + gap, top), side)]

func place(rects: Array) -> void:
	frames.assign(rects)
	var all := frames[0].merge(frames[2])
	position = all.position
	size = all.size
	queue_redraw()

## Der EINE Schreiber: der Endstand steht sofort, die Füllung läuft ihm nach. Ein voller Durchgang füllt sich erst
## ganz, dann steht der neue leere Balken da.
func seat(state: Dictionary, hard := false) -> void:
	var was := _state
	_state = state.duplicate(true)
	var fresh: bool = bar_count() == 0 or _bars_of(was) == 0 or was.get("number", 0) != _state.get("number", 0) \
		or bool(was.get("endless", false)) != bool(_state.get("endless", false))
	if hard or fresh or not is_inside_tree():
		settle_hard()
		return
	_kill(_fill_tween)
	var from := _drawn.duplicate()
	var moves := false
	for i in _drawn.size():
		var before: Dictionary = was["bars"][i]
		var now: Dictionary = _state["bars"][i]
		if int(now["runs"]) > int(before["runs"]):
			_passing[i] = was
		if int(now["runs"]) != int(before["runs"]) or int(now["filled"]) > int(before["filled"]):
			_flash[i] = 1.0
		moves = moves or not is_equal_approx(from[i], _aim(i))
	var turned := _passing.any(func(old: Dictionary) -> bool: return not old.is_empty())
	if moves or turned:
		_fill_tween = create_tween()
		_fill_tween.tween_method(func(t: float) -> void:
			for i in _drawn.size():
				_drawn[i] = lerpf(from[i], _aim(i), t)
			queue_redraw(), 0.0, 1.0, FILL_TIME).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		if turned:
			_fill_tween.tween_interval(FULL_HOLD)
			_fill_tween.tween_callback(_begin_anew)
	if _flash.max() > 0.0:
		_kill(_flash_tween)
		var lit := _flash.duplicate()
		_flash_tween = create_tween()
		_flash_tween.tween_method(func(t: float) -> void:
			for i in _flash.size():
				_flash[i] = lit[i] * (1.0 - t)
			queue_redraw(), 0.0, 1.0, FLASH_TIME).set_delay(FILL_TIME * 0.6)
	queue_redraw()

## Wohin die Füllung gerade läuft: ein endender Durchgang bis an sein Ende.
func _aim(i: int) -> float:
	return float(_passing[i]["bars"][i]["goal"]) if not _passing[i].is_empty() else target_points(_state, i)

func _begin_anew() -> void:
	if hold_full:
		return
	for i in _drawn.size():
		if not _passing[i].is_empty():
			_passing[i] = {}
			_drawn[i] = target_points(_state, i)
	queue_redraw()

func settle_hard() -> void:
	hold_full = false
	_kill(_fill_tween)
	_kill(_flash_tween)
	for i in _drawn.size():
		_passing[i] = {}
		_drawn[i] = target_points(_state, i)
		_flash[i] = 0.0
	queue_redraw()

## Ein Doppel fällt: Balken i blitzt auf.
func flash_bar(i: int) -> void:
	_flash[i] = 1.0
	_kill(_flash_tween)
	var lit := _flash.duplicate()
	_flash_tween = create_tween()
	_flash_tween.tween_method(func(t: float) -> void:
		for k in _flash.size():
			_flash[k] = lit[k] * (1.0 - t)
		queue_redraw(), 0.0, 1.0, FLASH_TIME)

## Mitte des Abschnitts k in Koordinaten des Elternteils; parts > 0 = so viele hatte der eben volle Durchgang.
func section_center(i: int, k: int, parts := 0) -> Vector2:
	return section_rects(i, parts if parts > 0 else int(model(i)["parts"]))[k].get_center()

## Die gemalten Teile von Balken i in Koordinaten des Elternteils; die Seiten haben einen.
func section_rects(i: int, parts: int) -> Array[Rect2]:
	var u := _unit(i)
	var bar := Rect2(_bar_left(i), frames[i].position.y + (CENTER_BAR_Y if i == Stage.CENTER else BAR_Y) * u,
		_bar_wide(i), (CENTER_BAR_HIGH if i == Stage.CENTER else BAR_HIGH) * u)
	return _split(bar, parts, SEGMENT_GAP * u)

static func _split(area: Rect2, parts: int, gap: float) -> Array[Rect2]:
	var count := maxi(parts, 1)
	var wide := (area.size.x - gap * (count - 1)) / count
	var out: Array[Rect2] = []
	for k in count:
		out.append(Rect2(area.position.x + k * (wide + gap), area.position.y, wide, area.size.y))
	return out

# --- Die Wanne ----------------------------------------------------------------------

## Das Loch unter den Abschnitten der Mitte in Koordinaten des Elternteils, fest nach place.
func well_rect() -> Rect2:
	if frames.size() <= Stage.CENTER:
		return Rect2()
	var u := _unit(Stage.CENTER)
	return Rect2(_bar_left(Stage.CENTER), frames[Stage.CENTER].position.y + WELL_Y * u, _bar_wide(Stage.CENTER), WELL_HIGH * u)

func well_radius() -> float:
	return WELL_RADIUS * _unit(Stage.CENTER) if frames.size() > Stage.CENTER else 0.0

## Der Platz je Abschnitt darin, genau unter ihm.
func well_cells(parts: int) -> Array[Rect2]:
	return _split(well_rect(), parts, SEGMENT_GAP * _unit(Stage.CENTER))

## Offen, solange die Mitte Abschnitte zeigt: nicht im Laden und nicht bei ihrer Regelwahl.
func well_open() -> bool:
	return passing(Stage.CENTER) or mode_of(_state, Stage.CENTER) == MODE_BAR

## Der Stand, dessen Beute in der Wanne liegt: der gezeigte Durchgang, nicht der gebuchte.
func well_state() -> Dictionary:
	return _passing[Stage.CENTER] if passing(Stage.CENTER) else _state

func filling() -> bool:
	return _fill_tween != null and _fill_tween.is_valid() and _fill_tween.is_running()

## Zeigt Balken i noch den eben vollen Durchgang?
func passing(i: int) -> bool:
	return not _passing[i].is_empty()

func _kill(tween: Tween) -> void:
	if tween != null and tween.is_valid():
		tween.kill()

## Bietet die liegende Hand an: je Balken ihre Vorschau (StageText; {} = nicht wählbar). Leer = keine Hand.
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

## Was unter dem Display-Pixel steht: Vector2i(Balken, Teil), Teil = Abschnitt (an der Mitte auch sein Platz in der
## Wanne, an den Seiten immer 0), StageText.PART_RULE + k = Marke k; NOTHING = nichts.
func part_at(pixel: Vector2) -> Vector2i:
	var i := frame_at(pixel)
	if i < 0 or passing(i) or mode_of(_state, i) != MODE_BAR:
		return NOTHING
	var places := mark_rects(i)
	for k in places.size():
		if places[k].grow(MARK_GAP * 0.5 * _unit(i)).has_point(pixel):
			return Vector2i(i, StageText.PART_RULE + k)
	if i != Stage.CENTER:
		return Vector2i(i, 0)
	var area := well_rect().expand(section_rects(i, 1)[0].position)
	if not area.has_point(pixel):
		return NOTHING
	return Vector2i(i, int((pixel.x - area.position.x) / area.size.x * int(model(i)["parts"])))

func set_hovered(i: int) -> void:
	var next := i if i >= 0 and i < _previews.size() and not _previews[i].is_empty() else -1
	if next == _hovered:
		return
	_hovered = next
	queue_redraw()

func hovered() -> int:
	return _hovered

# --- Die Wahl der neuen Regel ----------------------------------------------------------

## Rechtecke der beiden Tasten auf Balken i, in Koordinaten des Elternteils.
func option_rects(i: int) -> Array[Rect2]:
	var frame := frames[i]
	var u := _unit(i)
	var wide := _bar_wide(i)
	var x := _bar_left(i)
	var out: Array[Rect2] = []
	for k in 2:
		out.append(Rect2(x + k * (wide * 0.5 + 6.0 * u), frame.position.y + OPTION_Y * u, wide * 0.5 - 6.0 * u, OPTION_HIGH * u))
	return out

## Die Regel-Taste unter dem Display-Pixel: Vector2i(Balken, Taste), NOTHING = keine.
func option_at(pixel: Vector2) -> Vector2i:
	var i := frame_at(pixel)
	if i < 0 or passing(i) or mode_of(_state, i) != MODE_CHOICE:
		return NOTHING
	var places := option_rects(i)
	for k in mini(places.size(), (_state["bars"][i]["next"] as Array).size()):
		if places[k].has_point(pixel):
			return Vector2i(i, k)
	return NOTHING

func set_option_hovered(option: Vector2i) -> void:
	if option != _option:
		_option = option
		queue_redraw()

## Ein Klick auf eine Regel-Taste oder einen wählbaren Balken meldet sie; true = verbraucht.
func click_at(pixel: Vector2) -> bool:
	var option := option_at(pixel)
	if option != NOTHING:
		rule_chosen.emit(option.x, option.y)
		return true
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

static func mode_of(state: Dictionary, i: int) -> String:
	if i < 0 or i >= _bars_of(state) or String(state.get("phase", "")) == "shop":
		return MODE_OFF
	var bar: Dictionary = state["bars"][i]
	if bool(bar["choosing"]):
		return MODE_CHOICE
	return MODE_BAR

static func target_points(state: Dictionary, i: int) -> float:
	return float(state["bars"][i]["points"]) if mode_of(state, i) != MODE_OFF else 0.0

## Was Balken i zeigt: {mode, title, number, points, goal, parts, gain (Vorschau), bad, plain (Zeile ohne Marken),
## marks: [{group, text, broken}], options: [{group, name, text}], foot: [Text, Farbe]}. An der Mitte ist foot nur die
## Vorschau bzw. die Frage der Regelwahl.
static func bar_model(state: Dictionary, i: int, preview := {}) -> Dictionary:
	var mode := mode_of(state, i)
	var out := {"mode": mode, "title": StageText.BAR_NAMES[i].to_upper(), "number": "", "points": 0.0, "goal": 1.0,
		"parts": Stage.START_SECTIONS[i], "gain": 0.0, "bad": false, "plain": "", "marks": [], "options": [], "foot": ["", MUTED]}
	if mode == MODE_OFF:
		return out
	var bar: Dictionary = state["bars"][i]
	out["title"] = StageText.bar_title(state, i)
	out["points"] = float(bar["points"])
	out["goal"] = maxf(float(bar["goal"]), 1.0)
	out["number"] = "%s / %s" % [StageText.points(out["points"]), StageText.points(out["goal"])]
	out["parts"] = int(bar["sections"])
	var foot := StageText.bar_foot(state, i, preview)
	var tint := StageText.tone_color(foot[1])
	if preview.is_empty():
		tint = {StageText.TONE_CALM: MUTED, StageText.TONE_DANGER: RED.lightened(0.25)}.get(foot[1], tint)
	out["foot"] = [foot[0], tint]
	if mode == MODE_CHOICE:
		out["number"] = StageText.FULL_WORD
		for rule: Dictionary in bar["next"]:
			out["options"].append({"group": rule["group"], "name": String(rule["name"]).to_upper(), "text": StageText.option_text(rule)})
		return out
	if not preview.is_empty():
		out["gain"] = float(preview["receipt"]["added"])
		out["bad"] = StageText.bad(preview)
	var nothing := not preview.is_empty() and StageText.hand_points(preview) <= 0.0
	var broken: Array = preview.get("broken", [])
	for rule: Dictionary in bar["rules"]:
		var guilty: bool = String(rule["id"]) in broken or (nothing and broken.is_empty() \
			and String(rule["group"]) in [BarRule.GROUP_PIPS, BarRule.GROUP_COMBO])
		out["marks"].append({"group": rule["group"], "text": StageText.rule_mark(rule), "broken": guilty})
	if i != Stage.CENTER and (bar["rules"] as Array).is_empty():
		out["plain"] = StageText.NO_RULE
	return out

func model(i: int) -> Dictionary:
	return bar_model(_state, i, _previews[i])

# --- Bild -------------------------------------------------------------------------

func _draw() -> void:
	for i in frames.size():
		_draw_bar(i)

func _unit(i: int) -> float:
	return frames[i].size.y / DRAW_HIGH

func _bar_wide(i: int) -> float:
	var ppw := frames[i].size.y / FRAME_HIGH
	return frames[i].size.x - CENTER_PAD * 2.0 * ppw if i == Stage.CENTER else BAR_WIDE * ppw

func _bar_left(i: int) -> float:
	return frames[i].get_center().x - _bar_wide(i) * 0.5

## Aus Koordinaten des Elternteils in die eigenen.
func _own(rect: Rect2) -> Rect2:
	return Rect2(rect.position - position, rect.size)

func _shown_model(i: int) -> Dictionary:
	return bar_model(_passing[i], i) if passing(i) else model(i)

func _draw_bar(i: int) -> void:
	var m := _shown_model(i)
	var u := _unit(i)
	var center := i == Stage.CENTER
	var mode: String = m["mode"]
	var off := mode == MODE_OFF
	var secured := center and bool(_state.get("secured", false)) and not passing(i)
	draw_rect(_own(frames[i]), GROUND_OFF if off else GROUND)
	var main := DARK if off else CYAN
	var wide := _bar_wide(i)
	var x := _bar_left(i) - position.x
	var y := frames[i].position.y - position.y
	var number: String = m["number"]
	var shown := minf(_drawn[i], float(m["goal"]))
	if passing(i):
		number = "%s / %s" % [StageText.points(shown), StageText.points(float(m["goal"]))]
	var number_wide := _wide(number, int(NUMBER_FONT * u))
	_text(Vector2(x, y + TITLE_Y * u), m["title"], int(TITLE_FONT * u), GREEN if secured else main, 0, wide - number_wide - TITLE_AIR * u)
	_text(Vector2(x + wide, y + TITLE_Y * u), number, int(NUMBER_FONT * u), GOLD if mode == MODE_CHOICE else INK, 2, wide * 0.6)
	if center:
		_draw_well_rim(u, mode)
	if mode == MODE_CHOICE:
		_draw_options(i, m["options"], u)
	else:
		_draw_sections(i, m, u, main, shown)
		_draw_marks(i, m, u)
	if center and mode == MODE_BAR:
		_draw_offer(m["foot"], u)
		return
	_text(Vector2(x + wide * 0.5, y + FOOT_Y * u), m["foot"][0], int(FOOT_FONT * u), m["foot"][1], 1, wide)

## Der Text der liegenden Hand quer über den Abschnitten, auf dunklem Grund: die Schraffur läge sonst in der Schrift.
func _draw_offer(foot: Array, u: float) -> void:
	if String(foot[0]) == "":
		return
	var row := _own(section_rects(Stage.CENTER, 1)[0])
	var font := int(OFFER_FONT * u)
	var mid := row.get_center()
	var wide := minf(_wide(foot[0], font) + 44.0 * u, row.size.x)
	draw_rect(Rect2(mid.x - wide * 0.5, row.position.y, wide, row.size.y), OFFER_GROUND)
	_text(mid + Vector2(0.0, font * 0.36), foot[0], font, foot[1], 1, wide - 24.0 * u)

## Der dünne Saum AUSSEN um die Wanne: in ihr liegen Körper.
func _draw_well_rim(u: float, mode: String) -> void:
	if mode == MODE_CHOICE:
		return
	var rim := StyleBoxFlat.new()
	rim.draw_center = false
	rim.border_color = DARK.darkened(0.3) if mode == MODE_OFF else CYAN.darkened(0.25)
	rim.set_border_width_all(maxi(1, roundi((WELL_RIM - 1.0) * u)))
	rim.set_corner_radius_all(roundi((WELL_RADIUS + WELL_RIM) * u))
	draw_style_box(rim, _own(well_rect()).grow(WELL_RIM * u))

func _draw_sections(i: int, m: Dictionary, u: float, main: Color, shown: float) -> void:
	var parts: int = m["parts"]
	var pick := _hovered == i
	var edge := main
	if pick:
		edge = RED if m["bad"] else GOLD
	elif _offered and not _previews[i].is_empty() and not m["bad"]:
		edge = GOLD.lerp(main, 0.35)
	var span := float(m["goal"]) / parts
	var places := section_rects(i, parts)
	for k in parts:
		var well := _own(places[k])
		_plate(well, WELL, edge, (6.0 if pick else 3.0) * u, 9.0 * u)
		if m["mode"] == MODE_OFF:
			continue
		var inner := well.grow(-FILL_INSET * u)
		var share := clampf((shown - span * k) / span, 0.0, 1.0)
		if share > 0.0:
			_fill(i, k, inner, share)
		var reach := clampf((shown + float(m["gain"]) - span * k) / span, 0.0, 1.0)
		if reach > share:
			_ghost(Rect2(inner.position + Vector2(inner.size.x * share, 0.0),
				Vector2(inner.size.x * (reach - share), inner.size.y)), u, m["bad"])

## Ein Abschnitt der Mitte trägt EINE Farbe, der durchgehende Balken läuft von Cyan nach Gold.
func _fill(i: int, k: int, inner: Rect2, share: float) -> void:
	var gain := 1.2 if share >= 1.0 else 1.0
	if i == Stage.CENTER:
		draw_rect(Rect2(inner.position, Vector2(inner.size.x * share, inner.size.y)), _lit(SEGMENT_FILLS[k % SEGMENT_FILLS.size()] * gain, i))
		return
	var last := SEGMENT_FILLS.size() - 1
	for n in last:
		var from := float(n) / last
		if from >= share:
			break
		var to := minf(float(n + 1) / last, share)
		var a := _lit(SEGMENT_FILLS[n] * gain, i)
		var b := _lit(SEGMENT_FILLS[n].lerp(SEGMENT_FILLS[n + 1], (to - from) * last) * gain, i)
		var box := Rect2(inner.position + Vector2(inner.size.x * from, 0.0), Vector2(inner.size.x * (to - from), inner.size.y))
		draw_polygon(PackedVector2Array([box.position, Vector2(box.end.x, box.position.y), box.end, Vector2(box.position.x, box.end.y)]),
			PackedColorArray([a, b, b, a]))

func _lit(tint: Color, i: int) -> Color:
	return tint.lerp(Color(2.2, 2.2, 2.0), _flash[i] * 0.7)

## Plätze der Regel-Marken von Balken i in Koordinaten des Elternteils, in einer Zeile und mittig; zu viele rücken
## zusammen. An der Mitte teilen sie sich die Titelzeile mit Titel und Zahl.
func mark_rects(i: int) -> Array[Rect2]:
	var m := _shown_model(i)
	var marks: Array = m["marks"]
	var out: Array[Rect2] = []
	if marks.is_empty():
		return out
	var u := _unit(i)
	var center := i == Stage.CENTER
	var left := _bar_left(i)
	var room := _bar_wide(i)
	if center:
		var title := _wide(m["title"], int(TITLE_FONT * u)) + TITLE_AIR * u
		# Am Ziel gemessen steht die Zeile ruhig, während die Punkte laufen.
		var full := StageText.points(float(m["goal"]))
		room -= title + _wide("%s / %s" % [full, full], int(NUMBER_FONT * u)) + TITLE_AIR * u
		left += title
	var widths: Array[float] = []
	var total := 0.0
	for mark: Dictionary in marks:
		widths.append(_wide(mark["text"], int((CENTER_MARK_FONT if center else MARK_FONT) * u)) + 78.0 * u)
		total += widths.back()
	var gap := MARK_GAP * u
	var free := room - gap * (marks.size() - 1)
	var shrink := minf(1.0, free / maxf(total, 1.0))
	var x := left + (free - total * shrink) * 0.5
	for wide in widths:
		out.append(Rect2(x, frames[i].position.y + (CENTER_MARK_Y if center else MARK_Y) * u, wide * shrink,
			(CENTER_MARK_HIGH if center else MARK_HIGH) * u))
		x += wide * shrink + gap
	return out

func _draw_marks(i: int, m: Dictionary, u: float) -> void:
	var center := i == Stage.CENTER
	var font := int((CENTER_MARK_FONT if center else MARK_FONT) * u)
	var glyph := (26.0 if center else 32.0) * u
	var marks: Array = m["marks"]
	if marks.is_empty():
		_text(Vector2(frames[i].get_center().x - position.x, frames[i].position.y - position.y + NO_RULE_Y * u), m["plain"],
			int(LABEL_FONT * u), MUTED, 1, _bar_wide(i))
		return
	var places := mark_rects(i)
	for k in marks.size():
		var broken: bool = marks[k]["broken"]
		var tint := RuleGlyph.BROKEN if broken else RuleGlyph.TINT
		var box := _own(places[k])
		var text: String = marks[k]["text"]
		_plate(box, Color(0.24, 0.05, 0.07) if broken else Color(0.12, 0.06, 0.09), tint, 3.0 * u, 10.0 * u)
		var tight := clampf((box.size.x - _wide(text, font)) / (78.0 * u), 0.6, 1.0)
		var from := 26.0 * tight * u + glyph
		var room := box.size.x - from - 8.0 * u
		if center and _wide(text, int(CENTER_MARK_FONT_MIN * u)) > room:
			from = (box.size.x - glyph) * 0.5 + glyph
			text = ""
		RuleGlyph.draw(self, marks[k]["group"], box.position + Vector2(from - glyph - (13.0 * tight * u if text != "" else 0.0),
			(box.size.y - glyph) * 0.5), glyph, tint)
		_text(box.position + Vector2(from, box.size.y * 0.5 + font * 0.36), text, font, tint if broken else INK, 0, room)

func _draw_options(i: int, options: Array, u: float) -> void:
	var places := option_rects(i)
	for k in mini(options.size(), places.size()):
		var box := _own(places[k])
		var hot := _option == Vector2i(i, k)
		var ink := GOLD if hot else INK
		_plate(box, Color(0.16, 0.13, 0.03) if hot else Color(0.03, 0.03, 0.08), GOLD if hot else GOLD.darkened(0.35),
			(6.0 if hot else 4.0) * u, 12.0 * u)
		# Ein langer Name nimmt die ganze Zeile, sein Zeichen rückt darunter: kleiner wäre er nicht lesbar.
		var name: String = options[k]["name"]
		var long := _wide(name, int(36 * u)) > box.size.x - 100.0 * u
		RuleGlyph.draw(self, options[k]["group"], box.position + (Vector2(34.0, 56.0) if long else Vector2(22.0, 28.0)) * u,
			(36.0 if long else 48.0) * u, ink)
		_text(box.position + Vector2(18.0 if long else 90.0, 44.0) * u, name.capitalize() if long else name, int(36 * u), ink, 0,
			box.size.x - (36.0 if long else 100.0) * u)
		_text(box.position + Vector2(90.0, 86.0) * u, options[k]["text"], int(32 * u), INK, 0, box.size.x - 100.0 * u)

func _plate(rect: Rect2, fill: Color, edge: Color, width: float, radius: float) -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = edge
	box.set_border_width_all(maxi(1, roundi(width)))
	box.set_corner_radius_all(roundi(radius))
	draw_style_box(box, rect)

func _wide(text: String, px: int) -> float:
	return get_theme_default_font().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x

func _ghost(rect: Rect2, u: float, loss: bool) -> void:
	draw_rect(rect, LOSS_GHOST if loss else GHOST)
	var x := rect.position.x + 6.0 * u
	while x < rect.end.x - 4.0 * u:
		var top := minf(x + HATCH_SLANT * u, rect.end.x)
		var rise := (top - x) / (HATCH_SLANT * u)
		draw_line(Vector2(x, rect.end.y), Vector2(top, rect.end.y - rect.size.y * rise), LOSS_LINE if loss else GHOST_LINE, 4.0 * u)
		x += HATCH_STEP * u

## align 0 links, 1 mittig, 2 rechts; room > 0 schrumpft die Schrift hinein. Liefert die Breite.
func _text(at: Vector2, text: String, px: int, color: Color, align := 0, room := 0.0) -> float:
	if text == "":
		return 0.0
	var font := get_theme_default_font()
	var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	while room > 0.0 and wide > room and px > 12:
		px -= 1
		wide = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var x := at.x - (wide * 0.5 if align == 1 else (wide if align == 2 else 0.0))
	draw_string_outline(font, Vector2(x, at.y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, OUTLINE, Color(0, 0, 0, 0.75))
	draw_string(font, Vector2(x, at.y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, color)
	return wide
