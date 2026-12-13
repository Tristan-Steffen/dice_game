class_name PressBenchView
extends Control
## Die PRÄGEBANK (Plan docs/plan_karten_stempel.md, Abschnitte 6 und 9): rechts am Vorrat das
## BRETT des gewählten Blocks (Plan docs/plan_block_brett.md) - sechs Würfel als SPALTEN, je
## Spalte Fassung der Seele, sechs Seiten (Reihe r = Seite r), Nummernschild; rechts daneben die
## Tasten; darunter EIN Streifen mit der Walze (drei Scheiben samt Schalter), der Ziffern-Matrix
## und dem INFO-SCHIRM (Würfel, Seele, Seite, Karte, nächster Schritt).
## Zustand, Layout und 2D-Zeichnung des Streifens; Körper faßt sie keine an: sie MELDET Rechtecke
## und bay_state(i), gebucht wird in scene_root (press_requested → GameRun.press_cards → play_steps).
## Alle Rechtecke in Display-Pixeln.

signal plan_changed
signal press_requested
signal card_returned(uid: int)
signal slice_activated(slice: int)
## Der ENDZIFFER-Schalter rastet (nur Anzeige).
signal digits_changed(on: bool)
## Der Gruppen-Schalter kippt: GENAU (false) oder ENTLADEN (true).
signal mode_changed(blind: bool)
## Ein Schlag der Zeremonie trifft Seite face des Sitzes slot.
signal struck(slot: int, face: int)
## Eine Seelen-Karte zündet am Sitz slot (der Zünd-Moment für PressBenchBody.ignite_soul).
signal soul_struck(slot: int, essence_id: String)

const BLOCK := 6
## Maße in Einheiten u (im Spiel u = 5,042 Display-px bei 1280 × 720).
const SIDE_GAP_UNITS := 4.0
const FRAME_UNITS := 1.2
const BAY_GAP_UNITS := 1.2
const BAY_PAD_UNITS := 1.6
## Die Tasten stehen als Spalte rechts am Brett (Schalter, PRÄGEN, ORIGINAL/ERGEBNIS).
const KEYS_ROW_UNITS := 11.0
const KEYS_COLUMN_UNITS := 34.0
const MODE_KEY_SHARE := 1.2
const PRESS_KEY_SHARE := 1.6
## Das Brett: Reihen-Marken links, Fuge zwischen den Spalten, Schild = halbe Zelle.
const MARK_UNITS := 4.5
const COLUMN_GAP_UNITS := 3.0
const SOCKET_CELLS := 1.0
const PLATE_CELLS := 0.5
## So schmal darf die Matrix im Streifen höchstens werden; die Bank wächst dafür in die Breite.
const MATRIX_MIN_UNITS := 60.0
const STRIP_GAP_UNITS := 4.0
const STRIP_UNITS := 42.0
const SLICE_PAD_UNITS := 1.6
## Der Bus-Korridor über den Scheiben (im Streifen).
const BUS_UNITS := 9.0
const BUS_PITCH_UNITS := 3.2
const BUS_FOOT_UNITS := 3.0
## Die Steigleitungen links der Reihen-Marken und der Versatz paralleler Bahnen.
const RISER_UNITS := 6.0
const LANE_PITCH_UNITS := 1.6
const KEYS_MAX_UNITS := 70.0
const PART_GAP_UNITS := 4.0
## Der INFO-SCHIRM am rechten Ende des Streifens.
const INFO_UNITS := 90.0
const KEY_GAP_UNITS := 2.4
## Die Tasten-Zeile: Schalter GENAU/ENTLADEN | PRÄGEN | ORIGINAL/ERGEBNIS.
const MODE_SHARE := 0.3
const PRESS_SHARE := 0.42
## Liegende Karte 1,62 × 1,08.
const CARD_ASPECT := 1.5

const WELL := Color(0.08, 0.09, 0.13)
const BAY_RIM := Color(0.2, 0.25, 0.32)
const RIM := Color(0.3, 0.75, 0.9, 0.5)
const DRUM_FILL := Color(0.03, 0.03, 0.05)
const DRUM_RIM := Color(0.35, 0.38, 0.45)
const SWITCH_FILL := Color(0.06, 0.07, 0.1)
const INK := Color(0.89, 0.9, 0.96)
const MUTED := Color(0.55, 0.58, 0.7)
const GOLD := Color(1.0, 0.72, 0.15)
## ENTLADEN trägt die Farbe der Energie (CasinoStyle.ENERGY, hier ohne HDR).
const VIOLET := Color(0.68, 0.45, 1.0)
const TOGGLE_ON := Color(0.3, 0.85, 0.95)
const TRACE_IDLE := Color(0.16, 0.2, 0.2)
const TRACE_CLEAR := Color(0.02, 0.03, 0.035)
const BAND_ALPHA := 0.2
const LANE_OFF := "off"
const LANE_LAID := "laid"
const LANE_LIVE := "live"
const LANE_FLOOD := "flood"
const GHOST_RIM := Color("#ffcc00")
const HOVER_RIM := Color("#fff2b3")
const INVALID_RIM := Color("#ff4d4d")
const FLASH := Color(1.0, 0.97, 0.8)
## Der Geist auf den getroffenen Zellen: Füllung in der Farbe der Scheibe.
const GHOST_FILL_ALPHA := 0.26

const STEP_SOUL := "Klick auf einen Würfel · die Seele zieht ein"
const SOUL_REPLACES := "Ersetzt %s"
const PRESS_TEXT := "PRÄGEN"
const PRESS_COUNT_TEXT := "PRÄGEN %d/%d"
const DISCHARGE_TEXT := "ENTLADEN · %d Energie"
const DISCHARGE_SUB := "%s · zufällig im Block"
const MODE_PRECISE := "GENAU"
const MODE_BLIND := "ENTLADEN"
const MODE_PRECISE_SUB := "1 Ladung je Karte"
const MODE_BLIND_SUB := "alle Ladungen"
const MODE_LOCKED_SUB := "gesperrt"
const MODE_TITLE := "Genau oder Entladen"
const MODE_BODY := "Genau: je Karte 1 Ladung, du legst den Stempel. Entladen: alle Karten geben alle Ladungen ab – Ladungen² Stempel, zufällig im Block, %d Energie je Karte."
const MODE_LOCKED := " Gesperrt: Sonderkarten prägen nur genau."
const DISCHARGE_TITLE := "Entladen"
const STEP_DISCHARGE := "Bereit – ENTLADEN drücken"
const PRESS_READY := "%d %s · Block %d"
const RUNNING_TEXT := "PRÄGT %d / %d"
const SKIP_TEXT := "Klick springt ans Ende"
const DIGITS_TEXT := "ENDZIFFER"
const DIGITS_SUB_ON := "157 → 7"
const DIGITS_SUB_OFF := "ganze Zahl"
const DIGITS_TITLE := "Endziffer"
const DIGITS_BODY := "Zeigt auf dem Brett von jeder Zahl nur die letzte Ziffer – die zählt für Kombinationen. Nur Anzeige."
const STEP_CARD := "Karte aus dem Magazin wählen"
const STEP_PLACE := "Klick aufs Brett · Rechtsklick dreht"
const STEP_READY := "Bereit – PRÄGEN drücken"
const ERROR_TEXTS := {
	"row": "Erst einen Block wählen",
	"empty": "Erst eine Karte auf die Walze legen",
	"too_many": "Höchstens drei Karten",
	"slice": "Scheibe ungültig",
	"duplicate": "Karte liegt doppelt",
	"unknown_card": "Karte nicht mehr im Magazin",
	"no_charges": "Karte ohne Ladung",
	"mode": "Weg unbekannt",
	"blind_forbidden": "Sonderkarten nur genau",
	"mixed": "Alle Karten genau oder alle entladen",
	"energy": "Zu wenig Energie zum Entladen",
	"blueprint_nothing": "Blaupause braucht eine Karte davor",
	"no_stamp": "Karte ohne Stempel",
	"die": "Stempel aufs Brett heften",
	"placement": "Lage ungültig – drehen oder versetzen",
	"soul_needs_die": "Seele auf einen Würfel legen",
	"soul_precise_only": "Seelen-Karten nur genau",
	"banned": "Werkstattsperre",
	"spent": "Prägung dieser Runde verbraucht",
}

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
var _slices: Array[Dictionary] = [{}, {}, {}]
var _active := -1
var _hover_die := -1
var _hover_face := -1
var _digits := false
## Je Scheibe der Rest ihres Schlag-Pulses (1 → 0).
var _lane_flash: Array[float] = [0.0, 0.0, 0.0]
var _blind := false
var _shown: Array = []
var _changed: Dictionary = {}
## Sitze, deren Seele ERGEBNIS gegenüber dem gebuchten Stand wechselt.
var _soul_changed: Dictionary = {}
var _matrix: BlockSummaryView
var _before: Array = []
var _press_stamps: Dictionary = {}
var _press_terms: Dictionary = {}
var _cer: Dictionary = {}
var _flash: Dictionary = {}
var _hint := ""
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
	mouse_exited.connect(func() -> void: hover_cell(-1, -1))
	set_process(false)

