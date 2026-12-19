class_name BlockSummaryView
extends Control
## Die ZUSAMMENFASSUNG eines Blocks im Auskunft-Display der Auslage: eine MATRIX End-Ziffer ×
## Würfel (Spalte = Sitz wie auf dem Brett der Prägebank, Zeile = Ziffer 0-9, die Zelle leuchtet
## nach der Zahl ihrer Seiten), rechts je Ziffer die Summe und ihre Änderung, darunter zwei Kacheln (Augen, häufigste Ziffer) und
## eine Zeile Seelen/Material/Runen. Die Rechnung steht in BlockCardView; hier wird gemalt.
## VERGLEICH: die Spalte des gewählten Würfels ist golden; ein Kandidat aus dem Vorrat schreibt
## sie grün neu (was der gewählte trug, bleibt als goldener Umriß) - Gold geht, Grün kommt.
## Ohne Wahl ändert ein Kandidat nichts.

const INK := Color(0.89, 0.9, 0.96)
const MUTED := Color(0.55, 0.58, 0.7)
const CELL := Color(0.3, 0.75, 0.9)
const CELL_EMPTY := Color(0.12, 0.14, 0.18)
const SEAT_EMPTY := Color(0.07, 0.08, 0.1)
## Die überfahrene Spalte bzw. Zeile: neutral hell (Gold gehört der Wahl).
const HOVER := Color(0.95, 0.97, 1.0)
const PICK := Color(1.0, 0.72, 0.15)
const CANDIDATE := Color(0.35, 0.95, 0.5)
const WORSE := Color(1.0, 0.42, 0.38)
const TILE := Color(0.08, 0.09, 0.13)
const TILE_RIM := Color(0.3, 0.75, 0.9, 0.35)
## Anteile der Höhe: die Matrix trägt das meiste, darunter zwei Kacheln und eine Zeile.
const COLUMNS_SHARE := 0.68
const PAD_SHARE := 0.04
const TILES_SHARE := 0.18
## Kopfzeile (Würfel-Nummern) in Zeilenhöhen; Spalten in Würfel-Spaltenbreiten: Ziffer, je
## Sitz eine, Summe, Änderung.
const HEAD_ROWS := 1.15
const LABEL_COLS := 0.7
const TOTAL_COLS := 0.8
const DELTA_COLS := 0.7
## Die Helligkeit einer Zelle nach der Zahl ihrer Seiten (1, 2, 3+).
const COUNT_GLOW: Array[float] = [0.5, 0.78, 1.0]
## So weit schrumpft der Nachsatz einer Kachel, bevor auch ihr Wert kleiner wird.
const NOTE_SHRINK := 0.8

var _dice: Array = []
var _hover := -1
var _pick := -1
var _hover_row := -1
var _candidate: DieDefinition = null
## Die Nummer des ersten Würfels im Vorrat (Block 2 zeigt 7-12).
var first_number := 1

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

## Der EINE Schreiber: die Würfel (null = leerer Sitz), die überfahrene Ziffer, der gewählte
## Sitz, der Kandidat aus dem Vorrat, der überfahrene Sitz und die Nummer des ersten Würfels.
func show_block(dice: Array, hover_digit := -1, pick := -1,
		candidate: DieDefinition = null, hover_row := -1, first := 1) -> void:
	_dice = dice.duplicate()
	first_number = first
	_hover = hover_digit
	_pick = pick if pick >= 0 and pick < _dice.size() and _dice[pick] != null else -1
	_candidate = candidate
	_hover_row = hover_row if hover_row >= 0 and hover_row < _dice.size() else -1
	queue_redraw()

func picked() -> DieDefinition:
	return _dice[_pick] as DieDefinition if _pick >= 0 else null

func hovered_row() -> int:
	return _hover_row

func candidate() -> DieDefinition:
	return _candidate

## Ersetzt der Kandidat gerade den gewählten Würfel?
func comparing() -> bool:
	return _candidate != null and _pick >= 0

## Der Block, wie er stünde: der Kandidat ersetzt den gewählten; ohne Wahl bleibt er, wie er ist.
func shown_dice() -> Array:
	var out := _dice.duplicate()
	if comparing():
		out[_pick] = _candidate
	return out

