class_name StampStoreView
extends Control
## Das STEMPELLAGER der Werkstatt ist eine SPEICHERBANK (Plan docs/plan_stempel_riegel.md, 2.4):
## ein festes Raster ROWS × COLS GEMEINSAMER Plätze, geordnet nach Sorte, dann Liste, lückenlos von
## hinten links. Je Platz vorn ein FENSTER (Mini-Form, Wert), dahinter das MAUL, in dem der Riegel
## geneigt steckt. Gemalt wird NICHTS: das Fenster rechnet, meldet Rechtecke in Display-Pixeln und
## trägt den Tipp; die Körper gehören scene_root (StampStoreBody, StampStick).

## Ein gelagerter Stempel wurde angetippt (er soll in einen Leser der Bank).
signal stamp_pressed(uid: int)

const GOLD := Color("#ffd319")
## Sorten-Farben - Schlüssel sind Pack.SHELF_ORDER (Rune.tint-Regel: data importiert nie ui).
const COLORS := {
	Engraving.CATEGORY_NUMBER: Color("#50fa7b"),
	Engraving.CATEGORY_MATERIAL: Color("#ff79c6"),
	Engraving.CATEGORY_DICE: Color("#ffd319"),
	Pack.SHELF_SPECIAL: Color("#bd93f9"),
}
## Faktor-Zellen (Boss-Stempel) tragen LILA.
const MULTIPLIER_TINT := Color("#9a4dff")
## Das SEELEN-Paket: die Schale in Seelen-Violett.
const SOUL_PACK_TINT := Color("#a66bff")
## Der kühle Leerton eines unbelegten Platzes.
const EMPTY_TINT := Color(0.34, 0.38, 0.58)

const ROWS := 5
const COLS := 6
## Maße in Welt (1 Brettzelle = 1,92 Welt = cell Display-px).
const COL_PITCH := 1.92 * DieBloom.LINE_PITCH
const ROW_PITCH := 2.05
const MARGIN_X := 0.8
const MARGIN_BACK := 0.3
const MARGIN_FRONT := 0.2
const WIDTH := COL_PITCH * COLS + MARGIN_X * 2.0
const DEPTH := ROW_PITCH * ROWS + MARGIN_BACK + MARGIN_FRONT
## Ein Platz von hinten: das Maul (Mitte MAW_AT ab der Reihen-Hinterkante), davor das Fenster.
const MAW_AT := 0.43
const MAW := Vector2(1.84, 0.42)
const WINDOW_AT := 1.23
const WINDOW := Vector2(2.1, 0.96)
## Ab so vielen Display-px Weg ist aus dem Druck kein Tipp mehr.
const DRAG_THRESHOLD := 8.0
const BAR_NAMES := {
	Engraving.CATEGORY_NUMBER: "Zahl",
	Engraving.CATEGORY_MATERIAL: "Material",
	Engraving.CATEGORY_DICE: "Rune",
	Pack.SHELF_SPECIAL: "Sonder",
}

## Die Farbe einer Sorte.
static func tint_of(shelf: String) -> Color:
	return COLORS.get(shelf, GOLD)

static func pack_tint(pack: Pack) -> Color:
	if pack == null:
		return GOLD
	return tint_of(Pack.shelf_of(pack))

## ... nach Größe getönt.
static func card_shade(shelf: String, tier: int) -> Color:
	return tier_shade(tint_of(shelf), tier)

## Die GRÖSSE ist die Sättigung: entsättigt wird zum Grau gleicher Helligkeit.
const TIER_SATURATION := [0.55, 0.8, 1.0]

static func tier_shade(base: Color, tier: int) -> Color:
	var grey := base.get_luminance()
	var share: float = TIER_SATURATION[clampi(tier, 0, TIER_SATURATION.size() - 1)]
	return Color(grey, grey, grey, base.a).lerp(base, share)

