class_name DieCardView
extends FaceCardView
## Die WÜRFEL-AUSKUNFT: drei Fächer wie die Seiten-Auskunft -
## links die ESSENZ (Element-Kachel mit Kürzel und Ordnungszahl, Name, Seltenheit, Wirkung
## auf einer Platte), in der Mitte die SEITEN (je End-Ziffer eine Reihe aus sechs Feldern,
## so viele leuchten, wie oft sie vorkommt, jedes in der Farbe seines Materials), rechts
## SUMME und SCHNITT der Augen. `show_die` ist der EINE Schreiber, nur der Wechsel baut.
## Höher als breit liegen Essenz, Seiten und Augen als ZEILEN untereinander.

const SOUL_SHARE := 0.34
const STATS_SHARE := 0.24
const PIP_OFF := Color(0.18, 0.2, 0.34)
const PIP_PLAIN := Color(0.51, 0.55, 0.86)
const SOULLESS_BG := Color(0.13, 0.145, 0.27)
## VERGLEICH: Gold ist der Würfel, der geht, Grün der, der kommt (wie in der Block-Matrix).
const OLD_TONE := BlockSummaryView.PICK
const NEW_TONE := BlockSummaryView.CANDIDATE
const WORSE_TONE := BlockSummaryView.WORSE
## Im VERGLEICH tragen die Seiten das meiste: zwei Felder für 6 Zellen samt Änderung.
const COMPARE_SOUL_SHARE := 0.28
const COMPARE_STATS_SHARE := 0.18
## ZEILEN: die Anteile von Essenz und Augen an der Höhe, den Rest tragen die Seiten.
const SOUL_ROW_SHARE := 0.4
const STATS_ROW_SHARE := 0.2
## Nur das Essenz-Fach - wo die Seiten nichts sagen (die Bank: alle schlicht).
var soul_only := false

var _def: DieDefinition
## Der ersetzte Würfel im VERGLEICH (null = kein Vergleich).
var _old: DieDefinition

## Der EINE Schreiber.
func show_die(def: DieDefinition) -> void:
	if def == null:
		_def = null
		_old = null
		_clear()
		_key = ""
		return
	var key := "die|" + _def_key(def)
	if key == _key:
		return
	_def = def.instantiate()
	_old = null
	_key = key
	_rebuild_from_key(key)

## Der VERGLEICH: beide Würfel in EINER Karte - Essenzen untereinander, die Seiten des neuen
## gefüllt mit goldenem Umriß dort, wo der alte sie trug, Summe und Schnitt mit Änderung.
func show_compare(old_def: DieDefinition, new_def: DieDefinition) -> void:
	if old_def == null or new_def == null:
		show_die(new_def if new_def != null else old_def)
		return
	var key := "cmp|%s|%s" % [_def_key(old_def), _def_key(new_def)]
	if key == _key:
		return
	_def = new_def.instantiate()
	_old = old_def.instantiate()
	_key = key
	_rebuild_from_key(key)

func comparing() -> bool:
	return _old != null

static func _def_key(def: DieDefinition) -> String:
	return "%s|%s|%s|%s" % [def.essence_id, str(def.faces), str(def.materials), str(def.levels)]

## Wie viele Seiten eines Würfels auf eine End-Ziffer enden.
static func digit_count(def: DieDefinition, digit: int) -> int:
	var out := 0
	for value: int in def.faces:
		if absi(value) % 10 == digit:
			out += 1
	return out

static func eye_total(def: DieDefinition) -> int:
	var total := 0
	for value: int in def.faces:
		total += value
	return total

## Die Wirkung einer Essenz, zerlegt in Wert, Art und Rest (die Worte von Essence.short).
## Ohne Zahl vorn spricht der ganze Satz.
static func effect_parts(short: String) -> Array:
	var tokens := short.split(" ", false, 1)
	if tokens.is_empty():
		return ["", KIND_PLAIN, ""]
	var first := tokens[0]
	var rest := tokens[1] if tokens.size() > 1 else ""
	if not first.contains("$") and first.to_int() == 0 and not first.contains("0"):
		return ["", KIND_PLAIN, short]
	if first.contains("$"):
		return [first, KIND_MONEY, rest]
	if first.contains("⚡"):
		return [first.replace("⚡", ""), KIND_ENERGY, ("Energie " + rest).strip_edges()]
	if rest.begins_with("Mult"):
		return [first, KIND_MULT, rest]
	if rest.begins_with("Krit") or first.begins_with("×"):
		return [first, KIND_CRIT, rest]
	if rest.begins_with("Basis"):
		return [first, KIND_BASE, rest]
	return [first, KIND_PLAIN, rest]

