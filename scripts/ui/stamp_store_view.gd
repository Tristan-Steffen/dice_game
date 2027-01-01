class_name StampStoreView
extends Control
## EIN LAGER der Werkstatt (Plan docs/plan_werkstatt_kreuz.md): eine versenkte Grube für EINE Sorte, außen an ihrem
## Platz im Block. Zwei Reihen auf einem BAND, das Beste links; der Spieler zieht es wie das Lexikon. Zahlen und Material
## tragen darüber die Tasten der AUSWAHL (Endziffer, Material). Gemalt wird NICHTS: das Fenster rechnet, meldet Rechtecke
## in Display-Pixeln und trägt den Griff; die Körper gehören scene_root (StampStoreBody, StampStick).

## Ein gelagerter Stempel wurde angetippt (er soll an seinen Platz im Block).
signal stamp_pressed(uid: int)

const GOLD := Color("#ffd319")
## Das ESSENZ-Paket und die Essenzen im Lager: Essenz-Violett.
const SOUL_PACK_TINT := Color("#a66bff")
## Sorten-Farben - Schlüssel sind Pack.SHELF_ORDER (data importiert nie ui).
const COLORS := {
	Engraving.CATEGORY_NUMBER: Color("#50fa7b"),
	Engraving.CATEGORY_MATERIAL: Color("#ff79c6"),
	Pack.SHELF_ESSENCE: SOUL_PACK_TINT,
	Pack.SHELF_SPECIAL: Color("#ff8a3d"),
}
const TITLES := {
	Engraving.CATEGORY_NUMBER: "ZAHLEN",
	Engraving.CATEGORY_MATERIAL: "MATERIAL",
	Pack.SHELF_ESSENCE: "ESSENZEN",
	Pack.SHELF_SPECIAL: "SONDER",
}
## Der kühle Leerton eines unbelegten Platzes.
const EMPTY_TINT := Color(0.34, 0.38, 0.58)

const ROWS := 2
## So viele Spalten zeigt ein Lager zugleich.
const COLS := 7
## Maße in Welt (1 Brettzelle = 1,92 Welt = cell Display-px), vom Rand der Grube. Der vordere Streifen trägt die Leiste.
const ROW_PITCH := 2.6
## Innen (zum Block) verdeckt die nahe Wand einen Streifen des Bands.
const MARGIN_IN := 0.72
const MARGIN_BACK := 0.14
const MARGIN_BACK_PLAIN := 0.6
const FILTER_HIGH := 0.85
## Die Höhe einer Grube ohne und mit Auswahl; zusammen füllen sie die Höhe unter dem Gehäuse.
const DEPTH := 6.36
const DEPTH_HEADED := 6.51
## Ein Platz von hinten: das Maul (Mitte MAW_AT ab der Reihen-Hinterkante), davor das Fenster.
const MAW_AT := 0.5
const MAW := Vector2(1.84, 0.42)
const WINDOW_AT := 1.5
const WINDOW := Vector2(2.5, 1.3)
## Davor die Leiste der Seltenheit: die Lampe des Riegels steckt im Schlitz.
const RARITY_AT := 2.31
const RARITY_BAR := Vector2(2.5, 0.22)
## Die Leiste des Bands vor den Reihen: wo man steht.
const BAND_BAR := 0.16
## Ab so vielen Display-px Weg ist aus dem Druck ein Zug.
const DRAG_THRESHOLD := 8.0
## Nach dem Loslassen rollt das Band so viele Sekunden seines Schwungs weiter und rastet auf einer Spalte ein.
const COAST := 0.22
const GLIDE_RATE := 11.0
const SPEED_RATE := 18.0
## Die Auswahl: alles, dann je Endziffer bzw. Material.
const FILTER_ALL := ""
const FILTER_ALL_TEXT := "ALLE"
const DIGITS: Array[String] = ["1", "2", "3", "4", "5", "6", "7", "8", "9", "0"]