# --- LAYOUT (rein gerechnet) --------------------------------------------------------------

## Die ganze Bank aus dem Vorrats-Rechteck: rechts am Vorrat (eine Fuge, oben bündig mit der
## Fassung des Vorrats - rise über dem Loch) das BRETT (Steigleitungen, Reihen-Marken, sechs
## Spalten zu Fassung, sechs Zellen, Steckleiste) und rechts die drei Tasten; darunter der
## Streifen: unter dem Vorrat die Matrix, unter dem Brett der Bus-Korridor und die drei
## Scheiben, rechts der INFO-SCHIRM. Die Zelle ist die Würfelkante (edge, ohne Fuge);
## edge <= 0 = aus der Höhe gerechnet. Die Bank wird höher, nie die Zelle kleiner.
static func layout(pool: Rect2, u: float, width := 0.0, edge := 0.0, rise := 0.0) -> Dictionary:
	var frame := u * FRAME_UNITS
	var pad := u * BAY_PAD_UNITS
	var keys_h := u * KEYS_ROW_UNITS
	var key_gap := u * KEY_GAP_UNITS
	var marks_w := u * MARK_UNITS
	var riser_w := u * RISER_UNITS
	var col_gap := u * COLUMN_GAP_UNITS
	var rows := BossStamp.BOARD_ROWS
	var column_cells := SOCKET_CELLS + float(rows) + PLATE_CELLS
	var cell := edge
	if cell <= 0.0:
		cell = maxf((pool.size.y + rise - frame * 2.0 - pad * 2.0) / column_cells, 1.0)
	var board_h := cell * column_cells
	var bench_h := maxf(pool.size.y + rise, board_h + frame * 2.0 + pad * 2.0)
	var board_w := cell * float(BLOCK) + col_gap * float(BLOCK - 1)
	var strip_h := u * STRIP_UNITS
	var slice_pad := u * SLICE_PAD_UNITS
	var card_h := maxf(strip_h - frame * 2.0 - slice_pad * 3.0 - u * BUS_UNITS, 1.0)
	var card_w := card_h * CARD_ASPECT
	var slice_w := card_w + slice_pad * 2.0
	var slice_h := card_h + slice_pad * 2.0
	var drum_w := slice_w * float(GameRun.PRESS_SLICES) + frame * 2.0
	var part_gap := u * PART_GAP_UNITS
	var info_w := u * INFO_UNITS
	var side_gap := u * SIDE_GAP_UNITS
	var fixed := frame * 2.0 + pad * 2.0 + riser_w + marks_w + board_w + key_gap * 2.0
	width = maxf(width, maxf(fixed + u * KEYS_COLUMN_UNITS, drum_w + part_gap + info_w))
	var bench := Rect2(pool.end.x + side_gap, pool.position.y - rise, width, bench_h)
	var top := bench.position.y + frame + pad + (bench_h - frame * 2.0 - pad * 2.0 - board_h) * 0.5
	var left := bench.position.x + frame + pad
	var board := Rect2(Vector2(left + riser_w + marks_w, top), Vector2(board_w, board_h))
	var bays: Array[Rect2] = []
	var nets: Array[Rect2] = []
	var sockets: Array[Rect2] = []
	var plates: Array[Rect2] = []
	for i in BLOCK:
		var x := board.position.x + float(i) * (cell + col_gap)
		var column := Rect2(Vector2(x, top), Vector2(cell, board_h))
		var net := Rect2(Vector2(x, top + cell * SOCKET_CELLS), Vector2(cell, cell * float(rows)))
		bays.append(column.grow_individual(col_gap * 0.5, pad, col_gap * 0.5, pad))
		nets.append(net)
		sockets.append(Rect2(column.position, Vector2(cell, cell * SOCKET_CELLS)))
		plates.append(Rect2(Vector2(x, net.end.y), Vector2(cell, cell * PLATE_CELLS)))
	var marks: Array[Rect2] = []
	for r in rows:
		marks.append(Rect2(Vector2(left + riser_w, top + cell * (SOCKET_CELLS + float(r))),
			Vector2(marks_w, cell)))
	var keys_x := board.end.x + key_gap * 2.0
	var keys_w := minf(bench.end.x - frame - pad - keys_x, u * KEYS_MAX_UNITS)
	var digits := Rect2(Vector2(keys_x, board.end.y - keys_h), Vector2(keys_w, keys_h))
	var press := Rect2(Vector2(keys_x, digits.position.y - key_gap - keys_h * PRESS_KEY_SHARE),
		Vector2(keys_w, keys_h * PRESS_KEY_SHARE))
	var mode := Rect2(Vector2(keys_x, press.position.y - key_gap - keys_h * MODE_KEY_SHARE),
		Vector2(keys_w, keys_h * MODE_KEY_SHARE))
	var strip := Rect2(pool.position.x, maxf(pool.end.y, bench.end.y) + u * STRIP_GAP_UNITS,
		bench.end.x - pool.position.x, strip_h)
	# Die Scheiben stehen unten im Streifen unter dem Brett; darüber bleibt der Bus-Korridor.
	var drum := Rect2(Vector2(bench.position.x, strip.end.y - slice_h - frame * 2.0),
		Vector2(drum_w, slice_h + frame * 2.0))
	var slices: Array[Rect2] = []
	var cards: Array[Rect2] = []
	var bus_y: Array[float] = []
	var riser_x: Array[float] = []
	var lane := u * LANE_PITCH_UNITS
	for k in GameRun.PRESS_SLICES:
		var slice := Rect2(drum.position + Vector2(frame + float(k) * slice_w, frame), Vector2(slice_w, slice_h))
		slices.append(slice)
		cards.append(Rect2(slice.position + Vector2(slice_pad, slice_pad), Vector2(card_w, card_h)))
		# Scheibe 1 trägt die oberste Sammelschiene und die innerste Steigleitung.
		bus_y.append(drum.position.y - u * BUS_FOOT_UNITS
			- float(GameRun.PRESS_SLICES - 1 - k) * u * BUS_PITCH_UNITS)
		riser_x.append(left + riser_w - lane * (float(k) + 1.0))
	var bus := Rect2(Vector2(bench.position.x, board.end.y),
		Vector2(maxf(drum.end.x, board.end.x) - bench.position.x, drum.position.y - board.end.y))
	var info := Rect2(Vector2(strip.end.x - info_w, strip.position.y), Vector2(info_w, strip_h))
	var matrix := Rect2(strip.position, Vector2(pool.size.x, strip_h))
	return {"bench": bench, "board": board, "bays": bays, "nets": nets, "beds": bays,
		"sockets": sockets, "plates": plates, "names": plates, "marks": marks, "cell": cell, "u": u,
		"strip": strip, "drum": drum, "slices": slices, "cards": cards, "bus": bus,
		"bus_y": bus_y, "riser_x": riser_x, "lane": lane,
		"matrix": matrix, "info": info, "keys": mode.merge(digits), "mode": mode, "press": press,
		"digits": digits, "area": bench.merge(strip)}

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

