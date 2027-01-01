class_name WorkshopView
extends Panel
## Die WERKSTATT (Plan docs/plan_werkstatt_kreuz.md): rechts am Pool die PRÄGEBANK (PressBenchView, ein eigenes Fenster)
## mit Gehäuse und Block, um den Block die vier LAGER (StampStoreView), je Sorte eines. Dieses Fenster trägt die Lager,
## meldet die Kette (drum_layout) und sagt dem Block, was darin liegt.

## Das Fenster hat sich neu gelegt: die Körper ziehen nach.
signal layout_changed
## Eine Karte hat die Bank verlassen und geht heim ins Lager. Gebucht ist da längst.
signal pack_unslotted(slot_index: int, uid: int)
## VERSCHMELZEN gedrückt: gebucht wird in scene_root, denn die Körper sollen es zeigen.
signal merge_pressed(sorts: Array[String])

const TEXT_COLOR := Color(1.35, 1.35, 1.3)
const MUTED_COLOR := Color(0.75, 0.78, 0.9)
const GOLD := Color("#ffd319")
## So viele u ist eine Würfelfläche breit.
const U_PER_FACE := 11.0
## Rückfall-Zelle des Lagers ohne gemeldete Würfelkante, in u.
const CELL_FALLBACK_UNITS := 14.4

var run: GameRun:
	set(value):
		if run == value:
			return
		if run != null and run.packs_changed.is_connected(refresh):
			run.packs_changed.disconnect(refresh)
		_pending_arrivals.clear()  # Lieferungen des alten Laufs verfallen
		mark_fresh([])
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
			bench.stop_pressed.disconnect(_on_stop_pressed)
			bench.merge_pressed.disconnect(merge_pressed.emit)
		bench = value
		if bench != null:
			bench.plan_changed.connect(_on_plan_changed)
			bench.card_returned.connect(_on_card_returned)
			bench.stop_pressed.connect(_on_stop_pressed)
			bench.merge_pressed.connect(merge_pressed.emit)
		_on_plan_changed()

## Je Platz der Bank sein Lager (PressBenchView.SLOT_SHELVES).
var _stores: Array[StampStoreView] = []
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

## Gesperrt, sobald die Etappe läuft.
var editing_locked: bool = false:
	set(value):
		if editing_locked == value:
			return
		editing_locked = value
		if value:
			mark_fresh([])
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
	for shelf in PressBenchView.SLOT_SHELVES:
		var store := StampStoreView.new(shelf)
		store.stamp_pressed.connect(_on_stamp_pressed)
		add_child(store)
		_stores.append(store)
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
	if not is_inside_tree() or _stores.is_empty():
		return
	var away := absent_uids()
	for k in _stores.size():
		var store := _stores[k]
		var rect := store_rect(k)
		store.position = rect.position
		store.size = rect.size
		store.cell = store_cell_px()
		store.locked = store_locked()
		store.set_absent(away)
		store.set_packs(run.owned_packs if run != null else [])
	_tell_bench()
	layout_changed.emit()

# --- Die KETTE ---------------------------------------------------------------------

## Die ganze Kette in Display-px (PressBenchView.layout; Zelle = die_edge, die Brettzelle): das Gehäuse rechts am Vorrat,
## darunter Block und Lager bis pit_floor, links bis left_limit. bounds ist das Fenster der Lager. rise = so weit steht
## die Fassung des Vorrats über seinem Loch.
static func drum_layout(pool: Rect2, die_edge: float, u: float, pit_floor := 0.0, rise := 0.0, left_limit := -1.0) -> Dictionary:
	var bank := PressBenchView.layout(pool, u, die_edge, rise, pit_floor, left_limit)
	var stores: Array = bank["stores"]
	var bounds: Rect2 = bank["cross"]
	for store: Rect2 in stores:
		bounds = bounds.merge(store)
	return {"stores": stores, "store_cell": die_edge if die_edge > 0.0 else u * CELL_FALLBACK_UNITS, "bank": bank, "bounds": bounds}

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
		elif value is Array:
			local[key] = (value as Array).map(func(rect: Rect2) -> Rect2: return Rect2(rect.position - origin, rect.size))
		else:
			local[key] = value
	return local

