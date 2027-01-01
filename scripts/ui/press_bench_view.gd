class_name PressBenchView
extends Control
## Die PRÄGEBANK (Pläne docs/plan_block_brett.md, docs/plan_werkstatt_kreuz.md): rechts am Vorrat das GEHÄUSE mit dem
## BRETT für den Block, den der Spieler auflegt (GameRun.bench_blocks; sechs Würfel als Spalten, Reihe r = Seite
## DieNet.LINE[r]), der Ziffern-Matrix, dem INFO-SCHIRM und den Tasten; darunter das KREUZ: der BLOCK mit vier Vierteln
## (ZAHLEN, MATERIAL, ESSENZEN, JOKER), je ein PLATZ, der zu seinem Lager außen offen ist, dazu Zahlen je Seltenheit und
## VERSCHMELZEN. Der Code rechnet über BOARDS Bretter (Bucht = Brett × BLOCK + Spalte); im Spiel ist es eines. Stempel
## stecken als RIEGEL (StampStick, gestellt von scene_root) in den Plätzen: die Bank MELDET nur, welcher aktiv ist
## (held), was geheftet ist (laid) und was wo steckt, samt Rechtecken in Display-Pixeln; die Körper bauen
## PressBenchBody und StampBlockBody. Gebucht wird in scene_root (press_requested → press_cards → play_steps).

signal plan_changed
signal press_requested
## Ein Stempel verläßt die Bank und fliegt heim ins Lager.
signal card_returned(uid: int)
## Ein Stempel rastet ein (Platz, Brett oder Fassung der Essenz).
signal docked(uid: int)
## Der ENDZIFFER-Schalter rastet (nur Anzeige).
signal digits_changed(on: bool)
## Ein Schlag der Zeremonie trifft Seite face der Bucht bay (Brett × BLOCK + Spalte).
signal struck(bay: int, face: int)
## Eine Essenz-Karte zündet an der Bucht bay (der Zünd-Moment für PressBenchBody.ignite_soul).
signal soul_struck(bay: int, essence_id: String)
## Ein Schlag trifft einen Block NEBEN der Bank (Überschlag, Flächenbrand): sein Platz im Vorrat blitzt.
signal block_struck(block: int)
## ENTLADEN schaltete um.
signal discharge_changed(on: bool)
## FERTIG: weiter in die Grube.
signal done_pressed
## Am Block: Halt einer Sorte gesetzt, VERSCHMELZEN gedrückt (die gemeinten Sorten).
signal stop_pressed(shelf: String, rarity: int)
signal merge_pressed(sorts: Array[String])

const BLOCK := 6
## Bretter der Bank: Bucht = Brett × BLOCK + Spalte.
const BOARDS := GameRun.BENCH_BLOCKS
## Das Brett in Zellen: Nummernschild, Fassung der Essenz, sechs Seiten.
const SOCKET_CELLS := 1.0
const PLATE_CELLS := 0.5
## Das Brett steht so tief unter der Oberkante des Fensters (u), damit es oben im Bild bleibt.
const BOARD_DROP_UNITS := 2.8
## Alle weiteren Maße in Welt: eine Brettzelle ist die Würfelkante 1,92 mal die Teilung der Spalte.
const BOARD_CELL_WORLD := 1.92 * DieBloom.LINE_PITCH
## Die Fuge zwischen zwei Brettern (nur mit BOARDS > 1).
const BOARD_GAP_WORLD := 0.6
## Das GEHÄUSE: Luft zum Vorrat, Rand, links der Streifen mit der Plakette, dann Brett, Matrix und Schirm.
const CASE_GAP := 0.55
const CASE_RIM := 0.2
const TAG_STRIP := 1.32
const TAG_SIZE := Vector2(0.85, 1.55)
const CASE_SEAM := 0.42
const MATRIX_WORLD := 8.8
const INFO_WORLD := 8.8
## Die Zeile der Tasten: ANWENDEN breit, die anderen teilen sich den Rest.
const KEYS_HIGH := 2.0
const KEYS_GAP := 0.35
const PRESS_WORLD := 7.4
## Das KREUZ: Luft zum Gehäuse, Fuge zwischen den Vierteln, Steg zwischen Block und Grube. Der Block steht hoch und
## ragt darum im Bild nach unten (CROSS_SHORT), die rechten Gruben reichen bis unter die sichtbare Kante des Gehäuses.
const CROSS_GAP := 0.42
const CROSS_SEAM := 0.46
const CROSS_FLANK := 0.45
const CROSS_SHORT := 0.25
const CROSS_LEFT_IN := 0.1
const CROSS_RIGHT_OUT := 0.25
const STORE_RIGHT_OUT := 1.0
## Ein Viertel: Namensband, der nach außen offene Platz, innen die fünf Zahlen und die Taste.
const HEAD_AT := Vector2(0.28, 0.18)
const HEAD_HIGH := 0.95
const INLET_AT := 1.42
const INLET := Vector2(2.75, 4.55)
## Der Platz faßt einen ganzen liegenden Riegel.
const SEAT_WORLD := Vector2(1.96, 4.51)
const SEAT_INSET := Vector2(0.4, 0.02)
const COUNTS_AT := 1.8
const COUNTS_HIGH := 1.15
const MERGE_AT := 3.4
const MERGE_HIGH := 1.65
const INNER_PAD := 0.2
## Der Riegel ALLES ragt nach hinten, und die vorderen Namensbänder rücken von ihm ab: er steht hoch.
const ALL_SIZE := Vector2(7.4, 1.2)
const ALL_BACK := 0.25
const HEAD_CLEAR := 0.14
## Die vier Plätze und die Sorte, die jeder nimmt; der JOKER nimmt jede, und nur er den Sonderbestand.
const READERS := 4
const JOKER := 3
const SLOT_SHELVES: Array[String] = [Engraving.CATEGORY_NUMBER, Engraving.CATEGORY_MATERIAL, Pack.SHELF_ESSENCE, Pack.SHELF_SPECIAL]
const SLOT_NAMES := ["ZAHLEN", "MATERIAL", "ESSENZEN", "JOKER"]
const JOKER_TINT := Color(0.9, 0.91, 0.98)
const SLOT_EMPTY := "leer"
const SLOT_KINDS := ["einen Zahlen-Stempel", "einen Material-Stempel", "eine Essenz"]
const SLOT_BODY := "Nimmt je Prägung %s."
const SLOT_BODY_JOKER := "Nimmt jeden Stempel, auch einen zweiten derselben Sorte. Nur hier geht Sonderbestand."
const SLOT_BODY_ARMED := "Der nächste Stempel aus einem beliebigen Lager kommt hierher."
const SLOT_SUB_ARMED := "scharf"
const ACTION_ARM := "Klick: scharf stellen"
const ACTION_DISARM := "Klick: wieder aus"
const JOKER_LINE := "nimmt jede Art"
const MERGE_TITLE := "VERSCHMELZEN"
const MERGE_TO := "bis %s"
const MERGE_OFF_LINE := "aus"
const MERGE_ALL_TITLE := "ALLES VERSCHMELZEN"
const ACTION_PLUG := "Klick: einsetzen"
const ACTION_SWAP := "Klick: einsetzen, %s fliegt heim"
const ACTION_KEEP := "Rechtsklick: behalten"
const ACTION_FREE := "Rechtsklick: wieder freigeben"
## Ein gesteckter, noch nicht gehefteter Stempel (kein Sitz im Plan).
const SEAT_READER := "reader"

const INK := Color(0.89, 0.9, 0.96)
const MUTED := Color(0.55, 0.58, 0.7)
const GOLD := Color(1.0, 0.72, 0.15)
## Entladen trägt die Farbe der Energie (CasinoStyle.ENERGY, hier ohne HDR).
const VIOLET := Color(0.68, 0.45, 1.0)
## So blaß steht ANWENDEN, solange nichts anzuwenden ist.
const KEY_IDLE := 0.7
const KEY_INK := Color(0.06, 0.05, 0.03)
## Schriftgrade in Tastenhöhen: 21 Display-px sind an der Station gut 12 Bildschirm-px.
const KEY_TITLE_SHARE := 0.44
const KEY_SUB_SHARE := 0.3
const KEY_WORD_SHARE := 0.4
const TOGGLE_ON := Color(0.3, 0.85, 0.95)
const HOVER_RIM := Color("#fff2b3")
const INVALID_RIM := Color("#ff4d4d")

const STEP_SOUL := "Klick auf einen Würfel · die Essenz läuft ein"
const SOUL_REPLACES := "Ersetzt %s"
const PRESS_TEXT := "ANWENDEN"
## Wo der Geist eines frisch gewählten Stempels liegt, bis der Zeiger aufs Brett kommt.
const HOME_CELL := Vector2i(2, 2)
const PRESS_DISCHARGE := "%d Prägungen"
const DISCHARGE_LINE := "Entladen: %d Prägungen auf %s · %d Energie"
const DISCHARGE_TEXT := "ENTLADEN"
const DISCHARGE_SUB_OFF := "aus"
const ALL_BLOCKS_TEXT := "allen Blöcken"
const FLASHOVER_TEXT := "%s (+%s %% weiterer)"
const PRESS_READY := "%d Stempel · %s"
const BLOCKS_TEXT := "Blöcke %d + %d"
const BLOCK_TEXT := "Block %d"
const RUNNING_TEXT := "WIRKT %d / %d"
const SKIP_TEXT := "Klick springt ans Ende"
const DIGITS_TEXT := "ENDZIFFER"
const DIGITS_SUB_ON := "157 → 7"
const DIGITS_SUB_OFF := "ganze Zahl"
const DIGITS_TITLE := "Endziffer"
const BLOCK_INFO_TITLE := "Block %d"
const BLOCK_INFO_SUB_ON := "liegt auf der Bank"
const BLOCK_INFO_SUB_PICK := "Klick legt ihn auf die Bank"
const BLOCK_INFO_SUB_LOCKED := "gesperrt"
const BLOCK_INFO_SUB_PRESSED := "schon geprägt"
const BLOCK_INFO_SUB_SECOND := "geprägt · Zweiter Druck frei"
const BLOCK_INFO_SECOND := "Ein Block darf in diesem Besuch zweimal geprägt werden."
const BLOCK_INFO_BODY := "Wähle, welcher Block auf die Bank kommt. Jeder Block nimmt eine Prägung je Besuch. Ein Wechsel schickt gesteckte Stempel heim."
const DONE_TEXT := "FERTIG"
const DONE_SUB := "zur Grube"
const DONE_BODY := "Fährt an die Grube. Die Werkstatt bleibt offen, bis du dort BEGINNEN drückst."
const DIGITS_BODY := "Zeigt auf dem Brett von jeder Zahl nur die letzte Ziffer – die zählt für Kombinationen. Nur Anzeige."
const STEP_CARD := "Stempel aus dem Lager wählen"
const STEP_ARMED := "Joker scharf – der nächste Stempel jeder Art geht hinein"
const STEP_NO_STAMP := "Keine Stempel im Lager – Nachschub gibt es an der Theke"
const STEP_NEXT_BLOCK := "Block geprägt – den nächsten im Vorrat wählen"
const STEP_SECOND := "Zweiter Druck frei – Stempel wählen"
const STEP_SECOND_READY := "Zweiter Druck – ANWENDEN drücken"
const STEP_LOCKED := "Die Etappe läuft – geprägt wird danach"
## Dieselben Gründe kurz, unter ANWENDEN.
const KEY_NO_STAMP := "Lager leer"
const KEY_LOCKED := "Etappe läuft"
const KEY_PICK := "Stempel wählen"
const KEY_SPENT := "schon geprägt"
const KEY_INVALID := "geht so nicht"
const KEY_UNPLACED := "noch %d setzen"
const KEY_SKIP := "Klick: ans Ende"
const STEP_PLACE := "Klick setzt · Rechtsklick dreht"
const STEP_READY := "Bereit – ANWENDEN drücken"
const ERROR_TEXTS := {
	"row": "Kein Block auf der Bank",
	"empty": "Erst einen Stempel einsetzen",
	"slots": "Je Prägung eine Zahl, ein Material, eine Essenz und ein Joker",
	"unplaced": "Erst jeden Stempel aufs Brett setzen oder mit Rechtsklick zurück ins Lager",
	"seat": "Falscher Platz",
	"duplicate": "Stempel liegt doppelt",
	"unknown_card": "Stempel nicht mehr im Lager",
	"no_charges": "Stempel ohne Ladung",
	"blind_forbidden": "Sonderstempel entladen nicht – nur aufs Brett",
	"energy": "Zu wenig Energie zum Entladen",
	"no_discharge": "Entladen braucht den Entlader",
	"soul_twice": "Eine Essenz je Würfel",
	"no_stamp": "Ohne Stempel-Form",
	"die": "Stempel aufs Brett legen",
	"placement": "Lage ungültig – drehen oder versetzen",
	"soul_needs_die": "Essenz auf einen Würfel legen",
	"soul_precise_only": "Essenzen entladen nicht – nur genau prägen",
	"banned": "Werkstattsperre",
	"spent": "Block schon geprägt – einen anderen im Vorrat wählen",
	"block": "Die Etappe läuft – die Bank ist zu",
	"board_catalyst": "Die Erdungsklemme steckt nur im Joker",
	"board_soul": "Essenzen auf die Fassung über einem Würfel",
}
## So lange blinkt eine Abweisung rot (Sekunden).
const DENY_TIME := 0.9