## Das Spalten-Bett eines Würfels (Fassung, sechs Zellen, Schild samt Rand).
func bed_rect(i: int) -> Rect2:
	return _pick(_layout.get("beds", []), i)

## Die Fassung der Seele über der Spalte.
func socket_rect(i: int) -> Rect2:
	return _pick(_layout.get("sockets", []), i)

## Das Nummern-Schild unter der Spalte.
func plate_rect(i: int) -> Rect2:
	return _pick(_layout.get("plates", []), i)

func name_rect(i: int) -> Rect2:
	return plate_rect(i)

## Die Netz-Zelle = eine Würfelkante, ohne Fuge.
func cell_size() -> float:
	return float(_layout.get("cell", 0.0))

## Die Zelle von Seite face in Spalte i (Reihe = DieNet.LINE).
func net_cell_rect(i: int, face: int) -> Rect2:
	var net := net_rect(i)
	var row := DieNet.LINE.find(face)
	return Rect2(net.position + Vector2(0.0, float(row) * cell_size()), Vector2.ONE * cell_size())

## Die Reihen-Marke „S1“ … „S6“ links am Brett.
func mark_rect(row: int) -> Rect2:
	return _pick(_layout.get("marks", []), row)

func board_rect() -> Rect2:
	return part_rect("board")

func slice_rect(k: int) -> Rect2:
	return _pick(_layout.get("slices", []), k)

func card_rect(k: int) -> Rect2:
	return _pick(_layout.get("cards", []), k)

func info_rect() -> Rect2:
	return part_rect("info")

func info_view() -> WorkshopInfoView:
	return _info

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

## Die Ruhe des INFO-SCHIRMS: der nächste Schritt; im Entladen, was es bringt und kostet.
func show_idle_info() -> void:
	if _blind and _cer.is_empty() and discharge_count() > 0:
		show_text_info({"title": DISCHARGE_TITLE, "sub": DISCHARGE_TEXT % discharge_cost(),
			"sub_tint": VIOLET, "body": DISCHARGE_SUB % discharge_line(), "action": next_step_text()})
		return
	show_text_info({"title": WorkshopInfoView.IDLE_TITLE, "body": next_step_text()})

## Der INFO-SCHIRM über dem Gruppen-Schalter.
func show_mode_info() -> void:
	var body := MODE_BODY % GameRun.PRESS_DISCHARGE_ENERGY
	if not discharge_allowed():
		body += MODE_LOCKED
	show_text_info({"title": MODE_TITLE, "sub": MODE_BLIND if _blind else MODE_PRECISE,
		"sub_tint": accent(), "body": body})

## Der Text, den der INFO-SCHIRM gerade spricht ("" bei einem Würfel).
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
	var laid := false
	for k in _slices.size():
		laid = laid or not _slices[k].is_empty()
	if not laid:
		return STEP_CARD
	if _active >= 0 and _wants_die(_active) and not bool(_slices[_active]["pinned"]):
		return STEP_SOUL
	if _active >= 0 and _wants_lay(_active) and not bool(_slices[_active]["pinned"]):
		return STEP_PLACE
	if plan_ready():
		return STEP_DISCHARGE if _blind else STEP_READY
	var err := error_text()
	return err if err != "" else STEP_PLACE

## Was die Netz-Zelle unter pixel sagt ("" = keine), über den gezeigten Würfel.
func net_hint_at(pixel: Vector2) -> String:
	var hit := cell_at(pixel)
	if hit.is_empty():
		return ""
	var slot := int(hit["die"])
	var def: DieDefinition = _shown[slot] if slot < _shown.size() else null
	return DieNetView.hint_for(def, int(hit["face"])) if def != null else ""

func matrix_rect() -> Rect2:
	return part_rect("matrix")

func press_rect() -> Rect2:
	return part_rect("press")

func mode_rect() -> Rect2:
	return part_rect("mode")

func digits_rect() -> Rect2:
	return part_rect("digits")

## Was Klick und Zeiger trägt (Display-Pixel): Bank, Walze, Matrix, Tasten.
func hit_rects() -> Array[Rect2]:
	var out: Array[Rect2] = []
	for part: String in ["bench", "bus", "drum", "matrix"]:
		if _layout.has(part):
			out.append(part_rect(part))
	return out

static func _pick(list: Array, i: int) -> Rect2:
	return list[i] if i >= 0 and i < list.size() else Rect2()

func _has_point(point: Vector2) -> bool:
	for rect in hit_rects():
		if rect.has_point(point + _origin):
			return true
	return false

# --- ZUSTAND ------------------------------------------------------------------------------

func set_run(game_run: GameRun) -> void:
	run = game_run
	clear()

## Zeigt Block row (-1 = leer). Ein neuer Block löst alle Lagen; die Karten bleiben liegen.
func show_block(row: int) -> void:
	if row == _row:
		_refresh()
		return
	_row = row
	for s in _slices:
		if not s.is_empty():
			_unpin(s)
	_hover_die = -1
	_hover_face = -1
	_active = _next_unpinned(-1)
	_refresh()
	plan_changed.emit()

func block_row() -> int:
	return _row

## Hart: Scheiben, Geist und Zeremonie fort (ENDZIFFER bleibt gerastet).
func clear() -> void:
	_slices = [{}, {}, {}]
	_active = -1
	_hover_die = -1
	_hover_face = -1
	_blind = false
	_cer = {}
	_lane_flash = [0.0, 0.0, 0.0]
	_flash.clear()
	_before = []
	_press_stamps.clear()
	set_process(false)
	_refresh()

## Legt die Karte auf die nächste freie Scheibe und macht sie aktiv (-1 = keine frei, sie liegt
## schon, unbekannt oder ohne Ladung).
func lay_card(uid: int) -> int:
	if run == null or not _cer.is_empty():
		return -1
	var pack := run.pack_by_uid(uid)
	if pack == null or pack.charges < 1 or slice_of(uid) >= 0:
		return -1
	var k := -1
	for i in _slices.size():
		if _slices[i].is_empty():
			k = i
			break
	if k < 0:
		return -1
	var stamp := pack.stamp
	_slices[k] = {"uid": uid, "mode": GameRun.PRESS_PRECISE, "die": -1, "col": -1, "row": -1,
		"cell": _grip(stamp), "turns": 0, "pinned": false, "ids": []}
	# Eine Karte, die nur genau prägt, stellt die ganze Gruppe auf GENAU.
	if _blind and not discharge_allowed():
		_blind = false
		mode_changed.emit(false)
	_write_modes()
	activate(k)
	if _blind:
		_active = -1
		_refresh()
	plan_changed.emit()
	return k

## Nimmt die Karte von der Scheibe (meldet sie zurück ans Magazin).
func take_card(k: int) -> bool:
	if k < 0 or k >= _slices.size() or _slices[k].is_empty() or not _cer.is_empty():
		return false
	var uid := int(_slices[k]["uid"])
	_slices[k] = {}
	if _active == k:
		_active = _next_unpinned(k)
	_refresh()
	card_returned.emit(uid)
	plan_changed.emit()
	return true

func slice_of(uid: int) -> int:
	for k in _slices.size():
		if not _slices[k].is_empty() and int(_slices[k]["uid"]) == uid:
			return k
	return -1

func slice_pack(k: int) -> Pack:
	if run == null or k < 0 or k >= _slices.size() or _slices[k].is_empty():
		return null
	return run.pack_by_uid(int(_slices[k]["uid"]))

## Reine Daten einer Scheibe ({} = leer): uid, mode, die (Sitz, nur Seele), col, row, cell, turns,
## pinned, ids (die Würfel unter der Heftung).
func slice_state(k: int) -> Dictionary:
	return _slices[k].duplicate() if k >= 0 and k < _slices.size() else {}

