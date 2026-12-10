class_name RouteChoiceView
extends Control
## Die Deal-Wahl IN DER GRUBE: drei Deals liegen auf dem Grubenboden (Standard, Risiko,
## Knebel), jeder mit der KARTE, die er nach der Runde zahlt (echte Kartenfläche), darunter
## seine Boni (grün) und sein Malus (rot). Ein Klick WÄHLT (Gold-Saum), die gewählte Karte
## trägt am Fuß „Unterschreiben“. Gespeist aus GameRun.route_view_state(); gerechnet wird nichts.

## Der gewählte Platz der Auslage (Index in GameRun.route_offers).
signal route_selected(index: int)
## Die gewählte Karte wurde unterschrieben.
signal route_signed(index: int)

const TITLE := "Deal wählen und unterschreiben"
const STRESS_TITLE := "Boss-Konditionen · wählen und unterschreiben"
const SIGN_TEXT := "Unterschreiben"
const AFTER_ROUND := "nach der Runde"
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
		var sign := sign_button(i)
		if sign != null:
			sign.visible = i == selected

## Die Taste „Unterschreiben“ einer Karte (null = keine); sichtbar nur an der gewählten.
func sign_button(index: int) -> Button:
	if index < 0 or index >= _cards.size():
		return null
	return _cards[index].find_child("Sign", true, false) as Button

## Unterschreibt die gewählte Karte (false = keine gewählt).
func sign_selected() -> bool:
	if selected < 0 or selected >= _cards.size():
		return false
	route_signed.emit(selected)
	return true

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

## Die Stempel-Zelle einer Belohnungs-Karte unter einem Punkt in Display-Pixeln ({} = keine).
func stamp_entry_at(pixel: Vector2) -> Dictionary:
	if not visible:
		return {}
	var offers: Array = state.get("cards", [])
	for i in mini(_cards.size(), offers.size()):
		var face_node := _cards[i].find_child("StampFace", true, false) as Control
		if face_node == null or not face_node.get_global_rect().has_point(pixel):
			continue
		var face := reward_face(offers[i])
		var local := pixel - face_node.get_global_rect().position
		var at := StampShapeView.cell_at(face, Rect2(Vector2.ZERO, face_node.size), local)
		return StampShapeView.entry(face, at) if at >= 0 else {}
	return {}

## Die Kartenfläche der Belohnung einer Deal-Karte (leer bei Boss-Karten).
static func reward_face(card: Dictionary) -> Dictionary:
	var reward: Dictionary = card.get("reward", {})
	if reward.is_empty():
		return StampShapeView.blank_face()
	var pack: Variant = reward.get("pack")
	if pack is Pack:
		return StampShapeView.face_of(pack as Pack)
	var cells: Array = []
	for entry: Dictionary in (reward.get("stamp", {}) as Dictionary).get("cells", []):
		var cell := {"kind": entry.get("kind", StampNet.KIND_VALUE), "value": entry.get("value", 0)}
		for key: String in ["material", "rune"]:
			if String(entry.get(key, "")) != "":
				cell["id"] = entry[key]
		cells.append({"at": entry["at"], "cell": cell})
	return {"cells": cells, "charges": int(reward.get("charges", 1)),
		"charges_max": int(reward.get("charges_max", 1))}

## Die Farbe der Belohnungs-Karte: die ihrer Sorte.
static func reward_tint(card: Dictionary) -> Color:
	var pack: Variant = (card.get("reward", {}) as Dictionary).get("pack")
	return PackDrawerView.pack_tint(pack as Pack) if pack is Pack else PackDrawerView.GOLD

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
	# EIN Grad für alle Karten der Auslage: die vollste bestimmt ihn.
	var step: float = TEXT_STEPS[0]
	for offer: Dictionary in offers:
		step = minf(step, _fit_units(offer, u, maxi(1, offers.size())))
	for i in offers.size():
		var card := _make_card(offers[i], i, u, step)
		row.add_child(card)
		_cards.append(card)

func _title_text() -> String:
	if stress_round():
		return STRESS_TITLE
	return TITLE