## Die Farbe eines PAKETS (CardPack-Sorte): die Sortenfarbe seiner Karten.
static func card_pack_tint(card_pack_sort: String) -> Color:
	if card_pack_sort == CardPack.SORT_SOUL:
		return SOUL_PACK_TINT
	if not CardPack.SORT_TYPES.has(card_pack_sort):
		return COLORS[Pack.SHELF_SPECIAL]
	var pack_type := String(CardPack.SORT_TYPES[card_pack_sort])
	return COLORS.get(Pack.shelf_for_pack_type(pack_type), GOLD)

## Name und Zahl einer Sorte („Zahl 8“).
static func bar_text(section: int, count: int) -> String:
	var shelf := String(Pack.SHELF_ORDER[clampi(section, 0, Pack.SHELF_ORDER.size() - 1)])
	return "%s %d" % [String(BAR_NAMES.get(shelf, Pack.shelf_short(shelf))), maxi(count, 0)]

## Die Zellen einer Karte in Ausgangslage, auf (0,0) geschoben; ohne Form eine.
static func shape_of(pack: Pack) -> Array[Vector2i]:
	if pack != null and pack.stamp != null and pack.stamp.size() > 0:
		return pack.stamp.offsets(0)
	return [Vector2i.ZERO] as Array[Vector2i]

## Der Umriß einer Form (Breite, Höhe) in Zellen.
static func shape_box(shape: Array[Vector2i]) -> Vector2i:
	var box := Vector2i.ONE
	for at in shape:
		box = Vector2i(maxi(box.x, at.x + 1), maxi(box.y, at.y + 1))
	return box

## Der EINE Wert im Klartext (Augen je Zelle, sonst die benannte Wirkung, sonst der Name).
static func lip_text(pack: Pack) -> String:
	if pack == null:
		return ""
	if pack.stamp != null and pack.stamp.size() > 0 and pack.stamp.uniform():
		var cell := pack.stamp.cell_at(0)
		if StampNet.kind_of(cell) == StampNet.KIND_VALUE:
			return "+%d" % int(cell.get("value", 0))
		return pack.stamp.value_word()
	if pack.stamp != null:
		var eyes := pack.stamp.eye_total()
		if eyes > 0:
			return "+%d" % eyes
		for entry: Dictionary in pack.stamp.cells:
			var word := BossStamp.cell_name(entry["cell"])
			if word != "":
				return word
	return pack.display_name

# --- Die ORDNUNG (rein) ---------------------------------------------------------------------

## Die Plätze: uid → Index (Sorte, dann Liste), höchstens ROWS × COLS.
static func order_of(packs: Array) -> Dictionary:
	var out := {}
	var index := 0
	for section in Pack.SHELF_ORDER.size():
		for item: Variant in packs:
			var pack := item as Pack
			if pack == null or Pack.shelf_rank(pack) != section:
				continue
			if index < ROWS * COLS:
				out[pack.pack_uid] = index
			index += 1
	return out

# --- Lage in Display-Pixeln (rein) ----------------------------------------------------------

## Display-px je Welt-Einheit bei dieser Brettzelle.
static func px_per_world(cell: float) -> float:
	return cell / (DieBuilder.HALF_EXTENT * 2.0 * DiceTrayView.DIE_SCALE)

## Das ganze Lager für eine Zelle cell (Display-px).
static func size_for(cell: float) -> Vector2:
	return Vector2(WIDTH, DEPTH) * px_per_world(cell)

## Der Platz (row, col) im Lager-Rechteck store.
static func slot_rect_in(store: Rect2, cell: float, row: int, col: int) -> Rect2:
	var s := px_per_world(cell)
	return Rect2(store.position + Vector2(MARGIN_X + float(col) * COL_PITCH,
		MARGIN_BACK + float(row) * ROW_PITCH) * s, Vector2(COL_PITCH, ROW_PITCH) * s)

static func window_rect_in(store: Rect2, cell: float, row: int, col: int) -> Rect2:
	var s := px_per_world(cell)
	var slot := slot_rect_in(store, cell, row, col)
	var center := Vector2(slot.get_center().x, slot.position.y + WINDOW_AT * s)
	return Rect2(center - WINDOW * s * 0.5, WINDOW * s)

