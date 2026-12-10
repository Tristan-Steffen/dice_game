class_name WorkshopView
extends Panel
## Die WERKSTATT: rechts am Pool die PRÄGEBANK (PressBenchView, ein eigenes Fenster),
## darunter ihr Streifen mit der WALZE aus drei Scheiben, Ziffern-Matrix und PRÄGEN, darunter
## das MAGAZIN. Dieses Fenster trägt das Magazin und meldet die Kette (drum_layout); den Plan
## der Scheiben führt die Bank. Die Walze ist ein Körper (DrumView), gestellt von scene_root.

## Das Fenster hat sich neu gelegt: die Körper der Karten ziehen nach.
signal layout_changed
## Ein Liefer-Licht ist auf seinem Magazin-Platz eingeschlagen.
signal pack_landed(uid: int)
## Eine Karte hat ihre Scheibe verlassen und geht heim ins Magazin. Gebucht ist da längst.
signal pack_unslotted(slot_index: int, uid: int)
## Ein ZUG rollt die Magazin-Spalte column: so weit (Display-px, schon in den Grenzen)
## steht sie gerade gegen ihren Roll-Stand versetzt.
signal shelf_scrolling(column: int, offset_px: float)
## Losgelassen: der Roll-Stand ist schon gebucht, der Körper fährt von from_px auf
## to_px (beides gegen den ALTEN Stand) und rastet dort ein.
signal shelf_scroll_snapped(column: int, from_px: float, to_px: float)

const TEXT_COLOR := Color(1.35, 1.35, 1.3)
const MUTED_COLOR := Color(0.75, 0.78, 0.9)
const GOLD := Color("#ffd319")
const OPERATOR_TINT := PressNetView.OPERATOR_TINT
## So viele u ist eine Würfelfläche breit.
const U_PER_FACE := 11.0
const STREET_GAP := 1.8
const CARD_ASPECT := PackDrawerView.CARD_ASPECT
## Die Breite des freien Platzes neben der Bank in u (einst die Schale, 2,3 Welt).
const FACH_UNITS := 15.2
const SPENT_TEXT := "GEPRÄGT"
const BANNED_TEXT := "GESPERRT"

## Drei Scheiben (GameRun.PRESS_SLICES).
const DRUM_SLICES := GameRun.PRESS_SLICES
## Luft der Karte in ihrer Scheibe, Anteil ihres Maßes (quer und längs).
const DRUM_AIR := 0.06
const DRUM_SIDE_AIR := 0.12
## Fuge zwischen Streifen und Magazin, in u.
const DRUM_SHELF_GAP := 4.0

var run: GameRun:
	set(value):
		if run == value:
			return
		if run != null and run.packs_changed.is_connected(refresh):
			run.packs_changed.disconnect(refresh)
		_pending_arrivals.clear()  # Lieferungen des alten Laufs verfallen
		_queued_pops.clear()
		_shelf_scroll.fill(0)
		run = value
		if run != null:
			run.packs_changed.connect(refresh)
		refresh()

## Die PRÄGEBANK (gemeldet von TableScreen): sie führt den Plan der Scheiben.
var bench: PressBenchView:
	set(value):
		if bench == value:
			return
		if bench != null and bench.plan_changed.is_connected(_on_plan_changed):
			bench.plan_changed.disconnect(_on_plan_changed)
			bench.card_returned.disconnect(_on_card_returned)
		bench = value
		if bench != null:
			bench.plan_changed.connect(_on_plan_changed)
			bench.card_returned.connect(_on_card_returned)
		_on_plan_changed()

var _drawer: PackDrawerView
## Die KETTE in Display-Pixeln (drum_layout), gemeldet von scene_root (leer = ungemeldet).
var drum_frame: Dictionary = {}:
	set(value):
		if drum_frame == value:
			return
		drum_frame = value
		refresh()
