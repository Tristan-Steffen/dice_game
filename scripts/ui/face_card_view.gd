class_name FaceCardView
extends Control
## Die SEITEN-AUSKUNFT: zwei feste Fächer - links die Zahl neutral, rechts das Material
## auf seiner echten Würfelseite. Jeder Wert steht in der Farbe, in der er in der
## Grube aufploppt. `show_face` ist der EINE Schreiber, nur der Wechsel baut.
## Ist die Karte höher als breit, liegen die Fächer als ZEILEN untereinander.

## Die Hintergründe des Material-Fachs (gebacken von tools/godot_face_material_probe.gd).
const FACE_DIR := "res://assets/textures/ui/face_cards/"
const SLOT_GAP_UNITS := 1.4
const NUMBER_SHARE := 0.24
## ZEILEN: der Anteil der Zahl an der Höhe, den Rest trägt das Material.
const NUMBER_ROW_SHARE := 0.2
## Ab diesem Verhältnis von Höhe zu Breite stapelt ein Fach.
const STACK_FROM := 1.1
const NOTE_COLOR := Color(0.89, 0.9, 0.96)
const CAPTION_COLOR := Color(0.67, 0.7, 0.84)
const RADIUS_SHARE := 0.07
const NUMBER_BG := Color(0.13, 0.145, 0.27)
const NUMBER_RIM := Color(0.35, 0.38, 0.59)
const EMPTY_RIM := Color(0.23, 0.25, 0.4)
const EMPTY_TEXT := Color(0.49, 0.53, 0.69)
const SLOT_BG := Color(0.105, 0.115, 0.22)
const PLATE_BG := Color(0.03, 0.03, 0.07, 0.86)
const TAG_BG := Color(0.04, 0.03, 0.06, 0.8)
const INK := Color(0.04, 0.04, 0.1)
const KIND_BASE := "base"
const KIND_MULT := "mult"
const KIND_CRIT := "crit"
const KIND_MONEY := "money"
const KIND_ENERGY := "energy"
const KIND_PLAIN := "plain"
## Die Wirkung eines Materials, zerlegt in Wert, Art, Einheit und Bedingung - je Stufe 1/2/3
## (die Worte von DieMaterial.shorts). Platzhalter: "%v" Augen, "%a" 20 + Augen, "%s" 10 × Augen,
## "%q" Augen², "%1" Einer, "%2" Einer + Zehner, "%3" Quersumme, "%h" höchste Ziffer,
## "%b"/"%c" Wachstum der Stufe 2/3.
const MATERIAL_EFFECTS := {
	DieMaterial.RUBY: [["+4", KIND_MULT, "Mult", ""], ["+10", KIND_MULT, "Mult", ""],
		["+%v", KIND_MULT, "Mult", "Augen"]],
	DieMaterial.AMBER: [["+%a", KIND_BASE, "Basis", "20 + Augen"],
		["+%s", KIND_BASE, "Basis", "10 × Augen"], ["+%q", KIND_BASE, "Basis", "Augen²"]],
	DieMaterial.GOLD: [["+$%1", KIND_MONEY, "", "Einerstelle"],
		["+$%2", KIND_MONEY, "", "Einer + Zehner"], ["+$%3", KIND_MONEY, "", "Quersumme"]],
	DieMaterial.BONE: [["+3", KIND_PLAIN, "Augen", "Seite wächst beim Nehmen"],
		["+%b", KIND_PLAIN, "Augen", "10 % · Seite wächst"], ["+%c", KIND_PLAIN, "Augen", "20 % · Seite wächst"]],
	DieMaterial.GLASS: [["×2", KIND_CRIT, "Krit", "Seite schrumpft 20 %"],
		["×3", KIND_CRIT, "Krit", "Seite schrumpft 20 %"], ["×%h", KIND_CRIT, "Krit", "höchste Ziffer · schrumpft 20 %"]],
	DieMaterial.COPPER: [["+1", KIND_ENERGY, "Energie", ""], ["+2", KIND_ENERGY, "Energie", ""],
		["+3", KIND_ENERGY, "Energie", ""]],
	DieMaterial.QUARTZ: [["+1", KIND_PLAIN, "Auslösung", ""], ["+2", KIND_PLAIN, "Auslösungen", ""],
		["+3", KIND_PLAIN, "Auslösungen", ""]],
}