## Die Farbe einer Sorte.
static func tint_of(shelf: String) -> Color:
	return COLORS.get(shelf, GOLD)

static func pack_tint(pack: Pack) -> Color:
	if pack == null:
		return GOLD
	return tint_of(Pack.shelf_of(pack))

## Die Farbe eines PAKETS (CardPack-Sorte): die Sortenfarbe seiner Karten.
static func card_pack_tint(card_pack_sort: String) -> Color:
	if card_pack_sort == CardPack.SORT_SOUL:
		return SOUL_PACK_TINT
	if not CardPack.SORT_TYPES.has(card_pack_sort):
		return COLORS[Pack.SHELF_SPECIAL]
	var pack_type := String(CardPack.SORT_TYPES[card_pack_sort])
	return COLORS.get(Pack.shelf_for_pack_type(pack_type), GOLD)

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

## Das Wort im Fenster eines Platzes oder Lesers; eine Essenz mit mehreren Ladungen nennt sie davor („2 Ar“).
static func window_word(pack: Pack) -> String:
	var word := StampStick.word_of(pack)
	return "%d %s" % [pack.charges, word] if pack != null and pack.targets_die() and pack.charges > 1 else word

# --- Die ORDNUNG (rein) ---------------------------------------------------------------------

## Liegt das Lager dieser Sorte links vom Block?
static func outer_left(section: String) -> bool:
	return section == Engraving.CATEGORY_NUMBER or section == Pack.SHELF_ESSENCE

## Die Tasten der Auswahl einer Sorte ([] = sie hat keine).
static func filters_of(section: String) -> Array[String]:
	var out: Array[String] = []
	if section == Engraving.CATEGORY_NUMBER:
		out.append(FILTER_ALL)
		out.append_array(DIGITS)
	elif section == Engraving.CATEGORY_MATERIAL:
		out.append(FILTER_ALL)
		for id: String in DieMaterial.LOOKS:
			out.append(id)
	return out

## Unter welcher Taste ein Stempel liegt: sein Material oder die Endziffer seines Werts.
static func filter_of(pack: Pack) -> String:
	match Pack.shelf_of(pack):
		Engraving.CATEGORY_MATERIAL:
			return pack.material_id()
		Engraving.CATEGORY_NUMBER:
			return lip_text(pack).right(1)
	return FILTER_ALL

## Der Platz jedes Stempels: uid → {row, col}. Die Liste ist schon geordnet; gefüllt wird Spalte um Spalte von links.
static func seats_of(packs: Array) -> Dictionary:
	var out := {}
	for i in packs.size():
		out[(packs[i] as Pack).pack_uid] = {"row": i % ROWS, "col": i / ROWS}
	return out

# --- Lage in Display-Pixeln (rein) ----------------------------------------------------------

## Display-px je Welt-Einheit bei dieser Brettzelle.
static func px_per_world(cell: float) -> float:
	return cell / (DieBuilder.HALF_EXTENT * 2.0 * DiceTrayView.DIE_SCALE)

static func has_filters(section: String) -> bool:
	return section == Engraving.CATEGORY_NUMBER or section == Engraving.CATEGORY_MATERIAL

## So hoch ist die Grube einer Sorte (Display-px).
static func depth_for(cell: float, section: String) -> float:
	return (DEPTH_HEADED if has_filters(section) else DEPTH) * px_per_world(cell)

## Das Feld aller gezeigten Plätze in der Grube store.
static func field_in(store: Rect2, cell: float, section: String) -> Rect2:
	var s := px_per_world(cell)
	var top := MARGIN_BACK + FILTER_HIGH if has_filters(section) else MARGIN_BACK_PLAIN
	return Rect2(store.position + Vector2(0.0 if outer_left(section) else MARGIN_IN, top) * s, Vector2(store.size.x - MARGIN_IN * s, ROW_PITCH * ROWS * s))

