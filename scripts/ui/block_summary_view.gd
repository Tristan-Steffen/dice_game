class_name BlockSummaryView
extends Control
## Die ZIFFERN-MATRIX eines Blocks: End-Ziffer × Würfel (Spalte = Sitz wie auf dem Brett der
## Prägebank), links die Ziffer, rechts ihre Summe, darunter EINE Zeile Augen/Essenzen/Material.
## MELDENDES Fenster: es malt nichts, der Körper ist DigitMatrixBody (table/). Die Rechnung steht
## in BlockCardView. VERGLEICH: Gold geht (gewählter Sitz), Grün kommt (Kandidat).

const CELL := Color(0.3, 0.75, 0.9)
const HOVER := Color(0.95, 0.97, 1.0)
const PICK := Color(1.0, 0.72, 0.15)
const CANDIDATE := Color(0.35, 0.95, 0.5)
const WORSE := Color(1.0, 0.42, 0.38)
const PAD_SHARE := 0.04
## Unter dem Brett ist die Höhe knapp.
const PAD_SHARE_FLAT := 0.015
## Die Zeile unter der Matrix, als Anteil der Höhe.
const FOOT_SHARE := 0.09
## Kopfzeile (Würfel-Nummern) in Zeilenhöhen; Spalten in Würfel-Spaltenbreiten: Ziffer, je
## Sitz eine, Summe.
const HEAD_ROWS := 1.15
const LABEL_COLS := 0.8
const TOTAL_COLS := 1.0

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
## Ziffer ohne Sitz heißt: die ganze Zeile.
func show_block(dice: Array, hover_digit := -1, pick := -1,
		candidate: DieDefinition = null, hover_row := -1, first := 1) -> void:
	_dice = dice.duplicate()
	first_number = first
	_hover = hover_digit
	_pick = pick if pick >= 0 and pick < _dice.size() and _dice[pick] != null else -1
	_candidate = candidate
	_hover_row = hover_row if hover_row >= 0 and hover_row < _dice.size() else -1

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

## Ist eine ganze Zeile gemeint (Ziffer ohne Sitz)?
func row_hovered() -> bool:
	return _hover_row < 0 and _hover >= 0

func hovered_digit() -> int:
	return _hover

## Der Grundriß hängt nie am Inhalt: immer mindestens ein Block breit.
func die_count() -> int:
	return maxi(_dice.size(), GameRun.BLOCK_SIZE)

## Das Feld der Matrix samt Kopf, Ziffern-Spalte und Summe (lokal).
func columns_rect() -> Rect2:
	var pad := _pad()
	return Rect2(Vector2(pad, pad), Vector2(maxf(size.x - pad * 2.0, 1.0),
		maxf(size.y * (1.0 - FOOT_SHARE) - pad * 2.0, 1.0)))

## Die Zeile Augen/Essenzen/Material unter der Matrix (lokal).
func foot_rect() -> Rect2:
	var pad := _pad()
	var top := columns_rect().end.y
	return Rect2(Vector2(pad, top), Vector2(maxf(size.x - pad * 2.0, 1.0), maxf(size.y - pad - top, 1.0)))

## Die Spalten-Teilung des Bretts darüber: linker Rand (lokal) und Spaltenbreite; links < 0 = eigene.
var _board_left := -1.0
var _board_column := 0.0

func set_board_columns(left: float, column: float) -> void:
	_board_left = left
	_board_column = column

func _on_board() -> bool:
	return _board_left >= 0.0 and _board_column > 0.0

func _pad() -> float:
	return size.y * (PAD_SHARE_FLAT if _on_board() else PAD_SHARE)

func _columns_left() -> float:
	return _board_left if _on_board() else columns_rect().position.x + _col_width() * LABEL_COLS

func _row_height() -> float:
	return columns_rect().size.y / (HEAD_ROWS + 10.0)

func _col_width() -> float:
	if _on_board():
		return _board_column
	return columns_rect().size.x / (LABEL_COLS + float(die_count()) + TOTAL_COLS)

## Die Zeile einer Ziffer über die Würfel-Spalten (lokal).
func digit_rect(digit: int) -> Rect2:
	var field := columns_rect()
	var high := _row_height()
	var wide := _col_width()
	return Rect2(Vector2(_columns_left(),
		field.position.y + high * (HEAD_ROWS + float(digit))), Vector2(wide * float(die_count()), high))

## Die Ziffer links ihrer Zeile (lokal).
func label_rect(digit: int) -> Rect2:
	var line := digit_rect(digit)
	return Rect2(Vector2(columns_rect().position.x, line.position.y), Vector2(line.position.x - columns_rect().position.x, line.size.y))

