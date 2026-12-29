class_name RarityOddsView
extends Control
## Die CHANCENTAFEL rechts der Grube: wie selten ein Stück der Mitte gerade wird, als Bestückungsdruck auf dem Deck. Je
## Seltenheit ein Bogen mit ihrem Anteil und einem Leiterzug dieser Länge, unten die Chance auf ungewöhnlich oder besser.
## Nimmt keine Klicks; seat ist der EINE Schreiber.

const RULE := "SELTENHEIT"
const RISE_WORD := "AB UNGEWÖHNLICH"
const FONT := preload("res://assets/fonts/BarlowCondensed-Bold.ttf")
## Von oben nach unten.
const TIERS: Array[int] = [Pack.RARITY_LEGENDARY, Pack.RARITY_EPIC, Pack.RARITY_RARE,
	Pack.RARITY_UNCOMMON, Pack.RARITY_COMMON]
## Entwurfsmaß; die Tafel skaliert als Ganzes in ihr Rechteck.
const BASE := Vector2(412.0, 442.0)
const RADIUS := 560.0
const RULE_PX := 36
const RULE_BASE := 36.0
const RULE_TRACK := 5.0
const ROW_PX := 42
const ROW_BASE := 94.0
const ROW_STEP := 66.0
const NAME_X := 14.0
const NAME_TRACK := 1.0
const SHARE_END := BASE.x - 14.0
const SHARE_TRACK := 0.5
const TRACE_DROP := 19.0
const TRACE_X := 14.0
const RISE_BASE := 420.0
const RISE_PX := 36
const RISE_TRACK := 1.0

const COPPER := Color(0.66, 0.5, 0.2)
const INK := Color(0.86, 0.83, 0.7)
const HOLE := Color(0.004, 0.012, 0.012)
const BETTER := Color("#50fa7b")
const FLASH_TIME := 0.9
const FLASH_GAIN := 0.9
## Neue Anteile zählen so lange hoch; danach steht das Grün noch so lange.
const COUNT_TIME := 0.9
const GREEN_HOLD := 0.8

## Anteil je Zeile und der Aufstieg an letzter Stelle: Ziel, gezeigt und der Stand, von dem gezählt wird.
var _target: Array[float] = []
var _shown: Array[float] = []
var _from: Array[float] = []
## Der Stand nach der liegenden Hand am rechten Balken; leer = keine Vorschau.
var _preview: Array[float] = []
var _better: Array[bool] = []
var _count_t0 := -100.0
var _flash: Array[float] = []
var _clock := 0.0
var _scale := 1.0
var _origin := Vector2.ZERO

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)
	set_process(false)
	_target = values_of(Stage.odds_at(0), Stage.rise_at(0))
	_shown = _target.duplicate()
	_better.resize(TIERS.size() + 1)
	_flash.resize(TIERS.size())
	_flash.fill(-100.0)

## Der EINE Schreiber: odds {Seltenheit: Anteil} und rise wie in GameRun.stage_state(); preview {odds, rise} ist der
## Stand nach der liegenden Hand ({} = keiner). Neue Anteile zählen hoch.
func seat(odds: Dictionary, rise: float, preview := {}, hard := false) -> void:
	var values := values_of(odds, rise)
	var next: Array[float] = []
	if not preview.is_empty():
		next = values_of(preview["odds"], float(preview["rise"]))
		if _same(next, values):
			next.clear()
	if next != _preview:
		_preview = next
		queue_redraw()
	if not _same(values, _target):
		_from = _shown.duplicate()
		for i in values.size():
			_better[i] = _improves(i, _from[i], values[i])
		_target = values
		_count_t0 = _clock
		set_process(true)
	if hard:
		settle_hard()

## Springt ans Ende: die Anteile stehen, kein Blitz.
func settle_hard() -> void:
	_shown = _target.duplicate()
	_count_t0 = -100.0
	_better.fill(false)
	_flash.fill(-100.0)
	set_process(false)
	queue_redraw()

## Ein Stück fällt: die Zeile seiner Seltenheit blitzt auf.
func flash(tier: int) -> void:
	var row := TIERS.find(tier)
	if row < 0:
		return
	_flash[row] = _clock
	set_process(true)

static func values_of(odds: Dictionary, rise: float) -> Array[float]:
	var out: Array[float] = []
	for tier in TIERS:
		out.append(float(odds.get(tier, 0.0)))
	out.append(rise)
	return out

static func _same(a: Array[float], b: Array[float]) -> bool:
	for i in a.size():
		if not is_equal_approx(a[i], b[i]):
			return false
	return a.size() == b.size()

## Weniger Gewöhnliches ist kein Verlust, aber auch keine Zahl, die man wachsen sehen will.
static func _improves(row: int, from: float, to: float) -> bool:
	return to > from + 0.00001 and (row >= TIERS.size() or TIERS[row] != Pack.RARITY_COMMON)

## „89 %“, unter zehn Prozent „0,1 %“.
static func share_text(share: float) -> String:
	var value := share * 100.0
	return BigNumber.decimal(value, 1 if value < 9.95 else 0) + " %"

func values() -> Array[float]:
	return _preview if not _preview.is_empty() else _shown

func shown_text(row: int) -> String:
	return share_text(values()[row])

func rise_text() -> String:
	return "%d %% %s" % [roundi(values()[TIERS.size()] * 100.0), RISE_WORD]

func previews() -> bool:
	return not _preview.is_empty()

