class_name StageHomeView
extends HubPainter
## Die HEIMSEITE des Hubs, Bilder und Zahlen statt Sätzen. Von oben: Geld, Energie (HubView), was jede Hand bringen muß, und
## die Hände; das RAD der vier Viertel (QuarterWheelView, hinter allem anderen); im Fuß die BEUTE und was ein Fumble davon
## nimmt (im Laden die Blöcke, die noch eine Prägung annehmen), offen deckt ihn das Rad. Mit Prestige.ENABLED dazu in den
## unteren Ecken, was der Lauf wert ist, und die MARKEN, die nach ihm eine Wahl bringen.
## Sätze kommen erst unter dem Zeiger. Von der Grube aus sieht der Spieler nur bis PIT_SIGHT.

## Zeichenmaße bei einer Breite von DRAW_WIDE.
const DRAW_WIDE := QuarterWheelView.WIDE
const SIDE := 44.0
const PIT_SIGHT := 270.0
const HEAD_Y := 20.0
const HEAD_HIGH := 84.0
const HANDS_WIDE := 300.0
const HANDS_FONT := 66
const HANDS_WORD_FONT := 40
const NEED_FONT := 34
const STAGE_TOP := 112.0
const STAGE_END := 1134.0
## Die Tafel eines Satzes: zu unter dem oberen Wagen, offen zwischen Etappe und Krone.
const SAY_SHUT := 422.0
const SAY_FAR := 226.0
const SAY_OPEN := 492.0
const SAY_HIGH := 146.0
const LINE_FONT := 40
const HINT_FONT := 32
const HINT_STEP := 38.0
const LOG_Y := 392.0
const LOG_HIGH := 426.0
const STAKE_WIDE := 850.0
const STAKE_FONT := 36
const PIECE := 68.0
const PIECE_LEFT := 140.0
const PIECE_STEP := 78.0
const BLOCK_WIDE := 106.0
const BLOCK_LEFT := 152.0
const BLOCK_STEP := 120.0
const WORTH_Y := 1044.0
const WORTH_HIGH := 86.0
const WORTH_WIDE := 300.0
const WORTH_FONT := 44
const WORTH_WORD_FONT := 34
const MARKS_WIDE := 300.0
const MARK_RADIUS := 15.0

## Was der Zeiger auf der Seite trifft; SPOT_HAND trägt dahinter die Säule.
const SPOT_GOAL := "goal"
const SPOT_STAKE := "stake"
const SPOT_WORTH := "worth"
const SPOT_MARKS := "marks"
const SPOT_AVERAGE := "average"
const SPOT_HAND := "hand:"

## Der Bestand liegt über der Seite: nur der Kopf bleibt.
var veiled := false:
	set(value):
		if veiled != value:
			veiled = value
			wheel.visible = not value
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
## Bis hierher reichen Geld und Energie (eigene Pixel).
var head_end := 0.0:
	set(value):
		if not is_equal_approx(head_end, value):
			head_end = value
			queue_redraw()

var wheel: QuarterWheelView

var _loot: Array = []
var _fumble := ""
var _state: Dictionary = {}
var _preview: Dictionary = {}
var _hovered := -1
var _peek: Dictionary = {}

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)
	wheel = QuarterWheelView.new()
	wheel.name = "Rad"
	wheel.set_anchors_preset(Control.PRESET_FULL_RECT)
	wheel.show_behind_parent = true
	wheel.moved.connect(queue_redraw)
	add_child(wheel)

## preview = die Hand am Balken hovered (StageText); peek = StageText.peek, die Auskunft unter dem Zeiger.
func set_state(state: Dictionary, preview := {}, hovered := -1, peek := {}) -> void:
	if state == _state and preview == _preview and hovered == _hovered and peek == _peek:
		return
	_peek = peek
	_state = state
	_preview = preview
	_hovered = hovered
	wheel.show_state(state, preview)
	queue_redraw()

## Dreht gerade das Viertel weiter? Der Stand ist schon der neue.
func turning() -> bool:
	return wheel.turning()

func settle_hard() -> void:
	wheel.settle_hard()

## Die enthüllten Stücke in der Grube und was der nächste Fumble kostet (RerollPanelView.fumble_line).
func set_loot(loot: Array, fumble: String) -> void:
	if loot == _loot and fumble == _fumble:
		return
	_loot = loot
	_fumble = fumble
	queue_redraw()

func state() -> Dictionary:
	return _state