## Der ROLL-STAND je Magazin-Spalte in ganzen Reihen - ANZEIGE, kein Spielstand.
var _shelf_scroll: Array[int] = [0, 0, 0, 0]
var _drag_column := 0
var _last_drag_px := 0.0
## Paket-uids, deren Liefer-Licht noch fährt.
var _pending_arrivals: Dictionary = {}
## Ankunfts-Pluster, die noch auf ihr Fach warten.
var _queued_pops: Array[int] = []
## Die uid je Scheibe beim letzten Abgleich - daran erkennt card_returned die Scheibe.
var _slice_cache: Array[int] = [0, 0, 0]
var _hover_slot := -1
var _hover_pack_uid := 0

## Gesperrt, sobald die Runde unterschrieben ist.
var editing_locked: bool = false:
	set(value):
		if editing_locked == value:
			return
		editing_locked = value
		refresh()
## Fußabdruck einer LIEGENDEN Datenzelle in Display-Pixeln (ZERO = noch unbekannt).
var data_cell_px := Vector2.ZERO:
	set(value):
		if data_cell_px.is_equal_approx(value):
			return
		data_cell_px = value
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

## Das leere Netz-Kreuz (sechs dunkle Zellen).
static func empty_net_cross(cell: float) -> Control:
	var cross := Control.new()
	cross.name = "EmptyNet"
	cross.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cross.size = DieNetView.net_size(cell)
	for face in 6:
		var chip := Panel.new()
		chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
		chip.position = DieNetView.cell_position(face, cell)
		chip.size = Vector2.ONE * cell
		var box := StyleBoxFlat.new()
		box.bg_color = PressNetView.EMPTY_CELL
		box.border_color = PressNetView.EMPTY_RIM
		box.set_border_width_all(maxi(1, int(cell * 0.08)))
		box.set_corner_radius_all(maxi(2, int(cell * 0.16)))
		chip.add_theme_stylebox_override("panel", box)
		cross.add_child(chip)
	return cross

func refresh() -> void:
	if not is_inside_tree():
		return
	if shelf_dragging():
		_on_scroll_released.call_deferred(_drag_column, _last_drag_px)
	_free_own(_drawer)
	_drawer = null
	_build_drawer(unit())
	layout_changed.emit()

func _free_own(node: Node) -> void:
	if node != null and is_instance_valid(node):
		remove_child(node)
		node.queue_free()

# --- Die KETTE ---------------------------------------------------------------------

## Die Kante des Scheiben-Vierkants: die KURZE Kartenseite plus Luft.
static func drum_side_px(card: Vector2) -> float:
	return card.y * (1.0 + DRUM_SIDE_AIR)

## Wie lang eine Scheibe längs der Achse ist: die lange Kartenseite plus Luft.
static func slice_length_px(card: Vector2) -> float:
	return card.x * (1.0 + DRUM_AIR)

