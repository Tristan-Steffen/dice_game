class_name PotPanelView
extends Control
## Der TOPF im Hand-Band des Hubs (links, wo kein Wurf liegt): FAKTOR, je Sorte „Kristalle / Preis“
## samt ganzer Stücke und die nächste Überladung mit Sorte und Spanne. Malt nur; entschieden wird
## nach der Runde an der Karte in der Grube.

const KIND_MONEY := "money"
const KIND_ENERGY := "energy"
const KIND_COIN := "coin"
const KIND_GOODS := "goods"
const KINDS := [KIND_MONEY, KIND_ENERGY, KIND_COIN, KIND_GOODS]
const NAMES := {KIND_MONEY: "Geld", KIND_ENERGY: "Energie", KIND_COIN: "Münze", KIND_GOODS: "Ware"}
const KICKER := "Topf"
const FACTOR := "FAKTOR %s"
const TOTAL := "%s Kristalle"
const NEXT := "Nächste"
## Schmale Trenner: die Zeile einer Sorte muß in eine halbe Bandbreite passen.
const SEP := "\u2009·\u2009"
const BOSS_NEXT := "Boss-Sieg zahlt Überladung %d"
const NOTE_IDLE := "Nach der Runde: NEHMEN oder STEHEN LASSEN"
const NOTE_DECIDE := "Entscheidung in der Grube"
## Jede Zeile liest an der Hub-Station ab 10 Bildschirm-px (1 u ≈ 3,5 px).
const PAD_UNITS := 1.6
const KICKER_UNITS := 2.9
const FACTOR_UNITS := 4.2
const ENTRY_UNITS := 3.0
const NEXT_UNITS := 2.9
const NOTE_UNITS := 2.6
const CARD_BG := Color(0.07, 0.065, 0.16, 0.85)
## Der Faktor ist hell, nicht gold: Gold ist Mult.
const FACTOR_TEXT := Color(0.96, 0.97, 1.0)
const COIN := Color(1.0, 0.6, 0.22)
const GOODS := Color(0.42, 0.88, 0.95)

var unit_px := 10.0
var _state: Dictionary = {}
var _kicker: Label
var _total: Label
var _factor: Label
var _entries: Dictionary = {}
var _next_title: Label
var _next_icon: _PotIcon
var _next_label: Label
var _note: Label

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_kicker = _text("Kicker", KICKER, CasinoStyle.CARD_MUTED)
	_total = _text("Summe", "", CasinoStyle.CARD_MUTED)
	_total.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_factor = _text("Faktor", "", FACTOR_TEXT)
	for kind: String in KINDS:
		_entries[kind] = _make_entry(kind)
	_next_title = _text("NaechsteTitel", NEXT, CasinoStyle.CARD_MUTED)
	_next_icon = _PotIcon.new()
	add_child(_next_icon)
	_next_label = _text("Naechste", "", CasinoStyle.CARD_TEXT)
	_note = _text("Hinweis", NOTE_IDLE, CasinoStyle.CARD_MUTED)
	resized.connect(_lay_out)
	show_state({})

func _text(node_name: String, text: String, color: Color) -> Label:
	var label := CasinoStyle.label(text, 12.0, color)
	label.name = node_name
	label.clip_text = true
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(label)
	return label

func _make_entry(kind: String) -> Dictionary:
	var icon := _PotIcon.new()
	icon.kind = kind
	add_child(icon)
	var label := _text("Sorte_" + kind, "", tint(kind))
	return {"icon": icon, "label": label}

## Die EINE Farbe je Sorte (Kristalle im Glas, Hub, Zielbalken, Karte).
static func tint(kind: String) -> Color:
	match ware_kind(kind):
		KIND_ENERGY:
			return CasinoStyle.ENERGY
		KIND_COIN:
			return COIN
		KIND_GOODS:
			return GOODS
	return CasinoStyle.MONEY

static func ware_kind(ware: String) -> String:
	match ware.to_lower():
		"energy", "energie":
			return KIND_ENERGY
		"coin", "coins", "muenze", "münze":
			return KIND_COIN
		"goods", "ware", "stamp", "stamps", "part", "parts", "packs":
			return KIND_GOODS
	return KIND_MONEY

## Der EINE Schreiber. state wie GameRun.pot_state() (crystals, pieces, prices, total, factor,
## next_ware, next_number, next_range, decision, take_refusal), dazu boss_round und boss_number.
func show_state(state: Dictionary) -> void:
	_state = state.duplicate()
	var crystals := counts_of(state)
	for kind: String in KINDS:
		var entry: Dictionary = _entries[kind]
		var label := entry["label"] as Label
		label.text = entry_line(state, kind)
		label.modulate = Color.WHITE if int(crystals[kind]) > 0 else Color(1, 1, 1, 0.45)
		(entry["icon"] as Control).modulate = label.modulate
	_factor.text = FACTOR % factor_text(float(state.get("factor", 1.0)))
	var total := int(state.get("total", total_of(crystals)))
	_total.text = TOTAL % group_digits(total) if total > 0 else ""
	_next_label.text = next_text(state)
	var has_next := _has_next(state)
	_next_icon.kind = ware_kind(String(state.get("next_ware", ""))) if has_next else ""
	_next_icon.visible = has_next
	_next_icon.queue_redraw()
	_next_label.modulate = tint(_next_icon.kind) if has_next else CasinoStyle.CARD_MUTED
	_note.text = note_text(state)
	_lay_out()

