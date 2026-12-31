class_name StageBarsView
extends Control
## Die DREI bleibenden BALKEN über der Grube, ein Fenster über drei gleich hohen Rahmen; der mittlere ist so breit wie
## der Hub. Die Seiten sind je EIN durchgehender Balken, darunter ihr Level und um wie viel der nächste teurer wird. Die Mitte zeigt ihr
## Level im Viertel, ihren Faktor, ihre Abschnitte und darunter die WANNE: dort liegt die Beute als Körper, gemalt wird in ihr nichts. Malt nur
## GameRun.stage_state() und die Vorschau (StageText) je Balken.

signal bar_chosen(index: int)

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
const BAR_HIGH := 88.0
const SEGMENT_GAP := 10.0
const FILL_INSET := 7.0
## Level und Kosten-Faktor eines Seitenbalkens, mittig unter ihm.
const SIDE_Y := 221.0
const SIDE_FONT := 42
const CENTER_BAR_Y := 60.0
const CENTER_BAR_HIGH := 46.0
## Der Faktor der Mitte steht zwischen Titel und Zahl; beim Wechsel des Viertels blitzt er so lange auf, der Preis steht still.
const GROWTH_FONT := 34
const GROWTH_FLASH := 1.2
const GROWTH_POP := 0.25
## Die Marke einer Regel (geparkt, BarRule.ENABLED) nimmt denselben Platz.
const MARK_Y := 12.0
const MARK_HIGH := 40.0
const MARK_FONT := 32
const MARK_PAD := 13.0
const MARK_GLYPH := 26.0
## Die Vorschau der liegenden Hand steht statt der Punkte in der Titelzeile: die Abschnitte tragen nur die Schraffur.
const OFFER_FONT := 38
## Die Wanne der Mitte: 3,33 Welt-Einheiten hoch.
const WELL_Y := 119.0
const WELL_HIGH := 125.0
const WELL_RADIUS := 14.0
const WELL_RIM := 4.0
const OUTLINE := 8
const HATCH_STEP := 24.0
const HATCH_SLANT := 16.0

const INK := Color(0.96, 0.97, 1.0)
const MUTED := Color(0.62, 0.66, 0.78)
const CYAN := Color("#8be9fd")
const GOLD := Color("#ffd319")
const RED := Color("#ff5555")
const ORANGE := Color("#ffb38a")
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
const MODE_OFF := "off"

const NOTHING := Vector2i(-1, -1)

## Rahmen in Koordinaten des Elternteils.
var frames: Array[Rect2] = []
var _state: Dictionary = {}
var _previews: Array[Dictionary] = [{}, {}, {}]
var _hovered := -1
var _offered := false
## Gemalter Punktestand je Balken; das Ziel steht im Zustand.
var _drawn: Array[float] = [0.0, 0.0, 0.0]
## Der Balken (Ansicht wie in stage_state), den die Stelle noch zeigt, bevor der gebuchte dran ist ({} = der gebuchte).
var _shown: Array[Dictionary] = [{}, {}, {}]
## Diese Stelle führt play_step: sie wartet auf den nächsten Schritt oder settle_hard.
var _stepped: Array[bool] = [false, false, false]
## Ein voller Balken bleibt voll stehen, bis settle_hard: seine Beute ist noch unterwegs.
var hold_full := false
var _flash: Array[float] = [0.0, 0.0, 0.0]
var _fill_tween: Tween
var _flash_tween: Tween
var _growth_flash := 0.0
var _growth_tween: Tween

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
## ganz, dann beginnt der gebuchte; wie viele Level dazwischen liegen, zeigt nur play_step. Neu beginnen die Balken nur
## ohne vorigen Stand oder mit einem neuen Lauf, nie mit einer neuen Etappe.
func seat(state: Dictionary, hard := false) -> void:
	var was := shown_state()
	_state = state.duplicate(true)
	if hard or not _continues(was) or not is_inside_tree():
		settle_hard()
		return
	if StageText.quarter_of(_state) == StageText.quarter_of(was) + 1:
		_flash_growth()
	var lit := false
	for i in _drawn.size():
		if _stepped[i]:
			continue
		var before: Dictionary = was["bars"][i]
		var now: Dictionary = _state["bars"][i]
		var turned := int(now["runs"]) > int(before["runs"])
		if turned and _shown[i].is_empty():
			_shown[i] = before.duplicate()
			_shown[i]["points"] = before["goal"]
		if turned or int(now["filled"]) > int(before["filled"]):
			_flash[i] = 1.0
			lit = true
	_run_fill(FILL_TIME)
	if lit:
		_run_flash(FILL_TIME * 0.6)