## Der Platz (row, col) in der Grube store; das Band steht offset Spalten weit links.
static func slot_rect_in(store: Rect2, cell: float, section: String, row: int, col: int, offset := 0.0) -> Rect2:
	var field := field_in(store, cell, section)
	var size := Vector2(field.size.x / float(COLS), field.size.y / float(ROWS))
	return Rect2(field.position + Vector2(float(col) - offset, float(row)) * size, size)

## Maul, Fenster und Leiste der Seltenheit in EINEM Platz.
static func maw_in(slot: Rect2, cell: float) -> Rect2:
	return _in_slot(slot, cell, MAW_AT, MAW)

static func window_in(slot: Rect2, cell: float) -> Rect2:
	return _in_slot(slot, cell, WINDOW_AT, WINDOW)

static func rarity_in(slot: Rect2, cell: float) -> Rect2:
	return _in_slot(slot, cell, RARITY_AT, RARITY_BAR)

static func _in_slot(slot: Rect2, cell: float, at: float, size: Vector2) -> Rect2:
	var s := px_per_world(cell)
	return Rect2(Vector2(slot.get_center().x, slot.position.y + at * s) - size * s * 0.5, size * s)

## Taste i der Auswahl.
static func filter_rect_in(store: Rect2, cell: float, section: String, i: int) -> Rect2:
	var s := px_per_world(cell)
	var field := field_in(store, cell, section)
	var wide := field.size.x / float(filters_of(section).size())
	return Rect2(field.position.x + wide * float(i), store.position.y + MARGIN_BACK * s, wide, FILTER_HIGH * s)

## Die Leiste des Bands, mittig im Streifen vor den Reihen.
static func bar_rect_in(store: Rect2, cell: float, section: String) -> Rect2:
	var s := px_per_world(cell)
	var field := field_in(store, cell, section)
	return Rect2(field.position.x, (field.end.y + store.end.y - BAND_BAR * s) * 0.5, field.size.x, BAND_BAR * s)

# --- Zustand ---------------------------------------------------------------------------------

## Die Zelle in Display-Pixeln (= die Brettzelle der Prägebank).
var cell := 72.0
var locked := false
## Die Sorte dieses Lagers; sie wechselt nie.
var shelf := Engraving.CATEGORY_NUMBER
## Die gewählte Taste (FILTER_ALL = alles).
var _filter := FILTER_ALL
## So viele Spalten ist das Band nach links gezogen; das Ziel, auf das es einrastet.
var _offset := 0.0
var _goal := 0.0
var _speed := 0.0
var _last := 0.0
## Alle Stempel der Sorte und die gezeigte Auswahl.
var _packs: Array = []
var _chosen: Array = []
var _by_uid := {}
var _seats := {}
var _shown := {}
var _counts: Array[int] = [0, 0, 0, 0, 0]
## Plätze ohne Körper (Leser, Heimflug, Lieferung): Fenster gedimmt, nicht greifbar.
var _absent := {}
## Eben verschmolzen: heller Rahmen, bis der Zeiger sie berührt.
var _fresh := {}
var _hover := 0
## Der gemeldete Stand, bis sich etwas ändert (je Bild gefragt, bis zu 16 Plätze).
var _state := {}
var _press_live := false
var _press_at := Vector2.ZERO
var _press_offset := 0.0
var _dragging := false

func _init(section := Engraving.CATEGORY_NUMBER) -> void:
	shelf = section
	name = "StampStore_%s" % section
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _ready() -> void:
	set_process(false)

## Neue Liste (Laufordnung, alle Sorten): die Plätze werden neu verteilt; gezählt wird nur, was hier steckt
## (set_absent zuvor).
func set_packs(packs: Array) -> void:
	_packs = packs.filter(func(pack: Pack) -> bool: return Pack.shelf_of(pack) == shelf)
	_counts.fill(0)
	for pack: Pack in _packs:
		if not _absent.has(pack.pack_uid):
			_counts[pack.rarity] += 1
	_lay_out()