## Zeremonie: genaue Schläge schnell, blinde im Takt - 27 bleiben unter ~6 s.
const PRECISE_STEP := 0.22
const BLIND_STEP_MAX := 0.3
const BLIND_BUDGET := 5.0
const LINGER := 0.3
const FLASH_TIME := 0.35

var run: GameRun
var _layout: Dictionary = {}
var _origin := Vector2.ZERO
## Die Blöcke der Bretter (GameRun.bench_blocks, nachgeführt von sync_rows).
var _rows: Array[int] = []
## Der Block, den der Zeiger im Vorrat überfährt: die Matrix zeigt ihn (-1 = keiner).
var _peek_row := -1
## Das zuletzt überfahrene Brett: die Matrix zeigt seinen Block.
var _matrix_board := 0
## Angedockte Stempel in Dock-Reihenfolge: {uid, seat, col, row, cell, turns, cells, die, board, ids};
## die einer Essenz ist die Spalte auf ihrem Brett board.
var _laid: Array[Dictionary] = []
## Der Stempel in der Hand: {uid, cell (Griffzelle), turns}; {} = leer.
var _held: Dictionary = {}
var _pointer := Vector2(-1e9, -1e9)
var _hover_board := -1
var _hover_die := -1
var _hover_face := -1
## Die VERBINDUNG Matrix <-> Brett: das Brett, die gemeinte Zelle (Sitz, End-Ziffer; -1 = keine);
## Sitz -1 mit Ziffer aus der Matrix heißt: die ganze Zeile.
var _link_board := -1
var _link_seat := -1
var _link_digit := -1
## Zeigt der Zeiger auf die Matrix (dann leuchten die Platten) oder auf eine Platte?
var _link_from_matrix := false
var _digits := false
## Je Brett die gezeigten Würfel (BLOCK Plätze, null = leer).
var _shown: Array = []
## Bucht -> geänderte Seiten; Bucht -> neue Essenz.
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
## Steck-Reihenfolge der Plätze (uids; was die Bank verließ, filtert _plug_order).
var _order: Array[int] = []
var _reader_uids: Array[int] = [-1, -1, -1, -1]
## Die ganze Prägung entlädt statt genau zu prägen; geschrieben nur über set_discharge.
var discharge := false
## Der geheftete Stempel unter dem Zeiger: die Vorschau zeigt nur ihn (-1 = alle).
var _focus_uid := -1
## Der JOKER ist SCHARF: der nächste Stempel jeder Sorte geht in ihn.
var armed := false
## Der Platz, in den der Stempel unter dem Zeiger ginge (-1 = keiner).
var _target := -1
## Je Sorte die Zahlen und Tasten ihres Viertels (gemeldet von WorkshopView.merge_state): {counts, stop, ready}.
var goods := {}
var all_ready := false
var _info: WorkshopInfoView
var _info_key := ""
var _keys_drawn: Dictionary = {}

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

## Die ganze Werkstatt rechts und unter dem Vorrat. Oben das GEHÄUSE: Plakette, BRETT (sechs Spalten zu Nummernschild,
## Fassung, sechs Zellen; oben bündig mit der Fassung des Vorrats, rise über dem Loch), Matrix, INFO-SCHIRM, darunter die
## Tasten in einer Zeile. Darunter das KREUZ bis floor_y: in der Mitte der BLOCK, außen je Platz seine Grube, links
## höchstens bis left_limit (der Rahmen des Hubs). Die Zelle ist die Würfelkante (edge) mal LINE_PITCH; edge <= 0 = aus
## der Höhe gerechnet.
static func layout(pool: Rect2, u: float, edge := 0.0, rise := 0.0, floor_y := 0.0, left_limit := -1.0) -> Dictionary:
	var rows := BossStamp.BOARD_ROWS
	var column_cells := PLATE_CELLS + SOCKET_CELLS + float(rows)
	var drop := u * BOARD_DROP_UNITS
	var cell := edge * DieBloom.LINE_PITCH
	if cell <= 0.0:
		cell = maxf((pool.size.y + rise - drop * 2.0) / (column_cells + 1.6), 1.0)
	var w := cell / BOARD_CELL_WORLD  # Display-px je Welt
	var top := pool.position.y - rise + drop
	var case_x := pool.end.x + CASE_GAP * w
	var left := case_x + TAG_STRIP * w
	var board_h := cell * column_cells
	var board_w := cell * float(BLOCK)
	var gap := BOARD_GAP_WORLD * w
	var board := Rect2(Vector2(left, top), Vector2(board_w * float(BOARDS) + gap * float(BOARDS - 1), board_h))
	var boards: Array[Rect2] = []
	var bays: Array[Rect2] = []
	var nets: Array[Rect2] = []
	var sockets: Array[Rect2] = []
	var plates: Array[Rect2] = []
	for b in BOARDS:
		var x0 := left + float(b) * (board_w + gap)
		boards.append(Rect2(Vector2(x0, top), Vector2(board_w, board_h)))
		for i in BLOCK:
			var x := x0 + float(i) * cell
			plates.append(Rect2(Vector2(x, top), Vector2(cell, cell * PLATE_CELLS)))
			sockets.append(Rect2(Vector2(x, top + cell * PLATE_CELLS), Vector2(cell, cell * SOCKET_CELLS)))
			nets.append(Rect2(Vector2(x, top + cell * (PLATE_CELLS + SOCKET_CELLS)), Vector2(cell, cell * float(rows))))
			bays.append(Rect2(Vector2(x, top), Vector2(cell, board_h)))
	var tag := Rect2(Vector2(case_x + (TAG_STRIP - TAG_SIZE.x) * 0.5 * w, top), TAG_SIZE * w)
	# Matrix und Schirm stehen gleich hoch, die Tasten schließen mit dem Brett ab.
	var keys_y := board.end.y - KEYS_HIGH * w
	var tray_h := keys_y - CASE_SEAM * w - top
	var matrix := Rect2(board.end.x + CASE_SEAM * w, top, MATRIX_WORLD * w, tray_h)
	var info := Rect2(matrix.end.x + CASE_SEAM * w, top, INFO_WORLD * w, tray_h)
	var keys := Rect2(matrix.position.x, keys_y, info.end.x - matrix.position.x, KEYS_HIGH * w)
	var key_gap := KEYS_GAP * w
	var press := Rect2(keys.position, Vector2(PRESS_WORLD * w, keys.size.y))
	var small := (keys.end.x - press.end.x - key_gap * 2.0) * 0.5
	var digits := Rect2(press.end.x + key_gap, keys_y, small, keys.size.y)
	var done := Rect2(digits.end.x + key_gap, keys_y, small, keys.size.y)
	var unload := Rect2()
	if ExpansionRig.ENABLED:
		digits.size.x = (small - key_gap) * 0.5
		unload = Rect2(Vector2(digits.end.x + key_gap, keys_y), digits.size)
	var case := Rect2(case_x, top - CASE_RIM * w, info.end.x + CASE_SEAM * w - case_x, board_h + CASE_RIM * 2.0 * w)
	var out := {"cell": cell, "u": u, "bench": case, "tag": tag, "board": board, "boards": boards, "bays": bays, "nets": nets,
		"beds": bays, "sockets": sockets, "plates": plates, "matrix": matrix, "info": info, "keys": keys, "press": press,
		"digits": digits, "discharge": unload, "done": done}
	out.merge(_cross(case, board, w, cell / DieBloom.LINE_PITCH, floor_y, left_limit if left_limit >= 0.0 else pool.position.x))
	# Das Gehäuse steht hoch: über ihm bleibt Luft, sonst ragt seine Kante oben aus dem Bild.
	var area := case.merge(out["cross"]).expand(Vector2(case.position.x, top - drop))
	for store: Rect2 in out["stores"]:
		area = area.merge(store)
	out["area"] = area
	return out