func active_slice() -> int:
	return _active

## Macht eine belegte Scheibe aktiv (sie trägt den Geist).
func activate(k: int) -> void:
	if k < 0 or k >= _slices.size() or _slices[k].is_empty():
		return
	_active = k
	_refresh()
	slice_activated.emit(k)

## Der GRUPPEN-Modus: alle Karten genau (false) oder alle entladen (true).
func blind_mode() -> bool:
	return _blind

## Darf die Gruppe entladen? Nicht, solange eine Karte liegt, die nur genau prägt.
func discharge_allowed() -> bool:
	for k in _slices.size():
		var pack := slice_pack(k)
		if pack != null and not pack.is_catalyst() and (pack.targets_die() or not pack.blind_allowed()):
			return false
	return true

## Stellt die ganze Gruppe um; ENTLADEN nur, wenn jede liegende Karte es darf.
func set_blind(on: bool) -> bool:
	if not _cer.is_empty() or (on and not discharge_allowed()):
		return false
	if on == _blind:
		return true
	_blind = on
	_write_modes()
	_active = _next_unpinned(-1)
	_refresh()
	mode_changed.emit(on)
	plan_changed.emit()
	return true

## Über eine Scheibe gestellt: der Modus gilt trotzdem der ganzen Gruppe.
func set_mode(k: int, mode: String) -> bool:
	if slice_pack(k) == null or (mode != GameRun.PRESS_BLIND and mode != GameRun.PRESS_PRECISE):
		return false
	return set_blind(mode == GameRun.PRESS_BLIND)

func _write_modes() -> void:
	for k in _slices.size():
		var pack := slice_pack(k)
		if pack != null:
			_slices[k]["mode"] = GameRun.PRESS_BLIND if _blind and not pack.is_catalyst() \
				else GameRun.PRESS_PRECISE

## Die Farbe des Modus: Gold = genau, Violett = entladen.
func accent() -> Color:
	return VIOLET if _blind else GOLD

## Stempelungen je liegender Karte im Entladen (Scheiben-Reihenfolge).
func discharge_counts() -> Array[int]:
	var out: Array[int] = []
	for k in _slices.size():
		var pack := slice_pack(k)
		if pack != null and not pack.is_catalyst():
			out.append(run.discharge_shots(pack) if run != null else GameRun.blind_count(pack.charges))
	return out

func discharge_count() -> int:
	var sum := 0
	for n in discharge_counts():
		sum += n
	return sum

## „9 + 4 + 1 Stempel“.
func discharge_line() -> String:
	var parts: Array[String] = []
	for n in discharge_counts():
		parts.append(str(n))
	return "%s Stempel" % " + ".join(parts)

## „PRÄGEN“, mit mehr als einer Prägung je Runde „PRÄGEN 1/2“ (Zweite Prägung, Probelauf).
func press_title() -> String:
	if run == null:
		return PRESS_TEXT
	var limit := run.press_limit()
	if limit <= 1 or limit >= GameRun.UNLIMITED_PRESSES:
		return PRESS_TEXT
	return PRESS_COUNT_TEXT % [mini(run.presses_this_round + 1, limit), limit]

func discharge_cost() -> int:
	return run.discharge_cost(plan()) if run != null else 0

func slice_ready(k: int) -> bool:
	var pack := slice_pack(k)
	if pack == null:
		return false
	var s := _slices[k]
	return not pack.needs_placement() or String(s["mode"]) == GameRun.PRESS_BLIND or bool(s["pinned"])

## Braucht die Scheibe noch eine Lage?
func _wants_lay(k: int) -> bool:
	var pack := slice_pack(k)
	return pack != null and not pack.targets_die() and pack.needs_placement() and pack.stamp != null \
		and String(_slices[k]["mode"]) == GameRun.PRESS_PRECISE

## Eine Seelen-Karte: sie braucht einen ganzen Würfel, keine Lage; das Rad dreht nichts.
func _wants_die(k: int) -> bool:
	var pack := slice_pack(k)
	return pack != null and pack.targets_die()

func _needs_pin(k: int) -> bool:
	return _wants_lay(k) or _wants_die(k)

func _next_unpinned(after: int) -> int:
	for step in range(1, GameRun.PRESS_SLICES + 1):
		var k := posmod(after + step, GameRun.PRESS_SLICES)
		if _needs_pin(k) and not bool(_slices[k]["pinned"]):
			return k
	return -1

## Die Zelle des Stempels, die unter dem Zeiger liegt: die der Mitte nächste (wie am Boss-Würfel).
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

func _die_exists(slot: int) -> bool:
	return run != null and _row >= 0 and slot >= 0 and slot < BLOCK \
		and _row * BLOCK + slot < run.owned_pool.size()

## Der Zeiger über einer Netz-Zelle (Sitz im Block, Seite; -1 = keine).
## face -1 = nur die Bucht (der Würfel-Geist einer Seelen-Karte).
func hover_cell(die_slot: int, face: int) -> void:
	if not _die_exists(die_slot):
		die_slot = -1
		face = -1
	if die_slot == _hover_die and face == _hover_face:
		return
	_hover_die = die_slot
	_hover_face = face
	_refresh()

## Dreht den Geist der aktiven Scheibe (dir 1 = im Uhrzeigersinn); eine geheftete an Ort.
func rotate(dir := 1) -> void:
	if _active < 0 or not _wants_lay(_active) or not _cer.is_empty():
		return
	var s := _slices[_active]
	s["turns"] = posmod(int(s["turns"]) + dir, 4)
	if bool(s["pinned"]):
		s["ids"] = _ids_at(_columns_of(_lay_cells(slice_pack(_active).stamp, s)))
	_refresh()
	if bool(_slices[_active]["pinned"]):
		plan_changed.emit()

## Der Geist der aktiven Scheibe auf dem BRETT: {slice, col, row, cell, turns, cells, valid,
## hover}; cells sind die Felder auf dem Brett (ungültig: die, die noch darauf liegen). {} = keiner.
func ghost() -> Dictionary:
	if _active < 0 or not _wants_lay(_active):
		return {}
	var s := _slices[_active]
	var lay := {}
	if _hover_die >= 0 and _hover_face >= 0:
		lay = {"col": _hover_die, "row": DieNet.LINE.find(_hover_face), "cell": int(s["cell"]), "hover": true}
	elif bool(s["pinned"]):
		lay = {"col": int(s["col"]), "row": int(s["row"]), "cell": int(s["cell"]), "hover": false}
	else:
		return {}
	lay["slice"] = _active
	lay["turns"] = int(s["turns"])
	var stamp := slice_pack(_active).stamp
	var cells := _lay_cells(stamp, lay)
	var valid := not cells.is_empty()
	for at in cells:
		valid = valid and _die_exists(at.x)
	if cells.is_empty():
		cells = _raw_cells(stamp, lay)
	lay["valid"] = valid
	lay["cells"] = cells
	return lay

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

## Die Würfel unter einer Heftung (Instanz-Ids), damit ein Spalten-Tausch sie löst.
func _ids_at(cols: Array) -> Array:
	var booked := _booked()
	var out := []
	for col in cols:
		var def: Variant = booked[col] if col >= 0 and col < booked.size() else null
		out.append((def as DieDefinition).get_instance_id() if def != null else 0)
	return out

static func _columns_of(cells: Array[Vector2i]) -> Array:
	var out := []
	for at in cells:
		if not out.has(at.x):
			out.append(at.x)
	out.sort()
	return out

func _unpin(s: Dictionary) -> void:
	s["pinned"] = false
	s["die"] = -1
	s["col"] = -1
	s["row"] = -1
	s["ids"] = []

