class_name CountView
extends Control
## Die Zählung unter der Würfelreihe, reine Funktion aus Zeitplan (CountPlan) und Uhr: BASIS und MULT als zwei Platten;
## beim Krit liegt der Mult so oft da, wie der Faktor sagt, und verschmilzt; danach bleibt je Krit eine MARKE am unteren
## Rand der Grube. Zuletzt liegt die Basis mult-mal da und faltet sich zur Gesamtzahl (PitTotalView).
## Gezeichnet wird in Einheiten: das Feld ist ROOM breit, sein Mittelpunkt ist der Ursprung.

const FONT := preload("res://assets/fonts/BarlowCondensed-Bold.ttf")
const BASE := PitScoreView.BASE_COLOR
const MULT := PitScoreView.MULT_COLOR
const CRIT := Color("#ff2e88")
const TOTAL := Color("#ffe11a")
const HEAD := Color("#eef1ff")
const GROUND := Color(0.035, 0.055, 0.14, 0.95)
const CRIT_GROUND := Color(0.19, 0.025, 0.12, 0.97)
const CRIT_DEEP := Color(0.45, 0.04, 0.25, 0.98)

## Der Schacht ist so viele Einheiten breit.
const WELL_UNITS := 520.0
const ROOM := 400.0
const HIGH := 60.0
const GAP := 14.0
## Mitte des Felds in Anteilen der Schachthöhe; die Gesamtzahl steht an derselben Stelle.
const FIELD_SHARE := 0.345
const MARK_BOTTOM := 0.985
const MARK_ROOM := 330.0
const MARK_STEP := 50.0
const MARK_POP := 0.28
const FLY_TIME := 0.16
const MAX_COPIES := 25
const MAX_TILES := 240
const CARD_HIGH := 28.0
## Hier läuft der Lichtweg einer Marke an der Gesamtzahl vorbei.
const TRACE_SIDE := 241.0

var plan := {}
var clock := 0.0
## Marke unter dem Zeiger, -1 = keine.
var hovered := -1
## Die Gesamtzahl steht (PitTotalView); ihre Rechnung nur, solange sie zu dieser Zählung gehört.
var formula_shown := true
var marks_shown := true
var _unit := 1.0
var _origin := Vector2.ZERO
var _well := Rect2()
var _rim := PackedVector2Array()
var _trace := PackedVector2Array()

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false

## well = der Schacht in Display-Pixeln, rim = der Umriß der Öffnung darin.
func place(well: Rect2, rim: PackedVector2Array) -> void:
	_well = well
	_rim = rim
	_unit = well.size.x / WELL_UNITS
	_origin = field_center(well)
	queue_redraw()

static func field_center(well: Rect2) -> Vector2:
	return Vector2(well.get_center().x, well.position.y + well.size.y * FIELD_SHARE)

func seat(p_plan: Dictionary, at: float) -> void:
	plan = p_plan
	clock = at
	visible = not plan.is_empty()
	queue_redraw()

func clear() -> void:
	hovered = -1
	_trace = PackedVector2Array()
	formula_shown = true
	seat({}, 0.0)

## Zählt gerade oder zeigt ihre Marken.
func running() -> bool:
	return not plan.is_empty()

func merged() -> bool:
	return running() and clock >= float(plan["end"])

## Wohin das Licht eines Schlags fährt: die Oberkante der Platte, wie sie bei seiner Ankunft steht.
func anchor(target: String, beat := {}) -> Vector2:
	var base := float(beat.get("base_before", 0.0))
	var mult := float(beat.get("mult_before", 0.0))
	var spots := _spots(base, mult)
	var x: float = spots["base"].get_center().x if target == "base" else spots["mult"].get_center().x
	return _px(Vector2(x, -HIGH * 0.5))

#region Zeiger

func mark_at(px: Vector2) -> int:
	if not running() or not marks_shown or clock < float(plan["end"]):
		return -1
	var marks: Array = plan["marks"]
	for i in marks.size():
		if _mark_rect(i, marks.size(), marks[i]).grow(3.0).has_point((px - _origin) / _unit):
			return i
	return -1

## trace = der Weg des Lichts von der Quelle bis ans Feld; er leuchtet mit der Marke.
func set_hovered(i: int, trace := PackedVector2Array()) -> void:
	if i == hovered:
		return
	hovered = i
	_trace = trace
	queue_redraw()