func _continues(was: Dictionary) -> bool:
	if _bars_of(was) == 0 or bar_count() == 0:
		return false
	for i in _drawn.size():
		if not _stepped[i] and int(_state["bars"][i]["runs"]) < int(was["bars"][i]["runs"]):
			return false
	return true

## Ein Schritt einer Buchung: Balken i zeigt diesen Durchgang und füllt ihn in time bis zu seinen Punkten, ein anderer
## als der gezeigte beginnt leer. So bleibt er stehen, bis der nächste Schritt oder settle_hard kommt.
func play_step(i: int, view: Dictionary, time: float) -> void:
	var before := shown_bar(i)
	if before.is_empty() or int(before["runs"]) != int(view["runs"]):
		_drawn[i] = 0.0
	if before.is_empty() or int(before["runs"]) != int(view["runs"]) or int(view["filled"]) > int(before["filled"]):
		_flash[i] = 1.0
		_run_flash(time * 0.6)
	_shown[i] = view.duplicate(true)
	_stepped[i] = true
	_run_fill(time)

## Füllt jeden Balken in time bis zu dem, was er zeigt; danach geben die vollen ihren Platz frei.
func _run_fill(time: float) -> void:
	_kill(_fill_tween)
	var from := _drawn.duplicate()
	var turned := _turning()
	if time <= 0.0 or not is_inside_tree():
		for i in _drawn.size():
			_drawn[i] = _aim(i)
	elif turned or range(_drawn.size()).any(func(i: int) -> bool: return not is_equal_approx(from[i], _aim(i))):
		_fill_tween = create_tween()
		_fill_tween.tween_method(func(t: float) -> void:
			for i in _drawn.size():
				_drawn[i] = lerpf(from[i], _aim(i), t)
			queue_redraw(), 0.0, 1.0, time).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		if turned:
			_fill_tween.tween_interval(FULL_HOLD)
			_fill_tween.tween_callback(_begin_anew)
	queue_redraw()

func _turning() -> bool:
	return range(_shown.size()).any(func(i: int) -> bool: return passing(i) and not _stepped[i])

## Wohin die Füllung von Balken i läuft.
func _aim(i: int) -> float:
	return float(_shown[i]["points"]) if passing(i) else target_points(_state, i)

func _begin_anew() -> void:
	if hold_full:
		return
	for i in _drawn.size():
		if passing(i) and not _stepped[i]:
			_shown[i] = {}
			_drawn[i] = 0.0
	_run_fill(FILL_TIME)

func settle_hard() -> void:
	hold_full = false
	_kill(_fill_tween)
	_kill(_flash_tween)
	_kill(_growth_tween)
	_growth_flash = 0.0
	for i in _drawn.size():
		_shown[i] = {}
		_stepped[i] = false
		_drawn[i] = target_points(_state, i)
		_flash[i] = 0.0
	queue_redraw()

## Balken i blitzt auf.
func flash_bar(i: int) -> void:
	_flash[i] = 1.0
	_run_flash(0.0)

func _flash_growth() -> void:
	_kill(_growth_tween)
	_growth_tween = create_tween()
	_growth_tween.tween_method(func(t: float) -> void:
		_growth_flash = t
		queue_redraw(), 1.0, 0.0, GROWTH_FLASH)

func _run_flash(delay: float) -> void:
	_kill(_flash_tween)
	if not is_inside_tree():
		_flash.fill(0.0)
		return
	var lit := _flash.duplicate()
	_flash_tween = create_tween()
	_flash_tween.tween_method(func(t: float) -> void:
		for i in _flash.size():
			_flash[i] = lit[i] * (1.0 - t)
		queue_redraw(), 0.0, 1.0, FLASH_TIME).set_delay(delay)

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

## Offen, solange die Mitte Abschnitte zeigt: nur vor der ersten Etappe nicht.
func well_open() -> bool:
	return mode_of(_state, Stage.CENTER) == MODE_BAR

## Der Stand, dessen Beute in der Wanne liegt: {number, phase, bars} mit den gezeigten Durchgängen, nicht den gebuchten.
func well_state() -> Dictionary:
	return {"number": int(_state.get("number", 0)), "phase": String(_state.get("phase", "")), "bars": _shown_bars()}

## Der gebuchte Stand, dessen Balken die gezeigten Durchgänge tragen.
func shown_state() -> Dictionary:
	if not _shown.any(func(bar: Dictionary) -> bool: return not bar.is_empty()):
		return _state
	var out := _state.duplicate()
	out["bars"] = _shown_bars()
	# Der Titel zählt mit den gezeigten Durchgängen.
	out["level"] = int(shown_bar(Stage.CENTER)["runs"]) - int(StageText.goal_of(_state).get("base", 0))
	return out

func shown_bar(i: int) -> Dictionary:
	return _shown[i] if passing(i) else StageText.bar_of(_state, i)

