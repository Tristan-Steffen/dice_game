class_name PotReadoutView
extends RefCounted
## Die EINE Quelle für die Stufen des Topfs: Farbe, Zeichen und Zahlentext für Zählleiste, Karte und
## Zielbalken. Den Stand selbst zeigt die Zählleiste in der Grube (PotCounterBody, table/).

const TIER_PLAIN := Pot.TIER_PLAIN
const TIER_RARE := Pot.TIER_RARE
const TIER_JACKPOT := Pot.TIER_JACKPOT
## Zeichen der gemischten Einzahlung (Zielbalken).
const KIND_MIXED := "mixed"
const TIERS: Array[String] = [TIER_PLAIN, TIER_RARE, TIER_JACKPOT]
const NAMES := {TIER_PLAIN: "einfach", TIER_RARE: "selten", TIER_JACKPOT: "Hauptgewinn"}
## Weiß ist die Farbe des Topfs (Faktor und einfache Kristalle), nicht Gold: Gold ist Mult.
const FACTOR_TEXT := Color(0.96, 0.97, 1.0)

## Die EINE Farbe je Stufe: einfach weiß, selten gold (Mult), Hauptgewinn pink (Krit).
static func tint(tier: String) -> Color:
	match tier_of(tier):
		TIER_RARE:
			var c := TableScreen.TRAIL_MULT_COLOR
			return Color(c.r, c.g, c.b, 1.0)
		TIER_JACKPOT:
			var c := TableScreen.CRIT_COLOR
			return Color(c.r, c.g, c.b, 1.0)
	return FACTOR_TEXT

## Unbekannte Namen zählen als einfach.
static func tier_of(name: String) -> String:
	var low := name.to_lower()
	if low in [TIER_RARE, TIER_JACKPOT, KIND_MIXED]:
		return low
	return TIER_PLAIN

## Kristalle je Stufe aus pot_state() (oder den Zahlen direkt).
static func counts_of(state: Dictionary) -> Dictionary:
	var source: Dictionary = state.get("crystals", {})
	var out := {}
	for tier: String in TIERS:
		out[tier] = 0
	for key: Variant in source:
		var tier := tier_of(String(key))
		if out.has(tier):
			out[tier] = int(out[tier]) + maxi(int(source[key]), 0)
	return out

static func total_of(counts: Dictionary) -> int:
	var n := 0
	for tier: String in counts:
		n += int(counts[tier])
	return n

## Wert eines Haufens (Stufe → Zahl).
static func value_of(counts: Dictionary) -> int:
	return Pot.value_of(counts)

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

## Zeichen je Stufe (EINE Quelle für Zielbalken und Karten): ein Kristall in seiner Farbe;
## gemischt drei kleine Kristalle, weiß, gold und pink.
static func draw_icon(canvas: CanvasItem, tier: String, r: Rect2, color: Color) -> void:
	var c := r.get_center()
	var w := r.size.x
	if tier_of(tier) == KIND_MIXED:
		var offs := [Vector2(-0.26, 0.12), Vector2(0.0, -0.1), Vector2(0.26, 0.12)]
		var tiers := [TIER_RARE, TIER_PLAIN, TIER_JACKPOT]
		for i in 3:
			_gem(canvas, c + (offs[i] as Vector2) * w, w * 0.55, tint(tiers[i]))
		return
	_gem(canvas, c, w, color)

static func _gem(canvas: CanvasItem, c: Vector2, w: float, color: Color) -> void:
	canvas.draw_colored_polygon(PackedVector2Array([c + Vector2(0.0, -0.48) * w, c + Vector2(0.4, -0.12) * w,
		c + Vector2(0.0, 0.48) * w, c + Vector2(-0.4, -0.12) * w]), color)
	canvas.draw_polyline(PackedVector2Array([c + Vector2(-0.4, -0.12) * w, c + Vector2(0.4, -0.12) * w]),
		Color(0, 0, 0, 0.45), maxf(1.0, w * 0.06))

## Zeichen als Control.
class PotIcon extends Control:
	var kind := ""

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		PotReadoutView.draw_icon(self, kind, Rect2(Vector2.ZERO, size), PotReadoutView.tint(kind))