## Wie oft jede END-ZIFFER vorkommt (Spieler-Wunsch 2026-11-26: 8, 80008 und 233458 zählen
## alle als 8), von 0 bis 9: [[Ziffer, [Seiten…]], …].
static func face_groups(def: DieDefinition) -> Array:
	var by_value := {}
	for face in def.faces.size():
		var value := absi(int(def.faces[face])) % 10
		if not by_value.has(value):
			by_value[value] = []
		(by_value[value] as Array).append(face)
	var values := by_value.keys()
	values.sort()
	var out := []
	for value in values:
		out.append([value, by_value[value]])
	return out

## Der Schnitt je Seite in Worten ("3,7").
static func average_text(def: DieDefinition) -> String:
	var total := 0
	for value: int in def.faces:
		total += value
	var avg := float(total) / float(maxi(def.faces.size(), 1))
	if is_equal_approx(avg, roundf(avg)):
		return str(int(roundf(avg)))
	return ("%.1f" % avg).replace(".", ",")

func _rebuild_from_key(key: String) -> void:
	if not key.begins_with("die|") and not key.begins_with("cmp|"):
		super(key)
		return
	_clear()
	_key = key
	if _def == null or size.x <= 8.0 or size.y <= 8.0:
		return
	if soul_only:
		_build_soul_wide(Rect2(Vector2.ZERO, size))
		return
	if tall():
		_build_die_rows()
		return
	var gap := size.y / 30.0 * SLOT_GAP_UNITS
	var soul_w := size.x * (COMPARE_SOUL_SHARE if _old != null else SOUL_SHARE)
	var stats_w := size.x * (COMPARE_STATS_SHARE if _old != null else STATS_SHARE)
	var faces_w := size.x - soul_w - stats_w - gap * 2.0
	if _old != null:
		_build_soul_pair(Rect2(Vector2.ZERO, Vector2(soul_w, size.y)))
	else:
		_build_soul(Rect2(Vector2.ZERO, Vector2(soul_w, size.y)))
	_build_faces(Rect2(Vector2(soul_w + gap, 0.0), Vector2(faces_w, size.y)))
	_build_stats(Rect2(Vector2(soul_w + faces_w + gap * 2.0, 0.0), Vector2(stats_w, size.y)))

# --- Die Zeilen ---------------------------------------------------------------

func _build_die_rows() -> void:
	var gap := row_gap()
	var soul_h := size.y * SOUL_ROW_SHARE
	var stats_h := size.y * STATS_ROW_SHARE
	var soul_rect := Rect2(Vector2.ZERO, Vector2(size.x, soul_h))
	if _old != null:
		_build_soul_pair(soul_rect)
	else:
		_build_soul_tall(soul_rect)
	_build_faces(Rect2(Vector2(0.0, soul_h + gap),
		Vector2(size.x, size.y - soul_h - stats_h - gap * 2.0)))
	_build_stats(Rect2(Vector2(0.0, size.y - stats_h), Vector2(size.x, stats_h)))

