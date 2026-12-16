class_name PressBenchView
extends Control
## Die PRÄGEBANK (Plan docs/plan_stempel_koerper.md): rechts am Vorrat das BRETT des gewählten
## Blocks (sechs Würfel als Spalten, Reihe r = Seite DieNet.LINE[r]) auf einem Sockel, davor vier
## LESER (Plan docs/plan_stempel_riegel.md), daneben die Tasten, darunter
## EIN Streifen: Ziffern-Matrix und INFO-SCHIRM. Stempel stecken als RIEGEL (StampStick, gestellt
## von scene_root) in den Lesern: die Bank MELDET nur, welcher aktiv ist (held), was geheftet ist
## (laid) und was in welchem Leser steckt, samt Rechtecken in Display-Pixeln; Sockel, Band und Leser
## baut PressBenchBody. Gebucht wird in scene_root (press_requested → press_cards → play_steps).

signal plan_changed
signal press_requested
## Ein Stempel verläßt die Bank und fliegt heim ins Lager.
signal card_returned(uid: int)
## Ein Stempel rastet ein (Leser, Brett oder Fassung der Seele).
signal docked(uid: int)
## Der ENDZIFFER-Schalter rastet (nur Anzeige).
signal digits_changed(on: bool)
## Ein Schlag der Zeremonie trifft Seite face des Sitzes slot.
signal struck(slot: int, face: int)
## Eine Seelen-Karte zündet am Sitz slot (der Zünd-Moment für PressBenchBody.ignite_soul).
signal soul_struck(slot: int, essence_id: String)
## Die SEELENSCHMIEDE steht: ein Klick auf eine Spalte (Fassung oder Brett) ohne Stempel in der Hand.
signal socket_pressed(slot: int)

const BLOCK := 6
## Maße in Einheiten u (im Spiel u = 5,042 Display-px bei 1280 × 720).
## Breiter als jede andere Fuge: der Sockel steht hoch und verdeckt sie aus der Schräge.
const SIDE_GAP_UNITS := 9.5
const FRAME_UNITS := 1.2
const BAY_PAD_UNITS := 1.6
## Die Tasten stehen rechts am Brett (PRÄGEN breit, ENDZIFFER darunter).
const KEYS_ROW_UNITS := 11.0
const PRESS_KEY_SHARE := 1.6
const KEY_GAP_UNITS := 4.0
## Vom Brett zu den Tasten: so beginnen sie bündig mit Info-Schirm und Station rechts des Lagers.
const KEYS_SIDE_UNITS := 10.6
## Fuge zwischen den Teilen der rechten Spalte (0,8 Welt).
const COLUMN_GAP_UNITS := 5.3
## Das Brett: Schild (= halbe Zelle) über der Fassung der Seele.
const SOCKET_CELLS := 1.0
const PLATE_CELLS := 0.5
const STRIP_GAP_UNITS := 4.0
## Vom Vorrat zur Matrix: seine Fassung steht unten noch über die Reihe hinaus.
const MATRIX_GAP_UNITS := 8.3
const STRIP_UNITS := 42.0
const PART_GAP_UNITS := 4.0
## Die rechte Spalte unter den Tasten: Breite (Welt) und Höhe des INFO-SCHIRMS darin.
const COLUMN_WORLD := 10.2
const INFO_COLUMN_UNITS := 50.0
## Maße der Leser in Welt (Plan docs/plan_stempel_riegel.md): eine Brettzelle ist die Würfelkante
## 1,92 Welt mal die Teilung der Spalte (Luft zwischen den Platten).
const BOARD_CELL_WORLD := 1.92 * DieBloom.LINE_PITCH
const BAND_WORLD := 1.04
const WINDOW_WORLD := Vector2(2.1, 0.96)
const READER_PITCH_WORLD := 2.5
const LIP_WORLD := 1.1
## Vier Leser; sie prägen nur genau (Entladen gehört dem ENTLADER der Station).
const READERS := 4
## Ein gesteckter, noch nicht gehefteter Stempel (kein Sitz im Plan).
const SEAT_READER := "reader"

const INK := Color(0.89, 0.9, 0.96)
const MUTED := Color(0.55, 0.58, 0.7)
const GOLD := Color(1.0, 0.72, 0.15)
## Das DOCK trägt die Farbe der Energie (CasinoStyle.ENERGY, hier ohne HDR).
const VIOLET := Color(0.68, 0.45, 1.0)
const TOGGLE_ON := Color(0.3, 0.85, 0.95)
const HOVER_RIM := Color("#fff2b3")
const INVALID_RIM := Color("#ff4d4d")

const STEP_SOUL := "Klick auf einen Würfel · die Seele zieht ein"
const SOUL_REPLACES := "Ersetzt %s"
const PRESS_TEXT := "PRÄGEN"
const PRESS_COUNT_TEXT := "PRÄGEN %d/%d"
const PRESS_DISCHARGE := "%d Energie · %d zufällig"
const DOCK_LINE := "Entlader: %d Stempel · %d zufällig im Block · %d Energie"
const DOCK_EMPTY := ""
const PRESS_READY := "%d %s · Block %d"
const RUNNING_TEXT := "PRÄGT %d / %d"
const SKIP_TEXT := "Klick springt ans Ende"
const DIGITS_TEXT := "ENDZIFFER"
const DIGITS_SUB_ON := "157 → 7"
const DIGITS_SUB_OFF := "ganze Zahl"
const DIGITS_TITLE := "Endziffer"
const DIGITS_BODY := "Zeigt auf dem Brett von jeder Zahl nur die letzte Ziffer – die zählt für Kombinationen. Nur Anzeige."
const STEP_CARD := "Stempel aus dem Lager wählen"
const STEP_PLACE := "Klick aufs Brett heftet · Rechtsklick dreht"
const STEP_READY := "Bereit – PRÄGEN drücken"
const ERROR_TEXTS := {
	"row": "Erst einen Block wählen",
	"empty": "Erst einen Stempel in einen Leser stecken",
	"too_many": "Der Entlader faßt 3 Stempel",
	"no_station": "Entladen nur im ENTLADER",
	"readers": "Alle Leser belegt (4/4)",
	"seat": "Falscher Platz",
	"duplicate": "Stempel liegt doppelt",
	"unknown_card": "Stempel nicht mehr im Lager",
	"no_charges": "Stempel ohne Ladung",
	"mode": "Weg unbekannt",
	"blind_forbidden": "Sonderstempel entladen nicht – nur aufs Brett",
	"energy": "Zu wenig Energie zum Entladen",
	"soul_twice": "Eine Seele je Würfel",
	"no_stamp": "Ohne Stempel-Form",
	"die": "Stempel aufs Brett legen",
	"placement": "Lage ungültig – drehen oder versetzen",
	"soul_needs_die": "Seele auf einen Würfel legen",
	"soul_precise_only": "Seelen-Stempel gehören auf einen Würfel",
	"banned": "Werkstattsperre",
	"spent": "Prägung dieser Runde verbraucht",
	"board_catalyst": "Die Erdungsklemme steckt nur im Leser",
	"board_soul": "Seelen auf die Fassung über einem Würfel",
}
## So lange blinkt eine Abweisung rot (Sekunden).
const DENY_TIME := 0.9
const WAITING_TEXT := "%d warten aufs Lager"

## Zeremonie: genaue Schläge schnell, blinde im Takt - 27 bleiben unter ~6 s.
const PRECISE_STEP := 0.22
const BLIND_STEP_MAX := 0.3
const BLIND_BUDGET := 5.0
const LINGER := 0.3
const FLASH_TIME := 0.35

var run: GameRun
var _layout: Dictionary = {}
var _origin := Vector2.ZERO
var _row := -1
## Der Block, den der Zeiger im Vorrat überfährt: die Matrix zeigt ihn statt der Bank (-1 = keiner).
var _peek_row := -1
## Angedockte Stempel in Dock-Reihenfolge: {uid, seat, col, row, cell, turns, cells, die, ids}.
var _laid: Array[Dictionary] = []
## Der Stempel in der Hand: {uid, cell (Griffzelle), turns}; {} = leer.
var _held: Dictionary = {}
var _pointer := Vector2(-1e9, -1e9)
var _hover_die := -1
var _hover_face := -1
## Die VERBINDUNG Matrix <-> Brett: die gemeinte Zelle (Sitz, End-Ziffer; -1 = keine).
var _link_seat := -1
var _link_digit := -1
## Zeigt der Zeiger auf die Matrix (dann leuchten die Platten) oder auf eine Platte?
var _link_from_matrix := false
var _digits := false
var _shown: Array = []
var _changed: Dictionary = {}
var _soul_changed: Dictionary = {}
var _matrix: BlockSummaryView
var _before: Array = []
var _press_stamps: Dictionary = {}
var _press_terms: Dictionary = {}
var _cer: Dictionary = {}
var _flash: Dictionary = {}
var _dock_flash := 0.0
var _deny := ""
var _deny_left := 0.0
var _hint := ""
## Steck-Reihenfolge der Leser (uids; was die Bank verließ, filtert _plug_order).
var _order: Array[int] = []
var _reader_uids: Array[int] = [-1, -1, -1, -1]
## Die Stempel im ENTLADER der Station (gemeldet von WorkshopView): sie entladen mit PRÄGEN.
var discharge_uids: Array[int] = []
## Die Seelenschmiede steht: ein leerer Klick auf eine Spalte wählt ihren Würfel (gesetzt von WorkshopView).
var soul_pick := false
## Der geheftete Stempel unter dem Zeiger: die Vorschau zeigt nur ihn (-1 = alle).
var _focus_uid := -1
## So viele Stempel warten aufs volle Lager (gemeldet von scene_root).
var store_waiting := 0
var _info: WorkshopInfoView
var _info_key := ""

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	_matrix = BlockSummaryView.new()
	_matrix.name = "Matrix"
	add_child(_matrix)
	_info = WorkshopInfoView.new()
	_info.name = "InfoSchirm"
	_info.visible = true
	add_child(_info)
	mouse_exited.connect(func() -> void: hover_at(Vector2(-1e9, -1e9)))
	set_process(false)

