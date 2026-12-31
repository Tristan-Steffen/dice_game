class_name StageHomeView
extends Control
## Die HEIMSEITE des Hubs, Bilder und Zahlen statt Sätzen. Von oben: Geld, Energie (HubView) und Hände; der WEG:
## vier VIERTEL, das laufende ein Sechseck, dessen Rand sich mit den Leveln füllt, darin seine Etappen; EINE Zeile, der ganze LAUF; die
## HANDLEISTE, je Hand der Etappe eine Säule gegen die Linie, die jede bis zum Ziel schaffen muß; die BEUTE und was ein
## Fumble davon nimmt (im Laden die Blöcke, die noch eine Prägung annehmen); im Fuß der BESTWERT, mit Prestige.ENABLED statt
## dessen, was der Lauf an PRESTIGE wert ist, und die MARKEN, die nach ihm eine Wahl bringen.
## Sätze kommen erst unter dem Zeiger. Von der Grube aus sieht der Spieler nur bis PIT_SIGHT.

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
## Halbmesser der ruhenden Viertel und des laufenden.
const STOP := 54.0
const STOP_GOAL := 68.0
const STOP_FONT := 40
const GOAL_FONT := 42
## Die drei Etappen im Sechseck, unter der Zahl.
const DOT := 7.0
const DOT_STEP := 26.0
const DOT_Y := 32.0
const LINE_Y := 270.0
## Der schmale Balken des Laufs unter seiner Zeile.
const RUN_Y := 286.0
const RUN_HIGH := 14.0
const LINE_FONT := 40
const HINT_FONT := 34
const HINT_STEP := 40.0
const LOG_Y := 392.0
const LOG_HIGH := 426.0
const LOG_FONT := 36
const LOG_CAPTION := 40.0
const LOG_VALUES := 52.0
const VALUE_FONT := 30
const COLUMN_GAP := 12.0
## Die Linie liegt nie tiefer als bei diesem Teil der Höhe; was darüber hinausschießt, stößt oben an.
const NEED_LEAST := 0.4
const NEED_MOST := 0.8
const STAKE_Y := 846.0
const STAKE_HIGH := 250.0
const STAKE_FONT := 36
const PIECE := 92.0
const BLOCK_HIGH := 116.0
const WORTH_WIDE := 560.0
const WORTH_FONT := 44
const WORTH_WORD_FONT := 34
## Die Marken stehen zwischen dem Prestige und dem Menü.
const MARKS_LEFT := 24.0
const MARKS_WIDE := 300.0
const MARK_RADIUS := 15.0

## Was der Zeiger auf der Seite trifft.
const SPOT_GOAL := "goal"
const SPOT_STAKE := "stake"
const SPOT_WORTH := "worth"
const SPOT_MARKS := "marks"
const SPOT_RECORD := "record"

## So lange wechselt das Viertel: die laufende Tafel schließt sich, die nächste geht auf.
const QUARTER_TURN := 1.5

const RIM := Color(0.3, 0.32, 0.5)
const PAGE := Color(0.04, 0.035, 0.09)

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

var _loot: Array = []
var _fumble := ""
var _state: Dictionary = {}
var _preview: Dictionary = {}
var _hovered := -1
var _peek: Dictionary = {}
var _records: Dictionary = {}
## Fortschritt des Wechsels (1 = steht) und die Karte des Viertels, das sich dabei schließt.
var _turn := 1.0
var _turn_card: Dictionary = {}
var _turn_tween: Tween

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)

## preview = die Hand am Balken hovered (StageText); peek = StageText.peek, die Auskunft unter dem Zeiger.
func set_state(state: Dictionary, preview := {}, hovered := -1, peek := {}) -> void:
	if state == _state and preview == _preview and hovered == _hovered and peek == _peek:
		return
	var was := _state
	_peek = peek
	_state = state
	_preview = preview
	_hovered = hovered
	if not was.is_empty() and not StageText.goal_of(was).is_empty():
		var step := StageText.quarter_of(state) - StageText.quarter_of(was)
		if step == 1:
			_begin_turn(StageText.goal_card(was))
		elif step != 0:
			settle_hard()
	queue_redraw()