static var _faces := {}

var _key := ""

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED and _key != "":
		var shown := _key
		_key = ""
		_rebuild_from_key(shown)

## Die Farbe einer Wertungsart - dieselbe wie ihre Zuwachs-Zahl in der Grube, auf ihr
## hellstes Glied normiert (auf der Platte darf sie nicht blühen).
static func kind_color(kind: String) -> Color:
	var raw := Color(1.0, 1.0, 1.0)
	match kind:
		KIND_BASE: raw = TableScreen.TRAIL_BASE_COLOR
		KIND_MULT: raw = TableScreen.TRAIL_MULT_COLOR
		KIND_CRIT: raw = TableScreen.CRIT_COLOR
		KIND_MONEY: raw = CasinoStyle.MONEY
		KIND_ENERGY: raw = CasinoStyle.ENERGY
	return _peak_one(raw)

static func _peak_one(color: Color) -> Color:
	var peak := maxf(color.r, maxf(color.g, color.b))
	if peak <= 0.0:
		return Color.WHITE
	return Color(color.r / peak, color.g / peak, color.b / peak, 1.0)

## Die Wirkung eines Materials auf einer Seite mit value Augen: [Wert, Art, Einheit,
## Bedingung] (leer = ohne Material).
static func material_effect(material_id: String, level: int, value: int) -> Array:
	var rows: Array = MATERIAL_EFFECTS.get(material_id, [])
	if rows.is_empty():
		return []
	var row: Array = (rows[clampi(level, 1, rows.size()) - 1] as Array).duplicate()
	var eyes := maxi(0, value)
	var none: Array[String] = []
	row[0] = String(row[0]).replace("%v", str(eyes)) \
		.replace("%a", str(MaterialEffects.AMBER_BASE + eyes)) \
		.replace("%s", str(MaterialEffects.AMBER_EYE_FACTOR * eyes)) \
		.replace("%q", ScoreBreakdown.format_points(MaterialEffects.base_once_for(DieMaterial.AMBER, none, 3, eyes))) \
		.replace("%1", str(MaterialEffects.gold_digits(eyes, 1))) \
		.replace("%2", str(MaterialEffects.gold_digits(eyes, 2))) \
		.replace("%3", str(MaterialEffects.gold_digits(eyes, 3))) \
		.replace("%h", str(MaterialEffects.highest_digit(eyes))) \
		.replace("%b", str(MaterialEffects.bone_growth_step(eyes, 2, none))) \
		.replace("%c", str(MaterialEffects.bone_growth_step(eyes, 3, none)))
	return row

## Der Hintergrund des Material-Fachs, je Stufe gebacken (null = keiner).
static func face_texture(material_id: String, level: int) -> Texture2D:
	var key := "%s_%d" % [material_id, clampi(level, 1, DieMaterial.MAX_LEVEL)]
	if not _faces.has(key):
		var path := FACE_DIR + key + ".png"
		_faces[key] = load(path) if ResourceLoader.exists(path) else null
	return _faces[key]

## Der EINE Schreiber: Seite face des Würfels def. number_text ersetzt die Zahl im
## linken Fach (eine Stempel-Zelle zeigt dort "+6" statt Augen).
func show_face(def: DieDefinition, face: int, number_text := "") -> void:
	if def == null or face < 0 or face >= def.faces.size():
		_clear()
		_key = ""
		return
	var key := "%d|%s|%d|%s" % [int(def.faces[face]), def.materials[face],
		def.material_level(face), number_text]
	if key == _key:
		return
	_key = key
	_rebuild_from_key(key)

func shown_key() -> String:
	return _key

