class_name PitTotalView
extends Control
## Die verschmolzene Gesamtzahl auf dem Grubenboden: „270 PUNKTE“ und darunter die Frage, wohin damit.
## Ohne Frage steht nur die Zahl. place() setzt die Mitte, die Karte paßt sich ihrem Text an.

const DRAW_HIGH := 478.0
const NUMBER_FONT := 84
const QUESTION_FONT := 42
const CARD_HIGH := 164.0
const NUMBER_ONLY_HIGH := 112.0
## Mitte der Karte unter der Mitte der Grube, in Anteilen ihrer Höhe.
const DROP := 0.215
const GROUND := Color(0.01, 0.02, 0.05, 0.88)
const POP := 1.18
const POP_TIME := 0.35
## So viel der Grubenbreite darf die Karte einnehmen.
const ROOM := 0.86

var value := 0.0
## Eigene Überschrift statt der Zahl ("" = die Zahl).
var headline := ""
var question := ""
var tone := StageText.TONE_ASK
var _unit := 1.0
var _room := INF
var _pop := 1.0
var _tween: Tween

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false

## pit = das Loch der Grube in Display-Pixeln.
func place(pit: Rect2) -> void:
	_unit = pit.size.y / DRAW_HIGH
	_room = pit.size.x * ROOM
	size = Vector2(_room, CARD_HIGH * _unit)
	position = pit.get_center() + Vector2(0.0, pit.size.y * DROP) - size * 0.5
	queue_redraw()

func center() -> Vector2:
	return position + size * 0.5

func seat(total: float, ask := "", mood := StageText.TONE_ASK, title := "") -> void:
	value = total
	headline = title
	question = ask
	tone = mood
	queue_redraw()

func set_value(total: float) -> void:
	if is_equal_approx(total, value):
		return
	value = total
	headline = ""
	pop()
	queue_redraw()

func pop() -> void:
	if not is_inside_tree():
		return
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_tween = create_tween()
	_tween.tween_method(func(s: float) -> void:
		_pop = s
		queue_redraw(), POP, 1.0, POP_TIME).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func settle_hard() -> void:
	if _tween != null and _tween.is_valid():
		_tween.kill()
	_pop = 1.0
	modulate = Color.WHITE
	queue_redraw()

func number_text() -> String:
	return headline if headline != "" else StageText.pit_number(value)

func _fit(font: Font, text: String, px: int, room: float) -> int:
	while px > 12 and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > room:
		px -= 1
	return px

func _draw() -> void:
	var font := get_theme_default_font()
	var pad := 35.0 * _unit
	var big := _fit(font, number_text(), int(NUMBER_FONT * _unit), _room - pad * 2.0)
	var small := _fit(font, question, int(QUESTION_FONT * _unit), _room - pad * 2.0)
	var big_wide := font.get_string_size(number_text(), HORIZONTAL_ALIGNMENT_LEFT, -1, big).x
	var small_wide := font.get_string_size(question, HORIZONTAL_ALIGNMENT_LEFT, -1, small).x if question != "" else 0.0
	var high := (CARD_HIGH if question != "" else NUMBER_ONLY_HIGH) * _unit
	var wide := maxf(big_wide, small_wide) + pad * 2.0
	var tint := StageText.tone_color(tone)
	draw_set_transform(size * 0.5, 0.0, Vector2.ONE * _pop)
	var box := StyleBoxFlat.new()
	box.bg_color = GROUND
	box.border_color = tint
	box.set_border_width_all(maxi(2, int(4.0 * _unit)))
	box.set_corner_radius_all(int(16.0 * _unit))
	draw_style_box(box, Rect2(Vector2(-wide, -high) * 0.5, Vector2(wide, high)))
	var base := -high * 0.5 + 84.0 * _unit
	_line(font, Vector2(-big_wide * 0.5, base), number_text(), big, tint)
	if question != "":
		_line(font, Vector2(-small_wide * 0.5, base + 55.0 * _unit), question, small, StageBarsView.INK)
	draw_set_transform(Vector2.ZERO)

func _line(font: Font, at: Vector2, text: String, px: int, color: Color) -> void:
	draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, 8, Color(0, 0, 0, 0.75))
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, color)