## Mitte einer Marke in Display-Pixeln.
func mark_px(i: int) -> Vector2:
	var marks: Array = plan["marks"]
	return _px(_mark_rect(i, marks.size(), marks[i]).get_center())

## Die Auskunft einer Marke: {who, factor, before, after}; bei einer geteilten steht statt des Wegs ihr Gesamtfaktor.
static func readout(mark: Dictionary) -> Dictionary:
	var crits: Array = mark["crits"]
	if bool(mark["rest"]):
		return {"who": "%d weitere Krits" % crits.size(), "factor": "×" + number(CountPlan.factor_of(mark)), "before": "", "after": ""}
	if crits.size() > 1:
		return {"who": "%d× %s" % [crits.size(), mark["who"]], "factor": "×" + number(mark["crit"]), "before": "zusammen",
			"after": "×" + number(CountPlan.factor_of(mark))}
	return {"who": mark["who"], "factor": "×" + number(mark["crit"]), "before": number(crits[0]["mult_before"]),
		"after": number(crits[0]["mult"])}

static func number(value: float) -> String:
	return BigNumber.decimal(value, 2) if absf(value) < 1000000.0 else BigNumber.short(value)

#endregion

#region Maße

func _px(at: Vector2) -> Vector2:
	return _origin + at * _unit

func _wide(text: String, px: float) -> float:
	return FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 100).x * px / 100.0

## Die beiden Platten nebeneinander, mittig; wird das Feld zu eng, schrumpft die Schrift.
func _spots(base: float, mult: float) -> Dictionary:
	var texts := [number(base), "×" + number(mult)]
	var px := 54.0
	var wide := Vector2.ZERO
	while true:
		wide = Vector2(maxf(86.0, _wide(texts[0], px * 0.88) + 30.0), maxf(96.0, _wide(texts[1], px) + 32.0))
		if wide.x + wide.y + GAP <= ROOM or px <= 16.0:
			break
		px -= 2.0
	var left := -(wide.x + wide.y + GAP) * 0.5
	return {"base": Rect2(left, -HIGH * 0.5, wide.x, HIGH), "mult": Rect2(left + wide.x + GAP, -HIGH * 0.5, wide.y, HIGH),
		"base_px": px * 0.88, "mult_px": px}

static func _blend(a: Dictionary, b: Dictionary, p: float) -> Dictionary:
	var out := {}
	for field: String in b:
		out[field] = Rect2((a[field] as Rect2).position.lerp(b[field].position, p), (a[field] as Rect2).size.lerp(b[field].size, p)) \
			if b[field] is Rect2 else lerpf(a[field], b[field], p)
	return out

static func columns_of(count: int) -> int:
	if count <= 3:
		return count
	if count == 4:
		return 2
	return 3 if count <= 9 else (4 if count <= 16 else 5)

## Faktor als Raster: so viele Zellen, wie er sagt, die letzte bei einem Bruch nur angeschnitten. Mitte = Ursprung.
static func grid(factor: float, cell: Vector2, gap: float) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var count := ceili(factor - 0.000001)
	var part := fposmod(factor, 1.0)
	if part < 0.001:
		part = 1.0
	if count > MAX_COPIES:
		count = MAX_COPIES
		part = 1.0
	var cols := columns_of(count)
	var rows := ceili(float(count) / cols)
	for i in count:
		var row := i / cols
		var in_row := mini(cols, count - row * cols)
		var row_wide := (in_row - 1) * (cell.x + gap) + (cell.x * part if row == rows - 1 else cell.x)
		out.append({"rect": Rect2(Vector2(-row_wide * 0.5 + (i - row * cols) * (cell.x + gap),
			(row - (rows - 1) * 0.5) * (cell.y + gap) - cell.y * 0.5), Vector2(cell.x * part if i == count - 1 else cell.x, cell.y)), "full": cell.x})
	return out

static func grid_high(factor: float, cell: Vector2, gap: float) -> float:
	var count := mini(ceili(factor - 0.000001), MAX_COPIES)
	var rows := ceili(float(count) / columns_of(count))
	return rows * cell.y + (rows - 1) * gap

func _bottom() -> float:
	return (_well.position.y + _well.size.y * MARK_BOTTOM - _origin.y) / _unit

