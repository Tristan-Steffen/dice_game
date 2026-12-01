class_name RouteChoiceView
extends Control
## Die Deal-Wahl IN DER GRUBE: drei Deals liegen auf dem Grubenboden (Standard, Risiko,
## Knebel), jeder mit dem STEMPEL, den er für den Boss-Würfel bringt, darunter seine Boni
## (grün) und sein Malus (rot). Ein Klick WÄHLT nur
## (Gold-Saum) - gelegt und unterschrieben wird am Boss-Würfel (DealDeskView). Gespeist aus
## GameRun.route_view_state(); gerechnet wird nichts.

## Der gewählte Platz der Auslage (Index in GameRun.route_offers).
signal route_selected(index: int)

const TITLE := "Deal wählen · am Boss-Würfel legen und unterschreiben"
const STRESS_TITLE := "Boss-Konditionen · am Boss-Würfel unterschreiben"
const SELECTED_RIM := Color("#ffcc00")
const CARD_BG := Color(0.07, 0.06, 0.16, 0.96)
const BOSS_ACCENT := CasinoStyle.BOSS_COLOR

var state: Dictionary = {}
var selected := -1
var _cards: Array[Control] = []

func _init() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true

## Baut die Auslage neu auf und zeigt sie.
func open(view_state: Dictionary) -> void:
	state = view_state.duplicate(true)
	selected = -1
	_build()
	visible = true

## Setzt den Gold-Saum (-1 = keiner); meldet nichts.
func select(index: int) -> void:
	selected = index if index >= 0 and index < _cards.size() else -1
	_restyle()

func _restyle() -> void:
	var u := maxf(_unit(), 1.0)
	var offers: Array = state.get("cards", [])
	for i in _cards.size():
		var card := offers[i] as Dictionary if i < offers.size() else {}
		_style_card(_cards[i] as Button, _accent_of(card), u, i == selected)

func _accent_of(card: Dictionary) -> Color:
	if bool(card.get("boss", false)):
		return BOSS_ACCENT
	return CasinoStyle.contract_tier_color(int(card.get("tier", DealClause.Tier.ONE)))

func close() -> void:
	visible = false

func stress_round() -> bool:
	return bool(state.get("boss", false))

func cards() -> Array[Control]:
	return _cards

## Maßeinheit aus BEIDEN Achsen: die Grube ist breit und flach.
func _unit() -> float:
	return minf(size.x / 100.0, size.y / 46.0)