## Die ganze Kette in Display-px: die BANK samt Streifen aus PressBenchView.layout, der
## GRABEN der Walze um ihre drei Karten-Felder, darunter das MAGAZIN (ist pit_floor gesetzt,
## enden seine Gruben dort). die_edge = Würfelkante = Netz-Zelle der Bank (<= 0: aus der Höhe).
## bounds ist das Fenster: Streifen und Magazin. rise = so weit steht die Fassung des Vorrats
## über seinem Loch (die Bank ist oben bündig mit ihr).
static func drum_layout(pool: Rect2, card: Vector2, die_edge: float, u: float,
		pit_floor := 0.0, rise := 0.0) -> Dictionary:
	var bank := PressBenchView.layout(pool, u, 0.0, die_edge, rise)
	var strip: Rect2 = bank["strip"]
	var cards: Array = bank["cards"]
	var pad := u * PressBenchView.SLICE_PAD_UNITS * 0.5
	var first: Rect2 = cards[0]
	var last: Rect2 = cards[cards.size() - 1]
	var pit := Rect2(first.position - Vector2.ONE * pad,
		last.end - first.position + Vector2.ONE * pad * 2.0)
	var slices: Array[Rect2] = []
	for rect: Rect2 in cards:
		slices.append(Rect2(Vector2(rect.position.x - pad, pit.position.y),
			Vector2(rect.size.x + pad * 2.0, pit.size.y)))
	var shelf_size := PackDrawerView.shelf_for(card)
	var field0 := PackDrawerView.field_in(Rect2(Vector2.ZERO, shelf_size))
	var pits_end := field0.end.y
	for lane in PackDrawerView.column_rects(field0.size):
		pits_end = field0.position.y + lane.end.y
	var shelf_y := strip.end.y + u * DRUM_SHELF_GAP
	if pit_floor > 0.0:
		shelf_y = maxf(pit_floor - pits_end, shelf_y)
	var shelf := Rect2(Vector2(pool.position.x, shelf_y), shelf_size)
	var field := PackDrawerView.field_in(shelf)
	var columns: Array[Rect2] = []
	var trays: Array[Rect2] = []
	for lane in PackDrawerView.column_rects(field.size):
		var hole := Rect2(field.position + lane.position, lane.size)
		columns.append(hole)
		trays.append(PackDrawerView.tray_of(hole))
	var equation: Rect2 = bank["area"]
	return {"pit": pit, "slices": slices, "stamp": bank["press"], "shelf": shelf,
		"columns": columns, "trays": trays, "bank": bank, "equation": equation,
		"bounds": strip.merge(shelf)}

## Die Kette in FENSTER-Koordinaten (gegen die Ecke von bounds versetzt).
func drum() -> Dictionary:
	var frame := drum_frame
	if frame.is_empty():
		frame = drum_layout(Rect2(Vector2.ZERO, Vector2(unit() * 100.0, unit() * 85.0)),
			lie_span_px(), 0.0, unit())
	var origin: Vector2 = (frame["bounds"] as Rect2).position
	var local := {}
	for key: String in frame:
		var value: Variant = frame[key]
		if value is Rect2:
			local[key] = Rect2((value as Rect2).position - origin, (value as Rect2).size)
		elif value is Array:
			var rects: Array[Rect2] = []
			for rect: Rect2 in value:
				rects.append(Rect2(rect.position - origin, rect.size))
			local[key] = rects
	return local

func _global(rect: Rect2) -> Rect2:
	return Rect2(get_global_rect().position + rect.position, rect.size)

## Die SCHEIBE index in Fenster-Koordinaten - Scheibe 1 (index 0) LINKS.
func slice_rect(index: int) -> Rect2:
	var slices: Array = drum()["slices"]
	return slices[clampi(index, 0, slices.size() - 1)]

## Der GRABEN der Walze in Display-Pixeln: ein Dauer-Loch.
func drum_pit_rect() -> Rect2:
	return _global(drum()["pit"])

func drum_pit_radius() -> float:
	var unit := shelf_unit()
	return maxf(unit * PackDrawerView.RADIUS - PackDrawerView.rim_inset(unit), 0.0)

## Die Kante des Scheiben-Vierkants in Display-Pixeln.
func drum_side() -> float:
	return drum_side_px(lie_span_px())

## Die Teilung der Scheiben längs der Achse in Display-Pixeln.
func drum_pitch() -> float:
	var slices: Array = drum()["slices"]
	if slices.size() < 2:
		return lie_span_px().x
	return (slices[1] as Rect2).position.x - (slices[0] as Rect2).position.x

## Was Klick und Zeiger trägt (Display-Pixel): die Trays und die Teile der Bank.
func hit_rects() -> Array[Rect2]:
	var rects := shelf_tray_rects()
	if bench != null and is_instance_valid(bench):
		rects.append_array(bench.hit_rects())
	return rects

