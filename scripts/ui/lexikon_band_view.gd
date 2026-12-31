class_name LexikonBandView
extends Control
## Der gemalte Boden des Lexikon-Bands: Schilder und Texte der sichtbaren Zeilen. Er malt nur,
## die Körper dazu legt LexikonPitView (Orte: LexikonBand.bodies). Maße in Einheiten × LexikonBand.PX.

const GROUND := Color(0.035, 0.042, 0.08)
const SEAM := Color(0.015, 0.018, 0.035)
const SEAM_PITCH := 1.1
const CARD := Color(0.028, 0.036, 0.07)
const DRAWER := Color(0.05, 0.065, 0.12)
const HOVER := Color(1.45, 1.45, 1.45)
const OWNED := Color(0.45, 1.0, 0.55)
const TITLE_FONT := preload("res://assets/fonts/BarlowCondensed-Bold.ttf")
const FLASH_TIME := 0.9
const BOLT: Array[Vector2] = [Vector2(0.35, -1.2), Vector2(-0.75, 0.2), Vector2(-0.08, 0.2),
	Vector2(-0.35, 1.2), Vector2(0.75, -0.25), Vector2(0.08, -0.25)]

## Was der Zeiger trifft (pick).
const HIT_NONE := {"kind": "", "id": ""}

var rows: Array[Dictionary] = []
var owned := {}
## So weit ist über und unter dem Fenster weitergemalt: dort läuft das Band unter den Tisch.
var lead := 0.0
var _offset := 0.0
var _belt: Control
var _shown := {}  # Zeilen-Index -> Control
var _hover: Label
var _hover_disk := ""
var _flash_index := -1
var _flash := 0.0

func _init() -> void:
	name = "LexikonBandView"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_belt = Control.new()
	_belt.name = "Band"
	_belt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_belt)

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), GROUND)
	var pitch := SEAM_PITCH * LexikonBand.PX
	var y := -fposmod((_offset - lead) * LexikonBand.PX, pitch)
	while y < size.y:
		draw_rect(Rect2(0.0, y, size.x, 2.0), SEAM)
		y += pitch

func set_rows(list: Array[Dictionary]) -> void:
	rows = list
	for node: Control in _shown.values():
		node.free()
	_shown.clear()
	_hover = null
	_hover_disk = ""
	_flash_index = -1
	set_view(_offset)

func set_owned(ids: Dictionary) -> void:
	owned = ids
	for index: int in _shown.keys():
		var node: Control = _shown[index]
		if rows[index]["kind"] != LexikonBand.KIND_DRAWER:
			node.queue_redraw()
			continue
		# Die Marken der Richtungen sind Knoten, sie wechseln nur mit einem Neubau.
		if _hover != null and node.is_ancestor_of(_hover):
			_hover = null
		node.free()
		_shown[index] = _build_row(index)

## Der EINE Schreiber des Standes: nur Zeilen im Fenster haben Knoten.
func set_view(v: float) -> void:
	_offset = v
	_belt.position.y = -roundf((v - lead) * LexikonBand.PX)
	queue_redraw()
	if rows.is_empty():
		return
	var first := LexikonBand.index_at(rows, v - lead)
	var last := LexikonBand.index_at(rows, v - lead + size.y / LexikonBand.PX)
	for index: int in _shown.keys():
		if index < first or index > last:
			if _hover != null and _shown[index].is_ancestor_of(_hover):
				_hover = null
			_shown[index].free()
			_shown.erase(index)
	for index in range(first, last + 1):
		if not _shown.has(index):
			_shown[index] = _build_row(index)

func shown_count() -> int:
	return _shown.size()

# --- Zeiger --------------------------------------------------------------------------

