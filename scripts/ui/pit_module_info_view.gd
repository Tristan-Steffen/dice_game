class_name PitModuleInfoView
extends Control
## Die Auskunft zum Modul in der Grube (Paket-Module und Module aus der Beute): Name als Frage, Wirkung und wie es
## gesteckt wird, auf dem Grubenschirm statt über dem Kombi-Raster. Reine Anzeige; Rechteck und Text
## setzt scene_root.

const BG := Color(0.035, 0.04, 0.075, 0.9)
const TITLE_UNITS := 10.0
const BODY_UNITS := 8.0
const PAD_UNITS := 3.0
## Kleinste Stufe der Schriftleiter (Anteil der Grundgröße).
const FIT_FLOOR := 0.4

var title_label: Label
var body_label: Label
var accent := CasinoStyle.CREAM
var _key: Array = []

# --- Die Auskunft über einen Platz (reine Texte) --------------------------------------------------

const LOCK_NOTE := "Belegte Steckplätze nehmen nur im Laden und vor dem ersten Wurf."

## Was der EINBAU des wartenden Moduls auf diesem Platz täte: {title, body, accent} ({} = nichts).
static func install_text(run: GameRun, pending_index: int, row: int, slot: int, editable: bool) -> Dictionary:
	if run == null or pending_index < 0 or pending_index >= run.pending_parts.size():
		return {}
	var fate := "geht verloren" if run.install_loses_displaced(pending_index) else "kommt in deine Hand"
	return _spot_text(run, run.pending_parts[pending_index], row, slot, editable, "Einbau in", fate)

## Dasselbe fürs UMSTECKEN von einem Platz (x = Reihe, y = Platz) auf einen anderen.
static func move_text(run: GameRun, from: Vector2i, to: Vector2i, editable: bool) -> Dictionary:
	if run == null or from == to or from.y < 0 or from.y >= run.socket_count(from.x):
		return {}
	return _spot_text(run, run.parts_of(from.x)[from.y], to.x, to.y, editable, "Nach", "kommt auf den alten Steckplatz")

static func _spot_text(run: GameRun, part: ComboPart, row: int, slot: int, editable: bool,
		verb: String, fate: String) -> Dictionary:
	if part == null or slot < 0 or slot >= run.socket_count(row):
		return {}
	var there: ComboPart = run.parts_of(row)[slot]
	var merged := run.merge_result(part, row, slot)
	# Jeder Wert gilt für die Reihe, über der das Modul steht.
	var factor := ComboRows.factor_of(row)
	var own := part.text_at(part.level, factor)
	var old := there.text_at(there.level, factor) if there != null else ""
	if there != null and not editable:
		return _text("Jetzt gesperrt", "%s: %s\n\n" % [there.display_name, old] + ("Verschmelzen zu %s geht erst später. " % merged.display_name if merged != null else "")
			+ LOCK_NOTE, CasinoStyle.RED)
	if merged != null:
		var stand := "\nDie Stände addieren sich: +%d Mult." % ComboPartEffects.combo_values(merged, factor).y \
			if merged.id == ComboPart.COUNTER else ""
		return _text("Verschmelzen: %s" % merged.display_name, "%s%s\n\nBisher jedes der beiden: %s" % [merged.text_at(merged.level, factor), stand, old], CasinoStyle.GREEN)
	if there == null:
		return _text("%s %s" % [verb, "%s (×%d)" % [ComboRows.title_of(row), factor]], own, part.tint())
	var loses := fate.ends_with("verloren")
	var top := " Stufe V verschmilzt nicht mehr." if part.id == there.id and part.level == there.level \
		and part.level == ComboPart.MAX_LEVEL else ""
	return _text(("Ersetzt %s" if loses else "Tausch mit %s") % there.display_name,
		"%s\n%s %s.%s\n\n%s: %s" % [old, there.display_name, fate, top, part.display_name, own], CasinoStyle.RED if loses else part.tint())

static func _text(title: String, body: String, p_accent: Color) -> Dictionary:
	return {"title": title, "body": body, "accent": p_accent}