## Eine Zelle der Matrix: `count` Seiten des gezeigten Würfels, `ghost` die des gewählten
## unter einem Kandidaten, `kind` "empty" (leerer Sitz), "pick", "candidate" oder "base".
func cell(row: int, digit: int) -> Dictionary:
	if row < 0 or row >= _dice.size() or _dice[row] == null:
		return {"count": 0, "ghost": 0, "kind": "empty"}
	var own := BlockCardView._count(_dice[row] as DieDefinition, digit)
	if row != _pick:
		return {"count": own, "ghost": 0, "kind": "base"}
	if _candidate == null:
		return {"count": own, "ghost": 0, "kind": "pick"}
	return {"count": BlockCardView._count(_candidate, digit), "ghost": own, "kind": "candidate"}

## Die Summe einer Ziffer, wie sie stünde, und ihre Änderung durch den Kandidaten.
func column_total(digit: int) -> int:
	return BlockCardView.digit_total(shown_dice(), digit)

func column_delta(digit: int) -> int:
	return column_total(digit) - BlockCardView.digit_total(_dice, digit)

func delta_text(digit: int) -> String:
	var delta := column_delta(digit)
	if delta == 0:
		return ""
	return ("+%d" if delta > 0 else "–%d") % absi(delta)

## Ist genau EINE Zelle gemeint (Sitz und Ziffer)?
func cell_hovered() -> bool:
	return _hover_row >= 0 and _hover >= 0

func hovered_digit() -> int:
	return _hover

func die_count() -> int:
	return maxi(_dice.size(), 1)

## Das Feld der Matrix samt Kopf, Ziffern-Spalte, Summe und Änderung (lokal).
func columns_rect() -> Rect2:
	var pad := size.y * PAD_SHARE
	return Rect2(Vector2(pad, pad), Vector2(maxf(size.x - pad * 2.0, 1.0),
		maxf(size.y * COLUMNS_SHARE - pad, 1.0)))

func _row_height() -> float:
	return columns_rect().size.y / (HEAD_ROWS + 10.0)

func _col_width() -> float:
	return columns_rect().size.x / (LABEL_COLS + float(die_count()) + TOTAL_COLS + DELTA_COLS)

## Die zwei Kacheln unter der Matrix (lokal).
func tile_rect(index: int) -> Rect2:
	var pad := size.y * PAD_SHARE
	var top := columns_rect().end.y + pad
	var w := (size.x - pad * 3.0) * 0.5
	return Rect2(Vector2(pad + float(index) * (w + pad), top), Vector2(w, size.y * TILES_SHARE))

## Die Zeile einer Ziffer über die Würfel-Spalten (lokal).
func digit_rect(digit: int) -> Rect2:
	var field := columns_rect()
	var high := _row_height()
	var wide := _col_width()
	return Rect2(Vector2(field.position.x + wide * LABEL_COLS,
		field.position.y + high * (HEAD_ROWS + float(digit))), Vector2(wide * float(die_count()), high))

## Die Spalte eines Sitzes über alle Ziffern (lokal).
func die_rect(seat: int) -> Rect2:
	var field := columns_rect()
	var high := _row_height()
	var wide := _col_width()
	return Rect2(Vector2(field.position.x + wide * (LABEL_COLS + float(seat)),
		field.position.y + high * HEAD_ROWS), Vector2(wide, high * 10.0))

func cell_rect(seat: int, digit: int) -> Rect2:
	var col := die_rect(seat)
	var line := digit_rect(digit)
	return Rect2(Vector2(col.position.x, line.position.y), Vector2(col.size.x, line.size.y))

## Die Ziffer unter einem lokalen Punkt (-1 = keine).
func digit_at(local: Vector2) -> int:
	for d in 10:
		if digit_rect(d).has_point(local):
			return d
	return -1

## Der Sitz unter einem lokalen Punkt (-1 = keiner).
func die_at(local: Vector2) -> int:
	for seat in _dice.size():
		if die_rect(seat).has_point(local):
			return seat
	return -1

## Die drei Aussagen: Augen, häufigste Ziffer, Seelen/Material/Runen.
func lines() -> Array[String]:
	var dice := shown_dice()
	var out: Array[String] = []
	out.append("Augen gesamt %d · Schnitt %s" % [BlockCardView.eye_total(dice),
		BlockCardView.average_text(dice)])
	var best := BlockCardView.best_digit(dice)
	out.append("Häufigste Ziffer: %d auf %d Würfeln" % [best, BlockCardView.dice_with(dice, best)]
		if best >= 0 else "Kein Würfel im Block")
	out.append(foot_text())
	return out

