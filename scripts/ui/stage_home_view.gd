class_name StageHomeView
extends HubPainter
## Die HEIMSEITE des Hubs, Bilder und Zahlen statt Sätzen. Von oben: Geld, Energie (HubView) und die Hände; die Lampen gegen
## den Boss; das REGISTER; je Viertel eine Platte mit seinen Breiten und seinem Boss; die Beute der Etappe als Licht-Zeichen.
## Lampen und Bits sind Körper (BossBoardBody), hier stehen nur ihre Plätze und Zahlen. Sätze kommen erst unter dem Zeiger.
## Von der Grube aus sieht der Spieler nur bis PIT_SIGHT.

## Zeichenmaße bei einer Breite von WIDE.
const WIDE := 1050.0
const SIDE := 44.0
const PIT_SIGHT := 270.0
const HEAD_Y := 20.0
const HEAD_HIGH := 84.0
const HANDS_WIDE := 300.0
const HANDS_FONT := 74
const HANDS_WORD_FONT := 46
const STAGE_TOP := 112.0
const STAGE_END := 1134.0
const TITLE_FONT := 50
const CAPTION_FONT := 41

## Die Boss-Kette: je Zeile PER_LINE Lampen in LINES_ROOM. Was kürzere Ketten übrig lassen, rückt in die Fugen: die Beute beginnt
## immer gleich hoch.
## Sehr lange (hohe Stufen) stehen mit halb so großen Lampen doppelt so dicht.
const PER_LINE := 16
const LAMPS_TOP := 178.0
## Höchstens so weit rückt die Kette selbst hinab, sonst sähe man sie von der Grube aus nicht.
const DROP_MAX := 40.0
const CHAIN_WIDE := 742.4
## Höhe einer Zeile gegen den Abstand zweier Lampen.
const LINE_STEP := 1.12
const LINES_ROOM := 260.0
const REGISTER_HIGH := 64.0
const PLATE_HIGH := 196.0
const PLATE_GAP := 12.0
const WIDTHS_FONT := 72
const BOSS_FONT := 54
const STROKE := 8.0
const AHEAD := Color(0.47, 0.53, 0.68)
const PLATE := Color(0.1, 0.105, 0.17)

## Die Größen eines Zeichens, von denen die erste gilt, in der alle Platz haben.
const TILES: Array[float] = [60.0, 52.0, 44.0, 36.0, 28.0]
const TILE_GAP := 7.0
const LOOT_WIDE := 890.0
const POP_TIME := 0.35

const SAY_HIGH := 146.0
const LINE_FONT := 47
const HINT_FONT := 38
const HINT_STEP := 38.0
const ROW_FONT := 42
const ROW_STEP := 46.0
const MATRIX_HIGH := 426.0
const WORTH_Y := 1144.0
const WORTH_HIGH := 80.0
const WORTH_WIDE := 300.0
const WORTH_FONT := 50
const WORTH_WORD_FONT := 40
const MARK_RADIUS := 15.0

## Was der Zeiger auf der Seite trifft; SPOT_QUARTER und SPOT_PIECE tragen dahinter ihre Nummer.
const SPOT_HANDS := "hands"
const SPOT_BOSS := "boss"
const SPOT_REGISTER := "register"
const SPOT_WORTH := "worth"
const SPOT_MARKS := "marks"
const SPOT_QUARTER := "quarter:"
const SPOT_PIECE := "piece:"

## Der Bestand liegt über der Seite: nur der Kopf bleibt.
var veiled := false:
	set(value):
		if veiled != value:
			veiled = value
			queue_redraw()
## Ein Wurf liegt.
var rolling := false:
	set(value):
		if rolling != value:
			rolling = value
			queue_redraw()
var spot := "":
	set(value):
		if spot != value:
			spot = value
			queue_redraw()
## Der Spieler steht nicht am Hub: er sieht nur den oberen Rand der Seite.
var far := false:
	set(value):
		if far != value:
			far = value
			queue_redraw()