func _clear() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()

func _rebuild_from_key(key: String) -> void:
	_clear()
	_key = key
	if size.x <= 8.0 or size.y <= 8.0:
		return
	var parts := key.split("|")
	var value := int(parts[0])
	var material_id := parts[1]
	var level := int(parts[2])
	var own_text := parts[3] if parts.size() > 3 else ""
	if tall():
		_build_rows(value, own_text, material_id, level)
		return
	var u := size.y / 30.0
	var gap := u * SLOT_GAP_UNITS
	var number_w := size.x * NUMBER_SHARE
	var rest := size.x - number_w - gap
	var high := size.y
	_build_number(Rect2(Vector2.ZERO, Vector2(number_w, high)), value, own_text)
	_build_material(Rect2(Vector2(number_w + gap, 0.0), Vector2(rest, high)), material_id,
		level, value)

## Höher als breit: die Fächer liegen untereinander.
func tall() -> bool:
	return size.y > size.x

## Die Fuge zwischen zwei Zeilen.
func row_gap() -> float:
	return size.x / 30.0

# --- Die Zeilen ---------------------------------------------------------------

func _build_rows(value: int, own_text: String, material_id: String, level: int) -> void:
	var gap := row_gap()
	var number_h := size.y * NUMBER_ROW_SHARE
	var rest := size.y - number_h - gap
	_build_number_row(Rect2(Vector2.ZERO, Vector2(size.x, number_h)), value, own_text)
	_build_material_row(Rect2(Vector2(0.0, number_h + gap), Vector2(size.x, rest)), material_id,
		level, value)

## Die Zahl und rechts daneben ihr Wort, als Paar mittig.
func _build_number_row(rect: Rect2, value: int, own_text: String) -> void:
	var slot := _panel("Zahl", rect, NUMBER_BG, NUMBER_RIM, 3.0)
	var text := own_text if own_text != "" else str(value)
	_value_line(slot, text, "Augen", Rect2(Vector2(rect.size.x * 0.05, rect.size.y * 0.06),
		Vector2(rect.size.x * 0.9, rect.size.y * 0.88)), Color.WHITE, CAPTION_COLOR, true)

## Wert groß, Einheit klein daneben auf derselben Grundlinie; beide schrumpfen gemeinsam.
func _value_line(parent: Control, value: String, unit: String, rect: Rect2, color: Color,
		unit_color: Color, centered := false) -> void:
	var font: Font = DieFaceDisplay.NUMBER_FONT
	var plain: Font = ThemeDB.fallback_font
	var px := fit_size(font, value, rect.size, rect.size.y * 0.86)
	var unit_share := 0.42
	var value_w := 0.0
	var unit_w := 0.0
	while true:
		value_w = font.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x + px * 0.16
		unit_w = plain.get_string_size(unit, HORIZONTAL_ALIGNMENT_LEFT, -1, int(px * unit_share)).x \
			+ px * 0.22 if unit != "" else 0.0
		if px <= 10 or value_w + unit_w <= rect.size.x:
			break
		px -= 1
	var left := rect.position.x + ((rect.size.x - value_w - unit_w) * 0.5 if centered else 0.0)
	var number := _text(parent, "Wert", value, Rect2(Vector2(left, rect.position.y),
		Vector2(value_w, rect.size.y)), color, true, px)
	number.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	number.clip_text = false
	number.add_theme_font_size_override("font_size", px)
	if unit == "":
		return
	var small := int(px * unit_share)
	var base := rect.position.y + (rect.size.y - font.get_height(px)) * 0.5 + font.get_ascent(px)
	var high := plain.get_height(small)
	var word := _text(parent, "Einheit", unit, Rect2(Vector2(left + value_w + px * 0.1,
		base - plain.get_ascent(small)), Vector2(unit_w, high)), unit_color, false, small)
	word.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	word.clip_text = false
	word.add_theme_font_size_override("font_size", small)