## Die Auskunft unter dem Zeiger, {} = keine.
func lines() -> Dictionary:
	if not _peek.is_empty():
		return _peek
	match spot:
		SPOT_GOAL:
			return StageText.peek_goal(_state)
		SPOT_WORTH:
			return StageText.peek_prestige(_state)
		SPOT_MARKS:
			return StageText.peek_choices(_state)
		SPOT_STAKE:
			return StageText.peek_fumble(_fumble)
		SPOT_AVERAGE:
			return StageText.peek_average(_state)
	if spot.begins_with(SPOT_HAND):
		return StageText.peek_hand(wheel.shown_stage(), spot.trim_prefix(SPOT_HAND).to_int())
	return StageText.hand_lines(_state, _preview, _hovered)

func hand_log() -> Dictionary:
	return StageText.log_card(_state, _preview)

func stake() -> Dictionary:
	return StageText.stake_card(_state, _loot, _fumble)

## Der Stand des LEVEL-SCHACHTS (LevelShaftBody.seat): unter der Matrix schließt der Deckel; die Tafel eines Satzes läge im Loch,
## darum zeigt sie eine Scheibe über den Wagen (plate, in Einheiten der Seite).
func shaft_state() -> Dictionary:
	var out := wheel.shaft_state()
	out["lid"] = bool(out["lid"]) or shows_matrix()
	out["plate"] = Rect2(SIDE, _say_y(), DRAW_WIDE - SIDE * 2.0, SAY_HIGH) if not lines().is_empty() and not shows_matrix() else Rect2()
	return out

## Die Matrix des Neuwurfs deckt die Mitte des Rads.
func shows_matrix() -> bool:
	return rolling and spot == SPOT_STAKE

func spot_at(at: Vector2) -> String:
	if veiled or _state.is_empty() or size.x <= 0.0:
		return ""
	var unit := at * DRAW_WIDE / size.x
	for corner in wheel.corner_rects():
		if corner.has_point(unit):
			return SPOT_GOAL
	var hand := wheel.hand_at(unit)
	if hand >= 0:
		return SPOT_HAND + str(hand)
	if wheel.is_open():
		return ""
	var plan := layout(size)
	if (plan["worth"] as Rect2).has_point(at) and not StageText.prestige_card(_state).is_empty():
		return SPOT_WORTH
	if (plan["marks"] as Rect2).has_point(at) and not StageText.choice_marks(_state).is_empty():
		return SPOT_MARKS
	if StageText.running(_state) and (plan["stake"] as Rect2).has_point(at):
		return SPOT_STAKE
	return SPOT_AVERAGE if StageText.running(_state) and (plan["hands"] as Rect2).has_point(at) else ""

## Am Hub deckt die Tafel den Wagen nicht, von der Grube aus sieht man nur den oberen Rand der Seite.
func _say_y() -> float:
	return SAY_OPEN if wheel.is_open() else (SAY_FAR if wheel.far else SAY_SHUT)

## Rechtecke in eigenen Pixeln: head (Geld und Energie), hands, stage (alles unter dem Kopf), say, say_far und say_open (die Tafel eines Satzes),
## log (die Matrix), foot, darin links stake; worth und marks die unteren Ecken neben dem Rad (nur mit Prestige).
static func layout(area: Vector2) -> Dictionary:
	var k := area.x / DRAW_WIDE
	var wide := DRAW_WIDE - SIDE * 2.0
	var foot := maxf(area.y / maxf(k, 0.001) - STAGE_END, 0.0)
	return {"head": _rect(SIDE, HEAD_Y, wide - HANDS_WIDE, HEAD_HIGH, k),
		"hands": _rect(DRAW_WIDE - SIDE - HANDS_WIDE, HEAD_Y, HANDS_WIDE, HEAD_HIGH, k),
		"stage": _rect(SIDE, STAGE_TOP, wide, STAGE_END - STAGE_TOP, k),
		"say": _rect(SIDE, SAY_SHUT, wide, SAY_HIGH, k),
		"say_far": _rect(SIDE, SAY_FAR, wide, SAY_HIGH, k),
		"say_open": _rect(SIDE, SAY_OPEN, wide, SAY_HIGH, k),
		"log": _rect(SIDE, LOG_Y, wide, LOG_HIGH, k),
		"stake": _rect(SIDE, STAGE_END, STAKE_WIDE, foot, k),
		"worth": _rect(SIDE, WORTH_Y, WORTH_WIDE, WORTH_HIGH, k),
		"marks": _rect(DRAW_WIDE - SIDE - MARKS_WIDE, WORTH_Y, MARKS_WIDE, WORTH_HIGH, k),
		"foot": _rect(SIDE, STAGE_END, wide, foot, k)}

static func _rect(x: float, y: float, w: float, h: float, k: float) -> Rect2:
	return Rect2(x * k, y * k, w * k, h * k)

