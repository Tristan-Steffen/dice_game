class_name PotGlassView
extends Control
## Die Anzeige des TOPFS auf dem Glasboden der Grube (Display-Pixel, so groß wie das Gruben-Fenster):
## oben der Inhalt (nur was da ist), unten in der Mitte die REIHE, zwischen den Händen statt ihrer
## die Taste „Auszahlen“ mit dem, was sie die Reihe kostet. Malt nur; die Maus fragt button_rect.

signal cash_out_pressed

const KIND_MONEY := "money"
const KIND_ENERGY := "energy"
const KIND_COINS := "coins"
const KIND_STAMPS := "stamps"
const KIND_PARTS := "parts"
const SS := TableScreen.SUPERSAMPLE
const FONT := 13 * SS
const SMALL := 11 * SS
const PLATE_FONT := 12 * SS
const BUTTON_FONT := 14 * SS
const ICON := 11 * SS
const GAP := 7 * SS
const MARGIN := TableScreen.PIT_WALL_MARGIN * 2.0
## Links frei für „HAND 2 / 5“ (scene_root stellt es nach dessen Breite, set_top_inset).
const TOP_INSET := 92 * SS
const STREAK_TEXT := Color(0.96, 0.97, 1.0)
const PLATE_FILL := Color(0.03, 0.035, 0.07, 0.88)
const PLATE_EDGE := Color(0.75, 0.8, 0.9, 0.55)
const COIN := Color(1.0, 0.6, 0.22)
const STAMP := Color(0.92, 0.9, 0.84)
const PART := Color(0.42, 0.88, 0.95)
## Die Reihe danach: helles Rot, auf der dunklen Platte lesbar.
const COST_AFTER := Color(1.0, 0.55, 0.52)

var _state: Dictionary = {}
var _row: HBoxContainer
var _entries: Dictionary = {}
var _plate: PanelContainer
var _plate_label: Label
var _button: Button
var _cost: PanelContainer
var _cost_now: Label
var _cost_after: Label
var _reason: Label
var _top_inset := float(TOP_INSET)
## Mitte der unteren Zeile (Höhe der Knöpfe), von unten gemessen.
var _bottom := 30.0 * SS

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_row = HBoxContainer.new()
	_row.name = "Inhalt"
	_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_row.add_theme_constant_override("separation", GAP * 2)
	add_child(_row)
	for kind: String in [KIND_MONEY, KIND_ENERGY, KIND_COINS,
			KIND_STAMPS, KIND_PARTS]:
		_entries[kind] = _make_entry(kind)
	_plate = PanelContainer.new()
	_plate.name = "Reihe"
	_plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_plate.add_theme_stylebox_override("panel", CasinoStyle.flat_box(PLATE_FILL, PLATE_EDGE, SS, 6 * SS, 4 * SS))
	_plate_label = CasinoStyle.label("", PLATE_FONT, STREAK_TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	_plate.add_child(_plate_label)
	add_child(_plate)
	_button = Button.new()
	_button.name = "Auszahlen"
	_button.text = "Auszahlen"
	_button.focus_mode = Control.FOCUS_NONE
	CasinoStyle.style_primary_button(_button, CasinoStyle.CREAM, float(SS) * 1.6)
	_button.add_theme_font_size_override("font_size", BUTTON_FONT)
	_button.pressed.connect(func() -> void: cash_out_pressed.emit())
	add_child(_button)
	# Die Kosten stehen auf eigener dunkler Platte: auf dem Glas über der Ware läsen sie sich nicht.
	_cost = PanelContainer.new()
	_cost.name = "Kosten"
	_cost.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cost.add_theme_stylebox_override("panel", CasinoStyle.flat_box(PLATE_FILL, PLATE_EDGE, SS, 4 * SS, 3 * SS))
	var cost_row := HBoxContainer.new()
	cost_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cost_row.add_theme_constant_override("separation", 3 * SS)
	_cost.add_child(cost_row)
	_cost_now = CasinoStyle.label("", SMALL, STREAK_TEXT, HORIZONTAL_ALIGNMENT_CENTER, 2 * SS)
	_cost_after = CasinoStyle.label("", SMALL, COST_AFTER, HORIZONTAL_ALIGNMENT_CENTER, 2 * SS)
	cost_row.add_child(_cost_now)
	cost_row.add_child(_cost_after)
	add_child(_cost)
	_reason = CasinoStyle.label("", SMALL, CasinoStyle.CARD_MUTED, HORIZONTAL_ALIGNMENT_CENTER, 2 * SS)
	_reason.name = "Grund"
	add_child(_reason)
	show_state({})

func _make_entry(kind: String) -> Dictionary:
	var box := HBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 2 * SS)
	# ⚡ kennt die Schrift nicht: der Blitz ist gezeichnet wie im Hub.
	var icon: Control = HubView.HubGlyph.new(HubView.HubGlyph.BOLT, CasinoStyle.ENERGY) if kind == KIND_ENERGY else _PotIcon.new()
	if icon is _PotIcon:
		(icon as _PotIcon).kind = kind
	icon.custom_minimum_size = Vector2(ICON, ICON) * (0.0 if kind == KIND_MONEY else 1.0)
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	box.add_child(icon)
	var label := CasinoStyle.label("", FONT, _tint(kind), HORIZONTAL_ALIGNMENT_LEFT, 3 * SS)
	box.add_child(label)
	_row.add_child(box)
	return {"box": box, "label": label}