## Das Maul des Schlitzes (dort steckt der Riegel).
static func maw_rect_in(store: Rect2, cell: float, row: int, col: int) -> Rect2:
	var s := px_per_world(cell)
	var slot := slot_rect_in(store, cell, row, col)
	var center := Vector2(slot.get_center().x, slot.position.y + MAW_AT * s)
	return Rect2(center - MAW * s * 0.5, MAW * s)

# --- Zustand ---------------------------------------------------------------------------------

## Die Zelle in Display-Pixeln (= die Brettzelle der Prägebank).
var cell := 72.0
var locked := false
## Wartende Lieferungen am vollen Lager (nur Anzeige).
var waiting := 0
var _packs: Array = []
var _order: Dictionary = {}
var _by_index: Dictionary = {}
## Plätze ohne Körper (Leser, Heimflug, Lieferung): Fenster gedimmt, nicht greifbar.
var _absent := {}
var _hover := 0
var _press_live := false
var _press_at := Vector2.ZERO
var _catch: Button

func _init() -> void:
	name = "StampStore"
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _ready() -> void:
	_catch = Button.new()
	_catch.name = "StoreCatch"
	_catch.set_meta(&"sfx_silent", true)
	_catch.focus_mode = Control.FOCUS_NONE
	_catch.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for state in ["normal", "hover", "pressed", "disabled", "focus"]:
		_catch.add_theme_stylebox_override(state, StyleBoxEmpty.new())
	_catch.gui_input.connect(_on_input)
	add_child(_catch)

## Neue Liste (Laufordnung): die Plätze werden neu verteilt.
func set_packs(packs: Array) -> void:
	_packs = packs.duplicate()
	_order = order_of(_packs)
	_by_index.clear()
	for uid: int in _order:
		_by_index[int(_order[uid])] = uid

func set_absent(uids: Array) -> void:
	_absent.clear()
	for uid: Variant in uids:
		_absent[int(uid)] = true

func absent(uid: int) -> bool:
	return _absent.has(uid)

func set_hover(uid: int) -> void:
	_hover = uid

func hover() -> int:
	return _hover

func count() -> int:
	return _order.size()

## Wie viele Stempel einer Sorte im Lager liegen.
func section_count(section: int) -> int:
	var n := 0
	for item: Variant in _packs:
		var pack := item as Pack
		if pack != null and Pack.shelf_rank(pack) == section:
			n += 1
	return n

## Der Platz eines Stempels: {row, col}; {} = keiner.
func slot_of(uid: int) -> Dictionary:
	if not _order.has(uid):
		return {}
	var index := int(_order[uid])
	return {"row": index / COLS, "col": index % COLS}

func uid_in(row: int, col: int) -> int:
	return int(_by_index.get(row * COLS + col, 0))

func _pack_of(uid: int) -> Pack:
	for item: Variant in _packs:
		var pack := item as Pack
		if pack != null and pack.pack_uid == uid:
			return pack
	return null

## Was Platz (row, col) zeigt: {uid, tint, cells, word, charges, charges_max, away, hover};
## leer: uid 0.
func slot_state(row: int, col: int) -> Dictionary:
	var uid := uid_in(row, col)
	var pack := _pack_of(uid) if uid != 0 else null
	if pack == null:
		return {"uid": 0, "tint": EMPTY_TINT, "cells": [] as Array[Vector2i], "word": "", "charges": 0,
			"charges_max": 0, "away": false, "hover": false, "rune": ""}
	var rune := StampStick.rune_of(pack)
	return {"uid": uid, "tint": StampStick.tint_of(pack), "cells": StampStick.cells_of(pack),
		"word": StampStick.word_of(pack), "rune": rune.glyph if rune != null else "",
		"rune_tint": rune.tint if rune != null else Color.WHITE,
		"charges": pack.charges, "charges_max": pack.charges_max, "away": _absent.has(uid),
		"hover": uid == _hover and not _absent.has(uid)}

# --- Rechtecke (Display-Pixel) ---------------------------------------------------------------

func store_rect() -> Rect2:
	return get_global_rect()