## Die Essenz als Zeile: oben Kachel, Seltenheit und Name, darunter die Platte über die volle
## Breite - links der Wert, rechts die Wirkung.
func _build_soul_tall(rect: Rect2) -> void:
	var essence := Essence.by_id(_def.essence_id)
	if essence == null:
		_build_soul(rect)
		return
	var glow := _peak_one(essence.glow)
	var slot := _panel("Essenz", rect, Color(glow.r * 0.16, glow.g * 0.12, glow.b * 0.12),
		glow, 3.0)
	var pad := rect.size.y * 0.06
	var side := rect.size.y * 0.42
	var tile := _panel("Kachel", Rect2(Vector2(pad, pad), Vector2.ONE * side),
		Color(glow.r * 0.26, glow.g * 0.18, glow.b * 0.14), glow, 3.0, slot)
	_text(tile, "Ordnungszahl", str(Essence.number_of(essence.id)), Rect2(Vector2(side * 0.07,
		side * 0.04), Vector2(side * 0.5, side * 0.26)), glow, true, side * 0.22).horizontal_alignment \
		= HORIZONTAL_ALIGNMENT_LEFT
	_text(tile, "Kuerzel", Essence.symbol_of(essence.id), Rect2(Vector2(0, side * 0.26),
		Vector2(side, side * 0.66)), glow, false, side * 0.5)
	var left := pad * 2.2 + side
	var beside := rect.size.x - left - pad
	_text(slot, "Seltenheit", Essence.rarity_name(essence.rarity), Rect2(Vector2(left, pad),
		Vector2(beside, side * 0.36)), CAPTION_COLOR, false, side * 0.24).horizontal_alignment \
		= HORIZONTAL_ALIGNMENT_LEFT
	_text(slot, "Name", essence.display_name, Rect2(Vector2(left, pad + side * 0.36),
		Vector2(beside, side * 0.6)), glow, false, side * 0.42).horizontal_alignment \
		= HORIZONTAL_ALIGNMENT_LEFT
	var parts := effect_parts(essence.short)
	var top := pad * 2.0 + side
	var plate_rect := Rect2(Vector2(pad, top), Vector2(rect.size.x - pad * 2.0,
		rect.size.y - top - pad))
	var value := String(parts[0])
	var color := kind_color(String(parts[1])) if value != "" else glow
	var plate := _panel("Platte", plate_rect, PLATE_BG, color, 3.0, slot)
	var high := plate_rect.size.y
	var value_w := plate_rect.size.x * 0.34 if value != "" else 0.0
	if value != "":
		_text(plate, "Wert", value, Rect2(Vector2(pad * 0.5, 0), Vector2(value_w, high)), color,
			true, high * 0.62)
	_wrapped(plate, "Wirkung", String(parts[2]), Rect2(Vector2(value_w + pad, high * 0.06),
		Vector2(plate_rect.size.x - value_w - pad * 2.0, high * 0.88)), NOTE_COLOR, high * 0.27) \
		.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT if value != "" else HORIZONTAL_ALIGNMENT_CENTER

# --- Die Fächer ---------------------------------------------------------------

func _build_soul(rect: Rect2) -> void:
	var essence := Essence.by_id(_def.essence_id)
	if essence == null:
		var slot := _panel("Essenz", rect, SOULLESS_BG, NUMBER_RIM, 3.0)
		_text(slot, "Name", WorkshopInfoView.SOULLESS, Rect2(Vector2(0, rect.size.y * 0.3),
			Vector2(rect.size.x, rect.size.y * 0.24)), Color.WHITE, true, rect.size.y * 0.22)
		_text(slot, "Was", "ohne Essenz", Rect2(Vector2(0, rect.size.y * 0.54),
			Vector2(rect.size.x, rect.size.y * 0.14)), EMPTY_TEXT, false, rect.size.y * 0.1)
		return
	var glow := _peak_one(essence.glow)
	var slot := _panel("Essenz", rect, Color(glow.r * 0.16, glow.g * 0.12, glow.b * 0.12),
		glow, 3.0)
	var pad := rect.size.x * 0.05
	var side := minf(rect.size.y * 0.3, rect.size.x * 0.36)
	var tile := _panel("Kachel", Rect2(Vector2(pad, pad), Vector2.ONE * side),
		Color(glow.r * 0.26, glow.g * 0.18, glow.b * 0.14), glow, 3.0, slot)
	_text(tile, "Ordnungszahl", str(Essence.number_of(essence.id)), Rect2(Vector2(side * 0.07,
		side * 0.04), Vector2(side * 0.5, side * 0.26)), glow, true, side * 0.22).horizontal_alignment \
		= HORIZONTAL_ALIGNMENT_LEFT
	# Das Kürzel in der Tisch-Schrift: die Würfel-Schrift kennt weder Tiefzahlen noch γ.
	_text(tile, "Kuerzel", Essence.symbol_of(essence.id), Rect2(Vector2(0, side * 0.26),
		Vector2(side, side * 0.66)), glow, false, side * 0.5)
	var beside := pad * 2.0 + side
	_text(slot, "Seltenheit", Essence.rarity_name(essence.rarity), Rect2(Vector2(beside,
		pad), Vector2(rect.size.x - beside - pad, side * 0.3)), EMPTY_TEXT, false,
		side * 0.24).horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	# Der Name bekommt eine eigene Zeile über die ganze Breite - neben der Kachel las er klein.
	var name_h := rect.size.y * 0.15
	_text(slot, "Name", essence.display_name, Rect2(Vector2(pad, pad + side + pad * 0.3),
		Vector2(rect.size.x - pad * 2.0, name_h)), glow, false, name_h * 0.85) 		.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	var parts := effect_parts(essence.short)
	var plate_top := pad * 1.6 + side + name_h
	var plate_rect := Rect2(Vector2(pad, plate_top), Vector2(rect.size.x - pad * 2.0,
		rect.size.y - plate_top - pad))
	var color := kind_color(String(parts[1])) if String(parts[0]) != "" else glow
	var plate := _panel("Platte", plate_rect, PLATE_BG, color, 3.0, slot)
	if String(parts[0]) == "":
		var line := _text(plate, "Wirkung", String(parts[2]), Rect2(Vector2(pad * 0.5, 0),
			Vector2(plate_rect.size.x - pad, plate_rect.size.y)), Color(0.89, 0.9, 0.96), false,
			plate_rect.size.y * 0.2)
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		line.add_theme_font_size_override("font_size", _wrapped_size(line, plate_rect.size.y * 0.2))
		return
	_text(plate, "Wert", String(parts[0]), Rect2(Vector2(0, plate_rect.size.y * 0.04),
		Vector2(plate_rect.size.x, plate_rect.size.y * 0.56)), color, true,
		plate_rect.size.y * 0.52)
	var rest := _text(plate, "Wirkung", String(parts[2]), Rect2(Vector2(pad * 0.5,
		plate_rect.size.y * 0.6), Vector2(plate_rect.size.x - pad, plate_rect.size.y * 0.36)),
		Color(0.89, 0.9, 0.96), false, plate_rect.size.y * 0.17)
	rest.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rest.add_theme_font_size_override("font_size", _wrapped_size(rest, plate_rect.size.y * 0.17))

