class_name StageHomeView
extends Control
## Die HEIMSEITE des Hubs: Etappe, eine Hauptzeile mit Hinweis, vier Zahlen, der laufende oder nächste Boss und je
## Balken eine Karte.
## Malt nur, was StageText aus GameRun.stage_state() und der Vorschau des gezeigten Balkens macht.
## BASIS und MULT (TableScreen) stehen oben in den Ecken, Geld und Energie (HubView) in der Zeile darunter; ihre Plätze
## nennt layout().

## Zeichenmaße bei einer Breite von DRAW_WIDE.
const DRAW_WIDE := 1050.0
const SIDE := 44.0
## Darüber läuft das Licht in der Fuge zur Grube.
const COUNTER_Y := 14.0
const COUNTER_WIDE := 340.0
const COUNTER_HIGH := 108.0
const HEAD_Y := 124.0
const HEAD_HIGH := 84.0
const HEADER_Y := 196.0
const HEADER_FONT := 44
const HEADER_ROOM := 350.0
## Akt oder BOSS klein darüber.
const LEAD_Y := 150.0
const LEAD_FONT := 34
const LINE_Y := 262.0
const LINE_FONT := 50
const HINT_Y := 320.0
const HINT_FONT := 40
const HINT_SMALL := 30
const HINT_STEP := 34.0
const FIGURE_Y := 360.0
const FIGURE_HIGH := 134.0
const FIGURE_GAP := 10.0
const FIGURE_FONT := 64
const CAPTION_FONT := 32
const BOSS_Y := 506.0
const BOSS_HIGH := 184.0
const CARD_Y := 702.0
const CARD_STEP := 148.0
const CARD_HIGH := 138.0
const NAME_FONT := 42
const NAME_ROOM := 430.0
const GAIN_FONT := 40
const RULE_FONT := 36
const NOTE_FONT := 34
const STAGE_TOP := 212.0
const STAGE_END := CARD_Y + CARD_STEP * 2.0 + CARD_HIGH

const FIGURE_BG := Color(0.04, 0.04, 0.1)
const FIGURE_RIM := Color(0.3, 0.32, 0.5)
const CARD_BG := Color(0.04, 0.035, 0.09)
const CARD_RIMS := {"side": StageBarsView.CYAN, "center": StageBarsView.CYAN, "ask": StageBarsView.GOLD,
	"off": Color(0.2, 0.2, 0.26)}

## Der Bestand liegt über der Seite: nur der Kopf bleibt.
var veiled := false:
	set(value):
		if veiled != value:
			veiled = value
			queue_redraw()
## Die Neuwurf-Auskunft steht auf dem Platz der Karten.
var cards_hidden := false:
	set(value):
		if cards_hidden != value:
			cards_hidden = value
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

func lines() -> Dictionary:
	return _peek if not _peek.is_empty() else StageText.hub_lines(_state, _preview, _hovered)

func figures() -> Array:
	return StageText.figures(_state, _preview)

func cards() -> Array[Dictionary]:
	return StageText.cards(_state, _hovered)

## Rechtecke in eigenen Pixeln: base und mult (die Zähler), head (Geld und Energie), stage (alles darunter), figures[4], boss, panel (alle Karten), cards[3], foot.
static func layout(area: Vector2) -> Dictionary:
	var k := area.x / DRAW_WIDE
	var wide := DRAW_WIDE - SIDE * 2.0
	var out := {"base": _rect(SIDE, COUNTER_Y, COUNTER_WIDE, COUNTER_HIGH, k),
		"mult": _rect(DRAW_WIDE - SIDE - COUNTER_WIDE, COUNTER_Y, COUNTER_WIDE, COUNTER_HIGH, k),
		"head": _rect(SIDE, HEAD_Y, wide * 0.62, HEAD_HIGH, k),
		"stage": _rect(SIDE, STAGE_TOP, wide, STAGE_END - STAGE_TOP, k),
		"boss": _rect(SIDE, BOSS_Y, wide, BOSS_HIGH, k),
		"panel": _rect(SIDE, CARD_Y, wide, STAGE_END - CARD_Y, k),
		"foot": Rect2(SIDE * k, STAGE_END * k, wide * k, maxf(area.y - STAGE_END * k, 0.0))}
	var figures: Array[Rect2] = []
	var each := (wide - FIGURE_GAP * 3.0) / 4.0
	for i in 4:
		figures.append(_rect(SIDE + i * (each + FIGURE_GAP), FIGURE_Y, each, FIGURE_HIGH, k))
	out["figures"] = figures
	var cards: Array[Rect2] = []
	for i in Stage.BAR_COUNT:
		cards.append(_rect(SIDE, CARD_Y + i * CARD_STEP, wide, CARD_HIGH, k))
	out["cards"] = cards
	return out

static func _rect(x: float, y: float, w: float, h: float, k: float) -> Rect2:
	return Rect2(x * k, y * k, w * k, h * k)

## Die Kennfarbe der Hauptzeile.
func tint() -> Color:
	return StageText.tone_color(String(lines()["tone"]))

