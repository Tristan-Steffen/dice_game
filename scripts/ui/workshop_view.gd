class_name WorkshopView
extends Panel
## Die WERKSTATT: rechts am Pool die PRÄGEBANK (PressBenchView, ein eigenes Fenster) samt
## Brett, Lesern und Streifen, darunter das STEMPELLAGER (StampStoreView). Dieses Fenster trägt das
## Lager und meldet die Kette (drum_layout); welche Karte in der Hand liegt, führt die Bank.

## Das Fenster hat sich neu gelegt: die Körper ziehen nach.
signal layout_changed
## Eine Karte hat die Bank verlassen und geht heim ins Lager. Gebucht ist da längst.
signal pack_unslotted(slot_index: int, uid: int)

const TEXT_COLOR := Color(1.35, 1.35, 1.3)
const MUTED_COLOR := Color(0.75, 0.78, 0.9)
const GOLD := Color("#ffd319")
## So viele u ist eine Würfelfläche breit.
const U_PER_FACE := 11.0
## Fuge zwischen Streifen und Lager, in u.
const DRUM_SHELF_GAP := 4.0
## Fuge zwischen Info-Schirm und Lager darunter, in u.
## Die Matrix unter den Lesern: Luft darüber, Höhe (eine Zeile trägt noch lesbare Schrift), Überstand
## links für die Ziffern und rechts für die Summen, beides in den Fugen des Bretts.
const MATRIX_AIR_UNITS := 4.5
const MATRIX_UNITS := 65.0
const MATRIX_LEFT_UNITS := 8.4
const MATRIX_RIGHT_UNITS := 8.4
## ENDZIFFER ist ein Schalter neben der Matrix, schmaler als eine Handlung.
const DIGITS_SHARE := 0.62
const MERGE_KEY_SHARE := 1.25
const MERGE_GAP_UNITS := 2.0
const INFO_GAP := PressBenchView.COLUMN_GAP_UNITS
## Rückfall-Zelle des Lagers ohne gemeldete Würfelkante, in u.
const CELL_FALLBACK_UNITS := 14.4

var run: GameRun:
	set(value):
		if run == value:
			return
		if run != null and run.packs_changed.is_connected(refresh):
			run.packs_changed.disconnect(refresh)
		_pending_arrivals.clear()  # Lieferungen des alten Laufs verfallen
		run = value
		if run != null:
			run.packs_changed.connect(refresh)
		refresh()

## Die PRÄGEBANK (gemeldet von TableScreen): sie führt Hand und Ablage.
var bench: PressBenchView:
	set(value):
		if bench == value:
			return
		if bench != null and bench.plan_changed.is_connected(_on_plan_changed):
			bench.plan_changed.disconnect(_on_plan_changed)
			bench.card_returned.disconnect(_on_card_returned)
			bench.merger().changed.disconnect(refresh)
		bench = value
		if bench != null:
			bench.plan_changed.connect(_on_plan_changed)
			bench.card_returned.connect(_on_card_returned)
			bench.merger().changed.connect(refresh)
		_on_plan_changed()

var _store: StampStoreView
## Die KETTE in Display-Pixeln (drum_layout), gemeldet von scene_root (leer = ungemeldet).
var drum_frame: Dictionary = {}:
	set(value):
		if drum_frame == value:
			return
		drum_frame = value
		refresh()
## Paket-uids, deren Liefer-Licht noch fährt.
var _pending_arrivals: Dictionary = {}
## Stempel auf dem Heimflug (gemeldet von scene_root).
var _homing: Array[int] = []
var _hover_pack_uid := 0

## Gesperrt, sobald die Etappe läuft.
var editing_locked: bool = false:
	set(value):
		if editing_locked == value:
			return
		editing_locked = value
		if value and bench != null:
			bench.merger().clear()  # die Etappe beginnt: was noch steckt, geht heim
		refresh()
## Die Maßeinheit u (0 = Fensterbreite/100).
var unit_px := 0.0:
	set(value):
		if is_equal_approx(unit_px, value):
			return
		unit_px = value
		refresh()