## Alles, was zur Werkstatt gehört, in Display-Pixeln.
func bench_rect() -> Rect2:
	var rect := get_global_rect().merge(shelf_rect_global())
	if bench != null and is_instance_valid(bench) and bench.size.x > 0.0:
		rect = rect.merge(bench.get_global_rect())
	return rect

static func unit_for(die_face: float) -> float:
	return maxf(die_face / U_PER_FACE, 0.5)

func unit() -> float:
	if unit_px > 0.0:
		return unit_px
	return maxf(size.x, 200.0) / 100.0

## Der Fußabdruck der LIEGENDEN Kassette in Fenster-Pixeln.
func lie_span_px() -> Vector2:
	return PackDrawerView.lie_cell(shelf_cell_px())

# --- Die SCHEIBEN (der Plan wohnt in der Bank) ----------------------------------------

func slot_count() -> int:
	return DRUM_SLICES

## Die uid je Scheibe (0 = leer) - daran stellt scene_root die Körper.
func slice_uids() -> Array[int]:
	var uids: Array[int] = []
	for k in DRUM_SLICES:
		var pack := bench.slice_pack(k) if bench != null and is_instance_valid(bench) else null
		uids.append(pack.pack_uid if pack != null else 0)
	return uids

## Die Scheibe unter einem Display-Pixel (-1 = keine).
func slot_at(pixel: Vector2) -> int:
	for k in DRUM_SLICES:
		if _global(slice_rect(k)).has_point(pixel):
			return k
	return -1

## Prägt die Bank gerade?
func burning() -> bool:
	return bench != null and is_instance_valid(bench) and bench.ceremony_running()

## Das Magazin ist zu: unterschrieben oder die Zeremonie läuft.
func shelf_locked() -> bool:
	return editing_locked or burning()

## Legt GENAU diese Karte auf die Bank (false = gesperrt, unbekannt oder kein Platz).
func slot_pack(uid: int) -> bool:
	if run == null or shelf_locked() or bench == null or _pending_arrivals.has(uid):
		return false
	if run.pack_by_uid(uid) == null:
		return false
	return bench.lay_card(uid) >= 0

## Nimmt die Karte von Scheibe k zurück (false = leer oder gesperrt).
func clear_press_slot(k: int) -> bool:
	if bench == null or shelf_locked():
		return false
	return bench.take_card(k)

func _on_plan_changed() -> void:
	var uids := slice_uids()
	_slice_cache = uids
	refresh()

func _on_card_returned(uid: int) -> void:
	var k := _slice_cache.find(uid)
	_slice_cache = slice_uids()
	refresh()
	pack_unslotted.emit(maxi(k, 0), uid)

# --- Das Magazin (versiegelte Ware) ---------------------------------------------

## Das Magazin: vier Trays unter der Walze, je Sorte einer, je Paket seine eigene
## Kassette. Es ist die einzige Auslage versiegelter Ware.
func _build_drawer(u: float) -> void:
	_drawer = PackDrawerView.new()
	_drawer.pack_pressed.connect(_on_pack_pressed)
	_drawer.tidy_requested.connect(_on_tidy_requested)
	_drawer.scroll_dragged.connect(_on_scroll_dragged)
	_drawer.scroll_released.connect(_on_scroll_released)
	add_child(_drawer)  # direktes Kind: das Fach liegt neben dem Inhalt
	var rect := shelf_rect()
	_drawer.position = rect.position
	_drawer.size = rect.size
	_drawer.build(drawer_entries(), u, shelf_locked(), data_cell_px, rect.size,
		_shelf_scroll)
	if not _queued_pops.is_empty():
		_flush_queued_pops.call_deferred()  # der Pluster braucht das fertige Layout

## Der Platz des Magazins in Fenster-Koordinaten: das Sorten-Rechteck der Kette.
func shelf_rect() -> Rect2:
	return drum()["shelf"]

## Derselbe Platz in Display-Pixeln.
func shelf_rect_global() -> Rect2:
	return _global(shelf_rect())