func _mark_step(count: int) -> float:
	return minf(MARK_STEP, MARK_ROOM / maxf(1.0, count))

func _mark_scale(count: int) -> float:
	return minf(1.35, _mark_step(count) / 34.0)

func _mark_cell(count: int) -> Vector2:
	return Vector2(8.4, 6.4) * _mark_scale(count)

## Gleiche Zelle an jeder Marke: ihre FLÄCHE ist der Faktor.
func _mark_rect(i: int, count: int, mark: Dictionary) -> Rect2:
	var step := _mark_step(count)
	var wide := minf(step - 3.0, 46.0)
	var high := grid_high(mark["crit"], _mark_cell(count), 1.6) + 7.0 + 19.0 * _mark_scale(count)
	return Rect2(-count * step * 0.5 + step * (i + 0.5) - wide * 0.5, _bottom() - high, wide, high)

## Der Krit im Feld: BASIS klein, der Faktor, die Abbilder des Mult; die Gruppe steht mittig.
func _burst(beat: Dictionary) -> Dictionary:
	var x := float(beat["crit"])
	var text := number(beat["mult_before"])
	var weight := log(x) / log(2.0)
	var count := mini(ceili(x - 0.000001), MAX_COPIES)
	var cols := columns_of(count)
	var rows := ceili(float(count) / cols)
	var base_wide := maxf(44.0, _wide(number(beat["base_before"]), 24.0) + 18.0)
	var factor_px := minf(30.0 + 4.0 * weight, 46.0)
	var factor_wide := _wide("×" + number(x), factor_px) + 18.0
	var room := minf(280.0 if count == 4 else 316.0, ROOM - 16.0 - base_wide - factor_wide)
	var high: float = [0.0, 70.0, 94.0, 108.0, 112.0, 112.0][rows]
	var px := 50.0
	var cell := Vector2.ZERO
	while true:
		cell = Vector2(_wide(text, px) + 20.0, px + 6.0)
		if (minf(x, cols) * (cell.x + 5.0) <= room and rows * (cell.y + 5.0) <= high) or px <= 9.0:
			break
		px -= 1.0
	var wide := minf(x, cols) * (cell.x + 5.0) - 5.0
	var all := base_wide + 8.0 + factor_wide + 8.0 + wide
	var left := -all * 0.5
	var tall := rows * (cell.y + 5.0) - 5.0
	var mid := maxf(-HIGH * 0.5 - 5.0 + tall * 0.5, 0.0) if rows > 1 else 0.0
	return {"px": px, "text": text, "cell": cell, "rows": rows, "mid": mid, "factor_px": factor_px,
		"base": Rect2(left, -21.0, base_wide, 42.0), "factor": Vector2(left + base_wide + 8.0 + factor_wide * 0.5, mid),
		"factor_wide": factor_wide, "copies": Vector2(left + all - wide * 0.5, mid)}

#endregion

#region Malen

static func _seg(at: float, from: float, time: float) -> float:
	return clampf((at - from) / maxf(time, 0.0001), 0.0, 1.0)

static func _out(p: float) -> float:
	return 1.0 - pow(1.0 - p, 3.0)

static func _in(p: float) -> float:
	return p * p * p

static func _back(p: float) -> float:
	var q := p - 1.0
	return 1.0 + 2.70158 * q * q * q + 1.70158 * q * q

func _plate(rect: Rect2, color: Color, alpha := 1.0, hot := 0.0, ground := GROUND, edge := 1.6, radius := 7.0, around := 1.0) -> void:
	if alpha <= 0.003:
		return
	var mid := rect.get_center()
	rect = Rect2(mid + (rect.position - mid) * around, rect.size * around)
	var box := StyleBoxFlat.new()
	box.bg_color = Color(ground.lerp(color, 0.5 * hot), ground.a * alpha)
	box.border_color = Color(color.lerp(Color.WHITE, 0.15 + 0.6 * hot), alpha)
	box.set_border_width_all(maxi(1, roundi(edge * _unit)))
	box.set_corner_radius_all(roundi(minf(radius, minf(rect.size.x, rect.size.y) * 0.5) * _unit))
	box.shadow_color = Color(color, (0.16 + 0.34 * hot) * alpha)
	box.shadow_size = roundi((5.0 + 6.0 * hot) * _unit * minf(1.0, rect.size.y / 30.0))
	var at := Rect2(_px(rect.position), rect.size * _unit)
	draw_style_box(box, at)
	# Glanz auf der oberen Hälfte.
	var inset := edge * _unit
	draw_rect(Rect2(at.position + Vector2(inset * 2.0, inset), Vector2(at.size.x - inset * 4.0, at.size.y * 0.4)), Color(1, 1, 1, 0.05 * alpha))