func _draw() -> void:
	if size.x < 40.0 or _state.is_empty():
		return
	var k := size.x / DRAW_WIDE
	var rects := layout(size)
	fade = 1.0
	_hands(rects["hands"], k)
	if veiled:
		return
	fade = clampf(1.0 - wheel.openness() * 2.5, 0.0, 1.0)
	if fade > 0.0:
		_stake(rects["stake"], stake(), k)
		_worth(rects["worth"], StageText.prestige_card(_state), k)
		_marks(rects["marks"], StageText.choice_marks(_state), k)
	fade = 1.0
	var said := lines()
	if not said.is_empty() and not shows_matrix():
		_say(rects["say_open" if wheel.is_open() else ("say_far" if wheel.far else "say")], said, k)

## „9 Hände“ rechts oben, die Zahl groß; davor, was jede bis zum Viertelziel bringen muß.
func _hands(box: Rect2, k: float) -> void:
	var said := StageText.hands_figure(_state, _preview)
	if said.is_empty():
		return
	var base := box.position.y + 64.0 * k
	var word := _text(Vector2(box.end.x, base), said[1], HANDS_WORD_FONT * k, StageBarsView.MUTED, 2, box.size.x * 0.68)
	var x := box.end.x - word - 14.0 * k
	x -= _text(Vector2(x, base), said[0], HANDS_FONT * k, StageText.tone_color(said[2]), 2) + 30.0 * k
	_text(Vector2(x, base), String(hand_log()["need_text"]), NEED_FONT * k, StageBarsView.GOLD, 2, maxf(x - head_end - 24.0 * k, 1.0))

func _say(box: Rect2, said: Dictionary, k: float) -> void:
	var tint := StageText.tone_color(String(said["tone"]))
	_box(box, PAGE, tint, 3.0 * k, 12.0 * k)
	var room := box.size.x - 48.0 * k
	var from := box.position + Vector2(24.0, 40.0) * k
	_text(from, String(said["line"]), LINE_FONT * k, tint, 0, room)
	var hint := String(said["hint"])
	var wide := get_theme_default_font().get_string_size(hint, HORIZONTAL_ALIGNMENT_LEFT, -1, int(HINT_FONT * k)).x
	var parts := PackedStringArray([hint]) if wide <= room * 1.1 else split_lines(hint)
	for i in parts.size():
		_text(from + Vector2(0.0, 46.0 + HINT_STEP * i) * k, parts[i], HINT_FONT * k, StageBarsView.MUTED, 0, room)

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

## Eine Zeile: die Beute und was der nächste Fumble davon nimmt, im Laden die Blöcke, die noch eine Prägung annehmen.
func _stake(box: Rect2, card: Dictionary, k: float) -> void:
	var middle := box.get_center().y
	var base := middle + 13.0 * k
	_text(Vector2(box.position.x, base), String(card["title"]), STAKE_FONT * k, StageBarsView.MUTED)
	var x := box.position.x + PIECE_LEFT * k
	var blocks: Array = card["blocks"]
	for i in blocks.size():
		var tile := Rect2(box.position.x + (BLOCK_LEFT + BLOCK_STEP * float(i)) * k, middle - PIECE * 0.5 * k, BLOCK_WIDE * k, PIECE * k)
		x = tile.end.x
		if i in (card["gone"] as Array):
			_box(tile, Color(PAGE, 0.35), Color(RIM, 0.3), 2.0 * k, 10.0 * k)
			continue
		var free := bool(blocks[i])
		_box(tile, PAGE, StageBarsView.GOLD if free else Color(RIM, 0.6), 4.0 * k, 10.0 * k)
		_text(tile.get_center() + Vector2(0.0, 16.0 * k), str(i + 1), 44.0 * k, StageBarsView.GOLD if free else RIM, 1)
	if blocks.is_empty():
		var pieces: Array = card["pieces"]
		for i in StageText.STAKE_PIECES:
			var tile := Rect2(box.position.x + (PIECE_LEFT + PIECE_STEP * float(i)) * k, middle - PIECE * 0.5 * k, PIECE * k, PIECE * k)
			if i < pieces.size():
				var tint := Color(Pack.rarity_color(int(pieces[i]["tier"])), 1.0)
				_box(tile, PAGE, tint, 4.0 * k, 10.0 * k)
				_piece(String(pieces[i]["kind"]), tile.grow(-16.0 * k), _tint(tint))
			elif i == pieces.size() and int(card["more"]) > 0:
				_text(tile.get_center() + Vector2(0.0, 13.0 * k), "+%d" % int(card["more"]), 38.0 * k, StageBarsView.INK, 1, PIECE * k)
			else:
				_box(tile, Color(PAGE, 0.35), Color(RIM, 0.45), 2.0 * k, 10.0 * k)
			x = tile.end.x
	if String(card["side"]) == "":
		return
	var room := box.end.x - x - 70.0 * k
	var wide := _text(Vector2(box.end.x, base), String(card["side"]), STAKE_FONT * k, StageText.tone_color(String(card["side_tone"])), 2, room)
	if blocks.is_empty():
		_cross(Vector2(box.end.x - wide - 26.0 * k, middle), 11.0 * k, 6.0 * k)