func _lay_out() -> void:
	_chosen = _packs.filter(_passes)
	_seats = seats_of(_chosen)
	_by_uid.clear()
	_shown.clear()
	for pack: Pack in _chosen:
		_by_uid[pack.pack_uid] = pack
		_shown[Vector2i(_seats[pack.pack_uid]["row"], _seats[pack.pack_uid]["col"])] = pack.pack_uid
	_goal = clampf(_goal, 0.0, max_offset())
	_state = {}
	_set_offset(clampf(_offset, 0.0, max_offset()))

func _passes(pack: Pack) -> bool:
	return _filter == FILTER_ALL or filter_of(pack) == _filter

## Zeigt nur, was unter dieser Taste liegt, von vorn.
func set_filter(id: String) -> void:
	if id == _filter or not filters_of(shelf).has(id):
		return
	_filter = id
	_goal = 0.0
	_offset = 0.0
	_lay_out()

func filter() -> String:
	return _filter

# --- Das BAND -------------------------------------------------------------------------------

func offset() -> float:
	return _offset

## So weit läßt sich das Band ziehen.
func max_offset() -> float:
	return float(maxi(band_cols() - COLS, 0))

## Alle Spalten der Auswahl.
func band_cols() -> int:
	return ceili(_chosen.size() / float(ROWS))

func _set_offset(value: float) -> void:
	var before := _span()
	_offset = value
	if _span() != before:
		_state = {}

## Die gezeigten Spalten: (erste, Anzahl); unterwegs schaut eine mehr herein.
func _span() -> Vector2i:
	var first := floori(_offset)
	return Vector2i(first, COLS if is_equal_approx(_offset, float(first)) else COLS + 1)

## Rückt das Band um steps Spalten (false = dort ist nichts mehr).
func roll(steps: int) -> bool:
	var before := _goal
	_goal = clampf(roundf(_goal) + float(steps), 0.0, max_offset())
	set_process(true)
	return _goal != before

func moving() -> bool:
	return _dragging or _offset != _goal

func _process(delta: float) -> void:
	if _dragging:
		if delta > 0.0:
			_speed = lerpf(_speed, (_offset - _last) / delta, 1.0 - exp(-SPEED_RATE * delta))
		_last = _offset
		return
	var next := lerpf(_offset, _goal, 1.0 - exp(-GLIDE_RATE * delta))
	_set_offset(_goal if absf(next - _goal) < 0.004 else next)
	if _offset == _goal:
		set_process(false)

## Harter Weg: kein Griff, kein Schwung, das Band rastet ein.
func settle_hard() -> void:
	_press_live = false
	_dragging = false
	_goal = clampf(roundf(_goal), 0.0, max_offset())
	_set_offset(_goal)
	set_process(false)

func set_absent(uids: Array) -> void:
	_state = {}
	_absent.clear()
	for uid: Variant in uids:
		_absent[int(uid)] = true

func set_hover(uid: int) -> void:
	if uid == _hover:
		return
	if _by_uid.has(uid) or _by_uid.has(_hover):
		_state = {}
	_hover = uid
	_fresh.erase(uid)

func hover() -> int:
	return _hover

func mark_fresh(uids: Array) -> void:
	_state = {}
	_fresh.clear()
	for uid: Variant in uids:
		_fresh[int(uid)] = true

## Was hier steckt, je Seltenheit und zusammen.
func rarity_counts() -> Array[int]:
	return _counts.duplicate()

func count() -> int:
	var sum := 0
	for n in _counts:
		sum += n
	return sum

## Die EINE Auskunft für jeden Flug: {row, col, visible}; visible = false heißt, sein Platz liegt außerhalb des Fensters
## oder der Auswahl. {} = kein Stempel dieses Lagers.
func seat_of(uid: int) -> Dictionary:
	if _seats.has(uid):
		return _seen(_seats[uid])
	return {"row": 0, "col": 0, "visible": false} if _packs.any(func(pack: Pack) -> bool: return pack.pack_uid == uid) else {}