## Die FLÄCHE eines echten Würfels in Display-Pixeln (0 = noch nicht gemeldet).
var die_face_px := 0.0:
	set(value):
		if is_equal_approx(die_face_px, value):
			return
		die_face_px = value
		refresh()

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = false
	add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	_store = StampStoreView.new()
	_store.stamp_pressed.connect(_on_stamp_pressed)
	add_child(_store)  # direktes Kind: das Lager liegt neben dem Inhalt
	refresh()

## Wie hoch ein umbrochener Block WIRKLICH steht (bricht notfalls im Wort, zählt den
## Zeilenabstand mit).
static func text_block_lines(font: Font, text: String, width: float, px: int) -> int:
	if font == null or px <= 0 or text == "":
		return 0
	var line := maxf(font.get_height(px), 1.0)
	var block := font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_CENTER,
		width, px, -1, TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND
			| TextServer.BREAK_ADAPTIVE)
	return maxi(int(round(block.y / line)), 1)

func refresh() -> void:
	if not is_inside_tree() or _store == null:
		return
	var rect := store_rect()
	_store.position = rect.position
	_store.size = rect.size
	_store.cell = store_cell_px()
	_store.locked = store_locked()
	_store.set_packs(run.owned_packs if run != null else [])
	if bench != null and is_instance_valid(bench):
		bench.merger().prune()
		bench.merger().locked = store_locked()
	_store.set_absent(absent_uids())
	layout_changed.emit()

# --- Die KETTE ---------------------------------------------------------------------

## Die ganze Kette in Display-px: die BANK samt Streifen aus PressBenchView.layout, darunter
## das STEMPELLAGER (Zelle = die_edge, die Brettzelle; ist pit_floor gesetzt, endet sein Fenster
## mindestens dort). bounds ist das Fenster: Streifen und Lager. rise = so weit steht die Fassung
## des Vorrats über seinem Loch. right_edge: bis dorthin darf die rechte Spalte (Tasten,
## Info-Schirm) reichen; 0 = der Info-Schirm bleibt im Streifen.
static func drum_layout(pool: Rect2, die_edge: float, u: float, pit_floor := 0.0,
		rise := 0.0, right_edge := 0.0) -> Dictionary:
	var bank := PressBenchView.layout(pool, u, 0.0, die_edge, rise, right_edge)
	var strip: Rect2 = bank["strip"]
	var cell := die_edge if die_edge > 0.0 else u * CELL_FALLBACK_UNITS
	var size := StampStoreView.size_for(cell)
	var store_y := strip.end.y + u * DRUM_SHELF_GAP
	if pit_floor > 0.0:
		store_y = maxf(pit_floor - size.y, store_y)
	var store := Rect2(Vector2(pool.position.x, store_y), size)
	var bounds := strip.merge(store)
	# Der Grundriß im Spiel (Plan docs/plan_werkstatt_ordnung.md): links Vorrat und Lager, in der
	# Mitte Brett, Leser und Matrix, rechts die Tasten. Lager, Matrix und FERTIG enden bündig.
	var info: Rect2 = bank["info"]
	if info.position.y < strip.position.y:
		var board: Rect2 = bank["board"]
		var press: Rect2 = bank["press"]
		var gap := u * INFO_GAP
		var lips: Rect2 = (bank["lips"] as Array)[0]
		var matrix_y := lips.end.y + u * MATRIX_AIR_UNITS
		var store_top := pool.end.y + u * PressBenchView.MATRIX_GAP_UNITS
		var floor_y := maxf(maxf(pit_floor, matrix_y + u * MATRIX_UNITS), store_top + size.y)
		store = Rect2(Vector2(pool.position.x, floor_y - size.y), size)
		var matrix_x := board.position.x - u * MATRIX_LEFT_UNITS
		var matrix := Rect2(matrix_x, matrix_y, board.end.x + u * MATRIX_RIGHT_UNITS - matrix_x, floor_y - matrix_y)
		bank["matrix"] = matrix
		bank["matrix_left"] = board.position.x - matrix_x
		var unload := Rect2(bank["digits"])
		var digits := Rect2(press.position.x, matrix_y, press.size.x * DIGITS_SHARE, unload.size.y)
		var done := Rect2(bank["done"])
		done.position = Vector2(press.position.x, floor_y - done.size.y)
		bank["discharge"] = unload
		bank["digits"] = digits
		bank["done"] = done
		bank["keys"] = press.merge(unload)
		# Der Verschmelzer steht mittig im freien Deck zwischen ENDZIFFER und FERTIG.
		var slots_h := StampMergerView.DEPTH * StampStoreView.px_per_world(cell)
		var key_h := unload.size.y * MERGE_KEY_SHARE
		var key_gap := u * MERGE_GAP_UNITS
		var merger_y := (digits.end.y + done.position.y - slots_h - key_gap - key_h) * 0.5
		bank["merger"] = Rect2(press.position.x, merger_y, press.size.x, slots_h)
		bank["merger_cell"] = cell
		bank["merge"] = Rect2(press.position.x, merger_y + slots_h + key_gap, press.size.x, key_h)
		var info_y := unload.end.y + gap
		bank["info"] = Rect2(press.position.x, info_y, press.size.x, maxf(matrix_y - gap - info_y, 1.0))
		strip = matrix
		bank["strip"] = strip
		bounds = store.merge(matrix)
		bank["area"] = (bank["bench"] as Rect2).merge(matrix).merge(done)
	else:
		bounds = bounds.merge(info)
	return {"stamp": bank["press"], "store": store, "store_window": store,
		"store_cell": cell, "bank": bank, "equation": bank["area"], "bounds": bounds}