var _state: Dictionary = {}
## Beleg der gezeigten Hand ({} = keine).
var _preview: Dictionary = {}
## Was die Körper gerade zeigen ({lamps, register}); ohne Körper gilt der Stand.
var _board: Dictionary = {}
var _loot: Array = []
var _held := 0
## Je Zeichen, wie lange es noch aufblitzt.
var _pops: Dictionary = {}

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)
	set_process(false)

## preview = Beleg der gezählten Hand, solange sie noch nicht gebucht ist.
func set_state(state: Dictionary, preview := {}) -> void:
	if state == _state and preview == _preview:
		return
	_state = state
	_preview = preview
	queue_redraw()

func state() -> Dictionary:
	return _state

## Was Kette und Register gerade zeigen (BossBoardBody.shown), hinter dem Stand, solange Bits fliegen.
func set_board(shown: Dictionary) -> void:
	if shown != _board:
		_board = shown
		queue_redraw()

func board() -> Dictionary:
	if not _board.is_empty():
		return _board
	var hub := StageText.hub_of(_state)
	return {"lamps": int(hub.get("lamps", 0)), "register": int(hub.get("register", 0))}

## Die Stücke der Etappe ({kind, tier}); die letzten held fliegen noch, ihr Platz steht schon.
func set_loot(loot: Array, held := 0) -> void:
	held = clampi(held, 0, loot.size())
	if loot == _loot and held == _held:
		return
	var was := shown_pieces()
	_loot = loot.duplicate()
	_held = held
	for i in range(was, shown_pieces()):
		_pops[i] = POP_TIME
	for i: int in _pops.keys():
		if i >= shown_pieces():
			_pops.erase(i)
	set_process(not _pops.is_empty())
	queue_redraw()

## So viele Zeichen liegen da.
func shown_pieces() -> int:
	return _loot.size() - _held

func settle_hard() -> void:
	_pops.clear()
	set_process(false)
	queue_redraw()

func _process(delta: float) -> void:
	for i: int in _pops.keys():
		_pops[i] -= delta
		if _pops[i] <= 0.0:
			_pops.erase(i)
	set_process(not _pops.is_empty())
	queue_redraw()

func boss_length() -> int:
	return int(StageText.hub_of(_state).get("boss_length", PER_LINE))

func plan() -> Dictionary:
	return layout(size, boss_length())

## Mitte des Zeichens i in eigenen Pixeln, auch wenn es noch fliegt.
func loot_point(i: int) -> Vector2:
	return _tile(i, _loot.size()).get_center()

## Die Auskunft unter dem Zeiger, {} = keine.
func lines() -> Dictionary:
	match spot:
		SPOT_HANDS:
			return StageText.peek_hands(_state)
		SPOT_BOSS:
			return StageText.peek_boss(_state)
		SPOT_REGISTER:
			return StageText.peek_register(_state)
		SPOT_WORTH:
			return StageText.peek_prestige(_state)
		SPOT_MARKS:
			return StageText.peek_choices(_state)
	if spot.begins_with(SPOT_QUARTER):
		return StageText.peek_quarter(_state, spot.trim_prefix(SPOT_QUARTER).to_int())
	var i := spot.trim_prefix(SPOT_PIECE).to_int() if spot.begins_with(SPOT_PIECE) else -1
	return StageText.peek_piece(_loot[i]) if i >= 0 and i < shown_pieces() else {}

## Die Matrix des Neuwurfs deckt Platten und Beute, solange ein Wurf liegt und der Zeiger auf den Händen steht.
func shows_matrix() -> bool:
	return rolling and spot == SPOT_HANDS