func _seen(seat: Dictionary) -> Dictionary:
	var col := int(seat["col"])
	return {"row": seat["row"], "col": col, "visible": col >= ceili(_offset) and col < floori(_offset) + COLS}

## Der Platz, den ein noch nicht gelagerter Stempel bekäme, wenn er an index dieser Sorte käme.
func arrival_seat(pack: Pack, index: int) -> Dictionary:
	if not _passes(pack):
		return {"row": 0, "col": 0, "visible": false}
	var spot := _packs.slice(0, clampi(index, 0, _packs.size())).filter(_passes).size()
	return _seen({"row": spot % ROWS, "col": spot / ROWS})

func uid_in(row: int, col: int) -> int:
	return int(_shown.get(Vector2i(row, col), 0))

## Was Platz (row, col) zeigt: {uid, tint, rarity (Farbe), cells, word, charges, charges_max, away, hover, kept, fresh};
## leer: uid 0.
func slot_state(row: int, col: int) -> Dictionary:
	var uid := uid_in(row, col)
	var pack: Pack = _by_uid.get(uid)
	if pack == null:
		return {"uid": 0, "tint": EMPTY_TINT, "cells": [] as Array[Vector2i], "level": 1, "word": "", "charges": 0,
			"charges_max": 0, "away": false, "hover": false}
	var away := _absent.has(uid)
	return {"uid": uid, "tint": StampStick.tint_of(pack), "rarity": StampStick.rarity_tint(pack), "cells": StampStick.cells_of(pack),
		"level": StampStick.level_of(pack), "word": window_word(pack), "essence": pack.essence_id,
		"form_tint": form_tint(pack),
		"charges": pack.charges, "charges_max": pack.charges_max, "away": away,
		"hover": uid == _hover and not away, "kept": pack.kept, "fresh": _fresh.has(uid)}

## Die Farbe der Mini-Form: ein Material zeigt sich selbst, alles andere seine Sorte.
static func form_tint(pack: Pack) -> Color:
	var id := pack.material_id()
	return DieMaterial.tint_for(id) if id != "" else StampStick.tint_of(pack)

## Alle gezeigten Plätze für StampStoreBody.seat: {slots (je mit row, col), view, cols (des Bands), filters ([{text, count,
## tint, on}])}; wo das Band steht, sagt offset(). Derselbe Stand ist dasselbe Dictionary: nur lesen.
func body_state() -> Dictionary:
	if not _state.is_empty():
		return _state
	var slots: Array = []
	var span := _span()
	for col in range(span.x, span.x + span.y):
		for row in ROWS:
			slots.append(slot_state(row, col).merged({"row": row, "col": col}))
	_state = {"slots": slots, "view": _filter, "cols": band_cols(), "filters": _filters_state()}
	return _state

func _filters_state() -> Array:
	var sums := {}
	for pack: Pack in _packs:
		if not _absent.has(pack.pack_uid):
			sums[filter_of(pack)] = int(sums.get(filter_of(pack), 0)) + 1
	var out: Array = []
	for id in filters_of(shelf):
		var text := id
		var tint := tint_of(shelf)
		if id == FILTER_ALL:
			text = FILTER_ALL_TEXT
		elif shelf == Engraving.CATEGORY_MATERIAL:
			text = DieMaterial.by_id(id).display_name.left(3).to_upper()
			tint = DieMaterial.tint_for(id)
		out.append({"text": text, "count": count() if id == FILTER_ALL else int(sums.get(id, 0)), "tint": tint, "on": id == _filter})
	return out

# --- Rechtecke (Display-Pixel) ---------------------------------------------------------------

func store_rect() -> Rect2:
	return get_global_rect()

func slot_rect(row: int, col: int) -> Rect2:
	return slot_rect_in(store_rect(), cell, shelf, row, col, _offset)

