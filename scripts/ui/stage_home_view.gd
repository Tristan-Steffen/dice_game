class_name StageHomeView
extends Control
## Die HEIMSEITE des Hubs ist der WEG: oben Geld, Energie (HubView) und Hände, darunter groß der laufende Akt mit seinem
## Boss als Sechseck, dessen Rand sich mit den Leveln füllt, dann EINE Zeile. Unten klein die späteren Akte; beim Wurf
## steht dort das Fumble-Risiko. Sätze und Zahlen zum Boss kommen erst unter dem Zeiger.
## Von der Grube aus sieht der Spieler nur bis PIT_SIGHT.

## Zeichenmaße bei einer Breite von DRAW_WIDE.
const DRAW_WIDE := 1050.0
const SIDE := 44.0
const PIT_SIGHT := 270.0
const HEAD_Y := 20.0
const HEAD_HIGH := 84.0
const HANDS_WIDE := 300.0
const HANDS_FONT := 66
const HANDS_WORD_FONT := 40
const STAGE_TOP := 112.0
const STAGE_END := 1134.0
const PATH_Y := 116.0
const PATH_HIGH := 120.0
const STOP := 46.0
const STOP_BOSS := 68.0
const STOP_FONT := 44
const GOAL_FONT := 42
const LINE_Y := 270.0
const LINE_FONT := 40
const GLYPH := 34.0
const HINT_FONT := 34
const HINT_STEP := 40.0
const RISK_Y := 384.0
const RISK_HIGH := 104.0
const DETAIL_Y := 520.0
const REROLL_HIGH := 360.0
const FIGURE_HIGH := 130.0
const FIGURE_FONT := 64
const CAPTION_FONT := 32
const LATER_Y := 500.0
const LATER_STEP := 200.0
const LATER_WIDE := 620.0
const LATER_STOP := 26.0
const LATER_BOSS := 56.0
const LATER_FONT := 40

## Was der Zeiger auf der Seite trifft.
const SPOT_BOSS := "boss"
const SPOT_RISK := "risk"

const RIM := Color(0.3, 0.32, 0.5)
const PAGE := Color(0.04, 0.035, 0.09)

## Der Bestand liegt über der Seite: nur der Kopf bleibt.
var veiled := false:
	set(value):
		if veiled != value:
			veiled = value
			queue_redraw()
## Ein Wurf liegt: das Risiko steht auf dem Platz der späteren Akte.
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
## Was der nächste Fumble kostet (RerollPanelView.fumble_line).
var fumble := "":
	set(value):
		if fumble != value:
			fumble = value
			queue_redraw()

var _state: Dictionary = {}
var _preview: Dictionary = {}
var _hovered := -1
var _peek: Dictionary = {}

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)

## preview = die Hand am Balken hovered (StageText); peek = StageText.peek, die Auskunft unter dem Zeiger.
func set_state(state: Dictionary, preview := {}, hovered := -1, peek := {}) -> void:
	if state == _state and preview == _preview and hovered == _hovered and peek == _peek:
		return
	_peek = peek
	_state = state
	_preview = preview
	_hovered = hovered
	queue_redraw()

func state() -> Dictionary:
	return _state

## Die Auskunft unter dem Zeiger, {} = keine: dann steht dort die Regel des Bosses.
func lines() -> Dictionary:
	if not _peek.is_empty():
		return _peek
	match spot:
		SPOT_BOSS:
			return StageText.peek_boss(_state)
		SPOT_RISK:
			return StageText.peek_fumble(fumble)
	return StageText.hand_lines(_state, _preview, _hovered)

func figures() -> Array:
	return StageText.figures(_state, _preview)

func spot_at(at: Vector2) -> String:
	if veiled or _state.is_empty():
		return ""
	var plan := layout(size)
	if (plan["boss"] as Rect2).has_point(at) and not StageText.boss_card(_state).is_empty():
		return SPOT_BOSS
	return SPOT_RISK if rolling and (plan["risk"] as Rect2).has_point(at) else ""

## Rechtecke in eigenen Pixeln: head (Geld und Energie), hands, stage (alles unter dem Kopf), path (der laufende Akt),
## darin boss, line, risk, darunter reroll oder figures[3] (unter dem Zeiger), later (die späteren Akte), foot.
static func layout(area: Vector2) -> Dictionary:
	var k := area.x / DRAW_WIDE
	var wide := DRAW_WIDE - SIDE * 2.0
	var out := {"head": _rect(SIDE, HEAD_Y, wide - HANDS_WIDE, HEAD_HIGH, k),
		"hands": _rect(DRAW_WIDE - SIDE - HANDS_WIDE, HEAD_Y, HANDS_WIDE, HEAD_HIGH, k),
		"stage": _rect(SIDE, STAGE_TOP, wide, STAGE_END - STAGE_TOP, k),
		"path": _rect(SIDE, PATH_Y, wide, PATH_HIGH, k),
		"boss": _rect(DRAW_WIDE - SIDE - STOP_BOSS * 2.0, PATH_Y, STOP_BOSS * 2.0, PATH_HIGH, k),
		"line": _rect(SIDE, PATH_Y + PATH_HIGH, wide, RISK_Y - PATH_Y - PATH_HIGH, k),
		"risk": _rect(SIDE, RISK_Y, wide, RISK_HIGH, k),
		"reroll": _rect(SIDE, DETAIL_Y, wide, REROLL_HIGH, k),
		"later": _rect((DRAW_WIDE - LATER_WIDE) * 0.5, LATER_Y - LATER_BOSS, LATER_WIDE, LATER_STEP + LATER_BOSS * 2.0, k),
		"foot": Rect2(SIDE * k, STAGE_END * k, wide * k, maxf(area.y - STAGE_END * k, 0.0))}
	var figures: Array[Rect2] = []
	for i in 3:
		figures.append(_rect(SIDE + i * wide / 3.0, DETAIL_Y, wide / 3.0, FIGURE_HIGH, k))
	out["figures"] = figures
	return out