func _global(rect: Rect2) -> Rect2:
	return Rect2(get_global_rect().position + rect.position, rect.size)

## Was Klick und Zeiger trägt (Display-Pixel): die Lager und die Bank.
func hit_rects() -> Array[Rect2]:
	var rects: Array[Rect2] = []
	for k in _stores.size():
		rects.append(store_rect_global(k))
	if bench != null and is_instance_valid(bench):
		rects.append_array(bench.hit_rects())
	return rects

## Alles, was zur Werkstatt gehört, in Display-Pixeln.
func bench_rect() -> Rect2:
	var rect := get_global_rect()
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

## Steckt GENAU diese Karte in ihren Platz der Bank (PressBenchView.target_of) (false = gesperrt, unbekannt, unterwegs).
func slot_pack(uid: int) -> bool:
	if run == null or store_locked() or bench == null or _pending_arrivals.has(uid):
		return false
	if run.pack_by_uid(uid) == null or _homing.has(uid):
		return false
	return bench.pick_up(uid)

func _on_plan_changed() -> void:
	refresh()

func _on_card_returned(uid: int) -> void:
	refresh()
	pack_unslotted.emit(0, uid)

func _on_stamp_pressed(uid: int) -> void:
	slot_pack(uid)

# --- Die LAGER ------------------------------------------------------------------------

func stores() -> Array[StampStoreView]:
	return _stores

## Das Lager von Platz k.
func store(k := 0) -> StampStoreView:
	return _stores[k] if k >= 0 and k < _stores.size() else null

func store_of(pack: Pack) -> StampStoreView:
	return store(Pack.shelf_rank(pack)) if pack != null else null

## Das Lager unter dem Display-Pixel (null = keines).
func store_at(pixel: Vector2) -> StampStoreView:
	for one in _stores:
		if one.store_rect().has_point(pixel):
			return one
	return null

## Die Grube von Lager k in Fenster-Koordinaten.
func store_rect(k: int) -> Rect2:
	var rects: Array = drum().get("stores", [])
	return rects[k] if k < rects.size() else Rect2()

## Dieselbe Grube in Display-Pixeln (Kamera, Klickzone, Deck).
func store_rect_global(k: int) -> Rect2:
	return _global(store_rect(k))

## Die Zelle der Lager in Display-Pixeln (= die Brettzelle).
func store_cell_px() -> float:
	return float(drum().get("store_cell", unit() * CELL_FALLBACK_UNITS))

## Der Stempel unter dem Display-Pixel (0 = keiner).
func store_hover_uid_at(pixel: Vector2) -> int:
	var one := store_at(pixel)
	return one.uid_at(pixel) if one != null and not store_locked() and not one.moving() else 0

## Wie viele Stempel einer Sorte im Lager liegen.
func store_count(section: int) -> int:
	return store(section).count() if store(section) != null else 0

func set_hover(uid: int) -> void:
	for one in _stores:
		one.set_hover(uid)

## Eben verschmolzen: heller Rahmen in ihrem Lager.
func mark_fresh(uids: Array) -> void:
	for one in _stores:
		one.mark_fresh(uids)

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

## Wohin das Liefer-Licht eines Stempels fliegt: auf seinen Platz, ungesehen an die Leiste seines Bands.
func pack_anchor_px(uid: int) -> Vector2:
	var one := store_of(run.pack_by_uid(uid)) if run != null else null
	return one.pack_anchor_px(uid) if one != null else bench_rect().get_center()

## Der Platz, auf dem die NÄCHSTE Lieferung DIESES Pakets landet (extra staffelt eine Salve).
func arrival_anchor_px(pack: Pack, extra: int = 0) -> Vector2:
	if run == null or pack == null or _stores.is_empty():
		return bench_rect().get_center()
	return store_of(pack).arrival_anchor_px(pack, run.next_pack_spot(pack, extra).y)