func spot_at(at: Vector2) -> String:
	if veiled or _state.is_empty() or size.x <= 0.0:
		return ""
	var rects := plan()
	if StageText.running(_state) and (rects["hands"] as Rect2).has_point(at):
		return SPOT_HANDS
	if (rects["title"] as Rect2).merge(rects["lamps"]).has_point(at):
		return SPOT_BOSS
	if (rects["register"] as Rect2).merge(rects["caption"]).has_point(at):
		return SPOT_REGISTER
	var plates: Array = rects["plates"]
	for q in plates.size():
		if (plates[q] as Rect2).has_point(at):
			return SPOT_QUARTER + str(q)
	if (rects["worth"] as Rect2).has_point(at) and not StageText.prestige_card(_state).is_empty():
		return SPOT_WORTH
	if (rects["marks"] as Rect2).has_point(at) and not StageText.choice_marks(_state).is_empty():
		return SPOT_MARKS
	for i in shown_pieces():
		if _tile(i, _loot.size()).has_point(at):
			return SPOT_PIECE + str(i)
	return ""

## Rechtecke in eigenen Pixeln: head (Geld und Energie), hands, stage (alles unter dem Kopf), title, lamps, register, caption,
## plates (vier), loot_title, loot, say_up und say (die Tafel eines Satzes, über den Platten oder der Beute), say_far (am Kopf),
## matrix, foot; worth und marks nur mit Prestige.
static func layout(area: Vector2, length := PER_LINE) -> Dictionary:
	var grid := chain_grid(length)
	var k := area.x / WIDE
	var wide := WIDE - SIDE * 2.0
	var bottom := area.y / maxf(k, 0.001)
	var chain := float(grid["high"])
	var spare := LINES_ROOM - chain
	var drop := minf(DROP_MAX, spare * 0.25)
	var air := (spare - drop) / 3.0
	var lamps := LAMPS_TOP + drop
	var left := (WIDE - CHAIN_WIDE) * 0.5
	var register := lamps + chain + 34.0 + air
	var caption := register + REGISTER_HIGH + 8.0
	var plates := caption + 66.0 + air
	var loot := plates + PLATE_HIGH + 30.0 + air
	var end := WORTH_Y - 8.0 if Prestige.ENABLED else bottom - 16.0
	var each := (wide - PLATE_GAP * 3.0) / 4.0
	var tiles: Array[Rect2] = []
	for q in 4:
		tiles.append(_rect(SIDE + (each + PLATE_GAP) * q, plates, each, PLATE_HIGH, k))
	return {"unit": k,
		"head": _rect(SIDE, HEAD_Y, wide - HANDS_WIDE, HEAD_HIGH, k),
		"hands": _rect(WIDE - SIDE - HANDS_WIDE, HEAD_Y, HANDS_WIDE, HEAD_HIGH, k),
		"stage": _rect(SIDE, STAGE_TOP, wide, STAGE_END - STAGE_TOP, k),
		"title": _rect(left, lamps - 60.0, CHAIN_WIDE, 52.0, k),
		"lamps": _rect(left, lamps, CHAIN_WIDE, chain, k),
		"register": _rect(left, register, CHAIN_WIDE, REGISTER_HIGH, k),
		"caption": _rect(left, caption, CHAIN_WIDE, 40.0, k),
		"plates": tiles,
		"loot_title": _rect(SIDE, loot, wide, 42.0, k),
		"loot": _rect(SIDE, loot + 54.0, LOOT_WIDE, maxf(end - loot - 54.0, TILES.back()), k),
		"say_up": _rect(SIDE, plates + (PLATE_HIGH - SAY_HIGH) * 0.5, wide, SAY_HIGH, k),
		"say": _rect(SIDE, loot, wide, SAY_HIGH, k),
		"say_far": _rect(SIDE, 106.0, wide, 70.0, k),
		"matrix": _rect(SIDE, plates, wide, MATRIX_HIGH, k),
		"worth": _rect(SIDE, WORTH_Y, WORTH_WIDE, WORTH_HIGH, k),
		"marks": _rect(SIDE + WORTH_WIDE + 40.0, WORTH_Y, WORTH_WIDE, WORTH_HIGH, k),
		"foot": _rect(SIDE, STAGE_END, wide, maxf(bottom - STAGE_END, 0.0), k)}