## Was liegt am Punkt (Einheiten im Fenster): {kind: "link"/"disk", id}.
func pick(at: Vector2) -> Dictionary:
	if rows.is_empty() or not Rect2(Vector2(0.0, -lead), size / LexikonBand.PX).has_point(at):
		return HIT_NONE
	var word := _word_at(at)
	if word != null:
		return {"kind": "link", "id": String(word.get_meta("id"))}
	var v := at.y + _offset
	var row := rows[LexikonBand.index_at(rows, v)]
	if row["kind"] == LexikonBand.KIND_GRID and v < float(row["v"]) + LexikonBand.GRID_HEIGHT:
		var column := clampi(int(at.x / (LexikonBand.WIDTH / LexikonBand.GRID_COLUMNS)), 0, LexikonBand.GRID_COLUMNS - 1)
		if column < (row["ids"] as Array).size():
			return {"kind": "disk", "id": String(row["ids"][column])}
	return HIT_NONE

func _word_at(at: Vector2) -> Label:
	var index := LexikonBand.index_at(rows, at.y + _offset)
	var node: Control = _shown.get(index)
	if node == null:
		return null
	for child in node.get_children():
		var text := child as LexikonText
		if text != null:
			var word := text.word_at((at + Vector2(0.0, lead)) * LexikonBand.PX - _belt.position - node.position - text.position)
			if word != null:
				return word
	return null

## Hellt das Verweis-Wort am Punkt auf; links daneben (x < 0) keins. true = etwas hat sich geändert.
func set_hover(at: Vector2) -> bool:
	var word := _word_at(at) if at.x >= 0.0 and not rows.is_empty() else null
	if word == _hover:
		return false
	if _hover != null and is_instance_valid(_hover):
		_hover.self_modulate = Color.WHITE
	_hover = word
	if _hover != null:
		_hover.self_modulate = HOVER
	return true

## Der Rand einer Zeile blitzt: hierhin führte der Sprung.
func flash(index: int) -> void:
	_flash_index = index
	_flash = 1.0

func flashing() -> bool:
	return _flash > 0.0

func advance(delta: float) -> void:
	if _flash <= 0.0:
		return
	_flash = maxf(_flash - delta / FLASH_TIME, 0.0)
	var node: Control = _shown.get(_flash_index)
	if node != null:
		node.queue_redraw()

func settle_hard() -> void:
	advance(FLASH_TIME)

# --- Zeilen --------------------------------------------------------------------------

func _build_row(index: int) -> Control:
	var row := rows[index]
	var node := Control.new()
	node.name = "Zeile%d" % index
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.position = Vector2(0.0, roundf(float(row["v"]) * LexikonBand.PX))
	node.size = Vector2(LexikonBand.WIDTH, float(row["h"])) * LexikonBand.PX
	node.draw.connect(_draw_row.bind(node, index))
	_belt.add_child(node)
	match String(row["kind"]):
		LexikonBand.KIND_HEADING:
			_title(node, Rect2(0.6, 0.55, 18.0, 1.7), String(row["title"]).to_upper(), 66, CasinoStyle.GOLD)
		LexikonBand.KIND_GROUP:
			var tint: Color = Pack.rarity_color(row["rarity"]) if row.has("rarity") else CasinoStyle.CARD_MUTED
			_title(node, Rect2(0.6, 0.2, 18.0, 1.2), String(row["title"]).capitalize(), 42, tint)
		LexikonBand.KIND_GRID:
			for i in (row["ids"] as Array).size():
				var e := Lexikon.entry(row["ids"][i])
				var width := LexikonBand.WIDTH / LexikonBand.GRID_COLUMNS
				var label := _title(node, Rect2(width * i + 0.1, 6.85, width - 0.2, 1.2), e["title"], 40,
					Pack.rarity_color(e["rarity"]).lightened(0.25))
				label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		LexikonBand.KIND_DRAWER:
			_entry(node, row["id"], LexikonBand.DRAWER_PAD, LexikonBand.drawer_width(), 0.4)
		LexikonBand.KIND_ROW:
			var id: String = row["id"]
			_entry(node, id, LexikonBand.row_shape(id).x, LexikonBand.text_width(id), 0.1)
			if LexikonBand.SIGNS.has(id) and id != Lexikon.ENERGIE:
				var sign_label := _title(node, Rect2(0.7, 0.0, 4.2, float(row["h"]) - LexikonBand.ROW_GAP),
					LexikonBand.SIGNS[id], 104, tint_of(id))
				sign_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return node