static func _has_next(state: Dictionary) -> bool:
	return String(state.get("next_ware", "")) != "" and not bool(state.get("boss_round", false))

static func counts_of(state: Dictionary) -> Dictionary:
	var source: Dictionary = state.get("crystals", {})
	var out := {}
	for kind: String in KINDS:
		out[kind] = 0
	for key: Variant in source:
		var kind := ware_kind(String(key))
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

## „21/16 · 1“: Kristalle, Preis eines Stücks, ganze Stücke.
static func entry_line(state: Dictionary, kind: String) -> String:
	var have := _by_kind(state.get("crystals", {}), kind)
	var price := _by_kind(state.get("prices", {}), kind)
	var whole := _by_kind(state.get("pieces", {}), kind) if state.has("pieces") \
		else (floori(float(have) / float(price)) if price > 0 else 0)
	var line := group_digits(have) + ("/%d" % price if price > 0 else "")
	return line + SEP + piece_text(kind, whole)

## Ganze Stücke einer Sorte: Geld als Betrag, sonst die Zahl.
static func piece_text(kind: String, whole: int) -> String:
	return "$" + group_digits(whole) if kind == KIND_MONEY else group_digits(whole)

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

## Nächste Überladung: Sorte und Spanne der Kristalle („Energie 10–25“).
static func next_text(state: Dictionary) -> String:
	if bool(state.get("boss_round", false)):
		return BOSS_NEXT % int(state.get("boss_number", state.get("next_number", 6)))
	if not _has_next(state):
		return "–"
	var kind := ware_kind(String(state.get("next_ware", "")))
	var span := range_text(range_of(state))
	return String(NAMES[kind]) + (" " + span if span != "" else "")

static func note_text(state: Dictionary) -> String:
	if bool(state.get("decision", false)):
		return NOTE_DECIDE
	var refusal := String(state.get("take_refusal", ""))
	return refusal if refusal != "" and refusal != "no_decision" else NOTE_IDLE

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

## Die Höhe, die alle Zeilen in voller Größe brauchen (u).
static func needed_units() -> float:
	return PAD_UNITS * 2.0 + KICKER_UNITS * 1.3 + FACTOR_UNITS * 1.2 + ENTRY_UNITS * 1.3 * 2.0 \
		+ NEXT_UNITS * 1.3 + NOTE_UNITS * 1.3 + 0.8

func _lay_out() -> void:
	if _kicker == null or size.x < 4.0:
		return
	# Ist das Band flacher als die volle Höhe, schrumpft alles im selben Maß.
	var u := unit_px * minf(1.0, size.y / maxf(needed_units() * unit_px, 1.0))
	var pad := u * PAD_UNITS
	var w := maxf(size.x - pad * 2.0, 1.0)
	var y := pad
	var kicker_h := u * KICKER_UNITS * 1.3
	_put(_kicker, Rect2(pad, y, w * 0.5, kicker_h), KICKER_UNITS, u)
	_put(_total, Rect2(pad + w * 0.5, y, w * 0.5, kicker_h), KICKER_UNITS, u)
	y += kicker_h
	var factor_h := u * FACTOR_UNITS * 1.2
	_put(_factor, Rect2(pad, y, w, factor_h), FACTOR_UNITS, u)
	y += factor_h + u * 0.4
	var entry_h := u * ENTRY_UNITS * 1.3
	var icon := u * ENTRY_UNITS * 0.85
	for i in KINDS.size():
		var entry: Dictionary = _entries[KINDS[i]]
		var col := Rect2(pad + w * 0.5 * float(i % 2), y + entry_h * floorf(float(i) / 2.0), w * 0.5, entry_h)
		var icon_node := entry["icon"] as Control
		icon_node.position = Vector2(col.position.x, col.position.y + (entry_h - icon) * 0.5)
		icon_node.size = Vector2.ONE * icon
		_put(entry["label"], Rect2(col.position.x + icon + u * 0.6, col.position.y,
			col.size.x - icon - u * 1.2, entry_h), ENTRY_UNITS, u)
		_fit(entry["label"], col.size.x - icon - u * 1.2, ENTRY_UNITS, ENTRY_UNITS * 0.75, u)
	y += entry_h * 2.0 + u * 0.4
	var next_h := u * NEXT_UNITS * 1.3
	var font := _next_title.get_theme_font("font")
	var title_w := minf(w * 0.55, font.get_string_size(NEXT, HORIZONTAL_ALIGNMENT_LEFT, -1,
		maxi(8, int(u * NEXT_UNITS))).x + u * 1.2)
	_put(_next_title, Rect2(pad, y, title_w, next_h), NEXT_UNITS, u)
	var ni := u * NEXT_UNITS * 0.9
	_next_icon.position = Vector2(pad + title_w, y + (next_h - ni) * 0.5)
	_next_icon.size = Vector2.ONE * ni
	var nx := pad + title_w + (ni + u * 0.5 if _next_icon.visible else 0.0)
	_put(_next_label, Rect2(nx, y, maxf(pad + w - nx, 1.0), next_h), NEXT_UNITS, u)
	y += next_h
	var note_h := u * NOTE_UNITS * 1.3
	_put(_note, Rect2(pad, y, w, note_h), NOTE_UNITS, u)
	_fit(_note, w, NOTE_UNITS, NOTE_UNITS * 0.8, u)
	queue_redraw()