## Das Raster der Kette: {per (Lampen je Zeile), lines, high (Höhe aller Zeilen in Einheiten der Seite)}.
static func chain_grid(length: int) -> Dictionary:
	var per := PER_LINE
	while true:
		var lines := maxi(1, ceili(float(length) / float(per)))
		var high := CHAIN_WIDE / float(per) * LINE_STEP * lines
		if high <= LINES_ROOM:
			return {"per": per, "lines": lines, "high": high}
		per *= 2
	return {}

static func _rect(x: float, y: float, w: float, h: float, k: float) -> Rect2:
	return Rect2(x * k, y * k, w * k, h * k)

## Zeichen i von count im Feld area; k = Pixel je Einheit. Reicht auch die kleinste Größe nicht, rücken die Zeilen zusammen.
static func tile_rect(area: Rect2, i: int, count: int, k: float) -> Rect2:
	var side := 0.0
	var columns := 1
	var high := 0.0
	for edge in TILES:
		side = edge * k
		var pitch := (edge + TILE_GAP) * k
		columns = maxi(1, floori((area.size.x + TILE_GAP * k) / pitch))
		var lines := ceili(float(count) / float(columns))
		high = pitch
		if lines * pitch - TILE_GAP * k <= area.size.y:
			break
		high = (area.size.y - side) / float(maxi(1, lines - 1))
	return Rect2(area.position + Vector2(float(i % columns) * (side + TILE_GAP * k), float(i / columns) * high), Vector2.ONE * side)

func _tile(i: int, count: int) -> Rect2:
	var rects := plan()
	return tile_rect(rects["loot"], i, count, float(rects["unit"]))

func _draw() -> void:
	if size.x < 40.0 or _state.is_empty():
		return
	var rects := plan()
	var k := float(rects["unit"])
	_hands(rects["hands"], k)
	if veiled:
		return
	var said := lines()
	if not (far and not said.is_empty()):
		_boss(rects["title"], k)
	_register(rects["caption"], k)
	if not shows_matrix():
		_quarters(rects["plates"], k)
		_pieces(rects, k)
		_worth(rects["worth"], StageText.prestige_card(_state), k)
		_marks(rects["marks"], StageText.choice_marks(_state), k)
		if not said.is_empty():
			_say(rects, said, k)

## „4 Hände“ rechts oben, die Zahl groß.
func _hands(box: Rect2, k: float) -> void:
	var said := StageText.hands_figure(_state)
	if said.is_empty():
		return
	var base := box.position.y + 64.0 * k
	var word := _text(Vector2(box.end.x, base), said[1], HANDS_WORD_FONT * k, MUTED, 2, box.size.x * 0.68)
	_text(Vector2(box.end.x - word - 14.0 * k, base), said[0], HANDS_FONT * k, StageText.tone_color(said[2]), 2)

func _boss(box: Rect2, k: float) -> void:
	var base := box.position.y + 42.0 * k
	var won := StageText.run_won(_state)
	var count := _text(Vector2(box.end.x, base), StageText.boss_count(_state, int(board()["lamps"])), TITLE_FONT * k, INK, 2)
	_text(Vector2(box.position.x, base), StageText.boss_title(_state), TITLE_FONT * k, GREEN if won else AMBER, 0, box.size.x - count - 30.0 * k)

func _register(box: Rect2, k: float) -> void:
	var per := int(StageText.hub_of(_state).get("per_lamp", PER_LINE))
	var base := box.position.y + 32.0 * k
	_text(Vector2(box.position.x, base), "%d Bits = 1 Lampe" % per, CAPTION_FONT * k, MUTED)
	var x := box.end.x - _text(Vector2(box.end.x, base), "%d / %d" % [int(board()["register"]), per], CAPTION_FONT * k, CYAN, 2)
	var coming := int(_preview.get("bits", 0))
	if coming > 0:
		_text(Vector2(x - 22.0 * k, base), "+%d" % coming, CAPTION_FONT * k, GREEN, 2)