# --- LAYOUT (rein gerechnet) --------------------------------------------------------------

## Die ganze Bank aus dem Vorrats-Rechteck: rechts am Vorrat (oben bündig mit der Fassung des
## Vorrats, rise über dem Loch) auf dem SOCKEL das BRETT (sechs Spalten zu Nummernschild,
## Fassung, sechs Zellen), davor das BAND mit vier Lesern,
## rechts daneben die Tasten PRÄGEN und ENDZIFFER, darunter der INFO-SCHIRM (ohne right_edge im
## Streifen); unter allem der Streifen mit der Matrix (unter dem Vorrat). Die Zelle ist die Würfelkante (edge) mal LINE_PITCH;
## edge <= 0 = aus der Höhe gerechnet. Nie wird eine Zelle kleiner.
static func layout(pool: Rect2, u: float, width := 0.0, edge := 0.0, rise := 0.0,
		right_edge := 0.0) -> Dictionary:
	var frame := u * FRAME_UNITS
	var pad := u * BAY_PAD_UNITS
	var keys_h := u * KEYS_ROW_UNITS
	var key_gap := u * KEY_GAP_UNITS
	var rows := BossStamp.BOARD_ROWS
	var column_cells := PLATE_CELLS + SOCKET_CELLS + float(rows)
	var cell := edge * DieBloom.LINE_PITCH
	if cell <= 0.0:
		cell = maxf((pool.size.y + rise - frame * 2.0 - pad * 2.0) / (column_cells + 1.2), 1.0)
	var w := cell / BOARD_CELL_WORLD  # Display-px je Welt
	var band_h := BAND_WORLD * w
	var lip_h := LIP_WORLD * w
	var board_h := cell * column_cells
	var stack_h := board_h + band_h + lip_h
	var bench_h := maxf(pool.size.y + rise, maxf(stack_h, keys_h * (PRESS_KEY_SHARE + 2.0) + key_gap * 2.0)
		+ frame * 2.0 + pad * 2.0)
	var board_w := cell * float(BLOCK)
	var side_gap := u * SIDE_GAP_UNITS
	var part_gap := u * PART_GAP_UNITS
	var bench_x := pool.end.x + side_gap
	var keys_x := bench_x + frame + pad + board_w + u * KEYS_SIDE_UNITS
	var keys_w := READER_PITCH_WORLD * 2.4 * w
	width = maxf(width, keys_x + keys_w + frame + pad - bench_x)
	var bench := Rect2(bench_x, pool.position.y - rise, width, bench_h)
	var top := bench.position.y + frame + pad
	var left := bench.position.x + frame + pad
	var board := Rect2(Vector2(left, top), Vector2(board_w, board_h))
	var bays: Array[Rect2] = []
	var nets: Array[Rect2] = []
	var sockets: Array[Rect2] = []
	var plates: Array[Rect2] = []
	for i in BLOCK:
		var x := board.position.x + float(i) * cell
		var column := Rect2(Vector2(x, top), Vector2(cell, board_h))
		plates.append(Rect2(column.position, Vector2(cell, cell * PLATE_CELLS)))
		sockets.append(Rect2(Vector2(x, top + cell * PLATE_CELLS), Vector2(cell, cell * SOCKET_CELLS)))
		nets.append(Rect2(Vector2(x, top + cell * (PLATE_CELLS + SOCKET_CELLS)), Vector2(cell, cell * float(rows))))
		bays.append(column)
	# Das BAND an der Vorderkante des Sockels: vier Leser gleich verteilt unter dem Brett.
	var band := Rect2(Vector2(board.position.x, board.end.y), Vector2(board_w, band_h))
	var windows: Array[Rect2] = []
	var lips: Array[Rect2] = []
	var stubs: Array[Rect2] = []
	for k in READERS:
		var cx := board.position.x + board_w * (float(k) + 0.5) / float(READERS)
		windows.append(Rect2(Vector2(cx - WINDOW_WORLD.x * w * 0.5, band.position.y),
			Vector2(WINDOW_WORLD.x * w, WINDOW_WORLD.y * w)))
		lips.append(Rect2(Vector2(cx - WINDOW_WORLD.x * w * 0.5, band.end.y), Vector2(WINDOW_WORLD.x * w, lip_h)))
		stubs.append(Rect2(Vector2(cx - StampStick.WIDTH * w * 0.5, band.end.y),
			Vector2(StampStick.WIDTH * w, StampStick.STUB * w)))
	var sockel := Rect2(Vector2(left, top), Vector2(board_w, board_h + band_h))
	var press := Rect2(Vector2(keys_x, top), Vector2(keys_w, keys_h * PRESS_KEY_SHARE))
	var digits := Rect2(Vector2(keys_x, press.end.y + key_gap), Vector2(keys_w, keys_h))
	var strip := Rect2(pool.position.x, maxf(pool.end.y, bench.end.y) + u * STRIP_GAP_UNITS,
		bench.end.x - pool.position.x, u * STRIP_UNITS)
	var matrix := Rect2(strip.position, Vector2(pool.size.x, strip.size.y))
	var info_x := matrix.end.x + part_gap
	var info := Rect2(Vector2(info_x, strip.position.y), Vector2(strip.end.x - info_x, strip.size.y))
	# Mit gemeldeter Displaykante steht der Info-Schirm unter den Tasten; der Streifen trägt dann
	# nur die Matrix, darunter ist Platz für die Station.
	var column_w := minf(COLUMN_WORLD * w, right_edge - keys_x)
	if right_edge > 0.0 and column_w >= COLUMN_WORLD * w * 0.6:
		info = Rect2(Vector2(keys_x, digits.end.y + u * COLUMN_GAP_UNITS), Vector2(column_w, u * INFO_COLUMN_UNITS))
		strip = Rect2(strip.position, Vector2(matrix.size.x, strip.size.y))
	return {"bench": bench, "board": board, "bays": bays, "nets": nets, "beds": bays,
		"sockets": sockets, "plates": plates, "names": plates, "cell": cell, "u": u,
		"strip": strip, "matrix": matrix, "info": info, "band": band, "sockel": sockel,
		"windows": windows, "lips": lips, "stubs": stubs, "keys": press.merge(digits),
		"press": press, "digits": digits, "area": bench.merge(strip).merge(info)}

## Stellt das Fenster: es deckt Bank ∪ Streifen, Klicks nimmt es nur auf hit_rects().
func place(pool: Rect2, u: float, width := 0.0, edge := 0.0) -> void:
	place_layout(layout(pool, u, width, edge))

## Dasselbe mit einer schon gerechneten Kette (WorkshopView.drum_layout["bank"]).
func place_layout(computed: Dictionary) -> void:
	if computed.is_empty():
		return
	_layout = computed
	var area: Rect2 = _layout["area"]
	_origin = area.position
	position = area.position
	size = area.size
	_matrix.position = matrix_rect().position - _origin
	_matrix.size = matrix_rect().size
	_info.position = info_rect().position - _origin
	_info.size = info_rect().size
	_info.unit_px = float(_layout.get("u", 0.0))
	_refresh()

func part_rect(part: String) -> Rect2:
	var rect: Variant = _layout.get(part)
	return rect if rect is Rect2 else Rect2()

func bay_rect(i: int) -> Rect2:
	return _pick(_layout.get("bays", []), i)

func net_rect(i: int) -> Rect2:
	return _pick(_layout.get("nets", []), i)

func bed_rect(i: int) -> Rect2:
	return _pick(_layout.get("beds", []), i)

## Die Fassung der Seele über der Spalte.
func socket_rect(i: int) -> Rect2:
	return _pick(_layout.get("sockets", []), i)

## Der Sitz einer Seelen-Karte = die Fassung der Seele.
func soul_rect(i: int) -> Rect2:
	return socket_rect(i)

func plate_rect(i: int) -> Rect2:
	return _pick(_layout.get("plates", []), i)

