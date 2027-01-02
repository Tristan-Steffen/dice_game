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
## Module zeigt sie als Karte statt als Text.
var card: ModuleCardView
var accent := CasinoStyle.CREAM
var _key: Array = []

# --- Die Auskunft über einen Platz (ModuleCardView.data_of) ----------------------------------------

const LOCK_NOTE := "Platz gesperrt bis zum Laden"
const MERGE_LOCK_NOTE := "verschmilzt erst im Laden"
const TOP_NOTE := "Stufe V verschmilzt nicht mehr"
const OTHER_LEVEL_NOTE := "andere Stufe: tauscht nur"
const FULL_NOTE := "Alle Plätze voll bis zum Laden"

## Der Platz beim EINBAU des wartenden Moduls, als Karte ({} = nichts): leer zeigt er das wartende auf dieser Ebene,
## belegt das GESTECKTE mit seiner Stufe, was der Einbau täte, nennt die Notiz.
static func install_card(run: GameRun, pending_index: int, row: int, slot: int, editable: bool) -> Dictionary:
	if run == null or pending_index < 0 or pending_index >= run.pending_parts.size():
		return {}
	if slot < 0 or slot >= run.socket_count(row):
		return {}
	var part := run.pending_parts[pending_index]
	var there: ComboPart = run.parts_of(row)[slot]
	var tier := ComboRows.tier_of(row)
	if there == null:
		return ModuleCardView.data_of(part, tier)
	var merged := run.merge_result(part, row, slot)
	var note := "tauscht mit " + ModuleCardView.title_of(part)
	var tone := CasinoStyle.GOLD
	if not editable:
		note = MERGE_LOCK_NOTE if merged != null else LOCK_NOTE
		tone = CasinoStyle.RED
	elif merged != null:
		note = "verschmilzt zu Stufe " + ComboPart.NUMERALS[merged.level]
		tone = CasinoStyle.GREEN
	elif run.install_loses_displaced(pending_index):
		note = "geht verloren"
		tone = CasinoStyle.RED
	elif part.id == there.id and part.level != there.level:
		note = OTHER_LEVEL_NOTE
	elif part.id == there.id and part.level == ComboPart.MAX_LEVEL:
		note = TOP_NOTE
	if there.stand() != "":
		note = "jetzt %s, %s" % [there.stand(), note]
	var card := ModuleCardView.data_of(there, tier, note, tone)
	if tone == CasinoStyle.GREEN:
		card["frame"] = tone
	return card

## Was das UMSTECKEN von einem Platz (x = Reihe, y = Platz) auf einen anderen täte.
static func move_card(run: GameRun, from: Vector2i, to: Vector2i, editable: bool) -> Dictionary:
	if run == null or from == to or from.y < 0 or from.y >= run.socket_count(from.x):
		return {}
	var part: ComboPart = run.parts_of(from.x)[from.y]
	var row := to.x
	var slot := to.y
	if part == null or slot < 0 or slot >= run.socket_count(row):
		return {}
	var there: ComboPart = run.parts_of(row)[slot]
	var merged := run.merge_result(part, row, slot)
	# Jeder Wert gilt für die Ebene, über der das Modul steht.
	var tier := ComboRows.tier_of(row)
	if there == null:
		return ModuleCardView.data_of(part, tier)
	if not editable:
		return ModuleCardView.data_of(part, tier, MERGE_LOCK_NOTE if merged != null else LOCK_NOTE, CasinoStyle.RED)
	if merged != null:
		var note := "zusammen " + merged.stand() if merged.stand() != "" else "aus 2 × " + part.effect_at(part.level, tier)
		return ModuleCardView.data_of(merged, tier, note, CasinoStyle.GREEN, part.level)
	if part.id == there.id and part.level == there.level and part.level == ComboPart.MAX_LEVEL:
		return ModuleCardView.data_of(part, tier, TOP_NOTE)
	return ModuleCardView.data_of(part, tier, "tauscht mit " + there.display_name, CasinoStyle.GOLD)

## Wo der Zwilling steckt, wenn er gerade nicht verschmilzt ("" = keiner oder er leuchtet schon grün).
static func twin_note(run: GameRun, part: ComboPart, editable: bool) -> String:
	var targets := run.merge_targets(part) if run != null and not editable else ([] as Array[Vector2i])
	return "" if targets.is_empty() else "Zwilling auf %s, %s" % [ComboRows.title_of(targets[0].x), MERGE_LOCK_NOTE.trim_prefix("verschmilzt ")]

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
	card = ModuleCardView.new()
	card.name = "Karte"
	add_child(card)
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
	card.hide_card()
	title_label.visible = true
	body_label.visible = true
	title_label.text = title
	title_label.modulate = Color(minf(accent.r, 1.0), minf(accent.g, 1.0), minf(accent.b, 1.0))
	body_label.text = body
	_lay_out()

## Sind die Lexikon-Wörter der Wirkung Verweise?
func set_links(on: bool) -> void:
	EffectText.set_links(body_label, on)
	card.set_links(on)

## Der Verweis unter einem lokalen Punkt ("" = keiner), zugleich hervorgehoben.
func link_at(point: Vector2) -> String:
	if not visible:
		return ""
	return card.link_at(self, point) if card.visible else EffectText.point_at(self, [body_label], point)

## Dieselbe Fläche als Modul-Karte (Daten aus ModuleCardView.data_of).
func show_card(data: Dictionary) -> void:
	visible = true
	if not card.visible:
		_key = []
		title_label.visible = false
		body_label.visible = false
	card.size = size
	card.show_card(data)
	queue_redraw()

func hide_info() -> void:
	visible = false
	card.hide_card()
	_key = []

func text() -> String:
	return "" if not visible else (card.title_label.text if card.visible else title_label.text)

func _lay_out() -> void:
	card.size = size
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
	if size.x < 10.0 or card.visible:
		return
	var box := StyleBoxFlat.new()
	box.bg_color = BG
	box.border_color = Color(accent, 0.7)
	box.set_border_width_all(maxi(2, int(unit() * 0.5)))
	box.set_corner_radius_all(int(unit() * 2.0))
	draw_style_box(box, Rect2(Vector2.ZERO, size))