## Das KREUZ unter dem Gehäuse: cross (der Block), quarters, heads, inlets (der offene Platz), seats, counts (je Viertel
## fünf Felder), merges, all, stores (je Platz seine Grube).
static func _cross(case: Rect2, board: Rect2, w: float, edge: float, floor_y: float, left_limit: float) -> Dictionary:
	var high: Array[float] = []
	for row in 2:
		high.append(maxf(StampStoreView.depth_for(edge, SLOT_SHELVES[row * 2]), StampStoreView.depth_for(edge, SLOT_SHELVES[row * 2 + 1])))
	var seam := CROSS_SEAM * w
	var bottom := maxf(floor_y, case.end.y + CROSS_GAP * w + high[0] + seam + high[1])
	var tops: Array[float] = [bottom - high[1] - seam - high[0], bottom - high[1]]
	var left := case.position.x + CROSS_LEFT_IN * w
	var right := board.end.x + CROSS_RIGHT_OUT * w
	var wide := (right - left - seam) * 0.5
	var out := {"cross": Rect2(left, tops[0], right - left, bottom - CROSS_SHORT * w - tops[0]), "quarters": [], "heads": [], "inlets": [],
		"seats": [], "counts": [], "merges": [], "stores": []}
	for k in READERS:
		var at_left := k % 2 == 0
		var row := k / 2
		var q := Rect2(left if at_left else right - wide, tops[row], wide, high[row] - (CROSS_SHORT * w if row == 1 else 0.0))
		out["quarters"].append(q)
		out["heads"].append(Rect2(q.position + (HEAD_AT + Vector2(0.0, HEAD_CLEAR * float(row))) * w, Vector2(wide - HEAD_AT.x * 2.0 * w, HEAD_HIGH * w)))
		var inlet := Rect2(q.position.x if at_left else q.end.x - INLET.x * w, q.position.y + INLET_AT * w, INLET.x * w, INLET.y * w)
		out["inlets"].append(inlet)
		var seat := SEAT_WORLD * w
		out["seats"].append(Rect2(Vector2(inlet.end.x - SEAT_INSET.x * w - seat.x if at_left else inlet.position.x + SEAT_INSET.x * w,
			inlet.end.y - SEAT_INSET.y * w - seat.y), seat))
		var x0 := (inlet.end.x if at_left else q.position.x) + INNER_PAD * w
		var inner := (q.end.x if at_left else inlet.position.x) - INNER_PAD * w - x0
		var counts: Array[Rect2] = []
		for rarity in Pack.RARITIES.size():
			counts.append(Rect2(x0 + inner * float(rarity) / float(Pack.RARITIES.size()), q.position.y + COUNTS_AT * w,
				inner / float(Pack.RARITIES.size()), COUNTS_HIGH * w))
		out["counts"].append(counts)
		out["merges"].append(Rect2(x0, q.position.y + MERGE_AT * w, inner, MERGE_HIGH * w))
		var flank := CROSS_FLANK * w
		var x := left_limit if at_left else right + flank
		out["stores"].append(Rect2(x, tops[row], (left - flank if at_left else case.end.x + STORE_RIGHT_OUT * w) - x, high[row]))
	var mid := Vector2((left + right) * 0.5, bottom - high[1] - seam * 0.5 - ALL_BACK * w)
	out["all"] = Rect2(mid - ALL_SIZE * w * 0.5, ALL_SIZE * w)
	return out

## Stellt das Fenster: es deckt Gehäuse und Kreuz, Klicks nimmt es nur auf hit_rects().
func place(pool: Rect2, u: float, edge := 0.0) -> void:
	place_layout(layout(pool, u, edge))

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

## Bucht-Index aus Brett und Spalte.
static func bay_of(board: int, slot: int) -> int:
	return board * BLOCK + slot

func bay_rect(i: int) -> Rect2:
	return _pick(_layout.get("bays", []), i)

func net_rect(i: int) -> Rect2:
	return _pick(_layout.get("nets", []), i)

func bed_rect(i: int) -> Rect2:
	return _pick(_layout.get("beds", []), i)

## Die Fassung der Essenz über der Bucht i.
func socket_rect(i: int) -> Rect2:
	return _pick(_layout.get("sockets", []), i)

## Der Sitz einer Essenz-Karte = die Fassung der Essenz.
func soul_rect(i: int) -> Rect2:
	return socket_rect(i)

func plate_rect(i: int) -> Rect2:
	return _pick(_layout.get("plates", []), i)

## Die Netz-Zelle = eine Würfelkante, ohne Fuge.
func cell_size() -> float:
	return float(_layout.get("cell", 0.0))

## Die Zelle von Seite face in Bucht i (Reihe = DieNet.LINE).
func net_cell_rect(i: int, face: int) -> Rect2:
	var row := DieNet.LINE.find(face)
	return board_cell_rect(Vector2i(i % BLOCK, row), i / BLOCK)

## Das Brett-Feld (Spalte, Reihe) auf Brett board.
func board_cell_rect(at: Vector2i, board := 0) -> Rect2:
	var net := net_rect(bay_of(board, at.x))
	return Rect2(net.position + Vector2(0.0, float(at.y) * cell_size()), Vector2.ONE * cell_size())

## Beide Bretter samt Fuge.
func board_rect() -> Rect2:
	return part_rect("board")

## Brett board allein.
func board_rect_of(board: int) -> Rect2:
	return _pick(_layout.get("boards", []), board)

## Viertel k des Blocks: alles darin, was nicht Zahl oder Taste ist, meint seinen Platz.
func reader_rect(k: int) -> Rect2:
	return _pick(_layout.get("quarters", []), k)

func head_rect(k: int) -> Rect2:
	return _pick(_layout.get("heads", []), k)

## Der zum Lager offene Ausschnitt des Viertels und darin der PLATZ des liegenden Riegels.
func inlet_rect(k: int) -> Rect2:
	return _pick(_layout.get("inlets", []), k)

func seat_rect(k: int) -> Rect2:
	return _pick(_layout.get("seats", []), k)

func count_rect(k: int, rarity: int) -> Rect2:
	var lists: Array = _layout.get("counts", [])
	return _pick(lists[k], rarity) if k >= 0 and k < lists.size() else Rect2()

func merge_rect(k: int) -> Rect2:
	return _pick(_layout.get("merges", []), k)

func merge_all_rect() -> Rect2:
	return part_rect("all")

func cross_rect() -> Rect2:
	return part_rect("cross")

func info_rect() -> Rect2:
	return part_rect("info")

func info_view() -> WorkshopInfoView:
	return _info

func matrix_rect() -> Rect2:
	return part_rect("matrix")

func matrix_view() -> BlockSummaryView:
	return _matrix

func press_rect() -> Rect2:
	return part_rect("press")

func digits_rect() -> Rect2:
	return part_rect("digits")

func discharge_rect() -> Rect2:
	return part_rect("discharge")

func done_rect() -> Rect2:
	return part_rect("done")

## Gesperrt von außen (scene_root: die Etappe läuft).
var choice_locked := false:
	set(value):
		if choice_locked == value:
			return
		choice_locked = value
		if value:
			armed = false
		queue_redraw()

## Block k auf der Bank wählbar? Nur mit Würfeln, bei offenem Laden und ohne Zeremonie.
func block_enabled(k: int) -> bool:
	return run != null and not choice_locked and _cer.is_empty() and k >= 0 and k < run.block_count() \
		and run.shop_open()

## Stand eines Blocks für sein Nummernschild am Vorrat: {number, selected, enabled, pressed, second (geprägt, aber der Zweite Druck
## ist noch frei), exists}.
func block_state(k: int) -> Dictionary:
	var exists := run != null and k < run.block_count()
	return {"number": k + 1, "selected": exists and row_of(0) == k, "enabled": block_enabled(k),
		"pressed": exists and run.pressed_blocks.has(k), "second": exists and _second_open(k), "exists": exists}

## Die Prägelampe von Block k: 1 = nimmt noch eine Prägung, 0 = verbraucht, -1 = keine (kein
## Block, hergegeben oder Etappe läuft).
func print_lamp(k: int) -> int:
	if run == null or k >= run.block_count() or not run.shop_open() or run.retired_blocks.has(k):
		return -1
	return 1 if run.block_pressable(k) else 0

## Das Täfelchen links am Brett: {text, free}; text "" = kein Block.
func tag_state() -> Dictionary:
	var row := row_of(0)
	return {"text": str(row + 1) if row >= 0 else "", "free": print_lamp(row) == 1}

## Block k ist geprägt und nimmt noch den Zweiten Druck.
func _second_open(k: int) -> bool:
	return run != null and run.pressed_blocks.has(k) and run.block_pressable(k)

func show_block_info(k: int) -> void:
	var state := block_state(k)
	var sub := BLOCK_INFO_SUB_ON if bool(state["selected"]) \
		else (BLOCK_INFO_SUB_PICK if bool(state["enabled"]) else BLOCK_INFO_SUB_LOCKED)
	if bool(state["pressed"]):
		sub = BLOCK_INFO_SUB_SECOND if bool(state["second"]) else BLOCK_INFO_SUB_PRESSED
	show_text_info({"title": BLOCK_INFO_TITLE % (k + 1), "sub": sub,
		"sub_tint": GOLD if bool(state["selected"]) else (MUTED if bool(state["enabled"]) else INVALID_RIM),
		"body": BLOCK_INFO_BODY + (" " + BLOCK_INFO_SECOND if run != null and run.second_press_open() else "")})

func show_done_info() -> void:
	show_text_info({"title": DONE_TEXT, "sub": DONE_SUB, "body": DONE_BODY})

## Die Nahsicht steht (scene_root): dann nennt die Ruhe den Weg zurück zum Lager.
var zoomed := false
const ZOOM_IN_TEXT := "Doppelklick: näher"
const ZOOM_OUT_TEXT := "Doppelklick: zurück zum Lager"

## Ob ein Doppelklick hier die Zoomstufe wechselt: nie auf Tasten, Plätzen oder gesetzten
## Stempeln, nie während der Prägung, mit einem Stempel in der Hand nur neben dem Brett.
func takes_zoom(pixel: Vector2) -> bool:
	if not _cer.is_empty():
		return false
	var kind := String(hit_at(pixel).get("kind", ""))
	return kind == "" or (kind in ["net", "bay"] and _held.is_empty())

## Was Klick und Zeiger trägt (Display-Pixel): Brett, Plätze, Tasten, Matrix. Unter den Tasten
## liegt der Info-Schirm, darum nie die ganze Bank.
func hit_rects() -> Array[Rect2]:
	var out: Array[Rect2] = []
	if _layout.is_empty():
		return out
	out.append(board_side_rect())
	for part: String in ["cross", "press", "digits", "discharge", "done", "matrix"]:
		out.append(part_rect(part))
	return out

## Die Brett-Seite des Gehäuses: von seiner linken Kante bis zur Matrix.
func board_side_rect() -> Rect2:
	var bench := part_rect("bench")
	return Rect2(bench.position, Vector2(board_rect().end.x - bench.position.x, bench.size.y))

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

## Der INFO-SCHIRM vergleicht einen Würfel vor und nach einer Essenz-Karte (note rot darunter).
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

## Die Ruhe des INFO-SCHIRMS: der nächste Schritt; beim Entladen, was es bringt.
func show_idle_info() -> void:
	if _cer.is_empty() and discharge_count() > 0:
		show_text_info({"title": WorkshopInfoView.IDLE_TITLE, "sub": discharge_line(),
			"sub_tint": VIOLET, "body": next_step_text()})
		return
	show_text_info({"title": WorkshopInfoView.IDLE_TITLE, "body": next_step_text(),
		"action": "" if not _cer.is_empty() else (ZOOM_OUT_TEXT if zoomed else ZOOM_IN_TEXT)})

func hint() -> String:
	return _hint

## Die Bucht, über der pixel liegt (-1 = keine).
func die_at(pixel: Vector2) -> int:
	for bay in BOARDS * BLOCK:
		if bay_rect(bay).has_point(pixel) and _die_exists(bay / BLOCK, bay % BLOCK):
			return bay
	return -1

