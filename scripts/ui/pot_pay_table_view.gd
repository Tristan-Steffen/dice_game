class_name PotPayTableView
extends Control
## Die GEWINNTAFEL rechts der Grube (docs/plan_topf_beute.md): Regelbögen wie auf dem Filz eines
## Blackjack-Tisches, als Bestückungsdruck. Je Seltenheit ein Bogen mit Topf-Preis, darunter ein
## Leiterzug, der sich bis zum Preis füllt, und ein Lötauge mit der Stückzahl, die der Wert nach dem
## Boss kauft. Nimmt keine Klicks; seat ist der EINE Schreiber.

const RULE := "TOPF ZAHLT NACH DEM BOSS"
const FONT := preload("res://assets/fonts/BarlowCondensed-Bold.ttf")
## Entwurfsmaß; die Tafel skaliert als Ganzes in ihr Rechteck.
const BASE := Vector2(412.0, 442.0)
const RADIUS := 560.0
const RULE_PX := 27
const RULE_BASE := 34.0
const RULE_TRACK := 3.5
const ROW_PX := 44
const ROW_BASE := 100.0
const ROW_STEP := 84.0
const NAME_X := 14.0
const NAME_TRACK := 1.5
const PRICE_END := BASE.x - 74.0
const PRICE_TRACK := 1.0
const TRACE_DROP := 19.0
const TRACE_X := 14.0
const PAD_X := BASE.x - 34.0
const PAD_OFFSET := Vector2(3.0, -14.0)
const PAD_R := 25.0
const PAD_HOLE_R := 20.5
const COUNT_PX := 32
const COUNT_ROOM := 34.0
## Mehr Ziffern faßt das Lötauge nicht lesbar.
const COUNT_LIMIT := 999

## Die Abstandszeile unter der letzten Reihe: was bis zum nächsten Stück fehlt.
const GAP_BASE := 414.0
const GAP_PX := 32
const GAP_TRACK := 1.5

const COPPER := Color(0.66, 0.5, 0.2)
const INK := Color(0.86, 0.83, 0.7)
const LACQUER := Color(0.024, 0.096, 0.074)
const HOLE := Color(0.004, 0.012, 0.012)
const LOSS_COLOR := Color(1.0, 0.32, 0.32)
## Anteil der Kennfarbe, solange der Wert keins kauft; gewonnen leuchtet die Zeile darüber hinaus.
const UNLIT := 0.5
const LIT_GAIN := 1.15
const FLASH_TIME := 0.9
const FLASH_GAIN := 0.9
## Die Stückzahl zählt je Stück so schnell; ein Rückgang leuchtet so lange rot.
const TICK_TIME := 0.12
const LOSS_TIME := 0.6
## Ein ganzer Leiterzug füllt sich in dieser Zeit.
const FILL_TIME := 0.8

var _target: Array[int] = [0, 0, 0, 0]
var _shown: Array[int] = [0, 0, 0, 0]
var _fill_target: Array[float] = [0.0, 0.0, 0.0, 0.0]
var _fill: Array[float] = [0.0, 0.0, 0.0, 0.0]
var _flash: Array[float] = [-100.0, -100.0, -100.0, -100.0]
var _loss: Array[float] = [-100.0, -100.0, -100.0, -100.0]
var _gap := {}
var _next_tick := 0.0
var _spend := false
var _clock := 0.0
var _scale := 1.0
var _origin := Vector2.ZERO

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)
	set_process(false)

## Der EINE Schreiber: state wie GameRun.pot_state() (counts in PotPrize.TIERS-Folge; spend = das
## Nehmen zählt herunter, das blitzt statt rot). Nur der Wechsel zählt; die Zahl läuft Stück für Stück.
func seat(state: Dictionary) -> void:
	_spend = bool(state.get("spend", false))
	var counts := counts_of(state)
	var fills := fills_of(worth_of(state), counts)
	var gap: Dictionary = state.get("next_gap", {})
	if gap != _gap:
		_gap = gap.duplicate()
		queue_redraw()
	if counts == _target and fills == _fill_target:
		return
	_target = counts
	_fill_target = fills
	set_process(true)

## Springt ans Ende: Zahlen und Leiterzüge stehen, kein Blitz.
func settle_hard() -> void:
	_shown = _target.duplicate()
	_fill = _fill_target.duplicate()
	for i in _flash.size():
		_flash[i] = -100.0
		_loss[i] = -100.0
	set_process(false)
	queue_redraw()

## Eine Prägung: die Zeile ihrer Stufe blitzt auf.
func flash(tier: int) -> void:
	var row := PotPrize.TIERS.find(tier)
	if row < 0:
		return
	_flash[row] = _clock
	set_process(true)

static func counts_of(state: Dictionary) -> Array[int]:
	var raw: Array = state.get("counts", [])
	var out: Array[int] = []
	for i in PotPrize.TIERS.size():
		out.append(maxi(int(raw[i]), 0) if i < raw.size() else 0)
	return out