func _draw() -> void:
	if size.x < 40.0 or _state.is_empty():
		return
	var k := size.x / DRAW_WIDE
	var rects := layout(size)
	var head := StageText.header(_state).split(" · ")
	var boss_stage := Stage.is_boss(int(_state.get("number", 1)))
	_text(Vector2(DRAW_WIDE - SIDE, LEAD_Y) * k, head[0], LEAD_FONT * k, RuleGlyph.TINT if boss_stage else StageBarsView.MUTED, 2, HEADER_ROOM * k)
	_text(Vector2(DRAW_WIDE - SIDE, HEADER_Y) * k, head[1], HEADER_FONT * k, StageBarsView.INK, 2, HEADER_ROOM * k)
	if veiled:
		return
	var said := lines()
	var room := (DRAW_WIDE - SIDE * 2.0) * k
	_text(Vector2(SIDE, LINE_Y) * k, String(said["line"]), LINE_FONT * k, tint(), 0, room)
	_hint(String(said["hint"]), k, room)
	var numbers := figures()
	for i in numbers.size():
		var box: Rect2 = rects["figures"][i]
		var calm: bool = numbers[i][2] == StageText.TONE_CALM
		var color := StageText.tone_color(numbers[i][2])
		_box(box, FIGURE_BG, FIGURE_RIM if calm else color, 4.0 * k, 10.0 * k)
		var mid := box.get_center().x
		_text(Vector2(mid, box.position.y + 78.0 * k), String(numbers[i][0]), FIGURE_FONT * k, color, 1, box.size.x - 16.0 * k)
		_text(Vector2(mid, box.position.y + 120.0 * k), String(numbers[i][1]), CAPTION_FONT * k, StageBarsView.MUTED, 1,
			box.size.x - 16.0 * k)
	_boss(rects["boss"], StageText.boss_card(_state), k)
	if cards_hidden:
		return
	var shown := cards()
	for i in shown.size():
		_card(rects["cards"][i], shown[i], k)

## Eine Zeile; was nicht hineinpaßt, bricht in zwei kleinere.
func _hint(text: String, k: float, room: float) -> void:
	var wide := get_theme_default_font().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, int(HINT_FONT * k)).x
	if wide <= room * 1.15:
		_text(Vector2(SIDE, HINT_Y) * k, text, HINT_FONT * k, StageBarsView.MUTED, 0, room)
		return
	var halves := split_lines(text)
	for i in halves.size():
		_text(Vector2(SIDE, HINT_Y - 14.0 + HINT_STEP * i) * k, halves[i], HINT_SMALL * k, StageBarsView.MUTED, 0, room)

## Bricht am Leerzeichen, das der Mitte am nächsten liegt.
static func split_lines(text: String) -> PackedStringArray:
	var best := -1
	for at in text.length():
		if text[at] == " " and (best < 0 or absi(at * 2 - text.length()) < absi(best * 2 - text.length())):
			best = at
	return PackedStringArray([text]) if best < 0 else PackedStringArray([text.left(best), text.substr(best + 1)])

## Der Boss: Etappe und Level, seine Regel als Satz, darunter wann er kommt oder was er sperrt.
func _boss(box: Rect2, card: Dictionary, k: float) -> void:
	if card.is_empty():
		return
	var tint := RuleGlyph.TINT if card["tone"] != StageText.TONE_GOOD else StageBarsView.GREEN
	var room := box.size.x - 52.0 * k
	_box(box, CARD_BG, tint if card["tone"] != StageText.TONE_CALM else tint.darkened(0.45), 4.0 * k, 12.0 * k)
	_text(box.position + Vector2(26, 52) * k, String(card["title"]), NAME_FONT * k, tint, 0, room * 0.6)
	_text(Vector2(box.end.x - 24.0 * k, box.position.y + 52.0 * k), String(card["goal"]), GAIN_FONT * k, StageBarsView.GOLD, 2, room * 0.38)
	RuleGlyph.draw(self, card["group"], box.position + Vector2(26, 78) * k, 34.0 * k, RuleGlyph.TINT)
	_text(box.position + Vector2(74, 108) * k, String(card["rule"]), RULE_FONT * k, StageBarsView.INK, 0, room - 48.0 * k)
	_text(box.position + Vector2(26, 160) * k, String(card["note"]), NOTE_FONT * k, StageBarsView.MUTED, 0, room)

func _card(box: Rect2, card: Dictionary, k: float) -> void:
	var rim: Color = CARD_RIMS[card["state"]]
	_box(box, CARD_BG, rim, 4.0 * k, 12.0 * k)
	var room := box.size.x - 52.0 * k
	_text(box.position + Vector2(26, 54) * k, String(card["name"]), NAME_FONT * k, rim.lightened(0.25), 0, NAME_ROOM * k)
	_text(Vector2(box.end.x - 24.0 * k, box.position.y + 54.0 * k), String(card["gain"]), GAIN_FONT * k, StageBarsView.GOLD, 2,
		room - NAME_ROOM * k)
	_text(box.position + Vector2(26, 110) * k, String(card["note"]), NOTE_FONT * k, StageBarsView.MUTED, 0, room)

func _box(rect: Rect2, fill: Color, rim: Color, width: float, radius: float) -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = rim
	box.set_border_width_all(maxi(1, roundi(width)))
	box.set_corner_radius_all(int(radius))
	draw_style_box(box, rect)

## align 0 links, 1 mittig, 2 rechts; paßt sich in room ein.
func _text(at: Vector2, text: String, px: float, color: Color, align := 0, room := 0.0) -> void:
	if text == "":
		return
	var font := get_theme_default_font()
	var grade := maxi(6, int(px))
	var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, grade).x
	while room > 0.0 and wide > room and grade > 6:
		grade -= 1
		wide = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, grade).x
	draw_string(font, at - Vector2([0.0, wide * 0.5, wide][align], 0.0), text, HORIZONTAL_ALIGNMENT_LEFT, -1, grade, color)
