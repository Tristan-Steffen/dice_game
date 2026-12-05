class_name JukeboxScreenView
extends Control
## Der COVER-SCHIRM der Jukebox: die Cover in EINER Reihe, so hoch wie der Schirm, in der
## Spielreihenfolge (order); waagerecht blätterbar, links und rechts lugen Nachbarn gedämpft herein.
## Malt nur und meldet Treffer in eigenen Pixeln; den gebogenen Körper stellt JukeboxView.

const SIZE := Vector2i(2400, 392)
const TOP := 8.0
## Unter den Covern bleibt ein Band für die Blätter-Leiste.
const FOOT := 22.0
const CELL := SIZE.y - TOP - FOOT
const GAP := 24.0
## Die Ränder liegen hinter den Säulen der Front: dort lugen nur Nachbarspalten herein.
const MARGIN := 345.0
const PEEK_DIM := 0.35
const NAME_FONT_MIN := 16
const NAME_H := 52.0
const NAME_FONT := 36
const LAMP_R := 26.0
const LAMP_HIT := 46.0
const LAMP_INSET := 16.0
const BAR_H := 8.0
const SCROLL_RATE := 9.0
## Der gezogene Cover-Geist: so groß und so deckend folgt er dem Zeiger.
const GHOST_SCALE := 0.82
const GHOST_ALPHA := 0.85
const OFF_VEIL := Color(0.0, 0.0, 0.0, 0.55)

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
var _order: Array[int] = []
var _playing := -1
var _disabled: Array[int] = []
var _hover := Vector2i(KIND_NONE, -1)
var _drag := -1
var _drag_at := Vector2.ZERO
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

## Die Spielreihenfolge: order[p] ist der Song auf Platz p; ungültig = die Song-Reihenfolge.
func set_order(order: Array[int]) -> void:
	if order == _order:
		return
	_order = order.duplicate()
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

## Ein gezogenes Cover (Song slot) folgt dem Pixel at; -1 = keins. true = neu zu malen.
func set_drag(slot: int, at: Vector2) -> bool:
	if slot == _drag and (slot < 0 or at.is_equal_approx(_drag_at)):
		return false
	_drag = slot
	_drag_at = at
	queue_redraw()
	return true

func dragging() -> int:
	return _drag

func columns() -> int:
	return _names.size()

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

## Der Platz eines Songs in der Reihe.
func position_of(slot: int) -> int:
	if _order.size() != _names.size():
		return slot
	var p := _order.find(slot)
	return p if p >= 0 else slot

## Holt die Spalte eines Songs ins Bild.
func reveal(slot: int) -> void:
	if slot < 0:
		return
	var col := position_of(slot)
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
	var x := _x0() + (position_of(slot) - _shown) * (CELL + GAP)
	return Rect2(x, TOP, CELL, CELL)

## Liegt das Cover im Fenster zwischen den Rändern (nicht nur hereinlugend)?
func in_window(slot: int) -> bool:
	var r := cell_rect(slot)
	return r.position.x >= MARGIN - GAP - 1.0 and r.end.x <= SIZE.x - MARGIN + GAP + 1.0

func lamp_center(slot: int) -> Vector2:
	var r := cell_rect(slot)
	return r.position + Vector2(r.size.x - LAMP_R - LAMP_INSET, LAMP_R + LAMP_INSET)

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
		var dragged := k == _drag
		var target := _drag >= 0 and not dragged and covered
		if target:
			draw_rect(r.grow(10.0), Color(0.6, 0.95, 1.0))
		elif k == _playing:
			draw_rect(r.grow(8.0), GOLD)
		elif covered and _drag < 0:
			draw_rect(r.grow(6.0), Color(0.8, 0.8, 0.9))
		var lit := (1.0 if on else 0.45) * (1.15 if covered and _hover.x == KIND_COVER and _drag < 0 else 1.0)
		if not in_window(k):
			lit *= PEEK_DIM
		if dragged:
			lit *= 0.25
		_draw_cover(font, k, r, lit, 1.0)
	if _drag >= 0 and _drag < _names.size():
		var ghost := Rect2(_drag_at - Vector2(CELL, CELL) * GHOST_SCALE * 0.5, Vector2(CELL, CELL) * GHOST_SCALE)
		draw_rect(ghost.grow(6.0), Color(GOLD, GHOST_ALPHA))
		_draw_cover(font, _drag, ghost, 1.0, GHOST_ALPHA)
	if max_scroll() > 0:
		var track := Rect2(MARGIN, SIZE.y - BAR_H - 7.0, SIZE.x - 2.0 * MARGIN, BAR_H)
		draw_rect(track, Color(0.15, 0.13, 0.2))
		var share := float(visible_columns()) / columns()
		var w := track.size.x * share
		draw_rect(Rect2(track.position.x + (track.size.x - w) * _shown / max_scroll(), track.position.y, w, BAR_H), GOLD)

## Ein Cover samt Namensleiste und Lampe; ausgeschaltet liegt ein Schleier mit „AUS“ darüber.
func _draw_cover(font: Font, k: int, r: Rect2, lit: float, alpha: float) -> void:
	var on := is_on(k)
	var tint := Color(lit, lit, lit, alpha)
	var art: Texture2D = _covers[k] if k < _covers.size() else null
	if art != null:
		draw_texture_rect(art, r, false, tint)
	else:
		draw_rect(r, (_colors[k] if k < _colors.size() else LAMP_DARK) * tint)
	var scale := r.size.x / CELL
	var fade := Color(1, 1, 1, alpha * (1.0 if in_window(k) or k == _drag else PEEK_DIM))
	if not on:
		draw_rect(r, OFF_VEIL * fade)
		var off_size := int(NAME_FONT * 1.6 * scale)
		draw_string(font, Vector2(r.position.x, r.get_center().y + off_size * 0.36), "AUS",
			HORIZONTAL_ALIGNMENT_CENTER, r.size.x, off_size, NAME_OFF * fade)
	var bar_h := NAME_H * scale
	var bar := Rect2(r.position.x, r.end.y - bar_h, r.size.x, bar_h)
	draw_rect(bar, (Color(GOLD, 0.92) if k == _playing else Color(0, 0, 0, 0.7)) * Color(1, 1, 1, alpha))
	var text_color := Color(0.1, 0.07, 0.03) if k == _playing else (NAME_ON if on else NAME_OFF)
	var text := _names[k].to_upper()
	var font_size := int(name_font_size(font, text, (CELL - 12.0)) * scale)
	draw_string(font, Vector2(bar.position.x + 6.0, bar.position.y + bar_h * 0.5 + font_size * 0.36),
		text, HORIZONTAL_ALIGNMENT_CENTER, bar.size.x - 12.0, font_size, text_color * fade,
		TextServer.JUSTIFICATION_NONE)
	var lamp := r.position + Vector2(r.size.x - (LAMP_R + LAMP_INSET) * scale, (LAMP_R + LAMP_INSET) * scale)
	var lamp_hover := _hover == Vector2i(KIND_LAMP, k) and _drag < 0
	draw_circle(lamp, (LAMP_R + 5.0) * scale, (Color(1, 1, 1) if lamp_hover else Color(0, 0, 0, 0.75)) * Color(1, 1, 1, alpha))
	var color: Color = _colors[k] if k < _colors.size() else LAMP_DARK
	draw_circle(lamp, LAMP_R * scale, (color if on else LAMP_DARK) * Color(1, 1, 1, alpha))
