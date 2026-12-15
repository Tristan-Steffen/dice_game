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
const OPERATOR_TINT := PressNetView.OPERATOR_TINT
## So viele u ist eine Würfelfläche breit.
const U_PER_FACE := 11.0
const SPENT_TEXT := "GEPRÄGT"
const BANNED_TEXT := "GESPERRT"
## Fuge zwischen Streifen und Lager, in u.
const DRUM_SHELF_GAP := 4.0
## Mindestfuge zwischen Lager und Stations-Bucht, in u.
const STATION_GAP := PressBenchView.COLUMN_GAP_UNITS
## Rückfall-Zelle des Lagers ohne gemeldete Würfelkante, in u.
const CELL_FALLBACK_UNITS := 14.4

var run: GameRun:
	set(value):
		if run == value:
			return
		if run != null and run.packs_changed.is_connected(refresh):
			run.packs_changed.disconnect(refresh)
			run.station_changed.disconnect(refresh)
		_pending_arrivals.clear()  # Lieferungen des alten Laufs verfallen
		if _station_view != null:
			_station_view.clear()
		run = value
		if run != null:
			run.packs_changed.connect(refresh)
			run.station_changed.connect(refresh)
		refresh()

## Die PRÄGEBANK (gemeldet von TableScreen): sie führt Hand und Ablage.
var bench: PressBenchView:
	set(value):
		if bench == value:
			return
		if bench != null and bench.plan_changed.is_connected(_on_plan_changed):
			bench.plan_changed.disconnect(_on_plan_changed)
			bench.card_returned.disconnect(_on_card_returned)
			bench.socket_pressed.disconnect(_on_socket_pressed)
		bench = value
		if bench != null:
			bench.plan_changed.connect(_on_plan_changed)
			bench.card_returned.connect(_on_card_returned)
			bench.socket_pressed.connect(_on_socket_pressed)
		_on_plan_changed()

var _store: StampStoreView
var _station_view: StationView
var _station_syncing := false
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

## Gesperrt, sobald die Runde unterschrieben ist.
var editing_locked: bool = false:
	set(value):
		if editing_locked == value:
			return
		editing_locked = value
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
	_station_view = StationView.new()
	_station_view.slots_changed.connect(_on_station_slots_changed)
	add_child(_station_view)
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

static func text_block_height(font: Font, text: String, width: float, px: int,
		spacing: int) -> float:
	var lines := text_block_lines(font, text, width, px)
	if lines <= 0:
		return 0.0
	return float(lines) * font.get_height(px) + float(lines - 1) * float(spacing)

func refresh() -> void:
	if not is_inside_tree() or _store == null:
		return
	var rect := store_rect()
	_store.position = rect.position
	_store.size = rect.size
	_store.cell = store_cell_px()
	_store.locked = store_locked()
	_store.set_packs(run.owned_packs if run != null else [])
	_sync_station_view()
	_store.set_absent(absent_uids())
	layout_changed.emit()

func _on_station_slots_changed() -> void:
	if not _station_syncing:
		refresh()

## Die Bucht der Station: Platz, Station und Sperre aus Kette und Lauf.
func _sync_station_view() -> void:
	if _station_view == null:
		return
	_station_syncing = true
	var bay := station_rect()
	_station_view.position = bay.position
	_station_view.size = bay.size
	_station_view.set_station(run.station if run != null else "")
	_station_view.used = run != null and run.station_used_this_round
	_station_view.set_locked(store_locked())
	_station_view.place(station_rect_global(), store_cell_px())
	# Was aus dem Lauf verschwand, verläßt auch den Schlitz - entladene erst nach der Zeremonie.
	if not burning() and not hold_station:
		for uid in _station_view.uids():
			if run == null or run.pack_by_uid(uid) == null:
				_station_view.forget(uid)
	# Die Seelenschmiede wählt Würfel der Bank: ein anderer Block löst das Ziel.
	var target := _station_view.soul_die
	if target >= 0 and (bench == null or run == null or run.block_of(target) != bench.block_row()):
		_station_view.clear_soul_target()
	if bench != null and is_instance_valid(bench):
		bench.soul_pick = run != null and run.station == Station.SOULFORGE and not store_locked()
	_station_syncing = false
	sync_station_preview()

