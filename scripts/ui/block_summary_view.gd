class_name BlockSummaryView
extends Control
## Die ZUSAMMENFASSUNG eines Blocks im Auskunft-Display der Auslage: je END-ZIFFER 0-9 eine
## Spalte (oben die Zahl ihrer Seiten, der Balken, die Ziffer, darunter „nW“ = auf wie vielen
## Würfeln), darunter zwei Kacheln (Augen, häufigste Ziffer) und eine Zeile Seelen/Material/
## Runen. Die Rechnung steht
## in BlockCardView; hier wird nur gemalt. Die überfahrene Spalte leuchtet golden.
## VERGLEICH: der gewählte Würfel des Blocks steht als goldenes Stück oben auf jedem Balken; ein
## Kandidat aus dem Vorrat ersetzt ihn zur Probe (grün, das goldene bleibt als Umriß), und
## Zahlen und Kacheln zeigen den Block, wie er nach dem Tausch wäre.

const INK := Color(0.89, 0.9, 0.96)
const MUTED := Color(0.55, 0.58, 0.7)
const BAR := Color(0.3, 0.75, 0.9)
const BAR_EMPTY := Color(0.12, 0.14, 0.18)
const GOLD := Color(1.0, 0.83, 0.1)
## Anteile der Höhe: Spalten oben, Zeilen darunter (das Display ist breit und flach - die
## Zeilen bekommen den Grad, den die Höhe hergibt).
## Anteile der Höhe: die Spalten tragen das meiste, darunter zwei Kacheln und eine Zeile.
const COLUMNS_SHARE := 0.62
const PAD_SHARE := 0.04
const TILES_SHARE := 0.22
const TILE := Color(0.08, 0.09, 0.13)
const TILE_RIM := Color(0.3, 0.75, 0.9, 0.35)
const PICK := Color(1.0, 0.72, 0.15)
const CANDIDATE := Color(0.35, 0.95, 0.5)
const WORSE := Color(1.0, 0.42, 0.38)

var _dice: Array = []
var _hover := -1
var _pick := -1
var _candidate: DieDefinition = null

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

## Der EINE Schreiber: die Würfel (null = leerer Sitz), die überfahrene Ziffer, der gewählte
## Sitz und der Kandidat aus dem Vorrat.
func show_block(dice: Array, hover_digit := -1, pick := -1,
		candidate: DieDefinition = null) -> void:
	_dice = dice.duplicate()
	_hover = hover_digit
	_pick = pick if pick >= 0 and pick < _dice.size() and _dice[pick] != null else -1
	_candidate = candidate
	queue_redraw()

func picked() -> DieDefinition:
	return _dice[_pick] as DieDefinition if _pick >= 0 else null

func candidate() -> DieDefinition:
	return _candidate

## Der Block, wie er stünde: der Kandidat ersetzt den gewählten (ohne Wahl kommt er hinzu).
func shown_dice() -> Array:
	if _candidate == null:
		return _dice.duplicate()
	var out := _dice.duplicate()
	if _pick >= 0:
		out[_pick] = _candidate
	else:
		out.append(_candidate)
	return out

## Die Stücke eines Balkens: Grund (die übrigen Würfel), das hervorgehobene Stück (Kandidat,
## sonst der gewählte) und der Umriß des gewählten bei einem Kandidaten.
func segments(digit: int) -> Dictionary:
	var lead: DieDefinition = _candidate if _candidate != null else picked()
	var lead_n := BlockCardView._count(lead, digit) if lead != null else 0
	var total := BlockCardView.digit_total(shown_dice(), digit)
	var ghost := BlockCardView._count(picked(), digit) if _candidate != null and picked() != null else 0
	return {"base": total - lead_n, "lead": lead_n, "ghost": ghost, "total": total,
		"before": BlockCardView.digit_total(_dice, digit)}

func hovered_digit() -> int:
	return _hover

## Das Feld der Spalten (lokal).
func columns_rect() -> Rect2:
	var pad := size.y * PAD_SHARE
	return Rect2(Vector2(pad, pad), Vector2(maxf(size.x - pad * 2.0, 1.0),
		maxf(size.y * COLUMNS_SHARE - pad, 1.0)))

## Die zwei Kacheln unter den Spalten (lokal).
func tile_rect(index: int) -> Rect2:
	var pad := size.y * PAD_SHARE
	var top := columns_rect().end.y + pad
	var w := (size.x - pad * 3.0) * 0.5
	return Rect2(Vector2(pad + float(index) * (w + pad), top), Vector2(w, size.y * TILES_SHARE))

## Die Spalte einer Ziffer (lokal).
func column_rect(digit: int) -> Rect2:
	var field := columns_rect()
	var step := field.size.x / 10.0
	return Rect2(Vector2(field.position.x + step * float(digit), field.position.y),
		Vector2(step, field.size.y))

## Die Ziffer unter einem lokalen Punkt (-1 = keine).
func digit_at(local: Vector2) -> int:
	var field := columns_rect()
	if not field.has_point(local):
		return -1
	return clampi(int((local.x - field.position.x) / (field.size.x / 10.0)), 0, 9)

## Die drei Aussagen: Augen, häufigste Ziffer, Seelen/Material/Runen.
func lines() -> Array[String]:
	var dice := shown_dice()
	var out: Array[String] = []
	out.append("Augen gesamt %d · Schnitt %s" % [BlockCardView.eye_total(dice),
		BlockCardView.average_text(dice)])
	var best := BlockCardView.best_digit(dice)
	out.append("Häufigste Ziffer: %d auf %d Würfeln" % [best, BlockCardView.dice_with(dice, best)]
		if best >= 0 else "Kein Würfel im Block")
	out.append(BlockCardView.trait_line(dice))
	return out

