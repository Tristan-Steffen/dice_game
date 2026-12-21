class_name PotPayTableView
extends Control
## Die GEWINNTAFEL rechts der Grube (docs/plan_topf_beute.md): ein Aufdruck auf dem Deck wie auf dem
## Filz eines Craps-Tisches, nur dünne Linien und Schrift. Je Seltenheit eine Zeile mit Topf-Preis und
## JETZT (was der Wert heute nach dem Boss kauft). Nimmt keine Klicks; seat ist der EINE Schreiber.

const HEADS: Array[String] = ["TOPF ZAHLT", "PREIS", "JETZT"]
const ROWS := 5
const COLS := 3
## Die Linien leuchten kühl, unter der Bloom-Schwelle; nur ein Blitz geht darüber.
const LINE_COLOR := Color(0.55, 0.74, 1.0, 0.55)
const HEAD_COLOR := Color(0.74, 0.84, 1.0, 0.9)
const LOSS_COLOR := Color(1.0, 0.32, 0.32)
const LINE_PX := 2.0
## Schrift höchstens dieser Anteil der Zeilenhöhe; je Fuge so viel Luft (in Schriftgrößen).
const FONT_SHARE := 0.46
const HEAD_SHARE := 0.8
const GAP_SHARE := 0.9
const PAD_SHARE := 0.2
const MIN_FONT := 8
const FLASH_TIME := 0.9
const FLASH_GAIN := 0.9
## JETZT zählt je Stück so schnell; ein Rückgang leuchtet so lange rot.
const TICK_TIME := 0.12
const LOSS_TIME := 0.6
## Mindestbreite der Zahlenspalten: so viele Ziffern passen immer.
const NUMBER_ROOM := "0.000"

var _labels: Array[Label] = []
var _target: Array[int] = [0, 0, 0, 0]
var _shown: Array[int] = [0, 0, 0, 0]
var _flash: Array[float] = [-100.0, -100.0, -100.0, -100.0]
var _loss: Array[float] = [-100.0, -100.0, -100.0, -100.0]
var _next_tick := 0.0
var _spend := false
var _clock := 0.0
var _lay: Dictionary = {}
var _lay_key: Array = []

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for r in ROWS:
		for c in COLS:
			var label := Label.new()
			label.name = "Zelle%d_%d" % [r, c]
			label.mouse_filter = Control.MOUSE_FILTER_IGNORE
			label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if c == 0 else HORIZONTAL_ALIGNMENT_RIGHT
			label.clip_text = false
			add_child(label)
			_labels.append(label)
	resized.connect(_refresh)
	set_process(false)
	_refresh()

## Der EINE Schreiber: state wie GameRun.pot_state() (counts in PotPrize.TIERS-Folge; spend = das
## Nehmen zählt herunter, das blitzt statt rot). Nur der Wechsel zählt; JETZT läuft Stück für Stück.
func seat(state: Dictionary) -> void:
	_spend = bool(state.get("spend", false))
	var counts := counts_of(state)
	if counts == _target:
		return
	_target = counts
	set_process(true)

## Springt ans Ende: JETZT steht, kein Blitz.
func settle_hard() -> void:
	_shown = _target.duplicate()
	for i in _flash.size():
		_flash[i] = -100.0
		_loss[i] = -100.0
	set_process(false)
	_refresh()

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

## Die Texte der Tafel: Kopf, dann je Stufe von oben Name, Topf-Preis, JETZT.
static func texts(counts: Array[int]) -> Array:
	var out: Array = [HEADS.duplicate()]
	for i in PotPrize.TIERS.size():
		var tier := PotPrize.TIERS[i]
		out.append([Pack.rarity_name(tier).to_upper(), PotReadoutView.group_digits(PotPrize.price(tier)),
			PotReadoutView.group_digits(counts[i] if i < counts.size() else 0)])
	return out

## Rein: Schriftgröße und Spalten (x, Breite) für diese Fläche und Texte. Die Schrift steigt hinab, bis
## jede Zelle ungeschnitten paßt; Zahlenspalten fassen immer NUMBER_ROOM.
static func layout(area: Vector2, rows: Array, font: Font) -> Dictionary:
	var row_h := area.y / float(ROWS)
	var size := maxi(int(row_h * FONT_SHARE), MIN_FONT)
	var widths := PackedFloat32Array([0.0, 0.0, 0.0])
	while true:
		widths = _widths(rows, font, size)
		var need := widths[0] + widths[1] + widths[2] + float(size) * (GAP_SHARE * 2.0 + PAD_SHARE * 2.0)
		if need <= area.x or size <= MIN_FONT:
			break
		size -= 1
	var pad := float(size) * PAD_SHARE
	var spare := maxf(area.x - (widths[0] + widths[1] + widths[2]) - pad * 2.0, 0.0)
	var gap := spare / 2.0
	var cols: Array[Vector2] = [Vector2(pad, widths[0]), Vector2(pad + widths[0] + gap, widths[1]),
		Vector2(pad + widths[0] + widths[1] + gap * 2.0, widths[2])]
	return {"font_size": size, "head_size": maxi(int(float(size) * HEAD_SHARE), MIN_FONT), "row_h": row_h,
		"cols": cols, "gap": gap}

