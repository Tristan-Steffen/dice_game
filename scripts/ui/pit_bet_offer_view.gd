class_name PitBetOfferView
extends Control
## Das WETT-ANGEBOT auf dem Grubenboden vor dem ersten Wurf: je Angebot eine
## Karte, die selbst der Knopf ist - Ziel groß, darunter „Einsatz → Gewinn“. Liest nur die
## Auslage von SideBetPanel; gesetzt wird dort (`place`).

signal place_requested(index: int)

const KICKER := "NEBENWETTEN"
const PLACED_TEXT := "GESETZT"
const ARROW := "→"
const CARD_BG := Color(0.03, 0.035, 0.07)
## Zu teuer: die Karte tritt zurück, der Einsatz steht rot.
const SHORT_ALPHA := 0.45

## Schriftgrade (u); Ziel und Handel steigen für alle Karten gemeinsam hinab, bis jede paßt.
const KICKER_UNITS := 2.0
const GOAL_UNITS := 3.6
const TRADE_UNITS := 2.6
const TRADE_MIN_UNITS := 2.0
const CARD_GAP := 2.0
const CARD_PAD := 1.4
const TEXT_GAP := 1.4
const PLACED_UNITS := 1.8
## Anteile der Bodenhöhe, die frei bleiben: oben die Zählleiste, unten Knöpfe und Regel.
const HEAD_SHARE := 0.1
const FOOT_SHARE := 0.2

var buttons: Array[Button] = []
var _signature := ""

func _init() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true

## Zeigt die offene Auslage; baut nur neu, wenn sich Angebot, Setzen oder Bezahlbarkeit ändern.
func show_offers(panel: SideBetPanel) -> void:
	var sig := "%s#%s" % [signature_of(panel), size]
	visible = true
	if sig == _signature and get_child_count() > 0:
		return
	_signature = sig
	_build(panel)

func close() -> void:
	visible = false
	_signature = ""

## Trifft der Pixel einen Setzen-Knopf? Der Rest des Bodens bleibt der Grube.
func hit(pixel: Vector2) -> bool:
	if not visible:
		return false
	for button in buttons:
		if is_instance_valid(button) and button.get_global_rect().has_point(pixel):
			return true
	return false

static func signature_of(panel: SideBetPanel) -> String:
	var parts: PackedStringArray = []
	for i in panel.offers.size():
		var bet := panel.offers[i]
		parts.append("%d:%s:%s:%s" % [bet.get_instance_id(), panel.placed[i],
			panel.run != null and panel.run.can_place_side_bet(bet), panel.prize_label(i)])
	return "|".join(parts)

## Der Kern der Bedingung gold; was davor und danach steht, gedämpft.
static func goal_bbcode(bet: SideBet) -> String:
	var parts := bet.goal_parts()
	var muted := CasinoStyle.CARD_MUTED.to_html(false)
	return "[center][color=#%s]%s[/color][color=#%s]%s[/color][color=#%s]%s[/color][/center]" % [
		muted, parts[0], CasinoStyle.GOLD.to_html(false), parts[1], muted, parts[2]]

## „85 Gems → Seltener Stempel“, jede Seite in ihrer Farbe.
static func trade_bbcode(stake: String, stake_tint: Color, prize: String, prize_tint: Color) -> String:
	return "[center][color=#%s]%s[/color] [color=#%s]%s[/color] [color=#%s]%s[/color][/center]" % [
		stake_tint.to_html(false), stake, CasinoStyle.CARD_MUTED.to_html(false), ARROW,
		prize_tint.to_html(false), prize]

## Ein Stück aus der Beute heißt „Dein …“, wo es grammatisch paßt; sonst steht nur sein Name.
static func stake_text(bet: SideBet) -> String:
	var text := bet.stake_label()
	if bet.stake_kind != SideBet.Stake.LOOT:
		return text
	match String(bet.stake_item.get("kind", "")):
		PotPrize.ITEM_CHARM:
			return "Dein %s" % text
		PotPrize.ITEM_PART:
			return "Dein Modul %s" % text
		PotPrize.ITEM_SOUL, PotPrize.ITEM_POWERBANK:
			return "Deine %s" % text
	return "Dein %s" % text if text.ends_with("Stempel") else text

func _unit() -> float:
	return minf(size.x / 100.0, size.y / 46.0)

## Der Raum einer Karte für ihre Texte (Entwurfsmaß der drei Angebote).
func card_room() -> Vector2:
	var u := maxf(_unit(), 1.0)
	var count := float(SideBetPanel.OFFER_COUNT)
	return Vector2((size.x - u * CARD_GAP * (count - 1.0)) / count - u * CARD_PAD * 2.0,
		size.y * (1.0 - HEAD_SHARE - FOOT_SHARE) - u * (KICKER_UNITS * 1.6 + 0.8 + TEXT_GAP + 1.0))

## Der größte gemeinsame Schriftgrad (Ziel, Handel in px), in dem jede Karte ihre Texte ungeschnitten trägt.
func fit_fonts(panel: SideBetPanel) -> Vector2i:
	var u := maxf(_unit(), 1.0)
	var font := get_theme_default_font()
	var room := card_room()
	var step := 1.0
	while step > TRADE_MIN_UNITS / TRADE_UNITS and not _fits(panel, font, room, u, step):
		step -= 0.04
	return Vector2i(int(u * GOAL_UNITS * step), int(u * TRADE_UNITS * step))