## Text um seine Mitte.
func _say(text: String, mid: Vector2, px: float, color: Color, alpha := 1.0, glow := 0.0, glow_color := Color.TRANSPARENT) -> void:
	var size_px := roundi(px * _unit)
	if alpha <= 0.003 or text == "" or size_px < 4:
		return
	var wide := FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px).x
	var at := _px(mid) + Vector2(-wide * 0.5, (FONT.get_ascent(size_px) - FONT.get_descent(size_px)) * 0.5)
	if glow > 0.0:
		var tint := glow_color if glow_color.a > 0.0 else color
		for i in 3:
			draw_string_outline(FONT, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px, roundi(size_px * (0.42 - 0.12 * i)),
				Color(tint, glow * alpha * 0.13))
	draw_string_outline(FONT, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px, maxi(2, roundi(size_px * 0.1)), Color(0.01, 0.01, 0.04, 0.8 * alpha))
	draw_string(FONT, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size_px, Color(color, alpha))

func _ring(mid: Vector2, radius: float, width: float, color: Color) -> void:
	if color.a > 0.003 and width > 0.1:
		draw_set_transform(_px(mid), 0.0, Vector2(1.0, 0.42))
		draw_arc(Vector2.ZERO, radius * _unit, 0.0, TAU, 48, color, width * _unit, true)
		draw_set_transform(Vector2.ZERO)

func _line(points: PackedVector2Array, color: Color, width: float, alpha: float) -> void:
	if points.size() < 2 or alpha <= 0.003:
		return
	for layer: Vector2 in [Vector2(4.0, 0.1), Vector2(2.2, 0.22), Vector2(1.0, 0.95)]:
		draw_polyline(points, Color(color, layer.y * alpha), width * layer.x * _unit, true)

func _draw() -> void:
	if plan.is_empty():
		return
	var beats: Array = plan["beats"]
	var crit := {}
	var now := {}
	var fresh := {}
	var glow := 0.0
	var near := 0.0
	for beat: Dictionary in beats:
		if clock >= float(beat["land"]):
			now = beat
		if CountPlan.is_crit(beat):
			if clock >= float(beat["at"]):
				near = maxf(near, 1.0 - _seg(clock, beat["at"], 0.5))
				if clock < float(beat["land"]):
					crit = beat
				else:
					glow += log(float(beat["crit"])) / log(2.0)
					if clock < float(beat["land"]) + FLY_TIME:
						fresh = beat
		elif bool(beat["all"]) and clock >= float(beat["land"]):
			for hit: Dictionary in beat["crits"]:
				glow += log(float(hit["crit"])) / log(2.0)
	_draw_rim(clampf(glow / 14.0, 0.0, 1.0) * 0.6 + near * 0.7, near)
	_draw_veil(crit)
	if clock < float(plan["merge_at"]):
		_draw_field(now, crit)
	elif not merged():
		_draw_merge()
	_draw_marks(crit)
	if not crit.is_empty():
		_draw_burst(crit)
	elif not fresh.is_empty() and clock < float(plan["merge_at"]):
		_draw_fly(fresh)
	if clock >= float(plan["merge_at"]) and formula_shown:
		_draw_formula()
	if hovered >= 0 and hovered < (plan["marks"] as Array).size():
		_draw_readout(plan["marks"][hovered])

## Der Rand der Öffnung glüht mit jedem Krit etwas mehr und bleibt so.
func _draw_rim(heat: float, near: float) -> void:
	_line(_rim, CRIT.lerp(Color.WHITE, 0.45 * near), 2.4 + 1.6 * near, clampf(heat * 1.5, 0.0, 1.0))