## Die Fußzeile: Seelen/Material/Runen.
func foot_text() -> String:
	return BlockCardView.trait_line(shown_dice())

## Die zwei Kacheln: Überschrift, Wert, Nachsatz.
func tiles() -> Array:
	var dice := shown_dice()
	var best := BlockCardView.best_digit(dice)
	var eyes := BlockCardView.eye_total(dice)
	var delta := eyes - BlockCardView.eye_total(_dice)
	var note := "Ø " + BlockCardView.average_text(dice)
	if comparing():
		note += " · %s%d" % ["+" if delta >= 0 else "", delta]
	return [
		{"label": "BLOCK · AUGEN", "value": str(eyes), "note": note,
			"tint": INK if not comparing() else (CANDIDATE if delta >= 0 else WORSE)},
		{"label": "HÄUFIGSTE ZIFFER", "value": str(best) if best >= 0 else "–",
			"note": ("auf %d Würfeln" % BlockCardView.dice_with(dice, best)) if best >= 0
				else "kein Würfel",
			"tint": INK},
	]

func _draw() -> void:
	var font := get_theme_default_font()
	if font == null:
		return
	var high := _row_height()
	var wide := _col_width()
	var field := columns_rect()
	var head_px := maxi(9, int(minf(high * HEAD_ROWS * 0.8, wide * 0.6)))
	var digit_px := maxi(8, int(minf(high * 0.8, wide * LABEL_COLS * 0.9)))
	var count_px := maxi(7, int(minf(high * 0.74, wide * 0.5)))
	var line := maxf(1.5, high * 0.1)
	var dice_end := field.position.x + wide * (LABEL_COLS + float(die_count()))
	for seat in _dice.size():
		var col := die_rect(seat)
		var tone := MUTED if _dice[seat] == null else INK
		if seat == _pick:
			tone = CANDIDATE if _candidate != null else PICK
		elif seat == _hover_row:
			tone = HOVER
		draw_string(font, Vector2(col.position.x, field.position.y + float(head_px) * 0.95),
			str(first_number + seat), HORIZONTAL_ALIGNMENT_CENTER, col.size.x, head_px, tone)
	for d in 10:
		var row := digit_rect(d)
		var lit := d == _hover
		var delta := column_delta(d)
		var total := column_total(d)
		var base := row.get_center().y
		if lit and not cell_hovered():
			draw_rect(Rect2(Vector2(field.position.x, row.position.y),
				Vector2(dice_end + wide * TOTAL_COLS - field.position.x, row.size.y)), Color(HOVER, 0.12))
		draw_string(font, Vector2(field.position.x, base + float(digit_px) * 0.36), str(d),
			HORIZONTAL_ALIGNMENT_CENTER, wide * LABEL_COLS, digit_px,
			HOVER if lit else (INK if total > 0 else MUTED))
		for seat in _dice.size():
			_draw_cell(font, cell_rect(seat, d), cell(seat, d), count_px, line)
		var total_color := INK if total > 0 else MUTED
		if delta != 0:
			total_color = CANDIDATE if delta > 0 else PICK
		draw_string(font, Vector2(dice_end, base + float(digit_px) * 0.36), str(total),
			HORIZONTAL_ALIGNMENT_CENTER, wide * TOTAL_COLS, digit_px, total_color)
		if delta != 0:
			draw_string(font, Vector2(dice_end + wide * TOTAL_COLS, base + float(digit_px) * 0.36),
				delta_text(d), HORIZONTAL_ALIGNMENT_CENTER, wide * DELTA_COLS, digit_px, total_color)
	if cell_hovered():
		draw_rect(cell_rect(_hover_row, _hover).grow(line * 0.5), HOVER, false, line * 1.6)
	elif _hover_row >= 0 and _hover_row != _pick:
		draw_rect(die_rect(_hover_row).grow(-line * 0.5), HOVER, false, line)
	if _pick >= 0:
		draw_rect(die_rect(_pick).grow(-line * 0.5), CANDIDATE if _candidate != null else PICK,
			false, line)
	_draw_tiles(font)
	var pad := size.y * PAD_SHARE
	var line_px := maxi(8, int(size.y * 0.07))
	var text := foot_text()
	# Die Zeile schrumpft, bis sie paßt - abgeschnitten wird nichts.
	while line_px > 8 and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1,
			line_px).x > size.x - pad * 2.0:
		line_px -= 1
	var line_top := tile_rect(0).end.y
	draw_string(font, Vector2(pad, line_top + (size.y - line_top) * 0.5 + float(line_px) * 0.35),
		text, HORIZONTAL_ALIGNMENT_CENTER, size.x - pad * 2.0, line_px, INK)