## Hat das Modul einen Zwilling, und warum verschmilzt es gerade nicht? ("" = keiner.)
static func twin_note(run: GameRun, part: ComboPart, editable: bool) -> String:
	var targets := run.merge_targets(part) if run != null else ([] as Array[Vector2i])
	if targets.is_empty():
		return ""
	var merged := run.merge_result(part, targets[0].x, targets[0].y)
	if editable:
		return "Auf seinem Zwilling (grün) verschmilzt es zu %s." % merged.display_name
	return "Sein Zwilling steckt in %s. Verschmelzen geht erst im Laden oder vor dem ersten Wurf." % ComboRows.title_of(targets[0].x)

func _init() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	title_label = CasinoStyle.label("", 14.0, CasinoStyle.CREAM)
	title_label.name = "Title"
	title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(title_label)
	body_label = CasinoStyle.label("", 12.0, CasinoStyle.CARD_TEXT)
	body_label.name = "Body"
	body_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(body_label)
	for label: Label in [title_label, body_label]:
		label.mouse_filter = Control.MOUSE_FILTER_IGNORE
		label.add_theme_constant_override("line_spacing", 0)  # so mißt auch wrapped_height
	EffectText.colorize(body_label)
	resized.connect(_lay_out)

## u = Breite / 100.
func unit() -> float:
	return maxf(size.x / 100.0, 1.0)

## Schreibt nur den Wechsel.
func show_info(title: String, body: String, p_accent: Color) -> void:
	var key := [title, body, p_accent]
	visible = true
	if key == _key:
		return
	_key = key
	accent = p_accent
	title_label.text = title
	title_label.modulate = Color(minf(accent.r, 1.0), minf(accent.g, 1.0), minf(accent.b, 1.0))
	body_label.text = body
	_lay_out()

## Sind die Lexikon-Wörter der Wirkung Verweise?
func set_links(on: bool) -> void:
	EffectText.set_links(body_label, on)

## Der Verweis unter einem lokalen Punkt ("" = keiner), zugleich hervorgehoben.
func link_at(point: Vector2) -> String:
	return EffectText.point_at(self, [body_label], point) if visible else ""

func hide_info() -> void:
	visible = false
	_key = []

func text() -> String:
	return title_label.text if visible else ""

func _lay_out() -> void:
	if size.x < 10.0 or size.y < 10.0:
		return
	var u := unit()
	var pad := u * PAD_UNITS
	var w := size.x - pad * 2.0
	var room := size.y - pad * 2.0
	var scale := 1.0
	while scale > FIT_FLOOR:
		var t := ShopController.wrapped_height(title_label.get_theme_font("font"), title_label.text, w,
			int(u * TITLE_UNITS * scale), 0)
		var b := ShopController.wrapped_height(body_label.get_theme_font("font"), body_label.text, w,
			int(u * BODY_UNITS * scale), 0)
		if t + b + u * scale <= room:
			break
		scale -= 0.05
	title_label.add_theme_font_size_override("font_size", maxi(8, int(u * TITLE_UNITS * scale)))
	body_label.add_theme_font_size_override("font_size", maxi(8, int(u * BODY_UNITS * scale)))
	var title_h := ShopController.wrapped_height(title_label.get_theme_font("font"), title_label.text, w,
		int(u * TITLE_UNITS * scale), 0)
	title_label.position = Vector2(pad, pad)
	title_label.size = Vector2(w, title_h)
	body_label.position = Vector2(pad, pad + title_h + u * scale)
	body_label.size = Vector2(w, maxf(room - title_h - u * scale, 1.0))
	queue_redraw()

func _draw() -> void:
	if size.x < 10.0:
		return
	var box := StyleBoxFlat.new()
	box.bg_color = BG
	box.border_color = Color(accent, 0.7)
	box.set_border_width_all(maxi(2, int(unit() * 0.5)))
	box.set_corner_radius_all(int(unit() * 2.0))
	draw_style_box(box, Rect2(Vector2.ZERO, size))