## Die Netz-Zelle = eine Würfelkante, ohne Fuge.
func cell_size() -> float:
	return float(_layout.get("cell", 0.0))

## Die Zelle von Seite face in Spalte i (Reihe = DieNet.LINE).
func net_cell_rect(i: int, face: int) -> Rect2:
	var row := DieNet.LINE.find(face)
	return board_cell_rect(Vector2i(i, row))

## Das Brett-Feld (Spalte, Reihe).
func board_cell_rect(at: Vector2i) -> Rect2:
	var net := net_rect(at.x)
	return Rect2(net.position + Vector2(0.0, float(at.y) * cell_size()), Vector2.ONE * cell_size())

func board_rect() -> Rect2:
	return part_rect("board")

## Das BAND an der Vorderkante des Sockels (Fenster der Leser).
func band_rect() -> Rect2:
	return part_rect("band")

## Brett, Marken und Band: alles, was auf Sockelhöhe liegt.
func sockel_rect() -> Rect2:
	return part_rect("sockel")

## Leser k (0..READERS-1): Fenster im Band, Lippe davor, Stummel.
func window_rect(k: int) -> Rect2:
	return _pick(_layout.get("windows", []), k)

func reader_rect(k: int) -> Rect2:
	return window_rect(k).merge(lip_rect(k))

func lip_rect(k: int) -> Rect2:
	return _pick(_layout.get("lips", []), k)

func stub_rect(k: int) -> Rect2:
	return _pick(_layout.get("stubs", []), k)


func info_rect() -> Rect2:
	return part_rect("info")

func info_view() -> WorkshopInfoView:
	return _info

func matrix_rect() -> Rect2:
	return part_rect("matrix")

func press_rect() -> Rect2:
	return part_rect("press")

func digits_rect() -> Rect2:
	return part_rect("digits")

## Was Klick und Zeiger trägt (Display-Pixel): Brett samt Band, Tasten, Matrix. Unter den Tasten
## liegen Info-Schirm und Station, darum nie die ganze Bank.
func hit_rects() -> Array[Rect2]:
	var out: Array[Rect2] = []
	if _layout.is_empty():
		return out
	out.append(board_side_rect())
	for part: String in ["keys", "matrix"]:
		out.append(part_rect(part))
	return out

## Die Brett-Seite der Bank: von ihrer linken Kante bis vor die Tasten, volle Höhe.
func board_side_rect() -> Rect2:
	var bench := part_rect("bench")
	return Rect2(bench.position, Vector2(part_rect("keys").position.x - bench.position.x, bench.size.y))

static func _pick(list: Array, i: int) -> Rect2:
	return list[i] if i >= 0 and i < list.size() else Rect2()

func _has_point(point: Vector2) -> bool:
	for rect in hit_rects():
		if rect.has_point(point + _origin):
			return true
	return false

# --- INFO-SCHIRM --------------------------------------------------------------------------

## Der INFO-SCHIRM spricht über einen Würfel (face < 0) bzw. eine seiner Seiten.
func show_die_info(def: DieDefinition, face := -1) -> void:
	var key := "die|%d|%d" % [def.get_instance_id() if def != null else 0, face]
	if key == _info_key:
		return
	_info_key = key
	_hint = ""
	_info.set_info("", "", WorkshopView.MUTED_COLOR, "")
	_info.set_die(def, face)

## Der INFO-SCHIRM vergleicht einen Würfel vor und nach einer Seelen-Karte (note rot darunter).
func show_soul_compare(old_def: DieDefinition, new_def: DieDefinition, note := "") -> void:
	var key := "soul|%d|%s|%s" % [old_def.get_instance_id() if old_def != null else 0,
		new_def.essence_id if new_def != null else "", note]
	if key == _info_key:
		return
	_info_key = key
	_hint = ""
	_info.set_info("", "", WorkshopView.MUTED_COLOR, "")
	_info.set_compare(old_def, new_def, note)

## Der INFO-SCHIRM in Worten: {title, sub, sub_tint, body, action} (WorkshopInfoView.*_info).
func show_text_info(info: Dictionary) -> void:
	var key := "text|%s" % var_to_str(info)
	if key == _info_key:
		return
	_info_key = key
	_hint = String(info.get("body", ""))
	_info.set_die(null)
	_info.set_info(String(info.get("title", "")), String(info.get("sub", "")),
		info.get("sub_tint", WorkshopView.MUTED_COLOR), _hint, String(info.get("action", "")))

## Die Ruhe des INFO-SCHIRMS: der nächste Schritt; steckt etwas im ENTLADER, was es bringt
## und kostet; warten Stempel aufs volle Lager, wie viele.
func show_idle_info() -> void:
	if _cer.is_empty() and discharge_count() > 0:
		show_text_info({"title": WorkshopInfoView.IDLE_TITLE, "sub": dock_line(),
			"sub_tint": VIOLET, "body": next_step_text()})
		return
	if store_waiting > 0:
		show_text_info({"title": WorkshopInfoView.IDLE_TITLE, "sub": WAITING_TEXT % store_waiting,
			"sub_tint": INVALID_RIM, "body": next_step_text()})
		return
	show_text_info({"title": WorkshopInfoView.IDLE_TITLE, "body": next_step_text()})

## Alle Leser belegt?
func readers_full() -> bool:
	return reserved_uids().size() >= GameRun.PRESS_READERS

func hint() -> String:
	return _hint

## Der Sitz, über dessen Bucht pixel liegt (-1 = keiner).
func die_at(pixel: Vector2) -> int:
	for slot in BLOCK:
		if bay_rect(slot).has_point(pixel) and _die_exists(slot):
			return slot
	return -1

## Der nächste Schritt der Bank, wenn der Zeiger nichts Eigenes trifft.
func next_step_text() -> String:
	if not _cer.is_empty():
		return SKIP_TEXT
	if _deny_left > 0.0 and _deny != "":
		return String(ERROR_TEXTS.get(_deny, _deny))
	if not _held.is_empty():
		var pack := held_pack()
		return STEP_SOUL if pack != null and pack.targets_die() else STEP_PLACE
	if plan().is_empty():
		return STEP_CARD
	if plan_ready():
		return STEP_READY
	var err := error_text()
	return err if err != "" else STEP_PLACE

# --- ZUSTAND ------------------------------------------------------------------------------

func set_run(game_run: GameRun) -> void:
	run = game_run
	clear()

## Zeigt Block row (-1 = leer). Ein neuer Block schickt jeden angedockten Stempel heim.
func show_block(row: int) -> void:
	if row == _row:
		_refresh()
		return
	_row = row
	_hover_die = -1
	_hover_face = -1
	return_laid()
	_refresh()
	plan_changed.emit()

func block_row() -> int:
	return _row

## Hart: Hand, Dock, Brett und Zeremonie leer, ohne card_returned (der harte Weg räumt die Körper).
func clear() -> void:
	_laid.clear()
	_order.clear()
	_reader_uids = [-1, -1, -1, -1] as Array[int]
	_focus_uid = -1
	_held = {}
	_hover_die = -1
	_hover_face = -1
	_cer = {}
	_flash.clear()
	_dock_flash = 0.0
	_deny = ""
	_deny_left = 0.0
	_before = []
	_press_stamps.clear()
	set_process(false)
	_refresh()
	plan_changed.emit()

## Schickt jeden angedockten Stempel heim (je einer card_returned).
func return_laid() -> void:
	if not _cer.is_empty():
		return
	var uids: Array[int] = []
	for entry in _laid:
		uids.append(int(entry["uid"]))
	_laid.clear()
	for uid in uids:
		card_returned.emit(uid)
	if not uids.is_empty():
		_refresh()
		plan_changed.emit()

## Nimmt eine Karte des Lagers IN DIE HAND (eine schon gehaltene fliegt heim). false = gesperrt,
## unbekannt, ohne Ladung oder schon auf der Bank.
func pick_up(uid: int) -> bool:
	if run == null or not _cer.is_empty():
		return false
	var pack := run.pack_by_uid(uid)
	if pack == null or pack.charges < 1 or reserved_uids().has(uid):
		return false
	if reserved_uids().size() >= GameRun.PRESS_READERS:
		deny("readers")
		return false
	_order = _plug_order()
	_order.append(uid)
	if pack.is_catalyst():
		# Die Erdungsklemme steckt nur im Leser - eine Lage braucht sie nicht.
		_laid.append({"uid": uid, "seat": GameRun.PRESS_SEAT_DOCK, "col": -1, "row": -1, "cell": 0,
			"turns": 0, "cells": [] as Array[Vector2i], "die": -1, "ids": []})
		_refresh()
		docked.emit(uid)
		plan_changed.emit()
		return true
	_park_held()
	_held = {"uid": uid, "cell": _grip(pack.stamp), "turns": 0}
	_refresh()
	plan_changed.emit()
	return true