## Das Essenz-Fach als ZEILE: Kachel links, Seltenheit und Name daneben, rechts die Platte.
func _build_soul_wide(rect: Rect2) -> void:
	var essence := Essence.by_id(_def.essence_id)
	if essence == null:
		_build_soul(rect)
		return
	var glow := _peak_one(essence.glow)
	var slot := _panel("Essenz", rect, Color(glow.r * 0.16, glow.g * 0.12, glow.b * 0.12),
		glow, 3.0)
	var pad := rect.size.y * 0.1
	var side := rect.size.y - pad * 2.0
	var tile := _panel("Kachel", Rect2(Vector2(pad, pad), Vector2.ONE * side),
		Color(glow.r * 0.26, glow.g * 0.18, glow.b * 0.14), glow, 3.0, slot)
	_text(tile, "Ordnungszahl", str(Essence.number_of(essence.id)), Rect2(Vector2(side * 0.07,
		side * 0.04), Vector2(side * 0.5, side * 0.26)), glow, true, side * 0.22).horizontal_alignment 		= HORIZONTAL_ALIGNMENT_LEFT
	_text(tile, "Kuerzel", Essence.symbol_of(essence.id), Rect2(Vector2(0, side * 0.26),
		Vector2(side, side * 0.66)), glow, false, side * 0.5)
	var left := pad * 2.0 + side
	var plate_w := rect.size.x * 0.42
	var mid_w := rect.size.x - left - plate_w - pad * 2.0
	_text(slot, "Seltenheit", Essence.rarity_name(essence.rarity), Rect2(Vector2(left, pad),
		Vector2(mid_w, side * 0.28)), EMPTY_TEXT, false, side * 0.22).horizontal_alignment 		= HORIZONTAL_ALIGNMENT_LEFT
	var name_line := _text(slot, "Name", essence.display_name, Rect2(Vector2(left, pad + side * 0.3),
		Vector2(mid_w, side * 0.7)), glow, false, side * 0.34)
	name_line.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	name_line.autowrap_mode = TextServer.AUTOWRAP_WORD
	name_line.add_theme_font_size_override("font_size", _wrapped_size(name_line, side * 0.34))
	var parts := effect_parts(essence.short)
	var plate_rect := Rect2(Vector2(rect.size.x - plate_w - pad, pad), Vector2(plate_w, side))
	var color := kind_color(String(parts[1])) if String(parts[0]) != "" else glow
	var plate := _panel("Platte", plate_rect, PLATE_BG, color, 3.0, slot)
	var inset := pad * 0.5
	if String(parts[0]) == "":
		var line := _text(plate, "Wirkung", String(parts[2]), Rect2(Vector2(inset, 0),
			Vector2(plate_w - inset * 2.0, side)), Color(0.89, 0.9, 0.96), false, side * 0.24)
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		line.add_theme_font_size_override("font_size", _wrapped_size(line, side * 0.24))
		return
	_text(plate, "Wert", String(parts[0]), Rect2(Vector2(0, side * 0.04),
		Vector2(plate_w, side * 0.52)), color, true, side * 0.46)
	var rest := _text(plate, "Wirkung", String(parts[2]), Rect2(Vector2(inset, side * 0.56),
		Vector2(plate_w - inset * 2.0, side * 0.4)), Color(0.89, 0.9, 0.96), false, side * 0.2)
	rest.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rest.add_theme_font_size_override("font_size", _wrapped_size(rest, side * 0.2))

