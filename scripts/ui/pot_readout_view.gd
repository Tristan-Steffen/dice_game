class_name PotReadoutView
extends Control
## Die AUSKUNFT des Topfs in der Kopfzeile der Grube, rechtsbündig: FAKTOR, je Sorte Zeichen und
## Kristalle, dazu die ganzen Münzen. Was NEHMEN bringt, nennt erst die Karte nach der Runde. Malt
## nur; ihr Rechteck gibt scene_root.

const KIND_MONEY := "money"
const KIND_ENERGY := "energy"
const KIND_GOODS := "goods"
const KIND_COIN := "coin"
## Zeichen der gemischten Einzahlung (Zielbalken).
const KIND_MIXED := "mixed"
## Kristall-Sorten in Lese-Folge; die Münze steht als ganzes Stück dahinter.
const KINDS := [KIND_MONEY, KIND_ENERGY, KIND_GOODS]
const NAMES := {KIND_MONEY: "Geld", KIND_ENERGY: "Energie", KIND_GOODS: "Ware", KIND_COIN: "Münze"}
const FACTOR := "FAKTOR %s"
const EMPTY := "Topf leer"
const SS := TableScreen.SUPERSAMPLE
## Schrift aus der Zeilenhöhe; darunter wird nicht geschrumpft (≈ 11 Bildschirm-px an der Grube).
const FONT_SHARE := 0.72
const FONT_MIN := 11 * SS
## Nur ein Hauch hinter der Schrift; die Kontur trägt die Lesbarkeit.
const BG := Color(0.035, 0.04, 0.08, 0.45)
## Der Faktor ist weiß, nicht gold: Gold ist Mult.
const FACTOR_TEXT := Color(0.96, 0.97, 1.0)
const MUTED := Color(0.62, 0.66, 0.76)
const COIN := Color(1.0, 0.6, 0.22)
const GOODS := Color(0.42, 0.88, 0.95)

var _state: Dictionary = {}
## [{kind, text, color}] in Lese-Folge; der Faktor ist Eintrag 0.
var _entries: Array[Dictionary] = []

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(func() -> void:
		_entries = entries(_state)
		queue_redraw())

## Die EINE Farbe je Sorte (Kristalle im Glas, Auskunft, Zielbalken, Karte).
static func tint(kind: String) -> Color:
	match ware_kind(kind):
		KIND_ENERGY:
			return CasinoStyle.ENERGY
		KIND_COIN:
			return COIN
		KIND_GOODS:
			return GOODS
		KIND_MIXED:
			return FACTOR_TEXT
	return CasinoStyle.MONEY

static func ware_kind(ware: String) -> String:
	match ware.to_lower():
		"energy", "energie":
			return KIND_ENERGY
		"coin", "coins", "muenze", "münze":
			return KIND_COIN
		"goods", "ware", "stamp", "stamps", "part", "parts", "packs":
			return KIND_GOODS
		"mixed", "gemischt":
			return KIND_MIXED
	return KIND_MONEY

## Der EINE Schreiber. state wie GameRun.pot_state() (crystals, coins, pieces, factor); nur der Wechsel malt.
func show_state(state: Dictionary) -> void:
	if state == _state:
		return
	_state = state.duplicate()
	_entries = entries(state)
	queue_redraw()