## Die Kette in FENSTER-Koordinaten (gegen die Ecke von bounds versetzt).
func drum() -> Dictionary:
	var frame := drum_frame
	if frame.is_empty():
		frame = drum_layout(Rect2(Vector2.ZERO, Vector2(unit() * 100.0, unit() * 85.0)), 0.0, unit())
	var origin: Vector2 = (frame["bounds"] as Rect2).position
	var local := {}
	for key: String in frame:
		var value: Variant = frame[key]
		if value is Rect2:
			local[key] = Rect2((value as Rect2).position - origin, (value as Rect2).size)
		else:
			local[key] = value
	return local

func _global(rect: Rect2) -> Rect2:
	return Rect2(get_global_rect().position + rect.position, rect.size)

## Was Klick und Zeiger trägt (Display-Pixel): das Lager und die Bank.
func hit_rects() -> Array[Rect2]:
	var rects: Array[Rect2] = [store_rect_global()]
	if bench != null and is_instance_valid(bench):
		rects.append_array(bench.hit_rects())
	return rects

## Alles, was zur Werkstatt gehört, in Display-Pixeln.
func bench_rect() -> Rect2:
	var rect := get_global_rect().merge(store_rect_global())
	if bench != null and is_instance_valid(bench) and bench.size.x > 0.0:
		rect = rect.merge(bench.get_global_rect())
	return rect

static func unit_for(die_face: float) -> float:
	return maxf(die_face / U_PER_FACE, 0.5)

func unit() -> float:
	if unit_px > 0.0:
		return unit_px
	return maxf(size.x, 200.0) / 100.0

# --- Die STEMPEL der Bank (Hand und Ablage wohnen in der Bank) -------------------------

## Was nicht im Lager liegt: in der Hand, angedockt, im Verschmelzer oder auf dem Heimflug.
func slice_uids() -> Array[int]:
	var uids: Array[int] = []
	if bench != null and is_instance_valid(bench):
		uids = bench.reserved_uids()
		uids.append_array(bench.merger().laid())
	for uid in _homing:
		if not uids.has(uid):
			uids.append(uid)
	return uids

## Plätze ohne Körper: Bank, Heimflug, Lieferung.
func absent_uids() -> Array[int]:
	var uids := slice_uids()
	for uid: int in _pending_arrivals:
		if not uids.has(uid):
			uids.append(uid)
	return uids

## Stempel auf dem Heimflug (gemeldet von scene_root): ihr Platz bleibt bis zur Landung frei.
func set_homing(uids: Array[int]) -> void:
	if uids == _homing:
		return
	_homing = uids.duplicate()
	refresh()