## Nach pool_changed: das Brett zeigt den neuen Stand, und ein Spalten-Tausch löst jede
## Heftung, unter der ein anderer Würfel liegt.
func check_pins() -> void:
	if run == null or _row < 0 or not _cer.is_empty():
		return
	var loosened := false
	for k in _slices.size():
		var s := _slices[k]
		# Eine eben ausgebrannte Karte (Buchung vor der Zeremonie) hat kein Paket mehr.
		if s.is_empty() or not bool(s["pinned"]) or (s["ids"] as Array).is_empty() \
				or slice_pack(k) == null:
			continue
		var cols: Array = [int(s["die"])] if _wants_die(k) \
			else _columns_of(_lay_cells(slice_pack(k).stamp, s))
		if _ids_at(cols) != s["ids"]:
			_unpin(s)
			loosened = true
	if loosened and _active < 0:
		_active = _next_unpinned(-1)
	_refresh()
	if loosened:
		plan_changed.emit()

## Heftet den Geist an (nur eine gültige Lage) und gibt die nächste ungeheftete Scheibe frei.
func pin() -> bool:
	if _active >= 0 and _wants_die(_active):
		var sg := soul_ghost()
		if sg.is_empty() or not bool(sg["hover"]):
			return false
		var at := _active
		_slices[at]["die"] = int(sg["die"])
		_slices[at]["ids"] = _ids_at([int(sg["die"])])
		_slices[at]["pinned"] = true
		_active = _next_unpinned(at)
		_refresh()
		plan_changed.emit()
		return true
	var g := ghost()
	if g.is_empty() or not bool(g["hover"]) or not bool(g["valid"]):
		return false
	var k := _active
	_slices[k]["col"] = int(g["col"])
	_slices[k]["row"] = int(g["row"])
	_slices[k]["cell"] = int(g["cell"])
	_slices[k]["ids"] = _ids_at(_columns_of(g["cells"]))
	_slices[k]["pinned"] = true
	_active = _next_unpinned(k)
	_refresh()
	plan_changed.emit()
	return true

## Der WÜRFEL-GEIST der aktiven Seelen-Karte: {slice, die, essence, tint, hover}; {} = keiner.
func soul_ghost() -> Dictionary:
	if _active < 0 or not _wants_die(_active):
		return {}
	var s := _slices[_active]
	var die := -1
	var hover := false
	if _hover_die >= 0:
		die = _hover_die
		hover = true
	elif bool(s["pinned"]):
		die = int(s["die"])
	if die < 0:
		return {}
	var essence := slice_pack(_active).essence_id
	return {"slice": _active, "die": die, "essence": essence,
		"tint": StampShapeView.soul_glow(essence), "hover": hover}

## Seelen-Tausch am Sitz slot: {old, fresh, replaces}; fresh "" = keine Seele kommt.
## Es gilt die zuletzt gelegte Seele (Scheiben in Reihenfolge, der Geist zuletzt).
func soul_compare(slot: int) -> Dictionary:
	var booked: Array = _booked() if run != null and _row >= 0 else []
	var def: DieDefinition = booked[slot] if slot >= 0 and slot < booked.size() else null
	var old := def.essence_id if def != null else ""
	var fresh := ""
	for k in _slices.size():
		if _wants_die(k) and bool(_slices[k]["pinned"]) and int(_slices[k]["die"]) == slot:
			fresh = slice_pack(k).essence_id
	var g := soul_ghost()
	if not g.is_empty() and bool(g["hover"]) and int(g["die"]) == slot:
		fresh = String(g["essence"])
	var replaces := ""
	if fresh != "" and old != "" and old != fresh:
		var essence := Essence.by_id(old)
		replaces = SOUL_REPLACES % (essence.display_name if essence != null else old)
	return {"old": old, "fresh": fresh, "replaces": replaces}

## Der Plan: je belegter Scheibe {uid, mode, die (Pool-Index, nur Seele), col, row, cell, turns, slice}.
func plan() -> Array:
	var out: Array = []
	for k in _slices.size():
		var s := _slices[k]
		if s.is_empty():
			continue
		var blind := String(s["mode"]) == GameRun.PRESS_BLIND
		var pinned := bool(s["pinned"]) and not blind
		out.append({"uid": int(s["uid"]), "mode": String(s["mode"]),
			"die": _row * BLOCK + int(s["die"]) if pinned and int(s["die"]) >= 0 else -1,
			"col": int(s["col"]) if pinned else -1,
			"row": int(s["row"]) if pinned else -1,
			"cell": int(s["cell"]) if pinned else 0,
			"turns": int(s["turns"]) if pinned else 0, "slice": k})
	return out

func plan_error() -> String:
	if run == null:
		return "row"
	return run.press_plan_error(plan(), _row)

func error_text() -> String:
	return String(ERROR_TEXTS.get(plan_error(), ""))

func plan_ready() -> bool:
	var any := false
	for k in _slices.size():
		if _slices[k].is_empty():
			continue
		any = true
		if not slice_ready(k):
			return false
	return any and plan_error() == ""

# --- ENDZIFFER und ANZEIGE -----------------------------------------------------------------

## Rastet die ENDZIFFER-Ansicht: das Brett zeigt von jeder Zahl nur die letzte Ziffer.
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

## Der INFO-SCHIRM über der ENDZIFFER-Taste.
func show_digits_info() -> void:
	show_text_info({"title": DIGITS_TITLE, "sub": DIGITS_SUB_ON if _digits else DIGITS_SUB_OFF,
		"sub_tint": TOGGLE_ON if _digits else MUTED, "body": DIGITS_BODY})

## Dreht der Rechtsklick gerade einen Stempel (aktive Scheibe mit Lage, keine Zeremonie)?
func can_rotate() -> bool:
	return _active >= 0 and _wants_lay(_active) and _cer.is_empty()

## Das Feld, über dem der Rechtsklick dreht: Brett samt Marken.
func rotate_rect() -> Rect2:
	var board := board_rect()
	if board.size.x <= 0.0:
		return Rect2()
	return board.merge(mark_rect(0)).grow(cell_size() * 0.25)

## Die gezeigten Würfel je Sitz (null = leer): Zeremonie > Ergebnis der gelegten Karten.
func shown_dice() -> Array:
	return _shown.duplicate()

## Je Sitz die Seiten, die die gelegten Karten gegenüber dem gebuchten Stand ändern.
func changed_faces(slot: int) -> Array:
	return _changed.get(slot, [])

func _booked() -> Array:
	var out: Array = []
	for slot in BLOCK:
		out.append(run.owned_pool[_row * BLOCK + slot] if _die_exists(slot) else null)
	return out

## Die Vorschau samt Geist der aktiven Scheibe; blinde Scheiben ändern nichts.
func _preview() -> Array:
	var p := plan()
	var g := ghost()
	if not g.is_empty() and bool(g["hover"]) and bool(g["valid"]):
		for entry: Dictionary in p:
			if int(entry["slice"]) == _active:
				entry["col"] = int(g["col"])
				entry["row"] = int(g["row"])
				entry["cell"] = int(g["cell"])
				entry["turns"] = int(g["turns"])
	var sg := soul_ghost()
	if not sg.is_empty() and bool(sg["hover"]):
		for entry: Dictionary in p:
			if int(entry["slice"]) == _active:
				entry["die"] = _row * BLOCK + int(sg["die"])
	var dice: Array = run.press_preview(p, _row)["dice"]
	var out: Array = []
	for slot in BLOCK:
		out.append(dice[slot] if slot < dice.size() else null)
	return out

static func _differs(a: DieDefinition, b: DieDefinition, face: int) -> bool:
	return a.faces[face] != b.faces[face] or a.materials[face] != b.materials[face] \
		or a.levels[face] != b.levels[face] or a.runes[face] != b.runes[face] \
		or a.second_runes[face] != b.second_runes[face]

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
	_matrix.show_block(_shown)
	queue_redraw()

# --- MELDUNG je Bucht --------------------------------------------------------------------