## Das FELD des Magazins in Display-Pixeln: die Vereinigung der vier Gruben (dazwischen
## liegt Filz). Wer EIN Rechteck braucht - Kamera, Öffnungs-Rahmen -, nimmt dieses.
func shelf_pit_rect() -> Rect2:
	return PackDrawerView.field_in(shelf_rect_global())

## Die GRUBE des Trays column in Display-Pixeln - dort schneidet scene_root das Loch.
func shelf_column_rect(column: int) -> Rect2:
	var columns: Array = drum()["columns"]
	return _global(columns[clampi(column, 0, columns.size() - 1)])

## Die TRAYS samt Fassung und Leisten-Band in Display-Pixeln, links zuerst.
func shelf_tray_rects() -> Array[Rect2]:
	var rects: Array[Rect2] = []
	for tray: Rect2 in drum().get("trays", []):
		rects.append(_global(tray))
	return rects

## Eckenradius des Lochs eines Trays (je Gerät).
func shelf_pit_radius(column: int) -> float:
	return PackDrawerView.PIT_RADII[clampi(column, 0, PackDrawerView.COLUMNS - 1)]

## Die Aufschrift der LICHTLEISTE eines Trays: Name und Gesamtzahl.
func shelf_bar_text(column: int) -> String:
	return PackDrawerView.bar_text(column, shelf_column_count(column))

## Wie viele REIHEN ein Tray belegt (mindestens das Fenster) - das Maß der Rollschiene.
func shelf_rows(column: int) -> int:
	return PackDrawerView.rows_for(shelf_column_count(column))

## Die Maßeinheit, in der das Magazin rechnet.
func shelf_unit() -> float:
	return unit()

## Das Zellmaß, an dem sich das Magazin misst (ohne gemeldetes das Rückfallmaß).
func shelf_cell_px() -> Vector2:
	if data_cell_px.x > 0.0 and data_cell_px.y > 0.0:
		return data_cell_px
	return PackDrawerView.fallback_cell(unit())

## Anzeige-Maßstab der Magazin-Kassetten (scene_root skaliert die Körper darauf).
func shelf_cell_scale() -> float:
	return PackDrawerView.CASSETTE_SCALE

## Die Kassette unter dem Display-Pixel (0 = keine): scene_root zieht daran den
## Körper ein Stück aus der Grube.
func shelf_hover_uid_at(pixel: Vector2) -> int:
	if _drawer != null and is_instance_valid(_drawer):
		return _drawer.hover_uid_at(pixel)
	return 0

## Ankunfts-Pluster, die auf ihr Fach gewartet haben.
func _flush_queued_pops() -> void:
	if _drawer == null or not is_instance_valid(_drawer):
		return
	for uid in _queued_pops:
		pack_landed.emit(uid)
	_queued_pops.clear()

## Je Paket {uid, pack, withheld, column, cell} in Magazin-Ordnung (= run.owned_packs).
## Was auf einer Scheibe liegt, fehlt ganz - seine Spalte schließt sich derweil; was
## noch als Licht fliegt, hält seinen Platz und bleibt bis zur Landung verdeckt.
## Die SPALTE ist die Sorte, der PLATZ der Rang darin (das SORTEN-MODELL des Laufs).
func drawer_entries() -> Array[Dictionary]:
	var entries: Array[Dictionary] = []
	if run == null:
		return entries
	var fill: Dictionary = {}
	for pack in run.owned_packs:
		if _slice_cache.has(pack.pack_uid):
			continue
		var column := Pack.shelf_rank(pack)
		var cell_index := int(fill.get(column, 0))
		fill[column] = cell_index + 1
		entries.append({"uid": pack.pack_uid, "pack": pack,
			"withheld": _pending_arrivals.has(pack.pack_uid),
			"column": column, "cell": cell_index})
	return entries

## Ein Paket ist unterwegs: sein Platz steht, sein Chip erscheint erst mit der
## Landung (scene_root ruft das VOR dem Kometen).
func expect_pack_delivery(uid: int) -> void:
	_pending_arrivals[uid] = true
	refresh()