## Der aktive Stempel bleibt gesteckt, aber ohne Lage (sein Geist folgt dem Zeiger nicht mehr).
func _park_held() -> void:
	if _held.is_empty():
		return
	_laid.append({"uid": int(_held["uid"]), "seat": SEAT_READER, "col": -1, "row": -1,
		"cell": int(_held["cell"]), "turns": int(_held["turns"]), "cells": [] as Array[Vector2i],
		"die": -1, "ids": []})
	_held = {}

## Macht einen gesteckten Stempel AKTIV: sein Geist folgt dem Zeiger (false = nicht gesteckt).
func activate(uid: int) -> bool:
	if not _cer.is_empty():
		return false
	if not _held.is_empty() and int(_held["uid"]) == uid:
		return true
	var index := _laid_index(uid)
	if index < 0:
		return false
	_park_held()
	index = _laid_index(uid)
	var pack := run.pack_by_uid(uid) if run != null else null
	if pack != null and pack.is_catalyst():
		return false
	return lift(index, int(_laid[index]["cell"]))

## Zieht einen gesteckten Stempel aus seinem Leser (er fliegt heim).
func eject(uid: int) -> bool:
	if not _held.is_empty() and int(_held["uid"]) == uid:
		return drop_held()
	return return_laid_at(_laid_index(uid))

func _laid_index(uid: int) -> int:
	for i in _laid.size():
		if int(_laid[i]["uid"]) == uid:
			return i
	return -1

func active_uid() -> int:
	return int(_held.get("uid", -1))

## Die Stempel in den Lesern (-1 = frei). Ein Stempel behält seinen Leser, bis er die Bank
## verläßt; ein neuer nimmt den ersten freien.
func readers() -> Array[int]:
	var reserved := reserved_uids()
	for k in READERS:
		var uid := _reader_uids[k]
		if uid >= 0 and not reserved.has(uid):
			_reader_uids[k] = -1
	for uid in _plug_order():
		if _reader_uids.has(uid):
			continue
		var free := _reader_uids.find(-1)
		if free >= 0:
			_reader_uids[free] = uid
	return _reader_uids.duplicate()

## Wo ein gesteckter Stempel steckt: Leser 0..READERS-1 oder -1.
func reader_of(uid: int) -> int:
	return readers().find(uid)

## Leser k: {uid, tint, cells, turns, word, charges, charges_max, active, pinned, discharge, deny};
## leer: uid -1. discharge ist immer falsch (Entladen gehört dem ENTLADER).
func reader_state(k: int) -> Dictionary:
	var uid := readers()[k] if k >= 0 and k < READERS else -1
	var pack := run.pack_by_uid(uid) if run != null and uid >= 0 else null
	var deny_now := 0.0
	if pack == null:
		return {"uid": -1, "discharge": false, "deny": deny_now}
	var turns := 0
	var pinned := false
	if active_uid() == uid:
		turns = int(_held["turns"])
	else:
		var index := _laid_index(uid)
		if index >= 0:
			turns = int(_laid[index]["turns"])
			pinned = String(_laid[index]["seat"]) != SEAT_READER
		elif not _cer.is_empty():
			pinned = true
	return {"uid": uid, "tint": StampStick.tint_of(pack), "cells": StampStick.cells_of(pack, turns),
		"turns": turns, "word": StampStick.word_of(pack), "charges": pack.charges,
		"charges_max": pack.charges_max, "active": active_uid() == uid, "pinned": pinned,
		"discharge": false, "deny": deny_now}

## Der Leser unter dem Pixel: Fenster, Lippe oder Stummel (-1 = keiner).
func reader_at(pixel: Vector2) -> int:
	for k in READERS:
		if reader_rect(k).has_point(pixel) or stub_rect(k).has_point(pixel):
			return k
	return -1

## Steck-Reihenfolge: jede reservierte uid einmal, in der Folge des Steckens.
func _plug_order() -> Array[int]:
	var reserved := reserved_uids()
	var out: Array[int] = []
	for uid in _order:
		if reserved.has(uid) and not out.has(uid):
			out.append(uid)
	for uid in reserved:
		if not out.has(uid):
			out.append(uid)
	return out

## Der Stempel in der Hand fliegt heim.
func drop_held() -> bool:
	if _held.is_empty():
		return false
	var uid := int(_held["uid"])
	_held = {}
	_refresh()
	card_returned.emit(uid)
	plan_changed.emit()
	return true

## Der angedockte Stempel index fliegt heim.
func return_laid_at(index: int) -> bool:
	if index < 0 or index >= _laid.size() or not _cer.is_empty():
		return false
	var uid := int(_laid[index]["uid"])
	_laid.remove_at(index)
	_refresh()
	card_returned.emit(uid)
	plan_changed.emit()
	return true

func held_pack() -> Pack:
	if run == null or _held.is_empty():
		return null
	return run.pack_by_uid(int(_held["uid"]))

## Alle uids, die die Bank hält (Hand, angedockt, in der Zeremonie).
func reserved_uids() -> Array[int]:
	var out: Array[int] = []
	if not _held.is_empty():
		out.append(int(_held["uid"]))
	for entry in laid():
		out.append(int(entry["uid"]))
	return out

## Die angedockten Stempel: [{uid, seat, col, row, cell, turns, cells, die, slot}] (slot = Platz
## in der Dock-Reihenfolge). Während der Zeremonie stehen sie, wie sie lagen.
func laid() -> Array[Dictionary]:
	var source: Array = _cer.get("laid", _laid) if not _cer.is_empty() else _laid
	var out: Array[Dictionary] = []
	for i in source.size():
		var entry: Dictionary = (source[i] as Dictionary).duplicate()
		entry["slot"] = i
		out.append(entry)
	return out

## Der Stempel in der Hand: {uid, col, row, cell, turns, cells, valid, over, pixel, reason};
## over = "board", "soul" oder "" (dann folgt er dem Zeiger). {} = leere Hand.
func held() -> Dictionary:
	if _held.is_empty():
		return {}
	var pack := held_pack()
	var out := {"uid": int(_held["uid"]), "col": -1, "row": -1, "cell": int(_held["cell"]),
		"turns": int(_held["turns"]), "cells": [] as Array[Vector2i], "valid": false, "over": "",
		"pixel": _pointer, "reason": ""}
	if pack == null:
		return out
	var target := _target_at(_pointer, pack)
	for key in target:
		out[key] = target[key]
	return out

## Wohin der Stempel in der Hand bei pixel ginge.
func _target_at(pixel: Vector2, pack: Pack) -> Dictionary:
	if pack.targets_die():
		var slot := _soul_col_at(pixel)
		if slot < 0:
			return {}
		var reason := ""
		if not _die_exists(slot):
			reason = "soul_needs_die"
		elif _soul_on(slot) >= 0:
			reason = "soul_twice"
		return {"over": "soul", "col": slot, "valid": reason == "", "reason": reason,
			"cells": [Vector2i(slot, -1)] as Array[Vector2i]}
	var hit := cell_at(pixel)
	if hit.is_empty():
		return {}
	var at := Vector2i(int(hit["die"]), DieNet.LINE.find(int(hit["face"])))
	if pack.is_catalyst() or pack.stamp == null:
		return {"over": "board", "col": at.x, "row": at.y, "valid": false, "reason": "board_catalyst",
			"cells": [at] as Array[Vector2i]}
	var lay := {"col": at.x, "row": at.y, "cell": int(_held["cell"]), "turns": int(_held["turns"])}
	var cells := _lay_cells(pack.stamp, lay)
	var reason := ""
	if cells.is_empty():
		reason = "placement"
		cells = _raw_cells(pack.stamp, lay)
	else:
		for field in cells:
			if not _die_exists(field.x):
				reason = "placement"
	return {"over": "board", "col": at.x, "row": at.y, "cells": cells, "valid": reason == "",
		"reason": reason}

## Die Spalte, über deren Fassung oder Bucht pixel liegt (-1 = keine).
func _soul_col_at(pixel: Vector2) -> int:
	for slot in BLOCK:
		if socket_rect(slot).has_point(pixel) or bay_rect(slot).has_point(pixel):
			return slot
	return -1

## Der Laid-Eintrag einer Seele auf Sitz slot (-1 = keiner).
func _soul_on(slot: int) -> int:
	for i in _laid.size():
		if String(_laid[i]["seat"]) == GameRun.PRESS_SEAT_SOUL and int(_laid[i]["die"]) == slot:
			return i
	return -1

## Meldet die Stempel des ENTLADERS (leer = keiner); sie hängen hinter den Plan der Bank.
func set_discharge_uids(uids: Array) -> void:
	var fresh: Array[int] = []
	for uid in uids:
		if int(uid) >= 0:
			fresh.append(int(uid))
	if fresh == discharge_uids:
		return
	discharge_uids = fresh
	_refresh()
	plan_changed.emit()

