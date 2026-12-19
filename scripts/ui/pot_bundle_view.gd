class_name PotBundleView
extends Control
## Die BÜNDEL des Topfs nach dem Boss-Sieg auf dem Grubenboden (docs/plan_topf_buendel.md): oben die
## Kopfzeile mit dem Wert, je Bündel eine Karte mit Name und Inhalt als Zeilen in den Kennfarben.
## Hover hebt, ein Klick wählt (chosen). Mit nur EINEM Bündel gibt es keine Wahl: unsichtbar.
## Malt und meldet nur; gebucht wird in scene_root.

signal chosen(index: int)

const KICKER := "BOSS %d BESIEGT · WERT %s · WÄHLE EIN BÜNDEL"
const CARD_BG := Color(0.035, 0.04, 0.075, 0.92)
const EDGE := Color(0.55, 0.6, 0.72, 0.5)
const HOVER_EDGE := Color(0.92, 0.95, 1.0, 0.9)

## Maße in u (u = min(Breite / 100, Höhe / UNIT_ROWS)).
const UNIT_ROWS := 32.0
const KICKER_UNITS := 2.8
const NAME_UNITS := 4.4
const LINE_UNITS := 3.9
const PAD_UNITS := 1.0
const GAP_UNITS := 1.2
const HEAD_UNITS := 3.8
const LIFT_UNITS := 0.8
## Kleinste Stufe der Schriftleiter (Anteil der Grundgröße).
const FIT_FLOOR := 0.6

var bundles: Array = []
var value := 0
var boss := 1
var hovered := -1
var picked := -1

var _cards: Array[Panel] = []
var _weights: Array = []

func _init() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE

## bundles wie GameRun.pot_offers; ein Bündel oder keins: keine Wahl, nichts zu sehen.
func open(p_bundles: Array, p_value: int, p_boss: int) -> void:
	bundles = p_bundles.duplicate()
	_weights = weights_of(bundles)
	value = p_value
	boss = p_boss
	hovered = -1
	picked = -1
	_build()
	visible = has_choice()

func close() -> void:
	visible = false

func has_choice() -> bool:
	return bundles.size() > 1

func unit() -> float:
	return maxf(minf(size.x / 100.0, size.y / UNIT_ROWS), 1.0)

## Reine Lage: {kicker, columns, names, bodies} in fenster-lokalen Pixeln. weights teilt die Breite
## (fehlt er, sind alle Karten gleich breit).
static func layout(area: Vector2, count: int, weights: Array = []) -> Dictionary:
	var u := maxf(minf(area.x / 100.0, area.y / UNIT_ROWS), 1.0)
	var pad := u * PAD_UNITS
	var gap := u * GAP_UNITS
	var kicker := Rect2(pad, 0.0, area.x - pad * 2.0, u * HEAD_UNITS)
	# Platz für das Heben: die Karten beginnen LIFT unter der Kopfzeile.
	var top := kicker.end.y + pad + u * LIFT_UNITS
	var bottom := area.y - pad
	var n := maxi(count, 1)
	var total := 0.0
	for i in n:
		total += float(weights[i]) if i < weights.size() else 1.0
	var free := area.x - pad * 2.0 - gap * float(n - 1)
	var name_h := u * NAME_UNITS * 1.3
	var columns: Array[Rect2] = []
	var names: Array[Rect2] = []
	var bodies: Array[Rect2] = []
	var x := pad
	for i in n:
		var col_w := free * (float(weights[i]) if i < weights.size() else 1.0) / total
		var col := Rect2(x, top, col_w, bottom - top)
		columns.append(col)
		names.append(Rect2(x + pad, top + pad * 0.5, col_w - pad * 2.0, name_h))
		var y0 := names[i].end.y + pad * 0.5
		bodies.append(Rect2(x + pad * 0.8, y0, col_w - pad * 1.6, maxf(0.0, col.end.y - pad - y0)))
		x += col_w + gap
	return {"kicker": kicker, "columns": columns, "names": names, "bodies": bodies}