## Starke Krits und das Luftholen vor einer großen Gesamtzahl dunkeln die Anzeige ringsum ab.
func _draw_veil(crit: Dictionary) -> void:
	var dark := 0.0
	if not crit.is_empty() and bool(crit["record"]):
		dark = _seg(clock, crit["at"], 0.08) * minf(0.55, 0.2 + 0.13 * log(float(crit["crit"])) / log(2.0))
	if bool(plan["big"]) and clock >= float(plan["merge_at"]):
		dark = maxf(dark, 0.62 * _out(_seg(clock, plan["merge_at"], 0.2)) * (1.0 - _out(_seg(clock, plan["end"], 0.35))))
	if dark <= 0.01:
		return
	var all := Rect2(-position, get_parent_area_size())
	var veil := Color(0.01, 0.012, 0.05, dark)
	draw_rect(Rect2(all.position, Vector2(all.size.x, _well.position.y - all.position.y)), veil)
	draw_rect(Rect2(all.position.x, _well.end.y, all.size.x, all.end.y - _well.end.y), veil)
	draw_rect(Rect2(all.position.x, _well.position.y, _well.position.x - all.position.x, _well.size.y), veil)
	draw_rect(Rect2(_well.end.x, _well.position.y, all.end.x - _well.end.x, _well.size.y), veil)

func _draw_field(now: Dictionary, crit: Dictionary) -> void:
	var first: Dictionary = plan["beats"][0]
	var open := _out(_seg(clock, minf(float(first["launch"]), 0.12), 0.2))
	var base := float(now.get("base", 0.0))
	var mult := float(now.get("mult", 0.0))
	var land := float(now.get("land", -10.0))
	var spots := _blend(_spots(now.get("base_before", 0.0), now.get("mult_before", 0.0)), _spots(base, mult), _out(_seg(clock, land, 0.13)))
	var lit := 1.0 - _out(_seg(clock, land, 0.3))
	var base_up := lit if base != float(now.get("base_before", 0.0)) else 0.0
	var mult_up := lit if mult != float(now.get("mult_before", 0.0)) else 0.0
	if not crit.is_empty():
		# Die Basis weicht dem Krit nach links, sie verschwindet nicht.
		var burst := _burst(crit)
		var p := clampf(_unfold(crit), 0.0, 1.0)
		var rect := Rect2((spots["base"] as Rect2).position.lerp(burst["base"].position, p), (spots["base"] as Rect2).size.lerp(burst["base"].size, p))
		_plate(rect, BASE, open)
		_say(number(base), rect.get_center() - Vector2(0.0, 4.0 * (1.0 - p)), lerpf(spots["base_px"], 24.0, p), BASE, open, 0.4)
		return
	var base_rect: Rect2 = spots["base"]
	_plate(base_rect, BASE, open, base_up * 0.35, GROUND, 1.6, 7.0, 1.0 + 0.05 * base_up)
	if base != 0.0:
		_say(number(base), base_rect.get_center() - Vector2(0.0, 5.0), float(spots["base_px"]) * (1.0 + 0.2 * base_up), BASE.lerp(Color.WHITE, 0.6 * base_up), open, 0.4)
	_say("BASIS", Vector2(base_rect.get_center().x, HIGH * 0.5 - 8.0), 12.0, BASE, open * 0.85)
	var hit := CountPlan.is_crit(now) or bool(now.get("all", false)) and not (now.get("crits", []) as Array).is_empty()
	var weight := log(float(now["crit"])) / log(2.0) if hit else 0.0
	var shake := sin(clock * 95.0) * 3.2 * minf(1.6, weight) * (1.0 - _seg(clock, land, 0.22))
	var mult_rect: Rect2 = spots["mult"]
	mult_rect.position.x += shake
	var punch := (0.24 + 0.1 * weight if hit else 0.2) * mult_up
	_plate(mult_rect, MULT.lerp(CRIT, mult_up) if hit else MULT, open, mult_up * (0.8 if hit else 0.35), GROUND, 1.8, 7.0, 1.0 + 0.4 * punch)
	if mult != 0.0:
		_say("×" + number(mult), mult_rect.get_center() - Vector2(0.0, 5.0), float(spots["mult_px"]) * (1.0 + punch), MULT.lerp(Color.WHITE, 0.7 * mult_up),
			open, 0.4 + 0.6 * mult_up, CRIT if hit and mult_up > 0.2 else MULT)
	_say("MULT", Vector2(mult_rect.get_center().x, HIGH * 0.5 - 8.0), 12.0, MULT, open * 0.85)
	if hit:
		var p := _seg(clock, land, 0.36)
		_ring(mult_rect.get_center(), 40.0 + (90.0 + 60.0 * weight) * _out(p), 5.0 * (1.0 - p), Color(CRIT, 0.7 * (1.0 - p)))