## Was die Platten der Spalte slot zeigen sollen (scene_root schreibt sie): die (Pool-)Nummer,
## der gezeigte Würfel (Zeremonie > ERGEBNIS > gebucht), geänderte Seiten, der Geist, soweit er
## in dieser Spalte liegt {faces, valid, hover, tint, face = Anker-Seite oder -1}, je angehefteter
## Scheibe {slice, faces, tint} und die gerade schlagenden Seiten {face: Anteil}. {} ohne Block.
func bay_state(slot: int) -> Dictionary:
	if slot < 0 or slot >= BLOCK or _row < 0 or run == null:
		return {}
	var out := {"slot": slot, "index": _row * BLOCK + slot, "exists": _die_exists(slot),
		"die": _shown[slot] if slot < _shown.size() else null,
		"changed": (_changed.get(slot, []) as Array).duplicate(), "ghost": {}, "pins": [],
		"flash": {}, "discharge": discharging(), "soul_changed": _soul_changed.has(slot),
		"soul_ghost": {}, "soul_pin": {}, "digits": _digits}
	if not _cer.is_empty():
		for key: String in _flash:
			var parts := key.split(":")
			if int(parts[0]) == slot:
				out["flash"][int(parts[1])] = clampf(float(_flash[key]), 0.0, 1.0)
		return out
	for k in _slices.size():
		if _wants_die(k) and bool(_slices[k]["pinned"]) and int(_slices[k]["die"]) == slot:
			var essence := slice_pack(k).essence_id
			out["soul_pin"] = {"slice": k, "essence": essence, "tint": StampShapeView.soul_glow(essence)}
			continue
		if _slices[k].is_empty() or not bool(_slices[k]["pinned"]) or not _wants_lay(k):
			continue
		var faces := _faces_in(_lay_cells(slice_pack(k).stamp, _slices[k]), slot)
		if not faces.is_empty():
			out["pins"].append({"slice": k, "tint": PackDrawerView.pack_tint(slice_pack(k)), "faces": faces})
	var sg := soul_ghost()
	if not sg.is_empty() and bool(sg["hover"]) and int(sg["die"]) == slot:
		out["soul_ghost"] = {"essence": sg["essence"], "tint": sg["tint"]}
	var g := ghost()
	if not g.is_empty():
		var faces := _faces_in(g["cells"], slot)
		if not faces.is_empty():
			out["ghost"] = {"faces": faces, "valid": g["valid"], "hover": g["hover"],
				"face": DieNet.LINE[int(g["row"])] if int(g["col"]) == slot else -1,
				"tint": PackDrawerView.pack_tint(slice_pack(_active))}
	return out

## Die Seiten der Felder, die in Spalte slot liegen.
static func _faces_in(cells: Array[Vector2i], slot: int) -> Array[int]:
	var out: Array[int] = []
	for at in cells:
		if at.x == slot:
			out.append(int(DieNet.LINE[at.y]))
	return out

## Steht die Bank im ENTLADEN (Karten liegen) oder läuft gerade eine Entladung?
func discharging() -> bool:
	if not _cer.is_empty():
		return bool(_cer.get("blind", false))
	return _blind and discharge_count() > 0

# --- LEITERBAHNEN (Adressmatrix) ----------------------------------------------------------

## Die Bahn von Scheibe k: {state, tint, cols, rows, flash}. LAID = Karte liegt ohne Ziel,
## LIVE = sie adressiert Spalten und Reihen (Geist oder Heftung), FLOOD = Entladen.
func lane_state(k: int) -> Dictionary:
	var flash := _lane_flash[k] if k >= 0 and k < _lane_flash.size() else 0.0
	if not _cer.is_empty():
		var kept: Array = _cer.get("lanes", [])
		var lane: Dictionary = (kept[k] as Dictionary).duplicate() if k >= 0 and k < kept.size() \
			else {"state": LANE_OFF, "tint": MUTED, "cols": [], "rows": []}
		lane["flash"] = flash
		return lane
	var out := {"state": LANE_OFF, "tint": MUTED, "cols": [], "rows": [], "flash": flash}
	var pack := slice_pack(k)
	if pack == null:
		return out
	out["state"] = LANE_LAID
	out["tint"] = PackDrawerView.pack_tint(pack)
	var s := _slices[k]
	if String(s["mode"]) == GameRun.PRESS_BLIND:
		out["state"] = LANE_FLOOD
		out["tint"] = VIOLET
		out["cols"] = range(BLOCK)
		return out
	if _wants_die(k):
		var die := int(s["die"]) if bool(s["pinned"]) else -1
		var sg := soul_ghost()
		if k == _active and not sg.is_empty() and bool(sg["hover"]):
			die = int(sg["die"])
		if die >= 0:
			out["state"] = LANE_LIVE
			out["cols"] = [die]
		return out
	if not _wants_lay(k):
		return out
	var cells: Array[Vector2i] = []
	var g := ghost()
	if k == _active and not g.is_empty() and bool(g["valid"]):
		cells = g["cells"]
	elif bool(s["pinned"]):
		cells = _lay_cells(pack.stamp, s)
	if cells.is_empty():
		return out
	out["state"] = LANE_LIVE
	out["cols"] = _columns_of(cells)
	var rows := []
	for at in cells:
		if not rows.has(at.y):
			rows.append(at.y)
	rows.sort()
	out["rows"] = rows
	return out

## Höhe der Sammelschiene von Bahn k in Display-Pixeln.
func bus_y(k: int) -> float:
	var ys: Array = _layout.get("bus_y", [])
	return float(ys[k]) if k >= 0 and k < ys.size() else 0.0

## Wo Bahn k in Spalte col bzw. Reihe row ankommt (parallele Bahnen liegen versetzt).
func lane_col_x(k: int, col: int) -> float:
	return net_rect(col).get_center().x + float(k - 1) * float(_layout.get("lane", 0.0))

func lane_row_y(k: int, row: int) -> float:
	return mark_rect(row).get_center().y + float(k - 1) * float(_layout.get("lane", 0.0))

## Die Züge der Bahn k in Display-Pixeln: Stamm aus der Scheibe, Sammelschiene, je Spalte ein
## Abgang in ihre Steckleiste, die Steigleitung und je Reihe ein Abgang in ihre Marke.
func lane_paths(k: int, cols: Array, rows: Array) -> Array[PackedVector2Array]:
	var out: Array[PackedVector2Array] = []
	var ys: Array = _layout.get("bus_y", [])
	var xs: Array = _layout.get("riser_x", [])
	if k < 0 or k >= ys.size():
		return out
	var y := float(ys[k])
	var card := card_rect(k)
	var cx := card.get_center().x
	out.append(PackedVector2Array([Vector2(cx, card.position.y), Vector2(cx, y)]))
	var lo := cx
	var hi := cx
	for col: int in cols:
		var x := lane_col_x(k, col)
		lo = minf(lo, x)
		hi = maxf(hi, x)
		out.append(PackedVector2Array([Vector2(x, y), Vector2(x, plate_rect(col).end.y)]))
	if not rows.is_empty():
		var rx := float(xs[k])
		lo = minf(lo, rx)
		var top := y
		for row: int in rows:
			var ry := lane_row_y(k, row)
			top = minf(top, ry)
			out.append(PackedVector2Array([Vector2(rx, ry), Vector2(mark_rect(row).position.x, ry)]))
		out.append(PackedVector2Array([Vector2(rx, y), Vector2(rx, top)]))
	if hi > lo:
		out.append(PackedVector2Array([Vector2(lo, y), Vector2(hi, y)]))
	return out

# --- ZEREMONIE (nur 2D) -------------------------------------------------------------------

## Merkt den Stand vor der Buchung und meldet PRÄGEN; gebucht wird in scene_root.
func request_press() -> bool:
	if not plan_ready() or not _cer.is_empty():
		return false
	_before = []
	for def: Variant in _booked():
		_before.append((def as DieDefinition).instantiate() if def != null else null)
	_press_stamps.clear()
	var last: BossStamp = null
	for k in _slices.size():
		var pack := slice_pack(k)
		if pack == null:
			continue
		if pack.is_catalyst() or pack.targets_die():
			last = null
		elif pack.operator_id == StampNet.OP_BLUEPRINT:
			_press_stamps[k] = last
		else:
			_press_stamps[k] = pack.stamp
			last = pack.stamp
	_press_terms = run.card_stamp_terms()
	press_requested.emit()
	return true