## Breite je Karte nach ihrem Inhalt: die längste Zeile und die Zahl der Zeilen, gedeckelt.
static func weights_of(p_bundles: Array) -> Array:
	var out: Array = []
	for bundle: Dictionary in p_bundles:
		var lines := lines_of(bundle)
		var longest := 0
		for line in lines:
			longest = maxi(longest, String(line["text"]).length())
		out.append(clampf(float(maxi(longest, 12)) / 16.0 + 0.15 * float(lines.size()), 1.0, 2.4))
	return out

func current_layout() -> Dictionary:
	return layout(size, bundles.size(), _weights)

## Die Zeilen eines Bündels: {text, color}; gleiche Stücke stehen zusammen (×n).
static func lines_of(bundle: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var index := {}
	for item: Dictionary in bundle.get("items", []):
		var line := item_line(item)
		var key := String(line["text"])
		if index.has(key):
			var at: Dictionary = out[int(index[key])]
			at["count"] = int(at["count"]) + 1
			continue
		line["count"] = 1
		index[key] = out.size()
		out.append(line)
	for line in out:
		if int(line["count"]) > 1:
			line["text"] = "%d× %s" % [int(line["count"]), String(line["text"])]
		line.erase("count")
	return out

## Ein Stück in Worten und seiner Kennfarbe.
static func item_line(item: Dictionary) -> Dictionary:
	match String(item.get("kind", "")):
		PotBundle.ITEM_MONEY:
			return {"text": "$%d" % int(item["amount"]), "color": CasinoStyle.MONEY}
		PotBundle.ITEM_ENERGY:
			return {"text": "%d Energie" % int(item["amount"]), "color": CasinoStyle.ENERGY}
		PotBundle.ITEM_STAMP:
			var pack: Pack = item["pack"]
			var name := String(Pack.TYPE_NAMES.get(pack.type, pack.display_name))
			if pack.tier != Pack.TIER_NORMAL:
				name += " · " + Pack.tier_label(pack.tier)
			return {"text": name, "color": StampStoreView.pack_tint(pack)}
		PotBundle.ITEM_SOUL:
			var card: Pack = item["pack"]
			var glow := Essence.glow_for(card.essence_id)
			var rarity := Essence.rarity_name(card.essence_rarity() as Essence.Rarity) if card.essence_rarity() >= 0 else ""
			return {"text": "Seele %s · %s" % [card.display_name, rarity],
				"color": Color(minf(glow.r, 1.0), minf(glow.g, 1.0), minf(glow.b, 1.0))}
		PotBundle.ITEM_PART:
			var part: ComboPart = item["part"]
			return {"text": "%s · %s" % [part.display_name, part.rarity_name()], "color": part.rarity_color()}
	return {"text": String(item.get("kind", "")), "color": CasinoStyle.CARD_TEXT}

## Mitte der Karte i in Display-Pixeln (dorthin fliegt ihr Licht).
func card_center_px(i: int) -> Vector2:
	var columns: Array = current_layout()["columns"]
	if i < 0 or i >= columns.size():
		return position + size * 0.5
	return position + (columns[i] as Rect2).get_center()

## Karte unter einem Display-Pixel oder −1.
func column_at(pixel: Vector2) -> int:
	if not visible:
		return -1
	var local := pixel - position
	var columns: Array = current_layout()["columns"]
	for i in mini(columns.size(), bundles.size()):
		if (columns[i] as Rect2).grow(unit() * LIFT_UNITS).has_point(local):
			return i
	return -1

## Hover je Bild aus scene_root (der Zeiger liegt auf dem Tisch).
func hover_at(pixel: Vector2) -> void:
	var i := column_at(pixel)
	if i != hovered:
		hovered = i
		_paint()

## Wählt Bündel i, genau einmal.
func pick(i: int) -> void:
	if not visible or picked >= 0 or i < 0 or i >= bundles.size():
		return
	picked = i
	_paint()
	chosen.emit(i)

func text_px(i: int) -> int:
	var card := get_node_or_null("Card%d" % i)
	var line := card.find_child("Line0", true, false) as Label if card != null else null
	return line.get_theme_font_size("font_size") if line != null else 0

func line_texts(i: int) -> Array[String]:
	var out: Array[String] = []
	var card := get_node_or_null("Card%d" % i)
	if card == null:
		return out
	for node in card.find_children("Line*", "Label", true, false):
		out.append((node as Label).text)
	return out

func _build() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	_cards.clear()
	if not has_choice():
		return
	var u := unit()
	var lay := current_layout()
	var kicker := _label("Kicker", KICKER % [boss, PotReadoutView.group_digits(value)], u * KICKER_UNITS,
		PotReadoutView.FACTOR_TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	kicker.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_place(kicker, lay["kicker"])
	add_child(kicker)
	var columns: Array = []
	var scale := 1.0
	for i in bundles.size():
		var bundle: Dictionary = bundles[i]
		var col: Rect2 = lay["columns"][i]
		var card := Panel.new()
		card.name = "Card%d" % i
		card.mouse_filter = Control.MOUSE_FILTER_STOP
		_place(card, col)
		card.gui_input.connect(_on_card_input.bind(i))
		add_child(card)
		_cards.append(card)
		var name_rect: Rect2 = lay["names"][i]
		var head := VBoxContainer.new()
		head.mouse_filter = Control.MOUSE_FILTER_IGNORE
		head.add_theme_constant_override("separation", 0)
		_place(head, Rect2(name_rect.position - col.position, name_rect.size))
		card.add_child(head)
		head.add_child(_label("Name", String(bundle.get("name", "")), u * NAME_UNITS, CasinoStyle.CREAM,
			HORIZONTAL_ALIGNMENT_CENTER))
		var body_rect: Rect2 = lay["bodies"][i]
		var column := VBoxContainer.new()
		column.mouse_filter = Control.MOUSE_FILTER_IGNORE
		column.add_theme_constant_override("separation", int(u * 0.4))
		_place(column, Rect2(body_rect.position - col.position, body_rect.size))
		card.add_child(column)
		var labels: Array[Label] = []
		var lines := lines_of(bundle)
		for k in lines.size():
			var label := _label("Line%d" % k, String(lines[k]["text"]), u * LINE_UNITS, lines[k]["color"] as Color)
			label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			label.custom_minimum_size.x = body_rect.size.x
			column.add_child(label)
			labels.append(label)
		scale = minf(scale, _fit_scale(labels, body_rect.size, u))
		columns.append(labels)
	# EINE Schrift für alle Karten: die vollste bestimmt sie.
	for labels: Array in columns:
		for label: Label in labels:
			label.add_theme_font_size_override("font_size", int(u * LINE_UNITS * scale))
	_paint()

func _fit_scale(labels: Array[Label], area: Vector2, u: float) -> float:
	var scale := 1.0
	while scale > FIT_FLOOR:
		var px := int(u * LINE_UNITS * scale)
		var height := 0.0
		for label in labels:
			height += ShopController.wrapped_height(label.get_theme_font("font"), label.text, area.x, px, 0) + u * 0.4
		if height <= area.y:
			break
		scale -= 0.06
	return scale

func _on_card_input(event: InputEvent, i: int) -> void:
	var button := event as InputEventMouseButton
	if button != null and button.pressed and button.button_index == MOUSE_BUTTON_LEFT:
		pick(i)

func _paint() -> void:
	var u := unit()
	var lay := current_layout()
	for i in _cards.size():
		var box := StyleBoxFlat.new()
		box.bg_color = CARD_BG
		var lit := i == hovered or i == picked
		box.border_color = HOVER_EDGE if lit else EDGE
		box.set_border_width_all(maxi(2, int(u * 0.4)) if lit else maxi(1, int(u * 0.2)))
		box.set_corner_radius_all(int(u * 1.2))
		if lit:
			box.shadow_color = Color(PotReadoutView.FACTOR_TEXT, 0.3)
			box.shadow_size = int(u * 0.9)
		_cards[i].add_theme_stylebox_override("panel", box)
		var col: Rect2 = lay["columns"][i]
		_cards[i].position = col.position - Vector2(0.0, u * LIFT_UNITS if lit else 0.0)

func _label(node_name: String, text: String, px: float, color: Color,
		align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var label := CasinoStyle.label(text, px, color, align, 2)
	label.name = node_name
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label

static func _place(node: Control, rect: Rect2) -> void:
	node.position = rect.position
	node.size = rect.size