## Der Wert, der nach dem Boss kauft; ein gesperrter Topf kauft nichts.
static func worth_of(state: Dictionary) -> int:
	return 0 if String(state.get("locked", "")) != "" else maxi(int(state.get("take_value", 0)), 0)

## Füllung je Stufe: gekauft voll, sonst was die höheren Stufen übriglassen im Verhältnis zum Preis.
## So ist ein Leiterzug genau dann voll, wenn seine Zeile leuchtet.
static func fills_of(worth: int, counts: Array[int]) -> Array[float]:
	var out: Array[float] = []
	var rest := worth
	for i in PotPrize.TIERS.size():
		var price := PotPrize.price(PotPrize.TIERS[i])
		out.append(1.0 if counts[i] > 0 else clampf(float(rest) / float(price), 0.0, 1.0))
		rest = maxi(rest - counts[i] * price, 0)
	return out

static func name_text(row: int) -> String:
	return Pack.rarity_name(PotPrize.TIERS[row]).to_upper()

static func price_text(row: int) -> String:
	return PotReadoutView.group_digits(PotPrize.price(PotPrize.TIERS[row]))

## Leer, solange der Wert keins kauft.
static func count_text(count: int) -> String:
	if count <= 0:
		return ""
	return str(count) if count <= COUNT_LIMIT else "%d+" % COUNT_LIMIT

static func count_px(text: String) -> int:
	var px := COUNT_PX
	while px > 8 and text_width(text, px, 0.0) > COUNT_ROOM:
		px -= 1
	return px

static func text_width(text: String, px: int, track: float) -> float:
	var w := 0.0
	for ch in text:
		w += _char_width(ch, px) + track
	return maxf(w - track, 0.0)

static func _char_width(ch: String, px: int) -> float:
	return FONT.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x

## „NOCH 37 BIS GEWÖHNLICH“; leer ohne Abstand (gesperrter Topf, beim Nehmen).
static func gap_text(gap: Dictionary) -> String:
	if gap.is_empty():
		return ""
	return "NOCH %s BIS %s" % [PotReadoutView.group_digits(int(gap["gems"])), Pack.rarity_name(int(gap["tier"])).to_upper()]

func shown_gap() -> String:
	return gap_text(_gap)

func shown_counts() -> Array[int]:
	return _shown.duplicate()

func shown_fills() -> Array[float]:
	return _fill.duplicate()

func _process(delta: float) -> void:
	tick(delta)

## Ein Zeitschritt (auch für Tests).
func tick(delta: float) -> void:
	_clock += delta
	if _shown != _target and _clock >= _next_tick:
		_next_tick = _clock + TICK_TIME
		for i in _shown.size():
			if _shown[i] < _target[i]:
				_shown[i] += 1
			elif _shown[i] > _target[i]:
				_shown[i] -= 1
				if _spend:
					_flash[i] = _clock
				else:
					_loss[i] = _clock
	for i in _fill.size():
		_fill[i] = move_toward(_fill[i], _fill_target[i], delta / FILL_TIME)
	var busy := _shown != _target or _fill != _fill_target
	for i in _flash.size():
		busy = busy or _clock - _flash[i] < FLASH_TIME or _clock - _loss[i] < LOSS_TIME
	queue_redraw()
	if not busy:
		set_process(false)

func is_lit(row: int) -> bool:
	return _shown[row] > 0

## Druckfarbe einer Zeile: matt im Lack, gekauft leuchtend, im Blitz heller.
func row_color(row: int) -> Color:
	var hue := Pack.rarity_color(PotPrize.TIERS[row])
	var ink := _gain(hue, LIT_GAIN) if is_lit(row) else LACQUER.lerp(hue, UNLIT)
	return ink.lerp(_gain(hue, 1.0 + FLASH_GAIN), _fade(_flash[row], FLASH_TIME))

## Die Stückzahl leuchtet bei einem Rückgang rot.
func count_color(row: int) -> Color:
	return row_color(row).lerp(LOSS_COLOR, _fade(_loss[row], LOSS_TIME))

func _fade(since: float, span: float) -> float:
	return clampf(1.0 - (_clock - since) / span, 0.0, 1.0)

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
func _arc_text(x: float, top: float, text: String, px: int, c: Color, track: float, glow: bool) -> void:
	for halo: bool in ([true, false] if glow else [false]):
		var pen := x
		for ch in text:
			var w := _char_width(ch, px)
			var mid := pen + w * 0.5
			draw_set_transform(_origin + _on_arc(mid, top) * _scale, asin((mid - BASE.x * 0.5) / RADIUS),
				Vector2.ONE * _scale)
			_glyph(Vector2(-w * 0.5, 0.0), ch, px, c, halo)
			pen += w + track
	draw_set_transform(_origin, 0.0, Vector2.ONE * _scale)

func _glyph(at: Vector2, text: String, px: int, c: Color, halo: bool) -> void:
	if not halo:
		draw_string(FONT, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, c)
		return
	draw_string_outline(FONT, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, 16, Color(c, 0.07))
	draw_string_outline(FONT, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, 8, Color(c, 0.12))

