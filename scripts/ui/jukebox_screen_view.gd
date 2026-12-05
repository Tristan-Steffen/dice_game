class_name JukeboxScreenView
extends Control
## Der COVER-SCHIRM der Jukebox: Cover spaltenweise in zwei Reihen (paßt alles in eine, steht EINE
## mittig), waagerecht blätterbar; links und rechts lugen die Nachbarspalten gedämpft herein.
## Malt nur und meldet Treffer in eigenen Pixeln; den gebogenen Körper stellt JukeboxView.

const SIZE := Vector2i(2400, 560)
const ROWS := 2
const CELL := 222.0
const GAP := 26.0
const TOP := 24.0
## Die Ränder liegen hinter den Säulen der Front: dort lugen nur Nachbarspalten herein.
const MARGIN := 345.0
const PEEK_DIM := 0.35
const NAME_FONT_MIN := 14
const NAME_H := 36.0
const NAME_FONT := 26
const LAMP_R := 20.0
const LAMP_HIT := 34.0
const BAR_H := 10.0
const SCROLL_RATE := 9.0

const KIND_NONE := 0
const KIND_LAMP := 1
const KIND_COVER := 2

const BACK := Color(0.03, 0.025, 0.05)
const GOLD := Color(0.95, 0.72, 0.3)
const NAME_ON := Color(0.95, 0.9, 0.8)
const NAME_OFF := Color(0.45, 0.45, 0.5)
const LAMP_DARK := Color(0.1, 0.1, 0.12)

var _names: Array[String] = []
var _covers: Array[Texture2D] = []
var _colors: Array[Color] = []
var _playing := -1
var _disabled: Array[int] = []
var _hover := Vector2i(KIND_NONE, -1)
var _scroll := 0
var _shown := 0.0

func _init() -> void:
	size = Vector2(SIZE)
	mouse_filter = MOUSE_FILTER_IGNORE

## Sichtbare Spalten; bei weniger Songs steht der Block mittig.
static func visible_columns() -> int:
	return int((SIZE.x - 2.0 * MARGIN + GAP) / (CELL + GAP))

func set_songs(names: Array[String], covers: Array[Texture2D], colors: Array[Color]) -> void:
	_names = names.duplicate()
	_covers = covers.duplicate()
	_colors = colors.duplicate()
	_scroll = clampi(_scroll, 0, max_scroll())
	_shown = float(_scroll)
	queue_redraw()

func set_playing(index: int) -> void:
	if index == _playing:
		return
	_playing = index
	reveal(index)
	queue_redraw()

func set_disabled(off: Array[int]) -> void:
	if off == _disabled:
		return
	_disabled = off.duplicate()
	queue_redraw()

func set_hover(target: Vector2i) -> void:
	if target == _hover:
		return
	_hover = target
	queue_redraw()

## Reihen im Bild: EINE, solange alle Songs nebeneinander passen.
func rows() -> int:
	return 1 if _names.size() <= visible_columns() else ROWS

func columns() -> int:
	return ceili(float(_names.size()) / rows())

func max_scroll() -> int:
	return maxi(0, columns() - visible_columns())

func scroll_target() -> int:
	return _scroll

## Blättert um n Spalten (Endzustand zuerst, das Bild gleitet nach); false = schon am Rand.
func scroll_by(n: int) -> bool:
	var to := clampi(_scroll + n, 0, max_scroll())
	if to == _scroll:
		return false
	_scroll = to
	return true

## Holt die Spalte eines Songs ins Bild.
func reveal(slot: int) -> void:
	if slot < 0:
		return
	var col := slot / rows()
	if col < _scroll:
		_scroll = col
	elif col >= _scroll + visible_columns():
		_scroll = col - visible_columns() + 1
	_scroll = clampi(_scroll, 0, max_scroll())

func scrolling() -> bool:
	return not is_equal_approx(_shown, float(_scroll))

## Je Bild: das Bild gleitet zum Ziel; true, wenn es neu gemalt werden muß.
func advance(delta: float) -> bool:
	if not scrolling():
		return false
	_shown = lerpf(_shown, float(_scroll), 1.0 - exp(-SCROLL_RATE * delta))
	if absf(_shown - _scroll) < 0.002:
		_shown = float(_scroll)
	queue_redraw()
	return true

func settle() -> void:
	_shown = float(_scroll)
	queue_redraw()

func _x0() -> float:
	var cols := mini(columns(), visible_columns())
	return (SIZE.x - cols * CELL - (cols - 1) * GAP) * 0.5