## Kopfzeile der Auslage (u).
const TITLE_UNITS := 2.8
## Grundgrade einer Klausel-Zeile (in u), vom größten abwärts.
const TEXT_STEPS := [3.1, 2.8, 2.5, 2.25, 2.0, 1.8, 1.65, 1.5, 1.35, 1.2]
## Luft für Umriß und Rundung beim Messen.
const FIT_SLACK := 0.92
## Je Grundgrad: der Wert groß, das Wort klein, das Zeichen-Feld daneben.
const VALUE_FACTOR := 1.25
const WORD_FACTOR := 0.82
const ICON_FACTOR := 1.7
const ROW_GAP_UNITS := 0.9
const CLAUSE_GAP_UNITS := 0.6
const CARD_GAP_UNITS := 0.35
const FOOT_WORD := "Blind"

## Die Seele einer Boss-Karte steht an der Stelle der Belohnung: Kachel und Schrift (u).
const SOUL_TILE_UNITS := 8.0
const SOUL_NAME_UNITS := 2.6
const SOUL_RARITY_UNITS := 2.0
## Die Kartenfläche der Belohnung: höchste Zelle und höchste Höhe des Felds (u).
const FACE_CELL_UNITS := 6.0
const FACE_HEIGHT_UNITS := 10.0
## Name, Zeile und „nach der Runde“ der Belohnung (u).
const REWARD_NAME_UNITS := 2.3
const REWARD_LINE_UNITS := 1.9
## Die Taste „Unterschreiben“ (u).
const SIGN_UNITS := 4.4

## Zellkante der Kartenfläche: so groß, wie Breite und Höhe der Karte erlauben.
func _face_cell(u: float, count: int) -> float:
	return minf(u * FACE_CELL_UNITS,
		StampShapeView.cell_for(Vector2(_card_inner_width(u, count), u * FACE_HEIGHT_UNITS)))

func _reward_height(card: Dictionary, u: float, count: int, font: Font) -> float:
	var gap := float(int(u * CARD_GAP_UNITS))
	if (card.get("reward", {}) as Dictionary).is_empty():
		return 0.0
	return StampShapeView.field_size(_face_cell(u, count)).y + gap * 3.0 \
		+ font.get_height(int(u * REWARD_NAME_UNITS)) + font.get_height(int(u * REWARD_LINE_UNITS)) * 2.0

func _card_inner_width(u: float, count: int) -> float:
	var card_w := (size.x - float(int(u * 2.0)) * 2.0 - float(int(u * 1.4)) * float(count - 1)) / float(count)
	return card_w - float(int(u * 1.1)) * 2.0

## Der größte Grad, in dem alle Klausel-Zeilen der Karte ungeschnitten in ihre Spalte passen.
func _fit_units(card: Dictionary, u: float, count: int) -> float:
	var font := get_theme_font("font", "Label")
	if font == null:
		return TEXT_STEPS[-1]
	var inner_w := _card_inner_width(u, count)
	var gap := float(int(u * CARD_GAP_UNITS))
	var card_h := size.y - float(int(u)) * 2.0 - font.get_height(int(u * TITLE_UNITS)) - float(int(u * 0.8))
	var fixed := float(int(u * 0.8)) * 2.0 + font.get_height(int(u * 3.4)) \
		+ font.get_height(int(u * 2.2)) + 2.0 + gap * 4.0 + u * SIGN_UNITS
	fixed += _reward_height(card, u, count, font)
	if not (card.get("soul", {}) as Dictionary).is_empty():
		fixed += u * SOUL_TILE_UNITS + gap * 2.0 + font.get_height(int(u * REWARD_LINE_UNITS))
	var budget := (card_h - fixed) * FIT_SLACK
	var clauses: Array = (card.get("bonus", []) as Array) + (card.get("malus", []) as Array)
	for step: float in TEXT_STEPS:
		var total := float(int(u * CLAUSE_GAP_UNITS)) * float(maxi(0, clauses.size() - 1))
		for clause: Dictionary in clauses:
			total += _row_height(clause, font, inner_w, u, step)
		if total <= budget:
			return step
	return TEXT_STEPS[-1]

func _row_height(clause: Dictionary, font: Font, inner_w: float, u: float, step: float) -> float:
	var icon := u * step * ICON_FACTOR
	var text_w := inner_w - icon - float(int(u * ROW_GAP_UNITS))
	var parts := clause_parts(String(clause.get("text", "")))
	# Kein Wort darf mitten umbrechen.
	for word in String(parts["label"]).split(" "):
		if font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, _word_size(parts, u, step)).x > text_w:
			return INF
	var words := font.get_multiline_string_size(parts["label"], HORIZONTAL_ALIGNMENT_LEFT, text_w,
		_word_size(parts, u, step)).y
	if parts["value"] != "":
		words += font.get_height(int(u * step * VALUE_FACTOR))
	return maxf(icon, words)