func _fits(panel: SideBetPanel, font: Font, room: Vector2, u: float, step: float) -> bool:
	var goal_px := int(u * GOAL_UNITS * step)
	var trade_px := int(u * TRADE_UNITS * step)
	for i in panel.offers.size():
		var bet := panel.offers[i]
		var trade := "%s %s %s" % [stake_text(bet), ARROW, panel.prize_label(i)]
		var tall := ShopController.wrapped_height(font, bet.goal_text(), room.x, goal_px, 0) \
			+ ShopController.wrapped_height(font, trade, room.x, trade_px, 0)
		if panel.placed[i]:
			tall += u * (PLACED_UNITS * 1.6 + TEXT_GAP)
		if tall > room.y or widest_word(font, bet.goal_text(), goal_px) > room.x \
				or widest_word(font, trade, trade_px) > room.x:
			return false
	return true

static func widest_word(font: Font, text: String, px: int) -> float:
	var wide := 0.0
	for word in text.split(" "):
		wide = maxf(wide, font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x)
	return wide

func _build(panel: SideBetPanel) -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	buttons.clear()
	var u := maxf(_unit(), 1.0)
	var column := VBoxContainer.new()
	column.set_anchors_preset(Control.PRESET_FULL_RECT)
	column.offset_top = size.y * HEAD_SHARE
	column.offset_bottom = -size.y * FOOT_SHARE
	column.add_theme_constant_override("separation", int(u * 0.8))
	column.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(column)
	column.add_child(_label("Kicker", KICKER, u * KICKER_UNITS, CasinoStyle.GOLD,
		HORIZONTAL_ALIGNMENT_CENTER))
	var row := HBoxContainer.new()
	row.name = "Cards"
	row.add_theme_constant_override("separation", int(u * CARD_GAP))
	row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	column.add_child(row)
	var fonts := fit_fonts(panel)
	for i in panel.offers.size():
		row.add_child(_card(panel, i, u, fonts))

func _card(panel: SideBetPanel, index: int, u: float, fonts: Vector2i) -> Control:
	var bet := panel.offers[index]
	var placed := panel.placed[index]
	var short := not placed and (panel.run == null or not panel.run.can_place_side_bet(bet))
	var accent := SideBetPanel.prize_tint(bet)
	var card := Button.new()
	card.name = "Card%d" % index
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.custom_minimum_size.x = 1.0
	card.focus_mode = Control.FOCUS_NONE
	card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	card.disabled = placed or short
	var border := CasinoStyle.GOLD if placed else Color(accent, 0.8)
	var fill := Color(CasinoStyle.GOLD, 0.1) if placed else CARD_BG
	var rest := _box(border, fill, u)
	for state in ["normal", "disabled"]:
		card.add_theme_stylebox_override(state, rest)
	var lit := _box(accent, Color(accent, 0.12), u)
	for state in ["hover", "pressed"]:
		card.add_theme_stylebox_override(state, lit)
	card.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	if short:
		card.modulate.a = SHORT_ALPHA
	var body := VBoxContainer.new()
	body.set_anchors_preset(Control.PRESET_FULL_RECT)
	body.offset_left = u * CARD_PAD
	body.offset_right = -u * CARD_PAD
	body.alignment = BoxContainer.ALIGNMENT_CENTER
	body.add_theme_constant_override("separation", int(u * TEXT_GAP))
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	card.add_child(body)
	body.add_child(_rich("Goal", goal_bbcode(bet), fonts.x))
	var stake_tint := CasinoStyle.RED if short else SideBetPanel.stake_tint(bet)
	body.add_child(_rich("Trade", trade_bbcode(stake_text(bet), stake_tint,
		panel.prize_label(index), SideBetPanel.prize_tint(bet)), fonts.y))
	if placed:
		body.add_child(_label("Placed", PLACED_TEXT, u * PLACED_UNITS, CasinoStyle.GOLD,
			HORIZONTAL_ALIGNMENT_CENTER))
	card.pressed.connect(func() -> void: place_requested.emit(index))
	buttons.append(card)
	return card

func _box(border: Color, fill: Color, u: float) -> StyleBoxFlat:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = border
	box.set_border_width_all(maxi(2, int(u * 0.35)))
	box.set_corner_radius_all(int(u * 1.2))
	return box

func _rich(node_name: String, bbcode: String, px: float) -> RichTextLabel:
	var rich := RichTextLabel.new()
	rich.name = node_name
	rich.bbcode_enabled = true
	rich.fit_content = true
	rich.scroll_active = false
	rich.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rich.custom_minimum_size.x = 1.0
	rich.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rich.add_theme_font_size_override("normal_font_size", maxi(8, int(px)))
	rich.add_theme_color_override("default_color", CasinoStyle.CARD_TEXT)
	rich.text = bbcode
	return rich

func _label(node_name: String, text: String, px: float, color: Color, align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var label := CasinoStyle.label(text, px, color, align, 2)
	label.name = node_name
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label