func _draw() -> void:
	_scale = minf(size.x / BASE.x, size.y / BASE.y)
	if _scale <= 0.0:
		return
	_origin = (size - BASE * _scale) * 0.5
	draw_set_transform(_origin, 0.0, Vector2.ONE * _scale)
	_arc_line(4.0, 6.0, BASE.x - 6.0, COPPER, 3.0)
	_arc_text((BASE.x - text_width(RULE, RULE_PX, RULE_TRACK)) * 0.5, RULE_BASE, RULE, RULE_PX, INK, RULE_TRACK, false)
	_arc_line(46.0, 6.0, BASE.x - 6.0, COPPER, 3.0)
	for row in PotPrize.TIERS.size():
		_draw_row(row)
	var gap := shown_gap()
	if gap != "":
		_arc_text((BASE.x - text_width(gap, GAP_PX, GAP_TRACK)) * 0.5, GAP_BASE, gap, GAP_PX,
			Pack.rarity_color(int(_gap["tier"])), GAP_TRACK, false)

func _draw_row(row: int) -> void:
	var base := ROW_BASE + ROW_STEP * float(row)
	var hue := Pack.rarity_color(PotPrize.TIERS[row])
	var ink := row_color(row)
	var lit := is_lit(row)
	var glow := lit or _fade(_flash[row], FLASH_TIME) > 0.0
	_arc_text(NAME_X, base, name_text(row), ROW_PX, ink, NAME_TRACK, glow)
	var price := price_text(row)
	_arc_text(PRICE_END - text_width(price, ROW_PX, PRICE_TRACK), base, price, ROW_PX, ink, PRICE_TRACK, glow)
	# Beim letzten verlorenen Stück bleibt das Auge rot, bis der Rückgang verklungen ist.
	var pad := _on_arc(PAD_X, base) + PAD_OFFSET
	var loss := _fade(_loss[row], LOSS_TIME)
	draw_circle(pad, PAD_R, COPPER if lit else _gain(COPPER, 0.55))
	draw_circle(pad, PAD_HOLE_R, HOLE)
	if lit or loss > 0.0:
		draw_circle(pad, PAD_HOLE_R, Color(hue.lerp(LOSS_COLOR, loss), 0.22 if lit else 0.5 * loss))
	var count := count_text(_shown[row])
	if count != "":
		var px := count_px(count)
		var at := pad + Vector2(-text_width(count, px, 0.0) * 0.5, float(px) * 0.35)
		_glyph(at, count, px, count_color(row), true)
		_glyph(at, count, px, count_color(row), false)
	var under := base + TRACE_DROP
	_arc_line(under, TRACE_X, BASE.x - TRACE_X, _gain(COPPER, 0.5), 4.0)
	if _fill[row] > 0.0:
		var end := lerpf(TRACE_X, BASE.x - TRACE_X, _fill[row])
		_arc_line(under, TRACE_X, end, Color(hue, 0.18), 13.0)
		_arc_line(under, TRACE_X, end, hue, 4.0)
	for x: float in [TRACE_X, BASE.x - TRACE_X]:
		draw_circle(_on_arc(x, under), 7.0, COPPER)
		draw_circle(_on_arc(x, under), 3.0, HOLE)

## Was ein Topf-Stück tut, für die Auskunft der Grube.
static func item_body(item: Dictionary) -> String:
	var tier := Pack.rarity_name(int(item.get("tier", 0))).capitalize()
	match String(item.get("kind", "")):
		PotPrize.ITEM_PART:
			return "%s · Modul\n%s" % [tier, (item["part"] as ComboPart).description]
		PotPrize.ITEM_CHARM:
			return "%s · Charm\n%s" % [tier, (item["charm"] as Charm).description]
		PotPrize.ITEM_MONEY:
			return "%s · Geld\nGehört dir, sobald du den Topf nimmst." % tier
		PotPrize.ITEM_ENERGY:
			return "%s · Energie\nLädt deinen Speicher, sobald du den Topf nimmst; was nicht hineinpaßt, verfällt." % tier
		PotPrize.ITEM_POWERBANK:
			return "%s · Speicher\nDein Energie-Speicher wächst um %d, sobald du den Topf nimmst." % [tier, GameRun.ENERGY_ROW]
	var pack: Pack = item.get("pack")
	return "%s · Beute\n%s" % [tier, Pack.info_body(pack) if pack != null else ""]

## Die Wirkung eines Stücks, das sofort gezahlt wird, in einer Zeile.
static func item_effect(item: Dictionary) -> String:
	match String(item.get("kind", "")):
		PotPrize.ITEM_MONEY, PotPrize.ITEM_ENERGY:
			return "Gezahlt wird, sobald der Abschnitt voll ist."
		PotPrize.ITEM_POWERBANK:
			return "Dein Energie-Speicher wächst um %d." % GameRun.ENERGY_ROW
		PotPrize.ITEM_PROJECTOR:
			return "Ein weiterer Platz für einen Charm."
	var pack: Pack = item.get("pack")
	var net := Pack.net_line(pack) if pack != null else ""
	return net if net != "" else item_body(item).get_slice("\n", 1)