func _begin_turn(card: Dictionary) -> void:
	settle_hard()
	if not is_inside_tree():
		return
	_turn_card = card
	_turn = 0.0
	_turn_tween = create_tween()
	_turn_tween.tween_method(func(t: float) -> void:
		_turn = t
		queue_redraw(), 0.0, 1.0, QUARTER_TURN)

## Wechselt gerade das Viertel? Der Stand ist schon der neue.
func turning() -> bool:
	return _turn_tween != null and _turn_tween.is_valid() and _turn < 1.0

func settle_hard() -> void:
	if _turn_tween != null and _turn_tween.is_valid():
		_turn_tween.kill()
	_turn = 1.0
	_turn_card = {}
	queue_redraw()

## Die enthüllten Stücke in der Grube und was der nächste Fumble kostet (RerollPanelView.fumble_line).
func set_loot(loot: Array, fumble: String) -> void:
	if loot == _loot and fumble == _fumble:
		return
	_loot = loot
	_fumble = fumble
	queue_redraw()

## Stufe der Startkosten -> {level, won} (Prestige.records).
func set_records(records: Dictionary) -> void:
	if records == _records:
		return
	_records = records.duplicate()
	queue_redraw()

func state() -> Dictionary:
	return _state

## Die Auskunft unter dem Zeiger, {} = keine: dann steht dort der Lauf.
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
		SPOT_RECORD:
			return StageText.peek_record(_state, _records)
		SPOT_STAKE:
			return StageText.peek_fumble(_fumble)
	return StageText.hand_lines(_state, _preview, _hovered)

func hand_log() -> Dictionary:
	return StageText.log_card(_state, _preview)

func stake() -> Dictionary:
	return StageText.stake_card(_state, _loot, _fumble)

## Die Matrix des Neuwurfs deckt die Handleiste.
func shows_matrix() -> bool:
	return rolling and spot == SPOT_STAKE

func spot_at(at: Vector2) -> String:
	if veiled or _state.is_empty():
		return ""
	var plan := layout(size, StageText.quarter_of(_state))
	if ((plan["goal"] as Rect2).has_point(at) or (plan["run"] as Rect2).has_point(at)) and not StageText.goal_card(_state).is_empty():
		return SPOT_GOAL
	if (plan["worth"] as Rect2).has_point(at) and not StageText.prestige_card(_state).is_empty():
		return SPOT_WORTH
	if (plan["marks"] as Rect2).has_point(at) and not StageText.choice_marks(_state).is_empty():
		return SPOT_MARKS
	if (plan["worth"] as Rect2).has_point(at) and not StageText.record_card(_state, _records).is_empty():
		return SPOT_RECORD
	return SPOT_STAKE if StageText.running(_state) and (plan["stake"] as Rect2).has_point(at) else ""

## Rechtecke in eigenen Pixeln: head (Geld und Energie), hands, stage (alles unter dem Kopf), path (die vier Viertel),
## darin goal (das laufende), line, darin run (der Lauf), log (die Handleiste oder die Matrix), stake, foot, darin links worth (Bestwert oder Prestige), daneben marks.
static func layout(area: Vector2, quarter := 1) -> Dictionary:
	var k := area.x / DRAW_WIDE
	var wide := DRAW_WIDE - SIDE * 2.0
	var out := {"head": _rect(SIDE, HEAD_Y, wide - HANDS_WIDE, HEAD_HIGH, k),
		"hands": _rect(DRAW_WIDE - SIDE - HANDS_WIDE, HEAD_Y, HANDS_WIDE, HEAD_HIGH, k),
		"stage": _rect(SIDE, STAGE_TOP, wide, STAGE_END - STAGE_TOP, k),
		"path": _rect(SIDE, PATH_Y, wide, PATH_HIGH, k),
		"goal": _rect(SIDE + (wide - STOP_GOAL * 2.0) * float(clampi(quarter, 1, Stage.QUARTERS) - 1) / float(Stage.QUARTERS - 1), PATH_Y,
			STOP_GOAL * 2.0, PATH_HIGH, k),
		"run": _rect(SIDE, PATH_Y + PATH_HIGH, wide, RUN_Y + RUN_HIGH - PATH_Y - PATH_HIGH, k),
		"line": _rect(SIDE, PATH_Y + PATH_HIGH, wide, LOG_Y - PATH_Y - PATH_HIGH, k),
		"log": _rect(SIDE, LOG_Y, wide, LOG_HIGH, k),
		"stake": _rect(SIDE, STAKE_Y, wide, STAKE_HIGH, k),
		"worth": Rect2(SIDE * k, STAGE_END * k, WORTH_WIDE * k, maxf(area.y - STAGE_END * k, 0.0)),
		"marks": Rect2((SIDE + WORTH_WIDE + MARKS_LEFT) * k, STAGE_END * k, MARKS_WIDE * k, maxf(area.y - STAGE_END * k, 0.0)),
		"foot": Rect2(SIDE * k, STAGE_END * k, wide * k, maxf(area.y - STAGE_END * k, 0.0))}
	return out