## Die Lieferung ist da: die Kassette kommt zum Vorschein und steigt auf ihren
## Platz. true = sie war wirklich unterwegs.
func deliver_pack(uid: int) -> bool:
	if not _pending_arrivals.has(uid):
		return false
	_pending_arrivals.erase(uid)
	refresh()
	if _drawer != null and is_instance_valid(_drawer):
		pack_landed.emit(uid)
		return true
	_queued_pops.append(uid)  # das Fach steht gerade nicht - er wartet auf es
	return true

## Der PLATZ einer Kassette (Display-Pixel) - auch hinausgerollt, dann eben unter
## dem Filz. Steht das Fach nicht, wird er GERECHNET (dieselbe Formel).
func pack_seat_px(uid: int) -> Vector2:
	# Gefragt wird, ob das Fach den Platz KENNT - weit hinausgerollt ist ein Platz
	# legitim NEGATIV (Bug 2026-10-26).
	if _drawer != null and is_instance_valid(_drawer) and _drawer.knows_pack(uid):
		return _drawer.pack_seat_px(uid)
	var pit := shelf_pit_rect()
	if pit.size.x > 0.0 and pit.size.y > 0.0:
		return PackDrawerView.anchor_in(pit, shelf_window_place_of(uid),
			shelf_cell_px(), shelf_column_of(uid))
	return shelf_rect_global().get_center()  # ohne Grube bleibt nur die Mitte

## Wohin das Liefer-Licht einer Kassette fliegt: auf ihren Platz, wenn er im Fenster
## liegt - sonst an den Rand ihrer Spalte auf der Seite, auf der er liegt.
func pack_anchor_px(uid: int) -> Vector2:
	if _drawer != null and is_instance_valid(_drawer) and _drawer.knows_pack(uid):
		return _drawer.pack_anchor_px(uid)
	return _anchor_for(shelf_column_of(uid), shelf_window_place_of(uid))

## Der Anker eines Platzes (im Fenster gezählt, Rang ab dem obersten sichtbaren) einer
## Spalte - die EINE Regel für gelandete wie für noch nicht eingelagerte Karten. Draußen
## liegt er am Rand, auf seinem Querplatz.
func _anchor_for(column: int, place: int) -> Vector2:
	var pit := shelf_pit_rect()
	var window := shelf_window_cards()
	var across := posmod(place, PackDrawerView.ACROSS)
	var seen := across if place < 0 else (window - PackDrawerView.ACROSS + across \
		if place >= window else place)
	var at := PackDrawerView.anchor_in(pit, seen, shelf_cell_px(), column)
	if place < 0:
		return Vector2(at.x, pit.position.y)
	if place >= window:
		return Vector2(at.x, pit.end.y)
	return at

## Der Platz eines Pakets in der Magazin-Ordnung (-1 = liegt nicht im Fach). Was in
## einer Scheibe der Walze liegt, zählt nicht mit - es liegt nicht im Magazin.
func pack_index_of(uid: int) -> int:
	var index := 0
	if run == null:
		return -1
	for pack in run.owned_packs:
		if _slice_cache.has(pack.pack_uid) and pack.pack_uid != uid:
			continue
		if pack.pack_uid == uid:
			return index
		index += 1
	return -1

## Der Eintrag einer Kassette im Fach ({} = keiner).
func _entry_of(uid: int) -> Dictionary:
	for entry in drawer_entries():
		if int(entry.get("uid", 0)) == uid:
			return entry
	return {}

## Die SPALTE (= Sorte), in der diese Kassette liegt.
func shelf_column_of(uid: int) -> int:
	if _drawer != null and is_instance_valid(_drawer):
		var line := _drawer.column_of_pack(uid)
		if line >= 0:
			return line
	var entry := _entry_of(uid)
	if entry.is_empty():
		var pack := run.pack_by_uid(uid) if run != null else null
		return Pack.shelf_rank(pack) if pack != null else 0
	return int(entry["column"])

