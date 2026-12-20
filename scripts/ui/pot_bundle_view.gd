class_name PotBundleView
extends Control
## Die Spalten der BÜNDEL nach dem Boss-Sieg als Seite im Hub, unter den drei Haufen der Grube
## (docs/plan_topf_haufen.md): je Feld (Kasse, Ware, Hauptgewinn) Name und Inhalt als Zeilen in den
## Kennfarben; ein Feld ohne Bündel bleibt leer. Hover und Wahl setzt scene_root (Haufen ODER Spalte);
## malt und meldet nur, gebucht wird in scene_root.

signal chosen(index: int)

const KICKER := "BOSS %d BESIEGT · WERT %s · WÄHLE EINEN HAUFEN"
const CARD_BG := Color(0.035, 0.04, 0.075, 0.92)
const EDGE := Color(0.55, 0.6, 0.72, 0.5)
const HOVER_EDGE := Color(0.92, 0.95, 1.0, 0.9)
## Die Felder von links nach rechts; ihre Lage in der Grube ist fest.
const FIELDS: Array[String] = [PotBundle.CASH, PotBundle.GOODS, PotBundle.JACKPOT]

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
const FIT_FLOOR := 0.45

var bundles: Array = []
var value := 0
var boss := 1
## Feld unter Zeiger bzw. gewählt (−1 = keins).
var hovered := -1
var picked := -1
## Je Feld der Index in bundles (−1 = leer).
var field_bundle: Array[int] = [-1, -1, -1]
## Mitten der Spalten (lokal, px) und ihre Breite; leer = gleiche Drittel.
var centers: Array = []
var column_width := 0.0
## Die Spalten enden so tief (lokal, px; 0 = Seitenfuß); gesetzt baut neu.
var max_height := 0.0:
	set(value):
		if not is_equal_approx(value, max_height):
			max_height = value
			_build()

var _cards := {}

func _init() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(_build)

static func field_of(bundle: Dictionary) -> int:
	return FIELDS.find(String(bundle.get("id", "")))

## bundles wie GameRun.pot_offers. Sichtbar macht sie scene_root (als Hub-Seite).
func open(p_bundles: Array, p_value: int, p_boss: int) -> void:
	bundles = p_bundles.duplicate()
	field_bundle = [-1, -1, -1]
	for i in bundles.size():
		var field := field_of(bundles[i])
		if field >= 0:
			field_bundle[field] = i
	value = p_value
	boss = p_boss
	hovered = -1
	picked = -1
	_build()

func close() -> void:
	visible = false

func has_choice() -> bool:
	return bundles.size() > 1

## Die Spalten stehen unter den Haufen: Mitten in lokalen px, gleiche Breite.
func set_columns(p_centers: Array, width: float) -> void:
	if p_centers == centers and is_equal_approx(width, column_width):
		return
	centers = p_centers.duplicate()
	column_width = width
	_build()

func unit() -> float:
	return maxf(minf(size.x / 100.0, size.y / UNIT_ROWS), 1.0)

## Reine Lage: {kicker, columns, names, bodies} je Feld in lokalen Pixeln.
static func layout(area: Vector2, p_centers: Array = [], width := 0.0, low := 0.0) -> Dictionary:
	var u := maxf(minf(area.x / 100.0, area.y / UNIT_ROWS), 1.0)
	var pad := u * PAD_UNITS
	var gap := u * GAP_UNITS
	var kicker := Rect2(pad, 0.0, area.x - pad * 2.0, u * HEAD_UNITS)
	var top := kicker.end.y + pad + u * LIFT_UNITS
	var bottom := minf(area.y, low) - pad if low > 0.0 else area.y - pad
	var thirds := (area.x - pad * 2.0 - gap * 2.0) / 3.0
	var col_w := width if width > 0.0 else thirds
	var name_h := u * NAME_UNITS * 1.3
	var columns: Array[Rect2] = []
	var names: Array[Rect2] = []
	var bodies: Array[Rect2] = []
	for i in FIELDS.size():
		var mid: float = float(p_centers[i]) if i < p_centers.size() \
			else pad + thirds * 0.5 + float(i) * (thirds + gap)
		var x := clampf(mid - col_w * 0.5, 0.0, maxf(area.x - col_w, 0.0))
		var col := Rect2(x, top, col_w, maxf(bottom - top, 1.0))
		columns.append(col)
		names.append(Rect2(x + pad, top + pad * 0.5, col_w - pad * 2.0, name_h))
		var y0 := names[i].end.y + pad * 0.5
		bodies.append(Rect2(x + pad * 0.8, y0, col_w - pad * 1.6, maxf(0.0, col.end.y - pad - y0)))
	return {"kicker": kicker, "columns": columns, "names": names, "bodies": bodies}

func current_layout() -> Dictionary:
	return layout(size, centers, column_width, max_height)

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