static func _rect(x: float, y: float, w: float, h: float, k: float) -> Rect2:
	return Rect2(x * k, y * k, w * k, h * k)

## Mitten von count Tafeln auf einer Linie, am Rand je pad Luft.
static func stops(box: Rect2, count: int, pad: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	var step := (box.size.x - pad * 2.0) / maxf(float(count - 1), 1.0)
	for i in count:
		out.append(Vector2(box.position.x + pad + step * float(i), box.get_center().y))
	return out

func _draw() -> void:
	if size.x < 40.0 or _state.is_empty():
		return
	var k := size.x / DRAW_WIDE
	var rects := layout(size)
	_hands(rects["hands"], k)
	if veiled:
		return
	var card := StageText.goal_card(_state, _preview)
	_way(rects["path"], StageText.quarters(_state), card, k)
	var said := lines()
	if not said.is_empty():
		_say(rects["line"], said, k)
	else:
		_run_line(rects["run"], StageText.run_card(_state, _preview), k)
	if not shows_matrix():
		_log(rects["log"], hand_log(), k)
	_stake(rects["stake"], stake(), k)
	_worth(rects["worth"], StageText.prestige_card(_state), k)
	_marks(rects["marks"], StageText.choice_marks(_state), k)
	_record(rects["worth"], StageText.record_card(_state, _records), k)

## „9 Hände“ rechts oben, die Zahl groß.
func _hands(box: Rect2, k: float) -> void:
	var said := StageText.hands_figure(_state, _preview)
	if said.is_empty():
		return
	var base := box.position.y + 64.0 * k
	var word := _text(Vector2(box.end.x, base), said[1], HANDS_WORD_FONT * k, StageBarsView.MUTED, 2, box.size.x * 0.68)
	_text(Vector2(box.end.x - word - 14.0 * k, base), said[0], HANDS_FONT * k, StageText.tone_color(said[2]), 2)

## Die vier Viertel: geschaffte gefüllt mit ihren Leveln, das laufende golden mit Level und Pflicht, kommende matt mit
## ihrem Faktor. Beim Wechsel schrumpft das alte zur Tafel, dann wächst das neue.
func _way(box: Rect2, row: Array, card: Dictionary, k: float) -> void:
	var at := stops(box, row.size(), STOP_GOAL * k)
	var closes := smoothstep(0.0, 0.5, _turn)
	var opens := smoothstep(0.5, 1.0, _turn)
	var now := StageText.quarter_of(_state) - 1
	for i in at.size() - 1:
		draw_line(at[i], at[i + 1], RIM, 7.0 * k)
		if row[i]["state"] == "done":
			draw_line(at[i], at[i].lerp(at[i + 1], opens if i == now - 1 else 1.0), StageBarsView.CYAN, 7.0 * k)
	for i in at.size():
		var plate: Dictionary = row[i]
		var levels := "+%d" % int(plate["levels"])
		var factor := "×%s" % BigNumber.decimal(float(plate["factor"]), 2)
		if i == now - 1 and closes < 1.0:
			_plate(at[i], lerpf(STOP_GOAL, STOP, closes) * k, PAGE.lerp(StageBarsView.CYAN, closes), StageBarsView.GOLD.lerp(StageBarsView.CYAN, closes),
				String(_turn_card["goal"]) if closes < 0.3 else levels, StageBarsView.GOLD if closes < 0.3 else PAGE, k)
		elif plate["state"] == "done":
			_plate(at[i], STOP * k, StageBarsView.CYAN, StageBarsView.CYAN, levels, PAGE, k)
		elif plate["state"] == "now" and opens >= 1.0:
			_goal(at[i], card, k)
		elif plate["state"] == "now":
			var tint := StageBarsView.MUTED.lerp(StageBarsView.GOLD, opens)
			_plate(at[i], lerpf(STOP, STOP_GOAL, opens) * k, PAGE, RIM.lerp(StageBarsView.GOLD.darkened(0.55), opens),
				factor if opens < 0.5 else String(card["goal"]), tint, k)
		else:
			_plate(at[i], STOP * k, PAGE, RIM, factor, StageBarsView.MUTED, k)

func _plate(at: Vector2, radius: float, fill: Color, rim: Color, text: String, ink: Color, k: float) -> void:
	draw_colored_polygon(_hexagon(at, radius), fill)
	_rim(at, radius - 3.0 * k, 0.0, 1.0, rim, 6.0 * k)
	_text(at + Vector2(0.0, 14.0 * k), text, STOP_FONT * k, ink, 1, radius * 1.7)

func _goal(at: Vector2, card: Dictionary, k: float) -> void:
	var tint := StageText.tone_color(String(card["tone"]))
	var radius := (STOP_GOAL - 5.0) * k
	draw_colored_polygon(_hexagon(at, radius), PAGE)
	_rim(at, radius, 0.0, 1.0, StageBarsView.ORANGE.darkened(0.55), 9.0 * k)
	var way := StageText.progress(_state, _preview)
	_rim(at, radius, float(way["now"]), float(way["after"]), Color(StageBarsView.GOLD, 0.5), 9.0 * k)
	_rim(at, radius, 0.0, float(way["now"]), StageBarsView.GREEN if float(way["now"]) >= 1.0 else StageBarsView.GOLD, 9.0 * k)
	_text(at + Vector2(0.0, 10.0 * k), String(card["goal"]), GOAL_FONT * k, tint, 1, radius * 1.5)
	var stages := StageText.path(_state)
	for i in stages.size():
		var dot := at + Vector2((float(i) - float(stages.size() - 1) * 0.5) * DOT_STEP, DOT_Y) * k
		if stages[i]["state"] == "done":
			draw_circle(dot, DOT * k, StageBarsView.CYAN, true, -1.0, true)
		elif stages[i]["state"] == "now":
			draw_circle(dot, DOT * k, StageBarsView.GOLD, true, -1.0, true)
		else:
			draw_arc(dot, (DOT - 1.5) * k, 0.0, TAU, 20, StageBarsView.MUTED, 3.0 * k, true)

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

## „LAUF 18/50“ und „noch 32“ über einem schmalen Balken.
func _run_line(box: Rect2, card: Dictionary, k: float) -> void:
	if card.is_empty():
		return
	var tint := StageText.tone_color(String(card["tone"]))
	_text(Vector2(box.position.x, LINE_Y * k), String(card["title"]), LINE_FONT * k, tint, 0, box.size.x * 0.55)
	_text(Vector2(box.end.x, LINE_Y * k), String(card["side"]), LINE_FONT * k,
		StageBarsView.MUTED if card["tone"] == StageText.TONE_CALM else tint, 2, box.size.x * 0.4)
	var bar := Rect2(box.position.x, RUN_Y * k, box.size.x, RUN_HIGH * k)
	draw_rect(bar, RIM.darkened(0.45))
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * float(card["after"]), bar.size.y)), Color(StageBarsView.GOLD, 0.5))
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * float(card["now"]), bar.size.y)),
		StageBarsView.CYAN if card["tone"] == StageText.TONE_CALM else tint)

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
		if at > 0 and text[at - 1] in [".", ";"]:
			off -= SENTENCE_BONUS
		if off < least:
			least = off
			best = at
	return PackedStringArray([text]) if best < 0 else PackedStringArray([text.left(best), text.substr(best + 1)])