## Das Brett unter pixel (Spalten samt Schild und Fassung; -1 = keins).
func board_at(pixel: Vector2) -> int:
	for b in BOARDS:
		var rect := board_rect_of(b)
		if rect.size.x > 0.0 and rect.has_point(pixel):
			return b
	return -1

## Der nächste Schritt der Bank, wenn der Zeiger nichts Eigenes trifft.
func next_step_text() -> String:
	if not _cer.is_empty():
		return SKIP_TEXT
	if _deny_left > 0.0 and _deny != "":
		return String(ERROR_TEXTS.get(_deny, _deny))
	if armed:
		return STEP_ARMED
	if not _held.is_empty():
		var pack := held_pack()
		return STEP_SOUL if pack != null and pack.targets_die() else STEP_PLACE
	if plan().is_empty():
		return String({"": STEP_SECOND if _second_open(row_of(0)) else STEP_CARD, "none": STEP_NO_STAMP, "locked": STEP_LOCKED,
			"next": STEP_NEXT_BLOCK, "spent": WorkshopInfoView.STEP_SPENT}[idle_block()])
	if plan_ready():
		return STEP_SECOND_READY if _second_open(row_of(0)) else STEP_READY
	if not unplaced_uids().is_empty():
		return String(ERROR_TEXTS["unplaced"])
	var err := error_text()
	return err if err != "" else STEP_PLACE

## Warum hier gerade kein Stempel zu wählen ist: "" (es geht), "locked", "none", "next" (nur dieser
## Block ist geprägt) oder "spent" (alle).
func idle_block() -> String:
	if choice_locked:
		return "locked"
	var stamps := false
	var grounded := false
	if run != null:
		for pack: Pack in run.owned_packs:
			stamps = stamps or (pack.charges > 0 and not pack.is_catalyst())
			grounded = grounded or pack.catalyst_id == Pack.CATALYST_GROUND
	if run != null and not run.press_allowed() and not (stamps and grounded):
		return "spent"
	if not stamps:
		return "none"
	return "" if grounded or run.block_pressable(row_of(0)) else "next"

## Welche Taste ruft: ANWENDEN, sobald der Plan steht, FERTIG, wenn hier nichts mehr zu tun ist;
## nie beide. Je Bild gefragt, nur ein Wechsel malt neu.
func key_state() -> Dictionary:
	var block := idle_block()
	var press := plan_ready() or not _cer.is_empty()
	var state := {"press": press, "done": not press and plan().is_empty() and _held.is_empty() and not block in ["", "next"],
		"block": block}
	if state != _keys_drawn:
		_keys_drawn = state
		queue_redraw()
	return state

# --- ZUSTAND ------------------------------------------------------------------------------

func set_run(game_run: GameRun) -> void:
	run = game_run
	_rows = run.bench_blocks() if run != null else [] as Array[int]
	clear()

## Folgt den Blöcken des Tisches (GameRun.bench_blocks). Wechseln sie, fliegt jeder angedockte
## Stempel heim; true = gewechselt.
func sync_rows() -> bool:
	var want: Array[int] = run.bench_blocks() if run != null else [] as Array[int]
	if want == _rows or not _cer.is_empty():
		return false
	_rows = want
	armed = false
	_hover_board = -1
	_hover_die = -1
	_hover_face = -1
	_matrix_board = 0
	set_discharge(false)
	return_laid()
	if not _held.is_empty():
		drop_held()
	_refresh()
	plan_changed.emit()
	return true

## Die Blöcke der Bretter (Brett 0, Brett 1).
func rows() -> Array[int]:
	return _rows.duplicate()

## Der Block auf Brett board (-1 = keiner).
func row_of(board: int) -> int:
	return _rows[board] if board >= 0 and board < _rows.size() else -1

## Hart: Hand, Dock, Brett und Zeremonie leer, ohne card_returned (der harte Weg räumt die Körper).
func clear() -> void:
	_laid.clear()
	_order.clear()
	_reader_uids = [-1, -1, -1, -1] as Array[int]
	armed = false
	_target = -1
	_focus_uid = -1
	_held = {}
	_hover_board = -1
	_hover_die = -1
	_hover_face = -1
	_cer = {}
	_flash.clear()
	_dock_flash = 0.0
	_deny = ""
	_deny_left = 0.0
	_before = []
	_press_stamps.clear()
	discharge = false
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

## Stellt den JOKER scharf: der nächste Stempel jeder Sorte geht in ihn (voll heißt Tausch).
func set_armed(on: bool) -> void:
	armed = on and _cer.is_empty() and not choice_locked

## Der Platz, in den ein Tipp diesen Stempel steckt: der scharfe Joker, sonst der eigene; Sonderbestand immer der Joker.
func target_of(pack: Pack) -> int:
	return JOKER if armed else SLOT_SHELVES.find(Pack.shelf_of(pack))

## Steckt einen Stempel des Lagers in seinen Platz (target_of) und macht ihn aktiv; was dort steckt, fliegt heim, scharf
## endet. false = gesperrt, unbekannt, ohne Ladung oder schon auf der Bank.
func pick_up(uid: int) -> bool:
	if run == null or not _cer.is_empty():
		return false
	var pack := run.pack_by_uid(uid)
	if pack == null or pack.charges < 1 or reserved_uids().has(uid):
		return false
	if discharge and _lock_of(pack) != "":
		deny(_lock_of(pack))
		return false
	var slot := target_of(pack)
	set_armed(false)
	var old := readers()[slot]
	if old >= 0:
		eject(old)
	_reader_uids[slot] = uid
	_order = _plug_order()
	_order.append(uid)
	if discharge:
		# Entladen kennt keine Lage: der Stempel steckt nur, ohne Geist.
		_laid.append(_reader_entry(uid, _grip(pack.stamp), 0))
		_refresh()
		docked.emit(uid)
		plan_changed.emit()
		return true
	if pack.is_catalyst():
		# Die Erdungsklemme steckt nur - eine Lage braucht sie nicht.
		_laid.append({"uid": uid, "seat": GameRun.PRESS_SEAT_CLAMP, "col": -1, "row": -1, "cell": 0,
			"turns": 0, "cells": [] as Array[Vector2i], "die": -1, "board": -1, "ids": []})
		_refresh()
		docked.emit(uid)
		plan_changed.emit()
		return true
	_park_held()
	_held = {"uid": uid, "cell": _grip(pack.stamp), "turns": 0, "at": HOME_CELL}
	_refresh()
	plan_changed.emit()
	return true

## Der aktive Stempel bleibt gesteckt, aber ohne Lage (sein Geist folgt dem Zeiger nicht mehr).
func _park_held() -> void:
	if _held.is_empty():
		return
	_laid.append(_reader_entry(int(_held["uid"]), int(_held["cell"]), int(_held["turns"])))
	_held = {}

static func _reader_entry(uid: int, cell: int, turns: int) -> Dictionary:
	return {"uid": uid, "seat": SEAT_READER, "col": -1, "row": -1, "cell": cell, "turns": turns,
		"cells": [] as Array[Vector2i], "die": -1, "board": -1, "ids": []}

## Macht einen gesteckten Stempel AKTIV: sein Geist folgt dem Zeiger (false = nicht gesteckt).
func activate(uid: int) -> bool:
	if not _cer.is_empty():
		return false
	if not _held.is_empty() and int(_held["uid"]) == uid:
		return true
	var index := _laid_index(uid)
	if index < 0:
		return false
	if discharge:
		return true
	_park_held()
	index = _laid_index(uid)
	var pack := run.pack_by_uid(uid) if run != null else null
	if pack != null and pack.is_catalyst():
		return false
	return lift(index, int(_laid[index]["cell"]))

## Zieht einen gesteckten Stempel aus seinem Platz (er fliegt heim).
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

## Die Stempel in den vier Plätzen (-1 = leer); pick_up setzt sie, hier fällt heraus, was die Bank verließ.
func readers() -> Array[int]:
	var reserved := reserved_uids()
	for k in READERS:
		if _reader_uids[k] >= 0 and not reserved.has(_reader_uids[k]):
			_reader_uids[k] = -1
	return _reader_uids.duplicate()

## Wo ein gesteckter Stempel steckt: Platz 0..READERS-1 oder -1.
func reader_of(uid: int) -> int:
	return readers().find(uid)

## Platz k samt seinem Viertel. Immer: {uid, name, slot_tint, next (hierher ginge der Stempel unter dem Zeiger), armed,
## count (Stempel im Lager), counts, stop, ready, discharge}; belegt dazu {tint, cells, turns, word, charges,
## charges_max, active, pinned, deny}; leer ist uid -1.
func reader_state(k: int) -> Dictionary:
	var uid := readers()[k] if k >= 0 and k < READERS else -1
	var pack := run.pack_by_uid(uid) if run != null and uid >= 0 else null
	var ware: Dictionary = goods.get(SLOT_SHELVES[k], {})
	var counts: Array = ware.get("counts", [0, 0, 0, 0, 0])
	var out := {"uid": -1, "name": SLOT_NAMES[k], "slot_tint": slot_tint(k), "next": k == _target, "armed": k == JOKER and armed,
		"count": counts.reduce(func(sum: int, n: int) -> int: return sum + n, 0), "counts": counts,
		"stop": int(ware.get("stop", GameRun.MERGE_OFF)), "ready": bool(ware.get("ready", false)), "discharge": discharge}
	if pack == null:
		return out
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
	out.merge({"uid": uid, "tint": StampStick.tint_of(pack), "form_tint": StampStoreView.form_tint(pack),
		"rarity": StampStick.rarity_tint(pack), "cells": StampStick.cells_of(pack, turns),
		"level": StampStick.level_of(pack), "turns": turns, "word": StampStoreView.window_word(pack), "essence": pack.essence_id, "charges": pack.charges,
		"charges_max": pack.charges_max, "active": active_uid() == uid, "pinned": pinned,
		"deny": 0.0 if pinned or deny_reason() != "unplaced" else _deny_left / DENY_TIME}, true)
	return out

static func slot_tint(k: int) -> Color:
	return JOKER_TINT if k == JOKER else StampStoreView.tint_of(SLOT_SHELVES[k])

## Ist das Lager von Platz k gedämpft? Sein Platz ist voll; scharf leuchten alle wieder.
func store_dimmed(k: int) -> bool:
	return readers()[k] >= 0 and not armed

## Der Stempel unter dem Zeiger im Lager (null = keiner): sein Ziel leuchtet.
func point_at_store(pack: Pack) -> void:
	_target = target_of(pack) if pack != null and _cer.is_empty() and not choice_locked else -1

## Was Klick und Rechtsklick mit diesem gelagerten Stempel täten.
func store_action(pack: Pack) -> String:
	if choice_locked or not _cer.is_empty():
		return ""
	var old := readers()[target_of(pack)]
	var plug := ACTION_PLUG if old < 0 else ACTION_SWAP % StampStoreView.window_word(run.pack_by_uid(old))
	return plug + "\n" + (ACTION_FREE if pack.kept else ACTION_KEEP)

