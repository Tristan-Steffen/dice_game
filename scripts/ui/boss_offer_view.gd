class_name BossOfferView
extends Control
## Das BOSS-ANGEBOT auf dem Grubenboden: EINE Karte mit Kondition, Ziel und Lohn, darunter
## ANNEHMEN und je Deal ein AUFSCHIEBEN (Vorschuß oder Hebel). Gespeist aus GameRun.leg_state();
## gerechnet wird nichts, gebucht bucht scene_root.

signal accepted
signal postponed(deal_index: int)

const KICKER := "BOSS %d VON %d"
const ENDLESS_KICKER := "ENDLOS · BOSS %d"
const ACCEPT_TEXT := "ANNEHMEN"
const POSTPONE_TEXT := "AUFSCHIEBEN"
const GOAL_WORD := "Ziel"
const GOAL_SHARE := "%d %% des Blinds"
const REWARD_WORD := "Lohn"
const POT_LINE := "Topf: Wert %s"
const DEPOSIT_LINE := "Boss zahlt %s Gems ein"
const PRIZE_HEAD := "Gewinne heute:"
const NO_PRIZE := "noch keine"
const LOOT_LINE := "Beute: %d %s"
const ACCEPT_NOTE := "Boss-Runde, Blind bleibt"
const POSTPONE_NOTE := "Blind +%d %%"
const ADVANCE_LINE := "Vorschuß: +%s Gems sofort"
const LEVER_LINE := "Hebel: Gems ×%d diese Runde"
const CARD_BG := Color(0.07, 0.06, 0.16, 0.96)
const ACCENT := CasinoStyle.BOSS_COLOR

## Schriftgrade (u).
const KICKER_UNITS := 2.2
const NAME_UNITS := 3.6
const TEXT_UNITS := 2.3
const WORD_UNITS := 1.9
const GOAL_UNITS := 5.4
const REWARD_UNITS := 2.6
const BUTTON_UNITS := 3.0
const NOTE_UNITS := 1.8
const ICON_UNITS := 8.0

var state: Dictionary = {}
var accept_button: Button
## Je Deal eine Taste, in der Folge von leg_state()["offer"]["deals"].
var postpone_buttons: Array[Button] = []

func _init() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true

## Baut die Karte aus GameRun.leg_state() neu und zeigt sie.
func open(leg: Dictionary) -> void:
	state = leg.duplicate(true)
	_build()
	visible = true

func close() -> void:
	visible = false

func offer() -> Dictionary:
	return state.get("offer", {})

## Der Boss, der sich anbietet (1-basiert).
func boss_number() -> int:
	return int(state.get("bosses_beaten", 0)) + 1

static func reward_of(boss: int) -> String:
	return GameRun.boss_reward_name(boss)

## Ziel in Prozent des laufenden Blinds.
## Der Faktor des Bosses, nicht das gerundete Verhältnis (970 / 385 hieße sonst 252 %).
func goal_percent() -> int:
	var clause := String((offer().get("clause", {}) as Dictionary).get("id", ""))
	var factor := GameRun.BOSS_HIGH_GOAL_FACTOR if clause == DealClause.HIGH_EXPECTATIONS else GameRun.BOSS_GOAL_FACTOR
	return roundi(factor * 100.0)

func postpone_note() -> String:
	return POSTPONE_NOTE % int(state.get("next_growth_percent", 0))

func deals() -> Array:
	return offer().get("deals", [])