## Je verbrauchter Hand eine Säule mit ihren Punkten: hell, wenn sie die Linie schafft; ein Fumble ist ein rotes Kreuz.
## Golden schraffiert die gezeigte Hand, leer, was noch zu spielen ist, zuletzt die Zugabe.
func _log(box: Rect2, card: Dictionary, k: float) -> void:
	var need := float(card["need"])
	var base := box.position.y + LOG_CAPTION * 0.8 * k
	var swatch := 0.0
	if need > 0.0:
		swatch = 62.0 * k
		draw_dashed_line(Vector2(box.position.x, base - 12.0 * k), Vector2(box.position.x + 46.0 * k, base - 12.0 * k), StageBarsView.GOLD, 4.0 * k, 12.0 * k)
	_text(Vector2(box.position.x + swatch, base), String(card["need_text"]), LOG_FONT * k,
		StageBarsView.GOLD if need > 0.0 else StageBarsView.GREEN, 0, box.size.x * 0.55)
	_text(Vector2(box.end.x, base), String(card["average"]), LOG_FONT * k, StageText.tone_color(String(card["tone"])), 2, box.size.x * 0.38)
	var hands: Array = card["hands"]
	var ghost := float(card["ghost"])
	var played := hands.size() + (1 if ghost >= 0.0 else 0)
	var count := maxi(maxi(1, int(card["columns"])), played + int(card["left"]))
	var field := Rect2(box.position + Vector2(0.0, (LOG_CAPTION + LOG_VALUES) * k), box.size - Vector2(0.0, (LOG_CAPTION + LOG_VALUES) * k))
	var each := field.size.x / float(count)
	var wide := each - COLUMN_GAP * k
	var most := ghost
	for hand: Dictionary in hands:
		most = maxf(most, float(hand["points"]))
	var top := scale_top(most, need)
	for i in count:
		var column := Rect2(field.position.x + each * float(i) + COLUMN_GAP * 0.5 * k, field.position.y, wide, field.size.y)
		if i >= played:
			_box(column, Color(PAGE, 0.45), Color(RIM, 0.85), 2.0 * k, 6.0 * k)
			if i == count - 1 and String(card["encore"]) != "":
				_text(Vector2(column.get_center().x, column.end.y - 18.0 * k), "Zugabe", VALUE_FONT * k,
					StageBarsView.GOLD if String(card["encore"]) == GameRun.ENCORE_OPEN else StageBarsView.MUTED, 1, wide)
			continue
		var live := i == hands.size()
		if not live and bool(hands[i]["fumble"]):
			var mid := Vector2(column.get_center().x, column.end.y - wide * 0.5)
			var arm := wide * 0.24
			draw_line(mid - Vector2(arm, arm), mid + Vector2(arm, arm), StageBarsView.RED, 7.0 * k, true)
			draw_line(mid + Vector2(-arm, arm), mid + Vector2(arm, -arm), StageBarsView.RED, 7.0 * k, true)
			continue
		var value := ghost if live else float(hands[i]["points"])
		var high := maxf(column_share(value, top) * column.size.y, 4.0 * k)
		var bar := Rect2(column.position.x, column.end.y - high, wide, high)
		var tint := StageBarsView.CYAN if value >= need else StageBarsView.CYAN.lerp(PAGE, 0.55)
		if live:
			tint = StageBarsView.GOLD
		_box(bar, Color(tint, 0.35 if live else 1.0), tint, 3.0 * k, 6.0 * k)
		_text(Vector2(column.get_center().x, bar.position.y - 10.0 * k), BigNumber.short(value), VALUE_FONT * k,
			tint if live else StageBarsView.INK, 1, each)
	if need > 0.0:
		var y := field.end.y - column_share(need, top) * field.size.y
		draw_dashed_line(Vector2(field.position.x, y), Vector2(field.end.x, y), StageBarsView.GOLD, 4.0 * k, 14.0 * k)