## Der Platz dieser Lieferung in ihrem Lager (StampStoreView.seat_of).
func arrival_seat(pack: Pack) -> Dictionary:
	return store_of(pack).arrival_seat(pack, run.next_pack_spot(pack).y)

const FILTER_TITLE_DIGIT := "Endziffer %s"
const FILTER_BODY_DIGIT := "Zeigt nur Zahlen-Stempel mit dieser Endziffer: %s."
const FILTER_TITLE_ALL := "Alle Stempel"
const FILTER_BODY_ALL := "Zeigt jeden Stempel dieses Lagers."
const FILTER_BODY_MATERIAL := "Zeigt nur Stempel mit diesem Material."
const FILTER_COUNT := "%d im Lager"

## Was der Info-Schirm über eine Taste der Auswahl sagt ({} = keine unter dem Pixel).
func filter_info_at(pixel: Vector2) -> Dictionary:
	var one := store_at(pixel)
	var i := one.filter_at(pixel) if one != null else -1
	if i < 0:
		return {}
	var id := StampStoreView.filters_of(one.shelf)[i]
	var out := {"title": FILTER_TITLE_ALL, "body": FILTER_BODY_ALL, "sub_tint": StampStoreView.tint_of(one.shelf),
		"sub": FILTER_COUNT % int((one.body_state()["filters"] as Array)[i]["count"])}
	if id != StampStoreView.FILTER_ALL and one.shelf == Engraving.CATEGORY_MATERIAL:
		out.merge({"title": DieMaterial.by_id(id).display_name, "body": FILTER_BODY_MATERIAL, "sub_tint": DieMaterial.tint_for(id)}, true)
	elif id != StampStoreView.FILTER_ALL:
		var tens := [1, 2, 3] if id == "0" else [0, 1, 2]
		out.merge({"title": FILTER_TITLE_DIGIT % id, "body": FILTER_BODY_DIGIT % ", ".join(tens.map(func(t: int) -> String: return "+%d" % (t * 10 + int(id))))}, true)
	return out

# --- VERSCHMELZEN -------------------------------------------------------------------

func _on_stop_pressed(shelf: String, rarity: int) -> void:
	if run.toggle_merge_stop(shelf, rarity):
		refresh()

## Sagt dem Block, was in den Lagern liegt und welche Tasten zu tun haben.
func _tell_bench() -> void:
	if bench == null or not is_instance_valid(bench):
		return
	bench.goods = merge_state()
	bench.all_ready = bench.goods.values().any(func(ware: Dictionary) -> bool: return ware["ready"])
	bench.queue_redraw()

## Je Sorte {counts, stop, ready} für ihr Viertel; der Sonderbestand verschmilzt nie.
func merge_state() -> Dictionary:
	var out := {}
	if run == null:
		return out
	var open := not store_locked() and run.shop_open()
	var away := absent_uids()
	for one in _stores:
		var merges := GameRun.MERGE_SORTS.has(one.shelf)
		out[one.shelf] = {"counts": one.rarity_counts(), "stop": run.merge_stop_of(one.shelf) if merges else GameRun.MERGE_OFF,
			"ready": open and merges and int(run.merge_plan([one.shelf] as Array[String], away)["merges"]) > 0}
	return out

## Was der Info-Schirm über Zahlen und Tasten des Blocks sagt ({} = nichts).
func merge_info_at(pixel: Vector2) -> Dictionary:
	var hit := bench.merge_hit(pixel) if bench != null and run != null else {}
	match String(hit.get("kind", "")):
		"stop":
			return MergeText.stop_info(run, hit["shelf"], int(hit["rarity"]))
		"merge", "all":
			return MergeText.info(run, PressBenchView.sorts_of(hit), absent_uids(), store_locked())
	return {}