## Der Zeiger liegt auf einem leeren Platz.
func show_slot_info(k: int) -> void:
	var title := String(SLOT_NAMES[k]).capitalize()
	if k != JOKER:
		show_text_info({"title": title, "body": SLOT_BODY % String(SLOT_KINDS[k])})
	elif armed:
		show_text_info({"title": title, "sub": SLOT_SUB_ARMED, "sub_tint": GOLD, "body": SLOT_BODY_ARMED, "action": ACTION_DISARM})
	else:
		show_text_info({"title": title, "body": SLOT_BODY_JOKER, "action": ACTION_ARM})

## Der Platz unter dem Pixel (-1 = keiner); Zahlen und Tasten des Viertels zählen nicht dazu.
func reader_at(pixel: Vector2) -> int:
	if not merge_hit(pixel).is_empty():
		return -1
	for k in READERS:
		if reader_rect(k).has_point(pixel):
			return k
	return -1

## Was am Block unter dem Pixel zum Verschmelzen gehört: {kind: stop (shelf, rarity), merge (shelf), all}; {} = nichts.
func merge_hit(pixel: Vector2) -> Dictionary:
	if merge_all_rect().has_point(pixel):
		return {"kind": "all"}
	for k in JOKER:
		if merge_rect(k).has_point(pixel):
			return {"kind": "merge", "shelf": SLOT_SHELVES[k]}
		for rarity: int in GameRun.MERGE_STOPS:
			if count_rect(k, rarity).has_point(pixel):
				return {"kind": "stop", "shelf": SLOT_SHELVES[k], "rarity": rarity}
	return {}

## Die Sorten, die eine Taste des Blocks meint.
static func sorts_of(hit: Dictionary) -> Array[String]:
	if hit["kind"] == "all":
		return GameRun.MERGE_SORTS.duplicate()
	return [hit["shelf"]] as Array[String]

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

## Die angedockten Stempel: [{uid, seat, col, row, cell, turns, cells, die, board, slot}] (slot =
## Platz in der Dock-Reihenfolge). Während der Zeremonie stehen sie, wie sie lagen.
func laid() -> Array[Dictionary]:
	var source: Array = _cer.get("laid", _laid) if not _cer.is_empty() else _laid
	var out: Array[Dictionary] = []
	for i in source.size():
		var entry: Dictionary = (source[i] as Dictionary).duplicate()
		entry["slot"] = i
		out.append(entry)
	return out