## Der Wert am oberen Rand der Handleiste: die Linie bleibt zwischen NEED_LEAST und NEED_MOST der Höhe.
static func scale_top(most: float, need: float) -> float:
	if need <= 0.0 or is_inf(need):
		return maxf(most, 1.0)
	return clampf(most, need / NEED_MOST, need / NEED_LEAST)

static func column_share(value: float, top: float) -> float:
	return 1.0 if is_inf(value) else clampf(value / top, 0.0, 1.0)

func _stake(box: Rect2, card: Dictionary, k: float) -> void:
	_box(box, Color(PAGE, 0.6), RIM, 3.0 * k, 14.0 * k)
	var inner := Rect2(box.position + Vector2(26.0, 0.0) * k, box.size - Vector2(52.0, 0.0) * k)
	var base := box.position.y + 54.0 * k
	_text(Vector2(inner.position.x, base), String(card["title"]), STAKE_FONT * k, StageBarsView.MUTED, 0, inner.size.x * 0.4)
	_text(Vector2(inner.end.x, base), String(card["side"]), STAKE_FONT * k, StageText.tone_color(String(card["side_tone"])), 2, inner.size.x * 0.58)
	var blocks: Array = card["blocks"]
	for i in blocks.size():
		var each := inner.size.x / float(blocks.size())
		var tile := Rect2(inner.position.x + each * float(i) + 8.0 * k, box.position.y + 96.0 * k, each - 16.0 * k, BLOCK_HIGH * k)
		if i in (card["gone"] as Array):
			_box(tile, Color(PAGE, 0.35), Color(RIM, 0.3), 2.0 * k, 10.0 * k)
			continue
		var free := bool(blocks[i])
		_box(tile, PAGE, StageBarsView.GOLD if free else Color(RIM, 0.6), 4.0 * k, 10.0 * k)
		_text(tile.get_center() + Vector2(0.0, 20.0 * k), str(i + 1), 56.0 * k, StageBarsView.GOLD if free else RIM, 1)
	if not blocks.is_empty():
		return
	var pieces: Array = card["pieces"]
	var step := inner.size.x / float(StageText.STAKE_PIECES)
	for i in StageText.STAKE_PIECES:
		var spot := Rect2(inner.position.x + step * float(i) + (step - PIECE * k) * 0.5, box.position.y + 110.0 * k, PIECE * k, PIECE * k)
		if i < pieces.size():
			var tint := Color(Pack.rarity_color(int(pieces[i]["tier"])), 1.0)
			_box(spot, PAGE, tint, 4.0 * k, 12.0 * k)
			_piece(String(pieces[i]["kind"]), spot.grow(-22.0 * k), tint)
		elif i == pieces.size() and int(card["more"]) > 0:
			_text(spot.get_center() + Vector2(0.0, 16.0 * k), "+%d" % int(card["more"]), 44.0 * k, StageBarsView.INK, 1, step)
		else:
			_box(spot, Color(PAGE, 0.35), Color(RIM, 0.45), 2.0 * k, 12.0 * k)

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