func _entry(node: Control, id: String, left: float, width: float, top: float) -> void:
	var e := Lexikon.entry(id)
	_title(node, Rect2(left, top, width, 1.3), e["title"], LexikonBand.TITLE_PX, tint_of(id))
	var meta := CasinoStyle.label(e["meta"], LexikonBand.META_PX, CasinoStyle.CARD_MUTED, HORIZONTAL_ALIGNMENT_RIGHT)
	_place(meta, Rect2(left, top + 0.15, width, 1.0))
	node.add_child(meta)
	var text := LexikonText.new()
	text.font_px = LexikonBand.TEXT_PX
	text.color = CasinoStyle.CARD_TEXT
	node.add_child(text)
	_place(text, Rect2(left, top + LexikonBand.TITLE_HEIGHT - 0.1, width, LexikonBand.text_height(id, width)))
	text.set_source(e["body"], id)
	var below := Vector2(left, text.position.y / LexikonBand.PX + LexikonBand.text_height(id, width))
	if Prestige.ENABLED and ItemPath.has(id):
		_path(node, id, below, width)
	elif not Prestige.ENABLED:
		_ways(node, id, below, width)

## Die beiden Richtungen eines Charms: ◇ in ihrer Seltenheit; trägt die eigene Diskette eine, ist sie ◆ und grün, die andere blaß.
func _ways(node: Control, id: String, at: Vector2, width: float) -> void:
	var plan := LexikonBand.ways_layout(id, width)
	var lines: Array = plan["lines"]
	if lines.is_empty():
		return
	_words(node, LexikonBand.WAYS_HEAD, id, (plan["head"] as Rect2), at, CasinoStyle.CARD_MUTED)
	var chosen := lines.any(func(line: Dictionary) -> bool: return owned.has(line["way"]))
	for line: Dictionary in lines:
		var way := String(line["way"])
		var mine := owned.has(way)
		var rect: Rect2 = line["rect"]
		var tint := OWNED if mine else Pack.rarity_color(Pack.RARITY_KEYS.find(CharmWay.rarity_of(way))).lightened(0.2)
		if chosen and not mine:
			tint = Color(tint, 0.45)
		var mark := CasinoStyle.label(PathText.MASTER if mine else PathText.MASTER_OPEN, LexikonBand.TEXT_PX, tint)
		mark.name = "Marke_%s" % way.get_slice("+", 1)
		_place(mark, Rect2(at + Vector2(0.0, rect.position.y), Vector2(LexikonBand.PATH_MARK, 0.9)))
		node.add_child(mark)
		_words(node, line["text"], id, rect, at, OWNED.lerp(Color.WHITE, 0.45) if mine else (CasinoStyle.CARD_MUTED if chosen else CasinoStyle.CARD_TEXT))

func _words(node: Control, source: String, id: String, rect: Rect2, at: Vector2, tint: Color) -> void:
	var line := LexikonText.new()
	line.font_px = LexikonBand.TEXT_PX
	line.color = tint
	node.add_child(line)
	_place(line, Rect2(at + rect.position, rect.size))
	line.set_source(source, id)