## Läßt die Stempelungen aus press_cards nacheinander einschlagen; der Lauf ist schon gebucht,
## die Anzeige hält den alten Stand bis zum Einschlag. done läuft am Ende (auch nach skip).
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
	# Die Bahnen bleiben stehen, bis der letzte Schlag sitzt.
	_hover_die = -1
	_hover_face = -1
	var lanes: Array = []
	for k in GameRun.PRESS_SLICES:
		lanes.append(lane_state(k))
	_slices = [{}, {}, {}]
	_active = -1
	if _blind:
		_blind = false
		mode_changed.emit(false)
	_cer = {"steps": steps.duplicate(), "lanes": lanes, "index": 0, "time": 0.0, "next": 0.0, "done": done,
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

## Wie viele Stempelungen schon eingeschlagen sind / insgesamt.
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
	_lane_flash = [0.0, 0.0, 0.0]
	_press_stamps.clear()
	set_process(false)
	_refresh()
	if done.is_valid():
		done.call()

func _impact(step: Dictionary) -> void:
	var dice: Array = _cer["dice"]
	var from := int(step.get("slice", -1))
	if from >= 0 and from < _lane_flash.size():
		_lane_flash[from] = 1.0
	var stamp: BossStamp = _press_stamps.get(from)
	var essence := String(step.get("essence", ""))
	if essence != "":
		var slot := int(step.get("die", -1)) - _row * BLOCK
		if slot >= 0 and slot < dice.size() and dice[slot] != null:
			CardStamping.apply_essence(dice[slot], essence)
			soul_struck.emit(slot, essence)
	elif stamp != null:
		CardStamping.apply_board(dice, stamp, int(step["col"]), int(step["row"]), int(step["cell"]),
			int(step["turns"]), _press_terms)
	# Jeder Treffer blitzt, auch über mehrere Würfel.
	for hit: Dictionary in step.get("touched", []):
		_flash["%d:%d" % [int(hit["slot"]), int(hit["face"])]] = 1.0
		struck.emit(int(hit["slot"]), int(hit["face"]))
	_refresh()

func _process(delta: float) -> void:
	for key in _flash.keys():
		_flash[key] = float(_flash[key]) - delta / FLASH_TIME
		if float(_flash[key]) <= 0.0:
			_flash.erase(key)
	for k in _lane_flash.size():
		_lane_flash[k] = maxf(0.0, _lane_flash[k] - delta / FLASH_TIME)
	if _cer.is_empty():
		set_process(not _flash.is_empty())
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

## Die Brett-Zelle unter einem Display-Pixel: {die = Spalte, face}; {} = keine. Die Zelle ist
## eine Platte des Würfels in seiner Spalte, Zelle an Zelle ohne Fuge.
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

## Was unter einem Display-Pixel liegt: {kind: net/bay/slice/mode/press/digits, index, face}.
func hit_at(pixel: Vector2) -> Dictionary:
	var hit := cell_at(pixel)
	if not hit.is_empty():
		return {"kind": "net", "index": int(hit["die"]), "face": int(hit["face"])}
	var bay := die_at(pixel)
	if bay >= 0:
		return {"kind": "bay", "index": bay, "face": -1}
	for k in GameRun.PRESS_SLICES:
		if slice_rect(k).has_point(pixel):
			return {"kind": "slice", "index": k}
	if mode_rect().has_point(pixel):
		return {"kind": "mode", "index": 0}
	if press_rect().has_point(pixel):
		return {"kind": "press", "index": 0}
	if digits_rect().has_point(pixel):
		return {"kind": "digits", "index": 0}
	return {}

## Ein Linksklick (Display-Pixel): anheften, Scheibe wählen, Schalter, PRÄGEN, ENDZIFFER.
func click(pixel: Vector2) -> bool:
	if not _cer.is_empty():
		skip()
		return true
	var hit := hit_at(pixel)
	match String(hit.get("kind", "")):
		"net":
			hover_cell(int(hit["index"]), int(hit["face"]))
			return pin()
		"bay":
			hover_cell(int(hit["index"]), -1)
			return pin()
		"slice":
			activate(int(hit["index"]))
			return true
		"mode":
			return set_blind(not _blind)
		"press":
			return request_press()
		"digits":
			set_digits(not _digits)
			return true
	return false

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		var pixel := (event as InputEventMouseMotion).position + _origin
		var hit := cell_at(pixel)
		hover_cell(int(hit.get("die", die_at(pixel))), int(hit.get("face", -1)))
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
				# Über dem Brett dreht der Rechtsklick den Stempel, auf einer Scheibe legt er
				# die Karte zurück ins Magazin.
				var hit := hit_at(pixel)
				if can_rotate() and rotate_rect().has_point(pixel):
					rotate(1)
					accept_event()
				elif String(hit.get("kind", "")) == "slice" and take_card(int(hit["index"])):
					accept_event()
			MOUSE_BUTTON_WHEEL_UP:
				rotate(-1)
				accept_event()
			MOUSE_BUTTON_WHEEL_DOWN:
				rotate(1)
				accept_event()

# --- ZEICHNUNG ----------------------------------------------------------------------------

func _local(rect: Rect2) -> Rect2:
	return Rect2(rect.position - _origin, rect.size)

func _box(rect: Rect2, fill: Color, border: Color, width: float) -> void:
	draw_rect(_local(rect), fill)
	if width > 0.0:
		draw_rect(_local(rect).grow(-width * 0.5), border, false, width)

func _draw() -> void:
	if _layout.is_empty():
		return
	var font := get_theme_default_font()
	var line := maxf(1.5, cell_size() * 0.03)
	# Brett und Tasten sind Körper (PressBenchBody); hier liegen nur Licht und Schrift.
	var live := discharging()
	_draw_lanes(line)
	_box(part_rect("drum"), DRUM_FILL, VIOLET if live else DRUM_RIM, line * (2.5 if live else 1.5))
	_box(matrix_rect(), Color(0.05, 0.06, 0.08), Color(VIOLET, 0.6) if live else RIM, line)
	for k in GameRun.PRESS_SLICES:
		_draw_slice(font, k, line)
	_draw_keys(font, line)
	_draw_marks(font)

## Die Adressmatrix: je Scheibe Stamm und Sammelschiene (dunkel in Ruhe), adressiert leuchten
## ihre Spalten- und Reihen-Abgänge in der Sortenfarbe, und ein Band liegt über Spalte und Reihe.
func _draw_lanes(line: float) -> void:
	var board := board_rect()
	var width := maxf(2.5, line * 1.6)
	for k in GameRun.PRESS_SLICES:
		var lane := lane_state(k)
		var state := String(lane["state"])
		var cols: Array = lane["cols"]
		var rows: Array = lane["rows"]
		var tint: Color = lane["tint"]
		var flash := float(lane.get("flash", 0.0))
		var lit := state == LANE_LIVE or state == LANE_FLOOD
		var color := TRACE_IDLE
		if lit:
			color = tint.lerp(FLASH, flash)
		elif state == LANE_LAID:
			color = TRACE_IDLE.lerp(tint, 0.45)
		if lit:
			for col: int in cols:
				draw_rect(_local(bay_rect(col)), Color(tint, BAND_ALPHA * (0.5 if state == LANE_FLOOD else 1.0)))
			for row: int in rows:
				var mark := mark_rect(row)
				draw_rect(_local(Rect2(Vector2(mark.position.x, mark.position.y),
					Vector2(board.end.x - mark.position.x, mark.size.y))), Color(tint, BAND_ALPHA))
		for path in lane_paths(k, cols if lit else [], rows if lit else []):
			var a := path[0] - _origin
			var b := path[1] - _origin
			draw_line(a, b, TRACE_CLEAR, width + 4.0)
			draw_line(a, b, color, width)
			if lit:
				draw_line(a, b, Color(1.0, 1.0, 1.0, 0.35 + 0.5 * flash), maxf(1.0, width * 0.3))
		if lit:
			var ys: Array = _layout.get("bus_y", [])
			for col: int in cols:
				draw_circle(Vector2(lane_col_x(k, col), float(ys[k])) - _origin, width * 1.1, color)

## Die Reihen-Marken „S1“ … „S6“ links am Brett; adressiert leuchten sie in der Sortenfarbe.
func _draw_marks(font: Font) -> void:
	var tones := {}
	for k in GameRun.PRESS_SLICES:
		var lane := lane_state(k)
		if String(lane["state"]) == LANE_LIVE:
			for row: int in lane["rows"]:
				tones[row] = lane["tint"]
	for r in BossStamp.BOARD_ROWS:
		var rect := mark_rect(r)
		if rect.size == Vector2.ZERO:
			continue
		var tone: Color = tones.get(r, MUTED)
		if tones.has(r):
			_box(rect.grow_individual(0.0, -rect.size.y * 0.22, 0.0, -rect.size.y * 0.22),
				Color(tone, 0.18), tone, 1.5)
		var px := _fit(font, "S6", rect.size.x * 0.9, maxi(8, int(cell_size() * 0.3)))
		draw_string(font, _local(rect).position + Vector2(0.0, rect.size.y * 0.5 + float(px) * 0.35),
			"S%d" % (r + 1), HORIZONTAL_ALIGNMENT_CENTER, rect.size.x, px, tone)

func _draw_slice(font: Font, k: int, line: float) -> void:
	var card := card_rect(k)
	var pack := slice_pack(k)
	var tint := PackDrawerView.pack_tint(pack) if pack != null else MUTED
	var label_px := maxi(8, int(card.size.y * 0.13))
	var blind := _blind and pack != null and not pack.is_catalyst()
	if _cer.is_empty() and (k == _active or blind):
		draw_rect(_local(card).grow(line * 3.0), accent(), false, line * 2.0)
	_box(card, Color(0.04, 0.04, 0.05), tint if pack != null else Color(tint, 0.3), line * 1.5)
	draw_string(font, _local(card).position + Vector2(0.0, label_px * 1.2), str(k + 1),
		HORIZONTAL_ALIGNMENT_RIGHT, card.size.x - card.size.y * 0.08, int(label_px * 1.3), MUTED)
	if pack == null:
		return
	var inset := card.size.y * 0.1
	if pack.stamp != null:
		var offs := pack.stamp.offsets(int(_slices[k]["turns"]))
		var side := card.size.y * 0.2
		for at in offs:
			var cell := Rect2(_local(card).position + Vector2(inset, inset) + Vector2(at) * side * 1.1,
				Vector2.ONE * side)
			draw_rect(cell, Color(tint, 0.85))
	draw_string(font, _local(card).position + Vector2(inset, card.size.y * 0.72), pack.display_name,
		HORIZONTAL_ALIGNMENT_LEFT, card.size.x - inset * 2.0, label_px, tint)
	var dot := card.size.y * 0.06
	for i in pack.charges_max:
		var center := _local(card).position + Vector2(inset + dot + float(i) * dot * 3.0,
			card.size.y - inset - dot)
		if i < pack.charges:
			draw_circle(center, dot, tint)
		else:
			draw_arc(center, dot, 0.0, TAU, 16, tint, maxf(1.0, dot * 0.35))

func _draw_keys(font: Font, line: float) -> void:
	var press := press_rect()
	var ready := plan_ready()
	var title := press_title()
	var sub := error_text()
	if not _cer.is_empty():
		var at := ceremony_progress()
		title = RUNNING_TEXT % [at.x, at.y]
		sub = SKIP_TEXT
	elif _blind:
		title = DISCHARGE_TEXT % discharge_cost() if discharge_count() > 0 else MODE_BLIND
		if ready:
			sub = DISCHARGE_SUB % discharge_line()
	elif ready:
		var count := 0
		for s in _slices:
			count += 0 if s.is_empty() else 1
		sub = PRESS_READY % [count, "Karte" if count == 1 else "Karten", _row + 1]
	var hot := VIOLET if discharging() else GOLD
	var accent := hot if ready or not _cer.is_empty() else MUTED
	var fill := Color(0.06, 0.06, 0.07)
	if ready:
		fill = Color(0.09, 0.04, 0.15) if _blind else Color(0.1, 0.08, 0.02)
	_box(press, fill, accent, line * 2.0)
	var title_px := _fit(font, title, press.size.x * 0.9, maxi(10, int(press.size.y * 0.36)))
	draw_string(font, _local(press).position + Vector2(0.0, press.size.y * 0.48), title,
		HORIZONTAL_ALIGNMENT_CENTER, press.size.x, title_px, accent)
	var sub_px := _fit(font, sub, press.size.x * 0.9, maxi(8, int(press.size.y * 0.17)))
	draw_string(font, _local(press).position + Vector2(0.0, press.size.y * 0.8), sub,
		HORIZONTAL_ALIGNMENT_CENTER, press.size.x, sub_px, INK if ready else MUTED)
	_draw_mode(font, line)
	var key := digits_rect()
	var tone := TOGGLE_ON if _digits else MUTED
	_box(key, Color(0.04, 0.09, 0.11) if _digits else Color(0.05, 0.06, 0.08), tone, line)
	var px := _fit(font, DIGITS_TEXT, key.size.x * 0.9, maxi(8, int(key.size.y * 0.36)))
	draw_string(font, _local(key).position + Vector2(0.0, key.size.y * 0.48), DIGITS_TEXT,
		HORIZONTAL_ALIGNMENT_CENTER, key.size.x, px, tone)
	var digits_sub := DIGITS_SUB_ON if _digits else DIGITS_SUB_OFF
	var digits_px := _fit(font, digits_sub, key.size.x * 0.9, maxi(8, int(key.size.y * 0.22)))
	draw_string(font, _local(key).position + Vector2(0.0, key.size.y * 0.82), digits_sub,
		HORIZONTAL_ALIGNMENT_CENTER, key.size.x, digits_px, Color(tone, 0.8))

## Der Gruppen-Schalter: zwei Hälften, die gewählte gefüllt in ihrer Farbe.
func _draw_mode(font: Font, line: float) -> void:
	var rect := mode_rect()
	var locked := not discharge_allowed()
	_box(rect, SWITCH_FILL, accent(), line * 2.0)
	var half := Vector2(rect.size.x * 0.5, rect.size.y)
	var sides := [
		[Rect2(rect.position, half), MODE_PRECISE, MODE_PRECISE_SUB, GOLD, not _blind],
		[Rect2(rect.position + Vector2(half.x, 0.0), half), MODE_BLIND,
			MODE_LOCKED_SUB if locked else MODE_BLIND_SUB, VIOLET, _blind]]
	for side: Array in sides:
		var box: Rect2 = (side[0] as Rect2).grow(-line * 2.5)
		var tone: Color = side[3]
		var on: bool = side[4]
		var ink := Color(0.03, 0.03, 0.05) if on else (Color(MUTED, 0.45) if locked and tone == VIOLET else MUTED)
		if on:
			draw_rect(_local(box), tone)
		var px := _fit(font, String(side[1]), box.size.x * 0.9, maxi(9, int(box.size.y * 0.3)))
		draw_string(font, _local(box).position + Vector2(0.0, box.size.y * 0.48), String(side[1]),
			HORIZONTAL_ALIGNMENT_CENTER, box.size.x, px, ink)
		var sub_px := _fit(font, String(side[2]), box.size.x * 0.9, maxi(8, int(box.size.y * 0.17)))
		draw_string(font, _local(box).position + Vector2(0.0, box.size.y * 0.8), String(side[2]),
			HORIZONTAL_ALIGNMENT_CENTER, box.size.x, sub_px, ink)

## Größter Grad bis start, bei dem text in width paßt.
static func _fit(font: Font, text: String, width: float, start: int) -> int:
	var px := start
	while px > 8 and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > width:
		px -= 1
	return px