## Die Vorschau der Station: Stempel der Schlitze und GameRun.station_preview (je Bild gefragt,
## Geld und Energie ändern sie ohne packs_changed).
func sync_station_preview() -> void:
	if _station_view == null:
		return
	var packs: Array = []
	var uids: Array = []
	for uid in _station_view.slots():
		uids.append(uid)
		packs.append(run.pack_by_uid(uid) if run != null and uid >= 0 else null)
	_station_view.set_packs(packs)
	# Die Stempel des ENTLADERS entladen mit PRÄGEN: die Bank hängt sie hinter ihren Plan.
	if bench != null and is_instance_valid(bench):
		var loaded := run != null and run.station == Station.DISCHARGER
		bench.set_discharge_uids(uids if loaded else [])
	var preview := run.station_preview(uids, _station_view.action_arg()) if run != null \
		and _station_view.is_open() else {}
	_station_view.set_preview(preview)

# --- Die KETTE ---------------------------------------------------------------------

## Die ganze Kette in Display-px: die BANK samt Streifen aus PressBenchView.layout, darunter
## das STEMPELLAGER (Zelle = die_edge, die Brettzelle; ist pit_floor gesetzt, endet sein Fenster
## mindestens dort). bounds ist das Fenster: Streifen und Lager. rise = so weit steht die Fassung
## des Vorrats über seinem Loch. right_edge: bis dorthin darf die rechte Spalte (Tasten,
## Info-Schirm, Station) reichen; 0 = der Info-Schirm bleibt im Streifen.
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
	# Steht der Info-Schirm unter den Tasten, liegt das Lager im Streifen rechts neben der Matrix.
	var info: Rect2 = bank["info"]
	if info.position.y < strip.position.y:
		# Seine sechs Spalten stehen genau unter den sechs Spalten des Bretts.
		var board: Rect2 = bank["board"]
		var store_x := board.position.x - StampStoreView.MARGIN_X * StampStoreView.px_per_world(cell)
		# Unten bündig mit der Hub-Kante (pit_floor), nie höher als der Streifen.
		store = Rect2(Vector2(store_x, maxf(pit_floor - size.y, strip.position.y)), size)
		# Die Matrix reicht dann von knapp unter dem Vorrat bis zur Unterkante des Lagers.
		var top := pool.end.y + u * PressBenchView.MATRIX_GAP_UNITS
		var matrix := Rect2(Vector2(pool.position.x, top), Vector2(pool.size.x, maxf(store.end.y - top, 1.0)))
		bank["matrix"] = matrix
		bank["area"] = (bank["area"] as Rect2).merge(matrix)
		strip = strip.merge(matrix)
		# Info-Schirm und Station teilen sich die Spalte rechts neben Brett und Lager.
		var left := maxf(info.position.x, store.end.x + u * STATION_GAP)
		# Die Station steht oben bündig mit der Matrix, der Info-Schirm füllt die Spalte darüber.
		var info_end := maxf(top - u * STATION_GAP, info.position.y + 1.0)
		bank["info"] = Rect2(left, info.position.y, info.end.x - left, info_end - info.position.y)
	var station := station_rect_for(bank, store, u)
	return {"stamp": bank["press"], "store": store, "store_window": store,
		"store_cell": cell, "bank": bank, "equation": bank["area"], "station": station,
		"bounds": strip.merge(store).merge(station)}

## Die BUCHT der Station: unter dem Info-Schirm, so breit wie er und so hoch wie die Matrix, bis zur
## Unterkante des Lagers. Steht der Info-Schirm im Streifen, liegt sie rechts neben dem Lager.
static func station_rect_for(bank: Dictionary, store: Rect2, u: float) -> Rect2:
	var info: Rect2 = bank.get("info", Rect2())
	var strip: Rect2 = bank.get("strip", Rect2())
	if info.position.y < strip.position.y:
		var top := info.end.y + u * STATION_GAP
		return Rect2(Vector2(info.position.x, top), Vector2(info.size.x, maxf(store.end.y - top, 1.0)))
	var left := store.end.x + u * STATION_GAP
	var right := maxf(info.end.x, left + store.size.y)
	return Rect2(Vector2(left, store.position.y), Vector2(right - left, store.size.y))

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