func _shown_bars() -> Array:
	return range(bar_count()).map(shown_bar)

func filling() -> bool:
	return _fill_tween != null and _fill_tween.is_valid() and _fill_tween.is_running()

## Zeigt Balken i noch einen Durchgang vor dem gebuchten Stand?
func passing(i: int) -> bool:
	return not _shown[i].is_empty()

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
## Wanne, an den Seiten immer 0) oder StageText.PART_RULE = die Marke einer Regel; NOTHING = nichts.
func part_at(pixel: Vector2) -> Vector2i:
	var i := frame_at(pixel)
	if i < 0 or passing(i) or mode_of(_state, i) != MODE_BAR:
		return NOTHING
	if i != Stage.CENTER:
		return Vector2i(i, 0)
	if mark_rect().has_point(pixel):
		return Vector2i(i, StageText.PART_RULE)
	var area := well_rect().expand(section_rects(i, 1)[0].position)
	if not area.has_point(pixel):
		return NOTHING
	return Vector2i(i, int((pixel.x - area.position.x) / area.size.x * int(shown_bar(i)["sections"])))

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

static func mode_of(state: Dictionary, i: int) -> String:
	if i < 0 or i >= _bars_of(state) or String(state.get("phase", "")) == "shop":
		return MODE_OFF
	return MODE_BAR

static func target_points(state: Dictionary, i: int) -> float:
	return float(state["bars"][i]["points"]) if mode_of(state, i) != MODE_OFF else 0.0

## Was Balken i zeigt: {mode, title, number, points, goal, parts, gain (Vorschau), bad,
## mark ({} oder {group, texts (der längere zuerst), broken}), side (nur Seiten), growth, foot: [Text, Farbe]
## (die Vorschau der Hand, nur Mitte)}.
static func bar_model(state: Dictionary, i: int, preview := {}) -> Dictionary:
	var mode := mode_of(state, i)
	var out := {"mode": mode, "title": StageText.bar_title(state, i), "number": "", "points": 0.0, "goal": 1.0,
		"parts": Stage.sections_of(i, 0), "gain": 0.0, "bad": false, "mark": {}, "side": "", "growth": "", "foot": ["", MUTED]}
	if mode == MODE_OFF:
		return out
	var bar: Dictionary = state["bars"][i]
	out["points"] = float(bar["points"])
	out["goal"] = maxf(float(bar["goal"]), 1.0)
	out["number"] = "%s / %s" % [StageText.points(out["points"]), StageText.points(out["goal"])]
	out["parts"] = int(bar["sections"])
	out["growth"] = StageText.growth_text(state, i)
	if i != Stage.CENTER:
		out["side"] = StageText.side_level(state, i)
	else:
		var foot := StageText.bar_foot(state, i, preview)
		out["foot"] = [foot[0], MUTED if foot[1] == StageText.TONE_CALM else StageText.tone_color(foot[1])]
	if not preview.is_empty():
		out["gain"] = float(preview["receipt"]["added"])
		out["bad"] = StageText.bad(preview)
	for rule: Dictionary in bar["rules"]:
		var broken: Array = preview.get("broken", [])
		var guilty: bool = String(rule["id"]) in broken or (out["bad"] and StageText.hand_points(preview) <= 0.0 and broken.is_empty())
		out["mark"] = {"group": rule["group"], "texts": [StageText.rule_short(rule), StageText.rule_mark(rule)], "broken": guilty}
	return out

func model(i: int) -> Dictionary:
	return bar_model(shown_state(), i, {} if passing(i) else _previews[i])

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

func _draw_bar(i: int) -> void:
	var m := model(i)
	var u := _unit(i)
	var center := i == Stage.CENTER
	var off: bool = m["mode"] == MODE_OFF
	draw_rect(_own(frames[i]), GROUND_OFF if off else GROUND)
	var main := DARK if off else CYAN
	var wide := _bar_wide(i)
	var x := _bar_left(i) - position.x
	var y := frames[i].position.y - position.y
	var shown := minf(_drawn[i], float(m["goal"]))
	var number: String = m["number"]
	if passing(i):
		number = "%s / %s" % [StageText.points(shown), StageText.points(float(m["goal"]))]
	var said := String(m["foot"][0]) != ""
	var title_wide := _wide(m["title"], int(TITLE_FONT * u))
	var title_tint := GREEN if center and StageText.goal_reached(shown_state()) else main
	if said:
		_text(Vector2(x + wide, y + TITLE_Y * u), m["foot"][0], int(OFFER_FONT * u), m["foot"][1], 2, _title_room(m, u))
	else:
		_text(Vector2(x + wide, y + TITLE_Y * u), number, int(NUMBER_FONT * u), INK, 2, wide * 0.6)
		title_wide = minf(title_wide, wide - _wide(number, int(NUMBER_FONT * u)) - TITLE_AIR * u)
	_text(Vector2(x, y + TITLE_Y * u), m["title"], int(TITLE_FONT * u), title_tint, 0, title_wide)
	if center and not said and not off and (m["mark"] as Dictionary).is_empty():
		var room := _mark_room(m, u)
		_text(Vector2(room.x + room.y * 0.5 - position.x, y + TITLE_Y * u), m["growth"], int(GROWTH_FONT * (1.0 + GROWTH_POP * _growth_flash) * u),
			GOLD.lerp(Color.WHITE, _growth_flash), 1, room.y)
	_draw_sections(i, m, u, main, shown)
	if center:
		_draw_well_rim(u, off)
		_draw_mark(m, u)
		return
	var growth_wide := _text(Vector2(x + wide, y + SIDE_Y * u), m["growth"], int(SIDE_FONT * u), GOLD, 2)
	_text(Vector2(x, y + SIDE_Y * u), m["side"], int(SIDE_FONT * u), INK, 0, wide - growth_wide - TITLE_AIR * u)