## Je Viertel: seine Breiten als Zahl und als Striche, darunter der Boss. Gold läuft, Grün ist geschafft, Graublau kommt.
func _quarters(plates: Array, k: float) -> void:
	var quarters: Array = _state.get("quarters", [])
	for q in mini(plates.size(), quarters.size()):
		var box: Rect2 = plates[q]
		var plate: Dictionary = quarters[q]
		var now := String(plate["state"]) == "now"
		var tint: Color = AMBER if now else (GREEN if String(plate["state"]) == "done" else AHEAD)
		var mid := box.get_center().x
		draw_rect(box, PLATE.lerp(tint, 0.07 if now else 0.0))
		draw_rect(Rect2(box.position, Vector2(box.size.x, 4.0 * k)), tint)
		var room := box.size.x - 20.0 * k
		_text(Vector2(mid, box.position.y + 66.0 * k), StageText.widths_text(plate["widths"]), WIDTHS_FONT * k, INK if now else tint, 1, room)
		var widths: Array = plate["widths"]
		for r in widths.size():
			var long := float(widths[r]) * STROKE * k
			draw_rect(Rect2(mid - long * 0.5, box.position.y + (88.0 + 15.0 * r) * k, long, 9.0 * k), Color(tint * (0.85 - 0.22 * r), 1.0))
		_text(Vector2(mid, box.position.y + 174.0 * k), "Boss %d" % int(plate["boss"]), BOSS_FONT * k, tint, 1, room)

func _pieces(rects: Dictionary, k: float) -> void:
	if _loot.is_empty():
		return
	var box: Rect2 = rects["loot_title"]
	_text(box.position + Vector2(0.0, 32.0 * k), "Beute der Etappe", CAPTION_FONT * k, MUTED)
	for i in shown_pieces():
		var tile := _tile(i, _loot.size())
		var pop := float(_pops.get(i, 0.0)) / POP_TIME
		var hot := spot == SPOT_PIECE + str(i)
		LootGlyph.draw(self, tile.grow(tile.size.x * 0.18 * pop), String(_loot[i]["kind"]), int(_loot[i]["tier"]), 1.0 + pop * 1.2 + (0.35 if hot else 0.0))

## Die Tafel steht, wo sie das Gemeinte nicht deckt; Lampen und Bits sind Körper und lägen über ihr.
func _say(rects: Dictionary, said: Dictionary, k: float) -> void:
	var tint := StageText.tone_color(String(said["tone"]))
	if far:
		var band: Rect2 = rects["say_far"]
		_box(band, PAGE, tint, 3.0 * k, 10.0 * k)
		_text(band.position + Vector2(20.0, 30.0) * k, String(said["line"]), 35.0 * k, tint, 0, band.size.x - 40.0 * k)
		_text(band.position + Vector2(20.0, 60.0) * k, String(said["hint"]), 31.0 * k, MUTED, 0, band.size.x - 40.0 * k)
		return
	var table: Array = said.get("rows", [])
	var box: Rect2 = rects["say_up" if spot.begins_with(SPOT_PIECE) or spot in [SPOT_WORTH, SPOT_MARKS] else "say"]
	if not table.is_empty():
		box.size.y = (74.0 + ROW_STEP * table.size()) * k
	_box(box, PAGE, tint, 3.0 * k, 12.0 * k)
	var room := box.size.x - 48.0 * k
	var from := box.position + Vector2(24.0, 44.0) * k
	_text(from, String(said["line"]), LINE_FONT * k, tint, 0, room)
	if not table.is_empty():
		_rows(from + Vector2(0.0, 52.0 * k), table, room, k)
		return
	var hint := String(said["hint"])
	var wide := FONT.get_string_size(hint, HORIZONTAL_ALIGNMENT_LEFT, -1, int(HINT_FONT * k)).x
	var parts := PackedStringArray([hint]) if wide <= room * 1.1 else split_lines(hint)
	for i in parts.size():
		_text(from + Vector2(0.0, 46.0 + HINT_STEP * i) * k, parts[i], HINT_FONT * k, MUTED, 0, room)