## 0 = der Mult liegt noch einmal da, 1 = so oft, wie der Faktor sagt; am Ende faltet er sich zurück.
func _unfold(beat: Dictionary) -> float:
	return _back(_seg(clock, beat["at"], beat["rise"])) * (1.0 - _in(_seg(clock, float(beat["land"]) - float(beat["fuse"]), beat["fuse"])))

func _draw_burst(beat: Dictionary) -> void:
	var burst := _burst(beat)
	var from: Vector2 = (_spots(beat["base_before"], beat["mult_before"])["mult"] as Rect2).get_center()
	var p := _unfold(beat)
	var fold := _in(_seg(clock, float(beat["land"]) - float(beat["fuse"]), beat["fuse"]))
	var flash := 1.0 - _seg(clock, beat["at"], 0.16)
	var cells := grid(beat["crit"], burst["cell"], 5.0)
	for i in range(cells.size() - 1, -1, -1):
		var rect: Rect2 = cells[i]["rect"]
		rect.position = (from - Vector2(cells[i]["full"], rect.size.y) * 0.5).lerp(rect.position + burst["copies"], p)
		var tint := MULT.lerp(Color.WHITE, maxf(flash * 0.7, fold))
		_plate(rect, CRIT, 1.0, maxf(flash * 0.8, fold * 0.9), CRIT_GROUND, 1.8, 6.0)
		var cut := rect.size.x < float(cells[i]["full"]) - 0.5
		if cut:
			# Ein Bruch ist ein angeschnittenes Abbild: die Zahl steht nur, soweit es reicht.
			_say_cut(burst["text"], rect, float(cells[i]["full"]), burst["px"], tint)
			var x := rect.end.x
			_line(PackedVector2Array([_px(Vector2(x, rect.position.y - 3.0)), _px(Vector2(x, rect.end.y + 3.0))]), CRIT, 2.0, 0.95 * (1.0 - fold))
		else:
			_say(burst["text"], rect.get_center(), burst["px"], tint, 1.0, 0.45)
	var seen := _seg(clock, float(beat["at"]) + 0.01, 0.05) * (1.0 - fold)
	var grown := lerpf(1.5, 1.0, _out(_seg(clock, float(beat["at"]) + 0.01, 0.12)))
	var size_now := Vector2(burst["factor_wide"], float(burst["factor_px"]) * 1.24)
	_plate(Rect2((burst["factor"] as Vector2) - size_now * 0.5, size_now), CRIT, seen, 0.5 * flash, CRIT_DEEP, 1.8, 5.0, grown)
	_say("×" + number(beat["crit"]), burst["factor"], float(burst["factor_px"]) * grown, Color.WHITE, seen, 0.9, CRIT)

## Zeichenweise bis zur Schnittkante.
func _say_cut(text: String, rect: Rect2, full: float, px: float, color: Color) -> void:
	var x := rect.position.x + (full - _wide(text, px)) * 0.5
	for letter in text:
		var wide := _wide(letter, px)
		if x + wide > rect.end.x - 2.0:
			return
		_say(letter, Vector2(x + wide * 0.5, rect.get_center().y), px, color, 1.0, 0.45)
		x += wide

## Das Raster schrumpft zu seiner Marke.
func _draw_fly(beat: Dictionary) -> void:
	var marks: Array = plan["marks"]
	var home := -1
	for i in marks.size():
		if beat in (marks[i]["crits"] as Array):
			home = i
	if home < 0:
		return
	var p := _seg(clock, beat["land"], FLY_TIME)
	p = p * p * (3.0 - 2.0 * p)
	var burst := _burst(beat)
	var count := _landed().size()
	var small := grid(beat["crit"], _mark_cell(count), 1.6)
	var spot := _mark_rect(mini(home, count - 1), count, marks[home])
	var cells := grid(beat["crit"], burst["cell"], 5.0)
	for i in cells.size():
		var a: Rect2 = cells[i]["rect"]
		a.position += burst["copies"]
		var b: Rect2 = small[i]["rect"]
		b.position += Vector2(spot.get_center().x, spot.position.y + 5.0 + grid_high(beat["crit"], _mark_cell(count), 1.6) * 0.5)
		draw_rect(Rect2(_px(a.position.lerp(b.position, p)), a.size.lerp(b.size, p) * _unit), Color(CRIT, 0.9 - 0.4 * p), false, 1.6 * _unit)