static func _tint(kind: String) -> Color:
	match kind:
		KIND_MONEY:
			return CasinoStyle.MONEY
		KIND_ENERGY:
			return CasinoStyle.ENERGY
		KIND_COINS:
			return COIN
		KIND_STAMPS:
			return STAMP
	return PART

## Der EINE Schreiber. state wie GameRun.pot_state(): money, energy, coins, stamps, parts (Liste
## oder Zahl), streak, steps, cash_allowed, cash_reason, idle, streak_after (sonst halbe Schritte).
func show_state(state: Dictionary) -> void:
	_state = state.duplicate()
	var counts := {
		KIND_MONEY: int(state.get("money", 0)),
		KIND_ENERGY: int(state.get("energy", 0)),
		KIND_COINS: int(state.get("coins", 0)),
		KIND_STAMPS: _count(state.get("stamps", state.get("packs", []))),
		KIND_PARTS: _count(state.get("parts", [])),
	}
	for kind: String in _entries:
		var n: int = counts[kind]
		var entry: Dictionary = _entries[kind]
		(entry["box"] as Control).visible = n > 0
		var prefix := "$" if kind == KIND_MONEY else ""
		(entry["label"] as Label).text = prefix + group_digits(n)
	var streak := float(state.get("streak", 1.0))
	_plate_label.text = "REIHE %s" % streak_text(streak)
	var idle := bool(state.get("idle", true))
	var allowed := bool(state.get("cash_allowed", false)) and idle and not is_empty_pot(counts)
	_button.visible = allowed
	_cost.visible = allowed
	_plate.visible = not allowed
	_cost_now.text = "REIHE %s" % streak_text(streak)
	_cost_after.text = "→ %s" % streak_text(streak_after(state))
	var reason := String(state.get("cash_reason", ""))
	_reason.visible = not allowed and idle and reason != "" and not is_empty_pot(counts)
	_reason.text = reason
	_layout()

static func _count(v: Variant) -> int:
	if v is Array:
		return (v as Array).size()
	return int(v)

static func is_empty_pot(counts: Dictionary) -> bool:
	for kind: String in counts:
		if int(counts[kind]) > 0:
			return false
	return true

## Die Reihe nach dem Auszahlen: gemeldet oder halbe Schritte (abgerundet), je Schritt 0,2.
static func streak_after(state: Dictionary) -> float:
	if state.has("streak_after"):
		return float(state["streak_after"])
	@warning_ignore("integer_division")
	return 1.0 + 0.2 * float(int(state.get("steps", 0)) / 2)