## Der gesteckte Stempel unter pixel - sein Abdruck auf dem Brett, seine Fassung oder sein Leser:
## {index, cell} (-1 = keiner; index in _laid).
func laid_at(pixel: Vector2) -> Dictionary:
	var board_hit := cell_at(pixel)
	var board_at := Vector2i(-9, -9)
	if not board_hit.is_empty():
		board_at = Vector2i(int(board_hit["die"]), DieNet.LINE.find(int(board_hit["face"])))
	for i in _laid.size():
		var entry := _laid[i]
		var seat := String(entry["seat"])
		var cells: Array = entry["cells"]
		if seat == GameRun.PRESS_SEAT_BOARD and cells.has(board_at):
			return {"index": i, "cell": cells.find(board_at)}
		if seat == GameRun.PRESS_SEAT_SOUL and soul_rect(int(entry["die"])).has_point(pixel):
			return {"index": i, "cell": 0}
	return {"index": -1, "cell": 0}

## Dockt den Stempel in der Hand dort, wo der Zeiger steht. false = ungültig (blinkt rot).
func dock_held() -> bool:
	if _held.is_empty() or not _cer.is_empty():
		return false
	var h := held()
	if String(h["over"]) == "":
		return false
	if not bool(h["valid"]):
		deny(String(h["reason"]))
		return false
	var uid := int(h["uid"])
	var entry := {"uid": uid, "col": int(h["col"]), "row": int(h["row"]), "cell": int(h["cell"]),
		"turns": int(h["turns"]), "cells": h["cells"], "die": -1, "ids": []}
	match String(h["over"]):
		"board":
			entry["seat"] = GameRun.PRESS_SEAT_BOARD
			entry["ids"] = _ids_at(_columns_of(h["cells"]))
		"soul":
			entry["seat"] = GameRun.PRESS_SEAT_SOUL
			entry["die"] = int(h["col"])
			entry["col"] = -1
			entry["row"] = -1
			entry["ids"] = _ids_at([int(h["col"])])
	_laid.append(entry)
	_held = {}
	_deny_left = 0.0
	_refresh()
	docked.emit(uid)
	plan_changed.emit()
	return true

## Nimmt den angedockten Stempel index zurück in die Hand (die geklickte Zelle wird der Griff).
func lift(index: int, grip := 0) -> bool:
	if index < 0 or index >= _laid.size() or not _cer.is_empty() or not _held.is_empty():
		return false
	var entry := _laid[index]
	_laid.remove_at(index)
	var cell := int(entry["cell"])
	if String(entry["seat"]) != GameRun.PRESS_SEAT_SOUL and not (entry["cells"] as Array).is_empty():
		cell = clampi(grip, 0, (entry["cells"] as Array).size() - 1)
	_held = {"uid": int(entry["uid"]), "cell": cell, "turns": int(entry["turns"])}
	_refresh()
	plan_changed.emit()
	return true

## Weist eine Geste ab: Grund für den INFO-SCHIRM, rotes Blinken an Dock und Stempel.
func deny(reason: String) -> void:
	_deny = reason
	_deny_left = DENY_TIME
	set_process(true)
	queue_redraw()

func deny_reason() -> String:
	return _deny if _deny_left > 0.0 else ""

## Stempelungen je Dock-Stempel (Dock-Reihenfolge).
func discharge_counts() -> Array[int]:
	var out: Array[int] = []
	for entry in plan():
		if String(entry["seat"]) != GameRun.PRESS_SEAT_DOCK or run == null:
			continue
		var pack := run.pack_by_uid(int(entry["uid"]))
		if pack != null and not pack.is_catalyst():
			out.append(run.discharge_shots(pack))
	return out

func discharge_count() -> int:
	var sum := 0
	for n in discharge_counts():
		sum += n
	return sum

func discharge_cost() -> int:
	return run.discharge_cost(plan()) if run != null else 0

## „Entlader: n Stempel · k zufällig im Block · m Energie“.
func dock_line() -> String:
	var counts := discharge_counts()
	if counts.is_empty():
		return DOCK_EMPTY
	return DOCK_LINE % [counts.size(), discharge_count(), discharge_cost()]

## Entlädt die Zeremonie gerade (blinde Schläge des ENTLADERS)?
func discharging() -> bool:
	if not _cer.is_empty():
		return bool(_cer.get("blind", false))
	return false

## „PRÄGEN“, mit mehr als einer Prägung je Runde „PRÄGEN 1/2“ (Zweite Prägung, Probelauf).
func press_title() -> String:
	if run == null:
		return PRESS_TEXT
	var limit := run.press_limit()
	if limit <= 1 or limit >= GameRun.UNLIMITED_PRESSES:
		return PRESS_TEXT
	return PRESS_COUNT_TEXT % [mini(run.presses_this_round + 1, limit), limit]

## Die Zelle des Stempels, die unter dem Zeiger liegt: die der Mitte nächste.
static func _grip(stamp: BossStamp) -> int:
	if stamp == null or stamp.size() == 0:
		return 0
	var offs := stamp.base_offsets()
	var low := Vector2(1e9, 1e9)
	var high := Vector2(-1e9, -1e9)
	for at in offs:
		low = low.min(Vector2(at))
		high = high.max(Vector2(at))
	var mid := (low + high) * 0.5
	var best := 0
	for i in offs.size():
		if Vector2(offs[i]).distance_to(mid) < Vector2(offs[best]).distance_to(mid) - 0.001:
			best = i
	return best

var _ghost_key := ""

func _die_exists(slot: int) -> bool:
	return (run != null and _row >= 0 and slot >= 0 and slot < BLOCK
		and _row * BLOCK + slot < run.owned_pool.size())

## Der Zeiger über der Bank (Display-Pixel).
func hover_at(pixel: Vector2) -> void:
	var hit := cell_at(pixel)
	var die := int(hit.get("die", die_at(pixel)))
	var face := int(hit.get("face", -1))
	var moved := pixel != _pointer
	_pointer = pixel
	if die != _hover_die or face != _hover_face:
		_hover_die = die
		_hover_face = face
		moved = true
	if moved and not _held.is_empty():
		_follow_ghost()
	_follow_focus()
	_follow_link()

## Die Matrix-Zelle unter dem Zeiger bzw. die der überfahrenen Platte.
func _follow_link() -> void:
	var seat := -1
	var digit := -1
	var from_matrix := false
	if _cer.is_empty() and matrix_row() == _row:
		var hit := matrix_cell_at(_pointer)
		if not hit.is_empty():
			seat = int(hit["die"])
			digit = int(hit["digit"])
			from_matrix = true
		elif _hover_face >= 0 and _hover_die >= 0 and _hover_die < _shown.size() \
				and _shown[_hover_die] != null:
			seat = _hover_die
			digit = absi(int((_shown[_hover_die] as DieDefinition).faces[_hover_face])) % 10
	_set_link(seat, digit, from_matrix)

func _set_link(seat: int, digit: int, from_matrix: bool) -> void:
	if seat == _link_seat and digit == _link_digit and from_matrix == _link_from_matrix:
		return
	_link_seat = seat
	_link_digit = digit
	_link_from_matrix = from_matrix
	_sync_matrix()

## Löst die Verbindung (der Zeiger ist fort), ohne den Stempel in der Hand zu bewegen.
func clear_link() -> void:
	_set_link(-1, -1, false)

## Die Matrix-Zelle unter einem Display-Pixel: {die, digit}; {} = keine.
func matrix_cell_at(pixel: Vector2) -> Dictionary:
	var rect := matrix_rect()
	if not rect.has_point(pixel):
		return {}
	var seat := _matrix.die_at(pixel - rect.position)
	var digit := _matrix.digit_at(pixel - rect.position)
	if seat < 0 or digit < 0 or not _die_exists(seat):
		return {}
	return {"die": seat, "digit": digit}

## Die Seiten der Spalte slot, die die überfahrene Matrix-Zelle meint.
func linked_faces(slot: int) -> Array[int]:
	var out: Array[int] = []
	if not _link_from_matrix or slot != _link_seat or slot >= _shown.size() or _shown[slot] == null:
		return out
	var def := _shown[slot] as DieDefinition
	for face in def.faces.size():
		if absi(int(def.faces[face])) % 10 == _link_digit:
			out.append(face)
	return out

## Fährt der Zeiger über einen gehefteten Stempel, zeigt die Vorschau nur ihn.
func _follow_focus() -> void:
	var focus := -1
	if _held.is_empty() and _cer.is_empty():
		var on := laid_at(_pointer)
		var index := int(on["index"])
		if index >= 0 and String(_laid[index]["seat"]) == GameRun.PRESS_SEAT_BOARD:
			focus = int(_laid[index]["uid"])
	if focus != _focus_uid:
		_focus_uid = focus
		_refresh()

func focus_uid() -> int:
	return _focus_uid

## Der Zeiger über einer Netz-Zelle (Sitz im Block, Seite; -1 = keine) — für Tests ohne Pixel.
func hover_cell(die_slot: int, face: int) -> void:
	if not _die_exists(die_slot):
		hover_at(Vector2(-1e9, -1e9))
		return
	var rect := net_rect(die_slot) if face < 0 else net_cell_rect(die_slot, face)
	hover_at(rect.get_center())

