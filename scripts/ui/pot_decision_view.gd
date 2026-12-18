class_name PotDecisionView
extends Control
## Die TOPF-ENTSCHEIDUNG auf dem Grubenboden nach einer geschafften Runde (Muster BossOfferView):
## links NEHMEN mit dem, was es jetzt bringt, rechts STEHEN LASSEN mit dem neuen Faktor und der
## Spanne der nächsten Runde. Rechnet nichts; gebucht bucht scene_root (take_pot / keep_pot).

signal taken
signal kept

const KICKER := "TOPF · RUNDE GESCHAFFT"
const TAKE_TEXT := "NEHMEN"
const KEEP_TEXT := "STEHEN LASSEN"
const NOTHING := "noch kein ganzes Stück"
const REST := "Rest bleibt: %s Kristalle"
const TAKE_FACTOR := "FAKTOR fällt auf ×1"
const KEEP_FACTOR := "FAKTOR %s → %s"
const KEEP_MAX := "FAKTOR bleibt %s (höchster)"
const KEEP_RANGE := "Nächste Runde, Balken 1: %s Kristalle"
const KEEP_RISK := "Fumble: halbe Kristalle, FAKTOR −1"
const CARD_BG := Color(0.07, 0.065, 0.16, 0.96)
const ACCENT := Color(0.96, 0.97, 1.0)

## Schriftgrade (u); NOTE liest an der Gruben-Station noch ab 10 Bildschirm-px.
const KICKER_UNITS := 2.8
const WORD_UNITS := 4.2
const LINE_UNITS := 3.0
const NOTE_UNITS := 2.6
const GAP_UNITS := 2.4

var state: Dictionary = {}
var take_button: Button
var keep_button: Button

func _init() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true

## Baut die Karte aus GameRun.pot_state() (dazu keep_range) neu und zeigt sie.
func open(pot: Dictionary) -> void:
	state = pot.duplicate(true)
	_build()
	visible = true

func close() -> void:
	visible = false