func _fit(label: Label, width: float, most: float, least: float, u: float) -> void:
	var font := label.get_theme_font("font")
	var units := most
	while units > least and font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, int(units * u)).x > width:
		units -= 0.1
	label.add_theme_font_size_override("font_size", maxi(8, int(units * u)))

func _put(label: Label, rect: Rect2, units: float, u: float) -> void:
	label.position = rect.position
	label.size = rect.size
	label.add_theme_font_size_override("font_size", maxi(8, int(units * u)))

func _draw() -> void:
	if size.x < 10.0 or size.y < 10.0:
		return
	var u := unit_px
	var card := StyleBoxFlat.new()
	card.bg_color = CARD_BG
	card.set_corner_radius_all(int(u * 1.0))
	card.border_color = Color(FACTOR_TEXT, 0.4)
	card.border_width_left = maxi(2, int(u * 0.5))
	draw_style_box(card, Rect2(Vector2.ZERO, size))

# --- für Tests ---

func entry_text(kind: String) -> String:
	var entry: Dictionary = _entries.get(ware_kind(kind), {})
	return "" if entry.is_empty() else (entry["label"] as Label).text

func factor_label() -> String:
	return _factor.text

func total_label() -> String:
	return _total.text

func next_label() -> String:
	return _next_label.text

func note_label() -> String:
	return _note.text

## Rechteck eines Labels im Panel (Tests prüfen, daß nichts herausragt).
func label_rects() -> Array[Rect2]:
	var out: Array[Rect2] = []
	for child in get_children():
		if child is Label and (child as Label).text != "":
			out.append(Rect2(child.position, child.size))
	return out

## Zeichen je Sorte: Kristall mit Facette (Geld trägt „$“-Kern), Blitz, Zahnkranz, Riegel.
class _PotIcon extends Control:
	var kind := ""

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var s := size
		var c := s * 0.5
		var color := PotPanelView.tint(kind)
		match kind:
			KIND_ENERGY:
				draw_colored_polygon(PackedVector2Array([c + Vector2(0.15, -0.5) * s.x, c + Vector2(-0.3, 0.08) * s.x,
					c + Vector2(0.02, 0.08) * s.x, c + Vector2(-0.15, 0.5) * s.x, c + Vector2(0.3, -0.1) * s.x,
					c + Vector2(-0.02, -0.1) * s.x]), color)
			KIND_COIN:
				var points := PackedVector2Array()
				for k in 24:
					var a := TAU * float(k) / 24.0
					points.append(c + Vector2(cos(a), sin(a)) * s.x * (0.5 if k % 2 == 0 else 0.4))
				draw_colored_polygon(points, color)
				draw_circle(c, s.x * 0.22, Color(0.12, 0.06, 0.02))
				draw_circle(c, s.x * 0.1, color)
			KIND_GOODS:
				var bar := Rect2(Vector2(0.0, s.y * 0.28), Vector2(s.x, s.y * 0.44))
				draw_rect(bar, color, false, maxf(2.0, s.x * 0.1))
				draw_rect(Rect2(bar.position + Vector2(s.x * 0.62, s.y * 0.1), Vector2(s.x * 0.22, s.y * 0.24)), color)
			KIND_MONEY:
				var gem := PackedVector2Array([c + Vector2(0.0, -0.48) * s.x, c + Vector2(0.4, -0.12) * s.x,
					c + Vector2(0.0, 0.48) * s.x, c + Vector2(-0.4, -0.12) * s.x])
				draw_colored_polygon(gem, color)
				draw_polyline(PackedVector2Array([c + Vector2(-0.4, -0.12) * s.x, c + Vector2(0.4, -0.12) * s.x]),
					Color(0, 0, 0, 0.45), maxf(1.0, s.x * 0.06))