static func _widths(rows: Array, font: Font, size: int) -> PackedFloat32Array:
	var out := PackedFloat32Array([0.0, 0.0, 0.0])
	for r in rows.size():
		for c in COLS:
			var text := String(rows[r][c])
			var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
			if c > 0:
				w = maxf(w, font.get_string_size(NUMBER_ROOM, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x)
			out[c] = maxf(out[c], w)
	return out

func cell(row: int, col: int) -> Label:
	return _labels[row * COLS + col]

func shown_counts() -> Array[int]:
	return _shown.duplicate()

func current_layout() -> Dictionary:
	return _lay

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
	var busy := _shown != _target
	for i in _flash.size():
		busy = busy or _clock - _flash[i] < FLASH_TIME or _clock - _loss[i] < LOSS_TIME
	_refresh()
	if not busy:
		set_process(false)

func _refresh() -> void:
	if _labels.is_empty():
		return
	var rows := texts(_shown)
	var font := get_theme_default_font()
	var key := [size, rows]
	if key != _lay_key:
		_lay_key = key
		_lay = layout(size, rows, font)
	var row_h := float(_lay.get("row_h", 0.0))
	var cols: Array = _lay.get("cols", [])
	for r in ROWS:
		for c in COLS:
			var label := cell(r, c)
			label.text = String(rows[r][c])
			label.add_theme_font_size_override("font_size", int(_lay["head_size"] if r == 0 else _lay["font_size"]))
			var col: Vector2 = cols[c] if c < cols.size() else Vector2.ZERO
			label.position = Vector2(col.x, row_h * float(r))
			label.size = Vector2(col.y, row_h)
			label.modulate = _tint(r, c)
	queue_redraw()

## Farbe einer Zelle: der Kopf kühl, die Zeilen in ihrer Seltenheit; Blitz heller, Rückgang rot.
func _tint(row: int, col: int) -> Color:
	if row == 0:
		return HEAD_COLOR
	var i := row - 1
	var base := Pack.rarity_color(PotPrize.TIERS[i])
	var since := _clock - _flash[i]
	if since >= 0.0 and since < FLASH_TIME:
		var k := 1.0 + FLASH_GAIN * (1.0 - since / FLASH_TIME)
		base = Color(base.r * k, base.g * k, base.b * k)
	var lost := _clock - _loss[i]
	if col == 2 and lost >= 0.0 and lost < LOSS_TIME:
		base = base.lerp(LOSS_COLOR, 1.0 - lost / LOSS_TIME)
	return base

func _draw() -> void:
	var row_h := float(_lay.get("row_h", 0.0))
	if row_h <= 0.0:
		return
	var w := size.x
	# Doppelte Linie oben und unten, eine kräftige unter dem Kopf, feine zwischen den Zeilen.
	draw_line(Vector2(0, 0), Vector2(w, 0), LINE_COLOR, LINE_PX)
	draw_line(Vector2(0, LINE_PX * 2.5), Vector2(w, LINE_PX * 2.5), Color(LINE_COLOR, LINE_COLOR.a * 0.5), LINE_PX * 0.5)
	draw_line(Vector2(0, row_h), Vector2(w, row_h), LINE_COLOR, LINE_PX)
	for r in range(2, ROWS):
		draw_line(Vector2(0, row_h * float(r)), Vector2(w, row_h * float(r)), Color(LINE_COLOR, LINE_COLOR.a * 0.4),
			LINE_PX * 0.5)
	draw_line(Vector2(0, size.y), Vector2(w, size.y), LINE_COLOR, LINE_PX)
	draw_line(Vector2(0, size.y - LINE_PX * 2.5), Vector2(w, size.y - LINE_PX * 2.5),
		Color(LINE_COLOR, LINE_COLOR.a * 0.5), LINE_PX * 0.5)
	var cols: Array = _lay.get("cols", [])
	var gap := float(_lay.get("gap", 0.0))
	for c in range(1, cols.size()):
		var x := (cols[c] as Vector2).x - gap * 0.5
		draw_line(Vector2(x, row_h * 0.15), Vector2(x, size.y - row_h * 0.15), Color(LINE_COLOR, LINE_COLOR.a * 0.6),
			LINE_PX * 0.5)

## Name eines Topf-Stücks (Glas, Grubenschirm).
static func item_name(item: Dictionary) -> String:
	match String(item.get("kind", "")):
		PotPrize.ITEM_PART:
			return (item["part"] as ComboPart).display_name
		PotPrize.ITEM_CHARM:
			return "Charm %s" % (item["charm"] as Charm).display_name
		PotPrize.ITEM_SOUL:
			return "Seele %s" % (item["pack"] as Pack).display_name
	var pack: Pack = item.get("pack")
	return pack.display_name if pack != null else ""

## Was ein Topf-Stück tut, für die Auskunft der Grube.
static func item_body(item: Dictionary) -> String:
	var tier := Pack.rarity_name(int(item.get("tier", 0))).capitalize()
	match String(item.get("kind", "")):
		PotPrize.ITEM_PART:
			return "%s · Modul\n%s" % [tier, (item["part"] as ComboPart).description]
		PotPrize.ITEM_CHARM:
			return "%s · Charm\n%s" % [tier, (item["charm"] as Charm).description]
	var pack: Pack = item.get("pack")
	return "%s · Beute\n%s" % [tier, Pack.info_body(pack) if pack != null else ""]