## Die Summe rechts ihrer Zeile (lokal).
func total_rect(digit: int) -> Rect2:
	var line := digit_rect(digit)
	return Rect2(Vector2(line.end.x, line.position.y), Vector2(columns_rect().end.x - line.end.x, line.size.y))

## Die Spalte eines Sitzes über alle Ziffern (lokal).
func die_rect(seat: int) -> Rect2:
	var field := columns_rect()
	var high := _row_height()
	var wide := _col_width()
	return Rect2(Vector2(_columns_left() + wide * float(seat),
		field.position.y + high * HEAD_ROWS), Vector2(wide, high * 10.0))

## Das Nummernfeld über der Spalte eines Sitzes (lokal).
func head_rect(seat: int) -> Rect2:
	var col := die_rect(seat)
	return Rect2(Vector2(col.position.x, columns_rect().position.y), Vector2(col.size.x, _row_height() * HEAD_ROWS))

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

## Die Zeile, deren Ziffer oder Summe unter einem lokalen Punkt liegt (-1 = keine).
func row_at(local: Vector2) -> int:
	for d in 10:
		if label_rect(d).has_point(local) or total_rect(d).has_point(local):
			return d
	return -1

## Der Sitz unter einem lokalen Punkt (-1 = keiner).
func die_at(local: Vector2) -> int:
	for seat in _dice.size():
		if die_rect(seat).has_point(local):
			return seat
	return -1

## Die Aussagen: Augen samt Schnitt, Essenzen/Material.
func lines() -> Array[String]:
	var dice := shown_dice()
	return ["Augen %d · Schnitt %s" % [BlockCardView.eye_total(dice), BlockCardView.average_text(dice)],
		foot_text()] as Array[String]

## Die Fußzeile: Essenzen/Material.
func foot_text() -> String:
	return BlockCardView.trait_line(shown_dice())

## Die EINE Zeile unter der Matrix.
func stat_line() -> String:
	return " · ".join(lines())

## Der Grundriß für den Körper in Display-Pixeln (origin = Lage des Fensters): plinth, cells
## (Sitz × 10 + Ziffer), labels, totals, heads, foot.
func body_rects(origin: Vector2) -> Dictionary:
	var cells: Array[Rect2] = []
	var heads: Array[Rect2] = []
	for seat in die_count():
		heads.append(Rect2(head_rect(seat).position + origin, head_rect(seat).size))
		for d in 10:
			var r := cell_rect(seat, d)
			cells.append(Rect2(r.position + origin, r.size))
	var labels: Array[Rect2] = []
	var totals: Array[Rect2] = []
	for d in 10:
		labels.append(Rect2(label_rect(d).position + origin, label_rect(d).size))
		totals.append(Rect2(total_rect(d).position + origin, total_rect(d).size))
	return {"plinth": Rect2(origin, size), "cells": cells, "labels": labels, "totals": totals,
		"heads": heads, "foot": Rect2(foot_rect().position + origin, foot_rect().size)}

## Was der Körper je Bild zeigt: cells (Sitz × 10 + Ziffer: count, ghost, kind, lit), rows (je
## Ziffer: total ("" = ungenutzt), unused, lit, tone), heads (text, tone), foot. Töne: ink, muted,
## hover, pick, candidate, worse.
func body_state() -> Dictionary:
	var cells: Array = []
	var heads: Array = []
	for seat in die_count():
		var tone := "muted" if seat >= _dice.size() or _dice[seat] == null else "ink"
		if seat == _pick:
			tone = "candidate" if _candidate != null else "pick"
		elif seat == _hover_row:
			tone = "hover"
		heads.append({"text": str(first_number + seat), "tone": tone})
		for d in 10:
			var entry := cell(seat, d)
			var lit := d == _hover and int(entry["count"]) > 0 \
				and (seat == _hover_row if _hover_row >= 0 else true)
			entry["lit"] = lit
			cells.append(entry)
	var rows: Array = []
	for d in 10:
		var total := column_total(d)
		var delta := column_delta(d)
		var unused := total <= 0 and delta == 0
		var tone := "muted" if unused else "ink"
		if delta != 0:
			tone = "candidate" if delta > 0 else "worse"
		var text := "" if unused else str(total)
		if delta != 0:
			text += " " + delta_text(d)
		rows.append({"total": text, "unused": unused, "lit": d == _hover and _hover_row < 0, "tone": tone})
	return {"cells": cells, "rows": rows, "heads": heads, "foot": stat_line()}