## Der Geist des aktiven Stempels wechselte die Lage: die Vorschau rechnet neu.
func _follow_ghost() -> void:
	var h := held()
	var key := "%s|%s|%s|%s|%s" % [h.get("over", ""), h.get("col", -1), h.get("row", -1),
		h.get("turns", 0), h.get("valid", false)]
	if key != _ghost_key:
		_ghost_key = key
		_refresh()
	queue_redraw()

func pointer() -> Vector2:
	return _pointer

## Dreht den Stempel in der Hand (dir 1 = im Uhrzeigersinn) um seine Griffzelle.
func rotate(dir := 1) -> void:
	if not can_rotate():
		return
	_held["turns"] = posmod(int(_held["turns"]) + dir, 4)
	_follow_ghost()
	plan_changed.emit()

static func _lay_cells(stamp: BossStamp, lay: Dictionary) -> Array[Vector2i]:
	return stamp.board_cells(int(lay["col"]), int(lay["row"]), int(lay["cell"]), int(lay["turns"]))

## Die Felder einer Lage, die auf dem Brett liegen, auch wenn sie über den Rand ragt.
static func _raw_cells(stamp: BossStamp, lay: Dictionary) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var offs := stamp.offsets(int(lay["turns"]))
	var cell := int(lay["cell"])
	if cell < 0 or cell >= offs.size():
		return out
	var anchor := Vector2i(int(lay["col"]), int(lay["row"])) - offs[cell]
	for off in offs:
		if BossStamp.on_board(anchor + off):
			out.append(anchor + off)
	return out

func _ids_at(cols: Array) -> Array:
	var booked := _booked()
	var out := []
	for col in cols:
		var def: Variant = booked[col] if col >= 0 and col < booked.size() else null
		out.append((def as DieDefinition).get_instance_id() if def != null else 0)
	return out

static func _columns_of(cells: Array) -> Array:
	var out := []
	for at: Vector2i in cells:
		if at.x >= 0 and not out.has(at.x):
			out.append(at.x)
	out.sort()
	return out

## Nach pool_changed: liegt unter einem angedockten Stempel ein anderer Würfel (Tausch im Block),
## fliegt er heim.
func check_pins() -> void:
	if run == null or _row < 0 or not _cer.is_empty():
		return
	var gone: Array[int] = []
	for i in range(_laid.size() - 1, -1, -1):
		var entry := _laid[i]
		var ids: Array = entry.get("ids", [])
		if ids.is_empty():
			continue
		var soul := String(entry["seat"]) == GameRun.PRESS_SEAT_SOUL
		var cols: Array = [int(entry["die"])] if soul else _columns_of(entry["cells"])
		if _ids_at(cols) != ids:
			gone.append(int(entry["uid"]))
			_laid.remove_at(i)
	_refresh()
	for uid in gone:
		card_returned.emit(uid)
	if not gone.is_empty():
		plan_changed.emit()

## Der WÜRFEL-GEIST einer Seelen-Karte in der Hand: {die, essence, tint, hover}; {} = keiner.
func soul_ghost() -> Dictionary:
	var pack := held_pack()
	if pack == null or not pack.targets_die():
		return {}
	var h := held()
	if String(h["over"]) != "soul" or not bool(h["valid"]):
		return {}
	return {"slice": -1, "die": int(h["col"]), "essence": pack.essence_id,
		"tint": StampShapeView.soul_glow(pack.essence_id), "hover": true}

## Seelen-Tausch am Sitz slot: {old, fresh, replaces}; fresh "" = keine Seele kommt.
func soul_compare(slot: int) -> Dictionary:
	var booked: Array = _booked() if run != null and _row >= 0 else []
	var def: DieDefinition = booked[slot] if slot >= 0 and slot < booked.size() else null
	var old := def.essence_id if def != null else ""
	var fresh := ""
	var on := _soul_on(slot)
	if on >= 0 and run != null:
		var pack := run.pack_by_uid(int(_laid[on]["uid"]))
		fresh = pack.essence_id if pack != null else ""
	var g := soul_ghost()
	if not g.is_empty() and int(g["die"]) == slot:
		fresh = String(g["essence"])
	var replaces := ""
	if fresh != "" and old != "" and old != fresh:
		var essence := Essence.by_id(old)
		replaces = SOUL_REPLACES % (essence.display_name if essence != null else old)
	return {"old": old, "fresh": fresh, "replaces": replaces}

## Der Plan im Sitz-Format: Brett (Dock-Reihenfolge), Seelen, Erdungsklemme, dann die Stempel
## des ENTLADERS; slice = Platz im Plan.
func plan() -> Array:
	var out: Array = []
	for seat: String in [GameRun.PRESS_SEAT_BOARD, GameRun.PRESS_SEAT_SOUL, GameRun.PRESS_SEAT_DOCK]:
		for entry in _laid:
			if String(entry["seat"]) != seat:
				continue
			var item := {"uid": int(entry["uid"]), "seat": seat, "slice": out.size(),
				"mode": GameRun.PRESS_BLIND if seat == GameRun.PRESS_SEAT_DOCK else GameRun.PRESS_PRECISE,
				"col": -1, "row": -1, "cell": 0, "turns": 0, "die": -1}
			if seat == GameRun.PRESS_SEAT_BOARD:
				item["col"] = int(entry["col"])
				item["row"] = int(entry["row"])
				item["cell"] = int(entry["cell"])
				item["turns"] = int(entry["turns"])
			elif seat == GameRun.PRESS_SEAT_SOUL:
				item["die"] = _row * BLOCK + int(entry["die"])
			out.append(item)
	for uid in discharge_uids:
		out.append({"uid": uid, "seat": GameRun.PRESS_SEAT_DOCK, "slice": out.size(),
			"mode": GameRun.PRESS_BLIND, "col": -1, "row": -1, "cell": 0, "turns": 0, "die": -1})
	return out

func plan_error() -> String:
	if run == null:
		return "row"
	return run.press_plan_error(plan(), _row)

func error_text() -> String:
	return String(ERROR_TEXTS.get(plan_error(), ""))

func plan_ready() -> bool:
	return not plan().is_empty() and plan_error() == ""

# --- ENDZIFFER und ANZEIGE -----------------------------------------------------------------

func set_digits(on: bool) -> void:
	if on == _digits:
		return
	_digits = on
	queue_redraw()
	digits_changed.emit(on)

func digits_only() -> bool:
	return _digits

## Eine Kopie, deren Seiten nur ihre Endziffer tragen (für die Platten des Bretts).
static func digit_copy(def: DieDefinition) -> DieDefinition:
	if def == null:
		return null
	var out := def.instantiate()
	for face in out.faces.size():
		out.faces[face] = absi(int(out.faces[face])) % 10
	return out

func show_digits_info() -> void:
	show_text_info({"title": DIGITS_TITLE, "sub": DIGITS_SUB_ON if _digits else DIGITS_SUB_OFF,
		"sub_tint": TOGGLE_ON if _digits else MUTED, "body": DIGITS_BODY})

## Dreht der Rechtsklick gerade einen Stempel (Stempel-Karte in der Hand, keine Zeremonie)?
func can_rotate() -> bool:
	var pack := held_pack()
	return (pack != null and pack.stamp != null and pack.stamp.size() > 1 and not pack.targets_die()
		and _cer.is_empty())

## Das Feld, über dem der Rechtsklick dreht: das Brett samt Saum.
func rotate_rect() -> Rect2:
	var board := board_rect()
	if board.size.x <= 0.0:
		return Rect2()
	return board.grow(cell_size() * 0.25)

func shown_dice() -> Array:
	return _shown.duplicate()

func _booked() -> Array:
	var out: Array = []
	for slot in BLOCK:
		out.append(run.owned_pool[_row * BLOCK + slot] if _die_exists(slot) else null)
	return out

## Das ERGEBNIS der angedockten Stempel (Brett und Seelen; das Dock würfelt erst beim Prägen).
func _preview() -> Array:
	var shots := plan()
	if _focus_uid >= 0:
		shots = shots.filter(func(e: Dictionary) -> bool: return int(e["uid"]) == _focus_uid)
	var h := held()
	if String(h.get("over", "")) == "board" and bool(h["valid"]):
		shots.append({"uid": int(h["uid"]), "seat": GameRun.PRESS_SEAT_BOARD, "slice": shots.size(),
			"mode": GameRun.PRESS_PRECISE, "col": int(h["col"]), "row": int(h["row"]),
			"cell": int(h["cell"]), "turns": int(h["turns"]), "die": -1})
	var dice: Array = run.press_preview(shots, _row)["dice"]
	var out: Array = []
	for slot in BLOCK:
		out.append(dice[slot] if slot < dice.size() else null)
	return out

static func _differs(a: DieDefinition, b: DieDefinition, face: int) -> bool:
	return (a.faces[face] != b.faces[face] or a.materials[face] != b.materials[face]
		or a.levels[face] != b.levels[face] or a.runes[face] != b.runes[face]
		or a.second_runes[face] != b.second_runes[face])