## Eine Zeile mit Bild: links das Quadrat (zurückgegeben), rechts Name, Wert samt Einheit und die
## umbrochene Bedingung. Ohne Bedingung bekommt der Wert ihren Platz. Ein hohes Fach stapelt alles mittig.
func _picture_row(slot: Control, title: String, title_color: Color, value: String, unit: String,
		color: Color, note: String, title_room := 1.0) -> Rect2:
	if slot.size.y > slot.size.x * STACK_FROM:
		return _picture_stack(slot, title, title_color, value, unit, color, note)
	var pad := slot.size.y * 0.07
	var side := minf(slot.size.y - pad * 2.0, slot.size.x * 0.4)
	var picture := Rect2(Vector2(pad, (slot.size.y - side) * 0.5), Vector2.ONE * side)
	var left := picture.end.x + pad * 1.2
	var wide := slot.size.x - left - pad
	var high := slot.size.y - pad * 2.0
	_text(slot, "Name", title, Rect2(Vector2(left, pad), Vector2(wide * title_room, high * 0.2)),
		title_color, false, high * 0.16).horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	var value_h := high * (0.76 if note == "" else 0.42)
	_value_line(slot, value, unit, Rect2(Vector2(left, pad + high * 0.22), Vector2(wide, value_h)),
		color, color)
	if note != "":
		var line := _wrapped(slot, "Bedingung", note, Rect2(Vector2(left, pad + high * 0.66),
			Vector2(wide, high * 0.34)), NOTE_COLOR, high * 0.14)
		line.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
		line.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	return picture

func _picture_stack(slot: Control, title: String, title_color: Color, value: String, unit: String, color: Color, note: String) -> Rect2:
	var pad := slot.size.x * 0.06
	var wide := slot.size.x - pad * 2.0
	var high := slot.size.y - pad * 2.0
	var side := minf(high * 0.38, wide)
	_text(slot, "Name", title, Rect2(pad, pad + high * 0.4, wide, high * 0.13), title_color, false, high * 0.1)
	_value_line(slot, value, unit, Rect2(pad, pad + high * 0.54, wide, high * 0.2), color, color, true)
	if note != "":
		_wrapped(slot, "Bedingung", note, Rect2(pad, pad + high * 0.76, wide, high * 0.24), NOTE_COLOR, high * 0.1)
	return Rect2(Vector2((slot.size.x - side) * 0.5, pad), Vector2.ONE * side)

func _build_material_row(rect: Rect2, material_id: String, level: int, value: int) -> void:
	var effect := material_effect(material_id, level, value)
	if effect.is_empty():
		_empty_slot("Material", rect, "Material")
		return
	var color := kind_color(String(effect[1]))
	var slot := _panel("Material", rect, SLOT_BG, color, 3.0)
	var material := DieMaterial.by_id(material_id)
	var label := material.name_for(level) if material != null else material_id
	var picture := _picture_row(slot, label, Color.WHITE, String(effect[0]), String(effect[2]),
		color, String(effect[3]))
	var texture := face_texture(material_id, level)
	if texture == null:
		_flat_face(slot, picture, material_id, level)
		return
	var back := TextureRect.new()
	back.name = "Seite"
	back.texture = texture
	back.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	back.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot.add_child(back)
	back.position = picture.position
	back.size = picture.size

## Ohne gebackene Seite: die Fläche in Stufe 1, darauf ihre Terrassen.
func _flat_face(host: Control, rect: Rect2, material_id: String, level: int) -> void:
	var tint := DieMaterial.tint_for(material_id, 1)
	var face := _panel("Seite", rect, tint, tint, 0.0, host)
	var terraces := TerraceMark.for_face(material_id, level)
	if terraces != null:
		var side := minf(rect.size.x, rect.size.y)
		terraces.position = (rect.size - Vector2.ONE * side) * 0.5
		terraces.size = Vector2.ONE * side
		face.add_child(terraces)

# --- Die Fächer ---------------------------------------------------------------