## Der Weg eines Dings zum Lesen: jeder gegangene Schritt ist gefüllt, der letzte davon hell.
func _path(node: Control, id: String, at: Vector2, width: float) -> void:
	var plan := LexikonBand.path_layout(id, width)
	var own := Lexikon.path_step(id)
	var lime := _ldr(PrestigeView.PRESTIGE_COLOR)
	var head := CasinoStyle.label("AUSBAU %d VON %d" % [own, ItemPath.last(id)], LexikonBand.PATH_PX,
		lime if own > 0 else CasinoStyle.CARD_MUTED)
	_place(head, Rect2(at + Vector2(0.0, LexikonBand.PATH_GAP), Vector2(width, LexikonBand.PATH_HEAD)))
	node.add_child(head)
	for spec: Dictionary in plan["steps"]:
		var step := int(spec["step"])
		var rect := Rect2(at + (spec["rect"] as Rect2).position, (spec["rect"] as Rect2).size)
		var gone := step > 0 and step <= own
		if step > 0:
			var tint := CasinoStyle.CARD_MUTED if not gone else (lime if step == own else lime.darkened(0.4))
			var chip := Panel.new()
			chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
			chip.add_theme_stylebox_override("panel", CasinoStyle.flat_box(Color(tint, 0.9 if gone else 0.06), Color(tint, 1.0 if gone else 0.5), 2.0, 8.0, 0.0))
			node.add_child(chip)
			_place(chip, rect)
		var ink := CasinoStyle.INK if gone else (CasinoStyle.CARD_TEXT if step > 0 or own == 0 else CasinoStyle.CARD_MUTED)
		var word := CasinoStyle.label(PathText.MASTER if gone and ItemPath.is_master(id, step) else String(spec["text"]), LexikonBand.PATH_PX, ink,
			HORIZONTAL_ALIGNMENT_CENTER if step > 0 else HORIZONTAL_ALIGNMENT_LEFT)
		word.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_place(word, rect)
		node.add_child(word)
	var master: Dictionary = plan["master"]
	var done := ItemPath.is_master(id, own)
	var mark := CasinoStyle.label(PathText.MASTER if done else PathText.MASTER_OPEN, LexikonBand.TEXT_PX, lime)
	_place(mark, Rect2(at + Vector2(0.0, (master["rect"] as Rect2).position.y), Vector2(LexikonBand.PATH_MARK, 0.9)))
	node.add_child(mark)
	_words(node, master["text"], id, master["rect"], at, lime.lerp(Color.WHITE, 0.45) if done else CasinoStyle.CARD_MUTED)

func _title(node: Control, rect: Rect2, text: String, px: int, tint: Color) -> Label:
	var label := CasinoStyle.label(text, px, tint)
	label.add_theme_font_override("font", TITLE_FONT)
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_place(label, rect)
	node.add_child(label)
	return label

static func _place(node: Control, rect: Rect2) -> void:
	node.position = rect.position * LexikonBand.PX
	node.size = rect.size * LexikonBand.PX

## Die Farbe eines Eintrags: Wertungsart, Essenz, Regel, sonst seine Seltenheit.
static func tint_of(id: String) -> Color:
	match id:
		Lexikon.BASISPUNKTE:
			return _ldr(TableScreen.TRAIL_BASE_COLOR)
		Lexikon.MULT:
			return _ldr(TableScreen.TRAIL_MULT_COLOR)
		Lexikon.KRIT:
			return _ldr(TableScreen.CRIT_COLOR)
		Lexikon.ENERGIE:
			return _ldr(CasinoStyle.ENERGY)
		Lexikon.GELD:
			return _ldr(CasinoStyle.MONEY)
	var e := Lexikon.entry(id)
	if e.is_empty():
		return CasinoStyle.CREAM
	if e["category"] == Lexikon.CAT_ESSENZEN:
		var essence := Essence.by_id(id.get_slice(":", 1))
		if essence != null:
			return essence.glow.lightened(0.5) if essence.glow.get_luminance() < 0.35 else _ldr(essence.glow)
	if e["category"] == Lexikon.CAT_REGELN:
		return RuleGlyph.TINT
	return Pack.rarity_color(e["rarity"]).lightened(0.2) if int(e["rarity"]) >= 0 else CasinoStyle.CREAM

static func _ldr(color: Color) -> Color:
	var peak := maxf(1.0, maxf(color.r, maxf(color.g, color.b)))
	return Color(color.r / peak, color.g / peak, color.b / peak)

# --- Malen ---------------------------------------------------------------------------