func _build() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	_cards.clear()
	var u := maxf(_unit(), 1.0)
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right"]:
		margin.add_theme_constant_override("margin_" + side, int(u * 2.0))
	for side in ["top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, int(u * 1.0))
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", int(u * 0.8))
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(column)
	column.add_child(CasinoStyle.label(_title_text(), u * TITLE_UNITS, CasinoStyle.DEAL_TEXT,
		HORIZONTAL_ALIGNMENT_CENTER, 3))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", int(u * 1.4))
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(row)
	var offers: Array = state.get("cards", [])
	for i in offers.size():
		var card := _make_card(offers[i], i, u, _fit_units(offers[i], u, maxi(1, offers.size())))
		row.add_child(card)
		_cards.append(card)

func _title_text() -> String:
	if stress_round():
		return STRESS_TITLE
	return TITLE

## Kopfzeile der Auslage (u).
const TITLE_UNITS := 2.8
## Schriftgrade der Klauseln (in u), vom größten abwärts.
const TEXT_STEPS := [3.1, 2.8, 2.5, 2.25, 2.0, 1.8, 1.65, 1.5, 1.35, 1.2]
## Luft für Umriß und Rundung beim Messen.
const FIT_SLACK := 0.92

## Breite der Seelen-Spalte einer Boss-Karte (u) und ihre Luft zur Klausel-Spalte.
const FACE_UNITS := 11.0
const FACE_GAP_UNITS := 1.2
const SOUL_TILE_UNITS := 5.0
## Der Stempel steht über die volle Kartenbreite: größte Zelle und Zeile darunter (u).
const STAMP_CELL_UNITS := 5.0

## Zellgröße des Stempels einer Karte: höchstens STAMP_CELL_UNITS, so breit die Karte erlaubt.
func _stamp_cell(card: Dictionary, u: float, count: int) -> float:
	var stamp: Dictionary = card.get("stamp", {})
	return DealDeskView.fit_side(stamp, _card_inner_width(u, count), u * STAMP_CELL_UNITS * 2.2,
		u * STAMP_CELL_UNITS)

func _stamp_height(card: Dictionary, u: float, count: int) -> float:
	var cell := _stamp_cell(card, u, count)
	var rows := 1
	for entry: Dictionary in (card.get("stamp", {}) as Dictionary).get("cells", []):
		rows = maxi(rows, (entry["at"] as Vector2i).y + 1)
	return cell * rows + cell * DieNetView.GAP_FACTOR * (rows - 1)

## Breite der Seelen-Spalte: FACE_UNITS, höchstens zwei Fünftel der Kartenbreite.
func _face_side(u: float, count: int) -> float:
	return minf(u * FACE_UNITS, _card_inner_width(u, count) * 0.42)

func _card_inner_width(u: float, count: int) -> float:
	var card_w := (size.x - float(int(u * 2.0)) * 2.0 - float(int(u * 1.4)) * float(count - 1)) / float(count)
	return card_w - float(int(u * 1.1)) * 2.0

## Der größte Grad, in dem alle Klauseln der Karte ungeschnitten in ihre Spalte passen.
func _fit_units(card: Dictionary, u: float, count: int) -> float:
	var font := get_theme_font("font", "Label")
	if font == null:
		return TEXT_STEPS[-1]
	var inner_w := _card_inner_width(u, count)
	if not (card.get("soul", {}) as Dictionary).is_empty():
		inner_w -= _face_side(u, count) + float(int(u * FACE_GAP_UNITS))
	var card_h := size.y - float(int(u)) * 2.0 - font.get_height(int(u * TITLE_UNITS)) - float(int(u * 0.8))
	var fixed := float(int(u * 0.8)) * 2.0 + font.get_height(int(u * 3.4)) \
		+ font.get_height(int(u * 2.2)) + float(int(u * 0.35)) * 2.0
	if not (card.get("stamp", {}) as Dictionary).is_empty():
		fixed += _stamp_height(card, u, count) + float(int(u * 0.35))
	var budget := (card_h - fixed) * FIT_SLACK
	var texts: Array[String] = []
	for key in ["bonus", "malus"]:
		for clause: Dictionary in card.get(key, []):
			texts.append(_clause_text(clause))
	for step: float in TEXT_STEPS:
		var total := float(int(u * 0.45)) * float(maxi(0, texts.size() - 1))
		for text in texts:
			total += font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, inner_w,
				int(u * step)).y
		if total <= budget:
			return step
	return TEXT_STEPS[-1]

static func _clause_text(clause: Dictionary) -> String:
	return String(clause.get("text", "")).trim_suffix(".")

func _make_card(card: Dictionary, index: int, u: float, text_units: float) -> Control:
	var accent := _accent_of(card)
	var button := Button.new()
	button.name = "Card_%d" % index
	button.focus_mode = Control.FOCUS_NONE
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.size_flags_vertical = Control.SIZE_EXPAND_FILL
	button.clip_contents = true
	button.pressed.connect(func() -> void:
		select(index)
		route_selected.emit(index))
	_style_card(button, accent, u, index == selected)
	var pad := MarginContainer.new()
	pad.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right"]:
		pad.add_theme_constant_override("margin_" + side, int(u * 1.1))
	for side in ["top", "bottom"]:
		pad.add_theme_constant_override("margin_" + side, int(u * 0.8))
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(pad)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", int(u * 0.35))
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad.add_child(column)
	var title := CasinoStyle.label(tier_name(card), u * 3.4, accent, HORIZONTAL_ALIGNMENT_CENTER, 3)
	title.name = "Head"
	column.add_child(title)
	var count := maxi(1, (state.get("cards", []) as Array).size())
	if not (card.get("stamp", {}) as Dictionary).is_empty():
		column.add_child(_stamp_block(card, u, count))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", int(u * FACE_GAP_UNITS))
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(row)
	var soul: Dictionary = card.get("soul", {})
	if not soul.is_empty():
		row.add_child(_soul_column(soul, _face_side(u, count), u))
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", int(u * 0.45))
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.alignment = BoxContainer.ALIGNMENT_CENTER
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(body)
	for clause: Dictionary in card.get("bonus", []):
		body.add_child(_clause_label(clause, CasinoStyle.DEAL_BONUS, u * text_units))
	for clause: Dictionary in card.get("malus", []):
		body.add_child(_clause_label(clause, CasinoStyle.DEAL_MALUS, u * text_units))
	var foot := CasinoStyle.label(foot_text(card), u * 2.2,
		CasinoStyle.margin_color(String(card.get("margin", ""))), HORIZONTAL_ALIGNMENT_CENTER, 2)
	foot.name = "Foot"
	column.add_child(foot)
	return button