func _build_number(rect: Rect2, value: int, own_text := "") -> void:
	var slot := _panel("Zahl", rect, NUMBER_BG, NUMBER_RIM, 3.0)
	var text := own_text if own_text != "" else str(value)
	_text(slot, "Wert", text, Rect2(Vector2(0, rect.size.y * 0.08),
		Vector2(rect.size.x, rect.size.y * 0.66)), Color.WHITE, true, rect.size.y * 0.5)
	_text(slot, "Einheit", "Augen", Rect2(Vector2(0, rect.size.y * 0.72),
		Vector2(rect.size.x, rect.size.y * 0.18)), Color(0.67, 0.7, 0.84), false,
		rect.size.y * 0.1)

func _build_material(rect: Rect2, material_id: String, level: int, value: int) -> void:
	var effect := material_effect(material_id, level, value)
	if effect.is_empty():
		_empty_slot("Material", rect, "Material")
		return
	var slot := Control.new()
	slot.name = "Material"
	slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot.position = rect.position
	slot.size = rect.size
	add_child(slot)
	var texture := face_texture(material_id, level)
	if texture != null:
		var back := TextureRect.new()
		back.name = "Seite"
		back.texture = texture
		back.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		back.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		back.mouse_filter = Control.MOUSE_FILTER_IGNORE
		back.size = rect.size
		slot.add_child(back)
		slot.clip_contents = true
	else:
		_flat_face(slot, Rect2(Vector2.ZERO, rect.size), material_id, level)
	var color := kind_color(String(effect[1]))
	var pad := rect.size.x * 0.06
	var plate_rect := Rect2(Vector2(pad, pad), Vector2(rect.size.x - pad * 2.0,
		rect.size.y * 0.72))
	var plate := _panel("Platte", plate_rect, PLATE_BG, color, 3.0, slot)
	var unit := String(effect[2])
	# Ohne Bedingung füllen Wert und Einheit die Platte.
	var bare := String(effect[3]) == ""
	var value_h := plate_rect.size.y * (0.32 if unit != "" else 0.5)
	if bare:
		value_h = plate_rect.size.y * (0.64 if unit != "" else 0.92)
	_text(plate, "Wert", String(effect[0]), Rect2(Vector2(0, plate_rect.size.y * 0.03),
		Vector2(plate_rect.size.x, value_h)), color, true, value_h * 0.95)
	var y := plate_rect.size.y * 0.03 + value_h
	if unit != "":
		var unit_h := plate_rect.size.y * (0.28 if bare else 0.18)
		_text(plate, "Einheit", unit, Rect2(Vector2(0, y), Vector2(plate_rect.size.x, unit_h)),
			color, true, unit_h)
		y += unit_h
	_wrapped(plate, "Bedingung", String(effect[3]), Rect2(Vector2(pad * 0.5, y),
		Vector2(plate_rect.size.x - pad, plate_rect.size.y - y - plate_rect.size.y * 0.04)),
		Color(0.89, 0.9, 0.96), plate_rect.size.y * 0.17)
	var material := DieMaterial.by_id(material_id)
	var label := material.name_for(level) if material != null else material_id
	var tag_h := rect.size.y * 0.17
	var tag := _text(slot, "Name", label, Rect2(Vector2(pad, rect.size.y - tag_h - pad * 0.6),
		Vector2(rect.size.x - pad * 2.0, tag_h)), Color.WHITE, false, tag_h * 0.72)
	_tag_box(tag, TAG_BG)

func _empty_slot(slot_name: String, rect: Rect2, what: String) -> void:
	var slot := _panel(slot_name, rect, Color(0, 0, 0, 0), EMPTY_RIM, 3.0)
	_text(slot, "Ohne", "Ohne", Rect2(Vector2(0, rect.size.y * 0.3),
		Vector2(rect.size.x, rect.size.y * 0.24)), EMPTY_TEXT, true, rect.size.y * 0.2)
	_text(slot, "Was", what, Rect2(Vector2(0, rect.size.y * 0.54),
		Vector2(rect.size.x, rect.size.y * 0.14)), EMPTY_TEXT, false, rect.size.y * 0.1)