func _landed() -> Array:
	return (plan["marks"] as Array).filter(func(mark: Dictionary) -> bool: return clock >= float(mark["land"]))

func _draw_marks(crit: Dictionary) -> void:
	var marks := _landed()
	if marks.is_empty() or not marks_shown:
		return
	var count := marks.size()
	# Ein hohes Raster braucht den Platz bis hinunter.
	var alpha := 0.15 if not crit.is_empty() and int(_burst(crit)["rows"]) > 1 else 1.0
	var best := 1.0
	for mark: Dictionary in marks:
		best = maxf(best, float(mark["crit"]))
	var scaled := _mark_scale(count)
	var cell := _mark_cell(count)
	for i in count:
		var mark: Dictionary = marks[i]
		var rect := _mark_rect(i, count, mark)
		var on := i == hovered
		var flash := 1.0 - _seg(clock, mark["land"], MARK_POP)
		var seen := alpha * (0.4 if hovered >= 0 and not on else 1.0)
		var strong := is_equal_approx(float(mark["crit"]), best)
		_plate(rect, CRIT, seen, maxf(flash * 0.8, 0.35 if on else (0.16 if strong else 0.0)), CRIT_GROUND, 1.8 if on or strong else 1.1, 4.0,
			1.0 + 0.2 * _out(flash) + (0.08 if on else 0.0))
		var high := grid_high(mark["crit"], cell, 1.6)
		for bit in grid(mark["crit"], cell, 1.6):
			var r: Rect2 = bit["rect"]
			r.position += Vector2(rect.get_center().x, rect.position.y + 5.0 + high * 0.5)
			draw_rect(Rect2(_px(r.position), r.size * _unit), Color(CRIT.lerp(Color.WHITE, 0.5 if on else (0.35 if strong else 0.12)), seen))
		var crits := (mark["crits"] as Array).size()
		var text := "+%d" % crits if bool(mark["rest"]) else "×" + number(mark["crit"])
		_say(text, Vector2(rect.get_center().x, rect.end.y - 10.0 * scaled), 16.0 * scaled, Color.WHITE, seen, 0.7, CRIT)
		if crits > 1 and not bool(mark["rest"]):
			_say("%d×" % crits, Vector2(rect.get_center().x, rect.position.y - 7.0), 12.0, CRIT.lerp(Color.WHITE, 0.4), seen)

## Dieselbe Geste wie beim Krit: die Basis liegt mult-mal da, faltet sich, Stille, dann die Zahl.
func _draw_merge() -> void:
	var spread := _seg(clock, plan["spread_at"], float(plan["fold_at"]) - float(plan["spread_at"]))
	var fold := _in(_seg(clock, plan["fold_at"], float(plan["hush_at"]) - float(plan["fold_at"])))
	var wide := lerpf(lerpf(172.0, ROOM, _out(spread)), 150.0, fold)
	_plate(Rect2(-wide * 0.5, -HIGH * 0.5, wide, HIGH), TOTAL, _seg(clock, plan["merge_at"], 0.06), fold * 0.5)
	if fold >= 1.0:
		_line(PackedVector2Array([_px(Vector2(-46.0, 0.0)), _px(Vector2(46.0, 0.0))]), TOTAL, 2.4, 0.8)
		return
	var tiles := clampi(int(minf(float(plan["mult"]), MAX_TILES)), 1, MAX_TILES)
	var row := tiles <= 8
	var cols := tiles if row else maxi(6, roundi(sqrt(tiles * ROOM / HIGH / 1.27)))
	var rows := ceili(float(tiles) / cols)
	var cell := Vector2(minf((ROOM - 8.0) / cols, 92.0), 0.0)
	cell.y = HIGH - 10.0 if row else minf(HIGH / rows, cell.x * 0.95)
	var text := number(plan["base"])
	var px := minf(cell.y * 0.9, 46.0)
	px = minf(px, px * cell.x * 0.8 / maxf(_wide(text, px), 0.1))
	var alpha := 1.0 - fold * 0.4
	for i in ceili(tiles * pow(spread, 1.6)):
		var mid := Vector2((i % cols + 0.5 - cols * 0.5) * cell.x, (i / cols + 0.5 - rows * 0.5) * cell.y) * (1.0 - fold)
		draw_rect(Rect2(_px(mid - cell * 0.5 + Vector2.ONE * 0.7), (cell - Vector2.ONE * 1.4) * _unit), Color(BASE, (0.2 if px >= 7.0 else 0.7) * alpha))
		if px >= 7.0:
			_say(text, mid, px, BASE.lerp(Color.WHITE, 0.35), alpha)