## Kopf einer Karte: Standard, Risiko, Knebel bzw. Boss-Kondition.
static func tier_name(card: Dictionary) -> String:
	if bool(card.get("boss", false)):
		return DealClause.tier_label(DealClause.Tier.BOSS)
	return DealClause.tier_label(int(card.get("tier", DealClause.Tier.ONE)) as DealClause.Tier)

## Fuß einer Karte: nur der Blind - die Ampelfarbe sagt, wie er zum Schnitt steht.
static func foot_text(card: Dictionary) -> String:
	return "Blind %s" % BigNumber.short(int(card.get("blind_after", 0)))

## Der Stempel als Zell-Gitter, mittig über die volle Kartenbreite.
func _stamp_block(card: Dictionary, u: float, count: int) -> Control:
	var stamp: Dictionary = card.get("stamp", {})
	var holder := CenterContainer.new()
	holder.name = "Stamp"
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var grid := DealDeskView.stamp_grid(stamp, _stamp_cell(card, u, count))
	grid.name = "Grid"
	holder.add_child(grid)
	return holder

## Linke Spalte einer Boss-Karte: die Seele.
func _soul_column(soul: Dictionary, side: float, u: float) -> Control:
	var column := VBoxContainer.new()
	column.name = "SoulColumn"
	column.custom_minimum_size.x = side
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(_soul_tile(soul, side, u))
	return column

## Die Seele einer Boss-Karte als Element-Kachel samt Name und Seltenheit.
func _soul_tile(soul: Dictionary, side: float, u: float) -> Control:
	var essence := Essence.by_id(String(soul.get("id", "")))
	var glow := Essence.glow_for(String(soul.get("id", "")))
	var row := HBoxContainer.new()
	row.name = "Soul"
	row.add_theme_constant_override("separation", int(u * 0.4))
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tile_side := minf(u * SOUL_TILE_UNITS, side * 0.45)
	var tile := Panel.new()
	tile.custom_minimum_size = Vector2.ONE * tile_side
	tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box := StyleBoxFlat.new()
	box.bg_color = Color(glow.r * 0.22, glow.g * 0.16, glow.b * 0.14, 1.0)
	box.border_color = Color(minf(glow.r, 1.0), minf(glow.g, 1.0), minf(glow.b, 1.0))
	box.set_border_width_all(maxi(1, int(tile_side * 0.06)))
	box.set_corner_radius_all(int(tile_side * 0.12))
	tile.add_theme_stylebox_override("panel", box)
	var symbol := CasinoStyle.label(Essence.symbol_of(String(soul.get("id", ""))), tile_side * 0.45,
		box.border_color, HORIZONTAL_ALIGNMENT_CENTER, 1)
	symbol.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	tile.add_child(symbol)
	row.add_child(tile)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var soul_name := CasinoStyle.label(String(soul.get("name", "")), u * 1.7, box.border_color,
		HORIZONTAL_ALIGNMENT_LEFT, 1)
	soul_name.name = "SoulName"
	soul_name.clip_text = true
	soul_name.custom_minimum_size.x = 1.0
	words.add_child(soul_name)
	if essence != null:
		words.add_child(CasinoStyle.label(Essence.rarity_name(essence.rarity), u * 1.4,
			CasinoStyle.DEAL_MUTED, HORIZONTAL_ALIGNMENT_LEFT, 1))
	row.add_child(words)
	return row

func _clause_label(clause: Dictionary, color: Color, font: float) -> Label:
	var label := CasinoStyle.label(_clause_text(clause), font, color, HORIZONTAL_ALIGNMENT_CENTER, 2)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.custom_minimum_size.x = 1.0
	return label

func _style_card(card: Button, accent: Color, u: float, chosen := false) -> void:
	card.add_theme_stylebox_override("normal", _card_box(accent, 0.75, u, chosen))
	card.add_theme_stylebox_override("hover", _card_box(accent, 1.0, u, chosen))
	card.add_theme_stylebox_override("pressed", _card_box(accent, 1.0, u, chosen))
	card.add_theme_stylebox_override("focus", StyleBoxEmpty.new())

func _card_box(accent: Color, strength: float, u: float, chosen := false) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = CARD_BG.lerp(Color(accent.r, accent.g, accent.b, CARD_BG.a), 0.12 * strength)
	box.border_color = SELECTED_RIM if chosen else Color(accent.r, accent.g, accent.b, strength)
	box.set_border_width_all(maxi(3, int(u * 0.7)) if chosen else maxi(2, int(u * 0.3)))
	box.set_corner_radius_all(int(u * 1.4))
	box.shadow_color = Color(accent.r, accent.g, accent.b, 0.3 * strength)
	box.shadow_size = int(u * 0.9)
	return box