static func _signature(def: DieDefinition) -> String:
	if def == null:
		return "-"
	return var_to_str([def.faces, def.materials, def.levels, def.runes, def.second_runes,
		def.third_runes, def.essence_id])

func _refresh() -> void:
	_changed.clear()
	_soul_changed.clear()
	if run == null or _row < 0:
		_shown = []
		for slot in BLOCK:
			_shown.append(null)
	elif not _cer.is_empty():
		_shown = (_cer["dice"] as Array).duplicate()
	else:
		_shown = _preview()
		var booked := _booked()
		for slot in BLOCK:
			if _shown[slot] == null or booked[slot] == null:
				continue
			var faces: Array = []
			for face in 6:
				if _differs(_shown[slot], booked[slot], face):
					faces.append(face)
			if not faces.is_empty():
				_changed[slot] = faces
			if (_shown[slot] as DieDefinition).essence_id != (booked[slot] as DieDefinition).essence_id:
				_soul_changed[slot] = true
	_follow_link()
	_sync_matrix()
	queue_redraw()

## Die Matrix zeigt den überfahrenen Block des Vorrats, sonst den der Bank.
func peek_block(row: int) -> void:
	if row == _peek_row:
		return
	_peek_row = row
	_follow_link()
	_sync_matrix()

func matrix_row() -> int:
	if _peek_row >= 0 and _peek_row != _row and run != null and _cer.is_empty() \
			and _peek_row * BLOCK < run.owned_pool.size():
		return _peek_row
	return _row

func _sync_matrix() -> void:
	var row := matrix_row()
	if row == _row:
		_matrix.show_block(_shown, _link_digit, -1, null, _link_seat, maxi(_row, 0) * BLOCK + 1)
		return
	var dice: Array = []
	for slot in BLOCK:
		var index := row * BLOCK + slot
		dice.append(run.owned_pool[index] if index < run.owned_pool.size() else null)
	_matrix.show_block(dice, -1, -1, null, -1, row * BLOCK + 1)

# --- MELDUNG je Spalte ---------------------------------------------------------------------

## Was die Platten der Spalte slot zeigen sollen: der gezeigte Würfel (Zeremonie > ERGEBNIS >
## gebucht), geänderte Seiten, je angedocktem Brett-Stempel {slot, tint, faces} (die Seiten unter
## ihm), Schlag-Blitze {face: Anteil}, die Seelen-Vorschau, ghost {faces, valid, tint} = der
## aktive Stempel unter dem Zeiger, linked = die Seiten der überfahrenen Matrix-Zelle. {} ohne Block.
func bay_state(slot: int) -> Dictionary:
	if slot < 0 or slot >= BLOCK or _row < 0 or run == null:
		return {}
	var out := {"slot": slot, "index": _row * BLOCK + slot, "exists": _die_exists(slot),
		"die": _shown[slot] if slot < _shown.size() else null,
		"changed": (_changed.get(slot, []) as Array).duplicate(), "ghost": {}, "pins": [],
		"flash": {}, "discharge": discharging(), "soul_changed": _soul_changed.has(slot),
		"soul_ghost": {}, "soul_pin": {}, "digits": _digits, "linked": linked_faces(slot)}
	if not _cer.is_empty():
		for key: String in _flash:
			var parts := key.split(":")
			if int(parts[0]) == slot:
				out["flash"][int(parts[1])] = clampf(float(_flash[key]), 0.0, 1.0)
		return out
	for entry in laid():
		var pack := run.pack_by_uid(int(entry["uid"]))
		if pack == null or (_focus_uid >= 0 and int(entry["uid"]) != _focus_uid):
			continue
		var seat := String(entry["seat"])
		if seat == GameRun.PRESS_SEAT_SOUL and int(entry["die"]) == slot:
			out["soul_pin"] = {"slice": int(entry["slot"]), "essence": pack.essence_id,
				"tint": StampShapeView.soul_glow(pack.essence_id)}
		elif seat == GameRun.PRESS_SEAT_BOARD:
			var faces := _faces_in(entry["cells"], slot)
			if not faces.is_empty():
				out["pins"].append({"slice": int(entry["slot"]), "tint": StampStoreView.pack_tint(pack),
					"faces": faces})
	var sg := soul_ghost()
	if not sg.is_empty() and int(sg["die"]) == slot:
		out["soul_ghost"] = {"essence": sg["essence"], "tint": sg["tint"]}
	var h := held()
	if String(h.get("over", "")) == "board":
		var faces := _faces_in(h["cells"], slot)
		var pack := held_pack()
		if not faces.is_empty() and pack != null:
			out["ghost"] = {"faces": faces, "valid": bool(h["valid"]), "hover": false,
				"tint": StampStoreView.pack_tint(pack)}
	return out

## Die Seite (col, row) des Bretts: {face, die, value, changed, under}; under = Tönung des
## angedockten Stempels darüber (null = keiner).
func face_state(col: int, row: int) -> Dictionary:
	if row < 0 or row >= DieNet.LINE.size():
		return {}
	var face := int(DieNet.LINE[row])
	var state := bay_state(col)
	if state.is_empty():
		return {}
	var def: DieDefinition = state["die"]
	var under: Variant = null
	for pin: Dictionary in state["pins"]:
		if (pin["faces"] as Array).has(face):
			under = pin["tint"]
	return {"face": face, "die": def, "value": def.faces[face] if def != null else 0,
		"changed": (state["changed"] as Array).has(face), "under": under}

static func _faces_in(cells: Array, slot: int) -> Array[int]:
	var out: Array[int] = []
	for at: Vector2i in cells:
		if at.x == slot and at.y >= 0:
			out.append(int(DieNet.LINE[at.y]))
	return out

# --- ZEREMONIE ----------------------------------------------------------------------------

## Merkt den Stand vor der Buchung und meldet PRÄGEN; gebucht wird in scene_root.
func request_press() -> bool:
	if not plan_ready() or not _cer.is_empty():
		if _cer.is_empty() and not plan().is_empty():
			deny(plan_error())
		return false
	_before = []
	for def: Variant in _booked():
		_before.append((def as DieDefinition).instantiate() if def != null else null)
	_press_stamps.clear()
	for entry: Dictionary in plan():
		var pack := run.pack_by_uid(int(entry["uid"]))
		if pack != null and pack.stamp != null and not pack.targets_die():
			_press_stamps[int(entry["slice"])] = pack.stamp
	_press_terms = run.card_stamp_terms()
	press_requested.emit()
	return true

## Läßt die Stempelungen aus press_cards nacheinander einschlagen; der Lauf ist schon gebucht,
## die Anzeige hält den alten Stand bis zum Einschlag, die Stempel bleiben bis zum Ende liegen.
## done läuft am Ende (auch nach skip).
func play_steps(steps: Array, done: Callable = Callable()) -> void:
	var dice: Array = _before
	if dice.size() != BLOCK:
		dice = []
		for def: Variant in _booked():
			dice.append((def as DieDefinition).instantiate() if def != null else null)
	var blind := 0
	for step: Dictionary in steps:
		if String(step.get("mode", "")) == GameRun.PRESS_BLIND:
			blind += 1
	_hover_die = -1
	_hover_face = -1
	var kept: Array = _laid.duplicate(true)
	_laid.clear()
	_cer = {"steps": steps.duplicate(), "laid": kept, "index": 0, "time": 0.0, "next": 0.0, "done": done,
		"dice": dice, "blind": blind > 0, "blind_step": minf(BLIND_STEP_MAX, BLIND_BUDGET / float(maxi(blind, 1)))}
	_before = []
	plan_changed.emit()
	if steps.is_empty():
		_finish()
		return
	set_process(true)
	_refresh()

func ceremony_running() -> bool:
	return not _cer.is_empty()

func ceremony_progress() -> Vector2i:
	if _cer.is_empty():
		return Vector2i.ZERO
	return Vector2i(int(_cer["index"]), (_cer["steps"] as Array).size())

## Springt ans Ende: der gebuchte Stand steht.
func skip() -> void:
	if not _cer.is_empty():
		_finish()

func _finish() -> void:
	var done: Callable = _cer.get("done", Callable())
	_cer = {}
	_flash.clear()
	_dock_flash = 0.0
	_press_stamps.clear()
	_refresh()
	set_process(_deny_left > 0.0)
	plan_changed.emit()
	if done.is_valid():
		done.call()

func _impact(step: Dictionary) -> void:
	var dice: Array = _cer["dice"]
	var from := int(step.get("slice", -1))
	var stamp: BossStamp = _press_stamps.get(from)
	var essence := String(step.get("essence", ""))
	if String(step.get("mode", "")) == GameRun.PRESS_BLIND:
		_dock_flash = 1.0
	if essence != "":
		var slot := int(step.get("die", -1)) - _row * BLOCK
		if slot >= 0 and slot < dice.size() and dice[slot] != null:
			CardStamping.apply_essence(dice[slot], essence)
			soul_struck.emit(slot, essence)
	elif stamp != null and int(step.get("col", -1)) >= 0:
		CardStamping.apply_board(dice, stamp, int(step["col"]), int(step["row"]), int(step["cell"]),
			int(step["turns"]), _press_terms)
	for hit: Dictionary in step.get("touched", []):
		_flash["%d:%d" % [int(hit["slot"]), int(hit["face"])]] = 1.0
		struck.emit(int(hit["slot"]), int(hit["face"]))
	_refresh()