## Steht diese Zeile (TIERS.size() = der Aufstieg) gerade als Verbesserung da?
func is_better(row: int) -> bool:
	return _improves(row, _target[row], _preview[row]) if previews() else _better[row]

static func text_width(text: String, px: int, track: float) -> float:
	var w := 0.0
	for ch in text:
		w += _char_width(ch, px) + track
	return maxf(w - track, 0.0)

static func _char_width(ch: String, px: int) -> float:
	return FONT.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x

func _process(delta: float) -> void:
	tick(delta)

## Ein Zeitschritt (auch für Tests).
func tick(delta: float) -> void:
	_clock += delta
	var since := _clock - _count_t0
	var counting := since < COUNT_TIME + GREEN_HOLD
	if counting:
		var u := 1.0 - pow(1.0 - clampf(since / COUNT_TIME, 0.0, 1.0), 3.0)
		for i in _shown.size():
			_shown[i] = lerpf(_from[i], _target[i], u)
	else:
		_shown = _target.duplicate()
		_better.fill(false)
	var busy := counting
	for t0 in _flash:
		busy = busy or _clock - t0 < FLASH_TIME
	queue_redraw()
	if not busy:
		set_process(false)

func flashing(row: int) -> bool:
	return _fade(row) > 0.0

func row_color(row: int) -> Color:
	var hue := Pack.rarity_color(TIERS[row])
	return _gain(hue, 1.0 + FLASH_GAIN * _fade(row))

func _fade(row: int) -> float:
	return clampf(1.0 - (_clock - _flash[row]) / FLASH_TIME, 0.0, 1.0)

static func _gain(c: Color, k: float) -> Color:
	return Color(c.r * k, c.g * k, c.b * k, c.a)

func _on_arc(x: float, top: float) -> Vector2:
	var dx := x - BASE.x * 0.5
	return Vector2(x, top + RADIUS - sqrt(RADIUS * RADIUS - dx * dx))

func _arc_line(top: float, x0: float, x1: float, c: Color, w: float) -> void:
	var pts := PackedVector2Array()
	for k in 41:
		pts.append(_on_arc(lerpf(x0, x1, k / 40.0), top))
	draw_polyline(pts, c, w, true)

## Setzt Text Zeichen für Zeichen auf den Bogen; x ist der linke Rand.
func _arc_text(x: float, top: float, text: String, px: int, c: Color, track: float, glow := false) -> void:
	for halo: bool in ([true, false] if glow else [false]):
		var pen := x
		for ch in text:
			var w := _char_width(ch, px)
			var mid := pen + w * 0.5
			draw_set_transform(_origin + _on_arc(mid, top) * _scale, asin((mid - BASE.x * 0.5) / RADIUS), Vector2.ONE * _scale)
			var at := Vector2(-w * 0.5, 0.0)
			if halo:
				draw_string_outline(FONT, at, ch, HORIZONTAL_ALIGNMENT_LEFT, -1, px, 16, Color(c, 0.07))
				draw_string_outline(FONT, at, ch, HORIZONTAL_ALIGNMENT_LEFT, -1, px, 8, Color(c, 0.12))
			else:
				draw_string(FONT, at, ch, HORIZONTAL_ALIGNMENT_LEFT, -1, px, c)
			pen += w + track
	draw_set_transform(_origin, 0.0, Vector2.ONE * _scale)

func _draw() -> void:
	_scale = minf(size.x / BASE.x, size.y / BASE.y)
	if _scale <= 0.0:
		return
	_origin = (size - BASE * _scale) * 0.5
	draw_set_transform(_origin, 0.0, Vector2.ONE * _scale)
	_arc_line(4.0, 6.0, BASE.x - 6.0, COPPER, 3.0)
	_arc_text((BASE.x - text_width(RULE, RULE_PX, RULE_TRACK)) * 0.5, RULE_BASE, RULE, RULE_PX, INK, RULE_TRACK)
	_arc_line(48.0, 6.0, BASE.x - 6.0, COPPER, 3.0)
	for row in TIERS.size():
		_draw_row(row)
	var rise := rise_text()
	_arc_text((BASE.x - text_width(rise, RISE_PX, RISE_TRACK)) * 0.5, RISE_BASE, rise, RISE_PX,
		BETTER if is_better(TIERS.size()) else INK, RISE_TRACK)

func _draw_row(row: int) -> void:
	var base := ROW_BASE + ROW_STEP * float(row)
	var ink := row_color(row)
	var glow := flashing(row)
	_arc_text(NAME_X, base, Pack.rarity_name(TIERS[row]).to_upper(), ROW_PX, ink, NAME_TRACK, glow)
	var share := shown_text(row)
	_arc_text(SHARE_END - text_width(share, ROW_PX, SHARE_TRACK), base, share, ROW_PX, BETTER if is_better(row) else ink, SHARE_TRACK, glow)
	var under := base + TRACE_DROP
	_arc_line(under, TRACE_X, BASE.x - TRACE_X, _gain(COPPER, 0.5), 4.0)
	var end := lerpf(TRACE_X, BASE.x - TRACE_X, clampf(values()[row], 0.0, 1.0))
	if end - TRACE_X > 1.0:
		_arc_line(under, TRACE_X, end, Color(ink, 0.18), 13.0)
		_arc_line(under, TRACE_X, end, ink, 4.0)
	for x: float in [TRACE_X, BASE.x - TRACE_X]:
		draw_circle(_on_arc(x, under), 7.0, COPPER)
		draw_circle(_on_arc(x, under), 3.0, HOLE)