## Breite der Titelzeile der Mitte rechts von Titel und Regel-Zeichen.
func _title_room(m: Dictionary, u: float) -> float:
	var room := _bar_wide(Stage.CENTER) - _wide(m["title"], int(TITLE_FONT * u)) - TITLE_AIR * u
	return room - ((MARK_GLYPH + MARK_PAD * 2.0 + TITLE_AIR) * u if not (m["mark"] as Dictionary).is_empty() else 0.0)

## Der dünne Saum AUSSEN um die Wanne: in ihr liegen Körper.
func _draw_well_rim(u: float, off: bool) -> void:
	var rim := StyleBoxFlat.new()
	rim.draw_center = false
	rim.border_color = DARK.darkened(0.3) if off else CYAN.darkened(0.25)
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

## Platz der Regel-Marke in Koordinaten des Elternteils, mittig zwischen Titel und Zahl (leer = keine Regel).
func mark_rect() -> Rect2:
	var m := model(Stage.CENTER)
	if (m["mark"] as Dictionary).is_empty():
		return Rect2()
	var u := _unit(Stage.CENTER)
	var room := _mark_room(m, u)
	var text := _mark_text(m, u, room.y)
	var wide := (MARK_GLYPH + MARK_PAD * (3.0 if text != "" else 2.0)) * u + _wide(text, int(MARK_FONT * u))
	return Rect2(room.x + maxf(room.y - wide, 0.0) * 0.5, frames[Stage.CENTER].position.y + MARK_Y * u, wide, MARK_HIGH * u)

## (Anfang, Breite) der Lücke zwischen Titel und dem, was rechts steht.
func _mark_room(m: Dictionary, u: float) -> Vector2:
	var title := _wide(m["title"], int(TITLE_FONT * u)) + TITLE_AIR * u
	var right := 0.0
	if String(m["foot"][0]) != "":
		right = minf(_wide(m["foot"][0], int(OFFER_FONT * u)), _title_room(m, u))
	else:
		# Am Ziel gemessen steht die Zeile ruhig, während die Punkte laufen.
		var full := StageText.points(float(m["goal"]))
		right = _wide("%s / %s" % [full, full], int(NUMBER_FONT * u))
	return Vector2(_bar_left(Stage.CENTER) + title, _bar_wide(Stage.CENTER) - title - right - TITLE_AIR * u)

## Der längste Text, der in die Lücke paßt; sonst bleibt nur das Zeichen der Gruppe.
func _mark_text(m: Dictionary, u: float, room: float) -> String:
	for text: String in m["mark"]["texts"]:
		if _wide(text, int(MARK_FONT * u)) + (MARK_GLYPH + MARK_PAD * 3.0) * u <= room:
			return text
	return ""

func _draw_mark(m: Dictionary, u: float) -> void:
	var mark: Dictionary = m["mark"]
	if mark.is_empty():
		return
	var broken: bool = mark["broken"]
	var tint := RuleGlyph.BROKEN if broken else RuleGlyph.TINT
	var box := _own(mark_rect())
	var glyph := MARK_GLYPH * u
	var font := int(MARK_FONT * u)
	_plate(box, Color(0.24, 0.05, 0.07) if broken else Color(0.12, 0.06, 0.09), tint, 3.0 * u, 10.0 * u)
	RuleGlyph.draw(self, mark["group"], box.position + Vector2(MARK_PAD * u, (box.size.y - glyph) * 0.5), glyph, tint)
	_text(box.position + Vector2((MARK_PAD * 2.0 + MARK_GLYPH) * u, box.size.y * 0.5 + font * 0.36),
		_mark_text(m, u, _mark_room(m, u).y), font, tint if broken else INK)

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