## „Vorschuß: +600 Gems sofort“ bzw. „Hebel: Gems ×3 diese Runde“.
static func deal_line(deal: Dictionary) -> String:
	if String(deal.get("kind", "")) == GameRun.DEAL_LEVER:
		return LEVER_LINE % int(deal.get("mult", 1))
	return ADVANCE_LINE % PotReadoutView.group_digits(int(deal.get("gems", 0)))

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
	box.border_color = ACCENT
	box.set_border_width_all(maxi(2, int(u * 0.4)))
	box.set_corner_radius_all(int(u * 1.4))
	box.shadow_color = Color(ACCENT, 0.3)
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
	column.add_theme_constant_override("separation", int(u * 1.0))
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(column)
	var kicker := ENDLESS_KICKER % boss_number() if bool(state.get("endless", false)) \
		else KICKER % [boss_number(), int(state.get("boss_count", GameRun.BOSS_COUNT))]
	column.add_child(_label("Kicker", kicker,
		u * KICKER_UNITS, ACCENT, HORIZONTAL_ALIGNMENT_CENTER))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", int(u * 2.4))
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(row)
	row.add_child(_clause_block(u))
	row.add_child(_rule(u))
	row.add_child(_goal_block(u))
	row.add_child(_rule(u))
	row.add_child(_reward_block(u))
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", int(u * 2.4))
	buttons.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(buttons)
	accept_button = _choice_button(buttons, "Accept", ACCEPT_TEXT, ACCEPT_NOTE, CasinoStyle.GOLD, u)
	accept_button.pressed.connect(func() -> void: accepted.emit())
	postpone_buttons.clear()
	var offered := deals()
	for i in maxi(1, offered.size()):
		var line := deal_line(offered[i]) if i < offered.size() else ""
		var button := _choice_button(buttons, "Postpone%d" % i, POSTPONE_TEXT, postpone_note(),
			CasinoStyle.CARD_TEXT, u, line)
		button.pressed.connect(func() -> void: postponed.emit(i))
		postpone_buttons.append(button)