func slot_rect(row: int, col: int) -> Rect2:
	return slot_rect_in(store_rect(), cell, row, col)

func window_rect(row: int, col: int) -> Rect2:
	return window_rect_in(store_rect(), cell, row, col)

## Das Maul samt Überstand (dort liegt der gelagerte Riegel im Bild).
func stub_rect(row: int, col: int) -> Rect2:
	return maw_rect_in(store_rect(), cell, row, col)

## Der Platz unter dem Pixel: {row, col}; {} = keiner.
func slot_at(pixel: Vector2) -> Dictionary:
	if not visible or not store_rect().has_point(pixel):
		return {}
	for row in ROWS:
		for col in COLS:
			if slot_rect(row, col).has_point(pixel):
				return {"row": row, "col": col}
	return {}

## Der Stempel unter dem Pixel (0 = keiner): nur was im Lager steckt.
func uid_at(pixel: Vector2) -> int:
	var at := slot_at(pixel)
	if at.is_empty():
		return 0
	var uid := uid_in(int(at["row"]), int(at["col"]))
	return 0 if _absent.has(uid) else uid

## {uid, index} unter dem Pixel ({} = nichts); index 0 = der Stempel.
func hit_at(pixel: Vector2) -> Dictionary:
	var uid := uid_at(pixel)
	return {} if uid == 0 else {"uid": uid, "index": 0}

## Die Mitte des Platzes eines Stempels (das Fenster); (-1,-1) = keiner.
func pack_seat_px(uid: int) -> Vector2:
	var at := slot_of(uid)
	if at.is_empty():
		return Vector2(-1, -1)
	return window_rect(int(at["row"]), int(at["col"])).get_center()

## Wohin ein Liefer-Licht fliegt: auf das Maul des Platzes, ohne Platz in die Mitte.
func pack_anchor_px(uid: int) -> Vector2:
	var at := slot_of(uid)
	if at.is_empty():
		return store_rect().get_center()
	return stub_rect(int(at["row"]), int(at["col"])).get_center()

## Der Platz, auf dem ein NOCH NICHT gelagerter Stempel landen wird (Liste mit ihm an index).
func arrival_anchor_px(pack: Pack, index: int) -> Vector2:
	if pack == null:
		return store_rect().get_center()
	var probe := pack.duplicate() as Pack
	probe.pack_uid = -1
	var list := _packs.duplicate()
	list.insert(clampi(index, 0, list.size()), probe)
	var order := order_of(list)
	if not order.has(-1):
		return store_rect().get_center()
	var i := int(order[-1])
	return stub_rect(i / COLS, i % COLS).get_center()

# --- Der Tipp --------------------------------------------------------------------------------

func dragging() -> bool:
	return false

func _on_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click == null or click.button_index != MOUSE_BUTTON_LEFT:
		return
	if click.pressed:
		_press_at = click.global_position
		_press_live = true
		return
	if not _press_live:
		return
	_press_live = false
	if locked or click.global_position.distance_to(_press_at) > DRAG_THRESHOLD:
		return
	var uid := uid_at(_press_at)
	if uid != 0:
		stamp_pressed.emit(uid)

## Für Tests und den Weiterleiter: ein Druck-Loslassen ohne Ereignis-Schleife.
func press(pixel: Vector2) -> void:
	var down := InputEventMouseButton.new()
	down.button_index = MOUSE_BUTTON_LEFT
	down.pressed = true
	down.global_position = pixel
	_on_input(down)

func release(pixel: Vector2) -> void:
	var up := InputEventMouseButton.new()
	up.button_index = MOUSE_BUTTON_LEFT
	up.pressed = false
	up.global_position = pixel
	_on_input(up)

## Die Auskunft einer Stempel-Zelle ("" = keine).
static func cell_hint_of(pack: Pack, index: int) -> String:
	if pack == null or index < 0:
		return ""
	var face := StampShapeView.face_of(pack)
	var soul := StampShapeView.soul_id(face)
	if soul != "":
		return Essence.hint(soul)
	return StampShapeView.cell_hint(StampShapeView.entry(face, index))