## Ihr RANG in der Spalte (unter den Karten derselben Sorte im Fach).
func shelf_cell_of(uid: int) -> int:
	return int(_entry_of(uid).get("cell", 0))

## Ihr PLATZ im Fenster (Rang ab dem obersten sichtbaren) - der Roll-Stand ihrer Spalte,
## in ganzen Reihen, ist schon abgezogen.
func shelf_window_place_of(uid: int) -> int:
	if _drawer != null and is_instance_valid(_drawer) and _drawer.column_of_pack(uid) >= 0:
		return _drawer.place_of_pack(uid)
	return shelf_cell_of(uid) - shelf_scroll_of(shelf_column_of(uid)) * PackDrawerView.ACROSS

## Liegt sie im FENSTER ihrer Spalte (nicht hinausgerollt)?
func shelf_in_window(uid: int) -> bool:
	var place := shelf_window_place_of(uid)
	return place >= 0 and place < shelf_window_cards()

## Wie viele REIHEN das Fenster einer Spalte zeigt.
func shelf_places() -> int:
	return PackDrawerView.places_for(shelf_pit_rect().size, shelf_cell_px())

## Wie viele Karten das Fenster einer Spalte zeigt: Reihen mal ACROSS.
func shelf_window_cards() -> int:
	return shelf_places() * PackDrawerView.ACROSS

## Die Höhe EINER Reihe in Display-Pixeln - der Schritt, um den eine Spalte rollt.
func shelf_slot_px() -> float:
	return PackDrawerView.slot_size(shelf_pit_rect().size, shelf_cell_px()).y

## Wie viele Karten im Fach einer Spalte liegen (ohne die gesteckten).
func shelf_column_count(column: int) -> int:
	var count := 0
	for entry in drawer_entries():
		if int(entry.get("column", -1)) == column:
			count += 1
	return count

## Der ROLL-STAND einer Spalte in REIHEN.
func shelf_scroll_of(column: int) -> int:
	if column < 0 or column >= _shelf_scroll.size():
		return 0
	return _shelf_scroll[column]

## Setzt den Roll-Stand (Reihen), in den Grenzen 0 .. bis die letzte Reihe unten steht.
func set_shelf_scroll(column: int, places: int) -> void:
	if column < 0 or column >= _shelf_scroll.size():
		return
	var wanted := PackDrawerView.clamp_scroll(places, shelf_column_count(column),
		shelf_places())
	if _shelf_scroll[column] == wanted:
		return
	_shelf_scroll[column] = wanted
	refresh()

## Der Laufwechsel: jede Spalte steht wieder auf ihrem ersten Platz.
func reset_shelf_scroll() -> void:
	for column in _shelf_scroll.size():
		_shelf_scroll[column] = 0
	refresh()

## Die Sortenfarben einer Spalte, ein Eintrag je RANG (Reihe mal ACROSS plus Querplatz;
## leer stumpf) - jede LAMELLE liest ihre Reihe, auch hinausgerollt.
func shelf_column_tints(column: int) -> Array[Color]:
	var tints: Array[Color] = []
	var entries := drawer_entries()
	var count := 0
	for entry in entries:
		if int(entry.get("column", -1)) == column:
			count = maxi(count, int(entry.get("cell", 0)) + 1)
	var packs: Array[Pack] = []
	packs.resize(count)
	for entry in entries:
		if int(entry.get("column", -1)) != column:
			continue
		var place := int(entry.get("cell", 0))
		if place >= 0 and place < count:
			packs[place] = entry.get("pack") as Pack
	for pack in packs:
		if pack == null:
			tints.append(ShelfStackView.BAY_EMPTY)
			continue
		tints.append(PackDrawerView.card_shade(Pack.shelf_of(pack), pack.tier))
	return tints