## Die zwei Kacheln: Überschrift, Wert, Nachsatz.
func tiles() -> Array:
	var dice := shown_dice()
	var best := BlockCardView.best_digit(dice)
	var eyes := BlockCardView.eye_total(dice)
	var delta := eyes - BlockCardView.eye_total(_dice)
	var note := "Ø " + BlockCardView.average_text(dice)
	if _candidate != null:
		note += " · %s%d" % ["+" if delta >= 0 else "", delta]
	return [
		{"label": "AUGEN GESAMT", "value": str(eyes), "note": note,
			"tint": INK if _candidate == null else (CANDIDATE if delta >= 0 else WORSE)},
		{"label": "HÄUFIGSTE ZIFFER", "value": str(best) if best >= 0 else "–",
			"note": ("auf %d W" % BlockCardView.dice_with(dice, best)) if best >= 0 else "kein Würfel",
			"tint": INK},
	]

func _draw() -> void:
	var font := get_theme_default_font()
	if font == null:
		return
	var dice := shown_dice()
	var most := 1
	for d in 10:
		var seg := segments(d)
		most = maxi(most, maxi(int(seg["total"]), int(seg["base"]) + int(seg["ghost"])))
	var small := maxi(8, int(size.y * 0.075))
	var big := maxi(9, int(size.y * 0.12))
	var lead_color := CANDIDATE if _candidate != null else PICK
	for d in 10:
		var col := column_rect(d)
		var lit := d == _hover
		var seg := segments(d)
		var total := int(seg["total"])
		var on := BlockCardView.dice_with(dice, d)
		var color := GOLD if lit else (INK if total > 0 else MUTED)
		if _candidate != null and total != int(seg["before"]):
			color = CANDIDATE if total > int(seg["before"]) else WORSE
		var inner := col.grow_individual(-col.size.x * 0.2, 0.0, -col.size.x * 0.2, 0.0)
		var top := col.position.y + float(small) * 1.15
		var foot := col.end.y - float(big) * 1.05 - float(small) * 1.1
		var full := maxf(foot - top, 1.0)
		var per := full / float(most)
		draw_rect(Rect2(Vector2(inner.position.x, top), Vector2(inner.size.x, full)), BAR_EMPTY)
		var base_h := per * float(seg["base"])
		draw_rect(Rect2(Vector2(inner.position.x, foot - base_h), Vector2(inner.size.x, base_h)),
			BAR.lightened(0.35) if lit else BAR)
		var lead_h := per * float(seg["lead"])
		if lead_h > 0.0:
			draw_rect(Rect2(Vector2(inner.position.x, foot - base_h - lead_h),
				Vector2(inner.size.x, lead_h)), lead_color)
		var ghost_h := per * float(seg["ghost"])
		if ghost_h > 0.0:
			var line := maxf(1.5, inner.size.x * 0.08)
			draw_rect(Rect2(Vector2(inner.position.x, foot - base_h - ghost_h),
				Vector2(inner.size.x, ghost_h)).grow(-line * 0.5), PICK, false, line)
		draw_string(font, Vector2(col.position.x, col.position.y + float(small)), str(total),
			HORIZONTAL_ALIGNMENT_CENTER, col.size.x, small, color)
		draw_string(font, Vector2(col.position.x, foot + float(big) * 0.95), str(d),
			HORIZONTAL_ALIGNMENT_CENTER, col.size.x, big, color)
		draw_string(font, Vector2(col.position.x, col.end.y), "%dW" % on,
			HORIZONTAL_ALIGNMENT_CENTER, col.size.x, small, color if on > 0 else MUTED)
	var label_px := maxi(8, int(size.y * 0.06))
	var value_px := maxi(9, int(size.y * 0.11))
	var tile_list := tiles()
	for i in tile_list.size():
		var rect := tile_rect(i)
		var tile: Dictionary = tile_list[i]
		draw_rect(rect, TILE)
		draw_rect(rect, TILE_RIM, false, maxf(1.0, size.y * 0.005))
		var inset := rect.size.y * 0.12
		draw_string(font, rect.position + Vector2(inset, inset + float(label_px)),
			String(tile["label"]), HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - inset * 2.0, label_px, MUTED)
		var base := rect.end.y - inset
		draw_string(font, Vector2(rect.position.x + inset, base), String(tile["value"]),
			HORIZONTAL_ALIGNMENT_LEFT, -1, value_px, tile["tint"])
		var value_w := font.get_string_size(String(tile["value"]), HORIZONTAL_ALIGNMENT_LEFT, -1,
			value_px).x
		draw_string(font, Vector2(rect.position.x + inset * 2.0 + value_w, base), String(tile["note"]),
			HORIZONTAL_ALIGNMENT_LEFT, rect.size.x - inset * 3.0 - value_w, label_px, MUTED)
	var pad := size.y * PAD_SHARE
	var line_px := maxi(8, int(size.y * 0.07))
	var text := BlockCardView.trait_line(dice)
	# Die Zeile schrumpft, bis sie paßt - abgeschnitten wird nichts.
	while line_px > 8 and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1,
			line_px).x > size.x - pad * 2.0:
		line_px -= 1
	var line_top := tile_rect(0).end.y
	draw_string(font, Vector2(pad, line_top + (size.y - line_top) * 0.5 + float(line_px) * 0.35),
		text, HORIZONTAL_ALIGNMENT_CENTER, size.x - pad * 2.0, line_px, INK)