## Die Rechnung auf der Oberkante der Gesamtzahl.
func _draw_formula() -> void:
	var texts := [number(plan["base"]), "×", number(plan["mult"])]
	var wide: Array = texts.map(func(text: String) -> float: return _wide(text, 19.0))
	var all: float = wide[0] + wide[1] + wide[2] + 36.0
	var y := -HIGH * 0.5 - (22.0 if merged() else 12.0)
	var alpha := _seg(clock, float(plan["merge_at"]) + 0.04, 0.1)
	_plate(Rect2(-all * 0.5, y - 12.0, all, 24.0), TOTAL, alpha, 0.0, Color(0.02, 0.04, 0.11), 1.2, 12.0)
	var x := -all * 0.5 + 12.0
	for i in 3:
		_say(texts[i], Vector2(x + wide[i] * 0.5, y), 19.0, [BASE, Color.WHITE, MULT][i], alpha)
		x += wide[i] + 6.0

## Wer kritete, wie stark, Mult vorher und nachher.
func _draw_readout(mark: Dictionary) -> void:
	var marks: Array = plan["marks"]
	var rect := _mark_rect(hovered, marks.size(), mark)
	if _trace.size() >= 2:
		var path := _trace.duplicate()
		# Um die Gesamtzahl herum, nie durch ihren Text.
		path.resize(maxi(1, path.size() - 2))
		var side := _px(Vector2(TRACE_SIDE * (1.0 if rect.get_center().x > 0.0 else -1.0), rect.position.y - 6.0))
		path.append(Vector2(side.x, path[-1].y))
		path.append(side)
		path.append(Vector2(_px(rect.get_center()).x, side.y))
		path.append(_px(Vector2(rect.get_center().x, rect.position.y)))
		_line(path, CRIT, 1.8, 1.0)
	var said := readout(mark)
	var items := [[said["who"], 17.0, HEAD], [said["factor"], 19.0, Color.WHITE], [said["before"], 19.0, Color("#d3b13c")], [said["after"], 19.0, MULT]]
	var arrow := String(said["before"]) != "" and (mark["crits"] as Array).size() == 1
	var all := 28.0 - 9.0 + (21.0 if arrow else 0.0)
	for i in 4:
		if String(items[i][0]) != "":
			all += _wide(items[i][0], items[i][1]) + (16.0 if i == 1 else 0.0) + 9.0
	var mid := Vector2(clampf(rect.get_center().x, -ROOM * 0.5 - 20.0 + all * 0.5, ROOM * 0.5 + 20.0 - all * 0.5), rect.position.y - CARD_HIGH * 0.5 - 4.0)
	_plate(Rect2(mid - Vector2(all, CARD_HIGH) * 0.5, Vector2(all, CARD_HIGH)), CRIT, 1.0, 0.0, Color(0.045, 0.06, 0.15), 1.6, 8.0)
	var x := mid.x - all * 0.5 + 14.0
	for i in 4:
		var text := String(items[i][0])
		if text == "":
			continue
		if i == 3 and arrow:
			draw_colored_polygon(PackedVector2Array([_px(Vector2(x + 1.0, mid.y - 5.5)), _px(Vector2(x + 10.0, mid.y)), _px(Vector2(x + 1.0, mid.y + 5.5))]), Color("#d3b13c"))
			x += 21.0
		var wide := _wide(text, items[i][1]) + (16.0 if i == 1 else 0.0)
		if i == 1:
			_plate(Rect2(x, mid.y - 10.5, wide, 21.0), CRIT, 1.0, 0.0, CRIT_DEEP, 1.2, 4.0)
		_say(text, Vector2(x + wide * 0.5, mid.y), items[i][1], items[i][2])
		x += wide + 9.0

#endregion