static func streak_text(streak: float) -> String:
	var text := "%.1f" % streak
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

## Platz links oben für den Hand-Zähler (Display-Pixel ab dem linken Rand).
func set_top_inset(px: float) -> void:
	_top_inset = px
	_layout()

## Mitte der unteren Zeile, gemessen vom unteren Rand (Höhe der Knöpfe).
func set_bottom(px_from_bottom: float) -> void:
	_bottom = px_from_bottom
	_layout()

func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED:
		_layout()

func _layout() -> void:
	if _row == null:
		return
	_row.reset_size()
	_row.position = Vector2(_top_inset, MARGIN - 2.0 * SS)
	var mid_y := size.y - _bottom
	_plate.reset_size()
	_plate.position = Vector2((size.x - _plate.size.x) * 0.5, mid_y - _plate.size.y * 0.5)
	_button.reset_size()
	_cost.reset_size()
	var stack := _button.size.y + _cost.size.y
	_button.position = Vector2((size.x - _button.size.x) * 0.5, mid_y - stack * 0.5)
	_cost.position = Vector2((size.x - _cost.size.x) * 0.5, _button.position.y + _button.size.y)
	_reason.reset_size()
	_reason.position = Vector2((size.x - _reason.size.x) * 0.5, _plate.position.y + _plate.size.y + SS)

## Unterkante der Inhaltszeile in Koordinaten des Elternteils (das Schild der Grube steht darunter).
func row_bottom() -> float:
	return position.y + _row.position.y + _row.size.y

## Das Rechteck der Taste in Koordinaten des Elternteils (leer, wenn sie nicht steht).
func button_rect() -> Rect2:
	if not visible or not _button.visible:
		return Rect2()
	return Rect2(position + _button.position, _button.size)

func button_shown() -> bool:
	return _button.visible

func entry_text(kind: String) -> String:
	var entry: Dictionary = _entries.get(kind, {})
	if entry.is_empty() or not (entry["box"] as Control).visible:
		return ""
	return (entry["label"] as Label).text

func plate_text() -> String:
	return _plate_label.text if _plate.visible else ""

func cost_text() -> String:
	return "%s %s" % [_cost_now.text, _cost_after.text] if _cost.visible else ""

func reason_text() -> String:
	return _reason.text if _reason.visible else ""

func press_cash() -> void:
	if _button.visible:
		cash_out_pressed.emit()

## Kleine Zeichen für Münze (Zahnkranz), Stempel (Riegel) und Modul (Fach).
class _PotIcon extends Control:
	var kind := ""

	func _draw() -> void:
		var s := size
		var c := s * 0.5
		match kind:
			KIND_COINS:
				var points := PackedVector2Array()
				for k in 24:
					var a := TAU * float(k) / 24.0
					var r := s.x * (0.5 if k % 2 == 0 else 0.4)
					points.append(c + Vector2(cos(a), sin(a)) * r)
				draw_colored_polygon(points, COIN)
				draw_circle(c, s.x * 0.22, Color(0.12, 0.06, 0.02))
				draw_circle(c, s.x * 0.1, COIN)
			KIND_STAMPS:
				var bar := Rect2(Vector2(0.0, s.y * 0.28), Vector2(s.x, s.y * 0.44))
				draw_rect(bar, STAMP, false, maxf(2.0, s.x * 0.1))
				draw_rect(Rect2(bar.position + Vector2(s.x * 0.62, s.y * 0.1), Vector2(s.x * 0.22, s.y * 0.24)), STAMP)
			KIND_PARTS:
				draw_rect(Rect2(s * 0.12, s * 0.76), PART, false, maxf(2.0, s.x * 0.12))
				draw_rect(Rect2(s * 0.36, s * 0.28), PART)