func window_rect(row: int, col: int) -> Rect2:
	return window_in(slot_rect(row, col), cell)

## Das Maul samt Überstand (dort liegt der gelagerte Riegel im Bild).
func stub_rect(row: int, col: int) -> Rect2:
	return maw_in(slot_rect(row, col), cell)

func filter_rect(i: int) -> Rect2:
	return filter_rect_in(store_rect(), cell, shelf, i)

## Die Taste der Auswahl unter dem Pixel (-1 = keine).
func filter_at(pixel: Vector2) -> int:
	for i in filters_of(shelf).size():
		if filter_rect(i).has_point(pixel):
			return i
	return -1

## Der Platz unter dem Pixel: {row, col}; {} = keiner.
func slot_at(pixel: Vector2) -> Dictionary:
	var field := field_in(store_rect(), cell, shelf)
	if not visible or not field.has_point(pixel):
		return {}
	var at := (pixel - field.position) / field.size * Vector2(COLS, ROWS)
	return {"row": mini(int(at.y), ROWS - 1), "col": floori(at.x + _offset)}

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

func bar_rect() -> Rect2:
	return bar_rect_in(store_rect(), cell, shelf)

## Wohin ein Liefer-Licht fliegt: auf das Maul des Platzes, ungesehen an die Leiste des Bands.
func pack_anchor_px(uid: int) -> Vector2:
	return _anchor(seat_of(uid))

func arrival_anchor_px(pack: Pack, index: int) -> Vector2:
	return _anchor(arrival_seat(pack, index) if pack != null else {})

func _anchor(seat: Dictionary) -> Vector2:
	if seat.is_empty():
		return store_rect().get_center()
	return stub_rect(seat["row"], seat["col"]).get_center() if seat["visible"] else bar_rect().get_center()

# --- Griff und Tipp (gerufen von scene_root) ----------------------------------------------------

func press(pixel: Vector2) -> void:
	_press_at = pixel
	_goal = clampf(roundf(_offset), 0.0, max_offset())  # ein Griff hält das Band an
	_press_live = true
	_dragging = false

func pressing() -> bool:
	return _press_live

## Der Zug: das Band folgt dem Zeiger.
func drag(pixel: Vector2) -> void:
	if not _press_live:
		return
	if not _dragging:
		if absf(pixel.x - _press_at.x) <= DRAG_THRESHOLD:
			return
		_dragging = true
		# Ab hier gegriffen, sonst ruckt es um die Schwelle.
		_press_at = pixel
		_press_offset = _offset
		_last = _offset
		_speed = 0.0
		set_process(true)
	_set_offset(clampf(_press_offset - (pixel.x - _press_at.x) / slot_rect(0, 0).size.x, 0.0, max_offset()))

## Loslassen: nach einem Zug rollt das Band aus, ein Tipp wählt eine Taste oder einen Stempel.
func release(pixel: Vector2) -> void:
	if not _press_live:
		return
	drag(pixel)
	_press_live = false
	if _dragging:
		_dragging = false
		_goal = clampf(roundf(_offset + _speed * COAST), 0.0, max_offset())
		set_process(true)
		return
	if pixel.distance_to(_press_at) > DRAG_THRESHOLD:
		return
	var key := filter_at(_press_at)
	if key >= 0:
		set_filter(filters_of(shelf)[key])
		return
	var uid := uid_at(_press_at)
	if uid != 0 and not locked:
		stamp_pressed.emit(uid)

## Die Auskunft einer Stempel-Zelle ("" = keine).
static func cell_hint_of(pack: Pack, index: int) -> String:
	if pack == null or index < 0:
		return ""
	var face := StampShapeView.face_of(pack)
	var soul := StampShapeView.soul_id(face)
	if soul != "":
		return Essence.hint(soul)
	return StampShapeView.cell_hint(StampShapeView.entry(face, index))