## Die Einträge: Faktor, je Sorte mit Kristallen ihre Zahl, Münzen als Zahl.
static func entries(state: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = [{"kind": "", "text": FACTOR % factor_text(float(state.get("factor", 1.0))),
		"color": FACTOR_TEXT}]
	var crystals := counts_of(state)
	for kind: String in KINDS:
		var have := int(crystals[kind])
		if have <= 0:
			continue
		out.append({"kind": kind, "text": group_digits(have), "color": tint(kind)})
	var coins := int(state.get("coins", 0))
	if coins > 0:
		out.append({"kind": KIND_COIN, "text": group_digits(coins), "color": COIN})
	if out.size() == 1:
		out.append({"kind": "", "text": EMPTY, "color": MUTED})
	return out

static func counts_of(state: Dictionary) -> Dictionary:
	var source: Dictionary = state.get("crystals", {})
	var out := {}
	for kind: String in KINDS:
		out[kind] = 0
	for key: Variant in source:
		var kind := ware_kind(String(key))
		if out.has(kind):
			out[kind] = int(out[kind]) + int(source[key])
	return out

static func total_of(counts: Dictionary) -> int:
	var n := 0
	for kind: String in counts:
		n += int(counts[kind])
	return n

static func _by_kind(source: Variant, kind: String) -> int:
	if not (source is Dictionary):
		return 0
	for key: Variant in source:
		if ware_kind(String(key)) == kind:
			return int(source[key])
	return 0

static func range_of(state: Dictionary) -> Vector2i:
	var r: Variant = state.get("next_range", Vector2i.ZERO)
	if r is Vector2i:
		return r
	if r is Vector2:
		return Vector2i(int(r.x), int(r.y))
	if r is Array and (r as Array).size() >= 2:
		return Vector2i(int(r[0]), int(r[1]))
	return Vector2i.ZERO

static func range_text(r: Vector2i) -> String:
	if r == Vector2i.ZERO:
		return ""
	return group_digits(r.x) if r.x == r.y else "%s–%s" % [group_digits(r.x), group_digits(r.y)]

static func factor_text(factor: float) -> String:
	var text := "%.1f" % factor
	if text.ends_with(".0"):
		text = text.left(-2)
	return "×" + text.replace(".", ",")

static func group_digits(n: int) -> String:
	var digits := str(absi(n))
	var out := ""
	while digits.length() > 3:
		out = "." + digits.right(3) + out
		digits = digits.left(-3)
	return ("-" if n < 0 else "") + digits + out

## Schriftgrad, mit dem alle Einträge in die Breite passen (nie unter FONT_MIN).
func font_px() -> int:
	var font := get_theme_default_font()
	var px := maxi(FONT_MIN, int(size.y * FONT_SHARE))
	while px > FONT_MIN and _needed(font, px) > size.x:
		px -= SS
	return maxi(px, FONT_MIN)

func _needed(font: Font, px: int) -> float:
	var w := float(px) * 0.8
	for entry in _entries:
		w += font.get_string_size(String(entry["text"]), HORIZONTAL_ALIGNMENT_LEFT, -1, px).x + float(px) * 1.4
		if String(entry["kind"]) != "":
			w += float(px) * 1.0
	return w

## Rechtsbündig; der Hauch dahinter reicht nur so weit wie die Einträge.
func _draw() -> void:
	if _entries.is_empty() or size.x < 10.0 or size.y < 4.0:
		return
	var font := get_theme_default_font()
	# Zu eng (Rückblick-Knopf daneben): der Faktor steht ohne sein Wort.
	if _entries.size() > 1 and _needed(font, FONT_MIN) > size.x:
		_entries[0]["text"] = factor_text(float(_state.get("factor", 1.0)))
	var px := font_px()
	var need := minf(_needed(font, px), size.x)
	var box := StyleBoxFlat.new()
	box.bg_color = BG
	box.set_corner_radius_all(int(size.y * 0.5))
	draw_style_box(box, Rect2(Vector2(size.x - need, 0.0), Vector2(need, size.y)))
	var gap := float(px) * 1.4
	var x := size.x - need + float(px) * 0.4
	var base := size.y * 0.5 + float(px) * 0.36
	for i in _entries.size():
		var entry: Dictionary = _entries[i]
		var kind := String(entry["kind"])
		if i > 0:
			draw_circle(Vector2(x - gap * 0.5, size.y * 0.5), maxf(1.0, px * 0.08), Color(MUTED, 0.6))
		if kind != "":
			var s := float(px) * 0.82
			draw_icon(self, kind, Rect2(Vector2(x, size.y * 0.5 - s * 0.5), Vector2(s, s)), tint(kind))
			x += float(px) * 1.0
		var text := String(entry["text"])
		draw_string_outline(font, Vector2(x, base), text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, 3 * SS, CasinoStyle.SHADOW)
		draw_string(font, Vector2(x, base), text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, entry["color"])
		x += font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x + gap

## Breite der Einträge bei voller Schrift (scene_root rechnet damit den freien Platz der Kopfzeile).
func needed_width() -> float:
	var font := get_theme_default_font()
	return _needed(font, maxi(FONT_MIN, int(size.y * FONT_SHARE)))

## Zeichen je Sorte (EINE Quelle für Auskunft, Zielbalken und Karte): Kristall, Blitz, Riegel,
## Zahnkranz; gemischt drei kleine Kristalle in den Farben der Sorten.
static func draw_icon(canvas: CanvasItem, kind: String, r: Rect2, color: Color) -> void:
	var c := r.get_center()
	var w := r.size.x
	match ware_kind(kind):
		KIND_ENERGY:
			canvas.draw_colored_polygon(PackedVector2Array([c + Vector2(0.15, -0.5) * w, c + Vector2(-0.3, 0.08) * w,
				c + Vector2(0.02, 0.08) * w, c + Vector2(-0.15, 0.5) * w, c + Vector2(0.3, -0.1) * w,
				c + Vector2(-0.02, -0.1) * w]), color)
		KIND_COIN:
			var points := PackedVector2Array()
			for k in 24:
				var a := TAU * float(k) / 24.0
				points.append(c + Vector2(cos(a), sin(a)) * w * (0.5 if k % 2 == 0 else 0.4))
			canvas.draw_colored_polygon(points, color)
			canvas.draw_circle(c, w * 0.22, Color(0.12, 0.06, 0.02))
			canvas.draw_circle(c, w * 0.1, color)
		KIND_GOODS:
			var bar := Rect2(r.position + Vector2(0.0, r.size.y * 0.28), Vector2(w, r.size.y * 0.44))
			canvas.draw_rect(bar, color, false, maxf(2.0, w * 0.1))
			canvas.draw_rect(Rect2(bar.position + Vector2(w * 0.62, r.size.y * 0.1), Vector2(w * 0.22, r.size.y * 0.24)), color)
		KIND_MIXED:
			var kinds := [KIND_ENERGY, KIND_MONEY, KIND_GOODS]
			var offs := [Vector2(-0.26, 0.12), Vector2(0.0, -0.1), Vector2(0.26, 0.12)]
			for i in 3:
				_gem(canvas, c + (offs[i] as Vector2) * w, w * 0.55, tint(kinds[i]))
		_:
			_gem(canvas, c, w, color)

static func _gem(canvas: CanvasItem, c: Vector2, w: float, color: Color) -> void:
	canvas.draw_colored_polygon(PackedVector2Array([c + Vector2(0.0, -0.48) * w, c + Vector2(0.4, -0.12) * w,
		c + Vector2(0.0, 0.48) * w, c + Vector2(-0.4, -0.12) * w]), color)
	canvas.draw_polyline(PackedVector2Array([c + Vector2(-0.4, -0.12) * w, c + Vector2(0.4, -0.12) * w]),
		Color(0, 0, 0, 0.45), maxf(1.0, w * 0.06))

# --- für Tests ---

func entry_text(kind: String) -> String:
	for entry in _entries:
		if String(entry["kind"]) == ware_kind(kind) and kind != "":
			return String(entry["text"])
	return ""

func factor_label() -> String:
	return String(_entries[0]["text"]) if not _entries.is_empty() else ""

func texts() -> Array[String]:
	var out: Array[String] = []
	for entry in _entries:
		out.append(String(entry["text"]))
	return out

## Zeichen als Control (Karte der Entscheidung).
class PotIcon extends Control:
	var kind := ""

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		PotReadoutView.draw_icon(self, kind, Rect2(Vector2.ZERO, size), PotReadoutView.tint(kind))