## VERGLEICH: die zwei Essenzen untereinander, oben die alte (Gold), unten die neue (Grün).
func _build_soul_pair(rect: Rect2) -> void:
	if tall():
		# In der Zeile stehen sie nebeneinander: links die alte, rechts die neue.
		var seam := row_gap()
		var wide := (rect.size.x - seam) * 0.5
		_build_soul_row(Rect2(rect.position, Vector2(wide, rect.size.y)), _old, "JETZT", OLD_TONE,
			"EssenzJetzt")
		_build_soul_row(Rect2(rect.position + Vector2(wide + seam, 0.0), Vector2(wide, rect.size.y)),
			_def, "NEU", NEW_TONE, "EssenzNeu")
		return
	var gap := rect.size.y * 0.04
	var high := (rect.size.y - gap) * 0.5
	_build_soul_row(Rect2(rect.position, Vector2(rect.size.x, high)), _old, "JETZT", OLD_TONE,
		"EssenzJetzt")
	_build_soul_row(Rect2(rect.position + Vector2(0.0, high + gap), Vector2(rect.size.x, high)),
		_def, "NEU", NEW_TONE, "EssenzNeu")

## Eine Essenz als Zeile: oben Schild und Kürzel, darunter Name und Wirkung über die ganze Breite.
func _build_soul_row(rect: Rect2, def: DieDefinition, tag: String, tone: Color,
		node_name: String) -> void:
	var essence := Essence.by_id(def.essence_id)
	var glow := _peak_one(essence.glow) if essence != null else EMPTY_TEXT
	var fill := Color(glow.r * 0.16, glow.g * 0.12, glow.b * 0.12) if essence != null 		else SOULLESS_BG
	var slot := _panel(node_name, rect, fill, tone, 3.0)
	var pad := rect.size.x * 0.06
	var wide := rect.size.x - pad * 2.0
	var line_h := (rect.size.y - pad * 2.0) * 0.25
	var head_w := wide
	if essence != null:
		var side := line_h * 1.1
		head_w -= side + pad * 0.5
		var tile := _panel("Kachel", Rect2(Vector2(rect.size.x - pad - side, pad), Vector2.ONE * side),
			Color(glow.r * 0.26, glow.g * 0.18, glow.b * 0.14), glow, 1.0, slot)
		_text(tile, "Kuerzel", Essence.symbol_of(essence.id), Rect2(Vector2.ZERO,
			Vector2.ONE * side), glow, false, side * 0.62)
	_text(slot, "Schild", tag, Rect2(Vector2(pad, pad), Vector2(head_w, line_h)), tone, false,
		line_h * 0.85).horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_text(slot, "Name", essence.display_name if essence != null else WorkshopInfoView.SOULLESS,
		Rect2(Vector2(pad, pad + line_h * 1.1), Vector2(wide, line_h)),
		glow if essence != null else Color.WHITE, false, line_h * 0.9).horizontal_alignment 		= HORIZONTAL_ALIGNMENT_LEFT
	var effect_rect := Rect2(Vector2(pad, pad + line_h * 2.2),
		Vector2(wide, rect.size.y - pad * 2.0 - line_h * 2.2))
	_wrapped(slot, "Wirkung", essence.short if essence != null else "ohne Essenz", effect_rect,
		Color(0.89, 0.9, 0.96), line_h * 0.75).horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT

## VERGLEICH: je End-Ziffer, die einer der beiden trägt, die Felder des neuen gefüllt, die
## des alten golden umrissen, rechts die Änderung.
func _build_faces_compare(rect: Rect2) -> void:
	var slot := _panel("Seiten", rect, SLOT_BG, NUMBER_RIM, 3.0)
	var digits := {}
	for def in [_old, _def]:
		for value: int in (def as DieDefinition).faces:
			digits[absi(value) % 10] = true
	var order := digits.keys()
	order.sort()
	var pad := rect.size.y * 0.06
	var side := rect.size.x * 0.04
	var row_h := (rect.size.y - pad * 2.0) / float(maxi(order.size(), 3))
	var top := pad + (rect.size.y - pad * 2.0 - row_h * float(order.size())) * 0.5
	var label_w := rect.size.x * 0.13
	var delta_w := rect.size.x * 0.15
	var cell := minf(row_h * 0.6, (rect.size.x - label_w - delta_w - side * 2.0) / 6.5)
	var wide := (rect.size.x - label_w - delta_w - side * 2.0) / 6.8 if tall() else cell
	var rim := maxf(2.0, cell * 0.14)
	for i in order.size():
		var digit := int(order[i])
		var faces: Array = []
		for face in _def.faces.size():
			if absi(int(_def.faces[face])) % 10 == digit:
				faces.append(face)
		var had := digit_count(_old, digit)
		var y := top + row_h * float(i)
		_text(slot, "Augen%d" % i, str(digit), Rect2(Vector2(pad * 0.5, y),
			Vector2(label_w, row_h)), Color.WHITE, true, row_h * 0.7)
		for k in 6:
			var fill := PIP_OFF
			if k < faces.size():
				var face := int(faces[k])
				var material_id := String(_def.materials[face])
				fill = DieMaterial.tint_for(material_id, 1) if material_id != "" else PIP_PLAIN
			var box := Rect2(Vector2(label_w + pad + float(k) * wide * 1.1,
				y + (row_h - cell) * 0.5), Vector2(wide, cell))
			var field := _panel("Feld%d_%d" % [i, k], box, fill, fill.darkened(0.35), 1.0, slot)
			if k < faces.size():
				_add_terraces(field, int(faces[k]))
			if k < had:
				_panel("Vorher", Rect2(Vector2.ZERO, box.size), Color(0, 0, 0, 0), OLD_TONE, rim,
					field)
		var delta := faces.size() - had
		if delta != 0:
			_text(slot, "Aenderung%d" % i, ("+%d" if delta > 0 else "–%d") % absi(delta),
				Rect2(Vector2(rect.size.x - delta_w - side, y), Vector2(delta_w, row_h)),
				NEW_TONE if delta > 0 else WORSE_TONE, true, row_h * 0.6).horizontal_alignment 				= HORIZONTAL_ALIGNMENT_RIGHT

func _build_faces(rect: Rect2) -> void:
	if _old != null:
		_build_faces_compare(rect)
		return
	var slot := _panel("Seiten", rect, SLOT_BG, NUMBER_RIM, 3.0)
	var groups := face_groups(_def)
	var pad := rect.size.y * 0.06
	var row_h := (rect.size.y - pad * 2.0) / float(maxi(groups.size(), 3))
	var top := pad + (rect.size.y - pad * 2.0 - row_h * float(groups.size())) * 0.5
	var label_w := rect.size.x * (0.15 if tall() else 0.3)
	var cell := minf(row_h * 0.56, (rect.size.x - label_w - pad * 2.0) / 6.6)
	# In der Zeile füllen die Felder die Breite.
	var wide := (rect.size.x - label_w - pad * 2.0) / 6.6 if tall() else cell
	for i in groups.size():
		var value := int(groups[i][0])
		var faces: Array = groups[i][1]
		var y := top + row_h * float(i)
		_text(slot, "Augen%d" % i, str(value), Rect2(Vector2(pad * 0.5, y),
			Vector2(label_w, row_h)), Color.WHITE, true, row_h * 0.7)
		for k in 6:
			var fill := PIP_OFF
			if k < faces.size():
				var face := int(faces[k])
				var material_id := String(_def.materials[face])
				fill = DieMaterial.tint_for(material_id, 1) if material_id != "" else PIP_PLAIN
			var box := Rect2(Vector2(label_w + pad + float(k) * wide * 1.1,
				y + (row_h - cell) * 0.5), Vector2(wide, cell))
			var field := _panel("Feld%d_%d" % [i, k], box, fill, fill.darkened(0.35), 1.0, slot)
			if k < faces.size():
				_add_terraces(field, int(faces[k]))