## Der Platz, auf dem die NÄCHSTE Lieferung DIESES Pakets landet (extra staffelt eine
## Salve): seine Spalte ist seine Sorte, gefragt beim Lauf.
func arrival_anchor_px(pack: Pack, extra: int = 0) -> Vector2:
	if run == null or pack == null:
		return shelf_rect_global().get_center()
	var column := run.next_pack_spot(pack, extra).x
	# Gesteckte Karten liegen nicht im Fach - der Platz zählt nur, was dort liegt.
	var cell_index := shelf_column_count(column) + maxi(extra, 0)
	return _anchor_for(column, cell_index - shelf_scroll_of(column) * PackDrawerView.ACROSS)

## Eine Kassette wurde angetippt: sie wandert auf die nächste freie Scheibe.
func _on_pack_pressed(uid: int) -> void:
	slot_pack(uid)

## Ein Zug rollt eine Spalte: gemeldet wird der Versatz, schon in den Grenzen - am
## Ende liegt nichts außerhalb des Roll-Bereichs.
func _on_scroll_dragged(column: int, offset_px: float) -> void:
	_drag_column = column
	_last_drag_px = offset_px
	shelf_scrolling.emit(column, _clamp_scroll_px(column, offset_px))

## Losgelassen: der Roll-Stand rastet auf die nächste ganze Reihe und wird SOFORT
## gebucht (Endzustand zuerst) - der Körper fährt den Rest des Weges.
func _on_scroll_released(column: int, offset_px: float) -> void:
	var before := shelf_scroll_of(column)
	var from := _clamp_scroll_px(column, offset_px)
	var after := PackDrawerView.snap_scroll(before, from, shelf_slot_px(),
		shelf_column_count(column), shelf_places())
	set_shelf_scroll(column, after)
	shelf_scroll_snapped.emit(column, from, float(before - after) * shelf_slot_px())

## Ein Rad-Schritt rollt eine Spalte um ganze Reihen (true = sie hat sich bewegt).
func wheel_shelf(column: int, places: int) -> bool:
	if shelf_dragging():
		return false
	var before := shelf_scroll_of(column)
	set_shelf_scroll(column, before + places)
	var after := shelf_scroll_of(column)
	if after == before:
		return false
	shelf_scroll_snapped.emit(column, 0.0, float(before - after) * shelf_slot_px())
	return true

## Der Zug-Versatz: nach oben (weiter) unbegrenzt - die Spalte läuft ins Leere und
## federt beim Loslassen zurück -, nach unten nie vor den Anfang.
func _clamp_scroll_px(column: int, offset_px: float) -> float:
	return minf(offset_px, float(shelf_scroll_of(column)) * shelf_slot_px())

## Rollt gerade ein Zug über das Magazin?
func shelf_dragging() -> bool:
	return _drawer != null and is_instance_valid(_drawer) and _drawer.dragging()

## Doppelklick auf leere Fach-Fläche: aufräumen nach Sorte, Inhalt, uid.
func _on_tidy_requested() -> void:
	if run == null or shelf_locked():
		return
	run.tidy_packs()

# --- Auskunft --------------------------------------------------------------------

## Der Zeiger je Bild: die überfahrene Karte (Scheibe ODER Magazin).
func sync_hover_at(pixel: Vector2, pack_uid := -1, slot := -1) -> void:
	_hover_pack_uid = pack_uid if pack_uid >= 0 else shelf_hover_uid_at(pixel)
	_hover_slot = slot if slot >= 0 else slot_at(pixel)

## Die überfahrene Karte (null = keine).
func hover_pack() -> Pack:
	if run == null:
		return null
	if _hover_slot >= 0 and bench != null and is_instance_valid(bench):
		var slotted := bench.slice_pack(_hover_slot)
		if slotted != null:
			return slotted
	if _hover_pack_uid > 0:
		return run.pack_by_uid(_hover_pack_uid)
	return null