func cell_rect(slot: int) -> Rect2:
	var col := slot / rows()
	var row := slot % rows()
	var x := _x0() + (col - _shown) * (CELL + GAP)
	var top := TOP if rows() > 1 else (SIZE.y - CELL) * 0.5
	return Rect2(x, top + row * (CELL + GAP), CELL, CELL)

## Liegt das Cover im Fenster zwischen den Rändern (nicht nur hereinlugend)?
func in_window(slot: int) -> bool:
	var r := cell_rect(slot)
	return r.position.x >= MARGIN - GAP - 1.0 and r.end.x <= SIZE.x - MARGIN + GAP + 1.0

func lamp_center(slot: int) -> Vector2:
	var r := cell_rect(slot)
	return r.position + Vector2(r.size.x - LAMP_R - 10.0, LAMP_R + 10.0)

## Was unter einem Pixel liegt: (Art, Song); Lampe vor Cover, hereinlugende Spalten zählen nicht.
func hit(pixel: Vector2) -> Vector2i:
	for k in _names.size():
		var r := cell_rect(k)
		if not in_window(k):
			continue
		if pixel.distance_to(lamp_center(k)) <= LAMP_HIT:
			return Vector2i(KIND_LAMP, k)
		if r.has_point(pixel):
			return Vector2i(KIND_COVER, k)
	return Vector2i(KIND_NONE, -1)

func is_on(slot: int) -> bool:
	return slot < _names.size() and not _disabled.has(slot)

## Der größte Grad bis NAME_FONT, in dem der Name ungeschnitten in die Breite paßt.
static func name_font_size(font: Font, text: String, width: float) -> int:
	var size := NAME_FONT
	while size > NAME_FONT_MIN and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > width:
		size -= 1
	return size

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, Vector2(SIZE)), BACK)
	var font := get_theme_default_font()
	for k in _names.size():
		var r := cell_rect(k)
		if r.end.x < 0.0 or r.position.x > SIZE.x:
			continue
		var on := is_on(k)
		var covered := _hover.y == k and _hover.x != KIND_NONE
		if k == _playing:
			draw_rect(r.grow(7.0), GOLD)
		elif covered:
			draw_rect(r.grow(5.0), Color(0.8, 0.8, 0.9))
		var lit := (1.0 if on else 0.3) * (1.15 if covered and _hover.x == KIND_COVER else 1.0)
		if not in_window(k):
			lit *= PEEK_DIM
		var tint := Color(lit, lit, lit)
		var art: Texture2D = _covers[k] if k < _covers.size() else null
		if art != null:
			draw_texture_rect(art, r, false, tint)
		else:
			draw_rect(r, _colors[k] * tint if k < _colors.size() else LAMP_DARK)
		var bar := Rect2(r.position.x, r.end.y - NAME_H, r.size.x, NAME_H)
		draw_rect(bar, Color(GOLD, 0.92) if k == _playing else Color(0, 0, 0, 0.7))
		var text_color := Color(0.1, 0.07, 0.03) if k == _playing else (NAME_ON if on else NAME_OFF)
		var text := _names[k].to_upper()
		var font_size := name_font_size(font, text, bar.size.x - 8.0)
		draw_string(font, Vector2(bar.position.x + 4.0, bar.position.y + NAME_H * 0.5 + font_size * 0.36),
			text, HORIZONTAL_ALIGNMENT_CENTER, bar.size.x - 8.0, font_size, text_color * Color(1, 1, 1, 1.0 if in_window(k) else PEEK_DIM),
			TextServer.JUSTIFICATION_NONE)
		var lamp := lamp_center(k)
		var lamp_hover := _hover == Vector2i(KIND_LAMP, k)
		draw_circle(lamp, LAMP_R + 4.0, Color(1, 1, 1) if lamp_hover else Color(0, 0, 0, 0.75))
		var color: Color = _colors[k] if k < _colors.size() else LAMP_DARK
		draw_circle(lamp, LAMP_R, color if on else LAMP_DARK)
	if max_scroll() > 0:
		var track := Rect2(MARGIN, SIZE.y - BAR_H - 10.0, SIZE.x - 2.0 * MARGIN, BAR_H)
		draw_rect(track, Color(0.15, 0.13, 0.2))
		var share := float(visible_columns()) / columns()
		var w := track.size.x * share
		draw_rect(Rect2(track.position.x + (track.size.x - w) * _shown / max_scroll(), track.position.y, w, BAR_H), GOLD)