## Eine Zelle: gefüllt nach der Zahl ihrer Seiten (ab zwei steht die Zahl darin); unter einem
## Kandidaten bleibt, was der gewählte trug, als goldener Umriß.
func _draw_cell(font: Font, rect: Rect2, entry: Dictionary, count_px: int, line: float) -> void:
	var box := rect.grow_individual(-rect.size.x * 0.1, -rect.size.y * 0.1,
		-rect.size.x * 0.1, -rect.size.y * 0.1)
	var kind := String(entry["kind"])
	if kind == "empty":
		draw_rect(box, SEAT_EMPTY)
		return
	var count := int(entry["count"])
	var tone := CELL
	if kind == "pick":
		tone = PICK
	elif kind == "candidate":
		tone = CANDIDATE
	if count <= 0:
		draw_rect(box, CELL_EMPTY)
	else:
		var glow := COUNT_GLOW[mini(count, COUNT_GLOW.size()) - 1]
		draw_rect(box, CELL_EMPTY.lerp(tone, glow))
		if count > 1:
			draw_string(font, Vector2(box.position.x, box.get_center().y + float(count_px) * 0.36),
				str(count), HORIZONTAL_ALIGNMENT_CENTER, box.size.x, count_px, Color(0.03, 0.04, 0.06))
	if int(entry["ghost"]) > 0:
		draw_rect(box.grow(-line * 0.5), PICK, false, line)

static func _text_width(font: Font, text: String, px: int) -> float:
	return font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x

## Die Grade (Wert, Nachsatz) einer Kachel: der Nachsatz schrumpft bis NOTE_SHRINK, dann beide -
## abgeschnitten wird nichts.
func tile_sizes(font: Font, index: int) -> Vector2i:
	var tile: Dictionary = tiles()[index]
	var rect := tile_rect(index)
	var room := rect.size.x - rect.size.y * 0.12 * 3.0
	var value_px := maxi(9, int(size.y * 0.1))
	var note_px := maxi(8, int(size.y * 0.055))
	var note_min := int(ceilf(note_px * NOTE_SHRINK))
	while _text_width(font, String(tile["value"]), value_px) \
			+ _text_width(font, String(tile["note"]), note_px) > room:
		if note_px > note_min:
			note_px -= 1
		elif value_px > note_px:
			value_px -= 1
		elif value_px > 6:
			value_px -= 1
			note_px -= 1
			note_min = note_px
		else:
			break
	return Vector2i(value_px, note_px)

func _draw_tiles(font: Font) -> void:
	var label_px := maxi(8, int(size.y * 0.055))
	var tile_list := tiles()
	for i in tile_list.size():
		var rect := tile_rect(i)
		var tile: Dictionary = tile_list[i]
		var sizes := tile_sizes(font, i)
		draw_rect(rect, TILE)
		draw_rect(rect, TILE_RIM, false, maxf(1.0, size.y * 0.005))
		var inset := rect.size.y * 0.12
		draw_string(font, rect.position + Vector2(inset, inset + float(label_px)),
			String(tile["label"]), HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - inset * 2.0, label_px, MUTED)
		var base := rect.end.y - inset
		draw_string(font, Vector2(rect.position.x + inset, base), String(tile["value"]),
			HORIZONTAL_ALIGNMENT_LEFT, -1, sizes.x, tile["tint"])
		var value_w := _text_width(font, String(tile["value"]), sizes.x)
		draw_string(font, Vector2(rect.position.x + inset * 2.0 + value_w, base), String(tile["note"]),
			HORIZONTAL_ALIGNMENT_LEFT, -1, sizes.y, MUTED)