# --- Bausteine ----------------------------------------------------------------

func _panel(panel_name: String, rect: Rect2, fill: Color, rim: Color, width: float,
		parent: Control = null) -> Panel:
	var panel := Panel.new()
	panel.name = panel_name
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.border_color = rim
	box.set_border_width_all(int(width))
	box.set_corner_radius_all(int(minf(rect.size.x, rect.size.y) * RADIUS_SHARE))
	panel.add_theme_stylebox_override("panel", box)
	(parent if parent != null else self).add_child(panel)
	panel.position = rect.position
	panel.size = rect.size
	return panel

## Eine Zeile, mittig, im größten Grad bis top_px, der ungeschnitten paßt. big = die
## Würfel-Schrift (Barlow), sonst die Schrift des Tisches.
func _text(parent: Control, label_name: String, text: String, rect: Rect2, color: Color,
		big: bool, top_px: float) -> Label:
	var label := Label.new()
	label.name = label_name
	label.text = text
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.clip_text = true
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_color_override("font_color", color)
	label.add_theme_color_override("font_outline_color", INK)
	var font: Font = DieFaceDisplay.NUMBER_FONT if big else ThemeDB.fallback_font
	if big:
		label.add_theme_font_override("font", font)
	var px := fit_size(font, text, rect.size, top_px)
	label.add_theme_font_size_override("font_size", px)
	label.add_theme_constant_override("outline_size", maxi(2, int(px * 0.12)))
	parent.add_child(label)
	label.position = rect.position
	label.size = rect.size
	EffectText.colorize(label)
	return label

## Eine Zeile, die umbrechen darf: so bleibt eine lange Bedingung groß statt winzig.
func _wrapped(parent: Control, label_name: String, text: String, rect: Rect2, color: Color,
		top_px: float) -> Label:
	var label := _text(parent, label_name, text, rect, color, false, top_px)
	var font: Font = ThemeDB.fallback_font
	var px := maxi(6, int(top_px))
	while px > 6 and not _wraps_into(font, text, rect.size, px):
		px -= 1
	label.clip_text = false
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.add_theme_font_size_override("font_size", px)
	label.add_theme_constant_override("line_spacing", 0)
	label.add_theme_constant_override("outline_size", maxi(2, int(px * 0.12)))
	return label

static func _wraps_into(font: Font, text: String, room: Vector2, px: int) -> bool:
	for word in text.split(" "):
		if font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > room.x * 0.96:
			return false
	return font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, room.x * 0.96, px).y 		<= room.y * 1.02

## Der größte Grad bis top_px, in dem text einzeilig in room paßt.
static func fit_size(font: Font, text: String, room: Vector2, top_px: float) -> int:
	var px := maxi(6, int(top_px))
	if font == null:
		return px
	while px > 6 and (font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
			> room.x * 0.94 or font.get_height(px) > room.y * 1.05):
		px -= 1
	return px

## Ein dunkles Schild hinter einer Zeile, so breit wie ihr Text.
func _tag_box(label: Label, fill: Color, right := false) -> void:
	var font: Font = label.get_theme_font("font")
	var px := label.get_theme_font_size("font_size")
	var wide := font.get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x \
		+ px * 0.9 if font != null else label.size.x
	wide = minf(wide, label.size.x)
	var box := StyleBoxFlat.new()
	box.bg_color = fill
	box.set_corner_radius_all(int(label.size.y * 0.3))
	var back := Panel.new()
	back.name = label.name + "Schild"
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	back.add_theme_stylebox_override("panel", box)
	label.get_parent().add_child(back)
	label.get_parent().move_child(back, label.get_index())
	var x := label.position.x + (label.size.x - wide if right else (label.size.x - wide) * 0.5)
	back.position = Vector2(x, label.position.y)
	back.size = Vector2(wide, label.size.y)
	if right:
		label.size.x -= px * 0.45