## Was Klick und Zeiger trägt (Display-Pixel): das Lager, die Bucht der Station und die Bank.
func hit_rects() -> Array[Rect2]:
	var rects: Array[Rect2] = [store_rect_global()]
	if station_rect().size.x > 0.0:
		rects.append(station_rect_global())
	if bench != null and is_instance_valid(bench):
		rects.append_array(bench.hit_rects())
	return rects

## Alles, was zur Werkstatt gehört, in Display-Pixeln.
func bench_rect() -> Rect2:
	var rect := get_global_rect().merge(store_rect_global())
	if station_rect().size.x > 0.0:
		rect = rect.merge(station_rect_global())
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

## Was nicht im Lager liegt: in der Hand, angedockt oder auf dem Heimflug.
func slice_uids() -> Array[int]:
	var uids: Array[int] = []
	if bench != null and is_instance_valid(bench):
		uids = bench.reserved_uids()
	for uid in _homing:
		if not uids.has(uid):
			uids.append(uid)
	if _station_view != null:
		for uid in _station_view.uids():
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

## Gesetzt von scene_root vom Buchen bis zum Ende der Zeremonie: die Entlader-Stempel bleiben stecken.
var hold_station := false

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
	if run.pack_by_uid(uid) == null or _homing.has(uid):
		return false
	if _station_view != null and _station_view.slot_of(uid) >= 0:
		return false
	# Ist die Station das Ziel, steckt der Tipp dort statt im nächsten Leser.
	if _station_view != null and _station_view.is_tap_target():
		if bench.reserved_uids().has(uid):
			return false
		# Der ENTLADER nimmt keine Seele und keinen Sonderstempel (Grund rot auf dem Schirm).
		if run.station == Station.DISCHARGER:
			var refusal := GameRun.discharge_refusal(run.pack_by_uid(uid))
			if refusal != "":
				_station_view.deny(refusal)
				return false
		if _station_view.put(uid) < 0:
			return false
		refresh()
		return true
	return bench.pick_up(uid)

func _on_plan_changed() -> void:
	refresh()

func _on_card_returned(uid: int) -> void:
	refresh()
	pack_unslotted.emit(0, uid)

## Die Seelenschmiede: ein Klick auf die Fassung einer Spalte macht ihren Würfel zum Ziel.
func _on_socket_pressed(slot: int) -> void:
	if run == null or _station_view == null or bench == null or run.station != Station.SOULFORGE:
		return
	var index := bench.block_row() * GameRun.BLOCK_SIZE + slot
	if index < 0 or index >= run.owned_pool.size():
		return
	_station_view.set_soul_target(index, run.owned_pool[index])
	refresh()

func _on_stamp_pressed(uid: int) -> void:
	slot_pack(uid)

# --- Die STATION ------------------------------------------------------------------

func station_view() -> StationView:
	return _station_view

## Die Bucht der Station in Fenster-Koordinaten.
func station_rect() -> Rect2:
	return drum().get("station", Rect2())

## Dieselbe Bucht in Display-Pixeln.
func station_rect_global() -> Rect2:
	return _global(station_rect())

# --- Das STEMPELLAGER ----------------------------------------------------------------

func store() -> StampStoreView:
	return _store

## Der Platz des Lagers in Fenster-Koordinaten.
func store_rect() -> Rect2:
	return drum().get("store", Rect2())

## Derselbe Platz in Display-Pixeln (Kamera, Klickzone, Deck).
func store_rect_global() -> Rect2:
	return _global(store_rect())

## Das Pult der Speicherbank in Display-Pixeln (dort steht der Körper, kein Loch).
func store_window_rect() -> Rect2:
	return _global(drum().get("store_window", Rect2()))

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

func withheld(uid: int) -> bool:
	return _pending_arrivals.has(uid)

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

## Die überfahrene Karte (null = keine).
func hover_pack() -> Pack:
	if run == null:
		return null
	if _hover_pack_uid > 0:
		return run.pack_by_uid(_hover_pack_uid)
	return null