static func _rect(x: float, y: float, w: float, h: float, k: float) -> Rect2:
	return Rect2(x * k, y * k, w * k, h * k)

## Mitten von count Stationen auf einer Linie; links hat die runde, rechts das Sechseck Platz.
static func stops(box: Rect2, count: int, y: float, left: float, right: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var step := (box.size.x - left - right) / maxf(float(count - 1), 1.0)
	for i in count:
		out.append(Vector2(box.position.x + left + step * float(i), y))
	return out

func _draw() -> void:
	if size.x < 40.0 or _state.is_empty():
		return
	var k := size.x / DRAW_WIDE
	var rects := layout(size)
	_hands(rects["hands"], k)
	if veiled:
		return
	var path := StageText.path(_state)
	var card := StageText.boss_card(_state, _preview)
	_act(rects["path"], path["now"], card, k)
	var said := lines()
	if not said.is_empty():
		_say(rects["line"], said, k)
	elif not card.is_empty():
		_rule(card, k)
	if spot == SPOT_BOSS:
		# Ohne Wurf rücken sie an ihren Satz.
		_figures(rects["figures"], 0.0 if rolling else (RISK_Y - DETAIL_Y) * k, k)
	elif not rolling:
		_later(rects["later"], path["later"], k)

## „9 Hände“ rechts oben, die Zahl groß.
func _hands(box: Rect2, k: float) -> void:
	var said := StageText.hands_figure(_state, _preview)
	if said.is_empty():
		return
	var base := box.position.y + 64.0 * k
	var word := _text(Vector2(box.end.x, base), said[1], HANDS_WORD_FONT * k, StageBarsView.MUTED, 2, box.size.x * 0.68)
	_text(Vector2(box.end.x - word - 14.0 * k, base), said[0], HANDS_FONT * k, StageText.tone_color(said[2]), 2)

## Der laufende Akt: Gespieltes gefüllt, die laufende Etappe golden, im Sechseck das Level der Mitte und das verlangte.
func _act(box: Rect2, row: Array, card: Dictionary, k: float) -> void:
	var at := stops(box, row.size(), box.get_center().y, STOP * k, STOP_BOSS * k)
	for i in at.size() - 1:
		draw_line(at[i], at[i + 1], StageBarsView.CYAN if row[i]["state"] == "done" else RIM, 7.0 * k)
	for i in at.size():
		var stop: Dictionary = row[i]
		if bool(stop["boss"]):
			_boss(at[i], stop, card, k)
			continue
		var done: bool = stop["state"] == "done"
		var tint := StageBarsView.CYAN if done else (StageBarsView.GOLD if stop["state"] == "now" else StageBarsView.MUTED)
		draw_circle(at[i], STOP * k, tint, true, -1.0, true)
		if not done:
			draw_circle(at[i], (STOP - 6.0) * k, PAGE, true, -1.0, true)
		_text(at[i] + Vector2(0.0, 16.0 * k), str(stop["number"]), STOP_FONT * k, PAGE if done else tint, 1)

func _boss(at: Vector2, stop: Dictionary, card: Dictionary, k: float) -> void:
	var tint := RuleGlyph.TINT
	if stop["state"] == "now":
		tint = StageBarsView.GOLD
	if card.get("tone", "") == StageText.TONE_GOOD:
		tint = StageBarsView.GREEN
	var radius := (STOP_BOSS - 5.0) * k
	draw_colored_polygon(_hexagon(at, radius), PAGE)
	_rim(at, radius, 0.0, 1.0, RuleGlyph.TINT.darkened(0.55), 9.0 * k)
	var way := StageText.progress(_state, _preview)
	_rim(at, radius, float(way["now"]), float(way["after"]), Color(StageBarsView.GOLD, 0.5), 9.0 * k)
	_rim(at, radius, 0.0, float(way["now"]), StageBarsView.GREEN if float(way["now"]) >= 1.0 else StageBarsView.GOLD, 9.0 * k)
	_text(at + Vector2(0.0, 15.0 * k), String(card.get("goal", str(stop["target"]))), GOAL_FONT * k, tint, 1, radius * 1.6)

static func _hexagon(at: Vector2, radius: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in 6:
		out.append(at + Vector2.from_angle(TAU * float(i) / 6.0 - TAU / 3.0) * radius)
	return out

## Der Rand des Sechsecks von from bis to (0 bis 1), im Uhrzeigersinn ab links oben.
func _rim(at: Vector2, radius: float, from: float, to: float, color: Color, width: float) -> void:
	if to - from < 0.001:
		return
	var corners := _hexagon(at, radius)
	var line := PackedVector2Array([_along(corners, from)])
	for i in range(1, 6):
		if float(i) / 6.0 > from and float(i) / 6.0 < to:
			line.append(corners[i])
	line.append(_along(corners, to))
	draw_polyline(line, color, width, true)

static func _along(corners: PackedVector2Array, share: float) -> Vector2:
	var way := clampf(share, 0.0, 1.0) * 6.0
	var i := mini(int(way), 5)
	return corners[i].lerp(corners[(i + 1) % 6], way - float(i))

## Die Regel des Bosses, Bild und Kurzform; hell erst, wenn er läuft.
func _rule(card: Dictionary, k: float) -> void:
	if String(card["rule"]) == "":
		return
	var tint: Color = StageBarsView.MUTED if card["tone"] == StageText.TONE_CALM else RuleGlyph.TINT
	RuleGlyph.draw(self, card["group"], Vector2(SIDE, LINE_Y - GLYPH * 0.88) * k, GLYPH * k, tint)
	_text(Vector2(SIDE + GLYPH + 16.0, LINE_Y) * k, String(card["rule"]), LINE_FONT * k, tint, 0, (DRAW_WIDE - SIDE * 2.0 - GLYPH - 16.0) * k)

func _say(box: Rect2, said: Dictionary, k: float) -> void:
	_text(Vector2(SIDE, LINE_Y) * k, String(said["line"]), LINE_FONT * k, StageText.tone_color(String(said["tone"])), 0, box.size.x)
	var hint := String(said["hint"])
	var wide := get_theme_default_font().get_string_size(hint, HORIZONTAL_ALIGNMENT_LEFT, -1, int(HINT_FONT * k)).x
	var parts := PackedStringArray([hint]) if wide <= box.size.x * 1.1 else split_lines(hint)
	for i in parts.size():
		_text(Vector2(SIDE, LINE_Y + 48.0 + HINT_STEP * i) * k, parts[i], HINT_FONT * k, StageBarsView.MUTED, 0, box.size.x)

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
		if at > 0 and text[at - 1] in [".", ":", ";"]:
			off -= SENTENCE_BONUS
		if off < least:
			least = off
			best = at
	return PackedStringArray([text]) if best < 0 else PackedStringArray([text.left(best), text.substr(best + 1)])

## Die späteren Akte, still: zwei Punkte und das Level, das ihr Boss verlangt.
func _later(box: Rect2, rows: Array, k: float) -> void:
	for r in rows.size():
		var row: Array = rows[r]
		var at := stops(box, row.size(), (LATER_Y + LATER_STEP * float(r)) * k, LATER_STOP * k, LATER_BOSS * k)
		draw_line(at[0], at[at.size() - 1], RIM, 4.0 * k)
		for i in at.size():
			if not bool(row[i]["boss"]):
				draw_circle(at[i], LATER_STOP * k, RIM, true, -1.0, true)
				draw_circle(at[i], (LATER_STOP - 4.0) * k, PAGE, true, -1.0, true)
				continue
			draw_colored_polygon(_hexagon(at[i], LATER_BOSS * k), PAGE)
			_rim(at[i], (LATER_BOSS - 3.0) * k, 0.0, 1.0, RIM, 5.0 * k)
			_text(at[i] + Vector2(0.0, 14.0 * k), str(row[i]["target"]), LATER_FONT * k, StageBarsView.MUTED, 1)

func _figures(spots: Array[Rect2], shift: float, k: float) -> void:
	var numbers := figures()
	for i in numbers.size():
		var box := Rect2(spots[i].position + Vector2(0.0, shift), spots[i].size)
		var mid := box.get_center().x
		_text(Vector2(mid, box.position.y + 66.0 * k), String(numbers[i][0]), FIGURE_FONT * k,
			StageText.tone_color(numbers[i][2]), 1, box.size.x - 24.0 * k)
		_text(Vector2(mid, box.position.y + 114.0 * k), String(numbers[i][1]), CAPTION_FONT * k, StageBarsView.MUTED, 1,
			box.size.x - 16.0 * k)

## align 0 links, 1 mittig, 2 rechts; paßt sich in room ein. Liefert die Breite.
func _text(at: Vector2, text: String, px: float, color: Color, align := 0, room := 0.0) -> float:
	if text == "":
		return 0.0
	var font := get_theme_default_font()
	var grade := maxi(6, int(px))
	var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, grade).x
	while room > 0.0 and wide > room and grade > 6:
		grade -= 1
		wide = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, grade).x
	draw_string(font, at - Vector2([0.0, wide * 0.5, wide][align], 0.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, grade, color)
	return wide