## Was der Lauf jetzt wert ist: „PRESTIGE 237“, dahinter der enthaltene Bonus, darunter ein wartendes Angebot.
func _worth(box: Rect2, card: Dictionary, k: float) -> void:
	if card.is_empty():
		return
	var waits := String(card["pending"]) != ""
	var base := box.get_center().y + (-14.0 if waits else 15.0) * k
	var x := box.position.x
	x += _text(Vector2(x, base), "PRESTIGE", WORTH_WORD_FONT * k, StageBarsView.MUTED) + 16.0 * k
	x += _text(Vector2(x, base), String(card["value"]), WORTH_FONT * k, PrestigeView.PRESTIGE_COLOR) + 20.0 * k
	if String(card["bonus"]) != "":
		_text(Vector2(x, base), "mit " + String(card["bonus"]), WORTH_WORD_FONT * k, StageBarsView.GOLD, 0, box.end.x - x)
	if waits:
		_text(Vector2(box.position.x, base + 42.0 * k), String(card["pending"]), WORTH_WORD_FONT * k, StageBarsView.GOLD, 0, box.size.x)

## „BESTES LEVEL 29 auf Stufe 2“, grün, sobald der Lauf ihn überholt.
func _record(box: Rect2, card: Dictionary, k: float) -> void:
	if card.is_empty():
		return
	var base := box.get_center().y + 15.0 * k
	var x := box.position.x
	x += _text(Vector2(x, base), "BESTES LEVEL", WORTH_WORD_FONT * k, StageBarsView.MUTED) + 16.0 * k
	x += _text(Vector2(x, base), String(card["value"]), WORTH_FONT * k,
		StageBarsView.GREEN if card["tone"] == StageText.TONE_GOOD else StageBarsView.INK) + 16.0 * k
	_text(Vector2(x, base), String(card["note"]), WORTH_WORD_FONT * k, StageBarsView.MUTED, 0, box.end.x - x)

## Je Marke eine Lampe mit ihrem Level: erreicht leuchtet sie, an der nächsten schließt sich der Ring.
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
			PrestigeView.PRESTIGE_COLOR if done else StageBarsView.MUTED)

func _box(rect: Rect2, fill: Color, rim: Color, width: float, radius: float) -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = rim
	box.set_border_width_all(maxi(1, roundi(width)))
	box.set_corner_radius_all(int(radius))
	draw_style_box(box, rect)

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