## Der Stempel in der Hand: {uid, board, col, row, cell, turns, cells, valid, over, pixel, reason};
## over = "board", "soul" oder "" (dann folgt er dem Zeiger); board = das Brett unter dem Zeiger.
## {} = leere Hand.
func held() -> Dictionary:
	if _held.is_empty():
		return {}
	var pack := held_pack()
	var out := {"uid": int(_held["uid"]), "board": -1, "col": -1, "row": -1, "cell": int(_held["cell"]),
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
		var bay := _soul_bay_at(pixel)
		if bay < 0:
			return {}
		var board := bay / BLOCK
		var slot := bay % BLOCK
		var reason := ""
		if not _die_exists(board, slot):
			reason = "soul_needs_die"
		elif _soul_on(board, slot) >= 0:
			reason = "soul_twice"
		return {"over": "soul", "board": board, "col": slot, "valid": reason == "", "reason": reason,
			"cells": [Vector2i(slot, -1)] as Array[Vector2i]}
	var at: Vector2i = _held.get("at", HOME_CELL)
	var hit := cell_at(pixel)
	if not hit.is_empty():
		at = Vector2i(int(hit["die"]), DieNet.LINE.find(int(hit["face"])))
	if pack.is_catalyst() or pack.stamp == null:
		return {"over": "board", "board": 0, "col": at.x, "row": at.y, "valid": false,
			"reason": "board_catalyst", "cells": [at] as Array[Vector2i]}
	at = _clamped(pack.stamp, at, int(_held["cell"]), int(_held["turns"]))
	var lay := {"col": at.x, "row": at.y, "cell": int(_held["cell"]), "turns": int(_held["turns"])}
	var cells := _lay_cells(pack.stamp, lay)
	var reason := ""
	if cells.is_empty():
		reason = "placement"
		cells = _raw_cells(pack.stamp, lay)
	else:
		# Gültig nur, wo JEDES Bank-Brett Würfel trägt: die Lage gilt beiden.
		for field in cells:
			for board in _rows.size():
				if not _die_exists(board, field.x):
					reason = "placement"
	return {"over": "board", "board": 0, "col": at.x, "row": at.y, "cells": cells,
		"valid": reason == "", "reason": reason}

## Schiebt die Griffzelle so, daß die ganze Form im Brett liegt: der Rand hält sie auf.
static func _clamped(stamp: BossStamp, at: Vector2i, cell: int, turns: int) -> Vector2i:
	var offs := stamp.offsets(turns)
	if cell < 0 or cell >= offs.size():
		return at
	var low := Vector2i(1 << 20, 1 << 20)
	var high := -low
	for off in offs:
		low = low.min(off - offs[cell])
		high = high.max(off - offs[cell])
	var top := Vector2i(BossStamp.BOARD_COLUMNS - 1, BossStamp.BOARD_ROWS - 1)
	# Paßt die Form nicht ganz hinein, gewinnt der obere linke Rand.
	return Vector2i(maxi(mini(at.x, top.x - high.x), -low.x), maxi(mini(at.y, top.y - high.y), -low.y))

## Die Bucht, über deren Fassung oder Spalte pixel liegt (-1 = keine).
func _soul_bay_at(pixel: Vector2) -> int:
	for bay in BOARDS * BLOCK:
		if socket_rect(bay).has_point(pixel) or bay_rect(bay).has_point(pixel):
			return bay
	return -1

## Der Laid-Eintrag einer Essenz auf Brett board, Spalte slot (-1 = keiner).
func _soul_on(board: int, slot: int) -> int:
	for i in _laid.size():
		if String(_laid[i]["seat"]) == GameRun.PRESS_SEAT_SOUL and int(_laid[i]["die"]) == slot \
				and int(_laid[i]["board"]) == board:
			return i
	return -1

## Der gesteckte Stempel unter pixel - sein Abdruck auf einem Brett, seine Fassung oder sein Platz:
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
		if seat == GameRun.PRESS_SEAT_SOUL \
				and soul_rect(bay_of(int(entry["board"]), int(entry["die"]))).has_point(pixel):
			return {"index": i, "cell": 0}
	return {"index": -1, "cell": 0}

## Dockt den Stempel in der Hand dort, wo der Zeiger steht. false = ungültig (blinkt rot).
func dock_held() -> bool:
	if _held.is_empty() or not _cer.is_empty():
		return false
	var h := held()
	if String(h["over"]) == "" or (String(h["over"]) == "board" and cell_at(_pointer).is_empty()):
		return false
	if not bool(h["valid"]):
		deny(String(h["reason"]))
		return false
	var uid := int(h["uid"])
	var entry := {"uid": uid, "col": int(h["col"]), "row": int(h["row"]), "cell": int(h["cell"]),
		"turns": int(h["turns"]), "cells": h["cells"], "die": -1, "board": -1, "ids": []}
	match String(h["over"]):
		"board":
			entry["seat"] = GameRun.PRESS_SEAT_BOARD
			entry["ids"] = _ids_at(_columns_of(h["cells"]), _all_boards())
		"soul":
			entry["seat"] = GameRun.PRESS_SEAT_SOUL
			entry["die"] = int(h["col"])
			entry["board"] = int(h["board"])
			entry["col"] = -1
			entry["row"] = -1
			entry["ids"] = _ids_at([int(h["col"])], [int(h["board"])])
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
	var at := HOME_CELL
	if String(entry["seat"]) != GameRun.PRESS_SEAT_SOUL and not (entry["cells"] as Array).is_empty():
		cell = clampi(grip, 0, (entry["cells"] as Array).size() - 1)
		at = (entry["cells"] as Array)[cell]
	_held = {"uid": int(entry["uid"]), "cell": cell, "turns": int(entry["turns"]), "at": at}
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

## Stempelungen je Stempel des Plans, wenn die Prägung entlädt (sonst leer).
func discharge_counts() -> Array[int]:
	var out: Array[int] = []
	if not discharge or run == null:
		return out
	for entry in plan():
		var pack := run.pack_by_uid(int(entry["uid"]))
		if pack != null and GameRun.discharge_refusal(pack) == "":
			out.append(run.discharge_shots(pack))
	return out

func discharge_count() -> int:
	var sum := 0
	for n in discharge_counts():
		sum += n
	return sum

## „Entladen: k Prägungen auf Blöcke 1 + 2 · n Energie“.
func discharge_line() -> String:
	var counts := discharge_counts()
	if counts.is_empty():
		return ""
	return DISCHARGE_LINE % [discharge_count(), discharge_blocks_text(), discharge_cost()]

## Welche Blöcke das Entladen trifft: die Bank, mit Flächenbrand alle, mit Überschlag die Chance dazu.
func discharge_blocks_text() -> String:
	if run == null:
		return ""
	if run.rig.firmware(Patch.WILDFIRE):
		return ALL_BLOCKS_TEXT
	var flash := minf(run.rig.sum(Patch.FLASHOVER), 100.0)
	if flash > 0.0:
		return FLASHOVER_TEXT % [blocks_text(), Patch.number(flash)]
	return blocks_text()

## Energie, die das Entladen kostet (1 je gestecktem Stempel).
func discharge_cost() -> int:
	return reserved_uids().size() * ExpansionRig.DISCHARGE_ENERGY

## Steht die Taste ENTLADEN (nur mit dem Entlader)?
func discharge_available() -> bool:
	return run != null and run.rig.discharge_allowed()

## Warum ENTLADEN gerade nicht geht ("" = es geht): ein gesteckter Stempel, der nie entlädt.
func discharge_lock() -> String:
	if not discharge_available():
		return "no_discharge"
	for uid in reserved_uids():
		var reason := _lock_of(run.pack_by_uid(uid))
		if reason != "":
			return reason
	return ""

static func _lock_of(pack: Pack) -> String:
	if pack == null:
		return ""
	match GameRun.discharge_refusal(pack):
		"":
			return ""
		"soul":
			return GameRun.PRESS_SOUL_PRECISE_ONLY
	return "blind_forbidden"

## Der EINE Schreiber von discharge. An: jede Lage fällt, die Stempel bleiben in ihren Plätzen;
## gesperrt nennt die Abweisung den Grund. false = nicht geschaltet.
func set_discharge(on: bool) -> bool:
	if on == discharge:
		return true
	if not _cer.is_empty():
		return false
	if on:
		var lock := discharge_lock()
		if lock != "":
			deny(lock)
			return false
		_park_held()
		for i in _laid.size():
			var entry := _laid[i]
			_laid[i] = _reader_entry(int(entry["uid"]), int(entry["cell"]), int(entry["turns"]))
		_focus_uid = -1
	discharge = on
	_refresh()
	discharge_changed.emit(on)
	plan_changed.emit()
	return true

## Entlädt die Zeremonie gerade (blinde Schläge)?
func discharging() -> bool:
	if not _cer.is_empty():
		return bool(_cer.get("blind", false))
	return false

## „Blöcke 2 + 3“ (Nummern ab 1).
func blocks_text() -> String:
	if _rows.size() >= 2:
		return BLOCKS_TEXT % [_rows[0] + 1, _rows[1] + 1]
	return BLOCK_TEXT % (_rows[0] + 1) if not _rows.is_empty() else ""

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

func _die_exists(board: int, slot: int) -> bool:
	if run == null or board < 0 or board >= _rows.size() or slot < 0 or slot >= BLOCK:
		return false
	return _rows[board] * BLOCK + slot < run.owned_pool.size()

func _all_boards() -> Array:
	return range(_rows.size())

## Der Zeiger über der Bank (Display-Pixel).
func hover_at(pixel: Vector2) -> void:
	var hit := cell_at(pixel)
	var bay := die_at(pixel)
	var board := int(hit.get("board", bay / BLOCK if bay >= 0 else -1))
	var die := int(hit.get("die", bay % BLOCK if bay >= 0 else -1))
	var face := int(hit.get("face", -1))
	var moved := pixel != _pointer
	_pointer = pixel
	if board != _hover_board or die != _hover_die or face != _hover_face:
		_hover_board = board
		_hover_die = die
		_hover_face = face
		moved = true
	var over := board_at(pixel)
	if over >= 0 and over < _rows.size() and over != _matrix_board:
		_matrix_board = over
		_sync_matrix()
	if not _held.is_empty():
		var near := nearest_cell(pixel)
		if near.x >= 0:
			_held["at"] = near
	if moved and not _held.is_empty():
		_follow_ghost()
	_follow_focus()
	_follow_link()

## Das Brettfeld (Spalte, Reihe), das pixel am nächsten liegt; außerhalb das nächste am Rand.
## (-1, -1) = kein Brett oder der Zeiger ist fort.
func nearest_cell(pixel: Vector2) -> Vector2i:
	var cell := cell_size()
	if cell <= 0.0 or absf(pixel.x) > 1e8 or absf(pixel.y) > 1e8:
		return Vector2i(-1, -1)
	var origin := net_rect(bay_of(0, 0)).position
	return Vector2i(clampi(int(floorf((pixel.x - origin.x) / cell)), 0, BLOCK - 1),
		clampi(int(floorf((pixel.y - origin.y) / cell)), 0, DieNet.LINE.size() - 1))

## Das Brett, dessen Block die Matrix gerade zeigt (-1 = ein fremder Block).
func _matrix_link_board() -> int:
	return _rows.find(matrix_row()) if _cer.is_empty() else -1

## Die Matrix-Zelle unter dem Zeiger bzw. die der überfahrenen Platte.
func _follow_link() -> void:
	var board := _matrix_link_board()
	var seat := -1
	var digit := -1
	var from_matrix := false
	if board >= 0:
		var hit := matrix_cell_at(_pointer)
		if not hit.is_empty():
			seat = int(hit["die"])
			digit = int(hit["digit"])
			from_matrix = true
		elif _hover_board == board and _hover_face >= 0 and _hover_die >= 0:
			var def := _shown_at(board, _hover_die)
			if def != null:
				seat = _hover_die
				digit = absi(int(def.faces[_hover_face])) % 10
	_set_link(board if digit >= 0 else -1, seat, digit, from_matrix)

func _set_link(board: int, seat: int, digit: int, from_matrix: bool) -> void:
	if board == _link_board and seat == _link_seat and digit == _link_digit \
			and from_matrix == _link_from_matrix:
		return
	_link_board = board
	_link_seat = seat
	_link_digit = digit
	_link_from_matrix = from_matrix
	_sync_matrix()

## Löst die Verbindung (der Zeiger ist fort), ohne den Stempel in der Hand zu bewegen.
func clear_link() -> void:
	_set_link(-1, -1, -1, false)

## Die Matrix-Zelle unter einem Display-Pixel: {die, digit}; über Ziffer oder Summe einer Zeile
## {die: -1, digit}; {} = keine.
func matrix_cell_at(pixel: Vector2) -> Dictionary:
	var rect := matrix_rect()
	if not rect.has_point(pixel):
		return {}
	var board := _matrix_link_board()
	var line := _matrix.row_at(pixel - rect.position)
	if line >= 0:
		return {"die": -1, "digit": line} if board >= 0 else {}
	var seat := _matrix.die_at(pixel - rect.position)
	var digit := _matrix.digit_at(pixel - rect.position)
	if seat < 0 or digit < 0 or not _die_exists(board, seat):
		return {}
	return {"die": seat, "digit": digit}

## Die Seiten der Spalte slot auf Brett board, die die überfahrene Matrix-Zelle bzw. -Zeile meint.
func linked_faces(board: int, slot: int) -> Array[int]:
	var out: Array[int] = []
	if not _link_from_matrix or board != _link_board or (_link_seat >= 0 and slot != _link_seat):
		return out
	var def := _shown_at(board, slot)
	if def == null:
		return out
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

## Der Zeiger über einer Netz-Zelle (Brett, Spalte, Seite; -1 = keine) — für Tests ohne Pixel.
func hover_cell(board: int, die_slot: int, face: int) -> void:
	if not _die_exists(board, die_slot):
		hover_at(Vector2(-1e9, -1e9))
		return
	var bay := bay_of(board, die_slot)
	var rect := net_rect(bay) if face < 0 else net_cell_rect(bay, face)
	hover_at(rect.get_center())

## Der Geist des aktiven Stempels wechselte die Lage: die Vorschau rechnet neu.
func _follow_ghost() -> void:
	var h := held()
	var key := "%s|%s|%s|%s|%s|%s" % [h.get("over", ""), h.get("board", -1), h.get("col", -1),
		h.get("row", -1), h.get("turns", 0), h.get("valid", false)]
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

## Die Instanz-Ids der gebuchten Würfel in den Spalten cols, Brett für Brett.
func _ids_at(cols: Array, boards: Array) -> Array:
	var booked := _booked()
	var out := []
	for board: int in boards:
		for col: int in cols:
			var def := _at(booked, board, col)
			out.append(def.get_instance_id() if def != null else 0)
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
	if run == null or _rows.is_empty() or not _cer.is_empty():
		return
	var gone: Array[int] = []
	for i in range(_laid.size() - 1, -1, -1):
		var entry := _laid[i]
		var ids: Array = entry.get("ids", [])
		if ids.is_empty():
			continue
		var soul := String(entry["seat"]) == GameRun.PRESS_SEAT_SOUL
		var now := _ids_at([int(entry["die"])], [int(entry["board"])]) if soul \
			else _ids_at(_columns_of(entry["cells"]), _all_boards())
		if now != ids:
			gone.append(int(entry["uid"]))
			_laid.remove_at(i)
	_refresh()
	for uid in gone:
		card_returned.emit(uid)
	if not gone.is_empty():
		plan_changed.emit()

## Der WÜRFEL-GEIST einer Essenz-Karte in der Hand: {board, die, essence, tint, hover}; {} = keiner.
func soul_ghost() -> Dictionary:
	var pack := held_pack()
	if pack == null or not pack.targets_die():
		return {}
	var h := held()
	if String(h["over"]) != "soul" or not bool(h["valid"]):
		return {}
	return {"slice": -1, "board": int(h["board"]), "die": int(h["col"]), "essence": pack.essence_id,
		"tint": StampShapeView.soul_glow(pack.essence_id), "hover": true}

## Essenz-Tausch an der Bucht bay: {old, fresh, replaces}; fresh "" = keine Essenz kommt.
func soul_compare(bay: int) -> Dictionary:
	var board := bay / BLOCK if bay >= 0 else -1
	var slot := bay % BLOCK if bay >= 0 else -1
	var def: DieDefinition = _at(_booked(), board, slot) if run != null else null
	var old := def.essence_id if def != null else ""
	var fresh := ""
	var on := _soul_on(board, slot)
	if on >= 0 and run != null:
		var pack := run.pack_by_uid(int(_laid[on]["uid"]))
		fresh = pack.essence_id if pack != null else ""
	var g := soul_ghost()
	if not g.is_empty() and int(g["board"]) == board and int(g["die"]) == slot:
		fresh = String(g["essence"])
	var replaces := ""
	if fresh != "" and old != "" and old != fresh:
		var essence := Essence.by_id(old)
		replaces = SOUL_REPLACES % (essence.display_name if essence != null else old)
	return {"old": old, "fresh": fresh, "replaces": replaces}

## Der Plan im Sitz-Format: Brett (Heft-Reihenfolge), Essenzen, Erdungsklemme; slice = Platz im Plan.
## Eine Essenz trägt ihren Pool-Index und ihr Brett (block). Beim Entladen jeder gesteckte Stempel
## in Steck-Reihenfolge, ohne Lage.
func plan() -> Array:
	var out: Array = []
	if discharge:
		for uid in _plug_order():
			out.append({"uid": uid, "slice": out.size()})
		return out
	for seat: String in [GameRun.PRESS_SEAT_BOARD, GameRun.PRESS_SEAT_SOUL, GameRun.PRESS_SEAT_CLAMP]:
		for entry in _laid:
			if String(entry["seat"]) != seat:
				continue
			var item := {"uid": int(entry["uid"]), "seat": seat, "slice": out.size(),
				"col": -1, "row": -1, "cell": 0, "turns": 0, "die": -1}
			if seat == GameRun.PRESS_SEAT_BOARD:
				item["col"] = int(entry["col"])
				item["row"] = int(entry["row"])
				item["cell"] = int(entry["cell"])
				item["turns"] = int(entry["turns"])
			elif seat == GameRun.PRESS_SEAT_SOUL:
				var board := int(entry["board"])
				item["die"] = row_of(board) * BLOCK + int(entry["die"])
				item["block"] = board
			out.append(item)
	return out

func plan_error() -> String:
	if run == null:
		return "row"
	return run.press_plan_error(plan(), discharge)

func error_text() -> String:
	return String(ERROR_TEXTS.get(plan_error(), ""))

func plan_ready() -> bool:
	return not plan().is_empty() and unplaced_uids().is_empty() and plan_error() == ""

## Gesteckte Stempel ohne Platz (in der Hand oder nur gesteckt): solange einer fehlt, prägt
## nichts - sonst verfiele die eine Prägung des Blocks ohne ihn.
func unplaced_uids() -> Array[int]:
	var out: Array[int] = []
	if discharge or not _cer.is_empty():
		return out
	if not _held.is_empty():
		out.append(int(_held["uid"]))
	for entry in _laid:
		if String(entry["seat"]) == SEAT_READER:
			out.append(int(entry["uid"]))
	return out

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

## Der INFO-SCHIRM über ENTLADEN: was es bringt bzw. warum es gesperrt ist, darunter die Regel.
func show_discharge_info() -> void:
	var lock := "" if discharge else discharge_lock()
	var sub := discharge_line() if discharge else String(ERROR_TEXTS.get(lock, DISCHARGE_SUB_OFF))
	show_text_info({"title": Expansion.name_of(Expansion.ENTLADER), "sub": sub,
		"sub_tint": INVALID_RIM if lock != "" else VIOLET, "body": Expansion.RULES[Expansion.ENTLADER]})

## Dreht der Rechtsklick gerade einen Stempel (Stempel-Karte in der Hand, keine Zeremonie)?
func can_rotate() -> bool:
	var pack := held_pack()
	return (pack != null and pack.stamp != null and pack.stamp.size() > 1 and not pack.targets_die()
		and _cer.is_empty())

## Die gezeigten Würfel, Bucht für Bucht (Brett × BLOCK + Spalte; null = leer).
func shown_dice() -> Array:
	var out: Array = []
	for board in BOARDS:
		for slot in BLOCK:
			out.append(_shown_at(board, slot))
	return out

func _shown_at(board: int, slot: int) -> DieDefinition:
	return _at(_shown, board, slot)

static func _at(per_board: Array, board: int, slot: int) -> DieDefinition:
	if board < 0 or board >= per_board.size() or slot < 0:
		return null
	var dice: Array = per_board[board]
	return dice[slot] if slot < dice.size() else null

## Je Brett die gebuchten Würfel seines Blocks (BLOCK Plätze, null = leer).
func _booked() -> Array:
	var out: Array = []
	for board in BOARDS:
		var dice: Array = []
		for slot in BLOCK:
			dice.append(run.owned_pool[_rows[board] * BLOCK + slot] if _die_exists(board, slot) else null)
		out.append(dice)
	return out

static func _empty_boards() -> Array:
	var out: Array = []
	for board in BOARDS:
		var dice: Array = []
		dice.resize(BLOCK)
		out.append(dice)
	return out

## Das ERGEBNIS der angedockten Stempel (Brett und Essenzen), je Brett.
func _preview() -> Array:
	var shots := plan()
	if _focus_uid >= 0:
		shots = shots.filter(func(e: Dictionary) -> bool: return int(e["uid"]) == _focus_uid)
	var h := held()
	if String(h.get("over", "")) == "board" and bool(h["valid"]):
		shots.append({"uid": int(h["uid"]), "seat": GameRun.PRESS_SEAT_BOARD, "slice": shots.size(),
			"col": int(h["col"]), "row": int(h["row"]),
			"cell": int(h["cell"]), "turns": int(h["turns"]), "die": -1})
	var boards: Array = run.press_preview(shots)["boards"]
	var out := _empty_boards()
	for board in mini(boards.size(), BOARDS):
		var dice: Array = boards[board]
		for slot in mini(dice.size(), BLOCK):
			(out[board] as Array)[slot] = dice[slot]
	return out

static func _differs(a: DieDefinition, b: DieDefinition, face: int) -> bool:
	return (a.faces[face] != b.faces[face] or a.materials[face] != b.materials[face]
		or a.levels[face] != b.levels[face])

static func _signature(def: DieDefinition) -> String:
	if def == null:
		return "-"
	return var_to_str([def.faces, def.materials, def.levels, def.essence_id])

func _refresh() -> void:
	_changed.clear()
	_soul_changed.clear()
	if run == null or _rows.is_empty():
		_shown = _empty_boards()
	elif not _cer.is_empty():
		_shown = (_cer["dice"] as Array).duplicate()
	else:
		_shown = _preview()
		var booked := _booked()
		for board in BOARDS:
			for slot in BLOCK:
				var shown := _at(_shown, board, slot)
				var was := _at(booked, board, slot)
				if shown == null or was == null:
					continue
				var faces: Array = []
				for face in 6:
					if _differs(shown, was, face):
						faces.append(face)
				if not faces.is_empty():
					_changed[bay_of(board, slot)] = faces
				if shown.essence_id != was.essence_id:
					_soul_changed[bay_of(board, slot)] = true
	_follow_link()
	_sync_matrix()
	queue_redraw()

## Die Matrix zeigt den überfahrenen Block des Vorrats (-1 = keiner; dann den des zuletzt
## überfahrenen Bretts).
func hover_block(row: int) -> void:
	if row == _peek_row:
		return
	_peek_row = row
	_follow_link()
	_sync_matrix()

func matrix_row() -> int:
	if _peek_row >= 0 and run != null and _cer.is_empty() and _peek_row * BLOCK < run.owned_pool.size():
		return _peek_row
	return row_of(clampi(_matrix_board, 0, maxi(_rows.size() - 1, 0)))

func _sync_matrix() -> void:
	var row := matrix_row()
	var board := _rows.find(row)
	if board >= 0:
		var link := _link_board == board
		# In der Zeremonie ist schon gebucht: verglichen wird mit dem Stand davor.
		var before: Array = []
		if run != null:
			var stand := _before if not _cer.is_empty() else _booked()
			before = stand[board] if board < stand.size() else []
		_matrix.show_block(_shown[board] if board < _shown.size() else [], _link_digit if link else -1,
			_link_seat if link else -1, row * BLOCK + 1, before)
		return
	var dice: Array = []
	for slot in BLOCK:
		var index := row * BLOCK + slot
		dice.append(run.owned_pool[index] if run != null and row >= 0 and index < run.owned_pool.size() else null)
	_matrix.show_block(dice, -1, -1, maxi(row, 0) * BLOCK + 1)

# --- MELDUNG je Spalte ---------------------------------------------------------------------

## Was die Platten der Spalte slot auf Brett board zeigen sollen: der gezeigte Würfel (Zeremonie >
## ERGEBNIS > gebucht), geänderte Seiten, je angedocktem Brett-Stempel {slot, tint, faces} (die
## Seiten unter ihm, auf beiden Brettern), Schlag-Blitze {face: Anteil}, die Essenz-Vorschau,
## ghost {faces, valid, tint, mirror} = der aktive Stempel unter dem Zeiger (mirror auf dem anderen
## Brett), linked = die Seiten der überfahrenen Matrix-Zelle. {} ohne Block.
func bay_state(board: int, slot: int) -> Dictionary:
	if slot < 0 or slot >= BLOCK or board < 0 or board >= _rows.size() or run == null:
		return {}
	var bay := bay_of(board, slot)
	var out := {"board": board, "slot": slot, "bay": bay, "index": _rows[board] * BLOCK + slot,
		"exists": _die_exists(board, slot), "die": _shown_at(board, slot),
		"changed": (_changed.get(bay, []) as Array).duplicate(), "ghost": {}, "pins": [],
		"flash": {}, "discharge": discharging(), "soul_changed": _soul_changed.has(bay),
		"soul_ghost": {}, "soul_pin": {}, "digits": _digits, "linked": linked_faces(board, slot)}
	if not _cer.is_empty():
		for key: String in _flash:
			var parts := key.split(":")
			if int(parts[0]) == bay:
				out["flash"][int(parts[1])] = clampf(float(_flash[key]), 0.0, 1.0)
		return out
	for entry in laid():
		var pack := run.pack_by_uid(int(entry["uid"]))
		if pack == null or (_focus_uid >= 0 and int(entry["uid"]) != _focus_uid):
			continue
		var seat := String(entry["seat"])
		if seat == GameRun.PRESS_SEAT_SOUL and int(entry["die"]) == slot and int(entry["board"]) == board:
			out["soul_pin"] = {"slice": int(entry["slot"]), "essence": pack.essence_id,
				"tint": StampShapeView.soul_glow(pack.essence_id)}
		elif seat == GameRun.PRESS_SEAT_BOARD:
			var faces := _faces_in(entry["cells"], slot)
			if not faces.is_empty():
				out["pins"].append({"slice": int(entry["slot"]), "tint": StampStoreView.pack_tint(pack),
					"faces": faces})
	var sg := soul_ghost()
	if not sg.is_empty() and int(sg["board"]) == board and int(sg["die"]) == slot:
		out["soul_ghost"] = {"essence": sg["essence"], "tint": sg["tint"]}
	var h := held()
	if String(h.get("over", "")) == "board":
		var faces := _faces_in(h["cells"], slot)
		var pack := held_pack()
		if not faces.is_empty() and pack != null:
			out["ghost"] = {"faces": faces, "valid": bool(h["valid"]), "hover": false,
				"mirror": int(h["board"]) != board, "tint": StampStoreView.pack_tint(pack)}
	return out

## Die FLÄCHE des Stempels in der Hand über dem Brett: {board, cells (nur Felder auf dem Brett),
## tint, valid}; {} = keiner. Der Körper leuchtet daraus die ganze Form samt Fugen aus.
func ghost_area() -> Dictionary:
	if not _cer.is_empty() or run == null:
		return {}
	var h := held()
	var pack := held_pack()
	if String(h.get("over", "")) != "board" or pack == null:
		return {}
	var cells: Array[Vector2i] = []
	for at: Vector2i in h["cells"]:
		if at.x >= 0 and at.x < BLOCK and at.y >= 0 and at.y < DieNet.LINE.size():
			cells.append(at)
	if cells.is_empty():
		return {}
	return {"board": int(h["board"]), "cells": cells, "valid": bool(h["valid"]),
		"tint": StampStoreView.pack_tint(pack)}

## Die FLÄCHEN der gehefteten Stempel in Legefolge: [{cells, tint}]; unter dem Zeiger nur dessen.
func pin_areas() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not _cer.is_empty() or run == null:
		return out
	for entry in laid():
		var pack := run.pack_by_uid(int(entry["uid"]))
		if pack == null or String(entry["seat"]) != GameRun.PRESS_SEAT_BOARD \
				or (_focus_uid >= 0 and int(entry["uid"]) != _focus_uid):
			continue
		out.append({"cells": (entry["cells"] as Array).duplicate(), "tint": StampStoreView.pack_tint(pack)})
	return out

## Führt der Spieler gerade einen Stempel? Dann treten Vorrat und nicht getroffene Platten zurück.
func aiming() -> bool:
	return _cer.is_empty() and not _held.is_empty()

## Die Seite (col, row) auf Brett board: {face, die, value, changed, under}; under = Tönung des
## angedockten Stempels darüber (null = keiner).
func face_state(board: int, col: int, row: int) -> Dictionary:
	if row < 0 or row >= DieNet.LINE.size():
		return {}
	var face := int(DieNet.LINE[row])
	var state := bay_state(board, col)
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
		if not unplaced_uids().is_empty():
			deny("unplaced")
		elif _cer.is_empty() and not plan().is_empty():
			deny(plan_error())
		return false
	_before = _copies(_booked())
	_press_stamps.clear()
	for entry: Dictionary in plan():
		var pack := run.pack_by_uid(int(entry["uid"]))
		if pack != null and pack.stamp != null and not pack.targets_die():
			_press_stamps[int(entry["slice"])] = pack.stamp
	_press_terms = run.card_stamp_terms()
	set_armed(false)
	press_requested.emit()
	return true

static func _copies(per_board: Array) -> Array:
	var out: Array = []
	for dice: Array in per_board:
		var copy: Array = []
		for def: Variant in dice:
			copy.append((def as DieDefinition).instantiate() if def != null else null)
		out.append(copy)
	return out

## Die Schläge der Zeremonie: alle Schritte derselben Lage (shot) schlagen auf beiden Brettern
## zugleich ein.
static func _beats(steps: Array) -> Array:
	var by_shot := {}
	var shots: Array[int] = []
	for step: Dictionary in steps:
		var shot := int(step.get("shot", shots.size()))
		if not by_shot.has(shot):
			by_shot[shot] = []
			shots.append(shot)
		(by_shot[shot] as Array).append(step)
	shots.sort()
	var out: Array = []
	for shot in shots:
		out.append(by_shot[shot])
	return out

static func _blind_beat(beat: Array) -> bool:
	return not beat.is_empty() and String((beat[0] as Dictionary).get("mode", "")) == GameRun.PRESS_BLIND

## Läßt die Stempelungen aus press_cards nacheinander einschlagen; der Lauf ist schon gebucht,
## die Anzeige hält den alten Stand bis zum Einschlag, die Stempel bleiben bis zum Ende liegen.
## done läuft am Ende (auch nach skip).
func play_steps(steps: Array, done: Callable = Callable()) -> void:
	var dice: Array = _before
	if dice.size() != BOARDS:
		dice = _copies(_booked())
	var beats := _beats(steps)
	var blind := 0
	for beat: Array in beats:
		if _blind_beat(beat):
			blind += 1
	_hover_board = -1
	_hover_die = -1
	_hover_face = -1
	var kept: Array = _laid.duplicate(true)
	_laid.clear()
	# Nach jeder Prägung prägt die Bank wieder genau.
	if discharge:
		discharge = false
		discharge_changed.emit(false)
	_cer = {"beats": beats, "laid": kept, "index": 0, "time": 0.0, "next": 0.0, "done": done,
		"dice": dice, "blind": blind > 0, "blind_step": minf(BLIND_STEP_MAX, BLIND_BUDGET / float(maxi(blind, 1)))}
	_before = []
	plan_changed.emit()
	if beats.is_empty():
		_finish()
		return
	set_process(true)
	_refresh()

func ceremony_running() -> bool:
	return not _cer.is_empty()

## (gespielte Schläge, alle Schläge); ein Schlag trifft beide Bretter.
func ceremony_progress() -> Vector2i:
	if _cer.is_empty():
		return Vector2i.ZERO
	return Vector2i(int(_cer["index"]), (_cer["beats"] as Array).size())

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
	var board := int(step.get("board", 0))
	var all_dice: Array = _cer["dice"]
	if board < 0:
		block_struck.emit(int(step.get("block", -1)))
		return
	if board >= all_dice.size():
		return
	var dice: Array = all_dice[board]
	var from := int(step.get("slice", -1))
	var stamp: BossStamp = _press_stamps.get(from)
	var essence := String(step.get("essence", ""))
	if String(step.get("mode", "")) == GameRun.PRESS_BLIND:
		_dock_flash = 1.0
	if essence != "":
		var slot := int(step.get("die", -1)) - row_of(board) * BLOCK
		if slot >= 0 and slot < dice.size() and dice[slot] != null:
			CardStamping.apply_essence(dice[slot], essence)
			soul_struck.emit(bay_of(board, slot), essence)
	elif stamp != null and int(step.get("col", -1)) >= 0:
		CardStamping.apply_board(dice, stamp, int(step["col"]), int(step["row"]), int(step["cell"]),
			int(step["turns"]), _press_terms)
		for glow: Dictionary in step.get("afterglow", []):
			var def: DieDefinition = dice[int(glow["slot"])] if int(glow["slot"]) < dice.size() else null
			if def != null:
				def.faces[int(glow["face"])] += int(glow["add"])
	for hit: Dictionary in step.get("touched", []):
		var bay := bay_of(board, int(hit["slot"]))
		_flash["%d:%d" % [bay, int(hit["face"])]] = 1.0
		struck.emit(bay, int(hit["face"]))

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
	var beats: Array = _cer["beats"]
	var struck_now := false
	while int(_cer["index"]) < beats.size() and float(_cer["time"]) >= float(_cer["next"]):
		var beat: Array = beats[int(_cer["index"])]
		_cer["index"] = int(_cer["index"]) + 1
		_cer["next"] = float(_cer["next"]) + (float(_cer["blind_step"]) if _blind_beat(beat) else PRECISE_STEP)
		for step: Dictionary in beat:
			_impact(step)
		struck_now = true
	if struck_now:
		_refresh()
	if int(_cer["index"]) >= beats.size() and float(_cer["time"]) >= float(_cer["next"]) + LINGER:
		_finish()
		return
	queue_redraw()

## Gesamtdauer einer Zeremonie (für Tests und den Aufrufer).
static func ceremony_time(steps: Array) -> float:
	var beats := _beats(steps)
	var blind := 0
	for beat: Array in beats:
		if _blind_beat(beat):
			blind += 1
	var beat_time := minf(BLIND_STEP_MAX, BLIND_BUDGET / float(maxi(blind, 1)))
	return float(blind) * beat_time + float(beats.size() - blind) * PRECISE_STEP + LINGER

# --- EINGABE ------------------------------------------------------------------------------

## Die Brett-Zelle unter einem Display-Pixel: {board, die = Spalte, bay, face}; {} = keine.
func cell_at(pixel: Vector2) -> Dictionary:
	var cell := cell_size()
	if cell <= 0.0:
		return {}
	for bay in BOARDS * BLOCK:
		var net := net_rect(bay)
		if not net.has_point(pixel) or not _die_exists(bay / BLOCK, bay % BLOCK):
			continue
		var row := clampi(int(floorf((pixel.y - net.position.y) / cell)), 0, DieNet.LINE.size() - 1)
		return {"board": bay / BLOCK, "die": bay % BLOCK, "bay": bay, "face": int(DieNet.LINE[row])}
	return {}

## Was unter einem Display-Pixel liegt: {kind: reader/stop/merge/all/stamp/net/bay/press/digits, index, face}; index
## einer Zelle oder Bucht ist die Bucht.
func hit_at(pixel: Vector2) -> Dictionary:
	var merge := merge_hit(pixel)
	if not merge.is_empty():
		return merge
	var reader := reader_at(pixel)
	if reader >= 0:
		return {"kind": "reader", "index": reader, "uid": int(reader_state(reader)["uid"])}
	var on := laid_at(pixel)
	if int(on["index"]) >= 0:
		return {"kind": "stamp", "index": int(on["index"]), "cell": int(on["cell"])}
	var hit := cell_at(pixel)
	if not hit.is_empty():
		return {"kind": "net", "index": int(hit["bay"]), "face": int(hit["face"])}
	var bay := die_at(pixel)
	if bay >= 0:
		return {"kind": "bay", "index": bay, "face": -1}
	if press_rect().has_point(pixel):
		return {"kind": "press", "index": 0}
	if digits_rect().has_point(pixel):
		return {"kind": "digits", "index": 0}
	if discharge_available() and discharge_rect().has_point(pixel):
		return {"kind": "discharge", "index": 0}
	if done_rect().has_point(pixel):
		return {"kind": "done", "index": 0}
	return {}

## Ein Linksklick (Display-Pixel): docken, zurück in die Hand, Joker scharf stellen, verschmelzen, ANWENDEN, ENDZIFFER, FERTIG.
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
	if kind == "discharge":
		set_discharge(not discharge)
		return true
	if kind == "done":
		done_pressed.emit()
		return true
	if kind == "stop":
		if not choice_locked:
			stop_pressed.emit(String(hit["shelf"]), int(hit["rarity"]))
		return true
	if kind in ["merge", "all"]:
		if all_ready if kind == "all" else bool((goods.get(hit["shelf"], {}) as Dictionary).get("ready", false)):
			merge_pressed.emit(sorts_of(hit))
		return true
	if kind == "reader":
		if int(hit["index"]) == JOKER:
			set_armed(not armed)
		if int(hit["uid"]) >= 0:
			activate(int(hit["uid"]))
		return true
	if not _held.is_empty():
		var over := String(held()["over"])
		if over == "soul" or (over == "board" and not cell_at(pixel).is_empty()):
			dock_held()
			return true
		return false
	if kind == "stamp":
		return activate(int(_laid[int(hit["index"])]["uid"]))
	return false

## Ein Rechtsklick: über einem Platz zieht er dessen Stempel heraus (er fliegt heim); sonst dreht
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
	var title := PRESS_TEXT
	var keys := key_state()
	var sub := KEY_INVALID
	if plan().is_empty():
		sub = String({"": KEY_PICK, "none": KEY_NO_STAMP, "locked": KEY_LOCKED,
			"next": KEY_SPENT, "spent": KEY_SPENT}[keys["block"]])
	if not unplaced_uids().is_empty():
		sub = KEY_UNPLACED % unplaced_uids().size()
	if not _cer.is_empty():
		var at := ceremony_progress()
		title = RUNNING_TEXT % [at.x, at.y]
		sub = KEY_SKIP
	elif ready:
		sub = PRESS_READY % [_laid.size(), blocks_text()]
		if discharge_count() > 0:
			sub = PRESS_DISCHARGE % discharge_count()
	var called := bool(keys["press"])
	var tone := VIOLET if discharging() or discharge else GOLD
	# Die rufende Taste ist voll golden, sonst nur ein Wort auf dunklem Grund.
	if called:
		draw_rect(_local(press), tone)
	_draw_line(font, press, 0.4, title, KEY_TITLE_SHARE, KEY_INK if called else Color(MUTED, KEY_IDLE))
	_draw_line(font, press, 0.77, sub, KEY_SUB_SHARE, KEY_INK if called else MUTED)
	var key := digits_rect()
	tone = TOGGLE_ON if _digits else INK
	_draw_word(font, key, DIGITS_TEXT, tone)
	if discharge_available():
		_draw_discharge_key(font)
	_draw_word(font, done_rect(), DONE_TEXT, GOLD if bool(keys["done"]) else INK)

## EIN Wort mittig auf einer kleinen Taste.
func _draw_word(font: Font, key: Rect2, text: String, tone: Color) -> void:
	_draw_line(font, key, 0.5, text, KEY_WORD_SHARE, tone)

## Eine Zeile in Höhe at (Anteil der Taste).
func _draw_line(font: Font, key: Rect2, at: float, text: String, share: float, tone: Color) -> void:
	var px := _fit(font, text, key.size.x * 0.92, maxi(8, int(key.size.y * share)))
	draw_string(font, _local(key).position + Vector2(0.0, key.size.y * at + float(px) * 0.36), text,
		HORIZONTAL_ALIGNMENT_CENTER, key.size.x, px, tone)

## ENTLADEN in derselben Schrift wie ENDZIFFER: violett, solange es an ist.
func _draw_discharge_key(font: Font) -> void:
	var key := discharge_rect()
	var locked := not discharge and discharge_lock() != ""
	var tone := VIOLET if discharge else (INVALID_RIM if locked else MUTED)
	_draw_word(font, key, DISCHARGE_TEXT, tone)

## Größter Grad bis start, bei dem text in width paßt.
static func _fit(font: Font, text: String, width: float, start: int) -> int:
	var px := start
	while px > 8 and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > width:
		px -= 1
	return px