## Schriftgrad des Worts: ohne Wert trägt es die Zeile allein und steht größer.
static func _word_size(parts: Dictionary, u: float, step: float) -> int:
	return int(u * step * (WORD_FACTOR if parts["value"] != "" else 1.0))

const VALUE_PATTERN := "[+\\-−×]\\s?\\$?\\d+(?:[.,]\\d+)?(?:\\s?%)?(?:\\s?⚡)?|\\d+×"
static var _value_regex: RegEx

## Zerlegt einen Klausel-Text in WERT ("+10", "−25 %", "×2") und WORT (der Rest).
## Ohne gezeichnete Zahl bleibt der Wert leer und das Wort der ganze Text.
static func clause_parts(text: String) -> Dictionary:
	var line := text.trim_suffix(".")
	if _value_regex == null:
		_value_regex = RegEx.create_from_string(VALUE_PATTERN)
	var hit := _value_regex.search(line)
	if hit == null:
		return {"value": "", "label": line}
	var before := line.substr(0, hit.get_start()).strip_edges()
	var after := line.substr(hit.get_end()).strip_edges()
	if after == "":
		before = before.trim_suffix(":")
	var label := (before + " " + after).strip_edges()
	if label == "":
		return {"value": "", "label": line}
	return {"value": hit.get_string(), "label": label}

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
	column.add_theme_constant_override("separation", int(u * CARD_GAP_UNITS))
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad.add_child(column)
	var title := CasinoStyle.label(tier_name(card), u * 3.4, accent, HORIZONTAL_ALIGNMENT_CENTER, 3)
	title.name = "Head"
	column.add_child(title)
	var count := maxi(1, (state.get("cards", []) as Array).size())
	if not (card.get("reward", {}) as Dictionary).is_empty():
		column.add_child(_reward_block(card, u, count))
	var soul: Dictionary = card.get("soul", {})
	if not soul.is_empty():
		column.add_child(_soul_tile(soul, u))
		column.add_child(_after_label(u))
	var body := VBoxContainer.new()
	body.add_theme_constant_override("separation", int(u * CLAUSE_GAP_UNITS))
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.alignment = BoxContainer.ALIGNMENT_CENTER
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(body)
	var bonus: Array = card.get("bonus", [])
	for i in bonus.size():
		body.add_child(_clause_row(bonus[i], "Bonus_%d" % i, CasinoStyle.DEAL_BONUS, u, text_units))
	var malus: Array = card.get("malus", [])
	for i in malus.size():
		body.add_child(_clause_row(malus[i], "Malus_%d" % i, CasinoStyle.DEAL_MALUS, u, text_units))
	var rule := ColorRect.new()
	rule.color = Color(accent.r, accent.g, accent.b, 0.35)
	rule.custom_minimum_size.y = 2.0
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(rule)
	var foot := HBoxContainer.new()
	foot.name = "Foot"
	foot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(foot)
	var foot_word := CasinoStyle.label(FOOT_WORD, u * 2.2, CasinoStyle.DEAL_MUTED,
		HORIZONTAL_ALIGNMENT_LEFT, 2)
	foot_word.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	foot.add_child(foot_word)
	var foot_value := CasinoStyle.label(foot_text(card), u * 2.2,
		CasinoStyle.margin_color(String(card.get("margin", ""))), HORIZONTAL_ALIGNMENT_RIGHT, 2)
	foot_value.name = "Blind"
	foot.add_child(foot_value)
	var sign := HubView.make_steel_button(column, "Sign", SIGN_TEXT, "", u, CasinoStyle.GOLD,
		SIGN_UNITS * 0.42, true)
	sign.custom_minimum_size.y = u * SIGN_UNITS
	sign.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sign.visible = index == selected
	sign.pressed.connect(func() -> void:
		if selected == index:
			route_signed.emit(index))
	return button

## Kopf einer Karte: Standard, Risiko, Knebel bzw. Boss-Kondition.
static func tier_name(card: Dictionary) -> String:
	if bool(card.get("boss", false)):
		return DealClause.tier_label(DealClause.Tier.BOSS)
	return DealClause.tier_label(int(card.get("tier", DealClause.Tier.ONE)) as DealClause.Tier)

## Fuß einer Karte: der Blind als Zahl - die Ampelfarbe sagt, wie er zum Schnitt steht.
static func foot_text(card: Dictionary) -> String:
	return BigNumber.short(int(card.get("blind_after", 0)))

