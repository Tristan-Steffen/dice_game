class_name StageHomeView
extends Control
## Die HEIMSEITE des Hubs: Etappe, eine Hauptzeile mit Hinweis, vier Zahlen und die drei Bosse.
## Malt nur, was StageText aus GameRun.stage_state() und der Vorschau des gezeigten Balkens macht.
## Geld und Energie sind Schilder des Hubs (HubView), ihr Platz steht in layout().

## Zeichenmaße bei einer Breite von DRAW_WIDE.
const DRAW_WIDE := 1050.0
const SIDE := 44.0
const HEAD_HIGH := 96.0
const HEADER_Y := 72.0
const HEADER_FONT := 44
const LINE_Y := 150.0
const LINE_FONT := 50
const HINT_Y := 210.0
const HINT_FONT := 40
const HINT_SMALL := 30
const HINT_STEP := 34.0
const FIGURE_Y := 262.0
const FIGURE_HIGH := 150.0
const FIGURE_GAP := 10.0
const FIGURE_FONT := 68
const CAPTION_FONT := 32
const HEADING_Y := 484.0
const HEADING_FONT := 40
const CARD_Y := 512.0
const CARD_STEP := 178.0
const CARD_HIGH := 162.0
const NAME_FONT := 46
const NAME_ROOM := 560.0
const SMALL_FONT := 36
const STAGE_TOP := 100.0
const STAGE_END := CARD_Y + CARD_STEP * 2.0 + CARD_HIGH

const HEADING := "BOSSE DIESER ETAPPE"
const REWARD := "Lohn: %s"
const FIGURE_BG := Color(0.04, 0.04, 0.1)
const FIGURE_RIM := Color(0.3, 0.32, 0.5)
const CARD_BG := Color(0.04, 0.035, 0.09)
const CARD_RIMS := {"open": Color(0.36, 0.38, 0.55), "waiting": StageBarsView.RED, "beaten": StageBarsView.GREEN,
	"off": Color(0.2, 0.2, 0.26)}

## Der Bestand liegt über der Seite: nur der Kopf bleibt.
var veiled := false:
	set(value):
		if veiled != value:
			veiled = value
			queue_redraw()
## Die Neuwurf-Auskunft steht auf dem Platz der Boss-Karten.
var bosses_hidden := false:
	set(value):
		if bosses_hidden != value:
			bosses_hidden = value
			queue_redraw()

var _state: Dictionary = {}
var _preview: Dictionary = {}
var _hovered := -1
var _peek: Dictionary = {}

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)

## preview = GameRun.preview_assign(hovered), solange der Zeiger auf einem Balken steht; peek = StageText.peek,
## die Auskunft zum Lohn unter dem Zeiger.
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
	return StageText.boss_cards(_state)

## Rechtecke in eigenen Pixeln: head (Geld und Energie), stage (alles darunter), figures[4], bosses, cards[3], foot.
static func layout(area: Vector2) -> Dictionary:
	var k := area.x / DRAW_WIDE
	var wide := DRAW_WIDE - SIDE * 2.0
	var out := {"head": _rect(SIDE, 0.0, wide * 0.62, HEAD_HIGH, k),
		"stage": _rect(SIDE, STAGE_TOP, wide, STAGE_END - STAGE_TOP, k),
		"bosses": _rect(SIDE, HEADING_Y - HEADING_FONT, wide, STAGE_END - HEADING_Y + HEADING_FONT, k),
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

## Die Kennfarbe der Hauptzeile und der Zahl „je Hand“.
func tint() -> Color:
	return StageText.tone_color(String(lines()["tone"]))

## „je Hand“ färbt sich nach dem Abstand zum Schnitt, sobald es eine Rechnung gibt.
func need_tint() -> Color:
	var shown: Dictionary = _preview.get("state", _state)
	var margin := String(shown.get("margin", ""))
	return CasinoStyle.margin_color(margin) if margin != "" else tint()

func _draw() -> void:
	if size.x < 40.0 or _state.is_empty():
		return
	var k := size.x / DRAW_WIDE
	var rects := layout(size)
	_text(Vector2(DRAW_WIDE - SIDE, HEADER_Y) * k, StageText.header(_state), HEADER_FONT * k, StageBarsView.INK, 2, 340.0 * k)
	if veiled:
		return
	var said := lines()
	var room := (DRAW_WIDE - SIDE * 2.0) * k
	_text(Vector2(SIDE, LINE_Y) * k, String(said["line"]), LINE_FONT * k, tint(), 0, room)
	_hint(String(said["hint"]), k, room)
	var numbers := figures()
	for i in numbers.size():
		var box: Rect2 = rects["figures"][i]
		var hot := i == numbers.size() - 1
		var color := need_tint() if hot else StageBarsView.INK
		_box(box, FIGURE_BG, (StageBarsView.CYAN if color == StageBarsView.INK else color) if hot else FIGURE_RIM, 4.0 * k, 10.0 * k)
		var mid := box.get_center().x
		_text(Vector2(mid, box.position.y + 82.0 * k), String(numbers[i][0]), FIGURE_FONT * k, color, 1, box.size.x - 16.0 * k)
		_text(Vector2(mid, box.position.y + 128.0 * k), String(numbers[i][1]), CAPTION_FONT * k, StageBarsView.MUTED, 1,
			box.size.x - 16.0 * k)
	if bosses_hidden:
		return
	_text(Vector2(SIDE, HEADING_Y) * k, HEADING, HEADING_FONT * k, StageBarsView.RED.lightened(0.2))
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

func _card(box: Rect2, card: Dictionary, k: float) -> void:
	var mode := String(card["state"])
	var rim: Color = CARD_RIMS[mode]
	var off := mode == "off"
	_box(box, CARD_BG, rim, (5.0 if mode == "waiting" else 3.0) * k, 12.0 * k)
	var room := box.size.x - 56.0 * k
	_text(box.position + Vector2(28, 56) * k, String(card["name"]), NAME_FONT * k,
		StageBarsView.MUTED if off else StageBarsView.INK, 0, NAME_ROOM * k)
	_text(Vector2(box.end.x - 26.0 * k, box.position.y + 54.0 * k), String(card["tag"]), SMALL_FONT * k, rim.lightened(0.25), 2,
		room - NAME_ROOM * k)
	_text(box.position + Vector2(28, 100) * k, String(card["rule"]), SMALL_FONT * k, StageBarsView.MUTED, 0, room)
	if String(card["reward"]) != "":
		_text(box.position + Vector2(28, 144) * k, REWARD % card["reward"], SMALL_FONT * k,
			StageBarsView.MUTED if off else StageBarsView.GOLD, 0, room)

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