func _label(node_name: String, text: String, px: float, color: Color, align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var label := CasinoStyle.label(text, px, color, align, 2)
	label.name = node_name
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label

func _rule(u: float) -> ColorRect:
	var rule := ColorRect.new()
	rule.color = Color(ACCENT, 0.3)
	rule.custom_minimum_size.x = maxf(1.0, u * 0.2)
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return rule

func _column(u: float, ratio: float) -> VBoxContainer:
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", int(u * 0.5))
	column.alignment = BoxContainer.ALIGNMENT_CENTER
	column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	column.size_flags_stretch_ratio = ratio
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return column

## Die Kondition: Zeichen, Name, kurzer Text.
func _clause_block(u: float) -> Control:
	var clause: Dictionary = offer().get("clause", {})
	var block := _column(u, 1.5)
	block.name = "Clause"
	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", int(u * 1.2))
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	block.add_child(head)
	var icon := DealIconView.new(String(clause.get("tag", "")), ACCENT)
	icon.name = "Icon"
	icon.custom_minimum_size = Vector2.ONE * u * ICON_UNITS
	head.add_child(icon)
	var name_label := _label("Name", String(clause.get("name", "")), u * NAME_UNITS, ACCENT)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_label.custom_minimum_size.x = 1.0
	name_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	head.add_child(name_label)
	var text := _label("Text", String(clause.get("text", "")), u * TEXT_UNITS, CasinoStyle.CARD_TEXT)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.custom_minimum_size.x = 1.0
	block.add_child(text)
	return block

## Das Ziel: Zahl groß, darunter der Anteil am Blind.
func _goal_block(u: float) -> Control:
	var block := _column(u, 0.9)
	block.name = "Goal"
	block.add_child(_label("Word", GOAL_WORD, u * WORD_UNITS, CasinoStyle.CARD_MUTED, HORIZONTAL_ALIGNMENT_CENTER))
	block.add_child(_label("Number", BigNumber.short(int(offer().get("goal", 0))), u * GOAL_UNITS,
		CasinoStyle.CARD_TEXT, HORIZONTAL_ALIGNMENT_CENTER))
	block.add_child(_label("Share", GOAL_SHARE % goal_percent(), u * WORD_UNITS, CasinoStyle.CARD_MUTED,
		HORIZONTAL_ALIGNMENT_CENTER))
	return block

## „Topf: Wert 128“.
func pot_line() -> String:
	return POT_LINE % PotReadoutView.group_digits(int(offer().get("pot_value", 0)))

## „Boss zahlt 225 Gems ein“: genau, ohne Zufall.
func deposit_line() -> String:
	return DEPOSIT_LINE % PotReadoutView.group_digits(int(offer().get("boss_gems", 0)))

## „Beute: 2 Stücke“ ("" ohne Beute): was die Hände schon geprägt haben.
func loot_line() -> String:
	var loot := int(offer().get("loot", 0))
	return LOOT_LINE % [loot, "Stück" if loot == 1 else "Stücke"] if loot > 0 else ""

## Was der Wert heute nach dem Boss kauft (ohne die Einzahlung), je Stufe in ihrer Farbe.
func prize_parts() -> Array[Dictionary]:
	var counts: Array = offer().get("counts", [])
	var out: Array[Dictionary] = []
	for i in mini(counts.size(), PotPrize.TIERS.size()):
		if int(counts[i]) > 0:
			out.append({"text": "%d %s" % [int(counts[i]), Pack.rarity_name(PotPrize.TIERS[i]).capitalize()],
				"color": Pack.rarity_color(PotPrize.TIERS[i])})
	if out.is_empty():
		out.append({"text": NO_PRIZE, "color": CasinoStyle.CARD_MUTED})
	return out

## „Gewinne heute: 2 Selten, 1 Gewöhnlich“ in einem Satz.
func prize_line() -> String:
	var words: Array[String] = []
	for part in prize_parts():
		words.append(String(part["text"]))
	return "%s %s" % [PRIZE_HEAD, ", ".join(words)]

## Der Lohn: der Topf und seine Einzahlung, die Gewinne, dazu Expansion / Patch / Firmware / Finale.
func _reward_block(u: float) -> Control:
	var block := _column(u, 1.3)
	block.name = "Reward"
	block.add_child(_label("Word", REWARD_WORD, u * WORD_UNITS, CasinoStyle.CARD_MUTED, HORIZONTAL_ALIGNMENT_CENTER))
	block.add_child(_label("Pot", pot_line(), u * REWARD_UNITS, PotReadoutView.POT_WHITE, HORIZONTAL_ALIGNMENT_CENTER))
	var deposit := _label("Deposit", deposit_line(), u * TEXT_UNITS, CasinoStyle.CARD_TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	deposit.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	deposit.custom_minimum_size.x = 1.0
	block.add_child(deposit)
	if loot_line() != "":
		block.add_child(_label("Loot", loot_line(), u * WORD_UNITS, CasinoStyle.CARD_TEXT, HORIZONTAL_ALIGNMENT_CENTER))
	block.add_child(_prize_flow(u))
	block.add_child(_label("Machine", reward_of(boss_number()), u * REWARD_UNITS, CasinoStyle.GOLD,
		HORIZONTAL_ALIGNMENT_CENTER))
	return block

## Die Gewinne als Wörter in ihrer Seltenheit; sie brechen um, statt die Spalte zu sprengen.
func _prize_flow(u: float) -> HFlowContainer:
	var flow := HFlowContainer.new()
	flow.name = "Prizes"
	flow.alignment = FlowContainer.ALIGNMENT_CENTER
	flow.add_theme_constant_override("h_separation", int(u * 0.8))
	flow.add_theme_constant_override("v_separation", 0)
	flow.custom_minimum_size.x = 1.0
	flow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	flow.add_child(_label("Head", PRIZE_HEAD, u * WORD_UNITS, CasinoStyle.CARD_MUTED))
	var parts := prize_parts()
	for i in parts.size():
		var text := String(parts[i]["text"]) + ("," if i < parts.size() - 1 else "")
		flow.add_child(_label("Tier%d" % i, text, u * WORD_UNITS, parts[i]["color"]))
	return flow

## Ein Knopf mit Wort, dem Deal (weiß wie der Topf) und Kosten darunter.
func _choice_button(parent: Control, node_name: String, text: String, note: String, accent: Color,
		u: float, deal := "") -> Button:
	var button := Button.new()
	button.name = node_name
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	button.custom_minimum_size.y = u * (BUTTON_UNITS + NOTE_UNITS * 2.0) * 1.55
	HubView.style_steel_button(button, accent, u, accent == CasinoStyle.GOLD)
	parent.add_child(button)
	var words := VBoxContainer.new()
	words.set_anchors_preset(Control.PRESET_FULL_RECT)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.add_theme_constant_override("separation", 0)
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_child(words)
	words.add_child(_label("Word", text, u * BUTTON_UNITS, accent, HORIZONTAL_ALIGNMENT_CENTER))
	if deal != "":
		words.add_child(_label("Deal", deal, u * NOTE_UNITS, PotReadoutView.POT_WHITE, HORIZONTAL_ALIGNMENT_CENTER))
	words.add_child(_label("Note", note, u * NOTE_UNITS, CasinoStyle.CARD_MUTED, HORIZONTAL_ALIGNMENT_CENTER))
	return button