func _draw_row(node: Control, index: int) -> void:
	var row := rows[index]
	var u := LexikonBand.PX
	var glow := _flash if index == _flash_index else 0.0
	match String(row["kind"]):
		LexikonBand.KIND_HEADING:
			node.draw_rect(Rect2(0.6 * u, 2.2 * u, (LexikonBand.WIDTH - 1.2) * u, 2.0), CasinoStyle.GOLD)
		LexikonBand.KIND_GRID:
			for i in (row["ids"] as Array).size():
				var at := Vector2(LexikonBand.column_u(i), LexikonBand.DISK_V) * u
				if glow > 0.0:
					var half := Vector2(3.15, 3.42) * u
					node.draw_rect(Rect2(at - half, half * 2.0), Color(CasinoStyle.LEXIKON_LINK, glow), false, 6.0)
				if owned.has(row["ids"][i]):
					node.draw_circle(Vector2(at.x, 8.05 * u), 0.13 * u, OWNED)
		LexikonBand.KIND_DRAWER:
			var tint := tint_of(row["id"])
			var rect := Rect2(0.3 * u, 0.0, (LexikonBand.WIDTH - 0.6) * u, (float(row["h"]) - 0.4) * u)
			node.draw_style_box(CasinoStyle.flat_box(DRAWER, tint, 4.0, 14.0, 0.0), rect)
			var x := LexikonBand.column_u(row["column"]) * u
			node.draw_colored_polygon(PackedVector2Array([Vector2(x - 0.55 * u, 2.0), Vector2(x, -0.5 * u),
				Vector2(x + 0.55 * u, 2.0)]), tint)
		LexikonBand.KIND_ROW:
			_draw_card(node, row, glow)

func _draw_card(node: Control, row: Dictionary, glow: float) -> void:
	var u := LexikonBand.PX
	var id: String = row["id"]
	var tint := tint_of(id)
	var rect := Rect2(LexikonBand.SIDE * u, 0.0, (LexikonBand.WIDTH - LexikonBand.SIDE * 2.0) * u,
		(float(row["h"]) - LexikonBand.ROW_GAP) * u)
	var border := Color(tint, 0.35).lerp(CasinoStyle.LEXIKON_LINK, glow)
	node.draw_style_box(CasinoStyle.flat_box(CARD, border, 2.0 + 5.0 * glow, 12.0, 0.0), rect)
	node.draw_rect(Rect2(rect.position + Vector2(0.0, 14.0), Vector2(5.0, rect.size.y - 28.0)), tint)
	if owned.has(id):
		node.draw_circle(Vector2(rect.end.x - 0.35 * u, rect.end.y - 0.35 * u), 0.13 * u, OWNED)
	if row["chapter"] == Lexikon.CAT_REGELN:
		var rule := BarRule.make(id.get_slice(":", 1))
		var edge := 1.7 * u
		RuleGlyph.draw(node, rule.group, Vector2(2.4 * u - edge * 0.5, (rect.size.y - edge) * 0.5), edge, RuleGlyph.TINT)
	elif id == Lexikon.ENERGIE:
		# Gemalt, weil die Schrift den Blitz als buntes Bild setzt.
		var bolt := PackedVector2Array()
		for corner: Vector2 in BOLT:
			bolt.append(Vector2(2.8 * u, rect.size.y * 0.5) + corner * u)
		node.draw_colored_polygon(bolt, tint)
	elif id == LexikonBand.FORMS_ID:
		_draw_forms(node, rect.size.y)

func _draw_forms(node: Control, bottom: float) -> void:
	var u := LexikonBand.PX
	var list := LexikonBand.shapes()
	var columns := LexikonBand.form_columns()
	var top := bottom - (LexikonBand.extra_height(LexikonBand.FORMS_ID) - 0.1) * u
	for i in list.size():
		var cells: Array = BossStamp.SHAPES[list[i]]
		var box := Rect2(Vector2(cells[0]), Vector2.ONE)
		for cell: Vector2i in cells:
			box = box.merge(Rect2(Vector2(cell), Vector2.ONE))
		var edge := minf(LexikonBand.FORM_CELL, 2.2 / maxf(box.size.x, box.size.y)) * u
		@warning_ignore("integer_division")
		var middle := Vector2(0.8 + (i % columns + 0.5) * LexikonBand.FORM_PITCH.x, (i / columns + 0.5) * LexikonBand.FORM_PITCH.y) * u
		for cell: Vector2i in cells:
			var at := middle + Vector2(0.0, top) + (Vector2(cell) - box.get_center()) * edge
			node.draw_rect(Rect2(at, Vector2.ONE * (edge - 3.0)), CasinoStyle.GREEN)