const CHARM_RARITY_NAMES := {Charm.RARITY_COMMON: "Gewöhnlich", Charm.RARITY_UNCOMMON: "Ungewöhnlich",
	Charm.RARITY_RARE: "Selten", Charm.RARITY_LEGENDARY: "Legendär"}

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
		PotBundle.ITEM_CHARM:
			var charm: Charm = item["charm"]
			return {"text": "Charm %s · %s" % [charm.display_name, String(CHARM_RARITY_NAMES.get(charm.rarity, ""))],
				"color": Charm.RARITY_COLORS.get(charm.rarity, CasinoStyle.CARD_TEXT)}
		PotBundle.ITEM_PART:
			var part: ComboPart = item["part"]
			return {"text": "%s · %s" % [part.display_name, part.rarity_name()], "color": part.rarity_color()}
	return {"text": String(item.get("kind", "")), "color": CasinoStyle.CARD_TEXT}

## Feld der Spalte unter einem lokalen Pixel (nur Felder mit Bündel) oder −1.
func column_at(local: Vector2) -> int:
	if not visible:
		return -1
	var columns: Array = current_layout()["columns"]
	for i in FIELDS.size():
		if field_bundle[i] >= 0 and (columns[i] as Rect2).grow(unit() * LIFT_UNITS).has_point(local):
			return i
	return -1

## Mitte der Spalte eines Felds (lokal).
func column_center(field: int) -> Vector2:
	var columns: Array = current_layout()["columns"]
	if field < 0 or field >= columns.size():
		return size * 0.5
	return (columns[field] as Rect2).get_center()

## Hover je Bild aus scene_root: Haufen oder Spalte.
func set_hovered(field: int) -> void:
	if field != hovered:
		hovered = field
		_paint()

## Wählt das Bündel in Feld field, genau einmal.
func pick_field(field: int) -> void:
	if field < 0 or field >= FIELDS.size():
		return
	pick(field_bundle[field])

## Wählt Bündel index (in bundles), genau einmal.
func pick(index: int) -> void:
	if picked >= 0 or not has_choice() or index < 0 or index >= bundles.size():
		return
	picked = field_of(bundles[index])
	_paint()
	chosen.emit(index)

func text_px(field: int) -> int:
	var card: Control = _cards.get(field)
	var line := card.find_child("Line0", true, false) as Label if card != null else null
	return line.get_theme_font_size("font_size") if line != null else 0

func line_texts(field: int) -> Array[String]:
	var out: Array[String] = []
	var card: Control = _cards.get(field)
	if card == null:
		return out
	for node in card.find_children("Line*", "Label", true, false):
		out.append((node as Label).text)
	return out

func card_of(field: int) -> Control:
	return _cards.get(field)

func _build() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	_cards.clear()
	if not has_choice() or size.x < 10.0 or size.y < 10.0:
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
	for field in FIELDS.size():
		if field_bundle[field] < 0:
			continue
		var bundle: Dictionary = bundles[field_bundle[field]]
		var col: Rect2 = lay["columns"][field]
		var card := Panel.new()
		card.name = "Card%d" % field
		card.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_place(card, col)
		add_child(card)
		_cards[field] = card
		var name_rect: Rect2 = lay["names"][field]
		var head := _label("Name", String(bundle.get("name", "")), u * NAME_UNITS, CasinoStyle.CREAM,
			HORIZONTAL_ALIGNMENT_CENTER)
		_place(head, Rect2(name_rect.position - col.position, name_rect.size))
		card.add_child(head)
		var body_rect: Rect2 = lay["bodies"][field]
		var column := VBoxContainer.new()
		column.mouse_filter = Control.MOUSE_FILTER_IGNORE
		column.add_theme_constant_override("separation", int(u * 0.4))
		_place(column, Rect2(body_rect.position - col.position, body_rect.size))
		card.add_child(column)
		var labels: Array[Label] = []
		var lines := lines_of(bundle)
		for k in lines.size():
			var label := _label("Line%d" % k, String(lines[k]["text"]), u * LINE_UNITS, lines[k]["color"] as Color,
				HORIZONTAL_ALIGNMENT_CENTER)
			label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			label.custom_minimum_size.x = body_rect.size.x
			column.add_child(label)
			labels.append(label)
		scale = minf(scale, _fit_scale(labels, body_rect.size, u))
		columns.append(labels)
	# EINE Schrift für alle Spalten: die vollste bestimmt sie.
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

func _paint() -> void:
	var u := unit()
	var lay := current_layout()
	for field: int in _cards:
		var box := StyleBoxFlat.new()
		box.bg_color = CARD_BG
		var lit := field == hovered or field == picked
		box.border_color = HOVER_EDGE if lit else EDGE
		box.set_border_width_all(maxi(2, int(u * 0.4)) if lit else maxi(1, int(u * 0.2)))
		box.set_corner_radius_all(int(u * 1.2))
		if lit:
			box.shadow_color = Color(PotReadoutView.FACTOR_TEXT, 0.3)
			box.shadow_size = int(u * 0.9)
		var card: Panel = _cards[field]
		card.add_theme_stylebox_override("panel", box)
		var col: Rect2 = lay["columns"][field]
		card.position = col.position - Vector2(0.0, u * LIFT_UNITS if lit else 0.0)

func _label(node_name: String, text: String, px: float, color: Color,
		align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var label := CasinoStyle.label(text, px, color, align, 2)
	label.name = node_name
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return label

static func _place(node: Control, rect: Rect2) -> void:
	node.position = rect.position
	node.size = rect.size
