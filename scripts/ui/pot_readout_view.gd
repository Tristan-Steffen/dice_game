class_name PotReadoutView
extends RefCounted
## Die EINE Quelle für Sorten des Topfs: Farbe, Zeichen und Zahlentext für Zählleiste, Karte und
## Zielbalken. Den Stand selbst zeigt die Zählleiste in der Grube (PotCounterBody, table/).

const KIND_MONEY := "money"
const KIND_ENERGY := "energy"
const KIND_GOODS := "goods"
## Zeichen der gemischten Einzahlung (Zielbalken).
const KIND_MIXED := "mixed"
## Kristall-Sorten in Lese-Folge.
const KINDS := [KIND_MONEY, KIND_ENERGY, KIND_GOODS]
const NAMES := {KIND_MONEY: "Geld", KIND_ENERGY: "Energie", KIND_GOODS: "Ware"}
## Der Faktor ist weiß, nicht gold: Gold ist Mult.
const FACTOR_TEXT := Color(0.96, 0.97, 1.0)
const GOODS := Color(0.42, 0.88, 0.95)

## Die EINE Farbe je Sorte (Kristalle im Glas, Zählleiste, Zielbalken, Karte).
static func tint(kind: String) -> Color:
	match ware_kind(kind):
		KIND_ENERGY:
			return CasinoStyle.ENERGY
		KIND_GOODS:
			return GOODS
		KIND_MIXED:
			return FACTOR_TEXT
	return CasinoStyle.MONEY

static func ware_kind(ware: String) -> String:
	match ware.to_lower():
		"energy", "energie":
			return KIND_ENERGY
		"goods", "ware", "stamp", "stamps", "part", "parts", "packs":
			return KIND_GOODS
		"mixed", "gemischt":
			return KIND_MIXED
	return KIND_MONEY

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

## Zeichen je Sorte (EINE Quelle für Zielbalken und Karte): Kristall, Blitz, Riegel;
## gemischt drei kleine Kristalle in den Farben der Sorten.
static func draw_icon(canvas: CanvasItem, kind: String, r: Rect2, color: Color) -> void:
	var c := r.get_center()
	var w := r.size.x
	match ware_kind(kind):
		KIND_ENERGY:
			canvas.draw_colored_polygon(PackedVector2Array([c + Vector2(0.15, -0.5) * w, c + Vector2(-0.3, 0.08) * w,
				c + Vector2(0.02, 0.08) * w, c + Vector2(-0.15, 0.5) * w, c + Vector2(0.3, -0.1) * w,
				c + Vector2(-0.02, -0.1) * w]), color)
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

## Zeichen als Control (Karte der Entscheidung).
class PotIcon extends Control:
	var kind := ""

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		PotReadoutView.draw_icon(self, kind, Rect2(Vector2.ZERO, size), PotReadoutView.tint(kind))