func _process(delta: float) -> void:
	if _deny_left > 0.0:
		_deny_left = maxf(0.0, _deny_left - delta)
		queue_redraw()
	for key in _flash.keys():
		_flash[key] = float(_flash[key]) - delta / FLASH_TIME
		if float(_flash[key]) <= 0.0:
			_flash.erase(key)
	_dock_flash = maxf(0.0, _dock_flash - delta / FLASH_TIME)
	if _cer.is_empty():
		set_process(not _flash.is_empty() or _deny_left > 0.0)
		return
	_cer["time"] = float(_cer["time"]) + delta
	var steps: Array = _cer["steps"]
	while int(_cer["index"]) < steps.size() and float(_cer["time"]) >= float(_cer["next"]):
		var step: Dictionary = steps[int(_cer["index"])]
		_cer["index"] = int(_cer["index"]) + 1
		var blind := String(step.get("mode", "")) == GameRun.PRESS_BLIND
		_cer["next"] = float(_cer["next"]) + (float(_cer["blind_step"]) if blind else PRECISE_STEP)
		_impact(step)
	if int(_cer["index"]) >= steps.size() and float(_cer["time"]) >= float(_cer["next"]) + LINGER:
		_finish()
		return
	queue_redraw()

## Gesamtdauer einer Zeremonie (für Tests und den Aufrufer).
static func ceremony_time(steps: Array) -> float:
	var blind := 0
	for step: Dictionary in steps:
		if String(step.get("mode", "")) == GameRun.PRESS_BLIND:
			blind += 1
	var beat := minf(BLIND_STEP_MAX, BLIND_BUDGET / float(maxi(blind, 1)))
	return float(blind) * beat + float(steps.size() - blind) * PRECISE_STEP + LINGER

# --- EINGABE ------------------------------------------------------------------------------

## Die Brett-Zelle unter einem Display-Pixel: {die = Spalte, face}; {} = keine.
func cell_at(pixel: Vector2) -> Dictionary:
	var cell := cell_size()
	if cell <= 0.0:
		return {}
	for slot in BLOCK:
		var net := net_rect(slot)
		if not net.has_point(pixel) or not _die_exists(slot):
			continue
		var row := clampi(int(floorf((pixel.y - net.position.y) / cell)), 0, DieNet.LINE.size() - 1)
		return {"die": slot, "face": int(DieNet.LINE[row])}
	return {}

## Was unter einem Display-Pixel liegt: {kind: stamp/net/bay/dock/press/digits, index, face}.
func hit_at(pixel: Vector2) -> Dictionary:
	var reader := reader_at(pixel)
	if reader >= 0:
		return {"kind": "reader", "index": reader, "uid": int(reader_state(reader)["uid"])}
	var on := laid_at(pixel)
	if int(on["index"]) >= 0:
		return {"kind": "stamp", "index": int(on["index"]), "cell": int(on["cell"])}
	var hit := cell_at(pixel)
	if not hit.is_empty():
		return {"kind": "net", "index": int(hit["die"]), "face": int(hit["face"])}
	var bay := die_at(pixel)
	if bay >= 0:
		return {"kind": "bay", "index": bay, "face": -1}
	if press_rect().has_point(pixel):
		return {"kind": "press", "index": 0}
	if digits_rect().has_point(pixel):
		return {"kind": "digits", "index": 0}
	return {}

## Die Spalte unter dem Pixel (Fassung, Brett oder Schild) mit einem Würfel darin (-1 = keine).
func soul_col_at(pixel: Vector2) -> int:
	for slot in BLOCK:
		if _die_exists(slot) and (bay_rect(slot).has_point(pixel) or socket_rect(slot).has_point(pixel)):
			return slot
	return -1

## Ein Linksklick (Display-Pixel): docken, zurück in die Hand, PRÄGEN, ENDZIFFER.
func click(pixel: Vector2) -> bool:
	if not _cer.is_empty():
		skip()
		return true
	hover_at(pixel)
	var hit := hit_at(pixel)
	var kind := String(hit.get("kind", ""))
	if kind == "press":
		return request_press()
	if kind == "digits":
		set_digits(not _digits)
		return true
	if kind == "reader":
		var uid := int(hit["uid"])
		return activate(uid) if uid >= 0 else false
	if soul_pick and _held.is_empty() and kind != "stamp":
		var col := soul_col_at(pixel)
		if col >= 0:
			socket_pressed.emit(col)
			return true
	if not _held.is_empty():
		if String(held()["over"]) != "":
			dock_held()
			return true
		return false
	if kind == "stamp":
		return activate(int(_laid[int(hit["index"])]["uid"]))
	return false

## Ein Rechtsklick: über einem Leser zieht er dessen Stempel heraus (er fliegt heim); sonst dreht
## er den aktiven Stempel.
func right_click(pixel: Vector2) -> bool:
	if not _cer.is_empty():
		return false
	hover_at(pixel)
	var reader := reader_at(pixel)
	if reader >= 0:
		var uid := int(reader_state(reader)["uid"])
		return eject(uid) if uid >= 0 else false
	if not _held.is_empty() and can_rotate():
		rotate(1)
		return true
	return false

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		hover_at((event as InputEventMouseMotion).position + _origin)
	elif event is InputEventMouseButton:
		var button := event as InputEventMouseButton
		if not button.pressed:
			return
		var pixel := button.position + _origin
		match button.button_index:
			MOUSE_BUTTON_LEFT:
				if click(pixel):
					accept_event()
			MOUSE_BUTTON_RIGHT:
				if right_click(pixel):
					accept_event()
			MOUSE_BUTTON_WHEEL_UP:
				if can_rotate():
					rotate(-1)
					accept_event()
			MOUSE_BUTTON_WHEEL_DOWN:
				if can_rotate():
					rotate(1)
					accept_event()

# --- ZEICHNUNG (nur Schrift; Brett, Dock und Tasten sind Körper) -------------------------

func _local(rect: Rect2) -> Rect2:
	return Rect2(rect.position - _origin, rect.size)

func _draw() -> void:
	if _layout.is_empty():
		return
	var font := get_theme_default_font()
	_draw_keys(font)

func _draw_keys(font: Font) -> void:
	var press := press_rect()
	var ready := plan_ready()
	var title := press_title()
	var sub := error_text() if not plan().is_empty() else STEP_CARD
	if not _cer.is_empty():
		var at := ceremony_progress()
		title = RUNNING_TEXT % [at.x, at.y]
		sub = SKIP_TEXT
	elif ready:
		var cost := discharge_cost()
		sub = PRESS_READY % [_laid.size(), "Stempel", _row + 1]
		if cost > 0:
			sub = PRESS_DISCHARGE % [cost, discharge_count()]
	var accent := (VIOLET if discharging() else GOLD) if ready or not _cer.is_empty() else MUTED
	var title_px := _fit(font, title, press.size.x * 0.9, maxi(10, int(press.size.y * 0.36)))
	draw_string(font, _local(press).position + Vector2(0.0, press.size.y * 0.48), title,
		HORIZONTAL_ALIGNMENT_CENTER, press.size.x, title_px, accent)
	var sub_px := _fit(font, sub, press.size.x * 0.9, maxi(8, int(press.size.y * 0.17)))
	draw_string(font, _local(press).position + Vector2(0.0, press.size.y * 0.8), sub,
		HORIZONTAL_ALIGNMENT_CENTER, press.size.x, sub_px, INK if ready else MUTED)
	var key := digits_rect()
	var tone := TOGGLE_ON if _digits else MUTED
	var px := _fit(font, DIGITS_TEXT, key.size.x * 0.9, maxi(8, int(key.size.y * 0.36)))
	draw_string(font, _local(key).position + Vector2(0.0, key.size.y * 0.48), DIGITS_TEXT,
		HORIZONTAL_ALIGNMENT_CENTER, key.size.x, px, tone)
	var digits_sub := DIGITS_SUB_ON if _digits else DIGITS_SUB_OFF
	var digits_px := _fit(font, digits_sub, key.size.x * 0.9, maxi(8, int(key.size.y * 0.22)))
	draw_string(font, _local(key).position + Vector2(0.0, key.size.y * 0.82), digits_sub,
		HORIZONTAL_ALIGNMENT_CENTER, key.size.x, digits_px, Color(tone, 0.8))

## Größter Grad bis start, bei dem text in width paßt.
static func _fit(font: Font, text: String, width: float, start: int) -> int:
	var px := start
	while px > 8 and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > width:
		px -= 1
	return px