## Was NEHMEN bringt: [{kind, text}] je Sorte mit ganzen Stücken, dazu die Münzen.
static func take_entries(pot: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for kind: String in PotReadoutView.KINDS:
		var n := PotReadoutView._by_kind(pot.get("pieces", {}), kind)
		if n > 0:
			out.append({"kind": kind, "text": piece_phrase(kind, n)})
	var coins := int(pot.get("coins", 0))
	if coins > 0:
		out.append({"kind": PotReadoutView.KIND_COIN, "text": piece_phrase(PotReadoutView.KIND_COIN, coins)})
	return out

static func piece_phrase(kind: String, n: int) -> String:
	match kind:
		PotReadoutView.KIND_MONEY:
			return "$" + PotReadoutView.group_digits(n)
		PotReadoutView.KIND_ENERGY:
			return "%s Energie" % PotReadoutView.group_digits(n)
		PotReadoutView.KIND_COIN:
			return "%s %s" % [PotReadoutView.group_digits(n), "Münze" if n == 1 else "Münzen"]
	return "%s Ware" % PotReadoutView.group_digits(n)

## Kristalle, die nach dem Nehmen liegen bleiben (GameRun.pot_state()["left"]).
static func left_total(pot: Dictionary) -> int:
	if pot.has("left"):
		return int(pot["left"])
	var rest := 0
	for kind: String in PotReadoutView.KINDS:
		var have := PotReadoutView._by_kind(pot.get("crystals", {}), kind)
		var price := PotReadoutView._by_kind(pot.get("prices", {}), kind)
		rest += have - PotReadoutView._by_kind(pot.get("pieces", {}), kind) * price if price > 0 else have
	return maxi(rest, 0)

static func take_lines(pot: Dictionary) -> Array[String]:
	var out: Array[String] = []
	for entry in take_entries(pot):
		out.append(String(entry["text"]))
	if out.is_empty():
		out.append(NOTHING)
	var rest := left_total(pot)
	if rest > 0:
		out.append(REST % PotReadoutView.group_digits(rest))
	out.append(TAKE_FACTOR)
	return out

static func keep_lines(pot: Dictionary) -> Array[String]:
	var now := float(pot.get("factor", 1.0))
	var next := float(pot.get("factor_next", now))
	var out: Array[String] = []
	if int(pot.get("keeps", 0)) >= int(pot.get("max_keeps", 4)) or is_equal_approx(now, next):
		out.append(KEEP_MAX % PotReadoutView.factor_text(now))
	else:
		out.append(KEEP_FACTOR % [PotReadoutView.factor_text(now), PotReadoutView.factor_text(next)])
	var span := PotReadoutView.range_text(PotReadoutView.range_of({"next_range": pot.get("keep_range", Vector2i.ZERO)}))
	if span != "":
		out.append(KEEP_RANGE % span)
	out.append(KEEP_RISK)
	return out

## Maßeinheit aus BEIDEN Achsen: die Grube ist breit und flach.
func _unit() -> float:
	return minf(size.x / 100.0, size.y / 46.0)

func _build() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	var u := maxf(_unit(), 1.0)
	var card := Panel.new()
	card.name = "Card"
	card.set_anchors_preset(Control.PRESET_FULL_RECT)
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box := StyleBoxFlat.new()
	box.bg_color = CARD_BG
	box.border_color = Color(ACCENT, 0.55)
	box.set_border_width_all(maxi(2, int(u * 0.35)))
	box.set_corner_radius_all(int(u * 1.4))
	box.shadow_color = Color(ACCENT, 0.18)
	box.shadow_size = int(u * 0.9)
	card.add_theme_stylebox_override("panel", box)
	add_child(card)
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + side, int(u * 2.4))
	for side in ["top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, int(u * 1.6))
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", int(u * 1.2))
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(column)
	var kicker := _label("Kicker", KICKER, u * KICKER_UNITS, CasinoStyle.CARD_MUTED, HORIZONTAL_ALIGNMENT_CENTER)
	column.add_child(kicker)
	# Kein HBox: zwei gleich breite Hälften, gesetzt bei jeder Größe der Zeile.
	var row := Control.new()
	row.name = "Row"
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(row)
	row.resized.connect(func() -> void: _lay_row(row, u))
	var refusal := String(state.get("take_refusal", ""))
	take_button = _choice(row, "Take", TAKE_TEXT, CasinoStyle.GOLD, u, true)
	_take_body(take_button.get_child(0) as VBoxContainer, u)
	take_button.disabled = refusal != "" and refusal != "no_decision"
	take_button.pressed.connect(func() -> void: taken.emit())
	keep_button = _choice(row, "Keep", KEEP_TEXT, ACCENT, u, false)
	for line in keep_lines(state):
		(keep_button.get_child(0) as VBoxContainer).add_child(_label("Line", line,
			u * (NOTE_UNITS if line == KEEP_RISK else LINE_UNITS),
			CasinoStyle.CARD_MUTED if line == KEEP_RISK else CasinoStyle.CARD_TEXT, HORIZONTAL_ALIGNMENT_CENTER))
	keep_button.pressed.connect(func() -> void: kept.emit())
	_lay_row(row, u)

func _lay_row(row: Control, u: float) -> void:
	if take_button == null or keep_button == null or not is_instance_valid(take_button):
		return
	var gap := u * GAP_UNITS
	var half := Vector2(maxf((row.size.x - gap) * 0.5, 1.0), row.size.y)
	take_button.position = Vector2.ZERO
	take_button.size = half
	keep_button.position = Vector2(half.x + gap, 0.0)
	keep_button.size = half

func _take_body(words: VBoxContainer, u: float) -> void:
	for entry in take_entries(state):
		var line := HBoxContainer.new()
		line.alignment = BoxContainer.ALIGNMENT_CENTER
		line.add_theme_constant_override("separation", int(u * 0.8))
		line.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var icon := PotReadoutView.PotIcon.new()
		icon.kind = String(entry["kind"])
		icon.custom_minimum_size = Vector2.ONE * u * LINE_UNITS * 0.9
		icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		line.add_child(icon)
		var piece := _label("Piece", String(entry["text"]), u * LINE_UNITS, PotReadoutView.tint(String(entry["kind"])))
		piece.autowrap_mode = TextServer.AUTOWRAP_OFF
		piece.custom_minimum_size.x = 0.0
		line.add_child(piece)
		words.add_child(line)
	if take_entries(state).is_empty():
		words.add_child(_label("Line", NOTHING, u * LINE_UNITS, CasinoStyle.CARD_MUTED, HORIZONTAL_ALIGNMENT_CENTER))
	var rest := left_total(state)
	if rest > 0:
		words.add_child(_label("Rest", REST % PotReadoutView.group_digits(rest), u * NOTE_UNITS,
			CasinoStyle.CARD_MUTED, HORIZONTAL_ALIGNMENT_CENTER))
	words.add_child(_label("Factor", TAKE_FACTOR, u * NOTE_UNITS, CasinoStyle.CARD_MUTED, HORIZONTAL_ALIGNMENT_CENTER))

func _label(node_name: String, text: String, px: float, color: Color, align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var label := CasinoStyle.label(text, px, color, align, 2)
	label.name = node_name
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.x = 1.0
	return label

## Ein großer Knopf: oben das Wort, darunter die Zeilen (Kind 0 ist die Spalte der Zeilen).
func _choice(parent: Control, node_name: String, word: String, accent: Color, u: float, primary: bool) -> Button:
	var button := Button.new()
	button.name = node_name
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	HubView.style_steel_button(button, accent, u, primary)
	parent.add_child(button)
	var words := VBoxContainer.new()
	words.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in [SIDE_LEFT, SIDE_RIGHT]:
		words.set_offset(side, u * (1.2 if side == SIDE_LEFT else -1.2))
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.add_theme_constant_override("separation", int(u * 0.5))
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(words)
	words.add_child(_label("Word", word, u * WORD_UNITS, accent, HORIZONTAL_ALIGNMENT_CENTER))
	return button

# --- für Tests ---

func press_take() -> void:
	if visible and take_button != null and not take_button.disabled:
		taken.emit()

func press_keep() -> void:
	if visible and keep_button != null:
		kept.emit()
