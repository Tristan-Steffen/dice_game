class_name PressNetView
extends RefCounted
## Die EINE Zelle eines Stempels: je Sorte Füllung und Zeichen. Die Karten-Fläche
## (StampShapeView) und die Backung (StampNetOven) zeichnen damit.

## Zahl-Zellen cyan, Operatoren amber.
const VALUE_TINT := Color("#8be9fd")
const OPERATOR_TINT := Color("#ffb347")
const EMPTY_CELL := Color("#12101f")
const EMPTY_RIM := Color("#2c2740")
## Eine verbrauchte Zelle verglimmt, sie verschwindet nicht.
const DRAINED_MODULATE := Color(0.34, 0.34, 0.40)
## Anteil der Zellbreite, den eine Aufschrift füllen darf, und ihr kleinster Grad.
const FIT_SHARE := 0.82
const MIN_FONT := 6

## Klartext der Verpuff-Gründe - EINE Quelle.
const FIZZLE_TEXT := {
	CardStamping.FIZZLE_NAKED: "verpufft: die Seite trägt kein Material",
	CardStamping.FIZZLE_DOPED: "verpufft: die Seite ist schon veredelt",
	CardStamping.FIZZLE_POINTER: "verpufft: kein Nachbar dieser Seite",
	BossStamp.FIZZLE_LOW: "verpufft: die Nachbarseite trägt schon so viele Augen",
}

## Die Sorte entscheidet Füllung und Zeichen: Zahl "+n", Material seine Farbe, Rune ihr
## Linienzug (dieselbe Quelle wie am Würfel), Operator seine Glyphe, Veredelung ihre
## Plakette - der Pfeil nur den Saum.
static func stamp_cell(entry: Dictionary, cell: float, accent: Color, dim := false) -> Panel:
	var kind := StampNet.kind_of(entry)
	var fill := EMPTY_CELL
	var rim := EMPTY_RIM
	var text := ""
	var tint := accent
	match kind:
		StampNet.KIND_VALUE:
			text = "+%d" % int(entry.get("value", 0))
			rim = VALUE_TINT
			tint = VALUE_TINT
		StampNet.KIND_FACTOR:
			text = StampNet.factor_glyph(int(entry.get("value", 1)))
			rim = PackDrawerView.MULTIPLIER_TINT
			tint = PackDrawerView.MULTIPLIER_TINT.lightened(0.35)
		StampNet.KIND_OPERATOR:
			text = StampNet.operator_cell_glyph(entry)
			rim = OPERATOR_TINT
			tint = OPERATOR_TINT
		StampNet.KIND_MATERIAL:
			fill = DieMaterial.tint_for(String(entry.get("id", "")), 1)
			rim = fill.lightened(0.3)
		StampNet.KIND_DOPE:
			rim = accent
		StampNet.KIND_RUNE:
			rim = accent
		StampNet.KIND_POINTER:
			rim = DieNetView.POINTER_COLOR
	var chip := Panel.new()
	chip.name = "StampCell"
	chip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = rim
	box.set_border_width_all(maxi(1, int(cell * 0.08)))
	box.set_corner_radius_all(maxi(1, int(cell * 0.2)))
	chip.add_theme_stylebox_override("panel", box)
	if kind == StampNet.KIND_RUNE:
		chip.add_child(_rune_glyph(String(entry.get("id", "")), cell))
	elif kind == StampNet.KIND_DOPE:
		chip.add_child(_stamp_dope(cell))
	elif text != "":
		chip.add_child(_stamp_label(text, cell, tint))
	if dim:
		chip.modulate = DRAINED_MODULATE
	return chip

static func _stamp_label(text: String, cell: float, tint: Color) -> Label:
	var label := Label.new()
	label.name = "CellMark"
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.clip_text = true
	label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	label.add_theme_font_size_override("font_size", _mark_font_size(label, text, cell))
	label.add_theme_color_override("font_color", tint)
	label.add_theme_color_override("font_outline_color", CasinoStyle.INK)
	label.add_theme_constant_override("outline_size", maxi(1, int(cell * 0.07)))
	label.text = text
	return label

## Der Grad einer Zell-Aufschrift: der gewohnte, solange der Text in die Zelle paßt -
## und sonst so weit herunter, daß er UNGESCHNITTEN steht. "+9" bleibt damit, wo es war;
## die verdichtete "4x+9" braucht es, denn das Label clippt stumm.
static func _mark_font_size(label: Label, text: String, cell: float) -> int:
	var top := maxi(MIN_FONT, int(cell * 0.44))
	var font := label.get_theme_font("font")
	if font == null:
		return top
	var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, top).x
	var room := cell * FIT_SHARE
	if wide <= room:
		return top
	return maxi(MIN_FONT, int(float(top) * room / wide))

## Der Runen-Linienzug FÜLLT sein Quadrat (Kante side), auf seinen eigenen Kasten
## gezogen - dieselbe Größe und Lage wie im Würfelnetz (2026-09-11; davor stand
## Streulicht als 3-px-Strich am Rand einer 34-px-Zelle). Unbekannte Rune: leer.
static func _rune_glyph(rune_id: String, side: float) -> Control:
	var mark := DieNetView.RuneGlyph.new()
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mark.size = Vector2.ONE * side
	var rune := Rune.by_id(rune_id)
	if rune == null:
		return mark
	mark.lines = Rune.glyph_lines(rune.glyph)
	mark.weights = Rune.glyph_weights(rune.glyph)
	mark.bounds = Rune.glyph_bounds(rune.glyph)
	mark.tint = rune.tint
	mark.core = rune.core
	return mark

## Die Veredelungs-Zelle trägt die Plakette des Netzes, mittig und groß.
static func _stamp_dope(cell: float) -> Control:
	var badge := DieNetView.LevelBadge.new()
	badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	badge.tint = Color("#9be7ff")
	var side := cell * 0.62
	badge.size = Vector2.ONE * side
	badge.position = Vector2.ONE * (cell - side) * 0.5
	return badge