## Prägt die Bank gerade?
func burning() -> bool:
	return bench != null and is_instance_valid(bench) and bench.ceremony_running()

## Das Lager ist zu: unterschrieben oder die Zeremonie läuft.
func store_locked() -> bool:
	return editing_locked or burning()

## Nimmt GENAU diese Karte in die HAND der Bank (false = gesperrt, unbekannt, unterwegs).
func slot_pack(uid: int) -> bool:
	if run == null or store_locked() or bench == null or _pending_arrivals.has(uid):
		return false
	if run.pack_by_uid(uid) == null or _homing.has(uid) or bench.merger().laid().has(uid):
		return false
	return bench.pick_up(uid)

func _on_plan_changed() -> void:
	refresh()

func _on_card_returned(uid: int) -> void:
	refresh()
	pack_unslotted.emit(0, uid)

func _on_stamp_pressed(uid: int) -> void:
	slot_pack(uid)

# --- Das STEMPELLAGER ----------------------------------------------------------------

func store() -> StampStoreView:
	return _store

## Der Platz des Lagers in Fenster-Koordinaten.
func store_rect() -> Rect2:
	return drum().get("store", Rect2())

## Derselbe Platz in Display-Pixeln (Kamera, Klickzone, Deck).
func store_rect_global() -> Rect2:
	return _global(store_rect())

## Die Zelle des Lagers in Display-Pixeln (= die Brettzelle).
func store_cell_px() -> float:
	return float(drum().get("store_cell", unit() * CELL_FALLBACK_UNITS))

## Der Stempel unter dem Display-Pixel (0 = keiner).
func store_hover_uid_at(pixel: Vector2) -> int:
	if _store == null or store_locked():
		return 0
	return _store.uid_at(pixel)

## Wie viele freie Lieferungen am vollen Lager warten (Anzeige).
func store_waiting() -> int:
	return run.store_waiting_count() if run != null else 0

## Wie viele Stempel einer Sorte im Lager liegen (samt reservierter Plätze).
func store_count(section: int) -> int:
	return _store.section_count(section) if _store != null else 0

## Ein Paket ist unterwegs: sein Platz steht, sein Körper erscheint erst mit der Landung
## (scene_root ruft das VOR dem Kometen).
func expect_pack_delivery(uid: int) -> void:
	_pending_arrivals[uid] = true
	refresh()

## Die Lieferung ist da (true = sie war wirklich unterwegs).
func deliver_pack(uid: int) -> bool:
	if not _pending_arrivals.has(uid):
		return false
	_pending_arrivals.erase(uid)
	refresh()
	return true

## Der PLATZ eines Stempels (Zelle 0, Display-Pixel) - auch hinausgerollt.
func pack_seat_px(uid: int) -> Vector2:
	return _store.pack_seat_px(uid) if _store != null else Vector2(-1, -1)

## Wohin das Liefer-Licht eines Stempels fliegt: auf seinen Platz, hinausgerollt an die Haube.
func pack_anchor_px(uid: int) -> Vector2:
	return _store.pack_anchor_px(uid) if _store != null else store_rect_global().get_center()

## Der Platz, auf dem die NÄCHSTE Lieferung DIESES Pakets landet (extra staffelt eine Salve).
func arrival_anchor_px(pack: Pack, extra: int = 0) -> Vector2:
	if run == null or pack == null or _store == null:
		return store_rect_global().get_center()
	var spot := run.next_pack_spot(pack, extra)
	var index := 0
	var seen := 0
	for owned in run.owned_packs:
		if Pack.shelf_rank(owned) < spot.x or (Pack.shelf_rank(owned) == spot.x and seen < spot.y):
			if Pack.shelf_rank(owned) == spot.x:
				seen += 1
			index += 1
	return _store.arrival_anchor_px(pack, index)

# --- Auskunft --------------------------------------------------------------------

## Der Zeiger je Bild: die überfahrene Karte (Lager oder ein Stempel der Bank, uid).
func sync_hover_at(pixel: Vector2, pack_uid := -1) -> void:
	_hover_pack_uid = pack_uid if pack_uid >= 0 else store_hover_uid_at(pixel)