## Die Stufe einer Seite als Terrassen auf ihrem Feld.
func _add_terraces(field: Control, face: int) -> void:
	var terraces := TerraceMark.for_face(String(_def.materials[face]), _def.material_level(face))
	if terraces == null:
		return
	var side := minf(field.size.x, field.size.y)
	terraces.position = (field.size - Vector2.ONE * side) * 0.5
	terraces.size = Vector2.ONE * side
	field.add_child(terraces)

func _build_stats(rect: Rect2) -> void:
	var gap := row_gap() if tall() else rect.size.y * 0.05
	var box := Vector2((rect.size.x - gap) * 0.5, rect.size.y) if tall() \
		else Vector2(rect.size.x, (rect.size.y - gap) * 0.5)
	var first := Rect2(rect.position, box)
	var second := Rect2(rect.position + (Vector2(box.x + gap, 0.0) if tall()
		else Vector2(0.0, box.y + gap)), box)
	var total := eye_total(_def)
	if _old != null:
		var before := eye_total(_old)
		_stat_compare("Summe", first, str(total),
			str(before), signf(total - before), "Augen gesamt")
		var avg_new := float(total) / float(maxi(_def.faces.size(), 1))
		var avg_old := float(before) / float(maxi(_old.faces.size(), 1))
		_stat_compare("Schnitt", second, average_text(_def), average_text(_old),
			signf(avg_new - avg_old), "Ø je Seite")
		return
	_stat("Summe", first, str(total), "Augen gesamt")
	_stat("Schnitt", second, average_text(_def), "Ø je Seite")

func _stat(stat_name: String, rect: Rect2, value: String, caption: String) -> void:
	var slot := _panel(stat_name, rect, NUMBER_BG, NUMBER_RIM, 3.0)
	_text(slot, "Wert", value, Rect2(Vector2(0, rect.size.y * 0.04),
		Vector2(rect.size.x, rect.size.y * 0.66)), Color.WHITE, true, rect.size.y * 0.56)
	_text(slot, "Einheit", caption, Rect2(Vector2(0, rect.size.y * 0.7),
		Vector2(rect.size.x, rect.size.y * 0.24)), Color(0.67, 0.7, 0.84), false,
		rect.size.y * 0.16)

## VERGLEICH: groß der neue Wert (grün besser, rot schlechter), darunter golden der alte.
func _stat_compare(stat_name: String, rect: Rect2, value: String, before: String, trend: float,
		caption: String) -> void:
	var slot := _panel(stat_name, rect, NUMBER_BG, NUMBER_RIM, 3.0)
	var tone := Color.WHITE if trend == 0.0 else (NEW_TONE if trend > 0.0 else WORSE_TONE)
	_text(slot, "Wert", value, Rect2(Vector2(0, rect.size.y * 0.02),
		Vector2(rect.size.x, rect.size.y * 0.5)), tone, true, rect.size.y * 0.44)
	_text(slot, "Vorher", "jetzt " + before, Rect2(Vector2(0, rect.size.y * 0.5),
		Vector2(rect.size.x, rect.size.y * 0.24)), OLD_TONE, false, rect.size.y * 0.17)
	_text(slot, "Einheit", caption, Rect2(Vector2(0, rect.size.y * 0.74),
		Vector2(rect.size.x, rect.size.y * 0.22)), Color(0.67, 0.7, 0.84), false,
		rect.size.y * 0.14)

## Der größte Grad bis top_px, in dem der umbrochene Text in sein Label paßt, ohne ein Wort zu brechen.
func _wrapped_size(label: Label, top_px: float) -> int:
	var font: Font = label.get_theme_font("font")
	var px := maxi(6, int(top_px))
	for word in label.text.split(" "):
		while px > 6 and font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > label.size.x * 0.96:
			px -= 1
	while px > 6 and ShopController.wrapped_height(font, label.text, label.size.x, px, 0) \
			> label.size.y:
		px -= 1
	return px