## Die Art eines Stücks als Zeichen.
func _piece(kind: String, at: Rect2, tint: Color) -> void:
	var u := at.size.x
	var line := maxf(1.5, u * 0.1)
	var mid := at.get_center()
	match kind:
		PotPrize.ITEM_MONEY:
			draw_arc(mid, u * 0.46, 0.0, TAU, 32, tint, line, true)
			for i in 6:
				var way := Vector2.from_angle(TAU * float(i) / 6.0)
				draw_line(mid + way * u * 0.3, mid + way * u * 0.46, tint, line * 1.4, true)
		PotPrize.ITEM_ENERGY, PotPrize.ITEM_POWERBANK:
			var bolt := PackedVector2Array()
			for point: Vector2 in [Vector2(0.62, 0.0), Vector2(0.16, 0.56), Vector2(0.46, 0.56), Vector2(0.36, 1.0), Vector2(0.86, 0.4), Vector2(0.54, 0.4)]:
				bolt.append(at.position + point * u)
			draw_colored_polygon(bolt, tint)
			if kind == PotPrize.ITEM_POWERBANK:
				draw_rect(at.grow(u * 0.1), tint, false, line * 0.7)
		PotPrize.ITEM_STAMP:
			draw_rect(Rect2(at.position + Vector2(0.0, 0.3) * u, Vector2(1.0, 0.4) * u), tint)
		PotPrize.ITEM_SOUL:
			for i in 3:
				draw_rect(Rect2(at.position + Vector2(0.08 + 0.32 * float(i), 0.05) * u, Vector2(0.2, 0.9) * u), tint)
		PotPrize.ITEM_PART:
			draw_rect(Rect2(at.position + Vector2.ONE * u * 0.2, Vector2.ONE * u * 0.6), tint, false, line)
			for i in 3:
				var x := 0.3 + 0.2 * float(i)
				draw_line(at.position + Vector2(x, 0.0) * u, at.position + Vector2(x, 0.2) * u, tint, line * 0.8)
				draw_line(at.position + Vector2(x, 0.8) * u, at.position + Vector2(x, 1.0) * u, tint, line * 0.8)
		_:
			draw_rect(at, tint, false, line)
			draw_circle(mid, u * 0.2, tint, true, -1.0, true)

## Was der Lauf jetzt wert ist: „PRESTIGE 237“, darunter der enthaltene Bonus und ein wartendes Angebot.
func _worth(box: Rect2, card: Dictionary, k: float) -> void:
	if card.is_empty():
		return
	var base := box.position.y + 40.0 * k
	var word := _text(Vector2(box.position.x, base), "PRESTIGE", WORTH_WORD_FONT * k, StageBarsView.MUTED) + 16.0 * k
	_text(Vector2(box.position.x + word, base), String(card["value"]), WORTH_FONT * k, PrestigeView.PRESTIGE_COLOR, 0, box.size.x - word)
	var parts := PackedStringArray()
	if String(card["bonus"]) != "":
		parts.append("mit " + String(card["bonus"]))
	if String(card["pending"]) != "":
		parts.append(String(card["pending"]))
	_text(Vector2(box.position.x, base + 38.0 * k), ", ".join(parts), WORTH_WORD_FONT * k, StageBarsView.GOLD, 0, box.size.x)

## Je Marke eine Lampe mit ihrem Level: erreicht leuchtet sie, an der nächsten schließt sich der Ring.
func _marks(box: Rect2, marks: Array[Dictionary], k: float) -> void:
	var each := box.size.x / float(maxi(1, marks.size()))
	for i in marks.size():
		var share := float(marks[i]["share"])
		var at := Vector2(box.position.x + each * float(i) + MARK_RADIUS * k + 3.0 * k, box.get_center().y + 3.0 * k)
		var done := share >= 1.0
		if done:
			draw_circle(at, MARK_RADIUS * k, _tint(PrestigeView.PRESTIGE_COLOR), true, -1.0, true)
		else:
			draw_arc(at, MARK_RADIUS * k, 0.0, TAU, 32, _tint(RIM), 5.0 * k, true)
			if share > 0.0:
				draw_arc(at, MARK_RADIUS * k, -PI * 0.5, -PI * 0.5 + TAU * share, 32, _tint(PrestigeView.PRESTIGE_COLOR), 5.0 * k, true)
		_text(Vector2(at.x + (MARK_RADIUS + 10.0) * k, box.get_center().y + 15.0 * k), str(int(marks[i]["level"])), WORTH_WORD_FONT * k,
			PrestigeView.PRESTIGE_COLOR if done else StageBarsView.MUTED)