## Die Belohnung: Name der Karte, ihre echte Fläche (Form, Ladungs-Punkte), Zeile, „nach der Runde“.
func _reward_block(card: Dictionary, u: float, count: int) -> Control:
	var reward: Dictionary = card.get("reward", {})
	var tint := reward_tint(card)
	var block := VBoxContainer.new()
	block.name = "Reward"
	block.add_theme_constant_override("separation", int(u * CARD_GAP_UNITS))
	block.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var title := CasinoStyle.label(String(reward.get("name", "")), u * REWARD_NAME_UNITS, tint,
		HORIZONTAL_ALIGNMENT_CENTER, 2)
	title.name = "RewardName"
	title.clip_text = true
	block.add_child(title)
	var holder := CenterContainer.new()
	holder.name = "Face"
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(StampShapeView.build(reward_face(card), _face_cell(u, count), tint))
	block.add_child(holder)
	var line := CasinoStyle.label(String(reward.get("line", "")), u * REWARD_LINE_UNITS,
		CasinoStyle.DEAL_TEXT, HORIZONTAL_ALIGNMENT_CENTER, 2)
	line.name = "RewardLine"
	line.clip_text = true
	block.add_child(line)
	block.add_child(_after_label(u))
	return block

func _after_label(u: float) -> Label:
	var after := CasinoStyle.label(AFTER_ROUND, u * REWARD_LINE_UNITS, CasinoStyle.DEAL_MUTED,
		HORIZONTAL_ALIGNMENT_CENTER, 2)
	after.name = "AfterRound"
	return after

## Die Seele einer Boss-Karte als Element-Kachel samt Name und Seltenheit.
func _soul_tile(soul: Dictionary, u: float) -> Control:
	var essence := Essence.by_id(String(soul.get("id", "")))
	var glow := Essence.glow_for(String(soul.get("id", "")))
	var row := HBoxContainer.new()
	row.name = "Soul"
	row.add_theme_constant_override("separation", int(u * 0.9))
	row.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tile_side := u * SOUL_TILE_UNITS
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
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var soul_name := CasinoStyle.label(String(soul.get("name", "")), u * SOUL_NAME_UNITS, box.border_color,
		HORIZONTAL_ALIGNMENT_LEFT, 1)
	soul_name.name = "SoulName"
	words.add_child(soul_name)
	if essence != null:
		words.add_child(CasinoStyle.label(Essence.rarity_name(essence.rarity), u * SOUL_RARITY_UNITS,
			CasinoStyle.DEAL_MUTED, HORIZONTAL_ALIGNMENT_LEFT, 1))
	row.add_child(words)
	return row

## Eine Klausel-Zeile: Zeichen-Feld, daneben der Wert groß und das Wort klein.
func _clause_row(clause: Dictionary, row_name: String, color: Color, u: float, step: float) -> Control:
	var row := HBoxContainer.new()
	row.name = row_name
	row.add_theme_constant_override("separation", int(u * ROW_GAP_UNITS))
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var side := u * step * ICON_FACTOR
	var tile := Panel.new()
	tile.name = "Icon"
	tile.custom_minimum_size = Vector2.ONE * side
	tile.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box := StyleBoxFlat.new()
	box.bg_color = Color(color.r, color.g, color.b, 0.12)
	box.border_color = Color(color.r, color.g, color.b, 0.9)
	box.set_border_width_all(maxi(1, int(side * 0.05)))
	box.set_corner_radius_all(int(side * 0.2))
	tile.add_theme_stylebox_override("panel", box)
	var icon := DealIconView.new(String(clause.get("tag", "")), color)
	icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE,
		int(side * 0.12))
	tile.add_child(icon)
	row.add_child(tile)
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", 0)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(words)
	var parts := clause_parts(String(clause.get("text", "")))
	if parts["value"] != "":
		var value := CasinoStyle.label(parts["value"], u * step * VALUE_FACTOR, color,
			HORIZONTAL_ALIGNMENT_LEFT, 2)
		value.name = "Value"
		words.add_child(value)
	var word := CasinoStyle.label(parts["label"], _word_size(parts, u, step),
		CasinoStyle.DEAL_TEXT if parts["value"] != "" else color, HORIZONTAL_ALIGNMENT_LEFT, 2)
	word.name = "Word"
	word.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	word.custom_minimum_size.x = 1.0
	words.add_child(word)
	return row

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