## Das Handprotokoll: Nummer, Punkte, was die Hand brachte.
func _rows(from: Vector2, table: Array, room: float, k: float) -> void:
	for i in table.size():
		var row: Array = table[i]
		var at := from + Vector2(0.0, ROW_STEP * i * k)
		var tint := StageText.tone_color(String(row[3]))
		_text(at, String(row[0]), ROW_FONT * k, MUTED)
		_text(at + Vector2(330.0 * k, 0.0), String(row[1]), ROW_FONT * k, tint, 2, 280.0 * k)
		_text(at + Vector2(380.0 * k, 0.0), String(row[2]), ROW_FONT * k, CYAN, 0, room - 380.0 * k)

## So viel weiter von der Mitte darf ein Satzende liegen.
const SENTENCE_BONUS := 0.2

## Bricht nahe der Mitte, am liebsten zwischen zwei Sätzen.
static func split_lines(text: String) -> PackedStringArray:
	var best := -1
	var least := INF
	for at in text.length():
		if text[at] != " ":
			continue
		var off := absf(float(at) / float(text.length()) - 0.5)
		if at > 0 and text[at - 1] in [".", ";"]:
			off -= SENTENCE_BONUS
		if off < least:
			least = off
			best = at
	return PackedStringArray([text]) if best < 0 else PackedStringArray([text.left(best), text.substr(best + 1)])

## Was der Lauf jetzt wert ist: „PRESTIGE 237“, darunter der enthaltene Bonus.
func _worth(box: Rect2, card: Dictionary, k: float) -> void:
	if card.is_empty():
		return
	var base := box.position.y + 36.0 * k
	var word := _text(Vector2(box.position.x, base), "PRESTIGE", WORTH_WORD_FONT * k, MUTED) + 16.0 * k
	_text(Vector2(box.position.x + word, base), String(card["value"]), WORTH_FONT * k, PrestigeView.PRESTIGE_COLOR, 0, box.size.x - word)
	if String(card["bonus"]) != "":
		_text(Vector2(box.position.x, base + 36.0 * k), "mit " + String(card["bonus"]), WORTH_WORD_FONT * k, AMBER, 0, box.size.x)

## Je Marke eine Lampe mit ihrer Zahl: erreicht leuchtet sie, an der nächsten schließt sich der Ring.
func _marks(box: Rect2, marks: Array[Dictionary], k: float) -> void:
	var each := box.size.x / float(maxi(1, marks.size()))
	for i in marks.size():
		var share := float(marks[i]["share"])
		var at := Vector2(box.position.x + each * float(i) + MARK_RADIUS * k + 3.0 * k, box.get_center().y + 3.0 * k)
		var done := share >= 1.0
		if done:
			draw_circle(at, MARK_RADIUS * k, PrestigeView.PRESTIGE_COLOR, true, -1.0, true)
		else:
			draw_arc(at, MARK_RADIUS * k, 0.0, TAU, 32, RIM, 5.0 * k, true)
			if share > 0.0:
				draw_arc(at, MARK_RADIUS * k, -PI * 0.5, -PI * 0.5 + TAU * share, 32, PrestigeView.PRESTIGE_COLOR, 5.0 * k, true)
		_text(Vector2(at.x + (MARK_RADIUS + 10.0) * k, box.get_center().y + 15.0 * k), str(int(marks[i]["level"])), WORTH_WORD_FONT * k,
			PrestigeView.PRESTIGE_COLOR if done else MUTED)
